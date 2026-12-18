/// <summary>
/// The features switched on or off for one user. A user with no row for a feature has it on.
/// A feature is available to a user only when it is on in POS Features (everyone) and on here (this user).
/// The register uses the POS user name; the role-center menus use the Business Central user ID.
/// </summary>
table 50227 "POS User Feature"
{
    Caption = 'POS User Feature';
    DataClassification = CustomerContent;
    LookupPageId = "POS User Features";
    DrillDownPageId = "POS User Features";

    fields
    {
        field(1; "User ID"; Code[50])
        {
            Caption = 'User ID';
            Editable = false;
            ToolTip = 'The POS user name (register) or Business Central user ID (role-center menus).';
        }
        field(2; Feature; Enum "POS Feature")
        {
            Caption = 'Feature';
            Editable = false;
        }
        field(3; Enabled; Boolean)
        {
            Caption = 'Enabled';
            InitValue = true;
            ToolTip = 'Switch the feature on or off for this user.';
        }
    }

    keys
    {
        key(PK; "User ID", Feature)
        {
            Clustered = true;
        }
    }
}
