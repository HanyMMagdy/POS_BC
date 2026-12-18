/// <summary>Turns Business Central records into the JSON the JavaScript UI renders.</summary>
codeunit 50201 "POS Json Builder"
{
    var
        POSMgt: Codeunit "POS Management";
        POSSession: Codeunit "POS Session";

    /// <summary>
    /// BuildConfig.
    /// </summary>
    /// <returns>Return value of type JsonObject.</returns>
    procedure BuildConfig(): JsonObject
    var
        POSSetup: Record "POS Setup";
        GLSetup: Record "General Ledger Setup";
        CompanyInfo: Record "Company Information";
        PaymentMethod: Record "POS Payment Method";
        ItemCategory: Record "Item Category";
        Theme: Record "POS Theme";
        Terminal: Record "POS Terminal";
        ThemeMgt: Codeunit "POS Theme Management";
        Themes: JsonArray;
        Config: JsonObject;
        MethodObj: JsonObject;
        CategoryObj: JsonObject;
        Methods: JsonArray;
        Categories: JsonArray;
        IssuesArray: JsonArray;
        Issues: List of [Text];
        Issue: Text;
        HeaderText: Text;
        Currency: Text;
    begin
        POSSetup.GetSetup();
        GLSetup.Get();
        if CompanyInfo.Get() then;

        HeaderText := POSSetup."Receipt Header Text";
        if HeaderText = '' then
            HeaderText := CompanyInfo.Name;

        Currency := GLSetup."Local Currency Symbol";
        if Currency = '' then
            Currency := GLSetup."LCY Code";

        Config.Add('companyName', HeaderText);
        Config.Add('footer', POSSetup."Receipt Footer Text");
        Config.Add('startFullScreen', POSSetup."Start Full Screen");
        Config.Add('headerPicture', PictureToDataUrl(POSSetup."Receipt Header Picture".MediaId));
        Config.Add('footerPicture', PictureToDataUrl(POSSetup."Receipt Footer Picture".MediaId));
        Config.Add('currency', Currency);
        Config.Add('maxDiscount', POSSetup."Max Line Discount %");
        Config.Add('precision', POSMgt.GetRoundingPrecision());

        if PaymentMethod.FindSet() then
            repeat
                Clear(MethodObj);
                MethodObj.Add('code', PaymentMethod.Code);
                MethodObj.Add('description', PaymentMethod.Description);
                MethodObj.Add('type', Format(PaymentMethod.Type));
                MethodObj.Add('isCash', PaymentMethod.Type = PaymentMethod.Type::Cash);
                MethodObj.Add('quickAmounts', PaymentMethod."Quick Amounts");
                Methods.Add(MethodObj);
            until PaymentMethod.Next() = 0;
        Config.Add('paymentMethods', Methods);

        if ItemCategory.FindSet() then
            repeat
                    Clear(CategoryObj);
                    CategoryObj.Add('code', ItemCategory.Code);
                    CategoryObj.Add('description', ItemCategory.Description);
                    Categories.Add(CategoryObj);
            until ItemCategory.Next() = 0;
        Config.Add('categories', Categories);

        POSMgt.GetSetupIssues(Issues);
        foreach Issue in Issues do
            IssuesArray.Add(Issue);
        Config.Add('setupIssues', IssuesArray);

        if Theme.IsEmpty() then
            ThemeMgt.InsertDefaultThemes();
        if Theme.FindSet() then
            repeat
                Themes.Add(ThemeToJson(Theme));
            until Theme.Next() = 0;
        Config.Add('themes', Themes);
        Config.Add('themeCode', ThemeMgt.GetUserThemeCode());
        Config.Add('idleMinutes', POSSetup."Auto Sign-out (minutes)");
        Config.Add('hasTerminals', not Terminal.IsEmpty());
        exit(Config);
    end;

    /// <summary>
    /// ThemeToJson.
    /// </summary>
    /// <param name="Theme">Record "POS Theme".</param>
    /// <returns>Return value of type JsonObject.</returns>
    procedure ThemeToJson(Theme: Record "POS Theme"): JsonObject
    var
        Obj: JsonObject;
    begin
        Obj.Add('code', Theme.Code);
        Obj.Add('name', Theme.Name);
        Obj.Add('accent', Theme."Accent Color");
        Obj.Add('accentText', Theme."Accent Text Color");
        Obj.Add('background', Theme."Background Color");
        Obj.Add('panel', Theme."Panel Color");
        Obj.Add('text', Theme."Text Color");
        Obj.Add('muted', Theme."Muted Text Color");
        Obj.Add('border', Theme."Border Color");
        Obj.Add('danger', Theme."Danger Color");
        exit(Obj);
    end;

    /// <summary>
    /// ReceiptToJson.
    /// </summary>
    /// <param name="Header">Record "POS Receipt Header".</param>
    /// <returns>Return value of type JsonObject.</returns>
    procedure ReceiptToJson(Header: Record "POS Receipt Header"): JsonObject
    var
        Line: Record "POS Receipt Line";
        Payment: Record "POS Receipt Payment";
        PaymentMethod: Record "POS Payment Method";
        Obj: JsonObject;
        LineObj: JsonObject;
        PaymentObj: JsonObject;
        Lines: JsonArray;
        Payments: JsonArray;
        ItemCount: Decimal;
    begin
        Obj.Add('no', Header."No.");
        Obj.Add('status', Format(Header.Status));
        Obj.Add('onHold', Header."On Hold");
        Obj.Add('customerNo', Header."Customer No.");
        Obj.Add('customerName', Header."Customer Name");
        Obj.Add('locationCode', Header."Location Code");
        Obj.Add('cashier', Header."Cashier ID");
        Obj.Add('terminal', Header."POS No.");
        Obj.Add('storeNo', Header."Store No.");
        Obj.Add('store', StoreToJson(Header."Store No."));
        Obj.Add('date', Format(Header."Posting Date", 0, '<Year4>-<Month,2>-<Day,2>'));
        if Header."Posted At" <> 0DT then
            Obj.Add('time', Format(Header."Posted At", 0, '<Hours24,2>:<Minutes,2>'))
        else
            Obj.Add('time', Format(Header."Created At", 0, '<Hours24,2>:<Minutes,2>'));
        Obj.Add('isReturn', Header."Receipt Type" = Header."Receipt Type"::Return);
        if Header."Receipt Type" = Header."Receipt Type"::Return then begin
            // A return shows the credit memo it created where a sale shows its invoice.
            Obj.Add('invoiceNo', Header."Posted Credit Memo No.");
            Obj.Add('returnOf', Header."Return of Receipt No.");
            Obj.Add('returnReason', Header."Return Reason");
        end else
            Obj.Add('invoiceNo', Header."Posted Sales Invoice No.");
        Obj.Add('deliveryClientNo', Header."Delivery Client No.");
        Obj.Add('deliveryClientName', Header."Delivery Client Name");
        Obj.Add('deliveryDriverNo', Header."Delivery Driver No.");
        Obj.Add('deliveryDriverName', Header."Delivery Driver Name");
        Obj.Add('deliveryOrderNo', FindDeliveryOrderNo(Header));

        Line.SetRange("Receipt No.", Header."No.");
        if Line.FindSet() then
            repeat
                Clear(LineObj);
                LineObj.Add('lineNo', Line."Line No.");
                LineObj.Add('itemNo', Line."Item No.");
                LineObj.Add('description', Line.Description);
                LineObj.Add('uom', Line."Unit of Measure Code");
                LineObj.Add('qty', Line.Quantity);
                LineObj.Add('unitPrice', Line."Unit Price");
                LineObj.Add('discountPct', Line."Line Discount %");
                LineObj.Add('discountAmount', Line."Line Discount Amount");
                LineObj.Add('lineAmount', Line."Line Amount");
                LineObj.Add('vatPct', Line."VAT %");
                Lines.Add(LineObj);
                ItemCount += Line.Quantity;
            until Line.Next() = 0;
        Obj.Add('lines', Lines);
        Obj.Add('itemCount', ItemCount);

        Obj.Add('subtotal', Header.Subtotal);
        Obj.Add('discount', Header."Discount Amount");
        Obj.Add('vat', Header."VAT Amount");
        Obj.Add('total', Header."Total Amount");
        Obj.Add('tendered', Header."Amount Tendered");
        Obj.Add('change', Header."Change Amount");

        Payment.SetRange("Receipt No.", Header."No.");
        if Payment.FindSet() then
            repeat
                Clear(PaymentObj);
                PaymentObj.Add('method', Payment."Payment Method Code");
                if PaymentMethod.Get(Payment."Payment Method Code") then
                    PaymentObj.Add('description', PaymentMethod.Description)
                else
                    PaymentObj.Add('description', Payment."Payment Method Code");
                PaymentObj.Add('amount', Payment.Amount);
                PaymentObj.Add('applied', Payment."Applied Amount");
                Payments.Add(PaymentObj);
            until Payment.Next() = 0;
        Obj.Add('payments', Payments);
        exit(Obj);
    end;

    procedure BuildProducts(SearchText: Text; CategoryCode: Code[20]): JsonArray
    var
        POSSetup: Record "POS Setup";
        Item: Record Item;
        Result: JsonArray;
        ItemObj: JsonObject;
        ItemNos: List of [Code[20]];
        ItemNo: Code[20];
        Limit: Integer;
    begin
        POSSetup.GetSetup();
        Limit := POSSetup."Product Tiles";
        if Limit <= 0 then
            Limit := 48;
        SearchText := SanitizeFilterText(SearchText);

        if SearchText = '' then
            CollectItems(Item, ItemNos, '', CategoryCode, Limit)
        else begin
            CollectItems(Item, ItemNos, 'DESC', CategoryCode, Limit, SearchText);
            CollectItems(Item, ItemNos, 'NO', CategoryCode, Limit, SearchText);
        end;

        foreach ItemNo in ItemNos do begin
            Item.Reset();
            if Item.Get(ItemNo) then begin
                if POSSession.GetLocationCode(POSSetup."Default Location Code") <> '' then
                    Item.SetRange("Location Filter", POSSession.GetLocationCode(POSSetup."Default Location Code"));
                Item.CalcFields(Inventory);
                Clear(ItemObj);
                ItemObj.Add('no', Item."No.");
                ItemObj.Add('description', Item.Description);
                ItemObj.Add('price', POSMgt.GetUnitPrice(Item, ''));
                ItemObj.Add('uom', Item."Base Unit of Measure");
                ItemObj.Add('tracked', Item.Type = Item.Type::Inventory);
                ItemObj.Add('stock', Item.Inventory);
                ItemObj.Add('category', Item."Item Category Code");
                Result.Add(ItemObj);
            end;
        end;
        exit(Result);
    end;

    local procedure CollectItems(var Item: Record Item; var ItemNos: List of [Code[20]]; SearchMode: Text; CategoryCode: Code[20]; Limit: Integer; SearchText: Text)
    var
        ItemRef: Record "Item Reference";
    begin
        Item.Reset();
        Item.SetRange(Blocked, false);
        Item.SetRange("Sales Blocked", false);
        //Item.Setfilter(Inventory, '>%1', 1);
        //Item.SetFilter(Type, '%1|%2|%3', Item.Type::Inventory, Item.Type::Service, Item.Type::"Non-Inventory");
        Item.SetFilter(Type, '%1', Item.Type::Inventory);
        if CategoryCode <> '' then
            Item.SetRange("Item Category Code", CategoryCode);

        case SearchMode of
            'DESC':
                Item.SetFilter("Search Description", '@*' + SearchText + '*');
            'NO':
                begin
                    //Item.SetFilter("No.", '@' + SearchText + '*');
                    ItemRef.Reset();
                    ItemRef.SetFilter("Reference No.", '*%1*', SearchText);
                    if ItemRef.FindSet() then begin
                        if (ItemRef."Starting Date" >= Today) AND (ItemRef."Ending Date" <= Today) then
                            Item.SetRange("No.", ItemRef."Item No.");
                    end else begin
                        Item.SetFilter(GTIN, '@*' + SearchText + '*');
                        
                    end;
                end;
        end;

        if Item.FindSet() then
            repeat
                if ItemNos.Count() >= Limit then begin
                    //System.Clear(ItemNos);
                    exit;
                end;
                    
                if not ItemNos.Contains(Item."No.") then
                    ItemNos.Add(Item."No.");
            until Item.Next() = 0;
    end;

    local procedure CollectItems(var Item: Record Item; var ItemNos: List of [Code[20]]; SearchMode: Text; CategoryCode: Code[20]; Limit: Integer)
    begin
        CollectItems(Item, ItemNos, SearchMode, CategoryCode, Limit, '');
    end;

    procedure FindDeliveryOrderNo(Header: Record "POS Receipt Header"): Code[20]
    var
        Order: Record "Delivery Order";
    begin
        if (Header."Delivery Client No." = '') or (Header.Status <> Header.Status::Posted) then
            exit('');
        Order.SetCurrentKey("Receipt No.");
        Order.SetRange("Receipt No.", Header."No.");
        Order.SetFilter(Status, '<>%1', Order.Status::Cancelled);
        if Order.FindFirst() then
            exit(Order."No.");
        exit('');
    end;

    /// <summary>The delivery clients a delivery-store cashier can choose from. Searches by name, number and phone.</summary>
    procedure BuildDeliveryClients(SearchText: Text): JsonArray
    var
        Client: Record "Delivery Client";
        Result: JsonArray;
        ClientObj: JsonObject;
        Seen: List of [Code[20]];
        Pass: Integer;
        PhoneText: Text;
        AddressText: Text;
    begin
        SearchText := SanitizeFilterText(SearchText);
        for Pass := 1 to 3 do begin
            // Pass 1 searches by name, pass 2 by client no., pass 3 by phone. With no search text one pass lists the first clients.
            if (SearchText = '') and (Pass > 1) then
                break;

            Client.Reset();
            Client.SetRange(Blocked, false);
            if SearchText <> '' then
                case Pass of
                    1:
                        Client.SetFilter(Name, '@*' + SearchText + '*');
                    2:
                        Client.SetFilter("No.", '@' + SearchText + '*');
                    3:
                        Client.SetFilter("Phone No.", '*' + SearchText + '*');
                end;

            if Client.FindSet() then
                repeat
                    if Seen.Count() >= 30 then
                        break;
                    if not Seen.Contains(Client."No.") then begin
                        Seen.Add(Client."No.");
                        PhoneText := Client."Phone No.";
                        if PhoneText = '' then
                            PhoneText := Client."Mobile Phone No.";
                        AddressText := Client.Address;
                        if Client.City <> '' then begin
                            if AddressText <> '' then
                                AddressText += ', ';
                            AddressText += Client.City;
                        end;
                        Clear(ClientObj);
                        ClientObj.Add('no', Client."No.");
                        ClientObj.Add('name', Client.Name);
                        ClientObj.Add('phone', PhoneText);
                        ClientObj.Add('address', AddressText);
                        ClientObj.Add('zone', Client."Delivery Zone Code");
                        Result.Add(ClientObj);
                    end;
                until Client.Next() = 0;
        end;
        exit(Result);
    end;

    /// <summary>The drivers who can take a delivery of the signed-in store: not blocked, not off duty, and working for this store or for all.</summary>
    procedure BuildDeliveryDrivers(): JsonArray
    var
        Driver: Record "Delivery Driver";
        Result: JsonArray;
        DriverObj: JsonObject;
    begin
        Driver.SetRange(Blocked, false);
        Driver.SetFilter(Status, '<>%1', Driver.Status::"Off Duty");
        Driver.SetFilter("Store No.", '%1|%2', POSSession.GetStoreNo(), '');
        if Driver.FindSet() then
            repeat
                Clear(DriverObj);
                DriverObj.Add('no', Driver."No.");
                DriverObj.Add('name', Driver.Name);
                DriverObj.Add('phone', Driver."Phone No.");
                DriverObj.Add('vehicle', Driver.Vehicle);
                DriverObj.Add('status', Format(Driver.Status));
                Result.Add(DriverObj);
            until Driver.Next() = 0;
        exit(Result);
    end;

    procedure BuildCustomers(SearchText: Text): JsonArray
    var
        Customer: Record Customer;
        Result: JsonArray;
        CustomerObj: JsonObject;
        Seen: List of [Code[20]];
        Pass: Integer;
    begin
        SearchText := SanitizeFilterText(SearchText);
        for Pass := 1 to 2 do begin
            // Pass 1 searches by name, pass 2 by customer no. With no search text one pass lists the first customers.
            if (SearchText = '') and (Pass = 2) then
                break;

            Customer.Reset();
            Customer.SetRange(Blocked, Customer.Blocked::" ");
            if SearchText <> '' then begin
                if Pass = 1 then
                    Customer.SetFilter("Search Name", '@*' + SearchText + '*')
                else
                    Customer.SetFilter("No.", '@' + SearchText + '*');
            end;

            if Customer.FindSet() then
                repeat
                    if Seen.Count() >= 30 then
                        break;
                    if not Seen.Contains(Customer."No.") then begin
                        Seen.Add(Customer."No.");
                        Clear(CustomerObj);
                        CustomerObj.Add('no', Customer."No.");
                        CustomerObj.Add('name', Customer.Name);
                        CustomerObj.Add('phone', Customer."Phone No.");
                        CustomerObj.Add('city', Customer.City);
                        Result.Add(CustomerObj);
                    end;
                until Customer.Next() = 0;
        end;
        exit(Result);
    end;

    procedure BuildHeldReceipts(): JsonArray
    var
        Header: Record "POS Receipt Header";
        Line: Record "POS Receipt Line";
        Result: JsonArray;
        HeldObj: JsonObject;
        Lines: Decimal;
    begin
        Header.SetCurrentKey("Cashier ID", Status, "On Hold");
        if not POSSession.IsAdmin() then
            Header.SetRange("Cashier ID", POSSession.GetCashierId());
        // Only this store's held sales (plus any held before stores existed).
        Header.SetFilter("Store No.", '%1|%2', POSSession.GetStoreNo(), '');
        Header.SetRange(Status, Header.Status::Open);
        Header.SetRange("On Hold", true);
        if Header.FindSet() then
            repeat
                Clear(HeldObj);
                Line.SetRange("Receipt No.", Header."No.");
                Line.CalcSums(Quantity);
                Lines := Line.Quantity;
                HeldObj.Add('no', Header."No.");
                HeldObj.Add('cashier', Header."Cashier ID");
                HeldObj.Add('mine', Header."Cashier ID" = POSSession.GetCashierId());
                HeldObj.Add('terminal', Header."POS No.");
                HeldObj.Add('time', Format(Header."Created At", 0, '<Hours24,2>:<Minutes,2>'));
                HeldObj.Add('customerName', Header."Customer Name");
                HeldObj.Add('itemCount', Lines);
                HeldObj.Add('total', Header."Total Amount");
                Result.Add(HeldObj);
            until (Header.Next() = 0) or (Result.Count() >= 30);
        exit(Result);
    end;

    /// <summary>A stored picture as a data URL the screen can show and print. Blank when there is none.</summary>
    local procedure PictureToDataUrl(MediaId: Guid): Text
    var
        TenantMedia: Record "Tenant Media";
        Base64Convert: Codeunit "Base64 Convert";
        PictureStream: InStream;
        MimeType: Text;
    begin
        if IsNullGuid(MediaId) then
            exit('');
        if not TenantMedia.Get(MediaId) then
            exit('');
        TenantMedia.CalcFields(Content);
        if not TenantMedia.Content.HasValue() then
            exit('');
        MimeType := TenantMedia."Mime Type";
        if not MimeType.StartsWith('image/') then
            MimeType := 'image/png';
        TenantMedia.Content.CreateInStream(PictureStream);
        exit('data:' + MimeType + ';base64,' + Base64Convert.ToBase64(PictureStream));
    end;

    /// <summary>The store block printed on the receipt: name, address, phone and tax registration.</summary>
    procedure StoreToJson(StoreNo: Code[20]): JsonObject
    var
        Store: Record "POS Store";
        Obj: JsonObject;
        AddressText: Text;
    begin
        if (StoreNo = '') or (not Store.Get(StoreNo)) then
            exit(Obj);
        AddressText := Store.Address;
        if Store."Address 2" <> '' then
            AddressText += ', ' + Store."Address 2";
        if Store.City <> '' then begin
            if AddressText <> '' then
                AddressText += ', ';
            AddressText += Store.City;
        end;
        Obj.Add('no', Store."No.");
        Obj.Add('name', Store.Name);
        Obj.Add('address', AddressText);
        Obj.Add('phone', Store."Phone No.");
        Obj.Add('taxNo', Store."Tax Registration No.");
        exit(Obj);
    end;

    /// <summary>Active terminals the cashier can pick on the login screen. Shown before sign-in, so only names, no settings.</summary>
    procedure BuildTerminals(): JsonArray
    var
        Terminal: Record "POS Terminal";
        Store: Record "POS Store";
        Result: JsonArray;
        TerminalObj: JsonObject;
    begin
        Terminal.SetCurrentKey("Store No.", "No.");
        Terminal.SetRange(Status, Terminal.Status::Active);
        if Terminal.FindSet() then
            repeat
                if Store.Get(Terminal."Store No.") then
                    if Store.Active then begin
                        Clear(TerminalObj);
                        TerminalObj.Add('no', Terminal."No.");
                        TerminalObj.Add('description', Terminal.Description);
                        TerminalObj.Add('storeNo', Store."No.");
                        TerminalObj.Add('storeName', Store.Name);
                        Result.Add(TerminalObj);
                    end;
            until (Terminal.Next() = 0) or (Result.Count() >= 100);
        exit(Result);
    end;

    /// <summary>Filter operators typed by the cashier must not be interpreted as filter syntax.</summary>
    local procedure SanitizeFilterText(Value: Text): Text
    begin
        Value := DelChr(Value, '<>', ' ');
        Value := ConvertStr(Value, '&|()<>=''"@*?', '            ');
        exit(DelChr(Value, '<>', ' '));
    end;
}
