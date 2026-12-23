// Ban list storage — one escaped record per SteamID in a server document.
// Key format: ban_<steamid>=created~username~clan~byName~bySteam~reason.

const int WE_MAX_BANS = 256;
const String WE_BANLIST_PATH = "warfork-extended/banlist.txt";
const String WE_BANLIST_LOCK = "banlist";
const String WE_BANLIST_PREFIX = "ban_";
const uint WE_BANLIST_RELOAD_INTERVAL_MS = 2000;

String[] weBanListUnix( WE_MAX_BANS );
String[] weBanListSteamId( WE_MAX_BANS );
String[] weBanListUsername( WE_MAX_BANS );
String[] weBanListClan( WE_MAX_BANS );
String[] weBanListByUsername( WE_MAX_BANS );
String[] weBanListBySteamId( WE_MAX_BANS );
String[] weBanListReason( WE_MAX_BANS );
int weBanListCount = 0;
uint weBanListNextReload = 0;

bool WE_BanList_Enabled()
{
    return we_feature_banlist.integer == 1;
}

void WE_BanList_Clear()
{
    weBanListCount = 0;
}

bool WE_BanList_AddRecord( const String &in steamid, const String &in unix,
    const String &in username, const String &in clan, const String &in byName,
    const String &in bySteam, const String &in reason )
{
    if ( !WE_ValidSteamId( steamid ) || weBanListCount >= WE_MAX_BANS )
        return false;
    for ( int i = 0; i < weBanListCount; i++ )
    {
        if ( weBanListSteamId[i] != steamid )
            continue;
        weBanListUnix[i] = unix;
        weBanListUsername[i] = username;
        weBanListClan[i] = clan;
        weBanListByUsername[i] = byName;
        weBanListBySteamId[i] = bySteam;
        weBanListReason[i] = reason;
        return true;
    }

    int i = weBanListCount;
    weBanListUnix[i] = unix;
    weBanListSteamId[i] = steamid;
    weBanListUsername[i] = username;
    weBanListClan[i] = clan;
    weBanListByUsername[i] = byName;
    weBanListBySteamId[i] = bySteam;
    weBanListReason[i] = reason;
    weBanListCount++;
    return true;
}

String WE_BanList_EncodeRecord( int index )
{
    String[] fields( 6 );
    fields[0] = weBanListUnix[index];
    fields[1] = weBanListUsername[index];
    fields[2] = weBanListClan[index];
    fields[3] = weBanListByUsername[index];
    fields[4] = weBanListBySteamId[index];
    fields[5] = weBanListReason[index];
    return WE_Record_Join( fields );
}

bool WE_BanList_ParseDocumentLine( const String &in line )
{
    String key;
    String value;
    if ( !WE_SplitKeyValue( line, key, value ) )
        return false;
    if ( key.len() <= WE_BANLIST_PREFIX.len()
        || key.substr( 0, WE_BANLIST_PREFIX.len() ) != WE_BANLIST_PREFIX )
        return false;

    String steamid = key.substr( WE_BANLIST_PREFIX.len(), key.len() - WE_BANLIST_PREFIX.len() );
    String[] fields;
    WE_Record_Split( value, fields );
    if ( fields.length() != 6 )
        return false;
    return WE_BanList_AddRecord( steamid, fields[0], fields[1], fields[2],
        fields[3], fields[4], fields[5] );
}

void WE_BanList_Reload()
{
    WE_BanList_Clear();
    String data = WE_StoreLoad( WE_BANLIST_PATH );

    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( WE_Trim( line ).len() > 0 )
            WE_BanList_ParseDocumentLine( line );
    }
}

bool WE_BanList_IsSteamBanned( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return false;
    for ( int i = 0; i < weBanListCount; i++ )
    {
        if ( weBanListSteamId[i] == steamid )
            return true;
    }
    return false;
}

const int WE_BANLIST_ADD_OK = 0;
const int WE_BANLIST_ADD_EXISTS = 1;
const int WE_BANLIST_ADD_FULL = 2;
const int WE_BANLIST_ADD_FAILED = 3;

int WE_BanList_AddSteam( Client @actor, const String &in steamid,
    const String &in username, const String &in clan, const String &in reason )
{
    if ( !WE_BanList_Enabled() || !WE_ValidSteamId( steamid ) )
        return WE_BANLIST_ADD_FAILED;
    WE_BanList_Reload();
    if ( WE_BanList_IsSteamBanned( steamid ) )
        return WE_BANLIST_ADD_EXISTS;
    if ( weBanListCount >= WE_MAX_BANS )
        return WE_BANLIST_ADD_FULL;

    String byName = "";
    String bySteam = "";
    if ( @actor != null )
    {
        byName = WE_SanitizeField( actor.name );
        bySteam = WE_SteamId( actor );
    }
    if ( !WE_BanList_AddRecord( steamid, WE_UnixTimestamp(), username, clan,
        byName, bySteam, reason ) )
        return WE_BANLIST_ADD_FAILED;

    String key = WE_BANLIST_PREFIX + steamid;
    int index = weBanListCount - 1;
    if ( !WE_StoreSet( WE_BANLIST_PATH, WE_BANLIST_LOCK, key, WE_BanList_EncodeRecord( index ) ) )
        return WE_BANLIST_ADD_FAILED;
    if ( !WE_StoreFlushPath( WE_BANLIST_PATH ) )
    {
        WE_StoreDiscardPending( WE_BANLIST_PATH, key );
        WE_BanList_Reload();
        return WE_BANLIST_ADD_FAILED;
    }
    return WE_BANLIST_ADD_OK;
}

int WE_BanList_Add( Client @actor, Client @target, const String &in reason )
{
    if ( @target == null )
        return WE_BANLIST_ADD_FAILED;
    String steamid = WE_SteamId( target );
    if ( steamid.len() == 0 )
        return WE_BANLIST_ADD_FAILED;
    return WE_BanList_AddSteam( actor, steamid, target.name, target.clanName, reason );
}

bool WE_BanList_RemoveIndex( int index )
{
    if ( index < 0 || index >= weBanListCount )
        return false;
    String steamid = weBanListSteamId[index];
    String key = WE_BANLIST_PREFIX + steamid;
    if ( !WE_StoreDelete( WE_BANLIST_PATH, WE_BANLIST_LOCK, key ) )
        return false;
    if ( !WE_StoreFlushPath( WE_BANLIST_PATH ) )
    {
        WE_StoreDiscardPending( WE_BANLIST_PATH, key );
        return false;
    }

    for ( int i = index; i < weBanListCount - 1; i++ )
    {
        weBanListUnix[i] = weBanListUnix[i + 1];
        weBanListSteamId[i] = weBanListSteamId[i + 1];
        weBanListUsername[i] = weBanListUsername[i + 1];
        weBanListClan[i] = weBanListClan[i + 1];
        weBanListByUsername[i] = weBanListByUsername[i + 1];
        weBanListBySteamId[i] = weBanListBySteamId[i + 1];
        weBanListReason[i] = weBanListReason[i + 1];
    }
    weBanListCount--;
    return true;
}

void WE_BanList_PrintList( WE_Reply @reply )
{
    if ( @reply == null )
        return;

    int shown = 0;
    for ( int i = 0; i < weBanListCount; i++ )
    {
        if ( weBanListSteamId[i].len() == 0 )
            continue;
        if ( shown == 0 )
        {
            reply.AddTitle( WE_MSG_TITLE_BANNED );
            WE_Reply_BeginPlayersTable( reply, false );
        }
        WE_Reply_AddOfflineRow( reply, i, weBanListUsername[i], weBanListClan[i],
            weBanListSteamId[i], false );
        shown++;
    }
    if ( shown == 0 )
        reply.AddLine( WE_MSG_UNBAN_NONE );
}
