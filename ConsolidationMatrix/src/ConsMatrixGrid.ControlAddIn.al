controladdin "Cons. Matrix Grid"
{
    RequestedHeight = 600;
    MinimumHeight = 300;
    RequestedWidth = 400;
    MinimumWidth = 300;
    VerticalStretch = true;
    HorizontalStretch = true;
    VerticalShrink = true;
    HorizontalShrink = true;

    StartupScript = 'ConsolidationMatrix/src/ControlAddIn/consgrid.js';
    StyleSheets = 'ConsolidationMatrix/src/ControlAddIn/consgrid.css';

    procedure LoadMatrix(JsonData: Text);
    procedure SetColumns(ShowDebit: Boolean; ShowCredit: Boolean; ShowNet: Boolean);

    event ControlReady();
    event CellClicked(CompanyName: Text; AccountNo: Text);
}
