page 50239 "POS Features"
{
    Caption = 'POS Features';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "POS Feature Setup";
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting(Feature);

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(Feature; Rec.Feature)
                {
                    ApplicationArea = All;
                    ToolTip = 'The part of the POS.';
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'What the feature does.';
                }
                field("Used In"; Rec."Used In")
                {
                    ApplicationArea = All;
                    ToolTip = 'Where the feature shows up.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UserFeatures)
            {
                ApplicationArea = All;
                Caption = 'Features per User';
                Image = UserSetup;
                RunObject = page "POS User Features";
                ToolTip = 'Switch features on or off for single users. A feature that is off here is off for everyone.';
            }
            action(EnableAll)
            {
                ApplicationArea = All;
                Caption = 'Enable All';
                Image = Approve;
                ToolTip = 'Switch every feature on.';

                trigger OnAction()
                var
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    FeatureMgt.SetAll(true);
                    CurrPage.Update(false);
                end;
            }
            action(DisableAll)
            {
                ApplicationArea = All;
                Caption = 'Disable All';
                Image = Cancel;
                ToolTip = 'Switch every feature off. The register then only sells.';

                trigger OnAction()
                var
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    if not Confirm(DisableAllQst) then
                        exit;
                    FeatureMgt.SetAll(false);
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            actionref(UserFeatures_Promoted; UserFeatures)
            {
            }
            actionref(EnableAll_Promoted; EnableAll)
            {
            }
            actionref(DisableAll_Promoted; DisableAll)
            {
            }
        }
    }

    trigger OnOpenPage()
    var
        FeatureMgt: Codeunit "POS Feature Management";
    begin
        FeatureMgt.EnsureRecords();
    end;

    var
        DisableAllQst: Label 'Switch every POS feature off? The register will only sell, and the menus are reduced. You can switch them on again here.';
}
