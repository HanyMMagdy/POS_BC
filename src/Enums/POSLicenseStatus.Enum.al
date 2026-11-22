enum 50207 "POS License Status"
{
    Extensible = false;
    Caption = 'POS License Status';

    value(0; Valid)
    {
        Caption = 'Licensed';
    }
    value(1; Trial)
    {
        Caption = 'Trial';
    }
    value(2; Expired)
    {
        Caption = 'Expired';
    }
    value(3; TrialEnded)
    {
        Caption = 'Trial ended';
    }
    value(4; Invalid)
    {
        Caption = 'Key not valid for this environment';
    }
    value(5; ClockError)
    {
        Caption = 'System date is wrong';
    }
    value(6; Suspended)
    {
        Caption = 'License check switched off';
    }
}
