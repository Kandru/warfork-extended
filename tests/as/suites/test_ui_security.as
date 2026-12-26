// Central UI authorization: permissions are revalidated for every render and
// every stored token action, including future self-scoped user providers.

String testSelfOtherIdentity = "";
int testSelfProviderActions = 0;

bool TestSelfProvider_Build( Client @client, const String &in node, const String &in params,
    int page, WE_UI_Screen @screen )
{
    if ( @client == null )
        return false;
    screen.title = "User settings";
    screen.AddRow( "Change own", "set " + WE_UI_ClientIdentity( client ) );
    screen.AddRow( "Change other", "set " + testSelfOtherIdentity );
    return true;
}

void TestSelfProvider_Action( Client @client, const String &in node, const String &in params,
    int page, const String &in action, WE_UI_Transition @transition )
{
    testSelfProviderActions++;
    transition.Done( "Settings saved.\n" );
}

bool TestSelfProvider_Authorize( Client @client, const String &in node, const String &in params,
    const String &in action, String &out reason )
{
    reason = "";
    if ( @client == null || WE_SteamId( client ).len() == 0 )
    {
        reason = "Login required.\n";
        return false;
    }
    if ( action.len() == 0 )
        return true;
    if ( action.len() <= 4 || action.substr( 0, 4 ) != "set " )
    {
        reason = "Invalid setting action.\n";
        return false;
    }
    if ( !WE_UI_ClientOwnsIdentity( client, action.substr( 4 ) ) )
    {
        reason = "You can only change your own settings.\n";
        return false;
    }
    return true;
}

WE_UI_Token@ TestSecurity_FindByAction( WE_UI_Session @session, const String &in action )
{
    if ( @session == null )
        return null;
    for ( uint i = 0; i < session.slots.length(); i++ )
    {
        WE_UI_Token@ token = @session.slots[i];
        if ( @token != null && token.action == action )
            return token;
    }
    return null;
}

void test_ui_action_command_name_and_provider_auth()
{
    GT_InitGametype();
    WE_Test_Assert( "renamed action command registered",
        WE_Fake_RegisteredCommand( WE_UI_ACTION_COMMAND ) );
    WE_Test_EqualString( "action command is distinct", WE_UI_ACTION_COMMAND, "we_ui_action" );
    WE_Test_Assert( "old action command not registered", !WE_Fake_RegisteredCommand( "we_ui_act" ) );

    Client @admin = WE_Fake_AddClient( 0, "Admin", "76561198000090001", TEAM_ALPHA );
    admin.isOperator = true;
    Client @user = WE_Fake_AddClient( 1, "User", "76561198000090002", TEAM_BETA );

    int before = WE_Fake_LastCommandCount();
    WE_UI_OpenRoot( user, "admin" );
    WE_Test_EqualInt( "non-operator cannot open admin menu", WE_Fake_LastCommandCount(), before );
    WE_Test_Contains( "non-operator sees denial", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_REQUIRED ) );
    WE_Test_Assert( "non-operator has no admin session", @WE_UI_SessionGet( user, false ) == null );

    // A forged token in the caller's own session must still be authorized at
    // click time, not merely trusted because it exists in the token store.
    WE_UI_Session@ userSession = WE_UI_SessionGet( user, true );
    WE_UI_Token@ forged = WE_UI_TokenAlloc( userSession, "admin", WE_UI_KIND_USER,
        "root", "", 1, "players" );
    WE_Test_Assert( "forged test token allocated", @forged != null );
    if ( @forged != null )
    {
        before = WE_Fake_LastCommandCount();
        GT_Command( user, WE_UI_ACTION_COMMAND, "" + forged.id, 1 );
        WE_Test_EqualInt( "forged admin token executes nothing",
            WE_Fake_LastCommandCount(), before );
        WE_Test_Contains( "forged admin token denied", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_REQUIRED ) );
    }

    // Opening while privileged and then losing operator status must invalidate
    // the already-rendered screen's action tokens.
    GT_Command( admin, "we_admin", "", 0 );
    WE_UI_Session@ adminSession = WE_UI_SessionGet( admin, false );
    WE_UI_Token@ players = @TestSecurity_FindByAction( adminSession, "players" );
    WE_Test_Assert( "admin players token exists", @players != null );
    admin.isOperator = false;
    if ( @players != null )
    {
        before = WE_Fake_LastCommandCount();
        GT_Command( admin, WE_UI_ACTION_COMMAND, "" + players.id, 1 );
        WE_Test_EqualInt( "revoked admin token executes nothing",
            WE_Fake_LastCommandCount(), before );
        WE_Test_Contains( "revoked admin token denied", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_REQUIRED ) );
    }
}

void test_ui_action_token_is_per_client()
{
    GT_InitGametype();
    Client @admin = WE_Fake_AddClient( 0, "Admin", "76561198000090101", TEAM_ALPHA );
    admin.isOperator = true;
    Client @user = WE_Fake_AddClient( 1, "User", "76561198000090102", TEAM_BETA );
    WE_Fake_AddClient( 2, "Target", "76561198000090103", TEAM_ALPHA );

    GT_Command( admin, "we_admin", "", 0 );
    WE_UI_Session@ adminSession = WE_UI_SessionGet( admin, false );
    WE_UI_Token@ players = @TestSecurity_FindByAction( adminSession, "players" );
    WE_Test_Assert( "admin token exists for isolation check", @players != null );
    if ( @players == null )
        return;

    int before = WE_Fake_LastCommandCount();
    GT_Command( user, WE_UI_ACTION_COMMAND, "" + players.id, 1 );
    WE_Test_EqualInt( "other client cannot spend admin token",
        WE_Fake_LastCommandCount(), before );
    WE_Test_Contains( "other client gets expiry", WE_Fake_Messages(), "Menu action expired" );

    GT_Command( admin, WE_UI_ACTION_COMMAND, "" + players.id, 1 );
    WE_Test_EqualInt( "owner can still spend token", WE_Fake_LastCommandCount(), before + 1 );
    WE_Test_Contains( "owner navigation succeeded", WE_Fake_LastCommand(), "mecu \"Players" );
}

void test_ui_self_scoped_provider_authorization()
{
    GT_InitGametype();
    Client @actor = WE_Fake_AddClient( 0, "Actor", "76561198000090201", TEAM_ALPHA );
    Client @other = WE_Fake_AddClient( 1, "Other", "76561198000090202", TEAM_BETA );
    Client @guest = WE_Fake_AddClient( 2, "Guest", "", TEAM_BETA );
    testSelfOtherIdentity = WE_UI_ClientIdentity( other );
    testSelfProviderActions = 0;
    WE_Test_Assert( "self provider registration requires auth",
        WE_UI_RegisterProvider( "selfsettings", WE_UI_KIND_USER,
            @TestSelfProvider_Build, @TestSelfProvider_Action, @TestSelfProvider_Authorize ) );

    int before = WE_Fake_LastCommandCount();
    WE_UI_OpenRoot( guest, "selfsettings" );
    WE_Test_EqualInt( "guest cannot open self provider", WE_Fake_LastCommandCount(), before );
    WE_Test_Contains( "guest sees login denial", WE_Fake_Messages(), "Login required." );

    WE_UI_OpenRoot( actor, "selfsettings" );
    WE_Test_EqualInt( "authenticated user opens self provider", WE_Fake_LastCommandCount(), before + 1 );
    WE_UI_Session@ session = WE_UI_SessionGet( actor, false );
    WE_UI_Token@ own = @TestSecurity_FindByAction( session, "set " + WE_UI_ClientIdentity( actor ) );
    WE_UI_Token@ forbidden = @TestSecurity_FindByAction( session, "set " + testSelfOtherIdentity );
    WE_Test_Assert( "own token exists", @own != null );
    WE_Test_Assert( "other-user token exists", @forbidden != null );

    if ( @forbidden != null )
    {
        GT_Command( actor, WE_UI_ACTION_COMMAND, "" + forbidden.id, 1 );
        WE_Test_EqualInt( "cross-user setting action blocked", testSelfProviderActions, 0 );
        WE_Test_Contains( "cross-user denial explains scope",
            WE_Fake_Messages(), "You can only change your own settings." );
    }
    if ( @own != null )
    {
        GT_Command( actor, WE_UI_ACTION_COMMAND, "" + own.id, 1 );
        WE_Test_EqualInt( "own setting action executes", testSelfProviderActions, 1 );
        WE_Test_Contains( "own setting succeeds", WE_Fake_Messages(), "Settings saved." );
    }
}

void test_ui_mapvote_authorization_rechecked()
{
    GT_InitGametype();
    we_feature_mapvote.integer = 1;
    we_mapvote_min_players.integer = 2;
    we_mapvote_candidates.integer = 2;
    we_mapvote_time.integer = 30;
    WE_Fake_AddMap( "race1" );
    WE_Fake_AddMap( "race2" );
    we_mapvote_list.string = "race1 race2";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000090301", TEAM_ALPHA );
    WE_Fake_AddClient( 1, "Bob", "76561198000090302", TEAM_BETA );
    Client @bot = WE_Fake_AddClient( 2, "Bot", "76561198000090303", TEAM_BETA );
    bot.bot = true;
    WE_Test_Assert( "map vote starts with two eligible players", WE_MapVote_Start() );

    int before = WE_Fake_LastCommandCount();
    WE_UI_OpenRoot( bot, WE_MAPVOTE_PROVIDER );
    WE_Test_EqualInt( "ineligible bot cannot open ballot", WE_Fake_LastCommandCount(), before );
    WE_Test_Contains( "ineligible bot told why", WE_Fake_Messages(), "not eligible to vote" );

    WE_UI_Session@ botSession = WE_UI_SessionGet( bot, true );
    WE_UI_Token@ botToken = WE_UI_TokenAlloc( botSession, WE_MAPVOTE_PROVIDER, WE_UI_KIND_VOTE,
        "root", "", 1, "vote 0" );
    WE_Test_Assert( "bot forged vote token allocated", @botToken != null );
    if ( @botToken != null )
    {
        GT_Command( bot, WE_UI_ACTION_COMMAND, "" + botToken.id, 1 );
        WE_Test_EqualUInt( "ineligible bot casts no vote", weMapVoteBallots.length(), 0 );
        WE_Test_Contains( "ineligible bot action denied", WE_Fake_Messages(), "not eligible to vote" );
    }

    WE_UI_Session@ aliceSession = WE_UI_SessionGet( alice, false );
    WE_UI_Token@ voteToken = @TestSecurity_FindByAction( aliceSession, "vote 0" );
    WE_Test_Assert( "eligible ballot token exists", @voteToken != null );
    WE_MapVote_Finish();
    weMapVoteBallots.resize( 0 );
    if ( @voteToken != null )
    {
        before = WE_Fake_LastCommandCount();
        GT_Command( alice, WE_UI_ACTION_COMMAND, "" + voteToken.id, 1 );
        WE_Test_EqualInt( "closed vote action emits no menu", WE_Fake_LastCommandCount(), before );
        WE_Test_EqualUInt( "closed vote action casts no ballot", weMapVoteBallots.length(), 0 );
        WE_Test_Contains( "closed vote action denied", WE_Fake_Messages(), "Voting has ended." );
    }
}
