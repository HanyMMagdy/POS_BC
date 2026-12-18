codeunit 50218 "Cons. Matrix Mgt."
{
    var
        FromDate: Date;
        ToDate: Date;
        AccountNoFilter: Text;
        StatementFilter: Enum "Cons. Statement Filter";
        PostingOnly: Boolean;
        HideEmptyRows: Boolean;
        Dim1Filter: Text;
        Dim2Filter: Text;
        BusinessUnitFilter: Text;
        MaxCompaniesErr: Label 'A maximum of %1 companies can be included in the matrix.', Comment = '%1 = maximum number of companies';
        PeriodTxt: Label 'Period: %1 .. %2', Comment = '%1 = from date, %2 = to date';
        AccountTxt: Label 'G/L Account No.: %1', Comment = '%1 = filter';
        PostingOnlyTxt: Label 'Posting accounts only';
        Dim1Txt: Label 'Global Dimension 1: %1', Comment = '%1 = filter';
        Dim2Txt: Label 'Global Dimension 2: %1', Comment = '%1 = filter';
        BusinessUnitTxt: Label 'Business Unit: %1', Comment = '%1 = filter';

    procedure SetFilters(NewFromDate: Date; NewToDate: Date; NewAccountNoFilter: Text; NewStatementFilter: Enum "Cons. Statement Filter"; NewPostingOnly: Boolean; NewHideEmptyRows: Boolean; NewDim1Filter: Text; NewDim2Filter: Text; NewBusinessUnitFilter: Text)
    begin
        FromDate := NewFromDate;
        ToDate := NewToDate;
        AccountNoFilter := NewAccountNoFilter;
        StatementFilter := NewStatementFilter;
        PostingOnly := NewPostingOnly;
        HideEmptyRows := NewHideEmptyRows;
        Dim1Filter := NewDim1Filter;
        Dim2Filter := NewDim2Filter;
        BusinessUnitFilter := NewBusinessUnitFilter;
    end;

    procedure BuildJson(): Text
    var
        TempCompany: Record "Cons. Company" temporary;
        TempAccount: Record "G/L Account" temporary;
        Root: JsonObject;
        CompanyObj: JsonObject;
        RowObj: JsonObject;
        FootObj: JsonObject;
        CompanyArr: JsonArray;
        RowArr: JsonArray;
        CellArr: JsonArray;
        FootCellArr: JsonArray;
        Pair: JsonArray;
        TotalPair: JsonArray;
        SumDebit: array[100] of Decimal;
        SumCredit: array[100] of Decimal;
        Debit: Decimal;
        Credit: Decimal;
        TotalDebit: Decimal;
        TotalCredit: Decimal;
        GrandDebit: Decimal;
        GrandCredit: Decimal;
        Idx: Integer;
        HasAmount: Boolean;
        Result: Text;
    begin
        LoadCompanies(TempCompany);
        if TempCompany.Count() > ArrayLen(SumDebit) then
            Error(MaxCompaniesErr, ArrayLen(SumDebit));

        TempCompany.SetCurrentKey("Sort Order");
        if TempCompany.FindSet() then
            repeat
                Clear(CompanyObj);
                CompanyObj.Add('name', TempCompany."Company Name");
                if TempCompany."Display Name" <> '' then
                    CompanyObj.Add('caption', TempCompany."Display Name")
                else
                    CompanyObj.Add('caption', TempCompany."Company Name");
                CompanyArr.Add(CompanyObj);
            until TempCompany.Next() = 0;

        if TempCompany.Count() > 0 then begin
            BuildAccountRows(TempAccount, TempCompany);

            if TempAccount.FindSet() then
                repeat
                    Clear(CellArr);
                    TotalDebit := 0;
                    TotalCredit := 0;
                    HasAmount := false;
                    Idx := 0;

                    TempCompany.FindSet();
                    repeat
                        Idx += 1;
                        CalcCell(TempCompany."Company Name", TempAccount."No.", Debit, Credit);
                        Clear(Pair);
                        Pair.Add(Debit);
                        Pair.Add(Credit);
                        CellArr.Add(Pair);

                        TotalDebit += Debit;
                        TotalCredit += Credit;
                        if (Debit <> 0) or (Credit <> 0) then
                            HasAmount := true;
                        if TempAccount."Account Type" = TempAccount."Account Type"::Posting then begin
                            SumDebit[Idx] += Debit;
                            SumCredit[Idx] += Credit;
                        end;
                    until TempCompany.Next() = 0;

                    if HasAmount or not HideEmptyRows then begin
                        Clear(RowObj);
                        RowObj.Add('no', TempAccount."No.");
                        RowObj.Add('name', TempAccount.Name);
                        RowObj.Add('type', TempAccount."Account Type".AsInteger());
                        RowObj.Add('indent', TempAccount.Indentation);
                        RowObj.Add('c', CellArr);
                        Clear(TotalPair);
                        TotalPair.Add(TotalDebit);
                        TotalPair.Add(TotalCredit);
                        RowObj.Add('t', TotalPair);
                        RowArr.Add(RowObj);
                    end;
                until TempAccount.Next() = 0;

            for Idx := 1 to TempCompany.Count() do begin
                Clear(Pair);
                Pair.Add(SumDebit[Idx]);
                Pair.Add(SumCredit[Idx]);
                FootCellArr.Add(Pair);
                GrandDebit += SumDebit[Idx];
                GrandCredit += SumCredit[Idx];
            end;
        end;

        Clear(TotalPair);
        TotalPair.Add(GrandDebit);
        TotalPair.Add(GrandCredit);
        FootObj.Add('c', FootCellArr);
        FootObj.Add('t', TotalPair);

        Root.Add('from', Format(FromDate));
        Root.Add('to', Format(ToDate));
        Root.Add('companies', CompanyArr);
        Root.Add('rows', RowArr);
        Root.Add('foot', FootObj);
        Root.WriteTo(Result);
        exit(Result);
    end;

    procedure FillBuffer(var Buffer: Record "Cons. Matrix Buffer" temporary)
    var
        TempCompany: Record "Cons. Company" temporary;
        TempAccount: Record "G/L Account" temporary;
        Debit: Decimal;
        Credit: Decimal;
        HasAmount: Boolean;
    begin
        Buffer.Reset();
        Buffer.DeleteAll();

        LoadCompanies(TempCompany);
        if TempCompany.IsEmpty() then
            exit;
        TempCompany.SetCurrentKey("Sort Order");
        BuildAccountRows(TempAccount, TempCompany);

        if TempAccount.FindSet() then
            repeat
                HasAmount := false;
                TempCompany.FindSet();
                repeat
                    CalcCell(TempCompany."Company Name", TempAccount."No.", Debit, Credit);
                    if (Debit <> 0) or (Credit <> 0) then
                        HasAmount := true;

                    Buffer.Init();
                    Buffer."Account No." := TempAccount."No.";
                    Buffer."Company Name" := TempCompany."Company Name";
                    Buffer."Account Name" := TempAccount.Name;
                    Buffer."Account Type" := TempAccount."Account Type".AsInteger();
                    Buffer.Indentation := TempAccount.Indentation;
                    if TempCompany."Display Name" <> '' then
                        Buffer."Company Caption" := TempCompany."Display Name"
                    else
                        Buffer."Company Caption" := TempCompany."Company Name";
                    Buffer."Company Sort" := TempCompany."Sort Order";
                    Buffer."Debit Amount" := Debit;
                    Buffer."Credit Amount" := Credit;
                    Buffer."Net Change" := Debit - Credit;
                    Buffer.Insert();
                until TempCompany.Next() = 0;

                if HideEmptyRows and not HasAmount then begin
                    Buffer.SetRange("Account No.", TempAccount."No.");
                    Buffer.DeleteAll();
                    Buffer.Reset();
                end;
            until TempAccount.Next() = 0;
    end;

    procedure GetFilterText(): Text
    var
        Result: Text;
    begin
        Result := StrSubstNo(PeriodTxt, Format(FromDate), Format(ToDate));
        if AccountNoFilter <> '' then
            Result += '   |   ' + StrSubstNo(AccountTxt, AccountNoFilter);
        if StatementFilter <> StatementFilter::All then
            Result += '   |   ' + Format(StatementFilter);
        if PostingOnly then
            Result += '   |   ' + PostingOnlyTxt;
        if Dim1Filter <> '' then
            Result += '   |   ' + StrSubstNo(Dim1Txt, Dim1Filter);
        if Dim2Filter <> '' then
            Result += '   |   ' + StrSubstNo(Dim2Txt, Dim2Filter);
        if BusinessUnitFilter <> '' then
            Result += '   |   ' + StrSubstNo(BusinessUnitTxt, BusinessUnitFilter);
        exit(Result);
    end;

    procedure DrillDown(CompanyName: Text[30]; AccountNo: Code[20])
    var
        GLAccount: Record "G/L Account";
        GLEntry: Record "G/L Entry";
    begin
        GLAccount.ChangeCompany(CompanyName);
        if not GLAccount.Get(AccountNo) then
            exit;

        GLEntry.ChangeCompany(CompanyName);
        GLEntry.SetCurrentKey("G/L Account No.", "Posting Date");
        if (GLAccount."Account Type" in [GLAccount."Account Type"::Total, GLAccount."Account Type"::"End-Total"]) and (GLAccount.Totaling <> '') then
            GLEntry.SetFilter("G/L Account No.", GLAccount.Totaling)
        else
            GLEntry.SetRange("G/L Account No.", AccountNo);

        case true of
            (FromDate <> 0D) and (ToDate <> 0D):
                GLEntry.SetRange("Posting Date", FromDate, ToDate);
            FromDate <> 0D:
                GLEntry.SetFilter("Posting Date", '%1..', FromDate);
            ToDate <> 0D:
                GLEntry.SetFilter("Posting Date", '..%1', ToDate);
        end;
        if Dim1Filter <> '' then
            GLEntry.SetFilter("Global Dimension 1 Code", Dim1Filter);
        if Dim2Filter <> '' then
            GLEntry.SetFilter("Global Dimension 2 Code", Dim2Filter);
        if BusinessUnitFilter <> '' then
            GLEntry.SetFilter("Business Unit Code", BusinessUnitFilter);

        Page.Run(Page::"General Ledger Entries", GLEntry);
    end;

    local procedure LoadCompanies(var TempCompany: Record "Cons. Company" temporary)
    var
        ConsCompany: Record "Cons. Company";
        Company: Record Company;
    begin
        ConsCompany.SetRange("Include in Matrix", true);
        if ConsCompany.FindSet() then
            repeat
                // skip companies that were deleted since they were listed
                if Company.Get(ConsCompany."Company Name") then begin
                    TempCompany := ConsCompany;
                    TempCompany.Insert();
                end;
            until ConsCompany.Next() = 0;
    end;

    local procedure BuildAccountRows(var TempAccount: Record "G/L Account" temporary; var TempCompany: Record "Cons. Company" temporary)
    var
        GLAccount: Record "G/L Account";
    begin
        TempCompany.FindSet();
        repeat
            GLAccount.Reset();
            GLAccount.ChangeCompany(TempCompany."Company Name");
            if AccountNoFilter <> '' then
                GLAccount.SetFilter("No.", AccountNoFilter);
            case StatementFilter of
                StatementFilter::"Income Statement":
                    GLAccount.SetRange("Income/Balance", GLAccount."Income/Balance"::"Income Statement");
                StatementFilter::"Balance Sheet":
                    GLAccount.SetRange("Income/Balance", GLAccount."Income/Balance"::"Balance Sheet");
            end;
            if PostingOnly then
                GLAccount.SetRange("Account Type", GLAccount."Account Type"::Posting);

            if GLAccount.FindSet() then
                repeat
                    if not TempAccount.Get(GLAccount."No.") then begin
                        TempAccount.Init();
                        TempAccount."No." := GLAccount."No.";
                        TempAccount.Name := GLAccount.Name;
                        TempAccount."Account Type" := GLAccount."Account Type";
                        TempAccount.Indentation := GLAccount.Indentation;
                        TempAccount.Insert();
                    end;
                until GLAccount.Next() = 0;
        until TempCompany.Next() = 0;
    end;

    local procedure CalcCell(CompanyName: Text[30]; AccountNo: Code[20]; var Debit: Decimal; var Credit: Decimal)
    var
        GLAccount: Record "G/L Account";
    begin
        Debit := 0;
        Credit := 0;

        GLAccount.ChangeCompany(CompanyName);
        if not GLAccount.Get(AccountNo) then
            exit;

        // flow filters are set after Get so they are not lost
        case true of
            (FromDate <> 0D) and (ToDate <> 0D):
                GLAccount.SetRange("Date Filter", FromDate, ToDate);
            FromDate <> 0D:
                GLAccount.SetFilter("Date Filter", '%1..', FromDate);
            ToDate <> 0D:
                GLAccount.SetFilter("Date Filter", '..%1', ToDate);
        end;
        if Dim1Filter <> '' then
            GLAccount.SetFilter("Global Dimension 1 Filter", Dim1Filter);
        if Dim2Filter <> '' then
            GLAccount.SetFilter("Global Dimension 2 Filter", Dim2Filter);
        if BusinessUnitFilter <> '' then
            GLAccount.SetFilter("Business Unit Filter", BusinessUnitFilter);

        GLAccount.CalcFields("Debit Amount", "Credit Amount");
        Debit := GLAccount."Debit Amount";
        Credit := GLAccount."Credit Amount";
    end;
}
