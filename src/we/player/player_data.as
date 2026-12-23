// Public player-data API for custom gametypes.
// Identity is SteamID64 (17 digits); bots and invalid IDs are ignored. Keys are
// sanitized and prefixed with cust_ so they cannot collide with WE-owned fields.
// Values are single-line strings; writes are queued and flushed by storage.
// Requires we_enabled 1. Reads and writes by SteamID also work while offline.

const String WE_PLAYER_DATA_PREFIX = "cust_";

String WE_PlayerDataKey( const String &in key )
{
    if ( key.len() == 0 )
        return "";

    String k = WE_SanitizeKey( key );
    if ( k.len() == 0 )
        return "";

    if ( k.len() >= WE_PLAYER_DATA_PREFIX.len()
         && k.substr( 0, WE_PLAYER_DATA_PREFIX.len() ) == WE_PLAYER_DATA_PREFIX )
        return k;
    return WE_PLAYER_DATA_PREFIX + k;
}

bool WE_PlayerDataEnabled()
{
    return ( we_enabled.integer == 1 );
}

String WE_GetPlayerDataBySteamId( const String &in steamid, const String &in key )
{
    if ( !WE_PlayerDataEnabled() )
        return "";
    if ( !WE_ValidSteamId( steamid ) )
        return "";

    String k = WE_PlayerDataKey( key );
    if ( k.len() == 0 )
        return "";
    return WE_UserGet( steamid, k );
}

void WE_SetPlayerDataBySteamId( const String &in steamid, const String &in key, const String &in value )
{
    if ( !WE_PlayerDataEnabled() )
        return;
    if ( !WE_ValidSteamId( steamid ) )
        return;

    String k = WE_PlayerDataKey( key );
    if ( k.len() == 0 )
        return;
    WE_UserSet( steamid, k, value );
}

String WE_GetPlayerData( Client @client, const String &in key )
{
    return WE_GetPlayerDataBySteamId( WE_SteamId( client ), key );
}

void WE_SetPlayerData( Client @client, const String &in key, const String &in value )
{
    WE_SetPlayerDataBySteamId( WE_SteamId( client ), key, value );
}
