// Statistics persistence. One document per known player holds summaries keyed
// by mode+scope and bounded recent-session history. The index document is only
// the player-id list because the engine has no directory enumeration API.
// All mutations go through the shared storage queue so unrelated keys survive.

array<WE_StatsSummary@> weStatsSummaries;
array<WE_StatsRaceBest@> weStatsRaceBests;
String[] weStatsIndexIds;
bool weStatsIndexLoaded = false;
int weStatsMaintenanceCursor = 0;
uint weStatsNextMaintenance = 0;

String WE_Stats_PlayerPath( const String &in steamid )
{
    if ( !WE_ValidSteamId( steamid ) )
        return "";
    return WE_StatsPrefix() + "players/" + steamid + ".txt";
}

String WE_Stats_PlayerLock( const String &in steamid )
{
    return "stats_" + steamid;
}

String WE_Stats_SummaryKey( const String &in mode, const String &in scope )
{
    return "b" + mode.len() + "_" + mode + scope;
}

bool WE_Stats_IsSummaryKey( const String &in key )
{
    if ( key.len() < 4 || key.substr( 0, 1 ) != "b" )
        return false;
    uint i = 1;
    while ( i < key.len() )
    {
        String ch = key.substr( i, 1 );
        if ( ch == "_" )
            break;
        if ( !WE_CharInSet( ch, "0123456789" ) )
            return false;
        i++;
    }
    return i > 1 && i + 1 < key.len() && key.substr( i, 1 ) == "_";
}

String WE_Stats_HistoryKey( const String &in sessionId )
{
    return "h_" + sessionId;
}

WE_StatsSummary@ WE_Stats_FindSummary( const String &in steamid, const String &in mode,
    const String &in scope )
{
    for ( uint i = 0; i < weStatsSummaries.length(); i++ )
    {
        WE_StatsSummary@ s = weStatsSummaries[i];
        if ( @s == null )
            continue;
        if ( s.steamid == steamid && s.mode == mode && s.scope == scope )
            return s;
    }
    return null;
}

void WE_Stats_IndexEnsure( const String &in steamid, const String &in name )
{
    if ( !WE_ValidSteamId( steamid ) )
        return;
    bool known = false;
    for ( uint i = 0; i < weStatsIndexIds.length(); i++ )
    {
        if ( weStatsIndexIds[i] == steamid )
        {
            known = true;
            break;
        }
    }
    if ( known )
        return;
    weStatsIndexIds.insertLast( steamid );
    WE_StoreSet( WE_StatsIndexPath(), WE_STATS_INDEX_LOCK, "p_" + steamid,
        WE_SanitizeField( WE_StripColors( name ) ) );
}

WE_StatsSummary@ WE_Stats_EnsureSummary( const String &in steamid, const String &in name,
    const String &in mode, const String &in scope, const String &in period, uint now )
{
    WE_StatsSummary@ s = WE_Stats_FindSummary( steamid, mode, scope );
    if ( @s != null )
    {
        // The period scope is fixed (at most two summaries per mode); rollover
        // resets it in place instead of accumulating historical keys.
        if ( scope == WE_STATS_SCOPE_PERIOD && s.period != period )
        {
            s.period = period;
            s.updated = now;
            s.rating = WE_STATS_RATING_START;
            s.rd = WE_STATS_RD_START;
            s.rated = 0;
            for ( int i = 0; i < WE_STATS_COUNT; i++ )
                s.counters[i] = 0;
        }
        return s;
    }

    @s = WE_StatsSummary();
    s.steamid = steamid;
    s.name = WE_SanitizeField( WE_StripColors( name ) );
    s.mode = mode;
    s.scope = scope;
    s.period = scope == WE_STATS_SCOPE_PERIOD ? period : "";
    s.updated = now;
    s.rating = WE_STATS_RATING_START;
    s.rd = WE_STATS_RD_START;
    s.rated = 0;
    weStatsSummaries.insertLast( @s );
    WE_Stats_IndexEnsure( steamid, s.name );
    return s;
}

String WE_Stats_EncodeSummary( WE_StatsSummary @s )
{
    if ( @s == null )
        return "";
    String[] fields( 11 + WE_STATS_COUNT );
    fields[0] = "" + WE_STATS_VERSION;
    fields[1] = s.mode;
    fields[2] = s.scope;
    fields[3] = s.period;
    fields[4] = s.steamid;
    fields[5] = s.name;
    fields[6] = "" + s.updated;
    fields[7] = "" + s.rating;
    fields[8] = "" + s.rd;
    fields[9] = "" + s.rated;
    fields[10] = "" + WE_STATS_COUNT;
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        fields[11 + i] = "" + s.counters[i];
    return WE_Record_Join( fields );
}

WE_StatsSummary@ WE_Stats_DecodeSummary( const String &in encoded )
{
    if ( encoded.len() == 0 )
        return null;
    String[] fields;
    WE_Record_Split( encoded, fields );
    if ( fields.length() < 11 || fields[0] != "" + WE_STATS_VERSION )
        return null;
    if ( !WE_ValidSteamId( fields[4] ) )
        return null;
    String mode = WE_SanitizeKey( fields[1] );
    String scope = fields[2];
    if ( mode.len() == 0 )
        return null;
    if ( scope != WE_STATS_SCOPE_ALL && scope != WE_STATS_SCOPE_PERIOD )
        return null;
    if ( !fields[10].isNumerical() )
        return null;
    int storedCount = fields[10].toInt();
    if ( storedCount < 0 || storedCount > WE_STATS_COUNT )
        return null;
    if ( fields.length() < uint( 11 + storedCount ) )
        return null;

    WE_StatsSummary@ s = WE_StatsSummary();
    s.mode = mode;
    s.scope = scope;
    s.period = fields[3];
    s.steamid = fields[4];
    s.name = WE_SanitizeField( WE_StripColors( fields[5] ) );
    s.updated = fields[6].isNumerical() ? uint( fields[6].toInt() ) : 0;
    s.rating = fields[7].isNumerical() ? fields[7].toInt() : WE_STATS_RATING_START;
    s.rd = fields[8].isNumerical() ? fields[8].toInt() : WE_STATS_RD_START;
    s.rated = fields[9].isNumerical() ? fields[9].toInt() : 0;
    for ( int i = 0; i < storedCount; i++ )
    {
        if ( fields[11 + i].isNumerical() )
            s.counters[i] = fields[11 + i].toInt();
    }
    return s;
}

String WE_Stats_EncodeHistory( WE_StatsHistory @h )
{
    if ( @h == null )
        return "";
    String[] fields( 8 + WE_STATS_COUNT );
    fields[0] = "" + WE_STATS_VERSION;
    fields[1] = h.sessionId;
    fields[2] = h.mode;
    fields[3] = h.map;
    fields[4] = h.period;
    fields[5] = "" + h.endUnix;
    fields[6] = "" + h.result;
    fields[7] = "" + WE_STATS_COUNT;
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        fields[8 + i] = "" + h.counters[i];
    return WE_Record_Join( fields );
}

WE_StatsHistory@ WE_Stats_DecodeHistory( const String &in encoded )
{
    if ( encoded.len() == 0 )
        return null;
    String[] fields;
    WE_Record_Split( encoded, fields );
    if ( fields.length() < 8 || fields[0] != "" + WE_STATS_VERSION )
        return null;
    if ( !fields[5].isNumerical() || !fields[6].isNumerical() || !fields[7].isNumerical() )
        return null;
    int storedCount = fields[7].toInt();
    if ( storedCount < 0 || storedCount > WE_STATS_COUNT )
        return null;
    if ( fields.length() < uint( 8 + storedCount ) )
        return null;

    WE_StatsHistory@ h = WE_StatsHistory();
    h.sessionId = fields[1];
    h.mode = fields[2];
    h.map = fields[3];
    h.period = fields[4];
    h.endUnix = uint( fields[5].toInt() );
    h.result = fields[6].toInt();
    for ( int i = 0; i < storedCount; i++ )
    {
        if ( fields[8 + i].isNumerical() )
            h.counters[i] = fields[8 + i].toInt();
    }
    return h;
}

void WE_Stats_SaveSummary( WE_StatsSummary @s )
{
    if ( @s == null )
        return;
    String path = WE_Stats_PlayerPath( s.steamid );
    if ( path.len() == 0 )
        return;
    WE_StoreSet( path, WE_Stats_PlayerLock( s.steamid ),
        WE_Stats_SummaryKey( s.mode, s.scope ), WE_Stats_EncodeSummary( s ) );
}

void WE_Stats_AddHistory( const String &in steamid, WE_StatsHistory @h )
{
    if ( @h == null )
        return;
    String path = WE_Stats_PlayerPath( steamid );
    if ( path.len() == 0 )
        return;
    WE_StoreSet( path, WE_Stats_PlayerLock( steamid ), WE_Stats_HistoryKey( h.sessionId ),
        WE_Stats_EncodeHistory( h ) );
}

bool WE_Stats_HistoryExpired( uint endUnix, uint now )
{
    int days = we_stats_retention_days.integer;
    if ( days <= 0 || now <= endUnix )
        return false;
    if ( days > 36500 )
        days = 36500;
    uint seconds = uint( days ) * 86400;
    return ( now - endUnix ) > seconds;
}

// Removes expired history and bounds each player's history to the newest N
// entries. Summary keys are never touched: overall and period totals survive
// detail expiration by design.
void WE_Stats_PruneHistory( const String &in steamid, uint now )
{
    String path = WE_Stats_PlayerPath( steamid );
    if ( path.len() == 0 )
        return;
    String data = WE_StoreLoad( path );
    if ( data.len() == 0 )
        return;

    String[] keys;
    uint[] stamps;
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        String k;
        String v;
        if ( !WE_SplitKeyValue( line, k, v ) || k.len() < 3 || k.substr( 0, 2 ) != "h_" )
            continue;
        WE_StatsHistory@ h = WE_Stats_DecodeHistory( v );
        if ( @h == null )
        {
            // No migration path yet: legacy/unreadable detail entries are
            // simply removed by the bounded cleanup pass.
            WE_StoreDelete( path, WE_Stats_PlayerLock( steamid ), k );
            continue;
        }
        keys.insertLast( k );
        stamps.insertLast( h.endUnix );
    }
    if ( keys.length() == 0 )
        return;

    // newest first
    for ( uint i = 0; i + 1 < stamps.length(); i++ )
    {
        for ( uint j = 0; j + 1 < stamps.length() - i; j++ )
        {
            if ( stamps[j] >= stamps[j + 1] )
                continue;
            uint tmpStamp = stamps[j];
            stamps[j] = stamps[j + 1];
            stamps[j + 1] = tmpStamp;
            String tmpKey = keys[j];
            keys[j] = keys[j + 1];
            keys[j + 1] = tmpKey;
        }
    }

    for ( uint i = 0; i < keys.length(); i++ )
    {
        bool remove = ( int( i ) >= WE_STATS_MAX_HISTORY );
        if ( WE_Stats_HistoryExpired( stamps[i], now ) )
            remove = true;
        if ( remove )
            WE_StoreDelete( path, WE_Stats_PlayerLock( steamid ), keys[i] );
    }
}

String WE_Stats_RaceBestKey( const String &in map )
{
    return "t_" + WE_SanitizeKey( map.tolower() );
}

String WE_Stats_EncodeRaceBest( WE_StatsRaceBest @r )
{
    if ( @r == null )
        return "";
    String[] fields( 5 );
    fields[0] = "" + WE_STATS_VERSION;
    fields[1] = r.map;
    fields[2] = "" + r.timeMs;
    fields[3] = "" + r.updated;
    fields[4] = r.name;
    return WE_Record_Join( fields );
}

WE_StatsRaceBest@ WE_Stats_DecodeRaceBest( const String &in steamid, const String &in encoded )
{
    if ( encoded.len() == 0 || !WE_ValidSteamId( steamid ) )
        return null;
    String[] fields;
    WE_Record_Split( encoded, fields );
    if ( fields.length() < 5 || fields[0] != "" + WE_STATS_VERSION )
        return null;
    if ( !fields[2].isNumerical() || !fields[3].isNumerical() )
        return null;
    WE_StatsRaceBest@ r = WE_StatsRaceBest();
    r.steamid = steamid;
    r.map = fields[1];
    r.timeMs = fields[2].toInt();
    r.updated = uint( fields[3].toInt() );
    r.name = WE_SanitizeField( WE_StripColors( fields[4] ) );
    if ( r.map.len() == 0 || r.timeMs <= 0 )
        return null;
    return r;
}

WE_StatsRaceBest@ WE_Stats_FindRaceBest( const String &in steamid, const String &in map )
{
    for ( uint i = 0; i < weStatsRaceBests.length(); i++ )
    {
        WE_StatsRaceBest@ r = weStatsRaceBests[i];
        if ( @r != null && r.steamid == steamid && r.map == map )
            return r;
    }
    return null;
}

void WE_Stats_UpdateRaceBest( const String &in steamid, const String &in name,
    const String &in map, int timeMs, uint now, bool &out improved )
{
    improved = false;
    if ( timeMs <= 0 || map.len() == 0 )
        return;
    WE_StatsRaceBest@ r = WE_Stats_FindRaceBest( steamid, map );
    if ( @r != null && timeMs >= r.timeMs )
        return;
    if ( @r == null )
    {
        @r = WE_StatsRaceBest();
        r.steamid = steamid;
        r.map = map;
        weStatsRaceBests.insertLast( @r );
    }
    r.name = WE_SanitizeField( WE_StripColors( name ) );
    r.timeMs = timeMs;
    r.updated = now;
    improved = true;
}

void WE_Stats_SaveRaceBest( WE_StatsRaceBest @r )
{
    if ( @r == null )
        return;
    String path = WE_Stats_PlayerPath( r.steamid );
    if ( path.len() == 0 )
        return;
    WE_StoreSet( path, WE_Stats_PlayerLock( r.steamid ), WE_Stats_RaceBestKey( r.map ),
        WE_Stats_EncodeRaceBest( r ) );
}

void WE_Stats_LoadHistory( const String &in steamid, array<WE_StatsHistory@> @outHistory )
{
    if ( @outHistory == null )
        return;
    String path = WE_Stats_PlayerPath( steamid );
    if ( path.len() == 0 )
        return;
    String data = WE_StoreLoad( path );
    if ( data.len() == 0 )
        return;

    uint now = WE_UnixSeconds();
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        String k;
        String v;
        if ( !WE_SplitKeyValue( line, k, v ) || k.len() < 3 || k.substr( 0, 2 ) != "h_" )
            continue;
        WE_StatsHistory@ h = WE_Stats_DecodeHistory( v );
        if ( @h == null || WE_Stats_HistoryExpired( h.endUnix, now ) )
            continue;
        outHistory.insertLast( @h );
    }

    // newest first
    for ( uint i = 0; i + 1 < outHistory.length(); i++ )
    {
        for ( uint j = 0; j + 1 < outHistory.length() - i; j++ )
        {
            WE_StatsHistory@ a = outHistory[j];
            WE_StatsHistory@ b = outHistory[j + 1];
            if ( a.endUnix >= b.endUnix )
                continue;
            @outHistory[j] = b;
            @outHistory[j + 1] = a;
        }
    }
}

void WE_Stats_LoadAll()
{
    weStatsSummaries.resize( 0 );
    weStatsRaceBests.resize( 0 );
    weStatsIndexIds.resize( 0 );
    weStatsIndexLoaded = true;
    weStatsMaintenanceCursor = 0;
    weStatsNextMaintenance = 0;

    String indexData = WE_StoreLoad( WE_StatsIndexPath() );
    String line;
    uint pos = 0;
    while ( WE_NextLine( indexData, pos, line, pos ) )
    {
        String k;
        String v;
        if ( !WE_SplitKeyValue( line, k, v ) || k.len() < 19 || k.substr( 0, 2 ) != "p_" )
            continue;
        String steamid = k.substr( 2 );
        if ( !WE_ValidSteamId( steamid ) )
            continue;
        bool duplicate = false;
        for ( uint i = 0; i < weStatsIndexIds.length(); i++ )
        {
            if ( weStatsIndexIds[i] == steamid )
            {
                duplicate = true;
                break;
            }
        }
        if ( !duplicate )
            weStatsIndexIds.insertLast( steamid );
    }

    for ( uint p = 0; p < weStatsIndexIds.length(); p++ )
    {
        String path = WE_Stats_PlayerPath( weStatsIndexIds[p] );
        if ( path.len() == 0 )
            continue;
        String data = WE_StoreLoad( path );
        uint at = 0;
        while ( WE_NextLine( data, at, line, at ) )
        {
            String k;
            String v;
            if ( !WE_SplitKeyValue( line, k, v ) )
                continue;
            if ( k.len() > 2 && k.substr( 0, 2 ) == "t_" )
            {
                WE_StatsRaceBest@ r = WE_Stats_DecodeRaceBest( weStatsIndexIds[p], v );
                if ( @r != null && @WE_Stats_FindRaceBest( r.steamid, r.map ) == null )
                    weStatsRaceBests.insertLast( @r );
                continue;
            }
            if ( !WE_Stats_IsSummaryKey( k ) )
                continue;
            WE_StatsSummary@ s = WE_Stats_DecodeSummary( v );
            if ( @s == null )
                continue;
            if ( s.scope == WE_STATS_SCOPE_PERIOD && s.period != WE_Stats_CurrentPeriod() )
                continue;
            if ( @WE_Stats_FindSummary( s.steamid, s.mode, s.scope ) != null )
                continue;
            weStatsSummaries.insertLast( @s );
        }
    }
}

void WE_Stats_MaintenanceStep()
{
    if ( !weStatsIndexLoaded || weStatsIndexIds.length() == 0 )
        return;
    if ( weStatsMaintenanceCursor >= int( weStatsIndexIds.length() ) )
        weStatsMaintenanceCursor = 0;
    String steamid = weStatsIndexIds[weStatsMaintenanceCursor];
    weStatsMaintenanceCursor++;
    WE_Stats_PruneHistory( steamid, WE_UnixSeconds() );
}
