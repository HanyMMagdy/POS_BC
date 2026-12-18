page 50241 "Cons. Companies"
{
    Caption = 'Consolidation Companies';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "Cons. Company";
    SourceTableView = sorting("Sort Order");

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Company Name"; Rec."Company Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the company whose G/L data is read by the consolidation matrix.';
                }
                field("Display Name"; Rec."Display Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the column caption shown for this company. If empty, the company name is used.';
                }
                field("Include in Matrix"; Rec."Include in Matrix")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this company is a column in the consolidation matrix.';
                }
                field("Sort Order"; Rec."Sort Order")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the order of the company columns, lowest first.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LoadCompanies)
            {
                ApplicationArea = All;
                Caption = 'Load Companies';
                Image = Refresh;
                ToolTip = 'Adds every company of this environment that is not in the list yet.';

                trigger OnAction()
                begin
                    Rec.LoadMissingCompanies();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            actionref(LoadCompanies_Promoted; LoadCompanies)
            {
            }
        }
    }
}
