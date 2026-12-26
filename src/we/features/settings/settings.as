// Per-user settings persisted in the existing SteamID-keyed user profile.
// A missing/empty language means "inherit the server-wide we_language"; en/de
// are personal overrides. Clients without a valid SteamID get a session-only
// preference keyed by their slot.

const String WE_SETTINGS_USER_KEY = "ui_language";

String[] weSettingsLanguage( maxClients );
String[] weSettingsSteamId( maxClients );
bool[] weSettingsLoaded( maxClients );

String WE_Settings_NormalizeLanguage( const String &in value )
{
    String language = WE_Trim( value ).tolower();
    if ( language == "en" || language == "de" )
        return language;
    return "";
}

void WE_Settings_ClearSlot( int slot )
{
    if ( slot < 0 || slot >= maxClients )
        return;
    weSettingsLanguage[slot] = "";
    weSettingsSteamId[slot] = "";
    weSettingsLoaded[slot] = false;
}

// Load or re-sync the profile preference when the client's identity changes.
// Repeated userinfochanged events with the same identity do not re-read disk
// or wipe an intentional guest session override.
void WE_Settings_Sync( Client @client )
{
    if ( @client == null )
        return;
    int slot = client.playerNum;
    if ( slot < 0 || slot >= maxClients )
        return;

    String steamid = WE_SteamId( client );
    if ( weSettingsLoaded[slot] && weSettingsSteamId[slot] == steamid )
        return;

    if ( steamid.len() == 0 )
    {
        // First load or identity changed to a guest: start with server default.
        weSettingsLanguage[slot] = "";
        weSettingsSteamId[slot] = "";
        weSettingsLoaded[slot] = true;
        return;
    }

    weSettingsSteamId[slot] = steamid;
    weSettingsLoaded[slot] = true;
    weSettingsLanguage[slot] = WE_Settings_NormalizeLanguage(
        WE_UserGet( steamid, WE_SETTINGS_USER_KEY ) );
}

String WE_Settings_GetLanguage( Client @client )
{
    if ( @client == null )
        return "";
    int slot = client.playerNum;
    if ( slot < 0 || slot >= maxClients )
        return "";
    WE_Settings_Sync( client );
    return weSettingsLanguage[slot];
}

// Set (or clear with an empty value) the acting client's language preference.
// Returns false for an unsupported non-empty value or when a persistent write
// could not be committed. A failed write leaves the old preference active.
bool WE_Settings_SetLanguage( Client @client, const String &in language )
{
    if ( @client == null )
        return false;
    int slot = client.playerNum;
    if ( slot < 0 || slot >= maxClients )
        return false;

    String requested = WE_Trim( language ).tolower();
    String normalized = "";
    if ( requested.len() > 0 )
    {
        if ( requested != "en" && requested != "de" )
            return false;
        normalized = requested;
    }

    String steamid = WE_SteamId( client );
    if ( steamid.len() > 0 )
    {
        String stored = WE_UserGet( steamid, WE_SETTINGS_USER_KEY );
        bool unchanged = normalized.len() == 0
            ? stored.len() == 0
            : stored == normalized;
        if ( !unchanged )
        {
            String path = WE_UserPath( steamid );
            if ( path.len() == 0 )
                return false;

            bool queued = normalized.len() == 0
                ? WE_UserDelete( steamid, WE_SETTINGS_USER_KEY )
                : WE_UserSet( steamid, WE_SETTINGS_USER_KEY, normalized );
            if ( !queued )
                return false;
            if ( !WE_StoreFlushPath( path ) )
            {
                WE_StoreDiscardPending( path, WE_SETTINGS_USER_KEY );
                return false;
            }
        }
    }

    weSettingsLoaded[slot] = true;
    weSettingsSteamId[slot] = steamid;
    weSettingsLanguage[slot] = normalized;
    return true;
}

void WE_Settings_OnScoreEvent( Client @client, const String &score_event,
    const String &args )
{
    if ( @client == null )
        return;
    int slot = client.playerNum;
    if ( slot < 0 || slot >= maxClients )
        return;

    if ( score_event == "disconnect" )
    {
        WE_Settings_ClearSlot( slot );
        return;
    }
    if ( score_event == "enterGame" || score_event == "userinfochanged" )
        WE_Settings_Sync( client );
}

void WE_Settings_Register()
{
    WE_Hooks_AddScoreEventAfter( @WE_Settings_OnScoreEvent );
}
