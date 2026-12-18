/// <summary>
/// Single entry point for everything the JavaScript UI asks for. The page runs this codeunit with
/// Codeunit.Run, so a failed action (for example a posting error) rolls back every change it made
/// and the error text is sent back to the UI instead of a modal error dialog.
/// </summary>
codeunit 50202 "POS Action Handler"
{
    trigger OnRun()
    begin
        ProcessRequest();
    end;

    var
        POSMgt: Codeunit "POS Management";
        JsonBuilder: Codeunit "POS Json Builder";
        ThemeMgt: Codeunit "POS Theme Management";
        POSSession: Codeunit "POS Session";
        ScreenDesignMgt: Codeunit "POS Screen Design Mgt";
        ShiftMgt: Codeunit "POS Shift Management";
        LicenseMgt: Codeunit "POS License Management";
        ReturnMgt: Codeunit "POS Return Management";
        FeatureMgt: Codeunit "POS Feature Management";
        LoginError: Text;
        PayloadObj: JsonObject;
        Response: JsonObject;
        RequestAction: Text;
        RequestPayload: Text;
        ResponseText: Text;
        InvalidPayloadErr: Label 'The request from the POS screen could not be read.';
        UnknownActionErr: Label 'Unknown POS action %1.', Comment = '%1 = action name';
        NoPaymentsErr: Label 'Add at least one payment before completing the sale.';
        EmptySaleErr: Label 'Add at least one item before taking payment.';
        NoLastReceiptErr: Label 'There is no previous receipt for this cashier.';
        NoExactMatchMsg: Label 'No item matches "%1". Showing similar items.', Comment = '%1 = scanned text';
        SaleCompletedMsg: Label 'Sale %1 completed. Invoice %2 posted.', Comment = '%1 = receipt no., %2 = posted sales invoice no.';
        DeliverySaleCompletedMsg: Label 'Sale %1 completed. Invoice %2 posted. Delivery order %3 created.', Comment = '%1 = receipt no., %2 = posted sales invoice no., %3 = delivery order no.';
        HeldMsg: Label 'Receipt %1 is on hold.', Comment = '%1 = receipt no.';
        RecalledMsg: Label 'Receipt %1 recalled.', Comment = '%1 = receipt no.';
        TakenOverMsg: Label 'Receipt %1 taken over from %2.', Comment = '%1 = receipt no., %2 = cashier who held it';
        VoidedMsg: Label 'Sale cancelled.';
        EnterCredentialsErr: Label 'Enter your user name and password.';
        ShiftOpenedMsg: Label 'Shift %1 opened with %2 in the drawer.', Comment = '%1 = shift no., %2 = opening cash';
        ShiftClosedMsg: Label 'Shift %1 closed. Cash difference: %2.', Comment = '%1 = shift no., %2 = difference';
        EnterClosingCashErr: Label 'Enter the cash counted in the drawer.';
        ReturnNothingErr: Label 'Choose at least one item and quantity to return.';
        ReturnDoneMsg: Label 'Return %1 completed. Credit memo %2 posted and %3 refunded.', Comment = '%1 = return receipt no., %2 = posted credit memo no., %3 = refund amount';

    procedure SetRequest(NewAction: Text; NewPayload: Text)
    begin
        RequestAction := NewAction;
        RequestPayload := NewPayload;
        ResponseText := '';
    end;

    procedure GetResponseText(): Text
    begin
        exit(ResponseText);
    end;

    /// <summary>Used by the page after a failed run, so the UI always receives the current receipt back.</summary>
    procedure BuildErrorResponse(ErrorText: Text): Text
    var
        Header: Record "POS Receipt Header";
        Obj: JsonObject;
        MsgObj: JsonObject;
        Result: Text;
    begin
        MsgObj.Add('type', 'error');
        MsgObj.Add('text', ErrorText);
        Obj.Add('message', MsgObj);
        if POSSession.IsActive() then begin
            if POSMgt.FindCurrentReceipt(Header) then
                Obj.Add('receipt', JsonBuilder.ReceiptToJson(Header));
            Obj.Add('heldCount', POSMgt.CountHeld());
        end;
        Obj.Add('session', BuildSession());
        Obj.WriteTo(Result);
        exit(Result);
    end;

    local procedure ProcessRequest()
    var
        Header: Record "POS Receipt Header";
    begin
        Clear(Response);
        Clear(PayloadObj);
        if RequestPayload <> '' then
            if not PayloadObj.ReadFrom(RequestPayload) then
                Error(InvalidPayloadErr);

        // Session actions work without a signed-in user. Everything else needs one.
        case RequestAction of
            'session':
                begin
                    FinishResponse();
                    exit;
                end;
            'logout':
                begin
                    POSSession.Logout();
                    FinishResponse();
                    exit;
                end;
            'login':
                begin
                    if not HandleLogin() then begin
                        FinishResponse();
                        exit;
                    end;
                    RequestAction := 'init';
                end;
        end;
        POSSession.RequireLogin();
        LicenseMgt.CheckLicense();
        CheckFeatureSwitch();

        if not POSMgt.FindCurrentReceipt(Header) then
            POSMgt.CreateReceipt(Header);

        case RequestAction of
            'init':
                begin
                    AddProducts('', '');
                    AddHeld();
                end;
            'search-products':
                AddProducts(GetText('text'), CopyStr(GetText('category'), 1, 20));
            'scan':
                HandleScan(Header);
            'add-item':
                POSMgt.AddItem(Header, CopyStr(GetText('itemNo'), 1, 20), GetDecimal('qty', 1));
            'set-qty':
                POSMgt.SetLineQuantity(Header, GetInteger('lineNo'), GetDecimal('qty', 0));
            'set-discount':
                POSMgt.SetLineDiscount(Header, GetInteger('lineNo'), GetDecimal('pct', 0));
            'remove-line':
                POSMgt.RemoveLine(Header, GetInteger('lineNo'));
            'search-customers':
                Response.Add('customers', JsonBuilder.BuildCustomers(GetText('text')));
            'set-customer':
                POSMgt.SetCustomer(Header, CopyStr(GetText('customerNo'), 1, 20));
            'search-clients':
                Response.Add('clients', JsonBuilder.BuildDeliveryClients(GetText('text')));
            'set-client':
                POSMgt.SetDeliveryClient(Header, CopyStr(GetText('clientNo'), 1, 20));
            'list-drivers':
                Response.Add('drivers', JsonBuilder.BuildDeliveryDrivers());
            'set-driver':
                POSMgt.SetDeliveryDriver(Header, CopyStr(GetText('driverNo'), 1, 20));
            'hold':
                begin
                    POSMgt.HoldReceipt(Header);
                    AddMessage('info', StrSubstNo(HeldMsg, Header."No."));
                end;
            'list-held':
                begin
                    AddHeld();
                    Response.Add('openPanel', 'held');
                end;
            'recall':
                HandleRecall();
            'discard-held':
                begin
                    POSSession.RequireAdmin();
                    DiscardHeld(CopyStr(GetText('receiptNo'), 1, 20));
                    AddHeld();
                    Response.Add('openPanel', 'held');
                end;
            'clear':
                begin
                    POSSession.RequireAdmin();
                    POSMgt.VoidReceipt(Header);
                    AddMessage('info', VoidedMsg);
                end;
            'checkout':
                HandleCheckout(Header);
            'reprint-last':
                HandleReprintLast();
            'set-theme':
                ThemeMgt.SetUserTheme(CopyStr(GetText('code'), 1, 10));
            'set-design':
                HandleSetDesign();
            'shift-status':
                HandleShiftStatus();
            'shift-open':
                HandleShiftOpen();
            'shift-close':
                HandleShiftClose();
            'shift-x':
                HandleShiftXReport();
            'return-search':
                Response.Add('returnReceipts', ReturnMgt.SearchReceipts(GetText('text')));
            'return-open':
                Response.Add('returnReceipt', ReturnMgt.OpenReceipt(CopyStr(GetText('receiptNo'), 1, 20)));
            'return-post':
                HandleReturnPost();
            else
                Error(UnknownActionErr, RequestAction);
        end;

        // Hold, recall, void and checkout change which receipt is current.
        if not POSMgt.FindCurrentReceipt(Header) then
            POSMgt.CreateReceipt(Header);
        Response.Add('receipt', JsonBuilder.ReceiptToJson(Header));
        Response.Add('heldCount', POSMgt.CountHeld());
        FinishResponse();
    end;

    local procedure HandleLogin(): Boolean
    var
        UserName: Text;
        Password: Text;
    begin
        UserName := GetText('userName');
        Password := GetText('password');
        if (DelChr(UserName, '<>', ' ') = '') or (Password = '') then begin
            LoginError := EnterCredentialsErr;
            exit(false);
        end;
        if not POSSession.TryLogin(UserName, Password, GetText('terminalNo'), LoginError) then
            exit(false);
        // The design picked on the login form wins; if none was picked the user's own, then the setup's, then Classic.
        POSSession.SetDesign(ScreenDesignMgt.Resolve(GetText('design'), POSSession.GetUserName()));
        exit(true);
    end;

    /// <summary>The cashier changed the screen with the Screen button. With "remember" it also becomes the user's own default.</summary>
    local procedure HandleSetDesign()
    var
        Design: Enum "POS Screen Design";
    begin
        if not ScreenDesignMgt.TryFromCode(GetText('code'), Design) then
            exit;
        POSSession.SetDesign(Design);
        if GetBoolean('remember') then
            ScreenDesignMgt.SaveForUser(POSSession.GetUserName(), Design);
    end;

    /// <summary>The state of the shift on this terminal. Everyone signed in can see it; only shift managers see the cash figures.</summary>
    local procedure HandleShiftStatus()
    var
        Shift: Record "POS Shift";
    begin
        if ShiftMgt.FindCurrentShift(Shift) then
            Response.Add('shift', ShiftMgt.ToJson(Shift, POSSession.CanManageShifts()));
        Response.Add('openPanel', 'shift');
    end;

    local procedure HandleShiftOpen()
    var
        ShiftNo: Integer;
        OpeningCash: Decimal;
    begin
        OpeningCash := GetDecimal('openingCash', 0);
        ShiftNo := ShiftMgt.OpenShift(OpeningCash);
        AddMessage('success', StrSubstNo(ShiftOpenedMsg, ShiftNo, Format(OpeningCash, 0, '<Precision,2:2><Standard Format,0>')));
    end;

    /// <summary>Closes the shift and sends back its Z-Report figures, so the register can show and print them.</summary>
    local procedure HandleShiftClose()
    var
        Shift: Record "POS Shift";
    begin
        if not PayloadObj.Contains('closingCash') then
            Error(EnterClosingCashErr);
        ShiftMgt.CloseShift(GetDecimal('closingCash', 0), Shift);
        Response.Add('zReport', ShiftMgt.ToJson(Shift, true));
        AddMessage('success', StrSubstNo(ShiftClosedMsg, Shift."Shift No.", Format(Shift."Cash Difference", 0, '<Precision,2:2><Standard Format,0>')));
    end;

    /// <summary>The X-Report of the open shift for the register to show and print. The shift stays open and nothing is stored.</summary>
    local procedure HandleShiftXReport()
    var
        Shift: Record "POS Shift";
        XReport: JsonObject;
    begin
        ShiftMgt.PrepareXReport(Shift);
        XReport := ShiftMgt.ToJson(Shift, true);
        XReport.Add('printedAt', Format(CurrentDateTime(), 0, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>'));
        Response.Add('xReport', XReport);
    end;

    /// <summary>The register hides what is switched off in POS Features; this refuses it too, so a hidden action cannot be sent anyway.</summary>
    local procedure CheckFeatureSwitch()
    begin
        case RequestAction of
            'hold', 'list-held', 'recall', 'discard-held':
                FeatureMgt.Require(Enum::"POS Feature"::Hold);
            'shift-status', 'shift-open', 'shift-close', 'shift-x':
                FeatureMgt.Require(Enum::"POS Feature"::Shifts);
            'set-discount':
                FeatureMgt.Require(Enum::"POS Feature"::Discounts);
            'clear':
                FeatureMgt.Require(Enum::"POS Feature"::CancelSale);
            'search-customers', 'set-customer':
                FeatureMgt.Require(Enum::"POS Feature"::ChangeCustomer);
            'reprint-last':
                FeatureMgt.Require(Enum::"POS Feature"::ReprintLast);
            'return-search', 'return-open', 'return-post':
                FeatureMgt.Require(Enum::"POS Feature"::Return);
            'search-clients', 'set-client', 'list-drivers', 'set-driver':
                FeatureMgt.Require(Enum::"POS Feature"::Delivery);
        end;
    end;

    /// <summary>Every response carries the session, so the UI always knows whether it is signed in and as whom.</summary>
    local procedure FinishResponse()
    begin
        Response.Add('session', BuildSession());
        Response.WriteTo(ResponseText);
    end;

    local procedure BuildSession(): JsonObject
    var
        POSUser: Record "POS User";
        POSSetup: Record "POS Setup";
        Shift: Record "POS Shift";
        Customer: Record Customer;
        DefaultCustomerNo: Code[20];
        TerminalObj: JsonObject;
        ShiftObj: JsonObject;
        Obj: JsonObject;
    begin
        POSSetup.GetSetup();
        Obj.Add('loggedIn', POSSession.IsActive());
        Obj.Add('userName', POSSession.GetUserName());
        Obj.Add('isAdmin', POSSession.IsAdmin());
        Obj.Add('hasUsers', not POSUser.IsEmpty());
        Obj.Add('themeCode', ThemeMgt.GetUserThemeCode());
        if POSSession.IsActive() then
            Obj.Add('design', ScreenDesignMgt.ToCode(POSSession.GetDesign()));
        Obj.Add('idleMinutes', POSSession.GetAutoLogoffMinutes(POSSetup."Auto Sign-out (minutes)"));
        if POSSession.IsActive() then begin
            TerminalObj.Add('no', POSSession.GetTerminalNo());
            TerminalObj.Add('description', POSSession.GetTerminalDescription());
            TerminalObj.Add('storeNo', POSSession.GetStoreNo());
            TerminalObj.Add('storeName', POSSession.GetStoreName());
            TerminalObj.Add('delivery', POSSession.IsDeliveryStore());
            Obj.Add('terminal', TerminalObj);
            // The customer every new receipt starts with: the store's own default, else the one in POS Setup.
            DefaultCustomerNo := POSSession.GetDefaultCustomerNo(POSSetup."Default Customer No.");
            Obj.Add('defaultCustomerNo', DefaultCustomerNo);
            if Customer.Get(DefaultCustomerNo) then
                Obj.Add('defaultCustomerName', Customer.Name)
            else
                Obj.Add('defaultCustomerName', '');
            Obj.Add('licenseNotice', LicenseMgt.GetNotice());
            Obj.Add('canShift', POSSession.CanManageShifts());
            Obj.Add('requireShift', FeatureMgt.IsEnabled(Enum::"POS Feature"::Shifts));
            Obj.Add('features', FeatureMgt.ToJson());
            if ShiftMgt.FindCurrentShift(Shift) then begin
                ShiftObj.Add('no', Shift."Shift No.");
                ShiftObj.Add('openedBy', Shift."Opened By");
                Obj.Add('shift', ShiftObj);
            end;
        end else
            Obj.Add('terminals', JsonBuilder.BuildTerminals());
        if LoginError <> '' then
            Obj.Add('error', LoginError);
        exit(Obj);
    end;

    local procedure HandleScan(var Header: Record "POS Receipt Header")
    var
        Item: Record Item;
        ScannedCode: Text;
        Qty: Decimal;
    begin
        ScannedCode := GetText('code');
        Qty := 1;
        ParseQuantityPrefix(ScannedCode, Qty);

        if POSMgt.FindItemByCode(ScannedCode, Item) then
            POSMgt.AddItem(Header, Item."No.", Qty)
        else begin
            AddProducts(ScannedCode, '');
            AddMessage('info', StrSubstNo(NoExactMatchMsg, ScannedCode));
        end;
    end;

    /// <summary>"3*5449000000996" means quantity 3 of that bar code.</summary>
    local procedure ParseQuantityPrefix(var ScannedCode: Text; var Qty: Decimal)
    var
        StarPos: Integer;
        ParsedQty: Decimal;
    begin
        StarPos := StrPos(ScannedCode, '*');
        if StarPos > 1 then
            if Evaluate(ParsedQty, CopyStr(ScannedCode, 1, StarPos - 1)) then
                if ParsedQty > 0 then begin
                    Qty := ParsedQty;
                    ScannedCode := CopyStr(ScannedCode, StarPos + 1);
                end;
    end;

    local procedure HandleCheckout(var Header: Record "POS Receipt Header")
    var
        PostReceipt: Codeunit "POS Post Receipt";
        PaymentsToken: JsonToken;
        PaymentToken: JsonToken;
        PaymentObj: JsonObject;
        ValueToken: JsonToken;
        MethodCode: Code[10];
        DeliveryOrderNo: Code[20];
        Amount: Decimal;
    begin
        if not POSMgt.HasLines(Header) then
            Error(EmptySaleErr);
        if not PayloadObj.Get('payments', PaymentsToken) then
            Error(NoPaymentsErr);

        POSMgt.ClearPayments(Header);
        foreach PaymentToken in PaymentsToken.AsArray() do begin
            PaymentObj := PaymentToken.AsObject();
            MethodCode := '';
            Amount := 0;
            if PaymentObj.Get('method', ValueToken) then
                MethodCode := CopyStr(ValueToken.AsValue().AsText(), 1, MaxStrLen(MethodCode));
            if PaymentObj.Get('amount', ValueToken) then
                Amount := ValueToken.AsValue().AsDecimal();
            POSMgt.AddPayment(Header, MethodCode, Amount);
        end;

        PostReceipt.Run(Header);

        Header.Get(Header."No.");
        Response.Add('receiptDone', JsonBuilder.ReceiptToJson(Header));
        DeliveryOrderNo := JsonBuilder.FindDeliveryOrderNo(Header);
        if DeliveryOrderNo <> '' then
            AddMessage('success', StrSubstNo(DeliverySaleCompletedMsg, Header."No.", Header."Posted Sales Invoice No.", DeliveryOrderNo))
        else
            AddMessage('success', StrSubstNo(SaleCompletedMsg, Header."No.", Header."Posted Sales Invoice No."));
    end;

    local procedure HandleRecall()
    var
        Held: Record "POS Receipt Header";
        ReceiptNo: Code[20];
        FromCashier: Code[50];
    begin
        ReceiptNo := CopyStr(GetText('receiptNo'), 1, MaxStrLen(ReceiptNo));
        if Held.Get(ReceiptNo) then
            FromCashier := Held."Cashier ID";
        POSMgt.RecallReceipt(ReceiptNo);
        if (FromCashier <> '') and (FromCashier <> POSSession.GetCashierId()) then
            AddMessage('info', StrSubstNo(TakenOverMsg, ReceiptNo, FromCashier))
        else
            AddMessage('info', StrSubstNo(RecalledMsg, ReceiptNo));
    end;

    /// <summary>
    /// Posts the return the administrator chose: the lines and quantities, the refund method and an optional reason.
    /// The return receipt goes back as receiptDone so the register shows and prints it like a sale receipt.
    /// </summary>
    local procedure HandleReturnPost()
    var
        ReturnHeader: Record "POS Receipt Header";
        LinesToken: JsonToken;
    begin
        POSSession.RequireAdmin();
        if not PayloadObj.Get('lines', LinesToken) then
            Error(ReturnNothingErr);
        ReturnMgt.PostReturn(CopyStr(GetText('receiptNo'), 1, 20), LinesToken.AsArray(), CopyStr(GetText('method'), 1, 10), GetText('reason'), ReturnHeader);
        Response.Add('receiptDone', JsonBuilder.ReceiptToJson(ReturnHeader));
        AddMessage('success', StrSubstNo(ReturnDoneMsg, ReturnHeader."No.", ReturnHeader."Posted Credit Memo No.", Format(-ReturnHeader."Total Amount", 0, '<Precision,2:2><Standard Format,0>')));
    end;

    local procedure HandleReprintLast()
    var
        Last: Record "POS Receipt Header";
    begin
        if not POSMgt.FindLastPosted(Last) then
            Error(NoLastReceiptErr);
        Response.Add('receiptDone', JsonBuilder.ReceiptToJson(Last));
    end;

    local procedure DiscardHeld(ReceiptNo: Code[20])
    var
        Held: Record "POS Receipt Header";
    begin
        if Held.Get(ReceiptNo) then
            if Held."On Hold" and (Held.Status = Held.Status::Open) then
                POSMgt.VoidReceipt(Held);
    end;

    // ------------------------------------------------------------------
    // Response helpers
    // ------------------------------------------------------------------

    local procedure AddProducts(SearchText: Text; CategoryCode: Code[20])
    begin
        Response.Add('products', JsonBuilder.BuildProducts(SearchText, CategoryCode));
    end;

    local procedure AddHeld()
    begin
        Response.Add('held', JsonBuilder.BuildHeldReceipts());
    end;

    local procedure AddMessage(MessageType: Text; MessageText: Text)
    var
        MsgObj: JsonObject;
    begin
        MsgObj.Add('type', MessageType);
        MsgObj.Add('text', MessageText);
        if Response.Contains('message') then
            Response.Replace('message', MsgObj)
        else
            Response.Add('message', MsgObj);
    end;

    // ------------------------------------------------------------------
    // Payload readers
    // ------------------------------------------------------------------

    local procedure GetText(KeyName: Text): Text
    var
        ValueToken: JsonToken;
    begin
        if PayloadObj.Get(KeyName, ValueToken) then
            if ValueToken.IsValue() then
                if not ValueToken.AsValue().IsNull() then
                    exit(ValueToken.AsValue().AsText());
        exit('');
    end;

    local procedure GetDecimal(KeyName: Text; DefaultValue: Decimal): Decimal
    var
        ValueToken: JsonToken;
    begin
        if PayloadObj.Get(KeyName, ValueToken) then
            if ValueToken.IsValue() then
                if not ValueToken.AsValue().IsNull() then
                    exit(ValueToken.AsValue().AsDecimal());
        exit(DefaultValue);
    end;

    local procedure GetBoolean(KeyName: Text): Boolean
    var
        ValueToken: JsonToken;
    begin
        if PayloadObj.Get(KeyName, ValueToken) then
            if ValueToken.IsValue() then
                if not ValueToken.AsValue().IsNull() then
                    exit(ValueToken.AsValue().AsBoolean());
        exit(false);
    end;

    local procedure GetInteger(KeyName: Text): Integer
    begin
        exit(Round(GetDecimal(KeyName, 0), 1));
    end;
}
