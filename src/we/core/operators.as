// SteamID operators — always on when we_enabled is 1 (no we_feature_*).
// Sources: engine op clients, we_operators (server config), and the
// UI-managed persistent list in warfork-extended/admins.txt.

const String WE_OPERATORS_PATH = "warfork-extended/admins.txt";
const String WE_OPERATORS_LOCK = "admins";
const String WE_OPERATORS_KEY_PREFIX = "admin_";
const int WE_MAX_MANAGED_OPERATORS = 256;

const int WE_OPERATORS_ADD_OK = 0;
const int WE_OPERATORS_ADD_EXISTS = 1;
const int WE_OPERATORS_ADD_FULL = 2;
const int WE_OPERATORS_ADD_FAILED = 3;

String weOperatorsCache = "";
String weOperatorsNormalized = ",";
String[] weOperatorsManagedIds;
String[] weOperatorsManagedNames;
String[] weOperatorsManagedClans;
String[] weOperatorsManagedUnix;
bool weOperatorsManagedLoaded = false;
bool[] weOperatorsAppliedByWE( maxClients );
String[] weOperatorsAppliedIdentity( maxClients );

void WE_Operators_RefreshCache()
{
    String list = we_operators.string;
    if ( list == weOperatorsCache )
        return;

    weOperatorsCache = list;
    weOperatorsNormalized = ",";

    String token = "";
    uint n = list.len();
    for ( uint i = 0; i <= n; i++ )
    {
        String ch = ( i < n ) ? list.substr( i, 1 ) : ",";
        if ( ch == "," || ch == " " || ch == "\t" || i == n )
        {
            if ( token.len() > 0 )
            {
                if ( WE_ValidSteamId( token ) )
                    weOperatorsNormalized += token + ",";
                token = "";
            }
            continue;
        }
        token += ch;
    }
}

bool WE_Operators_IsConfiguredSteamId( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    WE_Operators_RefreshCache();
    // Empty list is "," only.
    if ( weOperatorsNormalized.len() <= 1 )
        return false;

    String target = "," + steamid + ",";
    uint targetLen = target.len();
    uint hayLen = weOperatorsNormalized.len();
    if ( hayLen < targetLen )
        return false;

    for ( uint i = 0; i + targetLen <= hayLen; i++ )
    {
        if ( weOperatorsNormalized.substr( i, targetLen ) == target )
            return true;
    }
    return false;
}

void WE_Operators_ClearManaged()
{
    weOperatorsManagedIds.resize( 0 );
    weOperatorsManagedNames.resize( 0 );
    weOperatorsManagedClans.resize( 0 );
    weOperatorsManagedUnix.resize( 0 );
}

int WE_Operators_FindManaged( const String &in steamid )
{
    if ( steamid.len() == 0 )
        return -1;
    for ( uint i = 0; i < weOperatorsManagedIds.length(); i++ )
    {
        if ( weOperatorsManagedIds[i] == steamid )
            return int( i );
    }
    return -1;
}

void WE_Operators_Reload()
{
    WE_Operators_ClearManaged();
    weOperatorsManagedLoaded = true;

    String data = WE_StoreLoad( WE_OPERATORS_PATH );
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( WE_Trim( line ).len() == 0 )
            continue;
        String key;
        String value;
        if ( !WE_SplitKeyValue( line, key, value ) )
            continue;
        if ( key.len() <= WE_OPERATORS_KEY_PREFIX.len()
            || key.substr( 0, WE_OPERATORS_KEY_PREFIX.len() ) != WE_OPERATORS_KEY_PREFIX )
            continue;
        String steamid = key.substr( WE_OPERATORS_KEY_PREFIX.len(),
            key.len() - WE_OPERATORS_KEY_PREFIX.len() );
        if ( !WE_ValidSteamId( steamid ) )
            continue;
        if ( WE_Operators_FindManaged( steamid ) >= 0 )
            continue;
        if ( int( weOperatorsManagedIds.length() ) >= WE_MAX_MANAGED_OPERATORS )
            continue;

        String[] fields;
        WE_Record_Split( value, fields );
        String name = fields.length() > 0 ? fields[0] : "";
        String clan = fields.length() > 1 ? fields[1] : "";
        String added = fields.length() > 2 ? fields[2] : "";

        weOperatorsManagedIds.insertLast( steamid );
        weOperatorsManagedNames.insertLast( WE_SanitizeField( WE_StripColors( WE_Trim( name ) ) ) );
        weOperatorsManagedClans.insertLast( WE_SanitizeField( WE_StripColors( WE_Trim( clan ) ) ) );
        weOperatorsManagedUnix.insertLast( added );
    }
}

void WE_Operators_EnsureLoaded()
{
    if ( !weOperatorsManagedLoaded )
        WE_Operators_Reload();
}

bool WE_Operators_IsManaged( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    WE_Operators_EnsureLoaded();
    return WE_Operators_FindManaged( steamid ) >= 0;
}

void WE_Operators_GetCvarSteamIds( String[]@ ids )
{
    if ( @ids == null )
        return;

    ids.resize( 0 );
    WE_Operators_RefreshCache();

    String list = we_operators.string;
    String token = "";
    uint n = list.len();
    for ( uint i = 0; i <= n; i++ )
    {
        String ch = ( i < n ) ? list.substr( i, 1 ) : ",";
        if ( ch == "," || ch == " " || ch == "\t" || i == n )
        {
            if ( token.len() > 0 )
            {
                if ( WE_ValidSteamId( token ) )
                {
                    bool exists = false;
                    for ( uint k = 0; k < ids.length(); k++ )
                    {
                        if ( ids[k] == token )
                        {
                            exists = true;
                            break;
                        }
                    }
                    if ( !exists )
                        ids.insertLast( token );
                }
                token = "";
            }
            continue;
        }
        token += ch;
    }
}

bool WE_IsListedOperator( Client @client )
{
    if ( @client == null )
        return false;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return false;
    if ( WE_Operators_IsConfiguredSteamId( steamid ) )
        return true;
    return WE_Operators_IsManaged( steamid );
}

void WE_Operators_RefreshClient( Client @client )
{
    if ( @client == null )
        return;
    int slot = client.playerNum;
    if ( slot < 0 || slot >= maxClients )
        return;

    String currentId = WE_SteamId( client );
    bool applied = weOperatorsAppliedByWE[slot];
    if ( applied && weOperatorsAppliedIdentity[slot] != currentId )
    {
        // Slot was reused without a matching identity; do not clear the new
        // client's engine operator flag.
        applied = false;
        weOperatorsAppliedByWE[slot] = false;
        weOperatorsAppliedIdentity[slot] = "";
    }

    if ( WE_IsListedOperator( client ) )
    {
        if ( !client.isOperator )
        {
            client.isOperator = true;
            weOperatorsAppliedByWE[slot] = true;
            weOperatorsAppliedIdentity[slot] = currentId;
        }
        return;
    }

    if ( applied )
    {
        client.isOperator = false;
        weOperatorsAppliedByWE[slot] = false;
        weOperatorsAppliedIdentity[slot] = "";
    }
}

void WE_Operators_RefreshAllClients()
{
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client != null )
            WE_Operators_RefreshClient( client );
    }
}

void WE_Operators_Apply( Client @client )
{
    WE_Operators_RefreshClient( client );
}

int WE_Operators_AddManaged( const String &in steamid, const String &in name,
    const String &in clan )
{
    if ( !WE_ValidSteamId( steamid ) )
        return WE_OPERATORS_ADD_FAILED;
    WE_Operators_EnsureLoaded();
    if ( WE_Operators_FindManaged( steamid ) >= 0
        || WE_Operators_IsConfiguredSteamId( steamid ) )
        return WE_OPERATORS_ADD_EXISTS;
    if ( int( weOperatorsManagedIds.length() ) >= WE_MAX_MANAGED_OPERATORS )
        return WE_OPERATORS_ADD_FULL;

    String cleanName = WE_SanitizeField( WE_StripColors( WE_Trim( name ) ) );
    String cleanClan = WE_SanitizeField( WE_StripColors( WE_Trim( clan ) ) );
    String[] fields( 3 );
    fields[0] = cleanName;
    fields[1] = cleanClan;
    fields[2] = WE_UnixTimestamp();
    String key = WE_OPERATORS_KEY_PREFIX + steamid;
    if ( !WE_StoreSet( WE_OPERATORS_PATH, WE_OPERATORS_LOCK, key,
        WE_Record_Join( fields ) ) )
        return WE_OPERATORS_ADD_FAILED;
    if ( !WE_StoreFlushPath( WE_OPERATORS_PATH ) )
    {
        WE_StoreDiscardPending( WE_OPERATORS_PATH, key );
        WE_Operators_Reload();
        return WE_OPERATORS_ADD_FAILED;
    }

    WE_Operators_Reload();
    WE_Operators_RefreshAllClients();
    return WE_OPERATORS_ADD_OK;
}

bool WE_Operators_RemoveManaged( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    WE_Operators_EnsureLoaded();
    if ( WE_Operators_FindManaged( steamid ) < 0 )
        return false;

    String key = WE_OPERATORS_KEY_PREFIX + steamid;
    if ( !WE_StoreDelete( WE_OPERATORS_PATH, WE_OPERATORS_LOCK, key ) )
        return false;
    if ( !WE_StoreFlushPath( WE_OPERATORS_PATH ) )
    {
        WE_StoreDiscardPending( WE_OPERATORS_PATH, key );
        return false;
    }

    WE_Operators_Reload();
    WE_Operators_RefreshAllClients();
    return true;
}

void WE_Operators_Init()
{
    WE_Operators_Reload();
    WE_Operators_RefreshAllClients();
}

void WE_Operators_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( @client == null )
        return;
    if ( score_event == "disconnect" )
    {
        int slot = client.playerNum;
        if ( slot >= 0 && slot < maxClients )
        {
            weOperatorsAppliedByWE[slot] = false;
            weOperatorsAppliedIdentity[slot] = "";
        }
        return;
    }
    if ( score_event != "enterGame" && score_event != "userinfochanged" )
        return;
    WE_Operators_Apply( client );
}

void WE_Operators_Register()
{
    WE_Hooks_AddScoreEventAfter( @WE_Operators_OnScoreEvent );
}
