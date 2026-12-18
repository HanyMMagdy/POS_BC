page 50227 "Delivery Role Center"
{
    Caption = 'Deliveries';
    PageType = RoleCenter;

    layout
    {
        area(RoleCenter)
        {
            group(Left)
            {
                ShowCaption = false;

                part(Activities; "Delivery Activities")
                {
                    Visible = ShowDelivery;
                    ApplicationArea = All;
                }
                part(ActiveOrders; "Delivery Active Orders")
                {
                    Visible = ShowDelivery;
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Creation)
        {
            action(NewSale)
            {
                ApplicationArea = All;
                Caption = 'New Sale';
                Image = NewSalesInvoice;
                RunObject = page "POS Register";
                ToolTip = 'Open the register and start a new sale.';
            }
            action(NewFromReceipt)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'New from POS Receipt';
                Image = NewDocument;
                RunObject = codeunit "New From Receipt Lookup";

                /*trigger OnAction()
                var
                    DeliveryActions: Codeunit "Delivery Actions";
                begin
                    DeliveryActions.NewFromReceiptLookup();
                end;*/
            }
            action(NewFromInvoice)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'New from Posted Invoice';
                Image = NewSalesInvoice;
                RunObject = codeunit "New From Invoice Lookup";

                /*trigger OnAction()
                var
                    DeliveryActions: Codeunit "Delivery Actions";
                begin
                    DeliveryActions.NewFromInvoiceLookup();
                end;*/
            }
        }
        area(Embedding)
        {
            action(AllOrders)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'Delivery Orders';
                RunObject = page "Delivery Orders";
            }
            action(NewOrders)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'Assigned Orders';
                RunObject = page "Delivery Orders";
                RunPageView = where(Status = filter(New | Assigned));
            }
            action(OnTheRoad)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'Out for Delivery';
                RunObject = page "Delivery Orders";
                RunPageView = where(Status = const("Out for Delivery"));
            }
            action(FailedOrders)
            {
                Visible = ShowDelivery;
                ApplicationArea = All;
                Caption = 'Failed Deliveries';
                RunObject = page "Delivery Orders";
                RunPageView = where(Status = const(Failed));
            }
        }
        area(Sections)
        {
            group(DeliveryOrders)
            {
                Visible = ShowDelivery;
                Caption = 'Delivery';
                Image = Travel;

                action(SectionOrders)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Orders';
                    RunObject = page "Delivery Orders";
                }
                action(SectionMine)
                {
                    ApplicationArea = All;
                    Caption = 'My Deliveries';
                    RunObject = page "My Deliveries";
                }
                action(SectionLog)
                {
                    ApplicationArea = All;
                    Caption = 'Status Log';
                    RunObject = page "Delivery Status Log";
                }
            }
            group(Related)
            {
                Visible = ShowDelivery;
                Caption = 'Related';
                Image = Sales;

                action(SectionReceipts)
                {
                    ApplicationArea = All;
                    Caption = 'POS Receipts';
                    RunObject = page "POS Receipts";
                    RunPageView = where(Status = const(Posted));
                }
                action(SectionInvoices)
                {
                    ApplicationArea = All;
                    Caption = 'Posted Sales Invoices';
                    RunObject = page "Posted Sales Invoices";
                }
                action(Drivers)
                {
                    ApplicationArea = All;
                    Caption = 'Drivers';
                    RunObject = page "Delivery Drivers";
                }
                action(SectionCustomers)
                {
                    ApplicationArea = All;
                    Caption = 'Clients';
                    RunObject = page "Delivery Client List";
                }
            }
            group(Setup)
            {
                Caption = 'Delivery Setup';
                Image = Setup;

                action(SectionSetup)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Setup';
                    RunObject = page "Delivery Setup";
                }
                action(SectionZones)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Zones';
                    RunObject = page "Delivery Zones";
                }
                action(SectionDrivers)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Drivers';
                    RunObject = page "Delivery Drivers";
                }
                action(POSTerminal)
                {
                    ApplicationArea = All;
                    Caption = 'POS Terminal';
                    RunObject = page "POS Terminal List";
                }
                action(POSStore)
                {
                    ApplicationArea = All;
                    Caption = 'POS Store';
                    RunObject = page "POS Store List";
                    RunPageView = where("Store Type" = const(Delivery));
                }
                action(SectionUsers)
                {
                    ApplicationArea = All;
                    Caption = 'POS Users';
                    RunObject = page "POS Users";
                }
            }
        }

        area(Reporting)
        {
            group(DeliveryReports)
            {
                Visible = ShowDeliveryReports;
                Caption = 'Delivery reports';
                Image = Report;
                action(RptDeliveryOrder)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Order';
                    RunObject = report "Delivery Order";
                }
                action(RptRunSheet)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Run Sheet';
                    RunObject = report "Delivery Run Sheet";
                }
                action(RptStatusSummary)
                {
                    ApplicationArea = All;
                    Caption = 'Delivery Status Summary';
                    RunObject = report "Delivery Status Summary";
                }
                action(RptCODCollection)
                {
                    ApplicationArea = All;
                    Caption = 'COD Collection Report';
                    RunObject = report "COD Collection Report";
                }
                action(RptDriverCash)
                {
                    ApplicationArea = All;
                    Caption = 'Driver Cash Reconciliation';
                    RunObject = report "Driver Cash Reconciliation";
                }
            }
        }
    }

    /*trigger OnOpenPage()
    var
        FeatureMgt: Codeunit "POS Feature Management";
    begin
        ShowDelivery := FeatureMgt.IsEnabledForMenu(Enum::"POS Feature"::Delivery);
        ShowDeliveryReports := FeatureMgt.IsEnabledForMenu(Enum::"POS Feature"::DeliveryReports);
    end;*/

    var
        ShowDelivery: Boolean;
        ShowDeliveryReports: Boolean;
}
