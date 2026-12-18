/// <summary>
/// Returns and refunds. Only an administrator can do them.
/// A return is a receipt of its own (Receipt Type = Return) with negative quantities and amounts and a negative payment (the refund),
/// linked to the sale it comes from. Because the amounts are negative, the shift totals, the Z-Report and the sales reports
/// net the return off automatically. Posting makes a sales credit memo and a customer refund (see POS Post Return).
/// What can be returned per line is what was sold minus what earlier returns already took back, so the same item cannot be refunded twice.
/// </summary>
codeunit 50215 "POS Return Management"
{
    var
        POSSession: Codeunit "POS Session";
        POSMgt: Codeunit "POS Management";
        FeatureMgt: Codeunit "POS Feature Management";
        ReceiptNotFoundErr: Label 'Receipt %1 was not found.', Comment = '%1 = receipt no.';
        NotACompletedSaleErr: Label 'Receipt %1 is not a completed sale. Only a completed sale can be returned.', Comment = '%1 = receipt no.';
        DeliverySaleErr: Label 'Receipt %1 is a delivery sale. Returns of delivery sales are not done on the register.', Comment = '%1 = receipt no.';
        NothingLeftErr: Label 'Everything on receipt %1 has already been returned.', Comment = '%1 = receipt no.';
        NothingChosenErr: Label 'Choose at least one item and quantity to return.';
        QtyTooHighErr: Label 'You can return at most %1 of %2 (sold %3, already returned %4).', Comment = '%1 = returnable, %2 = item, %3 = sold, %4 = returned';
        LineNotFoundErr: Label 'Line %1 is not on receipt %2.', Comment = '%1 = line no., %2 = receipt no.';
        MethodRequiredErr: Label 'Choose how the refund is paid.';
        UnknownMethodErr: Label 'Payment method %1 is not set up.', Comment = '%1 = payment method code';

    /// <summary>Recent completed sales that match the text (receipt number or customer name), newest first. Blank text lists the latest.</summary>
    procedure SearchReceipts(SearchText: Text): JsonArray
    var
        Header: Record "POS Receipt Header";
        Result: JsonArray;
        Seen: List of [Code[20]];
        Pass: Integer;
    begin
        FeatureMgt.Require(Enum::"POS Feature"::Return);
        POSSession.RequireAdmin();
        SearchText := CleanFilterText(SearchText);
        for Pass := 1 to 2 do
            if (Pass = 1) or (SearchText <> '') then begin
                Header.Reset();
                Header.SetCurrentKey(Status, "Posting Date");
                Header.SetRange(Status, Header.Status::Posted);
                Header.SetRange("Receipt Type", Header."Receipt Type"::Sale);
                if SearchText <> '' then
                    if Pass = 1 then
                        Header.SetFilter("No.", '@*' + SearchText + '*')
                    else
                        Header.SetFilter("Customer Name", '@*' + SearchText + '*');
                Header.Ascending(false);
                if Header.FindSet() then
                    repeat
                        if (Result.Count() < 30) and not Seen.Contains(Header."No.") then begin
                            Seen.Add(Header."No.");
                            Result.Add(SummaryToJson(Header));
                        end;
                    until (Header.Next() = 0) or (Result.Count() >= 30);
            end;
        exit(Result);
    end;

    /// <summary>One sale with what can still be returned on each line, for the Return screen.</summary>
    procedure OpenReceipt(ReceiptNo: Code[20]): JsonObject
    var
        Original: Record "POS Receipt Header";
        Line: Record "POS Receipt Line";
        Payment: Record "POS Receipt Payment";
        PaymentMethod: Record "POS Payment Method";
        Obj: JsonObject;
        LineObj: JsonObject;
        PayObj: JsonObject;
        Lines: JsonArray;
        Payments: JsonArray;
        Sold: Decimal;
        Returned: Decimal;
        Largest: Decimal;
        MainMethod: Code[10];
        AnyLeft: Boolean;
    begin
        FeatureMgt.Require(Enum::"POS Feature"::Return);
        POSSession.RequireAdmin();
        GetOriginal(ReceiptNo, Original);

        Line.SetRange("Receipt No.", Original."No.");
        if Line.FindSet() then
            repeat
                Sold := Line.Quantity;
                Returned := ReturnedQty(Original."No.", Line."Line No.");
                if Sold - Returned > 0 then
                    AnyLeft := true;
                Clear(LineObj);
                LineObj.Add('lineNo', Line."Line No.");
                LineObj.Add('itemNo', Line."Item No.");
                LineObj.Add('description', Line.Description);
                LineObj.Add('uom', Line."Unit of Measure Code");
                LineObj.Add('sold', Sold);
                LineObj.Add('returned', Returned);
                LineObj.Add('returnable', Sold - Returned);
                LineObj.Add('unitPrice', Line."Unit Price");
                LineObj.Add('discountPct', Line."Line Discount %");
                LineObj.Add('vatPct', Line."VAT %");
                Lines.Add(LineObj);
            until Line.Next() = 0;
        if not AnyLeft then
            Error(NothingLeftErr, Original."No.");

        Payment.SetRange("Receipt No.", Original."No.");
        if Payment.FindSet() then
            repeat
                Clear(PayObj);
                PayObj.Add('method', Payment."Payment Method Code");
                if PaymentMethod.Get(Payment."Payment Method Code") then
                    PayObj.Add('description', PaymentMethod.Description)
                else
                    PayObj.Add('description', Payment."Payment Method Code");
                PayObj.Add('amount', Payment."Applied Amount");
                Payments.Add(PayObj);
                if Payment."Applied Amount" > Largest then begin
                    Largest := Payment."Applied Amount";
                    MainMethod := Payment."Payment Method Code";
                end;
            until Payment.Next() = 0;

        Obj := SummaryToJson(Original);
        Obj.Add('customerNo', Original."Customer No.");
        Obj.Add('invoiceNo', Original."Posted Sales Invoice No.");
        Obj.Add('lines', Lines);
        Obj.Add('payments', Payments);
        Obj.Add('defaultMethod', MainMethod);
        exit(Obj);
    end;

    /// <summary>
    /// Makes the return receipt for the chosen lines and quantities, and posts it (credit memo + refund) in the same transaction.
    /// RequestedLines is a list of { lineNo, qty } of the original sale. Any error leaves nothing behind.
    /// </summary>
    procedure PostReturn(ReceiptNo: Code[20]; RequestedLines: JsonArray; MethodCode: Code[10]; Reason: Text; var ReturnHeader: Record "POS Receipt Header")
    var
        Original: Record "POS Receipt Header";
        OrigLine: Record "POS Receipt Line";
        ReturnLine: Record "POS Receipt Line";
        Payment: Record "POS Receipt Payment";
        PaymentMethod: Record "POS Payment Method";
        PostReturnCU: Codeunit "POS Post Return";
        Chosen: Dictionary of [Integer, Decimal];
        Token: JsonToken;
        ValueToken: JsonToken;
        LineObj: JsonObject;
        LineNo: Integer;
        NextLineNo: Integer;
        Qty: Decimal;
        Returned: Decimal;
    begin
        FeatureMgt.Require(Enum::"POS Feature"::Return);
        POSSession.RequireAdmin();
        if MethodCode = '' then
            Error(MethodRequiredErr);
        if not PaymentMethod.Get(MethodCode) then
            Error(UnknownMethodErr, MethodCode);
        GetOriginal(ReceiptNo, Original);

        foreach Token in RequestedLines do begin
            LineObj := Token.AsObject();
            LineNo := 0;
            Qty := 0;
            if LineObj.Get('lineNo', ValueToken) then
                LineNo := ValueToken.AsValue().AsInteger();
            if LineObj.Get('qty', ValueToken) then
                Qty := ValueToken.AsValue().AsDecimal();
            if Qty > 0 then
                if Chosen.ContainsKey(LineNo) then
                    Chosen.Set(LineNo, Chosen.Get(LineNo) + Qty)
                else
                    Chosen.Add(LineNo, Qty);
        end;
        if Chosen.Count() = 0 then
            Error(NothingChosenErr);

        ReturnHeader.Init();
        ReturnHeader."No." := '';
        ReturnHeader."Receipt Type" := ReturnHeader."Receipt Type"::Return;
        ReturnHeader."Return of Receipt No." := Original."No.";
        ReturnHeader."Return Reason" := CopyStr(Reason, 1, MaxStrLen(ReturnHeader."Return Reason"));
        ReturnHeader.Validate("Customer No.", Original."Customer No.");
        ReturnHeader.Insert(true);

        foreach LineNo in Chosen.Keys() do begin
            if not OrigLine.Get(Original."No.", LineNo) then
                Error(LineNotFoundErr, LineNo, Original."No.");
            Qty := Round(Chosen.Get(LineNo), 0.00001);
            Returned := ReturnedQty(Original."No.", LineNo);
            if Qty > OrigLine.Quantity - Returned then
                Error(QtyTooHighErr, OrigLine.Quantity - Returned, OrigLine.Description, OrigLine.Quantity, Returned);

            NextLineNo += 10000;
            ReturnLine.Init();
            ReturnLine."Receipt No." := ReturnHeader."No.";
            ReturnLine."Line No." := NextLineNo;
            ReturnLine."Item No." := OrigLine."Item No.";
            ReturnLine.Description := OrigLine.Description;
            ReturnLine."Unit of Measure Code" := OrigLine."Unit of Measure Code";
            ReturnLine.Quantity := -Qty;
            ReturnLine."Unit Price" := OrigLine."Unit Price";
            ReturnLine."Line Discount %" := OrigLine."Line Discount %";
            ReturnLine."VAT %" := OrigLine."VAT %";
            ReturnLine."Return of Receipt No." := Original."No.";
            ReturnLine."Return of Line No." := LineNo;
            CalcLine(ReturnLine);
            ReturnLine.Insert();
        end;
        POSMgt.RecalculateReceipt(ReturnHeader);

        // The refund: one negative payment of the whole return total.
        Payment.Init();
        Payment."Receipt No." := ReturnHeader."No.";
        Payment."Line No." := 10000;
        Payment."Payment Method Code" := PaymentMethod.Code;
        Payment."Payment Type" := PaymentMethod.Type;
        Payment."Posting Date" := ReturnHeader."Posting Date";
        Payment."POS No." := ReturnHeader."POS No.";
        Payment."Store No." := ReturnHeader."Store No.";
        Payment.Amount := ReturnHeader."Total Amount";
        Payment.Insert();

        PostReturnCU.Run(ReturnHeader);
        ReturnHeader.Get(ReturnHeader."No.");
    end;

    /// <summary>How much of a sold line has already been taken back by earlier returns (a positive number).</summary>
    procedure ReturnedQty(ReceiptNo: Code[20]; LineNo: Integer): Decimal
    var
        ReturnLine: Record "POS Receipt Line";
    begin
        ReturnLine.SetCurrentKey("Return of Receipt No.", "Return of Line No.");
        ReturnLine.SetRange("Return of Receipt No.", ReceiptNo);
        ReturnLine.SetRange("Return of Line No.", LineNo);
        ReturnLine.CalcSums(Quantity);
        exit(-ReturnLine.Quantity);
    end;

    local procedure GetOriginal(ReceiptNo: Code[20]; var Original: Record "POS Receipt Header")
    begin
        if not Original.Get(ReceiptNo) then
            Error(ReceiptNotFoundErr, ReceiptNo);
        if (Original.Status <> Original.Status::Posted) or (Original."Receipt Type" <> Original."Receipt Type"::Sale) then
            Error(NotACompletedSaleErr, ReceiptNo);
        if (Original."Delivery Client No." <> '') or POSSession.StoreIsDelivery(Original."Store No.") then
            Error(DeliverySaleErr, ReceiptNo);
    end;

    local procedure CalcLine(var Line: Record "POS Receipt Line")
    var
        Precision: Decimal;
    begin
        Precision := POSMgt.GetRoundingPrecision();
        Line."Line Discount Amount" := Round(Line.Quantity * Line."Unit Price" * Line."Line Discount %" / 100, Precision);
        Line."Line Amount" := Round(Line.Quantity * Line."Unit Price", Precision) - Line."Line Discount Amount";
    end;

    local procedure SummaryToJson(Header: Record "POS Receipt Header"): JsonObject
    var
        Obj: JsonObject;
    begin
        Header.CalcFields("Line Count");
        Obj.Add('no', Header."No.");
        Obj.Add('date', Format(Header."Posting Date", 0, '<Year4>-<Month,2>-<Day,2>'));
        if Header."Posted At" <> 0DT then
            Obj.Add('time', Format(Header."Posted At", 0, '<Hours24,2>:<Minutes,2>'))
        else
            Obj.Add('time', '');
        Obj.Add('customerName', Header."Customer Name");
        Obj.Add('store', Header."Store No.");
        Obj.Add('terminal', Header."POS No.");
        Obj.Add('lines_count', Header."Line Count");
        Obj.Add('total', Header."Total Amount");
        exit(Obj);
    end;

    local procedure CleanFilterText(Value: Text): Text
    begin
        exit(DelChr(Value, '=', '<>=|&()*?@"''\'));
    end;
}
