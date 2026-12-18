/// <summary>
/// The on / off switches of the POS (see the POS Features page). A feature that has no row is on, so a new feature
/// never switches itself off. The register gets the switches in its session, hides what is off, and the server refuses it too.
/// </summary>
codeunit 50217 "POS Feature Management"
{
    var
        POSSession: Codeunit "POS Session";
        SwitchedOffErr: Label '%1 is switched off for you. An administrator can switch it on in POS Features or POS User Features.', Comment = '%1 = feature name';

    /// <summary>On for the signed-in user: on in POS Features (everyone) and on for this user.</summary>
    procedure IsEnabled(Feature: Enum "POS Feature"): Boolean
    begin
        if not GlobalEnabled(Feature) then
            exit(false);
        exit(UserEnabled(CurrentUserKey(), Feature));
    end;

    /// <summary>For the role-center menus: on in POS Features and on for the Business Central user ID, whoever is signed in to the register.</summary>
    procedure IsEnabledForMenu(Feature: Enum "POS Feature"): Boolean
    begin
        if not GlobalEnabled(Feature) then
            exit(false);
        exit(UserEnabled(CopyStr(UserId(), 1, 50), Feature));
    end;

    /// <summary>The switch in POS Features, which applies to every user.</summary>
    procedure GlobalEnabled(Feature: Enum "POS Feature"): Boolean
    var
        FeatureSetup: Record "POS Feature Setup";
    begin
        if not FeatureSetup.Get(Feature) then
            exit(true);   
        exit(FeatureSetup.Enabled);
    end;

    /// <summary>The switch of one user. A user with no row has the feature on.</summary>
    procedure UserEnabled(UserKey: Code[50]; Feature: Enum "POS Feature"): Boolean
    var
        UserFeature: Record "POS User Feature";
    begin
        if UserKey = '' then
            exit(true);
        if not UserFeature.Get(UserKey, Feature) then
            exit(true);
        exit(UserFeature.Enabled);
    end;

    /// <summary>The register user while someone is signed in to the register, else the Business Central user (role-center menus).</summary>
    local procedure CurrentUserKey(): Code[50]
    begin
        if POSSession.IsActive() then
            exit(POSSession.GetUserName());
        exit(CopyStr(UserId(), 1, 50));
    end;

    /// <summary>Adds a switched-on row for every feature the user has none for.</summary>
    procedure EnsureUserRecords(UserKey: Code[50])
    var
        UserFeature: Record "POS User Feature";
        Feature: Enum "POS Feature";
        Ordinal: Integer;
    begin
        if UserKey = '' then
            exit;
        foreach Ordinal in Enum::"POS Feature".Ordinals() do begin
            Feature := Enum::"POS Feature".FromInteger(Ordinal);
            if not UserFeature.Get(UserKey, Feature) then begin
                UserFeature.Init();
                UserFeature."User ID" := UserKey;
                UserFeature.Feature := Feature;
                UserFeature.Enabled := true;
                UserFeature.Insert();
            end;
        end;
    end;

    procedure SetAllForUser(UserKey: Code[50]; NewValue: Boolean)
    var
        UserFeature: Record "POS User Feature";
    begin
        EnsureUserRecords(UserKey);
        UserFeature.SetRange("User ID", UserKey);
        UserFeature.ModifyAll(Enabled, NewValue);
    end;

    /// <summary>Gives the target user the same switches as the source user.</summary>
    procedure CopyUserFeatures(SourceUser: Code[50]; TargetUser: Code[50])
    var
        SourceFeature: Record "POS User Feature";
        TargetFeature: Record "POS User Feature";
    begin
        if (SourceUser = '') or (TargetUser = '') or (SourceUser = TargetUser) then
            exit;
        EnsureUserRecords(SourceUser);
        EnsureUserRecords(TargetUser);
        SourceFeature.SetRange("User ID", SourceUser);
        if SourceFeature.FindSet() then
            repeat
                TargetFeature.Get(TargetUser, SourceFeature.Feature);
                TargetFeature.Enabled := SourceFeature.Enabled;
                TargetFeature.Modify();
            until SourceFeature.Next() = 0;
    end;

    procedure Require(Feature: Enum "POS Feature")
    begin
        if not IsEnabled(Feature) then
            Error(SwitchedOffErr, Format(Feature));
    end;

    /// <summary>Adds a row, switched on, for every feature that has none, and keeps the texts up to date.</summary>
    procedure EnsureRecords()
    var
        FeatureSetup: Record "POS Feature Setup";
        Feature: Enum "POS Feature";
        Ordinal: Integer;
    begin
        foreach Ordinal in Enum::"POS Feature".Ordinals() do begin
            Feature := Enum::"POS Feature".FromInteger(Ordinal);
            if not FeatureSetup.Get(Feature) then begin
                FeatureSetup.Init();
                FeatureSetup.Feature := Feature;
                FeatureSetup.Enabled := true;
                FeatureSetup.Description := CopyStr(GetDescription(Feature), 1, MaxStrLen(FeatureSetup.Description));
                FeatureSetup."Used In" := CopyStr(GetUsedIn(Feature), 1, MaxStrLen(FeatureSetup."Used In"));
                FeatureSetup.Insert();
            end else
                if (FeatureSetup.Description <> GetDescription(Feature)) or (FeatureSetup."Used In" <> GetUsedIn(Feature)) then begin
                    FeatureSetup.Description := CopyStr(GetDescription(Feature), 1, MaxStrLen(FeatureSetup.Description));
                    FeatureSetup."Used In" := CopyStr(GetUsedIn(Feature), 1, MaxStrLen(FeatureSetup."Used In"));
                    FeatureSetup.Modify();
                end;
        end;
    end;

    procedure SetAll(NewValue: Boolean)
    var
        FeatureSetup: Record "POS Feature Setup";
    begin
        EnsureRecords();
        FeatureSetup.ModifyAll(Enabled, NewValue);
    end;

    /// <summary>The switches the register needs, by name. Sent with every session answer.</summary>
    procedure ToJson(): JsonObject
    var
        Obj: JsonObject;
    begin
        Obj.Add('return', IsEnabled(Enum::"POS Feature"::Return));
        Obj.Add('hold', IsEnabled(Enum::"POS Feature"::Hold));
        Obj.Add('shifts', IsEnabled(Enum::"POS Feature"::Shifts));
        Obj.Add('discounts', IsEnabled(Enum::"POS Feature"::Discounts));
        Obj.Add('cancelSale', IsEnabled(Enum::"POS Feature"::CancelSale));
        Obj.Add('customer', IsEnabled(Enum::"POS Feature"::ChangeCustomer));
        Obj.Add('reprint', IsEnabled(Enum::"POS Feature"::ReprintLast));
        Obj.Add('delivery', IsEnabled(Enum::"POS Feature"::Delivery));
        exit(Obj);
    end;

    local procedure GetDescription(Feature: Enum "POS Feature"): Text
    begin
        case Feature of
            Feature::Return:
                exit('Return items of an earlier sale and refund them (administrator only).');
            Feature::Hold:
                exit('Put a sale on hold and recall it later.');
            Feature::Shifts:
                exit('Cashier shifts: open and close a shift, X-Report and Z-Report. When off, a sale does not need an open shift.');
            Feature::Discounts:
                exit('Give a discount on a sale line.');
            Feature::CancelSale:
                exit('Cancel the sale on the screen.');
            Feature::ChangeCustomer:
                exit('Choose another customer on a sale. When off, every sale uses the default customer.');
            Feature::ReprintLast:
                exit('Show and print the last receipt again.');
            Feature::Receipts:
                exit('Receipt lists, items sold and payments.');
            Feature::Reports:
                exit('The POS reports.');
            Feature::Delivery:
                exit('Delivery sales: delivery client, driver and delivery orders. When off, a delivery store sells like any other store.');
            Feature::DeliveryReports:
                exit('The delivery reports.');
            Feature::Catalog:
                exit('Items, item categories and customers.');
            Feature::Finance:
                exit('Posted invoices, ledger entries, bank accounts and chart of accounts.');
        end;
    end;

    local procedure GetUsedIn(Feature: Enum "POS Feature"): Text
    begin
        case Feature of
            Feature::Return:
                exit('Register button and screen, POS Returns and Refunds');
            Feature::Hold:
                exit('Register buttons, Receipts on Hold menu');
            Feature::Shifts:
                exit('Register Shift button, sales, Shifts menu');
            Feature::Discounts:
                exit('Register');
            Feature::CancelSale:
                exit('Register');
            Feature::ChangeCustomer:
                exit('Register');
            Feature::ReprintLast:
                exit('Register');
            Feature::Receipts:
                exit('POS role center menus and recent receipts');
            Feature::Reports:
                exit('POS role center report menus');
            Feature::Delivery:
                exit('Register, Deliveries role center');
            Feature::DeliveryReports:
                exit('Deliveries role center report menu');
            Feature::Catalog:
                exit('POS role center menus');
            Feature::Finance:
                exit('POS role center menus');
        end;
    end;
}
