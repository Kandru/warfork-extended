void test_ui_rendering_and_modal_policy()
{
    WE_UI_Policy_Init();
    WE_Test_EqualString( "clean text strips colors and unsafe symbols",
        WE_UI_CleanText( "^1Hello <world>!  ", 40 ), "Hello world !" );
    WE_Test_EqualString( "clean text truncates", WE_UI_CleanText( "abcdef", 3 ), "abc" );
    WE_Test_EqualString( "clean empty", WE_UI_CleanText( "", 10 ), "" );
    WE_Test_EqualString( "quote wraps", WE_UI_Quote( "ok" ), "\"ok\"" );

    WE_Test_Assert( "acquire normal lock", WE_UI_PolicyAcquire( "vote", WE_UI_LOCK_NORMAL, "voting" ) );
    WE_Test_Assert( "owner allowed", WE_UI_PolicyAllows( "vote", WE_UI_KIND_OPTIONAL ) );
    WE_Test_Assert( "normal lock blocks ordinary menu", !WE_UI_PolicyAllows( "admin", WE_UI_KIND_OPTIONAL ) );
    WE_Test_Assert( "normal lock allows critical menu", WE_UI_PolicyAllows( "admin", WE_UI_KIND_CRITICAL ) );
    WE_Test_EqualString( "reason exposed", WE_UI_PolicyReason(), "voting" );

    WE_Test_Assert( "same owner can tighten lock", WE_UI_PolicyAcquire( "vote", WE_UI_LOCK_STRICT, "strict" ) );
    WE_Test_Assert( "strict lock blocks critical menu", !WE_UI_PolicyAllows( "admin", WE_UI_KIND_CRITICAL ) );
    WE_Test_Assert( "strict owner still allowed", WE_UI_PolicyAllows( "vote", WE_UI_KIND_OPTIONAL ) );
    WE_Test_Assert( "invalid acquire rejected", !WE_UI_PolicyAcquire( "", WE_UI_LOCK_NORMAL, "" ) );
    WE_Test_Assert( "invalid mode rejected", !WE_UI_PolicyAcquire( "x", 99, "" ) );
    WE_Test_Assert( "release reports found", WE_UI_PolicyRelease( "vote" ) );
    WE_Test_Assert( "release twice false", !WE_UI_PolicyRelease( "vote" ) );
    WE_Test_Assert( "after release allowed", WE_UI_PolicyAllows( "admin", WE_UI_KIND_OPTIONAL ) );
}

void test_ui_tokens_identity_and_session_reset()
{
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000003000", TEAM_ALPHA );
    Client @guest = WE_Fake_AddClient( 1, "Guest", "", TEAM_BETA );
    WE_Test_EqualString( "steam identity", WE_UI_ClientIdentity( client ), "76561198000003000" );
    WE_Test_EqualString( "slot identity uses name", WE_UI_ClientIdentity( guest ), "slot:1:Guest" );
    WE_Test_EqualInt( "valid client index", WE_UI_ClientIndex( client ), 0 );

    WE_UI_Session@ session = WE_UI_SessionGet( client, true );
    WE_Test_Assert( "session created", @session != null );
    WE_UI_Token@ first = WE_UI_TokenAlloc( session, "admin", WE_UI_KIND_OPTIONAL, "root", "", 0, "open" );
    WE_Test_Assert( "token allocated", @first != null );
    WE_Test_EqualInt( "first token id", first.id, 1 );
    WE_Test_EqualInt( "second token id", WE_UI_TokenAlloc( session, "admin", WE_UI_KIND_OPTIONAL, "root", "", 0, "open" ).id, 2 );
    WE_Test_Assert( "token lookup", @WE_UI_TokenFind( session, 1 ) == @first );
    WE_Test_Assert( "missing token lookup", @WE_UI_TokenFind( session, 99 ) == null );

    guest.name = "Renamed";
    WE_Test_Assert( "identity change invalidates session", @WE_UI_SessionGet( guest, false ) == null );
    WE_UI_SessionClear( client );
    WE_Test_Assert( "cleared session absent", @WE_UI_SessionGet( client, false ) == null );
}

void test_mapvote_candidate_filtering_and_start_guards()
{
    GT_InitGametype();
    we_feature_mapvote.integer = 1;
    we_mapvote_min_players.integer = 2;
    we_mapvote_candidates.integer = 2;
    we_mapvote_time.integer = 30;
    WE_Fake_AddMap( "race1" );
    WE_Fake_AddMap( "race2" );
    WE_Fake_AddMap( "race3" );
    we_mapvote_list.string = "race1 race2 race1 ../bad missing race3";
    WE_MapVote_BuildCandidates();
    WE_Test_EqualUInt( "candidates filtered, deduped and capped", weMapVoteMaps.length(), 2 );
    for ( uint i = 0; i < weMapVoteMaps.length(); i++ )
        WE_Test_Assert( "candidate installed and valid", WE_MapVote_MapNameAllowed( weMapVoteMaps[i] ) );

    WE_Fake_AddClient( 0, "Alice", "76561198000003010", TEAM_ALPHA );
    WE_Test_Assert( "not enough eligible players blocks start", !WE_MapVote_Start() );
    WE_Test_Assert( "failed start leaves inactive", !weMapVoteActive );
    WE_Fake_AddClient( 1, "Bob", "76561198000003011", TEAM_BETA );
    Client @bot = WE_Fake_AddClient( 2, "Bot", "", TEAM_BETA );
    bot.bot = true;
    WE_Test_EqualInt( "bots not eligible", WE_MapVote_EligibleCount(), 2 );
    WE_Test_Assert( "start with two humans", WE_MapVote_Start() );
    WE_Test_Assert( "vote active", weMapVoteActive );
    WE_Test_Contains( "start announces vote", WE_Fake_Messages(), "Vote for the next map" );
}

void test_mapvote_finish_winner_no_votes_and_apply()
{
    GT_InitGametype();
    we_feature_mapvote.integer = 1;
    we_mapvote_min_players.integer = 2;
    we_mapvote_candidates.integer = 3;
    WE_Fake_AddMap( "race1" );
    WE_Fake_AddMap( "race2" );
    WE_Fake_AddMap( "race3" );
    we_mapvote_list.string = "race1 race2 race3";
    WE_Fake_AddClient( 0, "Alice", "76561198000003020", TEAM_ALPHA );
    WE_Fake_AddClient( 1, "Bob", "76561198000003021", TEAM_BETA );
    WE_Test_Assert( "map vote started", WE_MapVote_Start() );

    WE_MapVoteBallot@ ballot = WE_MapVoteBallot();
    ballot.voter = "v1"; ballot.name = "Alice"; ballot.choice = 1;
    weMapVoteBallots.insertLast( ballot );
    WE_MapVoteBallot@ ballot2 = WE_MapVoteBallot();
    ballot2.voter = "v2"; ballot2.name = "Bob"; ballot2.choice = 1;
    weMapVoteBallots.insertLast( ballot2 );
    WE_MapVoteBallot@ ballot3 = WE_MapVoteBallot();
    ballot3.voter = "v3"; ballot3.name = "Carol"; ballot3.choice = 0;
    weMapVoteBallots.insertLast( ballot3 );
    WE_Test_EqualInt( "votes counted by choice", WE_MapVote_CountFor( 1 ), 2 );
    String winner = weMapVoteMaps[1];
    WE_MapVote_Finish();
    WE_Test_Assert( "vote inactive after finish", !weMapVoteActive );
    WE_Test_EqualString( "plurality winner pending", weMapVotePendingMap, winner );
    WE_Test_Contains( "winner announced", WE_Fake_Messages(), winner + " won with 2 of 3" );

    match.launchState( MATCH_STATE_POSTMATCH );
    WE_MapVote_OnMatchStateStarted();
    WE_Test_EqualString( "chosen map executed", WE_Fake_LastCommand(), "map \"" + winner + "\"" );
    WE_Test_EqualString( "pending map consumed", weMapVotePendingMap, "" );

    WE_Test_Assert( "second vote starts", WE_MapVote_Start() );
    weMapVoteBallots.resize( 0 );
    WE_MapVote_Finish();
    WE_Test_EqualString( "no-vote fallback pending empty", weMapVotePendingMap, "" );
    WE_Test_Contains( "no-vote announcement", WE_Fake_Messages(), "No votes were cast" );
}

void test_mapvote_veto_timeout_and_state_cancel()
{
    GT_InitGametype();
    we_feature_mapvote.integer = 1;
    we_mapvote_min_players.integer = 2;
    we_mapvote_time.integer = 5;
    WE_Fake_AddMap( "race1" );
    WE_Fake_AddMap( "race2" );
    we_mapvote_list.string = "race1 race2";
    WE_Fake_AddClient( 0, "Alice", "76561198000003030", TEAM_ALPHA );
    WE_Fake_AddClient( 1, "Bob", "76561198000003031", TEAM_BETA );
    levelTime = 1000;
    match.launchState( MATCH_STATE_PLAYTIME );

    weFakeOrigMatchFinishedResult = true;
    WE_Test_Assert( "first transition starts vote and vetoes",
        !GT_MatchStateFinished( MATCH_STATE_POSTMATCH ) );
    WE_Test_Assert( "vote started by hook", weMapVoteActive );
    WE_Test_Assert( "early transition still vetoed",
        !GT_MatchStateFinished( MATCH_STATE_POSTMATCH ) );

    WE_Fake_Advance( 5000 );
    WE_MapVote_OnThink();
    WE_Test_EqualInt( "expired vote launches postmatch", match.getState(), MATCH_STATE_POSTMATCH );
    WE_Test_Assert( "expired transition now allowed",
        GT_MatchStateFinished( MATCH_STATE_POSTMATCH ) );

    match.launchState( MATCH_STATE_PLAYTIME );
    WE_Test_Assert( "start new vote", WE_MapVote_Start() );
    Client @alice = G_GetClient( 0 );
    WE_Test_Assert( "callvote intercepted during vote", WE_MapVote_OnCommandBefore( alice, "callvotevalidate", "map race1", 2 ) );

    match.launchState( MATCH_STATE_WARMUP );
    WE_MapVote_OnMatchStateStarted();
    WE_Test_Assert( "state change cancels vote", !weMapVoteActive );
}

void test_mapvote_disabled_feature_and_command()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000003040", TEAM_ALPHA );
    we_feature_mapvote.integer = 0;
    GT_Command( client, "we_vote", "", 0 );
    WE_Test_Contains( "vote command disabled message", WE_Fake_Messages(), "Map voting is disabled." );
    weFakeOrigMatchFinishedResult = true;
    WE_Test_Assert( "disabled feature never vetoes",
        GT_MatchStateFinished( MATCH_STATE_POSTMATCH ) );
    WE_Test_Assert( "disabled feature does not start", !WE_MapVote_Start() );
}


void test_admin_ui_command_renders_and_navigates()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000003050", TEAM_ALPHA );
    op.isOperator = true;
    WE_Fake_AddClient( 1, "Target", "76561198000003051", TEAM_BETA );
    int before = WE_Fake_LastCommandCount();
    GT_Command( op, "we_admin", "", 0 );
    WE_Test_EqualInt( "admin command emitted one menu", WE_Fake_LastCommandCount(), before + 1 );
    String menu = WE_Fake_LastCommand();
    WE_Test_Contains( "admin menu is mucu", menu, "mecu \"Admin\"" );
    WE_Test_Contains( "admin root has players row", menu, "\"Players\"" );

    WE_UI_Session@ session = WE_UI_SessionGet( op, false );
    WE_Test_Assert( "admin menu created UI session", @session != null );
    WE_UI_Token@ playersToken = @WE_UI_TokenFind( session, 1 );
    WE_Test_Assert( "players token exists", @playersToken != null );
    WE_Test_EqualString( "players token action", playersToken.action, "players" );
    GT_Command( op, WE_UI_ACTION_COMMAND, "1", 1 );
    WE_Test_EqualInt( "navigation emitted second menu", WE_Fake_LastCommandCount(), before + 2 );
    String playersMenu = WE_Fake_LastCommand();
    WE_Test_Contains( "players menu title", playersMenu, "mecu \"Players" );
    WE_Test_Contains( "players menu lists target", playersMenu, "Target" );
    GT_Command( op, WE_UI_ACTION_COMMAND, "1", 1 );
    WE_Test_EqualInt( "debounced duplicate click ignored", WE_Fake_LastCommandCount(), before + 2 );
    GT_Command( op, WE_UI_ACTION_COMMAND, "bad", 1 );
    WE_Test_Contains( "invalid token acts expired", WE_Fake_Messages(), "Menu action expired" );
}
