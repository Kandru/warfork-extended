// Player-facing statistics commands. Views are composed live from committed
// summaries plus the active session; pages are snapshots per invocation.

const String WE_STATS_USAGE =
    "usage: we_stats [me|#rank|name|steamid] [mode <mode>] [scope overall|current] [page <n>] | we_stats race [map] [page <n>]\n";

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
    reply.AddLine( "Server totals: " + sessions + " player games, " + rows.length()
        + " players, " + WE_Stats_FmtDuration( playtime ) + ", " + kills + " kills, "
        + deaths + " deaths, " + damage + " damage, " + live + " live players" );
}

String WE_Stats_PageSuffix( const String &in mode, const String &in scope )
{
    String suffix = "";
    if ( mode != WE_Stats_DefaultMode() )
        suffix += " mode " + mode;
    if ( scope != WE_STATS_SCOPE_PERIOD )
        suffix += " scope " + scope;
    return suffix;
}

void WE_Stats_ShowBoard( Client @client, const String &in mode, const String &in scope,
    array<WE_StatsRow@> @rows, int page )
{
    WE_Reply reply;
    reply.AddTitle( "Global statistics - " + mode + " - " + WE_Stats_ScopeLabel( scope )
        + " (live)" );
    WE_Stats_AddServerTotals( reply, rows );

    if ( rows.length() == 0 )
    {
        reply.AddLine( "No statistics recorded for this mode and scope yet." );
        reply.Send( client );
        return;
    }

    int totalPages = WE_PaginationPageCount( int( rows.length() ) );
    int start = 0;
    int end = 0;
    if ( !WE_PaginationRange( int( rows.length() ), page, start, end ) )
    {
        reply.AddLine( "No players on page " + page + " (pages: " + totalPages + ")." );
        reply.Send( client );
        return;
    }

    reply.TableBegin( 8 );
    reply.TableAddRow();
    reply.TableSet( 0, "#" );
    reply.TableSet( 1, "Player" );
    reply.TableSet( 2, "Rating" );
    reply.TableSet( 3, "Games" );
    reply.TableSet( 4, "W-L-D" );
    reply.TableSet( 5, "Win%" );
    reply.TableSet( 6, "K/D" );
    reply.TableSet( 7, "Status" );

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
            ? WE_StripColors( row.name ) : "(unknown)" );
        reply.TableSet( 2, WE_Stats_RankValue( row ) );
        reply.TableSet( 3, "" + row.counters[WE_STATS_SESSIONS] );
        reply.TableSet( 4, "" + wins + "-" + losses + "-" + draws );
        reply.TableSet( 5, WE_Stats_FmtPercent( wins, decided ) );
        reply.TableSet( 6, WE_Stats_FmtKD( row.counters[WE_STATS_KILLS],
            row.counters[WE_STATS_DEATHS] ) );
        reply.TableSet( 7, row.live ? "LIVE" : "" );
    }

    int shownEnd = end;
    String footer = "Page " + page + "/" + totalPages + " - " + rows.length() + " players.";
    if ( shownEnd < int( rows.length() ) )
        footer += " Next: we_stats page " + ( page + 1 )
            + WE_Stats_PageSuffix( mode, scope );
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
        return label + ": no statistics.";
    int played = row.counters[WE_STATS_WINS] + row.counters[WE_STATS_LOSSES]
        + row.counters[WE_STATS_DRAWS];
    return label + ": rank #" + rank + ", rating " + row.rating + " (rank value "
        + ( row.rating - row.rd ) + ", uncertainty " + row.rd + "), "
        + row.counters[WE_STATS_SESSIONS] + " games, "
        + row.counters[WE_STATS_WINS] + "-" + row.counters[WE_STATS_LOSSES] + "-"
        + row.counters[WE_STATS_DRAWS] + ", win " + WE_Stats_FmtPercent(
            row.counters[WE_STATS_WINS], played ) + ", "
        + WE_Stats_FmtDuration( row.counters[WE_STATS_PLAYTIME] );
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
        WE_Print( client, S_COLOR_YELLOW + "No statistics for that player in this scope.\n" );
        return;
    }
    int selectedRank = scope == WE_STATS_SCOPE_ALL
        ? WE_Stats_RankOf( overallRows, steamid )
        : WE_Stats_RankOf( periodRows, steamid );

    WE_Reply reply;
    String displayName = WE_StripColors( selected.name );
    if ( displayName.len() == 0 )
        displayName = "(unknown)";
    reply.AddTitle( "Statistics - " + displayName + " (" + steamid + ")" );
    reply.AddLine( "Detail scope: " + WE_Stats_ScopeLabel( scope ) + " - mode " + mode
        + " - rank #" + selectedRank );
    reply.AddLine( WE_Stats_OverviewLine( "Overall", overallRow,
        WE_Stats_RankOf( overallRows, steamid ) ) );
    reply.AddLine( WE_Stats_OverviewLine( WE_Stats_ScopeLabel( WE_STATS_SCOPE_PERIOD ),
        periodRow, WE_Stats_RankOf( periodRows, steamid ) ) );
    if ( selected.live || ( @overallRow != null && overallRow.live )
         || ( @periodRow != null && periodRow.live ) )
        reply.AddLine( "Includes a live, unfinished session (provisional result/rating)." );

    int[] c( WE_STATS_COUNT );
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        c[i] = selected.counters[i];
    reply.TableHeader2( "Stat", "Total (" + WE_Stats_ScopeLabel( scope ) + ")" );
    reply.TableAddRow(); reply.TableSet( 0, "Sessions" );
        reply.TableSet( 1, "" + c[WE_STATS_SESSIONS] );
    reply.TableAddRow(); reply.TableSet( 0, "Record (W-L-D)" );
        reply.TableSet( 1, "" + c[WE_STATS_WINS] + "-" + c[WE_STATS_LOSSES] + "-"
            + c[WE_STATS_DRAWS] );
    reply.TableAddRow(); reply.TableSet( 0, "Win rate" );
        reply.TableSet( 1, WE_Stats_FmtPercent( c[WE_STATS_WINS],
            c[WE_STATS_WINS] + c[WE_STATS_LOSSES] + c[WE_STATS_DRAWS] ) );
    reply.TableAddRow(); reply.TableSet( 0, "Playtime" );
        reply.TableSet( 1, WE_Stats_FmtDuration( c[WE_STATS_PLAYTIME] ) );
    reply.TableAddRow(); reply.TableSet( 0, "Alive time" );
        reply.TableSet( 1, WE_Stats_FmtDuration( c[WE_STATS_ALIVE] ) );
    reply.TableAddRow(); reply.TableSet( 0, "Spawns" );
        reply.TableSet( 1, "" + c[WE_STATS_SPAWNS] );
    reply.TableAddRow(); reply.TableSet( 0, "Score" );
        reply.TableSet( 1, "" + c[WE_STATS_SCORE] );
    reply.TableAddRow(); reply.TableSet( 0, "Kills" );
        reply.TableSet( 1, "" + c[WE_STATS_KILLS] );
    reply.TableAddRow(); reply.TableSet( 0, "Deaths" );
        reply.TableSet( 1, "" + c[WE_STATS_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, "K/D" );
        reply.TableSet( 1, WE_Stats_FmtKD( c[WE_STATS_KILLS], c[WE_STATS_DEATHS] ) );
    reply.TableAddRow(); reply.TableSet( 0, "Suicides / world deaths" );
        reply.TableSet( 1, "" + c[WE_STATS_SUICIDES] + " / "
            + c[WE_STATS_WORLD_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, "Team kills / team deaths" );
        reply.TableSet( 1, "" + c[WE_STATS_TEAM_KILLS] + " / "
            + c[WE_STATS_TEAM_DEATHS] );
    reply.TableAddRow(); reply.TableSet( 0, "Damage dealt" );
        reply.TableSet( 1, "" + c[WE_STATS_DAMAGE_DEALT] );
    reply.TableAddRow(); reply.TableSet( 0, "Damage taken" );
        reply.TableSet( 1, "" + c[WE_STATS_DAMAGE_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, "Damage per minute" );
        int dpm = c[WE_STATS_PLAYTIME] > 0
            ? c[WE_STATS_DAMAGE_DEALT] * 60 / c[WE_STATS_PLAYTIME] : 0;
        reply.TableSet( 1, "" + dpm );
    reply.TableAddRow(); reply.TableSet( 0, "Team damage dealt / taken" );
        reply.TableSet( 1, "" + c[WE_STATS_TEAM_DAMAGE_DEALT] + " / "
            + c[WE_STATS_TEAM_DAMAGE_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, "Self damage" );
        reply.TableSet( 1, "" + c[WE_STATS_SELF_DAMAGE] );
    reply.TableAddRow(); reply.TableSet( 0, "Shots / hits / accuracy" );
        reply.TableSet( 1, "" + c[WE_STATS_SHOTS] + " / " + c[WE_STATS_HITS] + " / "
            + WE_Stats_FmtPercent( c[WE_STATS_HITS], c[WE_STATS_SHOTS] ) );
    reply.TableAddRow(); reply.TableSet( 0, "Direct / air hits" );
        reply.TableSet( 1, "" + c[WE_STATS_DIRECT_HITS] + " / "
            + c[WE_STATS_AIR_HITS] );
    reply.TableAddRow(); reply.TableSet( 0, "Health / armor taken" );
        reply.TableSet( 1, "" + c[WE_STATS_HEALTH_TAKEN] + " / "
            + c[WE_STATS_ARMOR_TAKEN] );
    reply.TableAddRow(); reply.TableSet( 0, "Awards" );
        reply.TableSet( 1, "" + c[WE_STATS_AWARDS] );

    bool hasModeStats = c[WE_STATS_ROUND_WINS] > 0 || c[WE_STATS_BOMB_PICKUPS] > 0
        || c[WE_STATS_BOMB_PLANTS] > 0 || c[WE_STATS_BOMB_DEFUSES] > 0
        || c[WE_STATS_FLAG_CAPTURES] > 0 || c[WE_STATS_FLAG_STEALS] > 0
        || c[WE_STATS_FLAG_RECOVERIES] > 0 || c[WE_STATS_FLAG_CARRIER_KILLS] > 0
        || c[WE_STATS_RACE_FINISHES] > 0;
    if ( hasModeStats )
    {
        reply.TableHeader2( "Mode stat", "Total" );
        if ( c[WE_STATS_ROUND_WINS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Round wins" );
            reply.TableSet( 1, "" + c[WE_STATS_ROUND_WINS] );
        }
        if ( c[WE_STATS_BOMB_PICKUPS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Bomb pickups" );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_PICKUPS] );
        }
        if ( c[WE_STATS_BOMB_PLANTS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Bomb plants" );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_PLANTS] );
        }
        if ( c[WE_STATS_BOMB_DEFUSES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Bomb defuses" );
            reply.TableSet( 1, "" + c[WE_STATS_BOMB_DEFUSES] );
        }
        if ( c[WE_STATS_FLAG_CAPTURES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Flag captures" );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_CAPTURES] );
        }
        if ( c[WE_STATS_FLAG_STEALS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Flag steals" );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_STEALS] );
        }
        if ( c[WE_STATS_FLAG_RECOVERIES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Flag recoveries" );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_RECOVERIES] );
        }
        if ( c[WE_STATS_FLAG_CARRIER_KILLS] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Flag carrier kills" );
            reply.TableSet( 1, "" + c[WE_STATS_FLAG_CARRIER_KILLS] );
        }
        if ( c[WE_STATS_RACE_FINISHES] > 0 )
        {
            reply.TableAddRow(); reply.TableSet( 0, "Race finishes" );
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
        reply.TableSet( 0, "Weapon" );
        reply.TableSet( 1, "Shots" );
        reply.TableSet( 2, "Hits" );
        reply.TableSet( 3, "Accuracy" );
        reply.TableSet( 4, "Damage" );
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
        reply.TableSet( 0, "Race map" );
        reply.TableSet( 1, "Personal best" );
        reply.TableSet( 2, "Set" );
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
            reply.TableSet( 0, "Date" );
            reply.TableSet( 1, "Result" );
            reply.TableSet( 2, "Map" );
            reply.TableSet( 3, "K/D" );
            reply.TableSet( 4, "Damage" );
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
    reply.AddTitle( "Race fastest times - " + map + " (live)" );
    if ( rows.length() == 0 )
    {
        reply.AddLine( "No race times recorded for this map yet." );
        reply.Send( client );
        return;
    }

    int totalPages = WE_PaginationPageCount( int( rows.length() ) );
    int start = 0;
    int end = 0;
    if ( !WE_PaginationRange( int( rows.length() ), page, start, end ) )
    {
        reply.AddLine( "No players on page " + page + " (pages: " + totalPages + ")." );
        reply.Send( client );
        return;
    }

    reply.TableBegin( 5 );
    reply.TableAddRow();
    reply.TableSet( 0, "#" );
    reply.TableSet( 1, "Player" );
    reply.TableSet( 2, "Best time" );
    reply.TableSet( 3, "Set" );
    reply.TableSet( 4, "Status" );
    for ( int i = start; i < end; i++ )
    {
        WE_StatsRaceBest@ record = rows[i];
        String name = WE_StripColors( record.name );
        if ( name.len() == 0 )
            name = "(unknown)";
        reply.TableAddRow();
        reply.TableSet( 0, "" + ( i + 1 ) );
        reply.TableSet( 1, name );
        reply.TableSet( 2, WE_Stats_FmtRaceTime( record.timeMs ) );
        reply.TableSet( 3, WE_FormatUnixDate( record.updated ) );
        reply.TableSet( 4, WE_Stats_RaceRecordLive( record ) ? "LIVE" : "" );
    }
    String footer = "Page " + page + "/" + totalPages + " - " + rows.length() + " players.";
    if ( end < int( rows.length() ) )
        footer += " Next: we_stats race " + map + " page " + ( page + 1 );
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
                WE_Print( client, WE_STATS_USAGE );
                return true;
            }
            page = value.toInt();
            if ( page < 1 )
            {
                WE_Print( client, WE_STATS_USAGE );
                return true;
            }
            continue;
        }
        if ( mapSet )
        {
            WE_Print( client, WE_STATS_USAGE );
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
        WE_Print( client, S_COLOR_YELLOW + "Statistics feature disabled (we_feature_stats 0).\n" );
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
                WE_Print( client, WE_STATS_USAGE );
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
                WE_Print( client, WE_STATS_USAGE );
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
                WE_Print( client, WE_STATS_USAGE );
                return true;
            }
            page = value.toInt();
            if ( page < 1 )
            {
                WE_Print( client, WE_STATS_USAGE );
                return true;
            }
            pageSet = true;
            continue;
        }
        if ( targetSet )
        {
            WE_Print( client, WE_STATS_USAGE );
            return true;
        }
        target = token;
        targetSet = true;
    }

    if ( targetSet && pageSet )
    {
        WE_Print( client, WE_STATS_USAGE );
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
            WE_Print( client, S_COLOR_RED + "No steam_id (ignored).\n" );
            return true;
        }
        targetSteam = WE_SteamId( client );
        if ( !WE_ValidSteamId( targetSteam ) )
        {
            WE_Print( client, S_COLOR_RED + "No steam_id (ignored).\n" );
            return true;
        }
        if ( @WE_Stats_FindRowIn( rows, targetSteam ) == null )
        {
            WE_Print( client, S_COLOR_YELLOW + "You have no statistics in this mode/scope yet.\n" );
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
                WE_Print( client, S_COLOR_YELLOW + "No statistics for that SteamID in this mode/scope.\n" );
                return true;
            }
        }
        else if ( numeric.len() > 0 && numeric.len() <= 6 && numeric.isNumerical() )
        {
            int rank = numeric.toInt();
            if ( rank < 1 || rank > int( rows.length() ) )
            {
                WE_Print( client, S_COLOR_YELLOW + "Rank #" + rank + " does not exist (players: "
                    + rows.length() + ").\n" );
                return true;
            }
            WE_StatsRow@ ranked = rows[rank - 1];
            targetSteam = ranked.steamid;
        }
        else if ( numeric.len() > 0 && numeric.isNumerical() )
        {
            WE_Print( client, S_COLOR_YELLOW + "Use a rank (1-" + rows.length()
                + ") or a 17-digit SteamID.\n" );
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
                WE_Print( client, S_COLOR_YELLOW + "No matching player in this mode/scope.\n" );
                return true;
            }
            else
            {
                WE_Reply reply;
                reply.AddLine( S_COLOR_RED + "Ambiguous player. Matches:" );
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
        "Show global, player, and race statistics", false, @WE_Cmd_Stats, "we_statistics" );
    WE_Cmds_AddAlias( "we_statistics", @WE_Cmd_Stats );
}
