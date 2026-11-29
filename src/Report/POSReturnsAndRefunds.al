/// <summary>
/// Every return and refund receipt: which sale it came from, the credit memo it posted, who did it, why, how it was paid back and how much.
/// Filter by date, store, terminal, cashier or customer. The refund amount is shown as a positive number.
/// </summary>
report 50215 "POS Returns and Refunds"
{
    Caption = 'POS Returns and Refunds';
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    DefaultRenderingLayout = LayoutName;

    dataset
    {
        dataitem(POSReceiptHeader; "POS Receipt Header")
        {
            RequestFilterFields = "Posting Date", "Store No.", "POS No.", "Cashier ID", "Customer No.";
            DataItemTableView = sorting("Posting Date", "No.") where("Receipt Type" = const(Return), Status = const(Posted));
            column(CompanyDisplayName; CompanyDisplayName)
            {
            }
            column(ReportFilters; ReportFilters)
            {
            }
            column(No; "No.")
            {
            }
            column(PostingDate; "Posting Date")
            {
            }
            column(ReturnOfReceiptNo; "Return of Receipt No.")
            {
            }
            column(StoreNo; "Store No.")
            {
            }
            column(POSNo; "POS No.")
            {
            }
            column(CashierID; "Cashier ID")
            {
            }
            column(CustomerName; "Customer Name")
            {
            }
            column(RefundMethod; RefundMethod)
            {
            }
            column(CreditMemoNo; "Posted Credit Memo No.")
            {
            }
            column(ReturnReason; "Return Reason")
            {
            }
            column(LineCount; "Line Count")
            {
            }
            column(RefundAmount; RefundAmount)
            {
            }

            trigger OnAfterGetRecord()
            var
                Payment: Record "POS Receipt Payment";
                PaymentMethod: Record "POS Payment Method";
            begin
                // The refund is shown as a positive amount; the receipt itself holds it as a negative total.
                RefundAmount := -"Total Amount";

                RefundMethod := '';
                Payment.SetRange("Receipt No.", "No.");
                if Payment.FindFirst() then
                    if PaymentMethod.Get(Payment."Payment Method Code") then
                        RefundMethod := PaymentMethod.Description
                    else
                        RefundMethod := Payment."Payment Method Code";
            end;
        }
    }

    rendering
    {
        layout(LayoutName)
        {
            Type = RDLC;
            LayoutFile = 'src\Report\Layout\POSReturnsAndRefunds.rdl';
        }
    }

    trigger OnPreReport()
    begin
        CompanyDisplayName := CompanyProperty.DisplayName();
        ReportFilters := POSReceiptHeader.GetFilters();
    end;

    var
        CompanyDisplayName: Text;
        ReportFilters: Text;
        RefundMethod: Text[50];
        RefundAmount: Decimal;
}
