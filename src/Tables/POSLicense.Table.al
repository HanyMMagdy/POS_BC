/// <summary>
/// The license key of the POS. One record for the whole environment (not per company).
/// The key is signed by the supplier and checked again every time the POS is used, so the other fields are only
/// a copy for display: changing them does not change the license.
/// </summary>
table 50214 "POS License"
{
    Caption = 'POS License';
    DataClassification = CustomerContent;
    DataPerCompany = false;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
        }
        field(2; "License Key"; Text[2048])
        {
            Caption = 'License Key';
            Editable = false;
        }
        field(3; "Licensed To"; Text[100])
        {
            Caption = 'Licensed To';
            Editable = false;
        }
        field(4; "Valid Until"; Date)
        {
            Caption = 'Valid Until';
            Editable = false;
        }
        field(5; "Imported At"; DateTime)
        {
            Caption = 'Imported At';
            Editable = false;
        }
        field(6; "Imported By"; Code[50])
        {
            Caption = 'Imported By';
            Editable = false;
        }
        field(7; "Switch Code"; Text[2048])
        {
            Caption = 'Switch-Off Code';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }
}
