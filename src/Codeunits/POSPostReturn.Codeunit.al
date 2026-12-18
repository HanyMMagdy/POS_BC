/// <summary>
/// Posts a return receipt in one transaction:
///   1. creates a sales credit memo for the receipt customer and posts it (stock comes back into the location, G/L, VAT, customer ledger),
///   2. posts one customer refund per refund payment, applied to that credit memo, against the cash / bank account of the payment method,
///   3. marks the return as posted and counts it in the open cashier shift of the terminal.
/// Only an administrator can do it. Any error rolls everything back.
/// </summary>
codeunit 50216 "POS Post Return"
{
    TableNo = "POS Receipt Header";
    Permissions = tabledata "Sales Header" = rimd,
                  tabledata "Sales Line" = rimd,
                  tabledata "Sales Cr.Memo Header" = rimd,
                  tabledata "Sales Cr.Memo Line" = rimd;

    trigger OnRun()
    begin
        PostReturn(Rec);
    end;

    var
        POSSession: Codeunit "POS Session";
        ShiftMgt: Codeunit "POS Shift Management";
        LicenseMgt: Codeunit "POS License Management";
        FeatureMgt: Codeunit "POS Feature Management";
        NotAReturnErr: Label 'Receipt %1 is not an open return and cannot be posted as one.', Comment = '%1 = receipt no.';
        NoLinesErr: Label 'Return %1 has no lines.', Comment = '%1 = receipt no.';
        NoRefundErr: Label 'There is no refund payment on return %1.', Comment = '%1 = receipt no.';
        RefundDiffersErr: Label 'The refund (%1) must be the whole return total (%2).', Comment = '%1 = refund, %2 = return total';
        CreditMemoTotalDiffersErr: Label 'The posted credit memo total is %1 but the return total is %2. Nothing was posted; check the VAT setup of the customer and items.', Comment = '%1 = credit memo total, %2 = return total';
        CreditMemoNotFoundErr: Label 'The posted sales credit memo for return %1 could not be found.', Comment = '%1 = receipt no.';

    procedure PostReturn(var Header: Record "POS Receipt Header")
    var
        CreditMemoNo: Code[20];
        CreditMemoTotal: Decimal;
    begin
        LicenseMgt.CheckLicense();
        FeatureMgt.Require(Enum::"POS Feature"::Return);
        POSSession.RequireAdmin();
        CheckReturn(Header);
        // A return moves cash like a sale does, so it counts in the open shift of the terminal and needs one.
        Header."Shift No." := ShiftMgt.GetShiftNoForReceipt(Header."POS No.");

        CreditMemoNo := PostCreditMemo(Header, CreditMemoTotal);
        // The sales document is the source of truth for VAT. If it disagrees with the screen, stop and roll back.
        if CreditMemoTotal <> -Header."Total Amount" then
            Error(CreditMemoTotalDiffersErr, CreditMemoTotal, -Header."Total Amount");

        PostRefunds(Header, CreditMemoNo);

        Header.Status := Header.Status::Posted;
        Header."On Hold" := false;
        Header."Posted Credit Memo No." := CreditMemoNo;
        Header."Posted At" := CurrentDateTime();
        Header.Modify();
    end;

    local procedure CheckReturn(Header: Record "POS Receipt Header")
    var
        Line: Record "POS Receipt Line";
        Payment: Record "POS Receipt Payment";
    begin
        if (Header.Status <> Header.Status::Open) or (Header."Receipt Type" <> Header."Receipt Type"::Return) then
            Error(NotAReturnErr, Header."No.");

        Line.SetRange("Receipt No.", Header."No.");
        if Line.IsEmpty() then
            Error(NoLinesErr, Header."No.");

        Payment.SetRange("Receipt No.", Header."No.");
        if Payment.IsEmpty() then
            Error(NoRefundErr, Header."No.");
        Payment.CalcSums(Amount);
        if Payment.Amount <> Header."Total Amount" then
            Error(RefundDiffersErr, -Payment.Amount, -Header."Total Amount");
    end;

    local procedure PostCreditMemo(Header: Record "POS Receipt Header"; var CreditMemoTotal: Decimal): Code[20]
    var
        SalesHeader: Record "Sales Header";
        SalesLine: Record "Sales Line";
        ReceiptLine: Record "POS Receipt Line";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        SalesPost: Codeunit "Sales-Post";
        LineNo: Integer;
    begin
        SalesHeader.Init();
        SalesHeader."Document Type" := SalesHeader."Document Type"::"Credit Memo";
        SalesHeader.Insert(true);
        SalesHeader.Validate("Sell-to Customer No.", Header."Customer No.");
        SalesHeader.Validate("Currency Code", '');
        SalesHeader.Validate("Prices Including VAT", false);
        SalesHeader.Validate("Posting Date", Header."Posting Date");
        SalesHeader.Validate("Document Date", Header."Posting Date");
        if Header."Location Code" <> '' then
            SalesHeader.Validate("Location Code", Header."Location Code");
        SetStoreDimensions(Header."Store No.", SalesHeader);
        SalesHeader."External Document No." := Header."No.";
        SalesHeader."Posting Description" := CopyStr('POS return ' + Header."No." + ' of ' + Header."Return of Receipt No.", 1, MaxStrLen(SalesHeader."Posting Description"));
        SalesHeader.Modify(true);

        ReceiptLine.SetRange("Receipt No.", Header."No.");
        ReceiptLine.FindSet();
        repeat
            LineNo += 10000;
            SalesLine.Init();
            SalesLine."Document Type" := SalesHeader."Document Type";
            SalesLine."Document No." := SalesHeader."No.";
            SalesLine."Line No." := LineNo;
            SalesLine.Validate(Type, SalesLine.Type::Item);
            SalesLine.Validate("No.", ReceiptLine."Item No.");
            SalesLine.Insert(true);
            SalesLine.Validate("Unit of Measure Code", ReceiptLine."Unit of Measure Code");
            // The return receipt holds negative quantities; the credit memo takes them as positive quantities.
            SalesLine.Validate(Quantity, -ReceiptLine.Quantity);
            SalesLine.Validate("Unit Price", ReceiptLine."Unit Price");
            if ReceiptLine."Line Discount %" <> 0 then
                SalesLine.Validate("Line Discount %", ReceiptLine."Line Discount %");
            SalesLine.Modify(true);
        until ReceiptLine.Next() = 0;

        // Keep the commit out of the posting routine so a later failure (refund) rolls the credit memo back too.
        SalesPost.SetSuppressCommit(true);
        SalesPost.Run(SalesHeader);

        SalesCrMemoHeader.SetRange("Pre-Assigned No.", SalesHeader."No.");
        if not SalesCrMemoHeader.FindLast() then
            Error(CreditMemoNotFoundErr, Header."No.");
        SalesCrMemoHeader.CalcFields("Amount Including VAT");
        CreditMemoTotal := SalesCrMemoHeader."Amount Including VAT";
        exit(SalesCrMemoHeader."No.");
    end;

    local procedure PostRefunds(var Header: Record "POS Receipt Header"; CreditMemoNo: Code[20])
    var
        Payment: Record "POS Receipt Payment";
    begin
        Payment.SetRange("Receipt No.", Header."No.");
        if Payment.FindSet(true) then
            repeat
                Payment."Applied Amount" := Payment.Amount;
                Payment."Shift No." := Header."Shift No.";
                Payment.Modify();
                PostCustomerRefund(Header, Payment, CreditMemoNo, -Payment.Amount);
            until Payment.Next() = 0;
        // Nothing is tendered or given back as change: the refund is exactly the return total.
        Header."Amount Tendered" := Header."Total Amount";
        Header."Change Amount" := 0;
    end;

    /// <summary>Pays the customer back: a refund against the credit memo, from the cash / bank account of the payment method.</summary>
    local procedure PostCustomerRefund(Header: Record "POS Receipt Header"; Payment: Record "POS Receipt Payment"; CreditMemoNo: Code[20]; Amount: Decimal)
    var
        PaymentMethod: Record "POS Payment Method";
        GenJnlLine: Record "Gen. Journal Line";
        SourceCodeSetup: Record "Source Code Setup";
        Store: Record "POS Store";
        GenJnlPostLine: Codeunit "Gen. Jnl.-Post Line";
    begin
        PaymentMethod.Get(Payment."Payment Method Code");
        PaymentMethod.TestField("Balancing Account No.");
        SourceCodeSetup.Get();

        GenJnlLine.Init();
        GenJnlLine."Line No." := Payment."Line No.";
        GenJnlLine."Posting Date" := Header."Posting Date";
        GenJnlLine."Document Date" := Header."Posting Date";
        GenJnlLine."Document Type" := GenJnlLine."Document Type"::Refund;
        GenJnlLine."Document No." := Header."No.";
        GenJnlLine."External Document No." := Header."No.";
        GenJnlLine."Account Type" := GenJnlLine."Account Type"::Customer;
        GenJnlLine.Validate("Account No.", Header."Customer No.");
        GenJnlLine.Description := CopyStr('POS refund ' + Header."No." + ' ' + PaymentMethod.Description, 1, MaxStrLen(GenJnlLine.Description));
        GenJnlLine.Validate(Amount, Amount);
        GenJnlLine."Bal. Account Type" := PaymentMethod."Balancing Account Type";
        GenJnlLine.Validate("Bal. Account No.", PaymentMethod."Balancing Account No.");
        GenJnlLine."Applies-to Doc. Type" := GenJnlLine."Applies-to Doc. Type"::"Credit Memo";
        GenJnlLine."Applies-to Doc. No." := CreditMemoNo;
        GenJnlLine."Source Code" := SourceCodeSetup."Cash Receipt Journal";
        if Store.Get(Header."Store No.") then begin
            if Store."Global Dimension 1 Code" <> '' then
                GenJnlLine.Validate("Shortcut Dimension 1 Code", Store."Global Dimension 1 Code");
            if Store."Global Dimension 2 Code" <> '' then
                GenJnlLine.Validate("Shortcut Dimension 2 Code", Store."Global Dimension 2 Code");
        end;
        GenJnlPostLine.RunWithCheck(GenJnlLine);
    end;

    local procedure SetStoreDimensions(StoreNo: Code[20]; var SalesHeader: Record "Sales Header")
    var
        Store: Record "POS Store";
    begin
        if StoreNo = '' then
            exit;
        if not Store.Get(StoreNo) then
            exit;
        if Store."Global Dimension 1 Code" <> '' then
            SalesHeader.Validate("Shortcut Dimension 1 Code", Store."Global Dimension 1 Code");
        if Store."Global Dimension 2 Code" <> '' then
            SalesHeader.Validate("Shortcut Dimension 2 Code", Store."Global Dimension 2 Code");
    end;
}
