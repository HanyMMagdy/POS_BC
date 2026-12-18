/// <summary>
/// Opens and closes cashier shifts. A shift belongs to a terminal: the terminal has at most one open shift, every receipt
/// posted on the terminal while the shift is open is counted in it, and closing it freezes the Z-Report totals.
/// Only an administrator, or a POS user with "Can Manage Shifts" on the POS User card, can open or close a shift.
/// </summary>
codeunit 50213 "POS Shift Management"
{
    var
        POSSession: Codeunit "POS Session";
        NegativeCashErr: Label 'The cash amount cannot be negative.';
        AlreadyOpenErr: Label 'Shift %1 is already open on this terminal (opened by %2). Close it before opening another.', Comment = '%1 = shift no., %2 = user';
        NoOpenShiftErr: Label 'There is no open shift on this terminal.';
        NoShiftForSaleErr: Label 'Sales are not allowed because no shift is open on this terminal. An administrator, or a user allowed to manage shifts, must open a shift first.';
        OpenSaleErr: Label 'Receipt %1 is still open on this terminal (in progress or on hold). Finish or cancel it before closing the shift.', Comment = '%1 = receipt no.';

    /// <summary>The open shift of a terminal. Blank terminal is allowed: it is the register of a system without terminals.</summary>
    procedure FindOpenShift(TerminalNo: Code[20]; var Shift: Record "POS Shift"): Boolean
    begin
        Shift.Reset();
        Shift.SetCurrentKey("Terminal No.", Status);
        Shift.SetRange("Terminal No.", TerminalNo);
        Shift.SetRange(Status, Shift.Status::Open);
        exit(Shift.FindLast());
    end;

    /// <summary>The open shift of the terminal the cashier is signed in to.</summary>
    procedure FindCurrentShift(var Shift: Record "POS Shift"): Boolean
    begin
        exit(FindOpenShift(POSSession.GetTerminalNo(), Shift));
    end;

    procedure OpenShift(OpeningCash: Decimal): Integer
    var
        Shift: Record "POS Shift";
    begin
        POSSession.RequireShiftManager();
        if OpeningCash < 0 then
            Error(NegativeCashErr);
        if FindCurrentShift(Shift) then
            Error(AlreadyOpenErr, Shift."Shift No.", Shift."Opened By");

        Shift.Init();
        Shift."Terminal No." := POSSession.GetTerminalNo();
        Shift."Store No." := POSSession.GetStoreNo();
        Shift.Status := Shift.Status::Open;
        Shift."Opened By" := POSSession.GetUserName();
        Shift."Opened At" := CurrentDateTime();
        Shift."Opening Cash" := OpeningCash;
        Shift.Insert();
        exit(Shift."Shift No.");
    end;

    /// <summary>Counts the sales, stores the counted cash and the difference, and freezes the shift. Returns the closed shift.</summary>
    procedure CloseShift(ClosingCash: Decimal; var Shift: Record "POS Shift")
    begin
        POSSession.RequireShiftManager();
        if ClosingCash < 0 then
            Error(NegativeCashErr);
        if not FindCurrentShift(Shift) then
            Error(NoOpenShiftErr);
        CheckNoOpenSales(Shift);

        Shift.CalcTotals();
        Shift."Closing Cash" := ClosingCash;
        Shift."Cash Difference" := ClosingCash - Shift."Expected Cash";
        Shift.Status := Shift.Status::Closed;
        Shift."Closed By" := POSSession.GetUserName();
        Shift."Closed At" := CurrentDateTime();
        Shift.Modify();
    end;

    /// <summary>
    /// The X-Report of the shift open on this terminal: the same figures as the Z-Report so far, without closing anything.
    /// Like the cash figures it shows, it is for an administrator or a user allowed to manage shifts.
    /// </summary>
    procedure PrepareXReport(var Shift: Record "POS Shift")
    begin
        POSSession.RequireShiftManager();
        if not FindCurrentShift(Shift) then
            Error(NoOpenShiftErr);
    end;

    /// <summary>A shift cannot be closed while a sale with items is still open or on hold on its terminal.</summary>
    local procedure CheckNoOpenSales(Shift: Record "POS Shift")
    var
        Header: Record "POS Receipt Header";
        Line: Record "POS Receipt Line";
    begin
        Header.SetCurrentKey("POS No.", Status);
        Header.SetRange("POS No.", Shift."Terminal No.");
        Header.SetRange(Status, Header.Status::Open);
        if Header.FindSet() then
            repeat
                Line.SetRange("Receipt No.", Header."No.");
                if not Line.IsEmpty() then
                    Error(OpenSaleErr, Header."No.");
            until Header.Next() = 0;
    end;

    /// <summary>
    /// For posting: the number of the open shift of the terminal the sale was rung up on.
    /// A sale is only allowed in an open shift, so without one this stops the sale and everything is rolled back.
    /// </summary>
    procedure GetShiftNoForReceipt(TerminalNo: Code[20]): Integer
    var
        Shift: Record "POS Shift";
        FeatureMgt: Codeunit "POS Feature Management";
    begin
        // With the Shifts feature switched off a sale does not need an open shift, and is counted in none.
        if not FeatureMgt.IsEnabled(Enum::"POS Feature"::Shifts) then
            exit(0);
        if not FindOpenShift(TerminalNo, Shift) then
            Error(NoShiftForSaleErr);
        exit(Shift."Shift No.");
    end;

    /// <summary>
    /// The shift as JSON for the register. Detailed adds the cash figures, which only people who may manage shifts should see.
    /// An open shift is worked out from its receipts first; a closed one shows its frozen totals.
    /// </summary>
    procedure ToJson(Shift: Record "POS Shift"; Detailed: Boolean): JsonObject
    var
        Method: Record "POS Payment Method";
        Obj: JsonObject;
        MethodObj: JsonObject;
        Methods: JsonArray;
        Amount: Decimal;
    begin
        if Shift.Status = Shift.Status::Open then
            Shift.CalcTotals();

        Obj.Add('no', Shift."Shift No.");
        Obj.Add('terminalNo', Shift."Terminal No.");
        Obj.Add('storeNo', Shift."Store No.");
        Obj.Add('status', Format(Shift.Status));
        Obj.Add('open', Shift.Status = Shift.Status::Open);
        Obj.Add('openedBy', Shift."Opened By");
        Obj.Add('openedAt', FormatStamp(Shift."Opened At"));
        Obj.Add('receipts', Shift."Receipt Count");
        Obj.Add('totalSales', Shift."Total Sales");
        Obj.Add('returnCount', Shift."Return Count");
        Obj.Add('returnAmount', Shift."Return Amount");
        if not Detailed then
            exit(Obj);

        Obj.Add('openingCash', Shift."Opening Cash");
        Obj.Add('cashSales', Shift."Cash Sales");
        Obj.Add('cardSales', Shift."Card Sales");
        Obj.Add('otherSales', Shift."Other Sales");
        Obj.Add('expectedCash', Shift."Expected Cash");
        Obj.Add('discounts', Shift."Discount Amount");
        Obj.Add('vat', Shift."VAT Amount");
        Obj.Add('changeGiven', Shift."Change Given");
        if Shift.Status = Shift.Status::Closed then begin
            Obj.Add('closedBy', Shift."Closed By");
            Obj.Add('closedAt', FormatStamp(Shift."Closed At"));
            Obj.Add('closingCash', Shift."Closing Cash");
            Obj.Add('difference', Shift."Cash Difference");
        end;

        if Method.FindSet() then
            repeat
                Amount := Shift.PaymentMethodTotal(Method.Code);
                if Amount <> 0 then begin
                    Clear(MethodObj);
                    MethodObj.Add('code', Method.Code);
                    MethodObj.Add('description', Method.Description);
                    MethodObj.Add('type', Format(Method.Type));
                    MethodObj.Add('amount', Amount);
                    Methods.Add(MethodObj);
                end;
            until Method.Next() = 0;
        Obj.Add('payments', Methods);
        exit(Obj);
    end;

    local procedure FormatStamp(Stamp: DateTime): Text
    begin
        if Stamp = 0DT then
            exit('');
        exit(Format(Stamp, 0, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>'));
    end;
}
