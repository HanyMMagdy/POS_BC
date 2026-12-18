/// <summary>Every part of the POS that can be switched on or off in POS Features.</summary>
enum 50209 "POS Feature"
{
    Extensible = false;
    Caption = 'POS Feature';

    value(0; Return)
    {
        Caption = 'Return and Refund';
    }
    value(1; Hold)
    {
        Caption = 'Hold Receipt';
    }
    value(2; Shifts)
    {
        Caption = 'Shifts';
    }
    value(3; Discounts)
    {
        Caption = 'Line Discounts';
    }
    value(4; CancelSale)
    {
        Caption = 'Cancel Sale';
    }
    value(5; ChangeCustomer)
    {
        Caption = 'Choose Customer';
    }
    value(6; ReprintLast)
    {
        Caption = 'Last Receipt';
    }
    value(7; Receipts)
    {
        Caption = 'Show Receipts';
    }
    value(8; Reports)
    {
        Caption = 'Show Reports';
    }
    value(9; Delivery)
    {
        Caption = 'Delivery';
    }
    value(10; DeliveryReports)
    {
        Caption = 'Show Delivery Reports';
    }
    value(11; Catalog)
    {
        Caption = 'Show Catalog';
    }
    value(12; Finance)
    {
        Caption = 'Show Finance and Stock';
    }
}
