/// <summary>One row per POS feature with its on / off switch. A feature with no row is on.</summary>
table 50226 "POS Feature Setup"
{
    Caption = 'POS Feature Setup';
    DataClassification = CustomerContent;
    LookupPageId = "POS Features";
    DrillDownPageId = "POS Features";

    fields
    {
        field(1; Feature; Enum "POS Feature")
        {
            Caption = 'Feature';
            Editable = false;
        }
        field(2; Enabled; Boolean)
        {
            Caption = 'Enabled';
            InitValue = true;
            ToolTip = 'Switch the feature on or off. A feature that is off is hidden in the register and the menus, and the register refuses it.';
        }
        field(3; Description; Text[150])
        {
            Caption = 'Description';
            Editable = false;
        }
        field(4; "Used In"; Text[150])
        {
            Caption = 'Used In';
            Editable = false;
        }
    }

    keys
    {
        key(PK; Feature)
        {
            Clustered = true;
        }
    }
}
