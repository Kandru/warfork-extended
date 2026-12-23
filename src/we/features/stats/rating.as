// Mode-aware rating: an Elo-style strength estimate plus an uncertainty
// radius. Ranking uses the conservative lower bound (rating - rd), so a small
// sample or long inactivity cannot masquerade as proven skill. Outcomes are
// supplied by the mode adapter (team result or FFA placement); contribution
// only scales the magnitude of an outcome update and never changes its sign.

// FFA placement uses filtered combat facts (bot interactions obey the admin
// setting) rather than raw engine score; race keeps its finish-time score.
int WE_Stats_FfaScore( WE_StatsSession @session, WE_StatsParticipant @p )
{
    if ( @session == null || @p == null )
        return 0;
    if ( session.race )
        return p.raceBestMs > 0 ? p.raceBestMs : 2000000000;
    return p.counters[WE_STATS_KILLS] * 1000 + p.counters[WE_STATS_DAMAGE_DEALT];
}

int WE_Stats_ExpectedLookup( int index )
{
    switch ( index )
    {
    case 0: return 500;
    case 1: return 571;
    case 2: return 640;
    case 3: return 703;
    case 4: return 760;
    case 5: return 808;
    case 6: return 849;
    case 7: return 884;
    case 8: return 909;
    case 9: return 930;
    case 10: return 947;
    case 11: return 959;
    case 12: return 969;
    case 13: return 976;
    case 14: return 982;
    case 15: return 986;
    case 16: return 990;
    }
    return 990;
}

// Expected score in thousandths (0..1000), standard 400-point Elo slope.
int WE_Stats_ExpectedMilli( int rating, int opponentRating )
{
    int diff = opponentRating - rating;
    bool advantage = diff <= 0;
    int magnitude = advantage ? -diff : diff;
    if ( magnitude > 800 )
        magnitude = 800;

    int bucket = magnitude / 50;
    int remainder = magnitude % 50;
    int low = WE_Stats_ExpectedLookup( bucket );
    int high = WE_Stats_ExpectedLookup( bucket + 1 );
    int positive = low + ( ( high - low ) * remainder ) / 50;
    if ( advantage )
        return positive;
    return 1000 - positive;
}

int WE_Stats_DecayedRd( int rd, uint lastUpdated, uint now )
{
    if ( rd < WE_STATS_RD_MIN )
        rd = WE_STATS_RD_MIN;
    if ( rd > WE_STATS_RD_START )
        rd = WE_STATS_RD_START;
    if ( lastUpdated == 0 || now <= lastUpdated )
        return rd;

    uint weeks = ( now - lastUpdated ) / 604800;
    if ( weeks == 0 )
        return rd;
    int decayed = rd + int( weeks ) * 15;
    if ( decayed > WE_STATS_RD_START )
        decayed = WE_STATS_RD_START;
    return decayed;
}

WE_StatsRow@ WE_Stats_FindRow( array<WE_StatsRow@> @rows, const String &in steamid )
{
    if ( @rows == null || steamid.len() == 0 )
        return null;
    for ( uint i = 0; i < rows.length(); i++ )
    {
        WE_StatsRow@ row = rows[i];
        if ( @row != null && row.steamid == steamid )
            return row;
    }
    return null;
}

bool WE_Stats_IsCountable( WE_StatsParticipant @p )
{
    if ( @p == null )
        return false;
    if ( p.counters[WE_STATS_PLAYTIME] > 0 )
        return true;
    if ( p.counters[WE_STATS_KILLS] > 0 || p.counters[WE_STATS_DEATHS] > 0 )
        return true;
    if ( p.counters[WE_STATS_DAMAGE_DEALT] > 0 || p.counters[WE_STATS_DAMAGE_TAKEN] > 0 )
        return true;
    return p.counters[WE_STATS_SCORE] != 0;
}

void WE_Stats_ComputeOutcomes( WE_StatsSession @session, bool live )
{
    if ( @session == null )
        return;

    int count = int( session.participants.length() );
    for ( int i = 0; i < count; i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p != null )
        {
            p.result = WE_STATS_RESULT_NONE;
            p.actualMilli = 500;
        }
    }
    // Incomplete sessions keep their factual counters but have no result to
    // rate; active sessions are projected live because live=true.
    if ( !live && !session.completed )
        return;

    if ( session.teamBased )
    {
        Team @alpha = @G_GetTeam( TEAM_ALPHA );
        Team @beta = @G_GetTeam( TEAM_BETA );
        if ( @alpha == null || @beta == null )
            return;
        int alphaScore = alpha.stats.score;
        int betaScore = beta.stats.score;
        bool tied = alphaScore == betaScore;
        bool alphaWins = alphaScore > betaScore;

        for ( int i = 0; i < count; i++ )
        {
            WE_StatsParticipant@ p = session.participants[i];
            if ( @p == null || !WE_Stats_IsCountable( p ) )
                continue;
            if ( p.team != TEAM_ALPHA && p.team != TEAM_BETA )
                continue;
            if ( tied )
            {
                p.result = WE_STATS_RESULT_DRAW;
                p.actualMilli = 500;
            }
            else if ( ( p.team == TEAM_ALPHA && alphaWins )
                      || ( p.team == TEAM_BETA && !alphaWins ) )
            {
                p.result = WE_STATS_RESULT_WIN;
                p.actualMilli = 1000;
            }
            else
            {
                p.result = WE_STATS_RESULT_LOSS;
                p.actualMilli = 0;
            }
        }
        return;
    }

    int total = 0;
    for ( int i = 0; i < count; i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p != null && WE_Stats_IsCountable( p ) )
            total++;
    }
    if ( total < 2 )
        return;

    for ( int i = 0; i < count; i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !WE_Stats_IsCountable( p ) )
            continue;

        int own = WE_Stats_FfaScore( session, p );
        int better = 0;
        int same = 1;
        for ( int j = 0; j < count; j++ )
        {
            if ( j == i )
                continue;
            WE_StatsParticipant@ other = session.participants[j];
            if ( @other == null || !WE_Stats_IsCountable( other ) )
                continue;
            int theirs = WE_Stats_FfaScore( session, other );
            bool lowerBetter = session.race || session.inverseScore;
            bool otherBetter = lowerBetter ? ( theirs < own ) : ( theirs > own );
            bool equal = theirs == own;
            if ( otherBetter )
                better++;
            else if ( equal )
                same++;
        }

        if ( better == 0 )
        {
            if ( same > 1 )
            {
                p.result = WE_STATS_RESULT_DRAW;
                p.actualMilli = 500;
            }
            else
            {
                p.result = WE_STATS_RESULT_WIN;
                p.actualMilli = 1000;
            }
        }
        else
        {
            p.result = WE_STATS_RESULT_LOSS;
            // Average placement across tied opponents, normalized to 0..1000.
            int rank2 = ( 2 * better + same - 1 ) * 1000 / ( 2 * ( total - 1 ) );
            p.actualMilli = 1000 - rank2;
            if ( p.actualMilli < 0 )
                p.actualMilli = 0;
            if ( p.actualMilli > 1000 )
                p.actualMilli = 1000;
        }
    }
}

int WE_Stats_ContributionPct( WE_StatsSession @session, WE_StatsParticipant @p )
{
    if ( @session == null || @p == null || !session.teamBased )
        return 100;

    int teamCount = 0;
    int teamWeight = 0;
    int ownWeight = 0;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ other = session.participants[i];
        if ( @other == null || other.team != p.team || !WE_Stats_IsCountable( other ) )
            continue;
        // Filtered kills/damage only: raw engine score can include bot kills
        // even when bot interactions are disabled.
        int weight = other.counters[WE_STATS_KILLS] * 100;
        if ( weight < 0 )
            weight = 0;
        weight += other.counters[WE_STATS_DAMAGE_DEALT] / 20;
        teamCount++;
        teamWeight += weight;
        if ( other.steamid == p.steamid )
            ownWeight = weight;
    }
    if ( teamCount <= 1 || teamWeight <= 0 )
        return 100;

    int share = ownWeight * 100 / teamWeight;
    int expected = 100 / teamCount;
    int adjustment = WE_Stats_Clamp( share - expected, -20, 20 );
    return 100 + adjustment;
}

// Applies one completed/current session to the rating fields of rows. Callers
// pass rows holding the pre-session rating state. Counters are added by the
// caller afterwards, so live projection and final commit use identical math.
void WE_Stats_ApplySessionRatings( WE_StatsSession @session, array<WE_StatsRow@> @rows )
{
    if ( @session == null || @rows == null )
        return;

    int count = int( session.participants.length() );
    if ( count <= 0 )
        return;

    int[] baseRating( count );
    int[] baseRd( count );
    int validCount = 0;
    for ( int i = 0; i < count; i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        WE_StatsRow@ row = null;
        if ( @p != null && WE_Stats_IsCountable( p ) && p.counters[WE_STATS_PLAYTIME] > 0
             && p.result != WE_STATS_RESULT_NONE )
            @row = WE_Stats_FindRow( rows, p.steamid );
        if ( @row != null )
        {
            baseRating[i] = row.rating;
            baseRd[i] = row.rd;
            validCount++;
        }
        else
        {
            baseRating[i] = WE_STATS_RATING_START;
            baseRd[i] = WE_STATS_RD_START;
        }
    }
    if ( validCount < 2 )
        return;

    int alphaCount = 0;
    int betaCount = 0;
    int alphaTotal = 0;
    int betaTotal = 0;
    if ( session.teamBased )
    {
        for ( int i = 0; i < count; i++ )
        {
            WE_StatsParticipant@ p = session.participants[i];
            WE_StatsRow@ row = WE_Stats_FindRow( rows, p.steamid );
            if ( @row == null || p.counters[WE_STATS_PLAYTIME] <= 0
                 || p.result == WE_STATS_RESULT_NONE )
                continue;
            if ( p.team == TEAM_ALPHA )
            {
                alphaCount++;
                alphaTotal += baseRating[i];
            }
            else if ( p.team == TEAM_BETA )
            {
                betaCount++;
                betaTotal += baseRating[i];
            }
        }
        // A result against bots alone is not rating evidence.
        if ( alphaCount <= 0 || betaCount <= 0 )
            return;
    }

    uint durationMs = 0;
    if ( levelTime >= session.startLevelTime )
        durationMs = levelTime - session.startLevelTime;
    int durationSec = int( durationMs / 1000 );
    if ( durationSec <= 0 )
        durationSec = 1;
    int now = int( WE_UnixSeconds() );

    for ( int i = 0; i < count; i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || p.counters[WE_STATS_PLAYTIME] <= 0
             || p.result == WE_STATS_RESULT_NONE )
            continue;
        WE_StatsRow@ row = WE_Stats_FindRow( rows, p.steamid );
        if ( @row == null )
            continue;

        int expected = 500;
        if ( session.teamBased )
        {
            int ownRating = baseRating[i];
            int opponentAvg = 1500;
            if ( p.team == TEAM_ALPHA )
            {
                if ( betaCount <= 0 )
                    continue;
                opponentAvg = betaTotal / betaCount;
            }
            else if ( p.team == TEAM_BETA )
            {
                if ( alphaCount <= 0 )
                    continue;
                opponentAvg = alphaTotal / alphaCount;
            }
            else
                continue;
            expected = WE_Stats_ExpectedMilli( ownRating, opponentAvg );
        }
        else
        {
            int expectedTotal = 0;
            int opponents = 0;
            for ( int j = 0; j < count; j++ )
            {
                if ( j == i )
                    continue;
                WE_StatsParticipant@ other = session.participants[j];
                if ( @other == null || other.counters[WE_STATS_PLAYTIME] <= 0
                     || other.result == WE_STATS_RESULT_NONE )
                    continue;
                expectedTotal += WE_Stats_ExpectedMilli( baseRating[i], baseRating[j] );
                opponents++;
            }
            if ( opponents <= 0 )
                continue;
            expected = expectedTotal / opponents;
        }

        int participation = p.counters[WE_STATS_PLAYTIME] * 100 / durationSec;
        participation = WE_Stats_Clamp( participation, 10, 100 );
        int contribution = WE_Stats_ContributionPct( session, p );
        int k = row.rated < 5 ? 64 : 32;
        int delta = ( k * ( p.actualMilli - expected ) * participation * contribution )
                    / ( 1000 * 100 * 100 );
        row.rating += delta;

        int rd = baseRd[i];
        int gap = rd - WE_STATS_RD_MIN;
        if ( gap < 0 )
            gap = 0;
        row.rd = rd - ( gap * participation ) / 600;
        if ( row.rd < WE_STATS_RD_MIN )
            row.rd = WE_STATS_RD_MIN;
        row.rated++;
        row.lastSeen = uint( now );
    }
}
