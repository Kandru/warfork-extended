// Admin menu navigation, player labels, admin permissions, and ban list UI.

WE_UI_Token@ AdminUITest_FindByAction( WE_UI_Session @session, const String &in node,
    const String &in action )
{
    if ( @session == null )
        return null;
    WE_UI_Token@ found = null;
    for ( uint i = 0; i < session.slots.length(); i++ )
    {
        WE_UI_Token@ token = @session.slots[i];
        if ( @token == null )
            continue;
        if ( token.node != node || token.action != action )
            continue;
        if ( @found == null || token.id > found.id )
            @found = @token;
    }
    return found;
}

WE_UI_Token@ AdminUITest_FindByPrefix( WE_UI_Session @session, const String &in node,
    const String &in prefix )
{
    if ( @session == null )
        return null;
    WE_UI_Token@ found = null;
    for ( uint i = 0; i < session.slots.length(); i++ )
    {
        WE_UI_Token@ token = @session.slots[i];
        if ( @token == null )
            continue;
        if ( token.node != node || token.action.len() < prefix.len() )
            continue;
        if ( token.action.substr( 0, prefix.len() ) != prefix )
            continue;
        if ( @found == null || token.id > found.id )
            @found = @token;
    }
    return found;
}

WE_UI_Token@ AdminUITest_FindPickBySteam( WE_UI_Session @session, const String &in steamid )
{
    if ( @session == null )
        return null;
    WE_UI_Token@ found = null;
    for ( uint i = 0; i < session.slots.length(); i++ )
    {
        WE_UI_Token@ token = @session.slots[i];
        if ( @token == null )
            continue;
        if ( token.node != "players" || token.action.len() < 5 )
            continue;
        if ( token.action.substr( 0, 5 ) != "pick " )
            continue;
        if ( !WE_ContainsIgnoreCase( token.action, steamid ) )
            continue;
        if ( @found == null || token.id > found.id )
            @found = @token;
    }
    return found;
}

void AdminUITest_ClickToken( Client @client, WE_UI_Token @token, const String &in label )
{
    WE_Test_Assert( label + ": token exists", @token != null );
    if ( @token == null )
        return;
    GT_Command( client, WE_UI_ACTION_COMMAND, "" + token.id, 1 );
}

void test_admin_ui_back_navigation_and_player_labels()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000010000", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "^1Kalle", "76561198000010001", TEAM_BETA );
    target.clanName = "kandru";
    WE_Fake_AddClient( 2, "Bob", "76561198000010002", TEAM_ALPHA );
    for ( int i = 3; i < 8; i++ )
        WE_Fake_AddClient( i, "P" + i, "7656119800001000" + i, TEAM_ALPHA );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    WE_Test_Assert( "admin session exists", @session != null );
    String root = WE_Fake_LastCommand();
    WE_Test_Contains( "root lists players", root, "\"Players\"" );
    WE_Test_Contains( "root lists bans", root, "\"Banned players\"" );
    WE_Test_Contains( "root lists admins", root, "\"Admins\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "players" ), "open players" );
    String players = WE_Fake_LastCommand();
    WE_Test_Contains( "players page title", players, "mecu \"Players 1/2\"" );
    WE_Test_Contains( "player ordinal and clan label", players, "\"#2 [kandru] Kalle\"" );
    WE_Test_Contains( "player no-clan label", players, "\"#3 Bob\"" );
    WE_Test_Contains( "players own label", players, "\"#1 Op\"" );
    WE_Test_NotContains( "no empty clan brackets", players, "\"[]\"" );
    WE_Test_Contains( "players has next page", players, "\"Next page\"" );
    WE_Test_Contains( "players has back", players, "\"Back\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "next" ), "next page" );
    String playersPage2 = WE_Fake_LastCommand();
    WE_Test_Contains( "second players page", playersPage2, "mecu \"Players 2/2\"" );
    WE_Test_Contains( "global ordinal continues", playersPage2, "\"#8 P7\"" );
    WE_Test_Contains( "second page has previous", playersPage2, "\"Previous page\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "players", "pick " ), "pick P7" );
    WE_Test_Contains( "player details opened", WE_Fake_LastCommand(), "mecu \"P7\"" );
    WE_Test_Contains( "player details has back", WE_Fake_LastCommand(), "\"Back\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "back" ), "back to players" );
    WE_Test_Contains( "player back restores page", WE_Fake_LastCommand(), "mecu \"Players 2/2\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "prev" ), "previous page" );
    WE_Test_Contains( "back on first players page", WE_Fake_LastCommand(), "mecu \"Players 1/2\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindPickBySteam( session, "76561198000010001" ),
        "pick target" );
    WE_Test_Contains( "target details show clan label", WE_Fake_LastCommand(), "mecu \"[kandru] Kalle\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "giveMenu" ), "open weapons" );
    WE_Test_Contains( "weapon submenu has back", WE_Fake_LastCommand(), "\"Back\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "giveweapon", "back" ), "back to player" );
    WE_Test_Contains( "nested back returns to player", WE_Fake_LastCommand(), "mecu \"[kandru] Kalle\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "back" ), "back to first page" );
    WE_Test_Contains( "nested back preserves origin page", WE_Fake_LastCommand(), "mecu \"Players 1/2\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "back" ), "back to root" );
    WE_Test_Contains( "players back returns to root", WE_Fake_LastCommand(), "mecu \"Admin\"" );
}

void test_admin_ui_bans_active_sorted_format_and_confirm()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000010100", TEAM_ALPHA );
    op.isOperator = true;
    String opid = "76561198000010100";
    String newest = "76561198000010101";
    String older = "76561198000010102";

    String data = "";
    data += "ban_" + newest + "=1709164800~Kalle~kandru~Op~" + opid + "~cheat\n";
    data += "ban_" + older + "=1700000000~Bob~~Op~" + opid + "~cheat\n";
    for ( int i = 3; i <= 8; i++ )
    {
        String id = "7656119800001010" + i;
        data += "ban_" + id + "=" + ( 1690000000 + i * 100 )
            + "~P" + i + "~~Op~" + opid + "~cheat\n";
    }
    data += "ban_notasteamid=999~Bad~~Op~" + opid + "~cheat\n";
    WE_Fake_FSSeed( WE_BanListPath(), data );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "bans" ), "open bans" );
    String bans = WE_Fake_LastCommand();
    WE_Test_Contains( "ban page count uses active count", bans, "mecu \"Bans 1/2\"" );
    WE_Test_NotContains( "ban page count not array size", bans, "Bans 1/32" );
    String newestLabel = WE_FormatUnixDate( 1709164800 ) + " - [kandru] Kalle";
    String olderLabel = WE_FormatUnixDate( 1700000000 ) + " - Bob";
    WE_Test_Contains( "newest ban formatted with clan", bans, "\"" + newestLabel + "\"" );
    WE_Test_Contains( "older ban formatted without clan", bans, "\"" + olderLabel + "\"" );
    WE_Test_NotContains( "bans never show empty clan", bans, "\"[]\"" );
    WE_Test_Assert( "newest ban sorts before older",
        WE_Test_FindText( bans, newestLabel ) < WE_Test_FindText( bans, olderLabel ) );
    WE_Test_Contains( "bans have next page", bans, "\"Next page\"" );
    WE_Test_Contains( "bans have back", bans, "\"Back\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "next" ), "ban page 2" );
    WE_Test_Contains( "second ban page", WE_Fake_LastCommand(), "mecu \"Bans 2/2\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "prev" ), "ban page 1" );
    WE_Test_Contains( "back to first ban page", WE_Fake_LastCommand(), "mecu \"Bans 1/2\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "unban " + newest ),
        "open unban confirm" );
    String confirm = WE_Fake_LastCommand();
    WE_Test_Contains( "unban title uses display", confirm, "mecu \"Unban [kandru] Kalle?\"" );
    WE_Test_Contains( "unban confirm button", confirm, "\"Confirm unban\"" );
    WE_Test_Contains( "unban cancel button", confirm, "\"Cancel\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmunban", "confirmunbanCancel" ),
        "cancel unban" );
    WE_Test_Contains( "cancel returns to bans", WE_Fake_LastCommand(), "mecu \"Bans 1/2\"" );
    WE_Test_Contains( "cancel leaves ban stored", WE_Fake_FSGet( WE_BanListPath() ), "ban_" + newest + "=" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "unban " + newest ),
        "reopen unban confirm" );
    WE_UI_Token@ confirmToken = @AdminUITest_FindByAction( session, "confirmunban", "confirm" );
    WE_Test_Assert( "confirm token exists", @confirmToken != null );
    String staleConfirmId = "";
    if ( @confirmToken != null )
        staleConfirmId = "" + confirmToken.id;
    AdminUITest_ClickToken( op, @confirmToken, "confirm unban" );
    WE_Test_Contains( "unban done message", WE_Fake_Messages(), WE_MSG_UNBAN_DONE );
    WE_Test_Contains( "unban refreshes count", WE_Fake_LastCommand(), "mecu \"Bans 1/1\"" );
    WE_Test_NotContains( "unban removed record", WE_Fake_FSGet( WE_BanListPath() ), "ban_" + newest + "=" );
    String nextNewestLabel = WE_FormatUnixDate( 1690000800 ) + " - P8";
    WE_Test_Contains( "next newest becomes first row", WE_Fake_LastCommand(), "\"" + nextNewestLabel + "\"" );

    WE_Fake_Advance( 500 );
    GT_Command( op, WE_UI_ACTION_COMMAND, staleConfirmId, 1 );
    WE_Test_Contains( "stale confirm reports gone", WE_Fake_Messages(), WE_MSG_UNBAN_GONE );
}

void test_admin_ui_admin_grant_persist_and_remove()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000010200", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "^1Kalle", "76561198000010201", TEAM_BETA );
    target.clanName = "kandru";
    String targetId = "76561198000010201";
    String configured = "76561198000010202";
    we_operators.string = configured;

    WE_Test_Assert( "target starts non-operator", !WE_IsOperator( target ) );
    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "admins" ), "open admins" );
    String admins = WE_Fake_LastCommand();
    WE_Test_Contains( "admins lists add action", admins, "\"Add local admin\"" );
    WE_Test_Contains( "admins lists configured operator", admins, "[Config] " + configured );
    WE_Test_Contains( "admins lists engine operator", admins, "[Engine] Op" );
    WE_Test_NotContains( "admins omits non-operator", admins, "Kalle" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "addadminMenu" ),
        "open add admin" );
    String addList = WE_Fake_LastCommand();
    WE_Test_Contains( "add admin list labels target", addList, "\"#1 [kandru] Kalle\"" );
    WE_Test_Contains( "add admin list has back", addList, "\"Back\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "addadmin", "addadmin " ),
        "select candidate" );
    WE_Test_Contains( "add admin confirm title", WE_Fake_LastCommand(),
        "mecu \"Add local admin [kandru] Kalle?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "addadminCancel" ),
        "cancel add admin" );
    WE_Test_Contains( "add admin cancel returns list", WE_Fake_LastCommand(), "mecu \"Add local admin 1/1\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "addadmin", "addadmin " ),
        "reselect candidate" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "confirm" ),
        "confirm add admin" );
    WE_Test_Contains( "grant message", WE_Fake_Messages(), WE_MSG_ADMIN_GRANTED );
    WE_Test_Contains( "stored admin record", WE_Fake_FSGet( WE_OperatorsLocalPath() ), "admin_" + targetId + "=" );
    WE_Test_Assert( "target becomes managed admin", WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "target becomes operator", WE_IsOperator( target ) );
    WE_Test_Assert( "target applies operator flag", target.isOperator );
    String grantedScreen = WE_Fake_LastCommand();
    WE_Test_Contains( "admins screen shows menu label", grantedScreen, "[Local] [kandru] Kalle" );

    WE_Operators_Reload();
    WE_Test_Assert( "managed admin survives reload", WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "target remains operator after reload", WE_IsOperator( target ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "admin l " + targetId ),
        "open remove admin" );
    WE_Test_Contains( "remove admin confirm title", WE_Fake_LastCommand(),
        "mecu \"Remove local admin [kandru] Kalle?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "removeadminCancel" ),
        "cancel remove admin" );
    WE_Test_Contains( "remove admin cancel returns list", WE_Fake_LastCommand(), "mecu \"Admins 1/1\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "admin l " + targetId ),
        "reopen remove admin" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "confirm" ),
        "confirm remove admin" );
    WE_Test_Contains( "remove message", WE_Fake_Messages(), WE_MSG_ADMIN_REMOVED );
    WE_Test_NotContains( "removed admin key gone", WE_Fake_FSGet( WE_OperatorsLocalPath() ), "admin_" + targetId + "=" );
    WE_Test_Assert( "target no longer managed", !WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "target no longer operator", !WE_IsOperator( target ) );
    WE_Test_Assert( "target operator flag revoked", !target.isOperator );
}

void test_admin_ui_settings_reflect_all_and_edit_runtime()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000010400", TEAM_ALPHA );
    op.isOperator = true;
    we_clan_tag.string = "^1Kandru";

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    String root = WE_Fake_LastCommand();
    WE_Test_Contains( "root lists settings", root, "\"Settings\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "settings" ), "open settings" );
    String settings = WE_Fake_LastCommand();
    WE_Test_Contains( "settings page title", settings, "mecu \"Settings 1/5\"" );
    WE_Test_Contains( "settings shows master switch", settings, "\"Framework enabled: On\"" );
    WE_Test_Contains( "settings shows debug", settings, "\"Debug prints: Off\"" );
    WE_Test_Contains( "settings shows page size", settings, "\"Page size: 10\"" );
    WE_Test_Contains( "settings shows ban list", settings, "\"Ban list: On\"" );
    WE_Test_Contains( "settings has next page", settings, "\"Next page\"" );
    WE_Test_Contains( "settings has back", settings, "\"Back\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 3" ),
        "open ban list setting" );
    WE_Test_Contains( "setting detail shows value", WE_Fake_LastCommand(), "mecu \"Ban list: On\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "toggleSetting" ),
        "toggle ban list" );
    WE_Test_EqualInt( "toggle updates cvar", we_feature_banlist.integer, 0 );
    WE_Test_Contains( "toggle reports session update", WE_Fake_Messages(), WE_MSG_SETTING_UPDATED );
    WE_Test_Contains( "detail reflects off", WE_Fake_LastCommand(), "mecu \"Ban list: Off\"" );
    WE_Test_Contains( "detail offers turn on", WE_Fake_LastCommand(), "\"Turn on\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "back" ),
        "back from ban list setting" );
    WE_Test_Contains( "settings list reflects off", WE_Fake_LastCommand(), "\"Ban list: Off\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 2" ),
        "open page size setting" );
    WE_Test_Contains( "numeric detail shows value", WE_Fake_LastCommand(), "mecu \"Page size: 10\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "decSetting" ),
        "decrease page size" );
    WE_Test_EqualInt( "decrease updates numeric cvar", we_pagination_page_size.integer, 9 );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "incSetting" ),
        "increase page size" );
    WE_Test_EqualInt( "increase updates numeric cvar", we_pagination_page_size.integer, 10 );
    we_pagination_page_size.integer = 1;
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "decSetting" ),
        "decrease page size at minimum" );
    WE_Test_EqualInt( "numeric setting clamps minimum", we_pagination_page_size.integer, 1 );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "back" ),
        "back from numeric setting" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "next" ),
        "settings page 2" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "next" ),
        "settings page 3" );
    WE_Test_Contains( "settings page 3 title", WE_Fake_LastCommand(), "mecu \"Settings 3/5\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 18" ),
        "open clan tag setting" );
    WE_Test_Contains( "text detail shows cleaned value", WE_Fake_LastCommand(),
        "mecu \"Operator clan tag: Kandru\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "clearSetting" ),
        "clear clan tag" );
    WE_Test_EqualString( "clear updates text cvar", we_clan_tag.string, "" );
    WE_Test_Contains( "text detail shows empty", WE_Fake_LastCommand(),
        "mecu \"Operator clan tag: (empty)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "back" ),
        "back from text setting" );
    WE_Test_Contains( "detail back preserves settings page", WE_Fake_LastCommand(),
        "mecu \"Settings 3/5\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "back" ),
        "back from settings" );
    WE_Test_NotContains( "disabled ban list hidden on root", WE_Fake_LastCommand(), "Banned players" );
}

void test_admin_ui_admin_readonly_self_guard_and_storage_failures()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000010300", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Kalle", "76561198000010301", TEAM_BETA );
    String opid = "76561198000010300";
    String targetId = "76561198000010301";
    String configured = "76561198000010302";
    we_operators.string = configured;
    WE_Fake_FSSeed( WE_OperatorsLocalPath(), "admin_" + opid + "=Op~~1700000000\n" );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "admins" ), "open admins" );
    String admins = WE_Fake_LastCommand();
    WE_Test_Contains( "seeded managed self shown", admins, "[Local] Op" );
    WE_Test_Contains( "configured admin shown", admins, "[Config] " + configured );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "admin c " + configured ),
        "inspect configured admin" );
    WE_Test_Contains( "configured admin is read-only", WE_Fake_LastCommand(),
        "mecu \"Config admin: " + configured + "\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admininfo", "back" ),
        "back from admin info" );
    WE_Test_Contains( "admin info back returns to admins", WE_Fake_LastCommand(), "mecu \"Admins 1/1\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "admin l " + opid ),
        "open self removal" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "confirm" ),
        "confirm self removal" );
    WE_Test_Contains( "self admin removal refused", WE_Fake_Messages(), WE_MSG_NO_SELF );
    WE_Test_Contains( "self admin record retained", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + opid + "=" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "addadminMenu" ),
        "open add admin for failure" );
    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "addadmin", "addadmin " ),
        "select target for failure" );
    WE_Fake_FSFailWritesFor( WE_OperatorsLocalPath() );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "confirm" ),
        "confirm failing add" );
    WE_Test_Contains( "add failure reports storage", WE_Fake_Messages(), WE_MSG_STORAGE_FAILED );
    WE_Test_Assert( "failed add leaves target non-operator", !WE_IsOperator( target ) );
    WE_Test_NotContains( "failed add leaves no key", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + targetId + "=" );
    WE_Fake_FSClearFailures();

    WE_Fake_FSSeed( WE_OperatorsLocalPath(),
        "admin_" + opid + "=Op~~1700000000\nadmin_" + targetId + "=Kalle~~1700000001\n" );
    WE_Operators_Reload();
    WE_Operators_RefreshAllClients();
    WE_Test_Assert( "seeded target becomes operator", WE_IsOperator( target ) );
    WE_Test_Assert( "seeded target flag applied", target.isOperator );

    WE_Fake_FSFailWritesFor( WE_OperatorsLocalPath() );
    WE_Test_Assert( "failing remove returns false", !WE_Operators_RemoveManaged( targetId ) );
    WE_Test_Assert( "failed remove retains managed record", WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "failed remove retains operator flag", target.isOperator );
    WE_Test_Contains( "failed remove file unchanged", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + targetId + "=" );
    WE_Fake_FSClearFailures();
}

void test_admin_grants_global_and_local_scopes()
{
    GT_InitGametype();
    Client @owner = WE_Fake_AddClient( 0, "Owner", "76561198000020001", TEAM_ALPHA );
    owner.isOperator = true;
    Client @local = WE_Fake_AddClient( 1, "Local", "76561198000020002", TEAM_ALPHA );
    String localId = WE_SteamId( local );
    WE_Fake_FSSeed( WE_OperatorsLocalPath(), "admin_" + localId + "=Local~~1700000000\n" );
    WE_Operators_Reload();
    WE_Operators_RefreshClient( local );
    WE_Test_Assert( "owner can manage global grants", WE_Operators_CanManageGlobal( owner ) );
    WE_Test_Assert( "locally granted admin cannot manage global grants",
        !WE_Operators_CanManageGlobal( local ) );

    String both = "76561198000020003";
    WE_Fake_FSSeed( WE_OperatorsGlobalPath(), "admin_" + both + "=Both~~1700000000\n" );
    WE_Fake_FSSeed( WE_OperatorsLocalPath(), "admin_" + both + "=Both~~1700000001\n" );
    WE_Operators_Reload();
    WE_Test_Assert( "global grant loaded", WE_Operators_IsGlobalManaged( both ) );
    WE_Test_Assert( "local grant loaded separately", WE_Operators_FindManagedScoped( both, false ) >= 0 );
    WE_Test_Assert( "remove local grant", WE_Operators_RemoveManagedScoped( both, false ) );
    WE_Test_Assert( "local grant gone", WE_Operators_FindManagedScoped( both, false ) < 0 );
    WE_Test_Assert( "global grant remains", WE_Operators_IsGlobalManaged( both ) );
    WE_Test_Assert( "removed global grant", WE_Operators_RemoveManagedScoped( both, true ) );
    WE_Test_Assert( "no grant remains", !WE_Operators_IsManaged( both ) );

    we_operators.string = "76561198000020004";
    WE_Test_Assert( "config grant cannot be added as managed",
        WE_Operators_AddManagedScoped( "76561198000020004", "Cfg", "", false ) == WE_OPERATORS_ADD_EXISTS );
    we_operators.string = "";
}
