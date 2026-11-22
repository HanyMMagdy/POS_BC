page 50238 "POS License Key Dialog"
{
    Caption = 'Import License Key';
    PageType = StandardDialog;
    ApplicationArea = None;
    UsageCategory = None;
    
    layout
    {
        area(Content)
        {
            group(General)
            {
                ShowCaption = false;

                field(KeyText; KeyText)
                {
                    ApplicationArea = All;
                    Caption = 'Key';
                    MultiLine = true;
                    ToolTip = 'Paste the whole key or code exactly as you received it.';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        if TitleText <> '' then
            CurrPage.Caption := TitleText;
    end;

    var
        KeyText: Text[2048];
        TitleText: Text;

    procedure GetKeyText(): Text
    begin
        exit(KeyText);
    end;

    procedure SetTitle(NewTitle: Text)
    begin
        TitleText := NewTitle;
    end;
}
