page 50242 "Consolidation Matrix"
{
    Caption = 'Consolidation Matrix';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = ReportsAndAnalysis;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                Caption = 'Filters';
                group(PeriodGroup)
                {
                    ShowCaption = false;
                    field(FromDateCtrl; FromDate)
                    {
                        ApplicationArea = All;
                        Caption = 'From Date';
                        ToolTip = 'Specifies the first posting date. Leave empty to get the balance to date.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(ToDateCtrl; ToDate)
                    {
                        ApplicationArea = All;
                        Caption = 'To Date';
                        ToolTip = 'Specifies the last posting date.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                }
                group(AccountGroup)
                {
                    ShowCaption = false;
                    field(AccountNoFilterCtrl; AccountNoFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'G/L Account No. Filter';
                        ToolTip = 'Specifies a filter on the G/L account numbers, for example 1000..1999.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(StatementFilterCtrl; StatementFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'Income/Balance';
                        ToolTip = 'Specifies whether to show income statement accounts, balance sheet accounts or both.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(PostingOnlyCtrl; PostingOnly)
                    {
                        ApplicationArea = All;
                        Caption = 'Posting Accounts Only';
                        ToolTip = 'Specifies that headings and totaling accounts are left out.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(HideEmptyRowsCtrl; HideEmptyRows)
                    {
                        ApplicationArea = All;
                        Caption = 'Hide Empty Rows';
                        ToolTip = 'Specifies that accounts without amounts in any company are left out.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                }
                group(DimensionGroup)
                {
                    ShowCaption = false;
                    field(Dim1FilterCtrl; Dim1Filter)
                    {
                        ApplicationArea = All;
                        Caption = 'Global Dimension 1 Filter';
                        ToolTip = 'Specifies a Global Dimension 1 code filter. The codes are looked up in each company.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(Dim2FilterCtrl; Dim2Filter)
                    {
                        ApplicationArea = All;
                        Caption = 'Global Dimension 2 Filter';
                        ToolTip = 'Specifies a Global Dimension 2 code filter. The codes are looked up in each company.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                    field(BusinessUnitFilterCtrl; BusinessUnitFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'Business Unit Filter';
                        ToolTip = 'Specifies a business unit code filter.';

                        trigger OnValidate()
                        begin
                            RefreshMatrix();
                        end;
                    }
                }
                group(ColumnsGroup)
                {
                    ShowCaption = false;
                    field(ShowDebitCtrl; ShowDebit)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Debit';
                        ToolTip = 'Specifies that a Debit column is shown for every company.';

                        trigger OnValidate()
                        begin
                            CurrPage.Grid.SetColumns(ShowDebit, ShowCredit, ShowNet);
                        end;
                    }
                    field(ShowCreditCtrl; ShowCredit)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Credit';
                        ToolTip = 'Specifies that a Credit column is shown for every company.';

                        trigger OnValidate()
                        begin
                            CurrPage.Grid.SetColumns(ShowDebit, ShowCredit, ShowNet);
                        end;
                    }
                    field(ShowNetCtrl; ShowNet)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Net Change';
                        ToolTip = 'Specifies that a Net Change (Debit minus Credit) column is shown for every company. Negative values are red.';

                        trigger OnValidate()
                        begin
                            CurrPage.Grid.SetColumns(ShowDebit, ShowCredit, ShowNet);
                        end;
                    }
                }
            }
            usercontrol(Grid; "Cons. Matrix Grid")
            {
                ApplicationArea = All;

                trigger ControlReady()
                begin
                    IsReady := true;
                    RefreshMatrix();
                end;

                trigger CellClicked(CompanyName: Text; AccountNo: Text)
                begin
                    ConsMgt.DrillDown(CopyStr(CompanyName, 1, 30), CopyStr(AccountNo, 1, 20));
                end;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RefreshAction)
            {
                ApplicationArea = All;
                Caption = 'Refresh';
                Image = Refresh;
                ToolTip = 'Reads the figures again from all included companies.';

                trigger OnAction()
                begin
                    RefreshMatrix();
                end;
            }
            action(PrintAction)
            {
                ApplicationArea = All;
                Caption = 'Print';
                Image = Print;
                ToolTip = 'Prints the consolidation matrix as a report with the current filters.';

                trigger OnAction()
                var
                    ConsReport: Report "Consolidation Matrix Report";
                begin
                    ConsReport.SetFilters(FromDate, ToDate, AccountNoFilter, StatementFilter, PostingOnly, HideEmptyRows, Dim1Filter, Dim2Filter, BusinessUnitFilter, ShowDebit, ShowCredit, ShowNet);
                    ConsReport.RunModal();
                end;
            }
            action(CompaniesAction)
            {
                ApplicationArea = All;
                Caption = 'Companies';
                Image = Company;
                RunObject = page "Cons. Companies";
                ToolTip = 'Chooses which companies are columns of the matrix.';
            }
        }
        area(Promoted)
        {
            actionref(RefreshAction_Promoted; RefreshAction)
            {
            }
            actionref(PrintAction_Promoted; PrintAction)
            {
            }
            actionref(CompaniesAction_Promoted; CompaniesAction)
            {
            }
        }
    }

    var
        ConsMgt: Codeunit "Cons. Matrix Mgt.";
        FromDate: Date;
        ToDate: Date;
        AccountNoFilter: Text;
        StatementFilter: Enum "Cons. Statement Filter";
        PostingOnly: Boolean;
        HideEmptyRows: Boolean;
        Dim1Filter: Text;
        Dim2Filter: Text;
        BusinessUnitFilter: Text;
        ShowDebit: Boolean;
        ShowCredit: Boolean;
        ShowNet: Boolean;
        IsReady: Boolean;

    trigger OnOpenPage()
    begin
        FromDate := CalcDate('<-CY>', WorkDate());
        ToDate := WorkDate();
        ShowDebit := true;
        ShowCredit := true;
        ShowNet := true;
    end;

    local procedure RefreshMatrix()
    begin
        if not IsReady then
            exit;
        ConsMgt.SetFilters(FromDate, ToDate, AccountNoFilter, StatementFilter, PostingOnly, HideEmptyRows, Dim1Filter, Dim2Filter, BusinessUnitFilter);
        CurrPage.Grid.SetColumns(ShowDebit, ShowCredit, ShowNet);
        CurrPage.Grid.LoadMatrix(ConsMgt.BuildJson());
    end;
}
