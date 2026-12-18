report 50216 "Consolidation Matrix Report"
{
    Caption = 'Consolidation Matrix';
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    DefaultRenderingLayout = MatrixLayout;

    dataset
    {
        dataitem(MatrixLine; "Cons. Matrix Buffer")
        {
            UseTemporary = true;

            column(AccountNo; "Account No.")
            {
            }
            column(AccountName; "Account Name")
            {
            }
            column(AccountType; "Account Type")
            {
            }
            column(Indentation; Indentation)
            {
            }
            column(CompanyName; "Company Name")
            {
            }
            column(CompanyCaption; "Company Caption")
            {
            }
            column(CompanySort; "Company Sort")
            {
            }
            column(Debit; "Debit Amount")
            {
            }
            column(Credit; "Credit Amount")
            {
            }
            column(Net; "Net Change")
            {
            }
            column(ShowDebit; ShowDebit)
            {
            }
            column(ShowCredit; ShowCredit)
            {
            }
            column(ShowNet; ShowNet)
            {
            }
            column(FilterText; FilterText)
            {
            }

            trigger OnPreDataItem()
            begin
                ConsMgt.SetFilters(FromDate, ToDate, AccountNoFilter, StatementFilter, PostingOnly, HideEmptyRows, Dim1Filter, Dim2Filter, BusinessUnitFilter);
                ConsMgt.FillBuffer(MatrixLine);
                FilterText := ConsMgt.GetFilterText();
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Filters)
                {
                    Caption = 'Filters';
                    field(FromDateCtrl; FromDate)
                    {
                        ApplicationArea = All;
                        Caption = 'From Date';
                        ToolTip = 'Specifies the first posting date. Leave empty to get the balance to date.';
                    }
                    field(ToDateCtrl; ToDate)
                    {
                        ApplicationArea = All;
                        Caption = 'To Date';
                        ToolTip = 'Specifies the last posting date.';
                    }
                    field(AccountNoFilterCtrl; AccountNoFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'G/L Account No. Filter';
                        ToolTip = 'Specifies a filter on the G/L account numbers, for example 1000..1999.';
                    }
                    field(StatementFilterCtrl; StatementFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'Income/Balance';
                        ToolTip = 'Specifies whether to show income statement accounts, balance sheet accounts or both.';
                    }
                    field(PostingOnlyCtrl; PostingOnly)
                    {
                        ApplicationArea = All;
                        Caption = 'Posting Accounts Only';
                        ToolTip = 'Specifies that headings and totaling accounts are left out.';
                    }
                    field(HideEmptyRowsCtrl; HideEmptyRows)
                    {
                        ApplicationArea = All;
                        Caption = 'Hide Empty Rows';
                        ToolTip = 'Specifies that accounts without amounts in any company are left out.';
                    }
                    field(Dim1FilterCtrl; Dim1Filter)
                    {
                        ApplicationArea = All;
                        Caption = 'Global Dimension 1 Filter';
                        ToolTip = 'Specifies a Global Dimension 1 code filter.';
                    }
                    field(Dim2FilterCtrl; Dim2Filter)
                    {
                        ApplicationArea = All;
                        Caption = 'Global Dimension 2 Filter';
                        ToolTip = 'Specifies a Global Dimension 2 code filter.';
                    }
                    field(BusinessUnitFilterCtrl; BusinessUnitFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'Business Unit Filter';
                        ToolTip = 'Specifies a business unit code filter.';
                    }
                }
                group(Columns)
                {
                    Caption = 'Columns';
                    field(ShowDebitCtrl; ShowDebit)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Debit';
                        ToolTip = 'Specifies that a Debit column is printed for every company.';
                    }
                    field(ShowCreditCtrl; ShowCredit)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Credit';
                        ToolTip = 'Specifies that a Credit column is printed for every company.';
                    }
                    field(ShowNetCtrl; ShowNet)
                    {
                        ApplicationArea = All;
                        Caption = 'Show Net Change';
                        ToolTip = 'Specifies that a Net Change column is printed for every company. Negative values have a red background.';
                    }
                }
            }
        }
    }

    rendering
    {
        layout(MatrixLayout)
        {
            Type = RDLC;
            LayoutFile = 'src/Report/ConsolidationMatrix.rdlc';
            Caption = 'Consolidation Matrix (RDLC)';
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
        FilterText: Text;
        FiltersSet: Boolean;

    trigger OnInitReport()
    begin
        if FiltersSet then
            exit;
        FromDate := CalcDate('<-CY>', WorkDate());
        ToDate := WorkDate();
        ShowDebit := true;
        ShowCredit := true;
        ShowNet := true;
    end;

    procedure SetFilters(NewFromDate: Date; NewToDate: Date; NewAccountNoFilter: Text; NewStatementFilter: Enum "Cons. Statement Filter"; NewPostingOnly: Boolean; NewHideEmptyRows: Boolean; NewDim1Filter: Text; NewDim2Filter: Text; NewBusinessUnitFilter: Text; NewShowDebit: Boolean; NewShowCredit: Boolean; NewShowNet: Boolean)
    begin
        FromDate := NewFromDate;
        ToDate := NewToDate;
        AccountNoFilter := NewAccountNoFilter;
        StatementFilter := NewStatementFilter;
        PostingOnly := NewPostingOnly;
        HideEmptyRows := NewHideEmptyRows;
        Dim1Filter := NewDim1Filter;
        Dim2Filter := NewDim2Filter;
        BusinessUnitFilter := NewBusinessUnitFilter;
        ShowDebit := NewShowDebit;
        ShowCredit := NewShowCredit;
        ShowNet := NewShowNet;
        FiltersSet := true;
    end;
}
