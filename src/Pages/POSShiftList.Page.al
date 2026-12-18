page 50235 "POS Shift List"
{
    Caption = 'POS Shifts';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "POS Shift";
    SourceTableView = sorting("Shift No.") order(descending);
    CardPageId = "POS Shift Card";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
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
                    StyleExpr = StatusStyle;
                }
                field("Opened By"; Rec."Opened By")
                {
                    ApplicationArea = All;
                }
                field("Opened At"; Rec."Opened At")
                {
                    ApplicationArea = All;
                }
                field("Opening Cash"; Rec."Opening Cash")
                {
                    ApplicationArea = All;
                }
                field("Total Sales"; Rec."Total Sales")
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
                    StyleExpr = DifferenceStyle;
                }
                field("Closed By"; Rec."Closed By")
                {
                    ApplicationArea = All;
                }
                field("Closed At"; Rec."Closed At")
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
                ToolTip = 'Print the Z-Report of the selected shift. For a shift that is still open it is an X-Report: the same figures so far.';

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
                ToolTip = 'See the receipts that were sold in the selected shift.';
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
        // An open shift has no stored totals yet; they are worked out live from its receipts.
        if Rec.Status = Rec.Status::Open then
            Rec.CalcTotals();
        XReportAvailable := Rec.Status = Rec.Status::Open;
        StatusStyle := 'Standard';
        if Rec.Status = Rec.Status::Open then
            StatusStyle := 'Favorable';
        DifferenceStyle := 'Standard';
        if (Rec.Status = Rec.Status::Closed) and (Rec."Cash Difference" <> 0) then
            DifferenceStyle := 'Unfavorable';
    end;

    var
        XReportAvailable: Boolean;
        StatusStyle: Text;
        DifferenceStyle: Text;
}
