table 50216 "Cons. Matrix Buffer"
{
    Caption = 'Consolidation Matrix Buffer';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Account No."; Code[20])
        {
            Caption = 'G/L Account No.';
        }
        field(2; "Company Name"; Text[30])
        {
            Caption = 'Company Name';
        }
        field(3; "Account Name"; Text[100])
        {
            Caption = 'Name';
        }
        field(4; "Account Type"; Integer)
        {
            Caption = 'Account Type';
        }
        field(5; Indentation; Integer)
        {
            Caption = 'Indentation';
        }
        field(6; "Company Caption"; Text[30])
        {
            Caption = 'Company';
        }
        field(7; "Company Sort"; Integer)
        {
            Caption = 'Company Sort';
        }
        field(8; "Debit Amount"; Decimal)
        {
            Caption = 'Debit';
        }
        field(9; "Credit Amount"; Decimal)
        {
            Caption = 'Credit';
        }
        field(10; "Net Change"; Decimal)
        {
            Caption = 'Net Change';
        }
    }

    keys
    {
        key(PK; "Account No.", "Company Name")
        {
            Clustered = true;
        }
        key(Sort; "Account No.", "Company Sort")
        {
        }
    }
}
