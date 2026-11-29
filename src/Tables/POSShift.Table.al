/// <summary>
/// One cashier shift on one terminal: the cash put in the drawer when the shift opened, the cash counted when it closed,
/// and the sales in between. The totals are worked out from the receipts of the shift while it is open and are frozen
/// when it is closed, so a closed shift is the Z-Report of that shift and never changes afterwards.
/// </summary>
table 50213 "POS Shift"
{
    Caption = 'POS Shift';
    DataClassification = CustomerContent;
    LookupPageId = "POS Shift List";
    DrillDownPageId = "POS Shift List";

    fields
    {
        field(1; "Shift No."; Integer)
        {
            Caption = 'Shift No.';
            AutoIncrement = true;
            Editable = false;
        }
        field(2; "Terminal No."; Code[20])
        {
            Caption = 'Terminal No.';
            Editable = false;
            TableRelation = "POS Terminal"."No.";
            ToolTip = 'The register the shift was worked on. A terminal has only one open shift at a time.';
        }
        field(3; "Store No."; Code[20])
        {
            Caption = 'Store No.';
            Editable = false;
            TableRelation = "POS Store"."No.";
        }
        field(4; Status; Enum "POS Shift Status")
        {
            Caption = 'Status';
            Editable = false;
        }
        field(5; "Opened By"; Code[50])
        {
            Caption = 'Opened By';
            Editable = false;
        }
        field(6; "Opened At"; DateTime)
        {
            Caption = 'Opened At';
            Editable = false;
        }
        field(7; "Opening Cash"; Decimal)
        {
            Caption = 'Opening Cash';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'The cash (float) in the drawer when the shift was opened.';
        }
        field(8; "Closed By"; Code[50])
        {
            Caption = 'Closed By';
            Editable = false;
        }
        field(9; "Closed At"; DateTime)
        {
            Caption = 'Closed At';
            Editable = false;
        }
        field(10; "Closing Cash"; Decimal)
        {
            Caption = 'Closing Cash (Counted)';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'The cash counted in the drawer when the shift was closed.';
        }
        field(11; "Cash Sales"; Decimal)
        {
            Caption = 'Cash Sales';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'Cash taken for sales in this shift, after the change given back.';
        }
        field(12; "Card Sales"; Decimal)
        {
            Caption = 'Card Sales';
            Editable = false;
            AutoFormatType = 1;
        }
        field(13; "Other Sales"; Decimal)
        {
            Caption = 'Other Sales';
            Editable = false;
            AutoFormatType = 1;
        }
        field(14; "Expected Cash"; Decimal)
        {
            Caption = 'Expected Cash';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'Opening cash plus cash sales: what should be in the drawer.';
        }
        field(15; "Cash Difference"; Decimal)
        {
            Caption = 'Cash Difference';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'Counted cash minus expected cash. Negative means cash is missing, positive means there is too much.';
        }
        field(16; "Receipt Count"; Integer)
        {
            Caption = 'Receipts';
            Editable = false;
        }
        field(17; "Total Sales"; Decimal)
        {
            Caption = 'Total Sales';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'The total of all completed receipts of the shift, including VAT.';
        }
        field(18; "Discount Amount"; Decimal)
        {
            Caption = 'Discounts Given';
            Editable = false;
            AutoFormatType = 1;
        }
        field(19; "VAT Amount"; Decimal)
        {
            Caption = 'VAT Amount';
            Editable = false;
            AutoFormatType = 1;
        }
        field(20; "Change Given"; Decimal)
        {
            Caption = 'Change Given';
            Editable = false;
            AutoFormatType = 1;
        }
        field(21; Note; Text[250])
        {
            Caption = 'Note';
            ToolTip = 'A comment about the shift, for example the reason for a cash difference.';
        }
        field(22; "Return Count"; Integer)
        {
            Caption = 'Return Count';
            Editable = false;
            ToolTip = 'The number of returns (refunds) done in this shift.';
        }
        field(23; "Return Amount"; Decimal)
        {
            Caption = 'Return Amount';
            Editable = false;
            AutoFormatType = 1;
            ToolTip = 'The value of the returns done in this shift, as a negative number. It is already taken off Total Sales and the payment totals.';
        }
    }

    keys
    {
        key(PK; "Shift No.")
        {
            Clustered = true;
        }
        key(ByTerminal; "Terminal No.", Status)
        {
        }
        key(ByStore; "Store No.", "Opened At")
        {
        }
    }

    trigger OnDelete()
    begin
        Error(CannotDeleteErr);
    end;

    /// <summary>
    /// Works out receipts, sales by payment type and expected cash from the receipts of this shift.
    /// Only changes the record in memory; call Modify to keep it. Do not use on a closed shift: its totals are frozen.
    /// </summary>
    procedure CalcTotals()
    var
        Header: Record "POS Receipt Header";
    begin
        Header.SetCurrentKey("Shift No.", Status, "Receipt Type");
        Header.SetRange("Shift No.", "Shift No.");
        Header.SetRange(Status, Header.Status::Posted);
        // Receipt Count counts sales only; returns are counted on their own. Totals are net: a return is negative and takes itself off.
        Header.SetRange("Receipt Type", Header."Receipt Type"::Sale);
        "Receipt Count" := Header.Count();
        Header.SetRange("Receipt Type", Header."Receipt Type"::Return);
        "Return Count" := Header.Count();
        Header.CalcSums("Total Amount");
        "Return Amount" := Header."Total Amount";
        Header.SetRange("Receipt Type");
        Header.CalcSums("Total Amount", "Discount Amount", "VAT Amount", "Change Amount");
        "Total Sales" := Header."Total Amount";
        "Discount Amount" := Header."Discount Amount";
        "VAT Amount" := Header."VAT Amount";
        "Change Given" := Header."Change Amount";

        "Cash Sales" := SumPayments("Shift No.", Enum::"POS Payment Type"::Cash);
        "Card Sales" := SumPayments("Shift No.", Enum::"POS Payment Type"::Card);
        "Other Sales" := SumPayments("Shift No.", Enum::"POS Payment Type"::Other);
        "Expected Cash" := "Opening Cash" + "Cash Sales";
    end;

    /// <summary>What was taken with one payment method in this shift (after change).</summary>
    procedure PaymentMethodTotal(MethodCode: Code[10]): Decimal
    var
        Payment: Record "POS Receipt Payment";
    begin
        Payment.SetCurrentKey("Shift No.", "Payment Method Code");
        Payment.SetRange("Shift No.", "Shift No.");
        Payment.SetRange("Payment Method Code", MethodCode);
        Payment.CalcSums("Applied Amount");
        exit(Payment."Applied Amount");
    end;

    local procedure SumPayments(ShiftNo: Integer; PaymentType: Enum "POS Payment Type"): Decimal
    var
        Payment: Record "POS Receipt Payment";
    begin
        Payment.SetCurrentKey("Shift No.", "Payment Type");
        Payment.SetRange("Shift No.", ShiftNo);
        Payment.SetRange("Payment Type", PaymentType);
        Payment.CalcSums("Applied Amount");
        exit(Payment."Applied Amount");
    end;

    var
        CannotDeleteErr: Label 'A shift is the record of the cash handled at a register and cannot be deleted.';
}
