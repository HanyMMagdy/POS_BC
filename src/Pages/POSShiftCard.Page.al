page 50236 "POS Shift Card"
{
    Caption = 'POS Shift';
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "POS Shift";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';

                field("Shift No."; Rec."Shift No.")
                {
                    ApplicationArea = All;
                }
                field("Terminal No."; Rec."Terminal No.")
                {
                    ApplicationArea = All;
                }
                field("Store No."; Rec."Store No.")
                {
                    ApplicationArea = All;
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                }
                field("Opened By"; Rec."Opened By")
                {
                    ApplicationArea = All;
                }
                field("Opened At"; Rec."Opened At")
                {
                    ApplicationArea = All;
                }
                field("Closed By"; Rec."Closed By")
                {
                    ApplicationArea = All;
                }
                field("Closed At"; Rec."Closed At")
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;
                }
            }
            group(Cash)
            {
                Caption = 'Cash drawer';

                field("Opening Cash"; Rec."Opening Cash")
                {
                    ApplicationArea = All;
                }
                field("Cash Sales"; Rec."Cash Sales")
                {
                    ApplicationArea = All;
                }
                field("Expected Cash"; Rec."Expected Cash")
                {
                    ApplicationArea = All;
                }
                field("Closing Cash"; Rec."Closing Cash")
                {
                    ApplicationArea = All;
                }
                field("Cash Difference"; Rec."Cash Difference")
                {
                    ApplicationArea = All;
                }
            }
            group(Sales)
            {
                Caption = 'Sales';

                field("Receipt Count"; Rec."Receipt Count")
                {
                    ApplicationArea = All;
                }
                field("Return Count"; Rec."Return Count")
                {
                    ApplicationArea = All;
                }
                field("Return Amount"; Rec."Return Amount")
                {
                    ApplicationArea = All;
                }
                field("Total Sales"; Rec."Total Sales")
                {
                    ApplicationArea = All;
                }
                field("Card Sales"; Rec."Card Sales")
                {
                    ApplicationArea = All;
                }
                field("Other Sales"; Rec."Other Sales")
                {
                    ApplicationArea = All;
                }
                field("Discount Amount"; Rec."Discount Amount")
                {
                    ApplicationArea = All;
                }
                field("VAT Amount"; Rec."VAT Amount")
                {
                    ApplicationArea = All;
                }
                field("Change Given"; Rec."Change Given")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PrintZReport)
            {
                Caption = 'Z-Report';
                ApplicationArea = All;
                Image = Report;
                ToolTip = 'Print the Z-Report of this shift. For a shift that is still open it is an X-Report: the same figures so far.';

                trigger OnAction()
                var
                    Shift: Record "POS Shift";
                begin
                    Shift.SetRange("Shift No.", Rec."Shift No.");
                    Report.Run(Report::"POS Z-Report", true, false, Shift);
                end;
            }
            action(PrintXReport)
            {
                Caption = 'X-Report';
                ApplicationArea = All;
                Image = Report;
                Enabled = XReportAvailable;
                ToolTip = 'Print the X-Report of this shift: the figures so far, without closing the shift. Only for a shift that is still open.';

                trigger OnAction()
                var
                    Shift: Record "POS Shift";
                begin
                    Shift.SetRange("Shift No.", Rec."Shift No.");
                    Report.Run(Report::"POS X-Report", true, false, Shift);
                end;
            }
        }
        area(Navigation)
        {
            action(ShiftReceipts)
            {
                Caption = 'Receipts';
                ApplicationArea = All;
                Image = Document;
                RunObject = page "POS Receipts";
                RunPageLink = "Shift No." = field("Shift No.");
                ToolTip = 'See the receipts that were sold in this shift.';
            }
        }
        area(Promoted)
        {
            actionref(PrintXReport_Promoted; PrintXReport)
            {
            }
            actionref(PrintZReport_Promoted; PrintZReport)
            {
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        // Totals of an open shift are worked out live; a closed shift shows what was frozen when it was closed.
        if Rec.Status = Rec.Status::Open then
            Rec.CalcTotals();
        XReportAvailable := Rec.Status = Rec.Status::Open;
    end;

    var
        XReportAvailable: Boolean;
}
