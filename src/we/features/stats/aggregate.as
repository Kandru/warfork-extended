// Read-side composition and write-side folding. Live and settled values share
// one row shape: a live session is projected on top of committed summaries,
// and finalization folds the same counters once into those summaries.

WE_StatsRow@ WE_Stats_EnsureRow( array<WE_StatsRow@> @rows, const String &in steamid,
    const String &in name, const String &in mode, const String &in scope, uint now )
{
    WE_StatsRow@ row = WE_Stats_FindRow( rows, steamid );
    if ( @row != null )
        return row;
    @row = WE_StatsRow();
    row.steamid = steamid;
    row.name = WE_SanitizeField( WE_StripColors( name ) );
    row.mode = mode;
    row.scope = scope;
    row.lastSeen = now;
    rows.insertLast( @row );
    return row;
}

WE_StatsRow@ WE_Stats_RowFromSummary( WE_StatsSummary @s, uint now )
{
    if ( @s == null )
        return null;
    WE_StatsRow@ row = WE_StatsRow();
    row.steamid = s.steamid;
    row.name = s.name;
    row.mode = s.mode;
    row.scope = s.scope;
    row.lastSeen = s.updated;
    row.rating = s.rating;
    row.rd = WE_Stats_DecayedRd( s.rd, s.updated, now );
    row.rated = s.rated;
    row.live = false;
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        row.counters[i] = s.counters[i];
    return row;
}

void WE_Stats_AddParticipantToRow( WE_StatsRow @row, WE_StatsParticipant @p )
{
    if ( @row == null || @p == null )
        return;
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        row.counters[i] += p.counters[i];
    row.counters[WE_STATS_SESSIONS] += 1;
    if ( p.result == WE_STATS_RESULT_WIN )
        row.counters[WE_STATS_WINS] += 1;
    else if ( p.result == WE_STATS_RESULT_LOSS )
        row.counters[WE_STATS_LOSSES] += 1;
    else if ( p.result == WE_STATS_RESULT_DRAW )
        row.counters[WE_STATS_DRAWS] += 1;
    if ( p.name.len() > 0 )
        row.name = WE_SanitizeField( WE_StripColors( p.name ) );
    row.live = true;
}

// Builds the leaderboard/card rows for one mode and scope. With overlay=true,
// an eligible in-progress session contributes live counters, a provisional
// result, and a projected rating; finalization uses the same math on base rows.
void WE_Stats_BuildRows( const String &in mode, const String &in scope,
    array<WE_StatsRow@> @rows, bool overlay )
{
    if ( @rows == null )
        return;
    rows.resize( 0 );
    uint now = WE_UnixSeconds();
    String currentPeriod = WE_Stats_CurrentPeriod();

    for ( uint i = 0; i < weStatsSummaries.length(); i++ )
    {
        WE_StatsSummary@ s = weStatsSummaries[i];
        if ( @s == null || s.mode != mode || s.scope != scope )
            continue;
        if ( scope == WE_STATS_SCOPE_MONTH && s.period != currentPeriod )
            continue;
        WE_StatsRow@ row = WE_Stats_RowFromSummary( s, now );
        if ( @row != null )
            rows.insertLast( @row );
    }

    bool sessionVisible = false;
    if ( @weStatsSession != null && weStatsSession.active
         && weStatsSession.eligible && weStatsSession.mode == mode )
    {
        if ( scope == WE_STATS_SCOPE_ALL
             || ( scope == WE_STATS_SCOPE_MONTH
                  && weStatsSession.period == currentPeriod ) )
            sessionVisible = true;
    }
    if ( !overlay || !sessionVisible )
        return;

    WE_StatsSession@ session = weStatsSession;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        WE_Stats_EnsureRow( rows, p.steamid, p.name, mode, scope, now );
    }

    WE_Stats_ComputeOutcomes( session, true );
    WE_Stats_ApplySessionRatings( session, rows );

    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        WE_StatsRow@ row = WE_Stats_FindRow( rows, p.steamid );
        if ( @row != null )
            WE_Stats_AddParticipantToRow( row, p );
    }
}

void WE_Stats_CopyCountersToSummary( WE_StatsSummary @s, WE_StatsParticipant @p )
{
    if ( @s == null || @p == null )
        return;
    for ( int i = 0; i < WE_STATS_COUNT; i++ )
        s.counters[i] += p.counters[i];
    s.counters[WE_STATS_SESSIONS] += 1;
    if ( p.result == WE_STATS_RESULT_WIN )
        s.counters[WE_STATS_WINS] += 1;
    else if ( p.result == WE_STATS_RESULT_LOSS )
        s.counters[WE_STATS_LOSSES] += 1;
    else if ( p.result == WE_STATS_RESULT_DRAW )
        s.counters[WE_STATS_DRAWS] += 1;
}

void WE_Stats_FoldScope( WE_StatsSession @session, const String &in scope )
{
    if ( @session == null || !session.eligible )
        return;
    String period = scope == WE_STATS_SCOPE_MONTH ? session.period : "";
    uint now = WE_UnixSeconds();
    array<WE_StatsRow@> rows;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        WE_StatsSummary@ existing = WE_Stats_FindSummary( p.steamid, session.mode, scope );
        WE_StatsRow@ row = null;
        if ( @existing != null && ( scope == WE_STATS_SCOPE_ALL
             || existing.period == period ) )
            @row = WE_Stats_RowFromSummary( existing, now );
        if ( @row == null )
            @row = WE_Stats_EnsureRow( rows, p.steamid, p.name, session.mode, scope, now );
        else
            rows.insertLast( @row );
    }

    WE_Stats_ComputeOutcomes( session, false );
    WE_Stats_ApplySessionRatings( session, rows );

    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        WE_StatsRow@ row = WE_Stats_FindRow( rows, p.steamid );
        if ( @row == null )
            continue;
        WE_StatsSummary@ s = WE_Stats_EnsureSummary( p.steamid, p.name,
            session.mode, scope, period, now );
        WE_Stats_CopyCountersToSummary( s, p );
        s.name = WE_SanitizeField( WE_StripColors( p.name ) );
        s.rating = row.rating;
        s.rd = row.rd;
        s.rated = row.rated;
        s.updated = now;
        WE_Stats_SaveSummary( s );
    }
}

void WE_Stats_AddSessionHistory( WE_StatsSession @session )
{
    if ( @session == null || !session.eligible )
        return;
    uint now = WE_UnixSeconds();
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        WE_StatsHistory@ h = WE_StatsHistory();
        h.sessionId = session.id;
        h.mode = session.mode;
        h.map = session.map;
        h.period = session.period;
        h.endUnix = now;
        h.result = p.result;
        for ( int c = 0; c < WE_STATS_COUNT; c++ )
            h.counters[c] = p.counters[c];
        WE_Stats_AddHistory( p.steamid, h );
        WE_Stats_PruneHistory( p.steamid, now );
    }
}

void WE_Stats_SaveRaceBests( WE_StatsSession @session )
{
    if ( @session == null )
        return;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !p.raceBestDirty )
            continue;
        WE_StatsRaceBest@ best = WE_Stats_FindRaceBest( p.steamid, session.map );
        if ( @best != null )
            WE_Stats_SaveRaceBest( best );
        p.raceBestDirty = false;
    }
}

void WE_Stats_FlushSessionPlayers( WE_StatsSession @session )
{
    if ( @session == null )
        return;
    String[] flushed;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;
        String path = WE_Stats_PlayerPath( p.steamid );
        if ( path.len() == 0 )
            continue;
        bool seen = false;
        for ( uint f = 0; f < flushed.length(); f++ )
        {
            if ( flushed[f] == path )
            {
                seen = true;
                break;
            }
        }
        if ( seen )
            continue;
        flushed.insertLast( path );
        WE_StoreFlushPath( path );
    }
    if ( flushed.length() > 0 )
        WE_StoreFlushPath( WE_STATS_INDEX_PATH );
}

// Commits an eligible session to overall and period summaries, writes detail
// history, and flushes the touched files. Ineligible sessions have no effect.
void WE_Stats_CommitSession( WE_StatsSession @session )
{
    if ( @session == null || !session.eligible )
        return;

    // Resolve outcomes once for both folds and history.
    WE_Stats_ComputeOutcomes( session, false );
    WE_Stats_FoldScope( session, WE_STATS_SCOPE_ALL );
    if ( session.period == WE_Stats_CurrentPeriod() )
        WE_Stats_FoldScope( session, WE_STATS_SCOPE_MONTH );
    WE_Stats_AddSessionHistory( session );
    WE_Stats_SaveRaceBests( session );
    WE_Stats_FlushSessionPlayers( session );
}

bool WE_Stats_RowBetter( WE_StatsRow @a, WE_StatsRow @b )
{
    int ar = a.rating - a.rd;
    int br = b.rating - b.rd;
    if ( ar != br )
        return ar > br;
    if ( a.rated != b.rated )
        return a.rated > b.rated;
    if ( a.rating != b.rating )
        return a.rating > b.rating;
    return a.steamid < b.steamid;
}

void WE_Stats_SwapRows( array<WE_StatsRow@> @rows, int a, int b )
{
    WE_StatsRow@ temp = rows[a];
    @rows[a] = rows[b];
    @rows[b] = temp;
}

void WE_Stats_SortRange( array<WE_StatsRow@> @rows, int low, int high )
{
    while ( low < high )
    {
        if ( high - low < 16 )
        {
            for ( int i = low + 1; i <= high; i++ )
            {
                WE_StatsRow@ current = rows[i];
                int j = i - 1;
                while ( j >= low && WE_Stats_RowBetter( current, rows[j] ) )
                {
                    WE_StatsRow@ previous = rows[j];
                    @rows[j + 1] = previous;
                    j--;
                }
                @rows[j + 1] = current;
            }
            return;
        }

        int middle = ( low + high ) / 2;
        WE_Stats_SwapRows( rows, middle, high );
        WE_StatsRow@ pivot = rows[high];
        int write = low;
        for ( int scan = low; scan < high; scan++ )
        {
            if ( WE_Stats_RowBetter( rows[scan], pivot ) )
            {
                WE_Stats_SwapRows( rows, write, scan );
                write++;
            }
        }
        WE_Stats_SwapRows( rows, write, high );

        // Recurse into the smaller partition and iterate over the larger one.
        if ( write - low < high - write )
        {
            WE_Stats_SortRange( rows, low, write - 1 );
            low = write + 1;
        }
        else
        {
            WE_Stats_SortRange( rows, write + 1, high );
            high = write - 1;
        }
    }
}

void WE_Stats_SortRows( array<WE_StatsRow@> @rows )
{
    if ( @rows == null || rows.length() < 2 )
        return;
    WE_Stats_SortRange( rows, 0, int( rows.length() ) - 1 );
}

int WE_Stats_RankOf( array<WE_StatsRow@> @rows, const String &in steamid )
{
    if ( @rows == null )
        return 0;
    for ( uint i = 0; i < rows.length(); i++ )
    {
        WE_StatsRow@ row = rows[i];
        if ( @row != null && row.steamid == steamid )
            return int( i ) + 1;
    }
    return 0;
}
