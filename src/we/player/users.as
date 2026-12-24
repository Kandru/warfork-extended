// Player profiles and recent disconnects — identity-keyed profile documents,
// connection/disconnection stamps, and a bounded offline-player index. All
// persistence goes through storage; public custom-gametype accessors live in
// player/player_data.as.

const int WE_MAX_RECENT_DISCONNECTS = 25;
const int WE_RECENT_WORK_MAX = 128;
String WE_RecentDisconnectsPath() { return WE_LocalPath( "recent_disconnects.txt" ); }
const String WE_RECENT_DISCONNECTS_LOCK = "recent_disconnects";
const String WE_RECENT_KEY_PREFIX = "recent_";

String[] weRecentIds( WE_RECENT_WORK_MAX );
uint[] weRecentUnix( WE_RECENT_WORK_MAX );
int weRecentCount = 0;

String[] weRecentAddIds( WE_RECENT_WORK_MAX );
int weRecentAddCount = 0;

String WE_UserPath( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return "";
    return WE_LocalPath( "users/" + steamid + ".txt" );
}

bool WE_UserExists( const String &in steamid )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return false;
    return WE_StoreExists( path );
}

bool WE_UserLoad( const String &in steamid, String &out data )
{
    data = "";
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return false;
    if ( !WE_StoreExists( path ) )
        return false;
    data = WE_StoreLoad( path );
    return true;
}

// Load a joining player's document once into the in-memory storage cache.
// The cached document remains the source of truth for this map.
void WE_UserEnsureLoaded( const String &in steamid )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return;
    WE_Store_Preload( path );
}

String WE_UserGet( const String &in steamid, const String &in key )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return "";
    return WE_StoreGet( path, key );
}

bool WE_UserSet( const String &in steamid, const String &in key, const String &in value )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return false;
    return WE_StoreSet( path, "user_" + steamid, key, value );
}

bool WE_UserDelete( const String &in steamid, const String &in key )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return false;
    return WE_StoreDelete( path, "user_" + steamid, key );
}

int WE_UserAdd( const String &in steamid, const String &in key, int delta )
{
    String path = WE_UserPath( steamid );
    if ( path.len() == 0 )
        return 0;
    return WE_StoreAdd( path, "user_" + steamid, key, delta );
}

uint WE_UserLeaveUnixFromData( const String &in data )
{
    String disc = WE_DocGet( data, "last_disconnected_unix" );
    if ( disc.len() > 0 && disc.isNumerical() )
        return uint( disc.toInt() );

    String conn = WE_DocGet( data, "last_connected_unix" );
    if ( conn.len() > 0 && conn.isNumerical() )
        return uint( conn.toInt() );
    return 0;
}

String WE_UserLeaveHumanFromData( const String &in data )
{
    String disc = WE_DocGet( data, "last_disconnected" );
    if ( disc.len() > 0 )
        return disc;
    return WE_DocGet( data, "last_connected" );
}

uint WE_UserLeaveUnix( const String &in steamid )
{
    String data;
    if ( !WE_UserLoad( steamid, data ) )
        return 0;
    return WE_UserLeaveUnixFromData( data );
}

String WE_UserLeaveHuman( const String &in steamid )
{
    String data;
    if ( !WE_UserLoad( steamid, data ) )
        return "";
    return WE_UserLeaveHumanFromData( data );
}

void WE_UserStamp( Client @client, bool connected )
{
    if ( @client == null )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    String path = WE_UserPath( steamid );
    String lockName = "user_" + steamid;

    String snapshot;
    WE_SnapshotUserInfo( client, snapshot );
    WE_StoreSetDocument( path, lockName, snapshot );
    WE_StoreDelete( path, lockName, "password" );
    if ( connected )
    {
        WE_StoreSet( path, lockName, "last_connected", WE_HumanTimeNow() );
        WE_StoreSet( path, lockName, "last_connected_unix", WE_UnixTimestamp() );
    }
    else
    {
        WE_StoreSet( path, lockName, "last_disconnected", WE_HumanTimeNow() );
        WE_StoreSet( path, lockName, "last_disconnected_unix", WE_UnixTimestamp() );
        WE_StoreFlushPath( path );
    }
}

void WE_UserTouchConnected( Client @client )
{
    if ( @client == null )
        return;
    WE_UserEnsureLoaded( WE_SteamId( client ) );
    WE_UserStamp( client, true );
}

void WE_UserStampDisconnected( Client @client )
{
    WE_UserStamp( client, false );
}

void WE_RecentDisconnects_ClearWork()
{
    weRecentCount = 0;
    for ( int i = 0; i < WE_RECENT_WORK_MAX; i++ )
    {
        weRecentIds[i] = "";
        weRecentUnix[i] = 0;
    }
}

void WE_RecentDisconnects_ParseIntoWork( const String &in data )
{
    WE_RecentDisconnects_ClearWork();
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        String key;
        String value;
        if ( !WE_SplitKeyValue( line, key, value ) )
            continue;
        if ( key.len() <= WE_RECENT_KEY_PREFIX.len()
            || key.substr( 0, WE_RECENT_KEY_PREFIX.len() ) != WE_RECENT_KEY_PREFIX )
            continue;
        String steamid = key.substr( WE_RECENT_KEY_PREFIX.len(), key.len() - WE_RECENT_KEY_PREFIX.len() );
        if ( !WE_ValidSteamId( steamid ) )
            continue;
        if ( weRecentCount >= WE_RECENT_WORK_MAX )
            break;
        weRecentIds[weRecentCount] = steamid;
        weRecentUnix[weRecentCount] = ( value.len() > 0 && value.isNumerical() )
            ? uint( value.toInt() ) : 0;
        weRecentCount++;
    }
}

bool WE_RecentDisconnects_WorkContains( const String &in steamid )
{
    for ( int i = 0; i < weRecentCount; i++ )
    {
        if ( weRecentIds[i] == steamid )
            return true;
    }
    return false;
}

void WE_RecentDisconnects_SortWorkDesc()
{
    for ( int i = 0; i < weRecentCount - 1; i++ )
    {
        for ( int j = 0; j < weRecentCount - 1 - i; j++ )
        {
            if ( weRecentUnix[j] >= weRecentUnix[j + 1] )
                continue;

            String tmpId = weRecentIds[j];
            weRecentIds[j] = weRecentIds[j + 1];
            weRecentIds[j + 1] = tmpId;

            uint tmpUnix = weRecentUnix[j];
            weRecentUnix[j] = weRecentUnix[j + 1];
            weRecentUnix[j + 1] = tmpUnix;
        }
    }
}

bool WE_RecentDisconnects_AddBufferContains( const String &in steamid )
{
    for ( int a = 0; a < weRecentAddCount; a++ )
    {
        if ( weRecentAddIds[a] == steamid )
            return true;
    }
    return false;
}

// Upsert the add buffer, merge with concurrent writes, sort, cap, and queue
// only changed keys. If stampedNow, buffer ids use WE_UnixSeconds().
bool WE_RecentDisconnects_MergeAddBuffer( bool stampedNow )
{
    if ( weRecentAddCount <= 0 )
        return false;

    String data = WE_StoreLoad( WE_RecentDisconnectsPath() );
    WE_RecentDisconnects_ParseIntoWork( data );

    for ( int i = 0; i < weRecentAddCount; i++ )
    {
        String steamid = weRecentAddIds[i];
        if ( !WE_ValidSteamId( steamid ) || WE_RecentDisconnects_WorkContains( steamid ) )
            continue;
        if ( weRecentCount >= WE_RECENT_WORK_MAX )
            break;
        weRecentIds[weRecentCount] = steamid;
        weRecentUnix[weRecentCount] = 0;
        weRecentCount++;
    }

    uint nowSec = stampedNow ? WE_UnixSeconds() : 0;
    for ( int i = 0; i < weRecentCount; i++ )
    {
        if ( stampedNow && WE_RecentDisconnects_AddBufferContains( weRecentIds[i] ) )
            weRecentUnix[i] = nowSec;
        else
            weRecentUnix[i] = WE_UserLeaveUnix( weRecentIds[i] );
    }

    WE_RecentDisconnects_SortWorkDesc();

    int keep = weRecentCount;
    if ( keep > WE_MAX_RECENT_DISCONNECTS )
        keep = WE_MAX_RECENT_DISCONNECTS;

    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        String key;
        String value;
        if ( !WE_SplitKeyValue( line, key, value ) )
            continue;
        if ( key.len() <= WE_RECENT_KEY_PREFIX.len()
            || key.substr( 0, WE_RECENT_KEY_PREFIX.len() ) != WE_RECENT_KEY_PREFIX )
            continue;
        String steamid = key.substr( WE_RECENT_KEY_PREFIX.len(), key.len() - WE_RECENT_KEY_PREFIX.len() );
        bool retained = false;
        for ( int i = 0; i < keep; i++ )
        {
            if ( weRecentIds[i] == steamid )
            {
                retained = true;
                break;
            }
        }
        if ( !retained )
            WE_StoreDelete( WE_RecentDisconnectsPath(), WE_RECENT_DISCONNECTS_LOCK, key );
    }

    for ( int i = 0; i < keep; i++ )
    {
        if ( weRecentIds[i].len() == 0 )
            continue;
        WE_StoreSet( WE_RecentDisconnectsPath(), WE_RECENT_DISCONNECTS_LOCK,
            WE_RECENT_KEY_PREFIX + weRecentIds[i], "" + weRecentUnix[i] );
    }
    return WE_StoreFlushPath( WE_RecentDisconnectsPath() );
}

bool WE_RecentDisconnects_MergeOne( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    weRecentAddCount = 1;
    weRecentAddIds[0] = steamid;
    return WE_RecentDisconnects_MergeAddBuffer( true );
}

void WE_UserTouchDisconnected( Client @client )
{
    if ( @client == null )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    WE_UserStampDisconnected( client );
    WE_RecentDisconnects_MergeOne( steamid );
}

bool WE_RecentDisconnects_IsKnown( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    if ( WE_UserExists( steamid ) )
        return true;

    String data = WE_StoreLoad( WE_RecentDisconnectsPath() );
    WE_RecentDisconnects_ParseIntoWork( data );
    return WE_RecentDisconnects_WorkContains( steamid );
}

bool WE_RecentDisconnects_NameMatchesData( const String &in data, const String &in query )
{
    String name = WE_DocGet( data, "name" );
    if ( name.len() == 0 )
        return false;
    return WE_ContainsIgnoreCase( WE_StripColors( name ), query );
}

bool WE_RecentDisconnects_NameEqualsData( const String &in data, const String &in query )
{
    String name = WE_DocGet( data, "name" );
    if ( name.len() == 0 )
        return false;
    return WE_EqualsIgnoreCase( WE_StripColors( name ), query );
}

bool WE_RecentDisconnects_NameMatches( const String &in steamid, const String &in query )
{
    String data;
    if ( !WE_UserLoad( steamid, data ) )
        return false;
    return WE_RecentDisconnects_NameMatchesData( data, query );
}

bool WE_RecentDisconnects_NameEquals( const String &in steamid, const String &in query )
{
    String data;
    if ( !WE_UserLoad( steamid, data ) )
        return false;
    return WE_RecentDisconnects_NameEqualsData( data, query );
}

bool WE_RecentDisconnects_SteamMatches( const String &in steamid, const String &in query )
{
    if ( steamid.len() == 0 || query.len() == 0 )
        return false;
    return WE_ContainsIgnoreCase( steamid, query );
}

bool WE_ClientIsOnlineBySteamId( const String &in steamid )
{
    return @WE_FindClientBySteamId( steamid ) != null;
}

// Listed recents: newest first, skip empty / currently online, cap at WE_MAX_RECENT_DISCONNECTS.
int WE_RecentDisconnects_LoadListed()
{
    String data = WE_StoreLoad( WE_RecentDisconnectsPath() );
    if ( data.len() == 0 )
    {
        WE_RecentDisconnects_ClearWork();
        return 0;
    }

    WE_RecentDisconnects_ParseIntoWork( data );
    for ( int i = 0; i < weRecentCount; i++ )
        weRecentUnix[i] = WE_UserLeaveUnix( weRecentIds[i] );
    WE_RecentDisconnects_SortWorkDesc();

    int write = 0;
    for ( int i = 0; i < weRecentCount; i++ )
    {
        String steamid = weRecentIds[i];
        if ( steamid.len() == 0 )
            continue;
        if ( WE_ClientIsOnlineBySteamId( steamid ) )
            continue;
        if ( write >= WE_MAX_RECENT_DISCONNECTS )
            break;
        if ( write != i )
        {
            weRecentIds[write] = steamid;
            weRecentUnix[write] = weRecentUnix[i];
        }
        write++;
    }
    weRecentCount = write;
    return weRecentCount;
}

// After LoadListed: steamid for display id 900+i, or "" if out of range.
String WE_RecentDisconnects_SteamIdByListId( int listId )
{
    if ( listId < WE_RECENT_ID_BASE )
        return "";
    int index = listId - WE_RECENT_ID_BASE;
    if ( index < 0 || index >= weRecentCount )
        return "";
    return weRecentIds[index];
}

String WE_RecentDisconnects_FindBy( const String &in query, bool byName )
{
    if ( query.len() == 0 )
        return "";

    WE_RecentDisconnects_LoadListed();

    int matchCount = 0;
    int exactCount = 0;
    String found = "";
    String exact = "";

    for ( int i = 0; i < weRecentCount; i++ )
    {
        String steamid = weRecentIds[i];
        bool matches = false;
        bool isExact = false;

        if ( byName )
        {
            String data;
            WE_UserLoad( steamid, data );
            matches = WE_RecentDisconnects_NameMatchesData( data, query );
            if ( !matches )
                continue;
            isExact = WE_RecentDisconnects_NameEqualsData( data, query );
        }
        else
        {
            matches = WE_RecentDisconnects_SteamMatches( steamid, query );
            if ( !matches )
                continue;
            isExact = WE_EqualsIgnoreCase( steamid, query );
        }

        matchCount++;
        found = steamid;
        if ( isExact )
        {
            exactCount++;
            exact = steamid;
        }
    }

    int kind = WE_UniqueMatchKind( matchCount, exactCount );
    if ( kind == WE_MATCH_UNIQUE )
        return found;
    if ( kind == WE_MATCH_EXACT )
        return exact;
    return "";
}

String WE_RecentDisconnects_FindName( const String &in query )
{
    return WE_RecentDisconnects_FindBy( query, true );
}

String WE_RecentDisconnects_FindSteam( const String &in query )
{
    return WE_RecentDisconnects_FindBy( query, false );
}

bool WE_RecentDisconnects_QueryAmbiguousBy( const String &in query, bool byName )
{
    if ( query.len() == 0 )
        return false;

    WE_RecentDisconnects_LoadListed();

    int matchCount = 0;
    int exactCount = 0;
    for ( int i = 0; i < weRecentCount; i++ )
    {
        String steamid = weRecentIds[i];
        bool matches = false;
        bool isExact = false;

        if ( byName )
        {
            String data;
            WE_UserLoad( steamid, data );
            matches = WE_RecentDisconnects_NameMatchesData( data, query );
            if ( !matches )
                continue;
            isExact = WE_RecentDisconnects_NameEqualsData( data, query );
        }
        else
        {
            matches = WE_RecentDisconnects_SteamMatches( steamid, query );
            if ( !matches )
                continue;
            isExact = WE_EqualsIgnoreCase( steamid, query );
        }

        matchCount++;
        if ( isExact )
            exactCount++;
    }
    return WE_UniqueMatchKind( matchCount, exactCount ) == WE_MATCH_AMBIGUOUS;
}

void WE_RecentDisconnects_MergeConnected()
{
    weRecentAddCount = 0;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null )
            continue;
        String steamid = WE_SteamId( client );
        if ( steamid.len() == 0 )
            continue;
        if ( weRecentAddCount >= WE_RECENT_WORK_MAX )
            break;
        weRecentAddIds[weRecentAddCount] = steamid;
        weRecentAddCount++;
    }
    if ( weRecentAddCount > 0 )
        WE_RecentDisconnects_MergeAddBuffer( false );
}

void WE_Users_OnShutdown()
{
    weRecentAddCount = 0;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null )
            continue;
        String steamid = WE_SteamId( client );
        if ( steamid.len() == 0 )
            continue;

        WE_UserStampDisconnected( client );
        if ( weRecentAddCount < WE_RECENT_WORK_MAX )
        {
            weRecentAddIds[weRecentAddCount] = steamid;
            weRecentAddCount++;
        }
    }
    if ( weRecentAddCount > 0 )
        WE_RecentDisconnects_MergeAddBuffer( true );
}

void WE_Users_Init()
{
    // Existing clients keep their user document cached across the map start.
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null )
            continue;
        String steamid = WE_SteamId( client );
        if ( steamid.len() > 0 )
            WE_UserEnsureLoaded( steamid );
    }
    WE_RecentDisconnects_MergeConnected();
}
