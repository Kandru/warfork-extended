// End-of-match map vote. The vote owns a menu lock and vetoes the transition
// to POSTMATCH until the ballot closes; the original transition is then allowed
// and the chosen map replaces the normal rotation selection.

const String WE_MAPVOTE_PROVIDER = "vote";
const int WE_MAPVOTE_MAX_CANDIDATES = WE_UI_MAX_ROWS - 2;

class WE_MapVoteBallot
{
    String voter;
    String name;
    int choice;

    WE_MapVoteBallot()
    {
        this.voter = "";
        this.name = "";
        this.choice = -1;
    }
}

array<WE_MapVoteBallot@> weMapVoteBallots;
array<String> weMapVoteMaps;
bool weMapVoteActive = false;
bool weMapVoteTried = false;
uint weMapVoteEndsAt = 0;
String weMapVotePendingMap = "";

bool WE_MapVote_FeatureOn()
{
    return we_enabled.integer == 1 && we_feature_mapvote.integer == 1;
}

int WE_MapVote_TimeSeconds()
{
    int secs = we_mapvote_time.integer;
    if ( secs < 5 )
        secs = 5;
    if ( secs > 300 )
        secs = 300;
    return secs;
}

int WE_MapVote_MinPlayers()
{
    int n = we_mapvote_min_players.integer;
    if ( n < 1 )
        n = 1;
    if ( n > maxClients )
        n = maxClients;
    return n;
}

int WE_MapVote_MaxCandidates()
{
    int n = we_mapvote_candidates.integer;
    if ( n < 2 )
        n = 2;
    if ( n > WE_MAPVOTE_MAX_CANDIDATES )
        n = WE_MAPVOTE_MAX_CANDIDATES;
    return n;
}

bool WE_MapVote_MapNameAllowed( const String &in name )
{
    if ( name.len() == 0 || name.len() > 48 )
        return false;
    for ( uint i = 0; i < name.len(); i++ )
    {
        if ( !WE_CharInSet( name.substr( i, 1 ), WE_IDENT_CHARS ) )
            return false;
    }
    return ML_FilenameExists( name );
}

void WE_MapVote_BuildCandidates()
{
    weMapVoteMaps.resize( 0 );
    String list = we_mapvote_list.string;
    int count = 0;
    while ( true )
    {
        String name = list.getToken( count );
        count++;
        if ( name.len() == 0 )
            break;
        if ( !WE_MapVote_MapNameAllowed( name ) )
            continue;
        bool duplicate = false;
        for ( uint i = 0; i < weMapVoteMaps.length(); i++ )
        {
            if ( WE_EqualsIgnoreCase( weMapVoteMaps[i], name ) )
            {
                duplicate = true;
                break;
            }
        }
        if ( duplicate )
            continue;
        weMapVoteMaps.insertLast( name );
        if ( count > 2048 )
            break;
    }

    // Shuffle, then keep the configured number of candidates.
    for ( int i = int( weMapVoteMaps.length() ) - 1; i > 0; i-- )
    {
        int j = rand() % ( i + 1 );
        String tmp = weMapVoteMaps[i];
        weMapVoteMaps[i] = weMapVoteMaps[j];
        weMapVoteMaps[j] = tmp;
    }
    int maxCount = WE_MapVote_MaxCandidates();
    if ( int( weMapVoteMaps.length() ) > maxCount )
        weMapVoteMaps.resize( maxCount );
}

bool WE_MapVote_Eligible( Client @client )
{
    if ( @client == null || client.isBot() )
        return false;
    return WE_ClientListed( client, true );
}

bool WE_MapVote_Authorize( Client @client, const String &in node, const String &in params,
    const String &in action, String &out reason )
{
    reason = "";
    if ( !WE_MapVote_FeatureOn() || !weMapVoteActive )
    {
        reason = WE_T( WE_I18N_MAPVOTE_ENDED );
        return false;
    }
    if ( !WE_MapVote_Eligible( client ) )
    {
        reason = WE_T( WE_I18N_MAPVOTE_NOT_ELIGIBLE );
        return false;
    }
    return true;
}

int WE_MapVote_EligibleCount()
{
    int count = 0;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( WE_MapVote_Eligible( client ) )
            count++;
    }
    return count;
}

void WE_MapVote_Announce( WE_LocalizedText @text )
{
    if ( @text == null )
        return;
    WE_Localized_ChatAllPrefixed( null, S_COLOR_ORANGE, WE_I18N_MAPVOTE_PREFIX,
        S_COLOR_WHITE, text, "\n" );
}

void WE_MapVote_RemoveBallot( const String &in voter )
{
    for ( uint i = 0; i < weMapVoteBallots.length(); i++ )
    {
        if ( weMapVoteBallots[i].voter != voter )
            continue;
        array<WE_MapVoteBallot@> kept;
        for ( uint j = 0; j < weMapVoteBallots.length(); j++ )
        {
            if ( j != i )
                kept.insertLast( weMapVoteBallots[j] );
        }
        weMapVoteBallots.resize( 0 );
        for ( uint j = 0; j < kept.length(); j++ )
            weMapVoteBallots.insertLast( kept[j] );
        return;
    }
}

WE_MapVoteBallot@ WE_MapVote_FindBallot( const String &in voter )
{
    for ( uint i = 0; i < weMapVoteBallots.length(); i++ )
    {
        if ( weMapVoteBallots[i].voter == voter )
            return weMapVoteBallots[i];
    }
    return null;
}

int WE_MapVote_CountFor( int choice )
{
    int count = 0;
    for ( uint i = 0; i < weMapVoteBallots.length(); i++ )
    {
        if ( weMapVoteBallots[i].choice == choice )
            count++;
    }
    return count;
}

void WE_MapVote_Offer( Client @client )
{
    if ( !weMapVoteActive || !WE_MapVote_Eligible( client ) )
        return;
    WE_UI_OpenProviderEx( client, WE_MAPVOTE_PROVIDER, "vote", "", 1, false );
}

void WE_MapVote_Clear()
{
    if ( weMapVoteActive )
        WE_UI_PolicyRelease( WE_MAPVOTE_PROVIDER );
    weMapVoteActive = false;
    weMapVoteTried = false;
    weMapVoteEndsAt = 0;
    weMapVotePendingMap = "";
    weMapVoteMaps.resize( 0 );
    weMapVoteBallots.resize( 0 );
}

bool WE_MapVote_Start()
{
    WE_MapVote_BuildCandidates();
    if ( weMapVoteMaps.length() < 2 )
        return false;
    if ( WE_MapVote_EligibleCount() < WE_MapVote_MinPlayers() )
        return false;

    weMapVoteBallots.resize( 0 );
    weMapVoteEndsAt = levelTime + uint( WE_MapVote_TimeSeconds() * 1000 );
    int lockMode = we_mapvote_strict.integer == 1 ? WE_UI_LOCK_STRICT : WE_UI_LOCK_NORMAL;
    if ( !WE_UI_PolicyAcquireKey( WE_MAPVOTE_PROVIDER, lockMode,
        WE_I18N_MAPVOTE_IN_PROGRESS ) )
        return false;
    weMapVoteActive = true;
    WE_LocalizedText startMsg( WE_I18N_MAPVOTE_ANNOUNCE_START,
        "" + WE_MapVote_TimeSeconds() );
    WE_MapVote_Announce( startMsg );

    for ( int i = 0; i < maxClients; i++ )
        WE_MapVote_Offer( @G_GetClient( i ) );
    return true;
}

void WE_MapVote_Finish()
{
    if ( !weMapVoteActive )
        return;

    int winner = -1;
    int bestCount = 0;
    int total = 0;
    for ( uint i = 0; i < weMapVoteMaps.length(); i++ )
    {
        int count = WE_MapVote_CountFor( i );
        total += count;
        if ( count > bestCount )
        {
            bestCount = count;
            winner = i;
        }
    }

    weMapVoteActive = false;
    WE_UI_PolicyRelease( WE_MAPVOTE_PROVIDER );

    if ( winner < 0 || total == 0 )
    {
        WE_LocalizedText noVotes( WE_I18N_MAPVOTE_NO_VOTES );
        WE_MapVote_Announce( noVotes );
        weMapVotePendingMap = "";
        return;
    }

    String mapName = weMapVoteMaps[winner];
    weMapVotePendingMap = mapName;
    WE_LocalizedText winnerMsg( WE_I18N_MAPVOTE_WINNER, mapName,
        "" + bestCount, "" + total );
    WE_MapVote_Announce( winnerMsg );
}

bool WE_MapVote_Build( Client @client, const String &in node, const String &in params, int page, WE_UI_Screen @screen )
{
    if ( !weMapVoteActive || !WE_MapVote_Eligible( client ) )
        return false;

    screen.title = WE_T( WE_I18N_MAPVOTE_TITLE );
    String voter = WE_UI_ClientIdentity( client );
    WE_MapVoteBallot@ mine = @WE_MapVote_FindBallot( voter );
    for ( uint i = 0; i < weMapVoteMaps.length(); i++ )
    {
        int count = WE_MapVote_CountFor( i );
        String label = count == 1
            ? WE_T( WE_I18N_MAPVOTE_VOTES_ONE, weMapVoteMaps[i], "" + count )
            : WE_T( WE_I18N_MAPVOTE_VOTES_MANY, weMapVoteMaps[i], "" + count );
        if ( @mine != null && mine.choice == int( i ) )
            label += WE_T( WE_I18N_MAPVOTE_YOURS );
        screen.AddRow( label, "vote " + i );
    }
    screen.AddRow( WE_T( WE_I18N_MAPVOTE_REFRESH ), "refresh" );
    return true;
}

void WE_MapVote_Act( Client @client, const String &in node, const String &in params, int page,
    const String &in action, WE_UI_Transition @transition )
{
    if ( !weMapVoteActive || !WE_MapVote_Eligible( client ) )
    {
        transition.Done( WE_T( WE_I18N_MAPVOTE_ENDED ) );
        return;
    }
    if ( action == "refresh" )
    {
        transition.Redraw();
        return;
    }
    if ( action.len() <= 5 || action.substr( 0, 5 ) != "vote " )
        return;
    String idxTok = action.substr( 5 );
    if ( !idxTok.isNumerical() )
        return;
    int idx = idxTok.toInt();
    if ( idx < 0 || idx >= int( weMapVoteMaps.length() ) )
        return;

    String voter = WE_UI_ClientIdentity( client );
    WE_MapVoteBallot@ ballot = @WE_MapVote_FindBallot( voter );
    bool changed = @ballot != null;
    if ( @ballot == null )
    {
        @ballot = WE_MapVoteBallot();
        ballot.voter = voter;
        ballot.choice = idx;
        weMapVoteBallots.insertLast( @ballot );
    }
    else
    {
        if ( ballot.choice == idx )
        {
            transition.Redraw();
            return;
        }
        ballot.choice = idx;
    }
    ballot.name = WE_ClientDisplayName( client );

    String count = "" + WE_MapVote_CountFor( idx );
    WE_LocalizedText voteMsg( changed ? WE_I18N_MAPVOTE_CHANGED
        : WE_I18N_MAPVOTE_VOTED, ballot.name, weMapVoteMaps[idx], count );
    WE_MapVote_Announce( voteMsg );
    transition.Redraw();
}

int WE_MapVote_OnMatchStateFinished( int incomingMatchState )
{
    if ( !WE_MapVote_FeatureOn() )
    {
        if ( weMapVoteActive )
            WE_MapVote_Clear();
        return WE_HOOK_CONTINUE;
    }
    if ( incomingMatchState != MATCH_STATE_POSTMATCH )
        return WE_HOOK_CONTINUE;

    if ( weMapVoteActive )
    {
        if ( levelTime < weMapVoteEndsAt )
            return WE_HOOK_SKIP; // refuse transition until the ballot closes
        WE_MapVote_Finish();
        return WE_HOOK_CONTINUE; // allow the postmatch transition on this call
    }
    if ( weMapVoteTried )
        return WE_HOOK_CONTINUE;
    weMapVoteTried = true;
    if ( WE_MapVote_Start() )
        return WE_HOOK_SKIP;
    return WE_HOOK_CONTINUE;
}

void WE_MapVote_OnMatchStateStarted()
{
    int state = match.getState();
    if ( state == MATCH_STATE_POSTMATCH )
    {
        if ( weMapVotePendingMap.len() > 0 )
        {
            String chosen = weMapVotePendingMap;
            weMapVotePendingMap = "";
            G_CmdExecute( "map \"" + chosen + "\"" );
        }
        return;
    }
    if ( state != MATCH_STATE_POSTMATCH )
    {
        if ( weMapVoteActive )
        {
            WE_LocalizedText cancelled( WE_I18N_MAPVOTE_CANCELLED_STATE );
            WE_MapVote_Announce( cancelled );
        }
        WE_MapVote_Clear();
    }
}

void WE_MapVote_OnThink()
{
    if ( weMapVoteActive && !WE_MapVote_FeatureOn() )
    {
        WE_LocalizedText cancelled( WE_I18N_MAPVOTE_CANCELLED_DISABLED );
        WE_MapVote_Announce( cancelled );
        WE_MapVote_Clear();
        return;
    }
    // The vetoed gametype keeps calling into the transition path; this is a
    // fallback for gametypes that only attempt the transition once.
    if ( !weMapVoteActive || levelTime < weMapVoteEndsAt )
        return;
    if ( match.getState() == MATCH_STATE_PLAYTIME )
        match.launchState( MATCH_STATE_POSTMATCH );
}

void WE_MapVote_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( !WE_MapVote_FeatureOn() || @client == null )
        return;
    if ( score_event == "disconnect" )
    {
        WE_MapVote_RemoveBallot( WE_UI_ClientIdentity( client ) );
        return;
    }
    if ( score_event == "userinfochanged" )
    {
        // No-Steam identities include the player name. Drop any ballot held
        // under this slot's previous name so it cannot become an orphan tick.
        String current = WE_UI_ClientIdentity( client );
        if ( current.substr( 0, 5 ) != "slot:" )
            return;
        String prefix = "slot:" + client.playerNum + ":";
        for ( int i = int( weMapVoteBallots.length() ) - 1; i >= 0; i-- )
        {
            String voter = weMapVoteBallots[i].voter;
            if ( voter.len() >= prefix.len() && voter.substr( 0, prefix.len() ) == prefix
                && voter != current )
                WE_MapVote_RemoveBallot( voter );
        }
        return;
    }
    if ( score_event == "enterGame" )
        WE_MapVote_Offer( client );
}

bool WE_MapVote_OnCommandBefore( Client @client, const String &cmdString, const String &argsString, int argc )
{
    if ( !weMapVoteActive || cmdString != "callvotevalidate" )
        return false;
    if ( argsString.getToken( 0 ) != "map" )
        return false;
    if ( @client != null )
        WE_Print( client, WE_T( WE_I18N_MAPVOTE_ALREADY ) + "\n" );
    return true;
}

bool WE_Cmd_Vote( Client @client, const String &argsString, int argc )
{
    if ( !WE_MapVote_FeatureOn() )
    {
        WE_Print( client, WE_T( WE_I18N_MAPVOTE_DISABLED ) + "\n" );
        return true;
    }
    if ( !weMapVoteActive )
    {
        WE_Print( client, WE_T( WE_I18N_MAPVOTE_NONE ) + "\n" );
        return true;
    }
    WE_UI_OpenRoot( client, WE_MAPVOTE_PROVIDER );
    return true;
}

void WE_MapVote_OnShutdown()
{
    WE_MapVote_Clear();
}

void WE_MapVote_Register()
{
    WE_UI_RegisterProvider( WE_MAPVOTE_PROVIDER, WE_UI_KIND_VOTE,
        @WE_MapVote_Build, @WE_MapVote_Act, @WE_MapVote_Authorize );
    WE_Cmds_Add( "we_vote", "", WE_I18N_CMD_VOTE_DESC, false, @WE_Cmd_Vote );
    WE_Hooks_AddMatchStateFinishedBefore( @WE_MapVote_OnMatchStateFinished );
    WE_Hooks_AddMatchStateStartedAfter( @WE_MapVote_OnMatchStateStarted );
    WE_Hooks_AddThinkAfter( @WE_MapVote_OnThink );
    WE_Hooks_AddScoreEventAfter( @WE_MapVote_OnScoreEvent );
    WE_Hooks_AddCommandBefore( @WE_MapVote_OnCommandBefore );
    WE_Hooks_AddShutdown( @WE_MapVote_OnShutdown );
}
