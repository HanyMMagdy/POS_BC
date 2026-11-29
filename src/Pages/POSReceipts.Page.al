page 50203 "POS Receipts"
{
    Caption = 'POS Receipts';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "POS Receipt Header";
    CardPageId = "POS Receipt Card";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SourceTableView = sorting("No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Created At"; Rec."Created At")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Store No."; Rec."Store No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("POS No."; Rec."POS No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Cashier ID"; Rec."Cashier ID")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Customer No."; Rec."Customer No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Customer Name"; Rec."Customer Name")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field(Status; Rec.Status)
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field(IsRefund; IsRefund)
                {
                    ApplicationArea = All;
                    Caption = 'Refund';
                    StyleExpr = RowStyle;
                    ToolTip = 'Yes when this receipt is a return and refund of an earlier sale. These lines are shown in the Attention style.';
                }
                field("Receipt Type"; Rec."Receipt Type")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Return of Receipt No."; Rec."Return of Receipt No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Posted Credit Memo No."; Rec."Posted Credit Memo No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("On Hold"; Rec."On Hold")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field(Subtotal; Rec.Subtotal)
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                    Visible = false;
                }
                field("VAT Amount"; Rec."VAT Amount")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Total Amount"; Rec."Total Amount")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Amount Tendered"; Rec."Amount Tendered")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Change Amount"; Rec."Change Amount")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Posted Sales Invoice No."; Rec."Posted Sales Invoice No.")
                {
                    StyleExpr = RowStyle;
                    ApplicationArea = All;
                }
                field("Delivery Status"; Rec."Delivery Status")
                {
                    StyleExpr = RowStyle;
                    ToolTip = 'Specifies the value of the Delivery Status field.', Comment = '%';
                }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "POS Receipt Subform")
            {
                ApplicationArea = All;
                Caption = 'Lines';
                SubPageLink = "Receipt No." = field("No.");
            }
            part(Payments; "POS Receipt Payments Subform")
            {
                ApplicationArea = All;
                Caption = 'Payments';
                SubPageLink = "Receipt No." = field("No.");
            }
        }
    }



    actions
    {
        area(Processing)
        {
            action(OpenRegister)
            {
                ApplicationArea = All;
                Caption = 'Open Register';
                Image = NewSalesInvoice;
                RunObject = page "POS Register";
                ToolTip = 'Start a new sale at the register.';
            }
        }
        area(Navigation)
        {
            action(PostedInvoice)
            {
                ApplicationArea = All;
                Caption = 'Posted Sales Invoice';
                Image = PostedOrder;
                Enabled = Rec."Posted Sales Invoice No." <> '';
                ToolTip = 'Open the posted sales invoice created for this receipt.';

                trigger OnAction()
                var
                    SalesInvoiceHeader: Record "Sales Invoice Header";
                begin
                    if SalesInvoiceHeader.Get(Rec."Posted Sales Invoice No.") then
                        Page.Run(Page::"Posted Sales Invoice", SalesInvoiceHeader);
                end;
            }
            action(PostedCreditMemo)
            {
                ApplicationArea = All;
                Caption = 'Posted Sales Credit Memo';
                Image = PostedCreditMemo;
                Enabled = Rec."Posted Credit Memo No." <> '';
                ToolTip = 'Open the posted sales credit memo created for this return.';

                trigger OnAction()
                var
                    SalesCrMemoHeader: Record "Sales Cr.Memo Header";
                begin
                    if SalesCrMemoHeader.Get(Rec."Posted Credit Memo No.") then
                        Page.Run(Page::"Posted Sales Credit Memo", SalesCrMemoHeader);
                end;
            }
            action(ReturnsReport)
            {
                ApplicationArea = All;
                Caption = 'Returns and Refunds Report';
                Image = Report;
                RunObject = report "POS Returns and Refunds";
                ToolTip = 'Print every return and refund receipt for a period, store or cashier.';
            }
            action(ItemsSold)
            {
                ApplicationArea = All;
                Caption = 'Items Sold';
                Image = Item;
                RunObject = page "POS Sales Lines";
                ToolTip = 'See every item line sold through the POS.';
            }
            action(AllPayments)
            {
                ApplicationArea = All;
                Caption = 'Payments';
                Image = Payment;
                RunObject = page "POS Payments";
                ToolTip = 'See every payment taken at the registers.';
            }
            action(PrintInvoice)
            {
                Caption = 'Print Payment';
                ApplicationArea = All;
                Image = Print;
                //Enabled = Rec."Posted Sales Invoice No." <> '';
                ToolTip = 'Open the posted sales invoice created for this receipt.';

                trigger OnAction()
                var
                    POSRectHdr: Record "POS Receipt Header";
                    POSRecpt: Report "POS Receipt";
                begin
                    POSRectHdr.Reset();
                    POSRectHdr.SetRange("No.", Rec."No.");
                    if POSRectHdr.FindFirst() then begin
                        POSRecpt.SetTableView(POSRectHdr);
                        POSRecpt.Run();
                    end;
                end;
            }
        }
        area(Promoted)
        {
            actionref(OpenRegister_Promoted; OpenRegister)
            {
            }
            actionref(PostedInvoice_Promoted; PostedInvoice)
            {
            }
            actionref(PrintInvoice_Promoted; PrintInvoice)
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        //Rec.SetFilter("Posted Sales Invoice No.", '<>%1', '');
        // Empty receipts are hidden. A return has a negative total, so it must stay in the list.
        Rec.SetFilter("Total Amount", '<>%1', 0.00);
    end;

    trigger OnAfterGetRecord()
    begin
        IsRefund := Rec."Receipt Type" = Rec."Receipt Type"::Return;
        if IsRefund then
            RowStyle := 'Attention'
        else
            RowStyle := '';
    end;

    var
        IsRefund: Boolean;
        RowStyle: Text;
}
