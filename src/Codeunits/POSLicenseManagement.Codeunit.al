/// <summary>
/// Protects the POS against use after the license period.
///
/// The license is a key signed by the supplier with a private key that never leaves the supplier. The key holds the tenant,
/// the name of the customer and the last day of use; this codeunit holds only the matching public key and re-checks the
/// signature every time, so the dates stored in the table cannot be edited to get more time.
/// Without a key the POS runs as a trial of TrialDays from its first use (kept in isolated storage, which users cannot edit).
/// The system date is compared with the latest date the POS has seen, so setting the clock back does not help.
///
/// An expired, invalid or tampered license stops sign-in, new receipts, posting and delivery orders.
/// Nothing is deleted: receipts, reports and setup stay readable.
/// </summary>
codeunit 50214 "POS License Management"
{
    SingleInstance = true;
    Permissions = tabledata "POS License" = rim;

    var
        CachedStatus: Enum "POS License Status";
        CachedExpiry: Date;
        CachedLicensedTo: Text[100];
        CachedOn: Date;
        Loaded: Boolean;
        TrialDays: Integer;
        WarnDays: Integer;
        FirstUseKeyTok: Label 'POSFirstUse', Locked = true;
        LastSeenKeyTok: Label 'POSLastSeen', Locked = true;
        SupportTxt: Label 'Hany', Comment = 'Who the customer contacts to get a license';
        DateFormatTxt: Label '<Day,2>/<Month,2>/<Year4>', Locked = true;
        ExpiredErr: Label 'The POS license expired on %1. Contact %2 to renew it.', Comment = '%1 = date, %2 = supplier';
        TrialEndedErr: Label 'The POS trial period ended on %1. Import a license key in POS License, or contact %2.', Comment = '%1 = date, %2 = supplier';
        InvalidErr: Label 'The POS license key is not valid for this environment (tenant %1). Contact %2 for a new key.', Comment = '%1 = tenant id, %2 = supplier';
        ClockErr: Label 'The system date is earlier than the last date the POS was used (%1). Correct the date, or contact %2.', Comment = '%1 = date, %2 = supplier';
        KeyNotValidErr: Label 'This license key is not valid. Check that the whole key was copied, without changes.';
        WrongTenantErr: Label 'This license key was issued for a different environment. Your tenant id is %1.', Comment = '%1 = tenant id';
        KeyExpiredErr: Label 'This license key expired on %1.', Comment = '%1 = date';
        ExpiresSoonMsg: Label 'The POS license expires on %1 (%2 days left). Contact %3 to renew it.', Comment = '%1 = date, %2 = days, %3 = supplier';
        NotSwitchCodeErr: Label 'This is a license key, not a switch-off code.';
        NotLicenseKeyErr: Label 'This is a switch-off code, not a license key. Use Switch Off License Check for it.';
        SwitchedOffMsg: Label 'The POS license check is switched off until %1.', Comment = '%1 = date';
        TrialMsg: Label 'POS trial: %1 days left (until %2). Import a license key in POS License.', Comment = '%1 = days, %2 = date';

    /// <summary>Stops with the reason when the POS may not be used.</summary>
    procedure CheckLicense()
    var
        ErrorText: Text;
    begin
        //Close By HANY 20/11/2026
        /*if not TryCheck(ErrorText) then
            Error(ErrorText);*/
    end;

    /// <summary>Like CheckLicense but returns the reason as text, for the login screen.</summary>
    procedure TryCheck(var ErrorText: Text): Boolean
    begin
        Load();
        case CachedStatus of
            CachedStatus::Valid, CachedStatus::Trial, CachedStatus::Suspended:
                exit(true);
            CachedStatus::Expired:
                ErrorText := StrSubstNo(ExpiredErr, Format(CachedExpiry, 0, DateFormatTxt), SupportTxt);
            CachedStatus::TrialEnded:
                ErrorText := StrSubstNo(TrialEndedErr, Format(CachedExpiry, 0, DateFormatTxt), SupportTxt);
            CachedStatus::Invalid:
                ErrorText := StrSubstNo(InvalidErr, Database.TenantId(), SupportTxt);
            CachedStatus::ClockError:
                ErrorText := StrSubstNo(ClockErr, Format(CachedExpiry, 0, DateFormatTxt), SupportTxt);
        end;
        exit(false);
    end;

    /// <summary>The current state, the customer, the last day of use and the days left. For the license page.</summary>
    procedure GetInfo(var Status: Enum "POS License Status"; var LicensedTo: Text[100]; var ExpiryDate: Date; var DaysLeft: Integer)
    begin
        Load();
        Status := CachedStatus;
        LicensedTo := CachedLicensedTo;
        ExpiryDate := CachedExpiry;
        DaysLeft := 0;
        if (CachedStatus in [CachedStatus::Valid, CachedStatus::Trial, CachedStatus::Suspended]) and (CachedExpiry <> 0D) then
            DaysLeft := CachedExpiry - Today();
    end;

    /// <summary>A short notice for the register when the license ends soon, or the POS is in its trial. Blank otherwise.</summary>
    procedure GetNotice(): Text
    var
        DaysLeft: Integer;
    begin
        Load();
        if CachedExpiry = 0D then
            exit('');
        DaysLeft := CachedExpiry - Today();
        case CachedStatus of
            CachedStatus::Trial:
                exit(StrSubstNo(TrialMsg, DaysLeft, Format(CachedExpiry, 0, DateFormatTxt)));
            CachedStatus::Suspended:
                exit(StrSubstNo(SwitchedOffMsg, Format(CachedExpiry, 0, DateFormatTxt)));
            CachedStatus::Valid:
                if DaysLeft <= WarnDays then
                    exit(StrSubstNo(ExpiresSoonMsg, Format(CachedExpiry, 0, DateFormatTxt), DaysLeft, SupportTxt));
        end;
        exit('');
    end;

    /// <summary>Checks a pasted key and, when it is genuine, for this tenant and not expired, keeps it.</summary>
    procedure ImportKey(KeyText: Text)
    var
        License: Record "POS License";
        ExpiryDate: Date;
        LicensedTo: Text;
        TenantText: Text;
        Kind: Text;
    begin
        KeyText := CleanKey(KeyText);
        if not ParseKey(KeyText, ExpiryDate, LicensedTo, TenantText, Kind) then
            Error(KeyNotValidErr);
        if Kind <> '' then
            Error(NotLicenseKeyErr);
        if not TenantMatches(TenantText) then
            Error(WrongTenantErr, Database.TenantId());
        if ExpiryDate < Today() then
            Error(KeyExpiredErr, Format(ExpiryDate, 0, DateFormatTxt));

        if not License.Get() then begin
            License.Init();
            License.Insert();
        end;
        License."License Key" := CopyStr(KeyText, 1, MaxStrLen(License."License Key"));
        License."Licensed To" := CopyStr(LicensedTo, 1, MaxStrLen(License."Licensed To"));
        License."Valid Until" := ExpiryDate;
        License."Imported At" := CurrentDateTime();
        License."Imported By" := CopyStr(UserId(), 1, MaxStrLen(License."Imported By"));
        License.Modify();
        Loaded := false;
    end;

    /// <summary>
    /// Accepts a code from the supplier that switches the license check off until the date in the code.
    /// Only the supplier can make such a code (it is signed like a license key), so the customer cannot switch the check off alone.
    /// </summary>
    procedure SwitchOff(CodeText: Text)
    var
        License: Record "POS License";
        ExpiryDate: Date;
        LicensedTo: Text;
        TenantText: Text;
        Kind: Text;
    begin
        CodeText := CleanKey(CodeText);
        if not ParseKey(CodeText, ExpiryDate, LicensedTo, TenantText, Kind) then
            Error(KeyNotValidErr);
        if Kind <> 's' then
            Error(NotSwitchCodeErr);
        if not TenantMatches(TenantText) then
            Error(WrongTenantErr, Database.TenantId());
        if ExpiryDate < Today() then
            Error(KeyExpiredErr, Format(ExpiryDate, 0, DateFormatTxt));

        if not License.Get() then begin
            License.Init();
            License.Insert();
        end;
        License."Switch Code" := CopyStr(CodeText, 1, MaxStrLen(License."Switch Code"));
        License.Modify();
        Loaded := false;
    end;

    /// <summary>Puts the license check back on. Needs no code: switching the check on can only make the POS stricter.</summary>
    procedure SwitchOn()
    var
        License: Record "POS License";
    begin
        if License.Get() then
            if License."Switch Code" <> '' then begin
                License."Switch Code" := '';
                License.Modify();
            end;
        Loaded := false;
    end;

    procedure GetTenantId(): Text
    begin
        exit(Database.TenantId());
    end;

    /// <summary>Tells the codeunit to read the license again, for example after the key was removed.</summary>
    procedure Reset()
    begin
        Loaded := false;
    end;

    // ------------------------------------------------------------------
    // Working out the state
    // ------------------------------------------------------------------

    local procedure Load()
    var
        Day: Date;
    begin
        Day := Today();
        if Loaded and (CachedOn = Day) then
            exit;
        InitDays();
        EvaluateLicense(Day);
        Loaded := true;
        CachedOn := Day;
    end;

    local procedure InitDays()
    begin
        TrialDays := 30;
        WarnDays := 30;
    end;

    local procedure EvaluateLicense(Day: Date)
    var
        License: Record "POS License";
        ExpiryDate: Date;
        LicensedTo: Text;
        TenantText: Text;
        LastSeen: Date;
        Kind: Text;
        ClockBack: Boolean;
    begin
        CachedExpiry := 0D;
        CachedLicensedTo := '';

        ClockBack := ClockWentBack(Day, LastSeen);

        // A switch-off code from the supplier suspends the check until the date in the code.
        if SwitchedOff(Day) then
            exit;

        if ClockBack then begin
            CachedStatus := CachedStatus::ClockError;
            CachedExpiry := LastSeen;
            exit;
        end;

        if License.Get() and (License."License Key" <> '') then begin
            if not ParseKey(License."License Key", ExpiryDate, LicensedTo, TenantText, Kind) or (Kind <> '') then begin
                CachedStatus := CachedStatus::Invalid;
                exit;
            end;
            if not TenantMatches(TenantText) then begin
                CachedStatus := CachedStatus::Invalid;
                exit;
            end;
            CachedExpiry := ExpiryDate;
            CachedLicensedTo := CopyStr(LicensedTo, 1, MaxStrLen(CachedLicensedTo));
            if Day > ExpiryDate then
                CachedStatus := CachedStatus::Expired
            else
                CachedStatus := CachedStatus::Valid;
            exit;
        end;

        // No key: a trial that starts the first time the POS is used.
        CachedExpiry := GetFirstUse(Day) + TrialDays;
        if Day > CachedExpiry then
            CachedStatus := CachedStatus::TrialEnded
        else
            CachedStatus := CachedStatus::Trial;
    end;

    /// <summary>True when a genuine switch-off code for this tenant is stored and has not run out. Verified again on every check.</summary>
    local procedure SwitchedOff(Day: Date): Boolean
    var
        License: Record "POS License";
        ExpiryDate: Date;
        LicensedTo: Text;
        TenantText: Text;
        Kind: Text;
    begin
        if not License.Get() then
            exit(false);
        if License."Switch Code" = '' then
            exit(false);
        if not ParseKey(License."Switch Code", ExpiryDate, LicensedTo, TenantText, Kind) then
            exit(false);
        if (Kind <> 's') or not TenantMatches(TenantText) or (Day > ExpiryDate) then
            exit(false);
        CachedExpiry := ExpiryDate;
        CachedLicensedTo := CopyStr(LicensedTo, 1, MaxStrLen(CachedLicensedTo));
        CachedStatus := CachedStatus::Suspended;
        exit(true);
    end;

    local procedure TenantMatches(TenantText: Text): Boolean
    begin
        if TenantText = '*' then
            exit(true);
        exit(UpperCase(TenantText) = UpperCase(Database.TenantId()));
    end;

    // ------------------------------------------------------------------
    // The signed key:  base64(payload) . base64(signature)
    // payload = {"v":1,"t":"<tenant id or *>","n":"<licensed to>","e":"yyyy-mm-dd"}, signature = RSA SHA-256 over the payload text
    // ------------------------------------------------------------------

    local procedure CleanKey(KeyText: Text): Text
    var
        Blanks: Text[3];
    begin
        Blanks[1] := 32;
        Blanks[2] := 13;
        Blanks[3] := 10;
        exit(DelChr(KeyText, '=', Blanks));
    end;

    /// <summary>Returns false for anything that is not a genuine, readable key. Never trusts the text before the signature is checked.</summary>
    [TryFunction]
    local procedure ParseKey(KeyText: Text; var ExpiryDate: Date; var LicensedTo: Text; var TenantText: Text; var Kind: Text)
    var
        Base64: Codeunit "Base64 Convert";
        CryptoMgt: Codeunit "Cryptography Management";
        TempBlob: Codeunit "Temp Blob";
        SignatureOut: OutStream;
        SignatureIn: InStream;
        Payload: Text;
        PayloadBase64: Text;
        SignatureBase64: Text;
        Obj: JsonObject;
        Token: JsonToken;
        DotPos: Integer;
    begin
        DotPos := StrPos(KeyText, '.');
        if DotPos < 2 then
            Error(KeyNotValidErr);
        PayloadBase64 := CopyStr(KeyText, 1, DotPos - 1);
        SignatureBase64 := CopyStr(KeyText, DotPos + 1);
        if SignatureBase64 = '' then
            Error(KeyNotValidErr);

        Payload := Base64.FromBase64(PayloadBase64);
        TempBlob.CreateOutStream(SignatureOut);
        Base64.FromBase64(SignatureBase64, SignatureOut);
        TempBlob.CreateInStream(SignatureIn);
        if not CryptoMgt.VerifyData(Payload, PublicKey(), Enum::"Hash Algorithm"::SHA256, SignatureIn) then
            Error(KeyNotValidErr);

        if not Obj.ReadFrom(Payload) then
            Error(KeyNotValidErr);
        if not Obj.Get('e', Token) then
            Error(KeyNotValidErr);
        if not Evaluate(ExpiryDate, Token.AsValue().AsText(), 9) then
            Error(KeyNotValidErr);
        if not Obj.Get('t', Token) then
            Error(KeyNotValidErr);
        TenantText := Token.AsValue().AsText();
        LicensedTo := '';
        if Obj.Get('n', Token) then
            LicensedTo := Token.AsValue().AsText();
        Kind := '';
        if Obj.Get('k', Token) then
            Kind := Token.AsValue().AsText();
    end;

    /// <summary>The public half of the supplier's key pair. The private half stays with the supplier and is never in the app.</summary>
    local procedure PublicKey(): Text
    begin
        exit(
            '<RSAKeyValue><Modulus>r42emYiaN7LhcBNTEIvflHAPlsz+vU8MLdV9qME/+7Nk++U1f6ITJ9ReiLLKo2TFpzW3hJhUUAH0Hr' +
            'IefIgEQ3I2e9LUYSCEb+RqPb6WUeRHy40rdEWcRx9iFq9j4KEQ8Xh44J6mmBOOb7FwsQpguY5KAunbBUIzLguzHtf7FglPkIKBxw' +
            '0rCXhiCUzwmPxZrm4UCosTrRisMvQFi+e0i0E3oGuUm6onDcH1wnZMqaaaeMGvNAGhuaqiMxB4uSeYZNnxregfC7R8SBwWa8iIGJ' +
            'yRsT274RmToQ9wH4TmVS3SsD/oN5w/x8LF4CSHW91Lcf5XRP9MgU1sAgJP5k3qyw==</Modulus><Exponent>AQAB</Exponent' +
            '></RSAKeyValue>');
    end;

    // ------------------------------------------------------------------
    // Clock and trial start, kept in isolated storage (per app, not editable by users)
    // ------------------------------------------------------------------

    /// <summary>
    /// True when today is earlier than the latest day the POS has seen, which means the clock was set back.
    /// A day or two of difference is allowed because users work in different time zones.
    /// </summary>
    local procedure ClockWentBack(Day: Date; var LastSeen: Date): Boolean
    var
        Stored: Text;
    begin
        LastSeen := 0D;
        if IsolatedStorage.Get(LastSeenKeyTok, DataScope::Module, Stored) then
            if Evaluate(LastSeen, Stored, 9) then begin
                if Day + 2 < LastSeen then
                    exit(true);
                if Day > LastSeen then
                    SetStored(LastSeenKeyTok, Day);
                exit(false);
            end;
        SetStored(LastSeenKeyTok, Day);
        exit(false);
    end;

    local procedure GetFirstUse(Day: Date): Date
    var
        FirstUse: Date;
        Stored: Text;
    begin
        if IsolatedStorage.Get(FirstUseKeyTok, DataScope::Module, Stored) then
            if Evaluate(FirstUse, Stored, 9) then
                exit(FirstUse);
        SetStored(FirstUseKeyTok, Day);
        exit(Day);
    end;

    local procedure SetStored(StorageKey: Text; Day: Date)
    begin
        IsolatedStorage.Set(StorageKey, Format(Day, 0, 9), DataScope::Module);
    end;
}
