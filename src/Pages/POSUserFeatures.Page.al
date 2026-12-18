page 50240 "POS User Features"
{
    Caption = 'POS User Features';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "POS User Feature";
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting("User ID", Feature);
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("User ID"; Rec."User ID")
                {
                    ApplicationArea = All;
                }
                field(Feature; Rec.Feature)
                {
                    ApplicationArea = All;
                }
                field(Enabled; Rec.Enabled)
                {
                    ApplicationArea = All;
                }
                field(GlobalStatus; GlobalStatus)
                {
                    ApplicationArea = All;
                    Caption = 'For Everyone';
                    Editable = false;
                    StyleExpr = GlobalStyle;
                    ToolTip = 'The switch in POS Features. A feature that is off there is off for every user, whatever is set here.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddPOSUser)
            {
                ApplicationArea = All;
                Caption = 'Add POS User';
                Image = User;
                ToolTip = 'Choose a POS user to set up. The register uses the POS user name.';

                trigger OnAction()
                var
                    POSUser: Record "POS User";
                    POSUsersPage: Page "POS Users";
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    POSUsersPage.LookupMode(true);
                    if POSUsersPage.RunModal() = Action::LookupOK then begin
                        POSUsersPage.GetRecord(POSUser);
                        FeatureMgt.EnsureUserRecords(POSUser."User Name");
                        CurrPage.Update(false);
                    end;
                end;
            }
            action(AddBCUser)
            {
                ApplicationArea = All;
                Caption = 'Add Business Central User';
                Image = UserSetup;
                ToolTip = 'Choose a Business Central user to set up. The role-center menus (receipts, reports, catalog, finance, delivery) follow the Business Central user ID.';

                trigger OnAction()
                var
                    User: Record User;
                    UsersPage: Page Users;
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    UsersPage.LookupMode(true);
                    if UsersPage.RunModal() = Action::LookupOK then begin
                        UsersPage.GetRecord(User);
                        FeatureMgt.EnsureUserRecords(CopyStr(User."User Name", 1, 50));
                        CurrPage.Update(false);
                    end;
                end;
            }
            action(EnableAllForUser)
            {
                ApplicationArea = All;
                Caption = 'Enable All for This User';
                Image = Approve;
                ToolTip = 'Switch every feature on for the user of the selected line.';

                trigger OnAction()
                var
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    FeatureMgt.SetAllForUser(Rec."User ID", true);
                    CurrPage.Update(false);
                end;
            }
            action(DisableAllForUser)
            {
                ApplicationArea = All;
                Caption = 'Disable All for This User';
                Image = Cancel;
                ToolTip = 'Switch every feature off for the user of the selected line.';

                trigger OnAction()
                var
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    FeatureMgt.SetAllForUser(Rec."User ID", false);
                    CurrPage.Update(false);
                end;
            }
            action(CopyFromUser)
            {
                ApplicationArea = All;
                Caption = 'Copy from Another User';
                Image = Copy;
                ToolTip = 'Give the user of the selected line the same switches as another POS user.';

                trigger OnAction()
                var
                    POSUser: Record "POS User";
                    POSUsersPage: Page "POS Users";
                    FeatureMgt: Codeunit "POS Feature Management";
                begin
                    POSUsersPage.LookupMode(true);
                    if POSUsersPage.RunModal() = Action::LookupOK then begin
                        POSUsersPage.GetRecord(POSUser);
                        FeatureMgt.CopyUserFeatures(POSUser."User Name", Rec."User ID");
                        CurrPage.Update(false);
                    end;
                end;
            }
        }
        area(Promoted)
        {
            actionref(AddPOSUser_Promoted; AddPOSUser)
            {
            }
            actionref(AddBCUser_Promoted; AddBCUser)
            {
            }
            actionref(CopyFromUser_Promoted; CopyFromUser)
            {
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        FeatureMgt: Codeunit "POS Feature Management";
    begin
        if FeatureMgt.GlobalEnabled(Rec.Feature) then begin
            GlobalStatus := OnTxt;
            GlobalStyle := 'Favorable';
        end else begin
            GlobalStatus := OffTxt;
            GlobalStyle := 'Unfavorable';
        end;
    end;

    var
        GlobalStatus: Text;
        GlobalStyle: Text;
        OnTxt: Label 'On';
        OffTxt: Label 'Off - off for everyone';
}
