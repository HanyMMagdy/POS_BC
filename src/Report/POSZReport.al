report 50214 "POS Z-Report"
{
    Caption = 'POS Z-Report';
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    DefaultRenderingLayout = ZReportLayout;

    dataset
    {
        dataitem(Shift; "POS Shift")
        {
            RequestFilterFields = "Shift No.", "Store No.", "Terminal No.", Status;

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

            trigger OnAfterGetRecord()
            begin
                StatusText := Format(Shift.Status);
                ReportTitle := ZReportTxt;
                OpenedAtText := Format(Shift."Opened At", 0, '<Day,2>/<Month,2>/<Year4> <Hours24,2>:<Minutes,2>');
                ClosedAtText := '';
                ClosingCashText := NotClosedTxt;
                CashDifferenceText := NotClosedTxt;
                if Shift.Status = Shift.Status::Closed then begin
                    ClosedAtText := Format(Shift."Closed At", 0, '<Day,2>/<Month,2>/<Year4> <Hours24,2>:<Minutes,2>');
                    ClosingCashText := Format(Shift."Closing Cash", 0, '<Precision,2:2><Standard Format,0>');
                    CashDifferenceText := Format(Shift."Cash Difference", 0, '<Precision,2:2><Standard Format,0>');
                end;
                // An open shift has no frozen totals yet: the report is then an X-Report with the figures so far.
                if Shift.Status = Shift.Status::Open then begin
                    Shift.CalcTotals();
                    ReportTitle := XReportTxt;
                end;
            end;
        }
    }

    rendering
    {
        layout(ZReportLayout)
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
        ZReportTxt: Label 'Z-Report';
        XReportTxt: Label 'X-Report (shift still open)';
        NotClosedTxt: Label '-';
}
