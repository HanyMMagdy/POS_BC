report 50241 "POS X-Report"
{
    Caption = 'POS X-Report';
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    DefaultRenderingLayout = XReportLayout;

    dataset
    {
        dataitem(Shift; "POS Shift")
        {
            RequestFilterFields = "Shift No.", "Store No.", "Terminal No.";

            column(CompanyName; CompanyDisplayName)
            {
            }
            column(ShiftNo; "Shift No.")
            {
            }
            column(TerminalNo; "Terminal No.")
            {
            }
            column(StoreNo; "Store No.")
            {
            }
            column(StatusText; StatusText)
            {
            }
            column(ReportTitle; ReportTitle)
            {
            }
            column(OpenedBy; "Opened By")
            {
            }
            column(OpenedAtText; OpenedAtText)
            {
            }
            column(ClosedBy; "Closed By")
            {
            }
            column(ClosedAtText; ClosedAtText)
            {
            }
            column(OpeningCash; "Opening Cash")
            {
            }
            column(CashSales; "Cash Sales")
            {
            }
            column(ExpectedCash; "Expected Cash")
            {
            }
            column(ClosingCashText; ClosingCashText)
            {
            }
            column(CashDifferenceText; CashDifferenceText)
            {
            }
            column(ReceiptCount; "Receipt Count")
            {
            }
            column(TotalSales; "Total Sales")
            {
            }
            column(DiscountAmount; "Discount Amount")
            {
            }
            column(VATAmount; "VAT Amount")
            {
            }
            column(ChangeGiven; "Change Given")
            {
            }
            column(Note; Note)
            {
            }

            dataitem(Method; "POS Payment Method")
            {
                column(MethodCode; "Code")
                {
                }
                column(MethodDescription; Description)
                {
                }
                column(MethodType; MethodTypeText)
                {
                }
                column(MethodAmount; MethodAmount)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    MethodAmount := Shift.PaymentMethodTotal(Method.Code);
                    MethodTypeText := Format(Method.Type);
                    // Only the methods that were used in this shift are listed.
                    if MethodAmount = 0 then
                        CurrReport.Skip();
                end;
            }

            trigger OnPreDataItem()
            begin
                // An X-Report is only for a shift that is still open; a closed shift has its Z-Report.
                Shift.SetRange(Status, Shift.Status::Open);
                if Shift.IsEmpty() then
                    Error(NoOpenShiftErr);
            end;

            trigger OnAfterGetRecord()
            begin
                StatusText := Format(Shift.Status);
                ReportTitle := XReportTxt;
                OpenedAtText := Format(Shift."Opened At", 0, '<Day,2>/<Month,2>/<Year4> <Hours24,2>:<Minutes,2>');
                ClosedAtText := '';
                ClosingCashText := NotClosedTxt;
                CashDifferenceText := NotClosedTxt;
                // The shift is open: its figures are worked out from its receipts so far. Nothing is stored and nothing is closed.
                Shift.CalcTotals();
            end;
        }
    }

    rendering
    {
        layout(XReportLayout)
        {
            Type = RDLC;
            LayoutFile = 'src\Report\Layout\POSZReport.rdl';
        }
    }

    trigger OnPreReport()
    begin
        CompanyDisplayName := CompanyProperty.DisplayName();
    end;

    var
        CompanyDisplayName: Text;
        StatusText: Text;
        ReportTitle: Text;
        MethodTypeText: Text;
        OpenedAtText: Text;
        ClosedAtText: Text;
        ClosingCashText: Text;
        CashDifferenceText: Text;
        MethodAmount: Decimal;
        NoOpenShiftErr: Label 'There is no open shift to print an X-Report for. A closed shift has its Z-Report.';
        XReportTxt: Label 'X-Report (shift still open)';
        NotClosedTxt: Label '-';
}
