page 50237 "POS License"
{
    Caption = 'POS License';
    PageType = Card;
    ApplicationArea = None;
    UsageCategory = None;
    SourceTable = "POS License";
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    

    layout
    {
        area(Content)
        {
            group(State)
            {
                Caption = 'License';

                field(StatusText; StatusText)
                {
                    ApplicationArea = All;
                    Caption = 'Status';
                    Editable = false;
                    StyleExpr = StatusStyle;
                    ToolTip = 'Whether the POS may be used. When the license is expired, no one can sign in to the register or post sales.';
                }
                field(LicensedTo; LicensedTo)
                {
                    ApplicationArea = All;
                    Caption = 'Licensed To';
                    Editable = false;
                }
                field(ValidUntil; ValidUntil)
                {
                    ApplicationArea = All;
                    Caption = 'Valid Until';
                    Editable = false;
                    ToolTip = 'The last day the POS can be used. For a trial, the last day of the trial.';
                }
                field(DaysLeft; DaysLeft)
                {
                    ApplicationArea = All;
                    Caption = 'Days Left';
                    Editable = false;
                }
            }
            group(Environment)
            {
                Caption = 'This environment';

                field(TenantId; TenantId)
                {
                    ApplicationArea = All;
                    Caption = 'Tenant ID';
                    Editable = false;
                    ToolTip = 'Send this to your supplier to get a license key. A key only works for the tenant it was issued for.';
                }
                field(EnvironmentName; EnvironmentName)
                {
                    ApplicationArea = All;
                    Caption = 'Environment';
                    Editable = false;
                }
            }
            group(KeyInfo)
            {
                Caption = 'Last key imported';
                Visible = HasKey;

                field("Imported At"; Rec."Imported At")
                {
                    ApplicationArea = All;
                }
                field("Imported By"; Rec."Imported By")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SwitchOff)
            {
                Caption = 'Switch Off License Check';
                ApplicationArea = All;
                Image = Stop;
                Visible = not IsSuspended;
                ToolTip = 'Switch the license check off with a code from your supplier. The code says until when.';

                trigger OnAction()
                var
                    CodeDialog: Page "POS License Key Dialog";
                begin
                    CodeDialog.SetTitle(SwitchOffTitleTxt);
                    if CodeDialog.RunModal() <> Action::OK then
                        exit;
                    LicenseMgt.SwitchOff(CodeDialog.GetKeyText());
                    Message(SwitchedOffMsg);
                    Rec.Get();
                    Refresh();
                    CurrPage.Update(false);
                end;
            }
            action(SwitchOn)
            {
                Caption = 'Switch On License Check';
                ApplicationArea = All;
                Image = Start;
                Visible = IsSuspended;
                ToolTip = 'Put the license check back on. The POS then needs a valid license key or trial again.';

                trigger OnAction()
                begin
                    LicenseMgt.SwitchOn();
                    Rec.Get();
                    Refresh();
                    CurrPage.Update(false);
                end;
            }
            action(ImportKey)
            {
                Caption = 'Import License Key';
                ApplicationArea = All;
                Image = Import;
                ToolTip = 'Paste the license key you received from your supplier. It is checked before it is accepted.';

                trigger OnAction()
                var
                    KeyDialog: Page "POS License Key Dialog";
                begin
                    if KeyDialog.RunModal() <> Action::OK then
                        exit;
                    LicenseMgt.ImportKey(KeyDialog.GetKeyText());
                    Message(KeyAcceptedMsg);
                    Rec.Get();
                    Refresh();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            actionref(ImportKey_Promoted; ImportKey)
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        if not Rec.Get() then begin
            Rec.Init();
            Rec.Insert();
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Refresh();
    end;

    var
        LicenseMgt: Codeunit "POS License Management";
        StatusText: Text;
        StatusStyle: Text;
        LicensedTo: Text[100];
        ValidUntil: Date;
        DaysLeft: Integer;
        TenantId: Text;
        EnvironmentName: Text;
        HasKey: Boolean;
        IsSuspended: Boolean;
        SwitchOffTitleTxt: Label 'Switch Off License Check';
        SwitchedOffMsg: Label 'The license check is switched off until the date in the code.';
        KeyAcceptedMsg: Label 'The license key was accepted.';

    local procedure Refresh()
    var
        Status: Enum "POS License Status";
        EnvironmentInformation: Codeunit "Environment Information";
    begin
        LicenseMgt.Reset();
        LicenseMgt.GetInfo(Status, LicensedTo, ValidUntil, DaysLeft);
        StatusText := Format(Status);
        StatusStyle := 'Unfavorable';
        if Status in [Status::Valid, Status::Trial] then
            StatusStyle := 'Favorable';
        if (Status = Status::Valid) and (DaysLeft <= 30) then
            StatusStyle := 'Ambiguous';
        if Status = Status::Suspended then
            StatusStyle := 'Ambiguous';
        IsSuspended := Status = Status::Suspended;
        TenantId := LicenseMgt.GetTenantId();
        EnvironmentName := EnvironmentInformation.GetEnvironmentName();
        HasKey := Rec."License Key" <> '';
    end;
}
