table 50215 "Cons. Company"
{
    Caption = 'Consolidation Company';
    DataClassification = OrganizationIdentifiableInformation;

    fields
    {
        field(1; "Company Name"; Text[30])
        {
            Caption = 'Company Name';
            NotBlank = true;
            TableRelation = Company.Name;
        }
        field(2; "Display Name"; Text[30])
        {
            Caption = 'Column Caption';
        }
        field(3; "Include in Matrix"; Boolean)
        {
            Caption = 'Include';
            InitValue = true;
        }
        field(4; "Sort Order"; Integer)
        {
            Caption = 'Sort Order';
        }
    }

    keys
    {
        key(PK; "Company Name")
        {
            Clustered = true;
        }
        key(Sort; "Sort Order")
        {
        }
    }

    procedure LoadMissingCompanies()
    var
        Company: Record Company;
        ConsCompany: Record "Cons. Company";
        NextOrder: Integer;
    begin
        ConsCompany.SetCurrentKey("Sort Order");
        if ConsCompany.FindLast() then
            NextOrder := ConsCompany."Sort Order";
        ConsCompany.Reset();

        if Company.FindSet() then
            repeat
                if not ConsCompany.Get(Company.Name) then begin
                    NextOrder += 10;
                    ConsCompany.Init();
                    ConsCompany."Company Name" := Company.Name;
                    ConsCompany."Display Name" := CopyStr(Company."Display Name", 1, MaxStrLen(ConsCompany."Display Name"));
                    ConsCompany."Include in Matrix" := true;
                    ConsCompany."Sort Order" := NextOrder;
                    ConsCompany.Insert();
                end;
            until Company.Next() = 0;
    end;
}
