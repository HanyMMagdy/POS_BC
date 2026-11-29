table 50202 "POS Receipt Header"
{
    Caption = 'POS Receipt Header';
    DataClassification = CustomerContent;
    LookupPageId = "POS Receipts";
    DrillDownPageId = "POS Receipts";

    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
            Editable = false;
        }
        field(2; "Posting Date"; Date)
        {
            Caption = 'Posting Date';
            Editable = false;
        }
        field(3; "Created At"; DateTime)
        {
            Caption = 'Created At';
            Editable = false;
        }
        field(4; "Cashier ID"; Code[50])
        {
            Caption = 'Cashier ID';
            Editable = false;
            TableRelation = "POS User";
            ValidateTableRelation = false;
        }
        field(5; "Customer No."; Code[20])
        {
            Caption = 'Customer No.';
            TableRelation = Customer;

            trigger OnValidate()
            var
                Customer: Record Customer;
            begin
                "Customer Name" := '';
                if "Customer No." <> '' then
                    if Customer.Get("Customer No.") then
                        "Customer Name" := Customer.Name;
            end;
        }
        field(6; "Customer Name"; Text[100])
        {
            Caption = 'Customer Name';
            Editable = false;
        }
        field(7; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            TableRelation = Location;
        }
        field(8; Status; Enum "POS Receipt Status")
        {
            Caption = 'Status';
            Editable = false;
        }
        field(9; "On Hold"; Boolean)
        {
            Caption = 'On Hold';
            Editable = false;
        }
        field(20; Subtotal; Decimal)
        {
            Caption = 'Subtotal (excl. VAT)';
            Editable = false;
            AutoFormatType = 1;
        }
        field(21; "Discount Amount"; Decimal)
        {
            Caption = 'Discount Amount';
            Editable = false;
            AutoFormatType = 1;
        }
        field(22; "VAT Amount"; Decimal)
        {
            Caption = 'VAT Amount';
            Editable = false;
            AutoFormatType = 1;
        }
        field(23; "Total Amount"; Decimal)
        {
            Caption = 'Total Amount';
            Editable = false;
            AutoFormatType = 1;
        }
        field(24; "Amount Tendered"; Decimal)
        {
            Caption = 'Amount Tendered';
            Editable = false;
            AutoFormatType = 1;
        }
        field(25; "Change Amount"; Decimal)
        {
            Caption = 'Change Amount';
            Editable = false;
            AutoFormatType = 1;
        }
        field(26; "Recalled From"; Code[50])
        {
            Caption = 'Taken Over From';
            Editable = false;
            ToolTip = 'The cashier who put this sale on hold, when an administrator took it over.';
        }
        field(30; "Posted Sales Invoice No."; Code[20])
        {
            Caption = 'Posted Sales Invoice No.';
            Editable = false;
            TableRelation = "Sales Invoice Header";
        }
        field(31; "Posted At"; DateTime)
        {
            Caption = 'Posted At';
            Editable = false;
        }
        field(40; "Line Count"; Integer)
        {
            Caption = 'Line Count';
            FieldClass = FlowField;
            CalcFormula = count("POS Receipt Line" where("Receipt No." = field("No.")));
            Editable = false;
        }
        field(10; "POS No."; Code[20])
        {
            Caption = 'POS No.';
            Editable = false;
            ToolTip = 'The terminal the sale was rung up on.';
            TableRelation = "POS Terminal"."No.";
        }
        field(11; "Store No."; Code[20])
        {
            Caption = 'Store No.';
            Editable = false;
            ToolTip = 'The store the sale belongs to.';
            TableRelation = "POS Store"."No.";
        }
        field(12; "Delivery Status"; Enum "Delivery Status")
        {
            Editable = false;
        }
        field(13; "Delivery Client No."; Code[20])
        {
            Caption = 'Delivery Client No.';
            Editable = false;
            TableRelation = "Delivery Client";
            ToolTip = 'The delivery client chosen on the register of a delivery store. It replaces the customer on delivery sales.';
        }
        field(14; "Delivery Client Name"; Text[100])
        {
            Caption = 'Delivery Client Name';
            Editable = false;
        }
        field(15; "Delivery Driver No."; Code[20])
        {
            Caption = 'Delivery Driver No.';
            Editable = false;
            TableRelation = "Delivery Driver";
            ToolTip = 'The driver chosen on the register of a delivery store.';
        }
        field(16; "Delivery Driver Name"; Text[100])
        {
            Caption = 'Delivery Driver Name';
            Editable = false;
        }
        field(17; "Shift No."; Integer)
        {
            Caption = 'Shift No.';
            Editable = false;
            TableRelation = "POS Shift";
            ToolTip = 'The cashier shift this sale was completed in. It is counted in the Z-Report of that shift.';
        }
        field(18; "Receipt Type"; Enum "POS Receipt Type")
        {
            Caption = 'Receipt Type';
            Editable = false;
            ToolTip = 'Sale, or Return for a return and refund. A return has negative quantities and amounts.';
        }
        field(19; "Return of Receipt No."; Code[20])
        {
            Caption = 'Return of Receipt No.';
            Editable = false;
            TableRelation = "POS Receipt Header";
            ToolTip = 'For a return, the sale that the items were returned from.';
        }
        field(27; "Return Reason"; Text[100])
        {
            Caption = 'Return Reason';
            Editable = false;
            ToolTip = 'The reason the administrator gave for the return.';
        }
        field(32; "Posted Credit Memo No."; Code[20])
        {
            Caption = 'Posted Credit Memo No.';
            Editable = false;
            ToolTip = 'The posted sales credit memo that the return created.';
        }

    }

    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
        key(Cashier; "Cashier ID", Status, "On Hold")
        {
        }
        key(ByStatus; Status, "Posting Date")
        {
            SumIndexFields = "Total Amount";
        }
        key(ByStore; "Store No.", Status, "Posting Date")
        {
            SumIndexFields = "Total Amount";
        }
        key(ByTerminal; "POS No.", Status, "Posting Date")
        {
            SumIndexFields = "Total Amount";
        }
        key(ByShift; "Shift No.", Status)
        {
            SumIndexFields = "Total Amount", "Discount Amount", "VAT Amount", "Change Amount";
        }
        key(ByShiftType; "Shift No.", Status, "Receipt Type")
        {
            SumIndexFields = "Total Amount";
        }
        key(ByReturnOf; "Return of Receipt No.")
        {
        }
    }

    trigger OnInsert()
    var
        POSSetup: Record "POS Setup";
        NoSeries: Codeunit "No. Series";
        POSSession: Codeunit "POS Session";
        LicenseMgt: Codeunit "POS License Management";
        ReceiptNos: Code[20];
    begin
        LicenseMgt.CheckLicense();
        POSSetup.GetSetup();
        // The terminal and store come from the signed-in session. A terminal can have its own receipt number series.
        "POS No." := POSSession.GetTerminalNo();
        "Store No." := POSSession.GetStoreNo();
        if "No." = '' then begin
            ReceiptNos := POSSession.GetReceiptNoSeries(POSSetup."Receipt Nos.");
            if ReceiptNos = '' then
                POSSetup.TestField("Receipt Nos.");
            "No." := NoSeries.GetNextNo(ReceiptNos, WorkDate());
        end;
        "Posting Date" := WorkDate();
        "Created At" := CurrentDateTime();
        "Cashier ID" := POSSession.GetCashierId();
        if "Customer No." = '' then
            Validate("Customer No.", POSSession.GetDefaultCustomerNo(POSSetup."Default Customer No."));
        if "Location Code" = '' then
            "Location Code" := POSSession.GetLocationCode(POSSetup."Default Location Code");
    end;

    trigger OnDelete()
    var
        ReceiptLine: Record "POS Receipt Line";
        ReceiptPayment: Record "POS Receipt Payment";
    begin
        if Status = Status::Posted then
            Error(CannotDeletePostedErr);
        ReceiptLine.SetRange("Receipt No.", "No.");
        ReceiptLine.DeleteAll();
        ReceiptPayment.SetRange("Receipt No.", "No.");
        ReceiptPayment.DeleteAll();
    end;

    var
        CannotDeletePostedErr: Label 'A posted receipt cannot be deleted.';
}
