// Player-facing statistics commands. Views are composed live from committed
// summaries plus the active session; pages are snapshots per invocation.

String WE_Stats_FmtKD( int kills, int deaths )
{
    if ( deaths <= 0 )
        return "" + kills + ".00";
    return WE_Stats_FmtTwoDecimals( kills, deaths );
}

String WE_Stats_DefaultMode()
{
    String mode = WE_Stats_ModeKey();
    if ( mode.len() == 0 )
        return "unknown";
    return mode;
}

String WE_Stats_RankValue( WE_StatsRow @row )
{
    if ( @row == null )
        return "-";
    return "" + ( row.rating - row.rd );
}

void WE_Stats_AddServerTotals( WE_Reply @reply, array<WE_StatsRow@> @rows )
{
    if ( @reply == null || @rows == null )
        return;
    int sessions = 0;
    int playtime = 0;
    int kills = 0;
    int deaths = 0;
    int damage = 0;
    int live = 0;
    for ( uint i = 0; i < rows.length(); i++ )
    {
        WE_StatsRow@ r = rows[i];
        if ( @r == null )
            continue;
        sessions += r.counters[WE_STATS_SESSIONS];
        playtime += r.counters[WE_STATS_PLAYTIME];
        kills += r.counters[WE_STATS_KILLS];
        deaths += r.counters[WE_STATS_DEATHS];
        damage += r.counters[WE_STATS_DAMAGE_DEALT];
        if ( r.live )
            live++;
    }
    reply.AddLine( WE_T( WE_I18N_STATS_SERVER_TOTALS, "" + sessions,
        "" + rows.length(), WE_Stats_FmtDuration( playtime ), "" + kills,
        "" + deaths, "" + damage, "" + live ) );
}

String WE_Stats_PageSuffix( const String &in mode, const String &in scope )
{
    String suffix = "";
    if ( mode != WE_Stats_DefaultMode() )
        suffix += WE_T( WE_I18N_STATS_PAGE_SUFFIX_MODE, mode );
    if ( scope != WE_STATS_SCOPE_PERIOD )
        suffix += WE_T( WE_I18N_STATS_PAGE_SUFFIX_SCOPE,
            WE_Stats_ScopeLabel( scope ) );
    return suffix;
}

void WE_Stats_ShowBoard( Client @client, const String &in mode, const String &in scope,
    array<WE_StatsRow@> @rows, int page )
{
    WE_Reply reply;
    reply.AddTitle( WE_T( WE_I18N_STATS_GLOBAL_TITLE, WE_Stats_DisplayValue( mode ),
        WE_Stats_ScopeLabel( scope ) ) );
    WE_Stats_AddServerTotals( reply, rows );

    if ( rows.length() == 0 )
    {
        reply.AddLine( WE_T( WE_I18N_STATS_NO_DATA ) );
        reply.Send( client );
        return;
    }

    int totalPages = WE_PaginationPageCount( int( rows.length() ) );
    int start = 0;
    int end = 0;
    if ( !WE_PaginationRange( int( rows.length() ), page, start, end ) )
    {
        reply.AddLine( WE_T( WE_I18N_STATS_NO_PLAYERS_PAGE, "" + page,
            "" + totalPages ) );
        reply.Send( client );
        return;
    }

    reply.TableBegin( 8 );
    reply.TableAddRow();
    reply.TableSet( 0, "#" );
    reply.TableSet( 1, WE_T( WE_I18N_STATS_COL_PLAYER ) );
    reply.TableSet( 2, WE_T( WE_I18N_STATS_COL_RATING ) );
    reply.TableSet( 3, WE_T( WE_I18N_STATS_COL_GAMES ) );
    reply.TableSet( 4, WE_T( WE_I18N_STATS_COL_WLD ) );
    reply.TableSet( 5, WE_T( WE_I18N_STATS_COL_WINPCT ) );
    reply.TableSet( 6, WE_T( WE_I18N_STATS_COL_KD ) );
    reply.TableSet( 7, WE_T( WE_I18N_STATS_COL_STATUS ) );

    for ( int i = start; i < end; i++ )
    {
        WE_StatsRow@ row = rows[i];
        int wins = row.counters[WE_STATS_WINS];
        int losses = row.counters[WE_STATS_LOSSES];
        int draws = row.counters[WE_STATS_DRAWS];
        int decided = wins + losses + draws;
        reply.TableAddRow();
        reply.TableSet( 0, "" + ( i + 1 ) );
        reply.TableSet( 1, WE_StripColors( row.name ).len() > 0
            ? WE_StripColors( row.name ) : WE_T( WE_I18N_UNKNOWN ) );
        reply.TableSet( 2, WE_Stats_RankValue( row ) );
        reply.TableSet( 3, "" + row.counters[WE_STATS_SESSIONS] );
        reply.TableSet( 4, "" + wins + "-" + losses + "-" + draws );
        reply.TableSet( 5, WE_Stats_FmtPercent( wins, decided ) );
        reply.TableSet( 6, WE_Stats_FmtKD( row.counters[WE_STATS_KILLS],
            row.counters[WE_STATS_DEATHS] ) );
        reply.TableSet( 7, row.live ? WE_T( WE_I18N_STATS_LIVE ) : "" );
    }

    int shownEnd = end;
    String footer = WE_T( WE_I18N_STATS_PAGE_FOOTER, "" + page,
        "" + totalPages, "" + rows.length() );
    if ( shownEnd < int( rows.length() ) )
        footer += WE_T( WE_I18N_STATS_NEXT, "" + ( page + 1 ),
            WE_Stats_PageSuffix( mode, scope ) );
    reply.AddLine( footer );
    reply.Send( client );
}

WE_StatsRow@ WE_Stats_FindRowIn( array<WE_StatsRow@> @rows, const String &in steamid )
{
    if ( @rows == null )
        return null;
    for ( uint i = 0; i < rows.length(); i++ )
    {
        WE_StatsRow@ row = rows[i];
        if ( @row != null && row.steamid == steamid )
            return row;
    }
    return null;
}

String WE_Stats_OverviewLine( const String &in label, WE_StatsRow @row, int rank )
{
    if ( @row == null )
        return WE_T( WE_I18N_STATS_OVERVIEW_NONE, label );
    int played = row.counters[WE_STATS_WINS] + row.counters[WE_STATS_LOSSES]
        + row.counters[WE_STATS_DRAWS];
    return WE_T( WE_I18N_STATS_OVERVIEW, label, "" + rank, "" + row.rating,
        "" + ( row.rating - row.rd ), "" + row.rd,
        "" + row.counters[WE_STATS_SESSIONS],
        "" + row.counters[WE_STATS_WINS], "" + row.counters[WE_STATS_LOSSES],
        "" + row.counters[WE_STATS_DRAWS],
        WE_Stats_FmtPercent( row.counters[WE_STATS_WINS], played ),
        WE_Stats_FmtDuration( row.counters[WE_STATS_PLAYTIME] ) );
}

void WE_Stats_ShowCard( Client @client, const String &in mode, const String &in scope,
    const String &in steamid )
{
    array<WE_StatsRow@> overallRows;
    WE_Stats_BuildRows( mode, WE_STATS_SCOPE_ALL, overallRows, true );
    WE_Stats_SortRows( overallRows );
    WE_StatsRow@ overallRow = WE_Stats_FindRowIn( overallRows, steamid );

    array<WE_StatsRow@> periodRows;
    WE_Stats_BuildRows( mode, WE_STATS_SCOPE_PERIOD, periodRows, true );
    WE_Stats_SortRows( periodRows );
    WE_StatsRow@ periodRow = WE_Stats_FindRowIn( periodRows, steamid );

    WE_StatsRow@ selected = null;
    if ( scope == WE_STATS_SCOPE_ALL )
        @selected = overallRow;
    else
        @selected = periodRow;
    if ( @selected == null )
    {
        WE_Print( client, S_COLOR_YELLOW
            + WE_T( WE_I18N_STATS_NO_PLAYER_SCOPE ) + "\n" );
        return;
    }
    int selectedRank = scope == WE_STATS_SCOPE_ALL
        ? WE_Stats_RankOf( overallRows, steamid )
        : WE_Stats_RankOf( periodRows, steamid );

    WE_Reply reply;
    String displayName = WE_StripColors( selected.name );
    if ( displayName.len() == 0 )
        displayName = WE_T( WE_I18N_UNKNOWN );
    reply.AddTitle( WE_T( WE_I18N_STATS_TITLE, displayName, steamid ) );
    reply.AddLine( WE_T( WE_I18N_STATS_DETAIL_SCOPE, WE_Stats_ScopeLabel( scope ),
        WE_Stats_DisplayValue( mode ), "" + selectedRank ) );
    reply.AddLine( WE_Stats_OverviewLine( WE_T( WE_I18N_STATS_OVERALL ), overallRow,
        WE_Stats_RankOf( overallRows, steamid ) ) );
    reply.AddLine( WE_Stats_OverviewLine( WE_Stats_ScopeLabel( WE_STATS_SCOPE_PERIOD ),
        periodRow, WE_Stats_RankOf( periodRows, steamid ) ) );
    if ( selected.live || ( @overallRow != null && overallRow.live )
         || ( @periodRow != null && periodRow.live ) )
        reply.AddLine( WE_T( WE_I18N_STATS_PROVISIONAL ) );

    int[] c( WE_STATS_COUNT );
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        c[i] = selected.counters[i];
    reply.TableHeader2( WE_T( WE_I18N_STATS_COL_STAT ),
        WE_T( WE_I18N_STATS_COL_TOTAL, WE_Stats_ScopeLabel( scope ) ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SESSIONS ) );
        reply.TableSet( 1, "" + c[WE_STATS_SESSIONS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_RECORD ) );
        reply.TableSet( 1, "" + c[WE_STATS_WINS] + "-" + c[WE_STATS_LOSSES] + "-"
            + c[WE_STATS_DRAWS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_WIN_RATE ) );
        reply.TableSet( 1, WE_Stats_FmtPercent( c[WE_STATS_WINS],
            c[WE_STATS_WINS] + c[WE_STATS_LOSSES] + c[WE_STATS_DRAWS] ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_PLAYTIME ) );
        reply.TableSet( 1, WE_Stats_FmtDuration( c[WE_STATS_PLAYTIME] ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_ALIVE_TIME ) );
        reply.TableSet( 1, WE_Stats_FmtDuration( c[WE_STATS_ALIVE] ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SPAWNS ) );
        reply.TableSet( 1, "" + c[WE_STATS_SPAWNS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SCORE ) );
        reply.TableSet( 1, "" + c[WE_STATS_SCORE] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_KILLS ) );
        reply.TableSet( 1, "" + c[WE_STATS_KILLS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_DEATHS ) );
        reply.TableSet( 1, "" + c[WE_STATS_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_COL_KD ) );
        reply.TableSet( 1, WE_Stats_FmtKD( c[WE_STATS_KILLS], c[WE_STATS_DEATHS] ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SUICIDES_WORLD ) );
        reply.TableSet( 1, "" + c[WE_STATS_SUICIDES] + " / "
            + c[WE_STATS_WORLD_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_TEAM_KILLS_DEATHS ) );
        reply.TableSet( 1, "" + c[WE_STATS_TEAM_KILLS] + " / "
            + c[WE_STATS_TEAM_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_DAMAGE_DEALT ) );
        reply.TableSet( 1, "" + c[WE_STATS_DAMAGE_DEALT] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_DAMAGE_TAKEN ) );
        reply.TableSet( 1, "" + c[WE_STATS_DAMAGE_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_DAMAGE_PER_MIN ) );
        int dpm = c[WE_STATS_PLAYTIME] > 0
            ? c[WE_STATS_DAMAGE_DEALT] * 60 / c[WE_STATS_PLAYTIME] : 0;
        reply.TableSet( 1, "" + dpm );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_TEAM_DAMAGE ) );
        reply.TableSet( 1, "" + c[WE_STATS_TEAM_DAMAGE_DEALT] + " / "
            + c[WE_STATS_TEAM_DAMAGE_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SELF_DAMAGE ) );
        reply.TableSet( 1, "" + c[WE_STATS_SELF_DAMAGE] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_SHOTS_HITS_ACC ) );
        reply.TableSet( 1, "" + c[WE_STATS_SHOTS] + " / " + c[WE_STATS_HITS] + " / "
            + WE_Stats_FmtPercent( c[WE_STATS_HITS], c[WE_STATS_SHOTS] ) );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_DIRECT_AIR ) );
        reply.TableSet( 1, "" + c[WE_STATS_DIRECT_HITS] + " / "
            + c[WE_STATS_AIR_HITS] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_HEALTH_ARMOR ) );
        reply.TableSet( 1, "" + c[WE_STATS_HEALTH_TAKEN] + " / "
            + c[WE_STATS_ARMOR_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_AWARDS ) );
        reply.TableSet( 1, "" + c[WE_STATS_AWARDS] );

    bool hasModeStats = c[WE_STATS_ROUND_WINS] > 0 || c[WE_STATS_BOMB_PICKUPS] > 0
        || c[WE_STATS_BOMB_PLANTS] > 0 || c[WE_STATS_BOMB_DEFUSES] > 0
        || c[WE_STATS_FLAG_CAPTURES] > 0 || c[WE_STATS_FLAG_STEALS] > 0
        || c[WE_STATS_FLAG_RECOVERIES] > 0 || c[WE_STATS_FLAG_CARRIER_KILLS] > 0
        || c[WE_STATS_RACE_FINISHES] > 0;
    if ( hasModeStats )
    {
        reply.TableHeader2( WE_T( WE_I18N_STATS_MODE_STAT ),
            WE_T( WE_I18N_STATS_TOTAL ) );
        if ( c[WE_STATS_ROUND_WINS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_ROUND_WINS ) );
            reply.TableSet( 1, "" + c[WE_STATS_ROUND_WINS] );
        }
        if ( c[WE_STATS_BOMB_PICKUPS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_BOMB_PICKUPS ) );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_PICKUPS] );
        }
        if ( c[WE_STATS_BOMB_PLANTS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_BOMB_PLANTS ) );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_PLANTS] );
        }
        if ( c[WE_STATS_BOMB_DEFUSES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_BOMB_DEFUSES ) );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_DEFUSES] );
        }
        if ( c[WE_STATS_FLAG_CAPTURES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_FLAG_CAPTURES ) );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_CAPTURES] );
        }
        if ( c[WE_STATS_FLAG_STEALS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_FLAG_STEALS ) );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_STEALS] );
        }
        if ( c[WE_STATS_FLAG_RECOVERIES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_FLAG_RECOVERIES ) );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_RECOVERIES] );
        }
        if ( c[WE_STATS_FLAG_CARRIER_KILLS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_FLAG_CARRIER_KILLS ) );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_CARRIER_KILLS] );
        }
        if ( c[WE_STATS_RACE_FINISHES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, WE_T( WE_I18N_STATS_RACE_FINISHES ) );
            reply.TableSet( 1, "" + c[WE_STATS_RACE_FINISHES] );
        }
    }

    int weaponRows = 0;
    for ( int ammo = 1; ammo < AMMO_TOTAL; ammo++ )
    {
        int shotsIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_SHOTS );
        int hitsIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_HITS );
        int dmgIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_DAMAGE );
        if ( shotsIdx < 0 || hitsIdx < 0 || dmgIdx < 0 )
            continue;
        if ( c[shotsIdx] > 0 || c[hitsIdx] > 0 || c[dmgIdx] > 0 )
            weaponRows++;
    }
    if ( weaponRows > 0 )
    {
        reply.TableBegin( 5 );
        reply.TableAddRow();
        reply.TableSet( 0, WE_T( WE_I18N_STATS_COL_WEAPON ) );
        reply.TableSet( 1, WE_T( WE_I18N_STATS_COL_SHOTS ) );
        reply.TableSet( 2, WE_T( WE_I18N_STATS_COL_HITS ) );
        reply.TableSet( 3, WE_T( WE_I18N_STATS_COL_ACCURACY ) );
        reply.TableSet( 4, WE_T( WE_I18N_STATS_COL_DAMAGE ) );
        for ( int ammo = 1; ammo < AMMO_TOTAL; ammo++ )
        {
            int shotsIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_SHOTS );
            int hitsIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_HITS );
            int dmgIdx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_DAMAGE );
            if ( shotsIdx < 0 || hitsIdx < 0 || dmgIdx < 0 )
                continue;
            if ( c[shotsIdx] <= 0 && c[hitsIdx] <= 0 && c[dmgIdx] <= 0 )
                continue;
            reply.TableAddRow();
            reply.TableSet( 0, WE_Stats_AmmoLabel( ammo ) );
            reply.TableSet( 1, "" + c[shotsIdx] );
            reply.TableSet( 2, "" + c[hitsIdx] );
            reply.TableSet( 3, WE_Stats_FmtPercent( c[hitsIdx], c[shotsIdx] ) );
            reply.TableSet( 4, "" + c[dmgIdx] );
        }
    }

    array<WE_StatsRaceBest@> playerBests;
    for ( uint i = 0; i < weStatsRaceBests.length(); i++ )
    {
        WE_StatsRaceBest@ best = weStatsRaceBests[i];
        if ( @best != null && best.steamid == steamid )
            playerBests.insertLast( @best );
    }
    if ( playerBests.length() > 0 )
    {
        // Alphabetical by map for a stable personal card.
        for ( uint i = 1; i < playerBests.length(); i++ )
        {
            WE_StatsRaceBest@ current = playerBests[i];
            int j = int( i ) - 1;
            while ( j >= 0 && WE_StringLess( current.map, playerBests[j].map ) )
            {
                WE_StatsRaceBest@ previous = playerBests[j];
                @playerBests[j + 1] = previous;
                j--;
            }
            @playerBests[j + 1] = current;
        }
        reply.TableBegin( 3 );
        reply.TableAddRow();
        reply.TableSet( 0, WE_T( WE_I18N_STATS_RACE_MAP ) );
        reply.TableSet( 1, WE_T( WE_I18N_STATS_PERSONAL_BEST ) );
        reply.TableSet( 2, WE_T( WE_I18N_STATS_SET ) );
        int shownBests = 0;
        for ( uint i = 0; i < playerBests.length() && shownBests < 20; i++ )
        {
            WE_StatsRaceBest@ best = playerBests[i];
            reply.TableAddRow();
            reply.TableSet( 0, best.map );
            reply.TableSet( 1, WE_Stats_FmtRaceTime( best.timeMs ) );
            reply.TableSet( 2, WE_FormatUnixDate( best.updated ) );
            shownBests++;
        }
    }

    array<WE_StatsHistory@> history;
    WE_Stats_LoadHistory( steamid, history );
    int shown = 0;
    reply.TableBegin( 5 );
    bool historyTable = false;
    for ( uint i = 0; i < history.length() && shown < 5; i++ )
    {
        WE_StatsHistory@ h = history[i];
        if ( @h == null || h.mode != mode )
            continue;
        if ( scope == WE_STATS_SCOPE_PERIOD && h.period != WE_Stats_CurrentPeriod() )
            continue;
        if ( !historyTable )
        {
            reply.TableAddRow();
            reply.TableSet( 0, WE_T( WE_I18N_STATS_DATE ) );
            reply.TableSet( 1, WE_T( WE_I18N_STATS_RESULT ) );
            reply.TableSet( 2, WE_T( WE_I18N_STATS_MAP ) );
            reply.TableSet( 3, WE_T( WE_I18N_STATS_COL_KD ) );
            reply.TableSet( 4, WE_T( WE_I18N_STATS_COL_DAMAGE ) );
            historyTable = true;
        }
        reply.TableAddRow();
        reply.TableSet( 0, WE_FormatUnixDate( h.endUnix ) );
        reply.TableSet( 1, WE_Stats_ResultLabel( h.result ) );
        reply.TableSet( 2, h.map );
        reply.TableSet( 3, WE_Stats_FmtKD( h.counters[WE_STATS_KILLS],
            h.counters[WE_STATS_DEATHS] ) );
        reply.TableSet( 4, "" + h.counters[WE_STATS_DAMAGE_DEALT] );
        shown++;
    }
    if ( !historyTable )
        reply.TableBegin( 1 );

    reply.Send( client );
}

bool WE_Stats_RaceRecordBetter( WE_StatsRaceBest @a, WE_StatsRaceBest @b )
{
    if ( a.timeMs != b.timeMs )
        return a.timeMs < b.timeMs;
    if ( a.updated != b.updated )
        return a.updated < b.updated;
    return WE_StringLess( a.steamid, b.steamid );
}

bool WE_Stats_RaceRecordLive( WE_StatsRaceBest @record )
{
    if ( @record == null || @weStatsSession == null || !weStatsSession.active
         || !weStatsSession.eligible || weStatsSession.map != record.map )
        return false;
    WE_StatsParticipant@ p = WE_Stats_FindParticipant( weStatsSession, record.steamid );
    return @p != null && p.raceBestMs == record.timeMs && p.raceBestDirty;
}

void WE_Stats_ShowRaceBoard( Client @client, const String &in map, int page )
{
    array<WE_StatsRaceBest@> rows;
    for ( uint i = 0; i < weStatsRaceBests.length(); i++ )
    {
        WE_StatsRaceBest@ record = weStatsRaceBests[i];
        if ( @record != null && WE_EqualsIgnoreCase( record.map, map ) )
            rows.insertLast( @record );
    }
    for ( uint i = 1; i < rows.length(); i++ )
    {
        WE_StatsRaceBest@ current = rows[i];
        int j = int( i ) - 1;
        while ( j >= 0 && WE_Stats_RaceRecordBetter( current, rows[j] ) )
        {
            WE_StatsRaceBest@ previous = rows[j];
            @rows[j + 1] = previous;
            j--;
        }
        @rows[j + 1] = current;
    }

    WE_Reply reply;
    reply.AddTitle( WE_T( WE_I18N_STATS_RACE_TITLE, WE_Stats_DisplayValue( map ) ) );
    if ( rows.length() == 0 )
    {
        reply.AddLine( WE_T( WE_I18N_STATS_NO_RACE ) );
        reply.Send( client );
        return;
    }

    int totalPages = WE_PaginationPageCount( int( rows.length() ) );
    int start = 0;
    int end = 0;
    if ( !WE_PaginationRange( int( rows.length() ), page, start, end ) )
    {
        reply.AddLine( WE_T( WE_I18N_STATS_NO_PLAYERS_PAGE, "" + page,
            "" + totalPages ) );
        reply.Send( client );
        return;
    }

    reply.TableBegin( 5 );
    reply.TableAddRow();
    reply.TableSet( 0, "#" );
    reply.TableSet( 1, WE_T( WE_I18N_STATS_COL_PLAYER ) );
    reply.TableSet( 2, WE_T( WE_I18N_STATS_COL_BEST_TIME ) );
    reply.TableSet( 3, WE_T( WE_I18N_STATS_SET ) );
    reply.TableSet( 4, WE_T( WE_I18N_STATS_COL_STATUS ) );
    for ( int i = start; i < end; i++ )
    {
        WE_StatsRaceBest@ record = rows[i];
        String name = WE_StripColors( record.name );
        if ( name.len() == 0 )
            name = WE_T( WE_I18N_UNKNOWN );
        reply.TableAddRow();
        reply.TableSet( 0, "" + ( i + 1 ) );
        reply.TableSet( 1, name );
        reply.TableSet( 2, WE_Stats_FmtRaceTime( record.timeMs ) );
        reply.TableSet( 3, WE_FormatUnixDate( record.updated ) );
        reply.TableSet( 4, WE_Stats_RaceRecordLive( record )
            ? WE_T( WE_I18N_STATS_LIVE ) : "" );
    }
    String footer = WE_T( WE_I18N_STATS_PAGE_FOOTER, "" + page,
        "" + totalPages, "" + rows.length() );
    if ( end < int( rows.length() ) )
        footer += WE_T( WE_I18N_STATS_RACE_NEXT, map, "" + ( page + 1 ) );
    reply.AddLine( footer );
    reply.Send( client );
}

bool WE_Cmd_StatsRace( Client @client, const String &argsString )
{
    String map = WE_Stats_MapName();
    int page = 1;
    bool mapSet = false;
    for ( int i = 1; i < 10; i++ )
    {
        String token = argsString.getToken( i );
        if ( token.len() == 0 )
            break;
        String lower = token.tolower();
        if ( lower == "page" )
        {
            i++;
            String value = argsString.getToken( i );
            if ( value.len() == 0 || value.len() > 6 || !value.isNumerical() )
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            page = value.toInt();
            if ( page < 1 )
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            continue;
        }
        if ( mapSet )
        {
            WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
            return true;
        }
        map = WE_SanitizeField( WE_StripColors( token ) );
        mapSet = true;
    }
    WE_Stats_ShowRaceBoard( client, map, page );
    return true;
}

bool WE_Cmd_Stats( Client @client, const String &argsString, int argc )
{
    if ( we_feature_stats.integer != 1 )
    {
        WE_Print( client, S_COLOR_YELLOW + WE_T( WE_I18N_STATS_DISABLED ) + "\n" );
        return true;
    }
    if ( WE_EqualsIgnoreCase( argsString.getToken( 0 ), "race" ) )
        return WE_Cmd_StatsRace( client, argsString );

    String mode = WE_Stats_DefaultMode();
    String scope = WE_STATS_SCOPE_PERIOD;
    int page = 1;
    bool pageSet = false;
    bool targetSet = false;
    String target = "";

    for ( int i = 0; i < 16; i++ )
    {
        String token = argsString.getToken( i );
        if ( token.len() == 0 )
            break;
        String lower = token.tolower();
        if ( lower == "mode" )
        {
            i++;
            String key = argsString.getToken( i ).tolower();
            if ( !WE_IsIdentName( key ) )
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            mode = key;
            continue;
        }
        if ( lower == "scope" )
        {
            i++;
            String value = argsString.getToken( i ).tolower();
            if ( value == "overall" || value == "all" )
                scope = WE_STATS_SCOPE_ALL;
            else if ( value == "current" || value == "period" )
                scope = WE_STATS_SCOPE_PERIOD;
            else
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            continue;
        }
        if ( lower == "page" )
        {
            i++;
            String value = argsString.getToken( i );
            if ( value.len() == 0 || value.len() > 6 || !value.isNumerical() )
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            page = value.toInt();
            if ( page < 1 )
            {
                WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
                return true;
            }
            pageSet = true;
            continue;
        }
        if ( targetSet )
        {
            WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
            return true;
        }
        target = token;
        targetSet = true;
    }

    if ( targetSet && pageSet )
    {
        WE_Print( client, WE_T( WE_I18N_STATS_USAGE ) + "\n" );
        return true;
    }

    array<WE_StatsRow@> rows;
    WE_Stats_BuildRows( mode, scope, rows, true );
    WE_Stats_SortRows( rows );

    if ( !targetSet )
    {
        WE_Stats_ShowBoard( client, mode, scope, rows, page );
        return true;
    }

    String targetSteam = "";
    if ( WE_EqualsIgnoreCase( target, "me" ) )
    {
        if ( @client == null )
        {
            WE_Print( client, S_COLOR_RED + WE_T( WE_I18N_AWARDS_NO_STEAM ) + "\n" );
            return true;
        }
        targetSteam = WE_SteamId( client );
        if ( !WE_ValidSteamId( targetSteam ) )
        {
            WE_Print( client, S_COLOR_RED + WE_T( WE_I18N_AWARDS_NO_STEAM ) + "\n" );
            return true;
        }
        if ( @WE_Stats_FindRowIn( rows, targetSteam ) == null )
        {
            WE_Print( client, S_COLOR_YELLOW + WE_T( WE_I18N_STATS_NO_OWN ) + "\n" );
            return true;
        }
    }
    else
    {
        String numeric = target;
        if ( numeric.len() > 0 && numeric.substr( 0, 1 ) == "#" )
            numeric = numeric.substr( 1 );
        bool looksSteam = WE_ValidSteamId( numeric );
        if ( looksSteam )
        {
            targetSteam = numeric;
            if ( @WE_Stats_FindRowIn( rows, targetSteam ) == null )
            {
                WE_Print( client, S_COLOR_YELLOW + WE_T( WE_I18N_STATS_NO_STEAMID ) + "\n" );
                return true;
            }
        }
        else if ( numeric.len() > 0 && numeric.len() <= 6 && numeric.isNumerical() )
        {
            int rank = numeric.toInt();
            if ( rank < 1 || rank > int( rows.length() ) )
            {
                WE_Print( client, S_COLOR_YELLOW
                    + WE_T( WE_I18N_STATS_RANK_MISSING, "" + rank,
                        "" + rows.length() ) + "\n" );
                return true;
            }
            WE_StatsRow@ ranked = rows[rank - 1];
            targetSteam = ranked.steamid;
        }
        else if ( numeric.len() > 0 && numeric.isNumerical() )
        {
            WE_Print( client, S_COLOR_YELLOW
                + WE_T( WE_I18N_STATS_RANK_HINT, "" + rows.length() ) + "\n" );
            return true;
        }
        else
        {
            String query = WE_StripColors( target ).tolower();
            int exactCount = 0;
            int anyCount = 0;
            String exactSteam = "";
            String anySteam = "";
            for ( uint i = 0; i < rows.length(); i++ )
            {
                WE_StatsRow@ row = rows[i];
                String name = WE_StripColors( row.name ).tolower();
                if ( name == query )
                {
                    exactCount++;
                    exactSteam = row.steamid;
                }
                if ( name.len() > 0 && WE_ContainsIgnoreCase( name, query ) )
                {
                    anyCount++;
                    anySteam = row.steamid;
                }
            }
            if ( exactCount == 1 )
                targetSteam = exactSteam;
            else if ( exactCount == 0 && anyCount == 1 )
                targetSteam = anySteam;
            else if ( exactCount == 0 && anyCount == 0 )
            {
                WE_Print( client, S_COLOR_YELLOW + WE_T( WE_I18N_STATS_NO_MATCH ) + "\n" );
                return true;
            }
            else
            {
                WE_Reply reply;
                reply.AddLine( S_COLOR_RED + WE_T( WE_I18N_STATS_AMBIGUOUS ) );
                int shown = 0;
                for ( uint i = 0; i < rows.length() && shown < 6; i++ )
                {
                    WE_StatsRow@ row = rows[i];
                    String name = WE_StripColors( row.name );
                    if ( name.len() == 0 || !WE_ContainsIgnoreCase( name, query ) )
                        continue;
                    reply.AddItem( WE_Stats_PlayerLabel( name, row.steamid ) );
                    shown++;
                }
                reply.Send( client );
                return true;
            }
        }
    }

    WE_Stats_ShowCard( client, mode, scope, targetSteam );
    return true;
}

void WE_Stats_RegisterCmds()
{
    WE_Cmds_AddEx( "we_stats",
        "[me|#rank|name|steamid|race] [mode <mode>] [scope overall|current] [page <n>]",
        WE_I18N_CMD_STATS_DESC, false, @WE_Cmd_Stats, "we_statistics" );
    WE_Cmds_AddAlias( "we_statistics", @WE_Cmd_Stats );
}
