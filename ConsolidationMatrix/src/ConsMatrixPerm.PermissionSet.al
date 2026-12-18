permissionset 50202 "CONS MATRIX"
{
    Assignable = true;
    Caption = 'Consolidation Matrix';

    Permissions =
        table "Cons. Company" = X,
        tabledata "Cons. Company" = RIMD,
        page "Cons. Companies" = X,
        page "Consolidation Matrix" = X,
        codeunit "Cons. Matrix Mgt." = X,
        table "Cons. Matrix Buffer" = X,
        report "Consolidation Matrix Report" = X,
        tabledata Company = R,
        tabledata "G/L Account" = R,
        tabledata "G/L Entry" = R;
}
