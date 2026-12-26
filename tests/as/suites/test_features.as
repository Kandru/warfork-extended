void test_welcome_and_operator_announcements()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "^2Alice", "76561198000001000", TEAM_ALPHA );
    uint before = weFakeMessages.length();
    GT_ScoreEvent( client, "enterGame", "" );
    WE_Test_Assert( "welcome message emitted", weFakeMessages.length() > before );
    WE_Test_Contains( "welcome names player", WE_Fake_Messages(), "Hey Alice" );
    WE_Test_Contains( "welcome mentions help", WE_Fake_Messages(), "we_help" );

    we_owners.string = "76561198000001000";
    before = weFakeMessages.length();
    GT_ScoreEvent( client, "enterGame", "" );
    WE_Test_Contains( "operator join announced", WE_Fake_Messages(), "Alice" );
    WE_Test_Contains( "operator suffix", WE_StripColors( WE_Fake_Messages() ),
        WE_T( WE_I18N_OPANNOUNCE, "Alice" ) );

    we_feature_welcome.integer = 0;
    uint count = weFakeMessages.length();
    GT_ScoreEvent( client, "enterGame", "" );
    WE_Test_Assert( "disabled welcome emits only other hooks", weFakeMessages.length() > count );

    we_feature_opannounce.integer = 0;
    count = weFakeMessages.length();
    GT_ScoreEvent( client, "enterGame", "" );
    WE_Test_Assert( "all join announcements disabled", weFakeMessages.length() == count );

    we_feature_welcome.integer = 1;
    Client @guest = WE_Fake_AddClient( 1, "Guest", "", TEAM_BETA );
    count = weFakeMessages.length();
    GT_ScoreEvent( guest, "enterGame", "" );
    WE_Test_EqualUInt( "invalid steam gets no welcome", weFakeMessages.length(), count );
}

void test_clan_scoreboard_rewrites_only_valid_entries()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000001010", TEAM_ALPHA );
    Client @member = WE_Fake_AddClient( 1, "Member", "76561198000001011", TEAM_BETA );
    op.isOperator = true;
    member.clanName = "Bad^1Clan";
    we_feature_clan.integer = 1;
    we_clan_tag.string = "OP ^2Squad";
    we_clan_reserved.string = "BadClan";

    weFakeOrigScoreboard = "head &p 0 0 - x &p 1 1 - tail";
    String result = GT_ScoreboardMessage( 256 );
    WE_Test_EqualString( "scoreboard rewritten",
        result, "head &p 0 0 OP^2Squad x &p 1 1 - tail" );

    weFakeOrigScoreboard = "short";
    WE_Test_EqualString( "short message unchanged", GT_ScoreboardMessage( 256 ), "short" );
    weFakeOrigScoreboard = "&p broken";
    WE_Test_EqualString( "malformed entry unchanged", GT_ScoreboardMessage( 256 ), "&p broken" );

    we_clan_tag.string = "";
    we_clan_reserved.string = "";
    WE_Test_EqualString( "ordinary clan emitted", WE_ScoreboardClan( member ), "Bad^1Clan" );

    we_feature_clan.integer = 0;
    weFakeOrigScoreboard = "&p 0 0 - ";
    WE_Test_EqualString( "disabled clan feature returns original",
        GT_ScoreboardMessage( 256 ), "&p 0 0 - " );
}

void test_nickname_spam_warns_then_bans()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "NameA", "76561198000001020", TEAM_ALPHA );
    we_feature_nickban.integer = 1;

    GT_ThinkRules();
    client.name = "NameB";
    WE_Fake_Advance( WE_NICKBAN_INTERVAL );
    GT_ThinkRules();
    WE_Test_Contains( "first rename warned", WE_Fake_Messages(), WE_T( WE_I18N_NICKBAN_WARN1 ) );
    client.name = "NameC";
    WE_Fake_Advance( WE_NICKBAN_INTERVAL );
    GT_ThinkRules();
    WE_Test_Contains( "second rename warned", WE_Fake_Messages(), WE_T( WE_I18N_NICKBAN_WARN2 ) );
    client.name = "NameD";
    WE_Fake_Advance( WE_NICKBAN_INTERVAL );
    GT_ThinkRules();
    WE_Test_Contains( "third rename announced", WE_Fake_Messages(),
        WE_T( WE_I18N_NICKBAN_PUBLIC, "NameD" ) );
    WE_Test_Contains( "third rename banned", WE_Fake_FSGet( WE_BanListPath() ), "ban_76561198000001020=" );
    WE_Test_Contains( "third rename kicked", WE_Fake_LastCommand(), "kick 0" );

    we_feature_nickban.integer = 0;
    uint count = weFakeMessages.length();
    client.name = "NameE";
    WE_Fake_Advance( WE_NICKBAN_INTERVAL );
    WE_NickBan_Think();
    WE_Test_EqualUInt( "disabled nickname protection emits nothing", weFakeMessages.length(), count );
}

void test_user_stamp_snapshot_disconnect_and_recent_index()
{
    GT_InitGametype();
    WE_Fake_SetUnix( 1700000200 );
    we_sv_hostname.string = "Server";
    String steam = "76561198000001030";
    Client @client = WE_Fake_AddClient( 0, "Alice", steam, TEAM_ALPHA );
    client.clanName = "Blue";
    WE_Fake_FSSeed( WE_UserPath( steam ), "password=secret\nlegacy=keep\n" );

    WE_UserStamp( client, true );
    WE_Test_EqualString( "connected snapshot queued name", WE_UserGet( steam, "name" ), "Alice" );
    WE_Test_EqualString( "connected snapshot queued clan", WE_UserGet( steam, "clan" ), "Blue" );
    WE_Test_EqualString( "password removed", WE_UserGet( steam, "password" ), "" );
    WE_Test_EqualString( "unknown user field retained", WE_UserGet( steam, "legacy" ), "keep" );
    WE_Test_EqualString( "connected unix", WE_UserGet( steam, "last_connected_unix" ), "1700000200" );
    WE_Test_EqualString( "connected human", WE_UserGet( steam, "last_connected" ), WE_FormatUnixUTC( 1700000200 ) );

    WE_Fake_SetUnix( 1700000260 );
    WE_UserTouchDisconnected( client );
    WE_Test_EqualString( "disconnect flushed file unix", WE_DocGet( WE_Fake_FSGet( WE_UserPath( steam ) ), "last_disconnected_unix" ), "1700000260" );
    WE_Test_EqualString( "disconnect human written", WE_DocGet( WE_Fake_FSGet( WE_UserPath( steam ) ), "last_disconnected" ), WE_FormatUnixUTC( 1700000260 ) );
    WE_Test_EqualUInt( "leave unix reads latest disconnect", WE_UserLeaveUnix( steam ), 1700000260 );
    WE_Test_EqualString( "leave human reads latest disconnect", WE_UserLeaveHuman( steam ), WE_FormatUnixUTC( 1700000260 ) );
    WE_Test_EqualString( "recent index records disconnect",
        WE_DocGet( WE_Fake_FSGet( WE_RecentDisconnectsPath() ), WE_RECENT_KEY_PREFIX + steam ), "1700000260" );

    WE_UserStamp( WE_Fake_AddClient( 1, "Bad", "../evil", TEAM_BETA ), true );
    WE_Test_Assert( "invalid steam never writes a user path", !WE_Fake_FSExists( WE_UserPath( "../evil" ) ) );
}

void test_recent_disconnects_load_newest_first_and_skip_online()
{
    GT_InitGametype();
    String a = "76561198000001040";
    String b = "76561198000001041";
    String c = "76561198000001042";
    String online = "76561198000001043";
    WE_Fake_FSSeed( WE_UserPath( a ), "last_disconnected_unix=1000\n" );
    WE_Fake_FSSeed( WE_UserPath( b ), "last_disconnected_unix=3000\n" );
    WE_Fake_FSSeed( WE_UserPath( c ), "last_connected_unix=2000\n" );
    WE_Fake_FSSeed( WE_UserPath( online ), "last_disconnected_unix=4000\n" );
    WE_Fake_FSSeed( WE_RecentDisconnectsPath(),
        "recent_" + a + "=1000\nrecent_" + b + "=3000\nrecent_" + c + "=2000\nrecent_" + online + "=4000\n" );
    WE_Fake_AddClient( 0, "Online", online, TEAM_ALPHA );

    WE_Test_EqualInt( "three offline recents listed", WE_RecentDisconnects_LoadListed(), 3 );
    WE_Test_EqualString( "newest first", WE_RecentDisconnects_SteamIdByListId( 900 ), b );
    WE_Test_EqualString( "second newest", WE_RecentDisconnects_SteamIdByListId( 901 ), c );
    WE_Test_EqualString( "oldest last", WE_RecentDisconnects_SteamIdByListId( 902 ), a );
    WE_Test_EqualString( "out of range list id", WE_RecentDisconnects_SteamIdByListId( 905 ), "" );
    WE_Test_EqualString( "invalid list id", WE_RecentDisconnects_SteamIdByListId( 899 ), "" );
    WE_Test_Assert( "find by exact name", WE_RecentDisconnects_FindName( "Online" ) == "" );
    WE_Test_Assert( "online steam ignored by listed", WE_RecentDisconnects_SteamIdByListId( 900 ) != online );
}

void test_theme_defaults_overrides_and_corruption_recovery()
{
    WE_Fake_SetUnix( 1700000300 );
    WE_Theme_Init();
    WE_Test_Assert( "theme file seeded", WE_Fake_FSExists( WE_ThemePath() ) );
    WE_Test_EqualString( "theme default accent", WE_Theme_Color( "accent" ), S_COLOR_ORANGE );
    WE_Test_EqualString( "theme unknown role falls back to body", WE_Theme_Color( "missing" ), S_COLOR_WHITE );
    WE_Test_EqualString( "theme color aliases", WE_Theme_NameToColor( "Gray" ), S_COLOR_GREY );
    WE_Test_EqualString( "theme invalid color", WE_Theme_NameToColor( "ultraviolet" ), "" );

    WE_Fake_FSSeed( WE_ThemePath(), "accent=cyan\nbody=not-a-color\n" );
    WE_Theme_Load();
    WE_Test_EqualString( "valid theme override applies", WE_Theme_Color( "accent" ), S_COLOR_CYAN );
    WE_Test_EqualString( "invalid role keeps default", WE_Theme_Color( "body" ), S_COLOR_WHITE );

    WE_Fake_FSSeed( WE_ThemePath(), "accent=ultraviolet\nbody=also-bad\n" );
    WE_Theme_Load();
    WE_Test_EqualString( "all-invalid theme resets accent", WE_Theme_Color( "accent" ), S_COLOR_ORANGE );
    WE_Test_Contains( "reseeded theme file", WE_Fake_FSGet( WE_ThemePath() ), "accent=orange" );
}

void test_startmap_runs_once_filters_pool_and_changes_map()
{
    GT_InitGametype();
    WE_Fake_AddMap( "wfdm1" );
    WE_Fake_AddMap( "wfdm2" );
    we_startmap_list.string = "../bad missing WFDM1 wfdm1";
    GT_ThinkRules();
    WE_Test_EqualInt( "startmap marks done", we_startmap_done.integer, 1 );
    WE_Test_Contains( "startmap announces pick", WE_Fake_Printed(), "startmap: wfdm1" );
    int commands = WE_Fake_LastCommandCount();
    WE_Test_EqualString( "startmap executes map change", WE_Fake_LastCommand(), "map wfdm1" );
    GT_ThinkRules();
    WE_Test_EqualInt( "startmap runs only once", WE_Fake_LastCommandCount(), commands );
}

void test_startmap_empty_pool_and_disabled()
{
    GT_InitGametype();
    WE_Fake_AddMap( "wfdm1" );
    we_startmap_list.string = "missing";
    GT_ThinkRules();
    WE_Test_Contains( "empty pool reports no map", WE_Fake_Printed(),
        "startmap: no installed maps in list" );
    WE_Test_EqualInt( "empty pool does not change map", WE_Fake_LastCommandCount(), 0 );
}

void test_startmap_disabled_sets_done_without_action()
{
    GT_InitGametype();
    WE_Fake_AddMap( "wfdm1" );
    we_startmap_list.string = "wfdm1";
    we_feature_startmap.integer = 0;
    GT_ThinkRules();
    WE_Test_EqualInt( "disabled startmap done", we_startmap_done.integer, 1 );
    WE_Test_EqualInt( "disabled startmap no command", WE_Fake_LastCommandCount(), 0 );
}
