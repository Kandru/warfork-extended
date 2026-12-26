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

WE_UI_Token@ AdminUITest_FindByPrefixContaining( WE_UI_Session @session, const String &in node,
    const String &in prefix, const String &in part )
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
        if ( !WE_ContainsIgnoreCase( token.action, part ) )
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
    WE_Test_Contains( "players page title", players, "mecu \"Players (8 entries, page 1/2)\"" );
    WE_Test_Contains( "player ordinal and clan label", players, "\"#2 [kandru] Kalle\"" );
    WE_Test_Contains( "player no-clan label", players, "\"#3 Bob\"" );
    WE_Test_Contains( "players own label", players, "\"#1 Op\"" );
    WE_Test_NotContains( "no empty clan brackets", players, "\"[]\"" );
    WE_Test_Contains( "players has next page", players, "\"Next page\"" );
    WE_Test_Contains( "players has back", players, "\"Back\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "next" ), "next page" );
    String playersPage2 = WE_Fake_LastCommand();
    WE_Test_Contains( "second players page", playersPage2, "mecu \"Players (8 entries, page 2/2)\"" );
    WE_Test_Contains( "global ordinal continues", playersPage2, "\"#8 P7\"" );
    WE_Test_Contains( "second page has previous", playersPage2, "\"Previous page\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "players", "pick " ), "pick P7" );
    WE_Test_Contains( "player details opened", WE_Fake_LastCommand(), "mecu \"P7\"" );
    WE_Test_Contains( "player details has back", WE_Fake_LastCommand(), "\"Back\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "back" ), "back to players" );
    WE_Test_Contains( "player back restores page", WE_Fake_LastCommand(), "mecu \"Players (8 entries, page 2/2)\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "prev" ), "previous page" );
    WE_Test_Contains( "back on first players page", WE_Fake_LastCommand(), "mecu \"Players (8 entries, page 1/2)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindPickBySteam( session, "76561198000010001" ),
        "pick target" );
    WE_Test_Contains( "target details show clan label", WE_Fake_LastCommand(), "mecu \"[kandru] Kalle\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "giveMenu" ), "open weapons" );
    WE_Test_Contains( "weapon submenu has back", WE_Fake_LastCommand(), "\"Back\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "giveweapon", "back" ), "back to player" );
    WE_Test_Contains( "nested back returns to player", WE_Fake_LastCommand(), "mecu \"[kandru] Kalle\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "back" ), "back to first page" );
    WE_Test_Contains( "nested back preserves origin page", WE_Fake_LastCommand(), "mecu \"Players (8 entries, page 1/2)\"" );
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
    WE_Test_Contains( "ban page count uses active count", bans, "mecu \"Bans (8 entries, page 1/2)\"" );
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
    WE_Test_Contains( "second ban page", WE_Fake_LastCommand(), "mecu \"Bans (8 entries, page 2/2)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "prev" ), "ban page 1" );
    WE_Test_Contains( "back to first ban page", WE_Fake_LastCommand(), "mecu \"Bans (8 entries, page 1/2)\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "unban " + newest ),
        "open unban confirm" );
    String confirm = WE_Fake_LastCommand();
    WE_Test_Contains( "unban title uses display", confirm, "mecu \"Unban [kandru] Kalle?\"" );
    WE_Test_Contains( "unban confirm button", confirm, "\"Confirm unban\"" );
    WE_Test_Contains( "unban cancel button", confirm, "\"Cancel\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmunban", "confirmunbanCancel" ),
        "cancel unban" );
    WE_Test_Contains( "cancel returns to bans", WE_Fake_LastCommand(), "mecu \"Bans (8 entries, page 1/2)\"" );
    WE_Test_Contains( "cancel leaves ban stored", WE_Fake_FSGet( WE_BanListPath() ), "ban_" + newest + "=" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bans", "unban " + newest ),
        "reopen unban confirm" );
    WE_UI_Token@ confirmToken = @AdminUITest_FindByAction( session, "confirmunban", "confirm" );
    WE_Test_Assert( "confirm token exists", @confirmToken != null );
    String staleConfirmId = "";
    if ( @confirmToken != null )
        staleConfirmId = "" + confirmToken.id;
    AdminUITest_ClickToken( op, @confirmToken, "confirm unban" );
    WE_Test_Contains( "unban done message", WE_Fake_Messages(), WE_T( WE_I18N_UNBAN_DONE ) );
    WE_Test_Contains( "unban refreshes count", WE_Fake_LastCommand(), "mecu \"Bans (7 entries)\"" );
    WE_Test_NotContains( "unban removed record", WE_Fake_FSGet( WE_BanListPath() ), "ban_" + newest + "=" );
    String nextNewestLabel = WE_FormatUnixDate( 1690000800 ) + " - P8";
    WE_Test_Contains( "next newest becomes first row", WE_Fake_LastCommand(), "\"" + nextNewestLabel + "\"" );

    WE_Fake_Advance( 500 );
    GT_Command( op, WE_UI_ACTION_COMMAND, staleConfirmId, 1 );
    WE_Test_Contains( "stale confirm reports gone", WE_Fake_Messages(), WE_T( WE_I18N_UNBAN_GONE ) );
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
    we_owners.string = configured;

    WE_Test_Assert( "target starts non-operator", !WE_IsOperator( target ) );
    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "admins" ), "open admins" );
    String admins = WE_Fake_LastCommand();
    WE_Test_Contains( "admins has owner entry", admins, "\"Owner\"" );
    WE_Test_Contains( "admins has manage entry", admins, "\"Manage admins\"" );
    WE_Test_NotContains( "admins hides old add local", admins, "Add local admin" );
    WE_Test_NotContains( "admins hides old add global", admins, "Add global admin" );
    WE_Test_NotContains( "admins list moved out of top screen", admins, "[Owner] Op" );
    WE_Test_NotContains( "admins omits non-operator", admins, "Kalle" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "owners" ),
        "open owners" );
    String owners = WE_Fake_LastCommand();
    WE_Test_Contains( "owners page title", owners, "mecu \"Owner (2 entries)\"" );
    WE_Test_Contains( "owners lists owner label", owners, "\"[Owner] Op\"" );
    WE_Test_Contains( "owners lists cvar owner", owners, "\"[Owner] " + configured + "\"" );
    WE_Test_NotContains( "owners never use engine label", owners, "[Engine]" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "owners", "ownerRefresh" ),
        "click owner row" );
    WE_Test_Contains( "owner row redraws owners page", WE_Fake_LastCommand(),
        "mecu \"Owner (2 entries)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "owners", "back" ),
        "back from owners" );
    WE_Test_Contains( "owners back returns admins", WE_Fake_LastCommand(), "mecu \"Admins\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "manageadmins" ),
        "open manage admins" );
    String manage = WE_Fake_LastCommand();
    WE_Test_Contains( "manage admins title", manage, "mecu \"Manage admins (2 entries)\"" );
    WE_Test_Contains( "manage admins has add action", manage, "\"Add admin\"" );
    WE_Test_Contains( "manage admins lists configured operator", manage, "[Owner] " + configured );
    WE_Test_Contains( "manage admins lists owner operator", manage, "[Owner] Op" );
    WE_Test_NotContains( "manage admins omits non-operator", manage, "Kalle" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefix( session, "manageadmins", "addadminMenu " ),
        "open add admin" );
    String addList = WE_Fake_LastCommand();
    WE_Test_Contains( "add admin list title", addList, "mecu \"Add admin (2 entries)\"" );
    WE_Test_Contains( "add admin list includes owner", addList, "\"#1 Op\"" );
    WE_Test_Contains( "add admin list labels target", addList, "\"#2 [kandru] Kalle\"" );
    WE_Test_Contains( "add admin list has back", addList, "\"Back\"" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefixContaining( session, "addadmin", "addadmin ", targetId ),
        "select candidate" );
    String scope = WE_Fake_LastCommand();
    WE_Test_Contains( "add admin scope title", scope, "mecu \"Add admin [kandru] Kalle\"" );
    WE_Test_Contains( "add admin scope offers local", scope, "\"Local admin\"" );
    WE_Test_Contains( "add admin scope offers global", scope, "\"Global admin\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "addscope", "addscope l" ),
        "choose local scope" );
    WE_Test_Contains( "add admin confirm title", WE_Fake_LastCommand(),
        "mecu \"Add local admin [kandru] Kalle?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "addadminCancel" ),
        "cancel add admin" );
    WE_Test_Contains( "add admin cancel returns candidate list", WE_Fake_LastCommand(),
        "mecu \"Add admin (2 entries)\"" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefixContaining( session, "addadmin", "addadmin ", targetId ),
        "reselect candidate" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "addscope", "addscope l" ),
        "reselect local scope" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "confirm" ),
        "confirm add admin" );
    WE_Test_Contains( "grant message", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_GRANTED ) );
    WE_Test_Contains( "stored admin record", WE_Fake_FSGet( WE_OperatorsLocalPath() ), "admin_" + targetId + "=" );
    WE_Test_Assert( "target becomes managed admin", WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "target becomes operator", WE_IsOperator( target ) );
    WE_Test_Assert( "target applies operator flag", target.isOperator );
    String grantedScreen = WE_Fake_LastCommand();
    WE_Test_Contains( "grant returns manage admins", grantedScreen, "mecu \"Manage admins (3 entries)\"" );
    WE_Test_Contains( "manage screen shows local label", grantedScreen, "[local] [kandru] Kalle" );

    WE_Operators_Reload();
    WE_Test_Assert( "managed admin survives reload", WE_Operators_IsManaged( targetId ) );
    WE_Test_Assert( "target remains operator after reload", WE_IsOperator( target ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "manageadmins", "admin l " + targetId ),
        "open remove admin" );
    WE_Test_Contains( "remove admin confirm title", WE_Fake_LastCommand(),
        "mecu \"Remove local admin [kandru] Kalle?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "removeadminCancel" ),
        "cancel remove admin" );
    WE_Test_Contains( "remove admin cancel returns manage list", WE_Fake_LastCommand(),
        "mecu \"Manage admins (3 entries)\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "manageadmins", "admin l " + targetId ),
        "reopen remove admin" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "confirm" ),
        "confirm remove admin" );
    WE_Test_Contains( "remove message", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_REMOVED ) );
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
    WE_Test_Contains( "settings page title", settings, "mecu \"Settings (30 entries, page 1/5)\"" );
    WE_Test_Contains( "settings shows master switch", settings, "\"Framework enabled: On\"" );
    WE_Test_Contains( "settings shows debug", settings, "\"Debug prints: Off\"" );
    WE_Test_Contains( "settings shows page size", settings, "\"Page size: 10\"" );
    WE_Test_Contains( "settings shows ban list", settings, "\"Ban list: On\"" );
    WE_Test_Contains( "settings has next page", settings, "\"Next page\"" );
    WE_Test_Contains( "settings has back", settings, "\"Back\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 4" ),
        "open ban list setting" );
    WE_Test_Contains( "setting detail shows value", WE_Fake_LastCommand(), "mecu \"Ban list: On\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "toggleSetting" ),
        "toggle ban list" );
    WE_Test_EqualInt( "toggle updates cvar", we_feature_banlist.integer, 0 );
    WE_Test_Contains( "toggle reports session update", WE_Fake_Messages(), WE_T( WE_I18N_SETTING_UPDATED ) );
    WE_Test_Contains( "detail reflects off", WE_Fake_LastCommand(), "mecu \"Ban list: Off\"" );
    WE_Test_Contains( "detail offers turn on", WE_Fake_LastCommand(), "\"Turn on\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "setting", "back" ),
        "back from ban list setting" );
    WE_Test_Contains( "settings list reflects off", WE_Fake_LastCommand(), "\"Ban list: Off\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 3" ),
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
    WE_Test_Contains( "settings page 3 title", WE_Fake_LastCommand(), "mecu \"Settings (30 entries, page 3/5)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "settings", "setting 19" ),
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
        "mecu \"Settings (30 entries, page 3/5)\"" );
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
    we_owners.string = configured;
    WE_Fake_FSSeed( WE_OperatorsLocalPath(), "admin_" + opid + "=Op~~1700000000\n" );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "admins" ), "open admins" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "manageadmins" ),
        "open manage admins" );
    String admins = WE_Fake_LastCommand();
    WE_Test_Contains( "seeded managed self shown", admins, "[local] Op" );
    WE_Test_Contains( "configured admin shown", admins, "[Owner] " + configured );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "manageadmins", "admin o " + configured ),
        "inspect configured admin" );
    WE_Test_Contains( "configured admin is read-only", WE_Fake_LastCommand(),
        "mecu \"Owner: " + configured + "\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admininfo", "back" ),
        "back from admin info" );
    WE_Test_Contains( "admin info back returns to manage admins", WE_Fake_LastCommand(),
        "mecu \"Manage admins (2 entries)\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "manageadmins", "admin l " + opid ),
        "open self removal" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmremoveadmin", "confirm" ),
        "confirm self removal" );
    WE_Test_Contains( "self admin removal refused", WE_Fake_Messages(), WE_T( WE_I18N_NO_SELF ) );
    WE_Test_Contains( "self admin record retained", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + opid + "=" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefix( session, "manageadmins", "addadminMenu " ),
        "open add admin for failure" );
    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefixContaining( session, "addadmin", "addadmin ", targetId ),
        "select target for failure" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "addscope", "addscope l" ),
        "select local scope for failure" );
    WE_Fake_FSFailWritesFor( WE_OperatorsLocalPath() );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmaddadmin", "confirm" ),
        "confirm failing add" );
    WE_Test_Contains( "add failure reports storage", WE_Fake_Messages(), WE_T( WE_I18N_STORAGE_FAILED ) );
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

void test_admin_ui_manage_admins_owner_global_and_local_scope()
{
    GT_InitGametype();
    Client @owner = WE_Fake_AddClient( 0, "Owner", "76561198000030000", TEAM_ALPHA );
    owner.isOperator = true;
    Client @owner2 = WE_Fake_AddClient( 1, "Owner2", "76561198000030001", TEAM_ALPHA );
    owner2.isOperator = true;
    Client @targetGlobal = WE_Fake_AddClient( 2, "^2GlobalGuy", "76561198000030002", TEAM_BETA );
    targetGlobal.clanName = "red";
    Client @targetLocal = WE_Fake_AddClient( 3, "LocalGuy", "76561198000030003", TEAM_BETA );
    Client @configClient = WE_Fake_AddClient( 4, "Cfg", "76561198000030004", TEAM_ALPHA );
    Client @localAdmin = WE_Fake_AddClient( 5, "LocalAdmin", "76561198000030005", TEAM_ALPHA );
    String ownerId = WE_SteamId( owner );
    String globalId = WE_SteamId( targetGlobal );
    String localId = WE_SteamId( targetLocal );
    String configId = WE_SteamId( configClient );
    String localAdminId = WE_SteamId( localAdmin );
    we_owners.string = configId;
    WE_Fake_FSSeed( WE_OperatorsLocalPath(),
        "admin_" + localAdminId + "=LocalAdmin~~1700000000\n" );
    WE_Operators_Reload();
    WE_Operators_RefreshAllClients();

    GT_Command( owner, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( owner, false );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "root", "admins" ),
        "open admins for owner flow" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "admins", "owners" ),
        "open owners page" );
    String owners = WE_Fake_LastCommand();
    WE_Test_Contains( "owners page lists first owner", owners, "\"[Owner] Owner\"" );
    WE_Test_Contains( "owners page lists second owner", owners, "\"[Owner] Owner2\"" );
    WE_Test_Contains( "owners page lists configured owner", owners, "[Owner] Cfg" );
    WE_Test_NotContains( "owners page excludes managed operator", owners, "[Owner] LocalAdmin" );

    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "owners", "back" ),
        "back to admins" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "admins", "manageadmins" ),
        "open manage admins for owner flow" );
    String manage = WE_Fake_LastCommand();
    WE_Test_Contains( "manage admins title owner flow", manage, "mecu \"Manage admins (4 entries)\"" );
    WE_Test_Contains( "manage admins local label", manage, "[local] LocalAdmin" );
    WE_Test_Contains( "manage admins owner label", manage, "[Owner] Cfg" );
    WE_Test_Contains( "manage admins owner label", manage, "[Owner] Owner" );
    WE_Test_NotContains( "manage admins no engine label", manage, "[Engine]" );

    AdminUITest_ClickToken( owner,
        AdminUITest_FindByPrefix( session, "manageadmins", "addadminMenu " ),
        "open add admin list owner flow" );
    String addList = WE_Fake_LastCommand();
    WE_Test_Contains( "add list shows first owner", addList, "\"#1 Owner\"" );
    WE_Test_Contains( "add list shows second owner", addList, "\"#2 Owner2\"" );
    WE_Test_Contains( "add list shows target with clan", addList, "\"#3 [red] GlobalGuy\"" );
    WE_Test_Contains( "add list shows configured client", addList, "\"#5 Cfg\"" );
    WE_Test_Contains( "add list shows managed client", addList, "\"#6 LocalAdmin\"" );

    AdminUITest_ClickToken( owner,
        AdminUITest_FindByPrefixContaining( session, "addadmin", "addadmin ", globalId ),
        "select global candidate" );
    String scope = WE_Fake_LastCommand();
    WE_Test_Contains( "global scope title", scope, "mecu \"Add admin [red] GlobalGuy\"" );
    WE_Test_Contains( "global scope offers local", scope, "\"Local admin\"" );
    WE_Test_Contains( "global scope offers global", scope, "\"Global admin\"" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "addscope", "addscope g" ),
        "choose global scope" );
    WE_Test_Contains( "global confirm title", WE_Fake_LastCommand(),
        "mecu \"Add global admin [red] GlobalGuy?\"" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "confirmaddadmin", "confirm" ),
        "confirm global grant" );
    WE_Test_Contains( "global grant message", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_GRANTED ) );
    WE_Test_Contains( "global grant stored globally", WE_Fake_FSGet( WE_OperatorsGlobalPath() ),
        "admin_" + globalId + "=" );
    WE_Test_NotContains( "global grant not stored locally", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + globalId + "=" );
    WE_Test_Contains( "manage admins shows global label", WE_Fake_LastCommand(),
        "[global] [red] GlobalGuy" );

    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "manageadmins", "admin o " + ownerId ),
        "inspect owner admin" );
    WE_Test_Contains( "owner info title", WE_Fake_LastCommand(), "mecu \"Owner: Owner\"" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "admininfo", "back" ),
        "back from owner info" );
    WE_Test_Contains( "owner info back returns manage admins", WE_Fake_LastCommand(),
        "mecu \"Manage admins (5 entries)\"" );

    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "manageadmins", "admin g " + globalId ),
        "open global removal" );
    WE_Test_Contains( "global remove confirm title", WE_Fake_LastCommand(),
        "mecu \"Remove global admin [red] GlobalGuy?\"" );
    AdminUITest_ClickToken( owner, AdminUITest_FindByAction( session, "confirmremoveadmin", "removeadminCancel" ),
        "cancel global removal" );
    WE_Test_Contains( "global cancel retains record", WE_Fake_FSGet( WE_OperatorsGlobalPath() ),
        "admin_" + globalId + "=" );

    WE_Test_Assert( "local admin cannot manage global grants",
        !WE_Operators_CanManageGlobal( localAdmin ) );
    GT_Command( localAdmin, "we_admin", "", 0 );
    WE_UI_Session@ localSession = @WE_UI_SessionGet( localAdmin, false );
    AdminUITest_ClickToken( localAdmin, AdminUITest_FindByAction( localSession, "root", "admins" ),
        "open admins as local admin" );
    AdminUITest_ClickToken( localAdmin, AdminUITest_FindByAction( localSession, "admins", "manageadmins" ),
        "open manage admins as local admin" );
    AdminUITest_ClickToken( localAdmin,
        AdminUITest_FindByPrefix( localSession, "manageadmins", "addadminMenu " ),
        "open add admin as local admin" );
    AdminUITest_ClickToken( localAdmin,
        AdminUITest_FindByPrefixContaining( localSession, "addadmin", "addadmin ", localId ),
        "select local candidate" );
    String localScope = WE_Fake_LastCommand();
    WE_Test_Contains( "local scope offers local", localScope, "\"Local admin\"" );
    WE_Test_NotContains( "local scope hides global", localScope, "Global admin" );
    AdminUITest_ClickToken( localAdmin,
        AdminUITest_FindByAction( localSession, "addscope", "addscope l" ),
        "choose local scope as local admin" );
    WE_Test_Contains( "local confirm title", WE_Fake_LastCommand(),
        "mecu \"Add local admin LocalGuy?\"" );
    AdminUITest_ClickToken( localAdmin,
        AdminUITest_FindByAction( localSession, "confirmaddadmin", "confirm" ),
        "confirm local grant" );
    WE_Test_Contains( "local grant message", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_GRANTED ) );
    WE_Test_Contains( "local grant stored locally", WE_Fake_FSGet( WE_OperatorsLocalPath() ),
        "admin_" + localId + "=" );
    WE_Test_Contains( "manage admins shows local target label", WE_Fake_LastCommand(),
        "[local] LocalGuy" );
}

void test_admin_ui_manage_admins_pagination_preserves_origin()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Owner", "76561198000032000", TEAM_ALPHA );
    op.isOperator = true;
    String data = "";
    for ( int i = 1; i <= 8; i++ )
    {
        String id = "7656119800003100" + i;
        data += "admin_" + id + "=Admin" + i + "~~1700000000\n";
    }
    WE_Fake_FSSeed( WE_OperatorsLocalPath(), data );
    WE_Operators_Reload();

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "admins" ),
        "open admins for paging" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admins", "manageadmins" ),
        "open manage admins for paging" );
    WE_Test_Contains( "manage admins full page count", WE_Fake_LastCommand(),
        "mecu \"Manage admins (9 entries, page 1/2)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "manageadmins", "next" ),
        "next manage admins page" );
    WE_Test_Contains( "manage admins second page", WE_Fake_LastCommand(),
        "mecu \"Manage admins (9 entries, page 2/2)\"" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByPrefix( session, "manageadmins", "addadminMenu " ),
        "open add admin from page two" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "addadmin", "back" ),
        "back from add admin" );
    WE_Test_Contains( "add admin back preserves manage page", WE_Fake_LastCommand(),
        "mecu \"Manage admins (9 entries, page 2/2)\"" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByAction( session, "manageadmins", "admin o 76561198000032000" ),
        "inspect owner from page two" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "admininfo", "back" ),
        "back from owner info page two" );
    WE_Test_Contains( "owner info back preserves manage page", WE_Fake_LastCommand(),
        "mecu \"Manage admins (9 entries, page 2/2)\"" );

    AdminUITest_ClickToken( op,
        AdminUITest_FindByAction( session, "manageadmins", "admin l 76561198000031008" ),
        "open removal from page two" );
    AdminUITest_ClickToken( op,
        AdminUITest_FindByAction( session, "confirmremoveadmin", "removeadminCancel" ),
        "cancel removal from page two" );
    WE_Test_Contains( "removal cancel preserves manage page", WE_Fake_LastCommand(),
        "mecu \"Manage admins (9 entries, page 2/2)\"" );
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

    we_owners.string = "76561198000020004";
    WE_Test_Assert( "config grant cannot be added as managed",
        WE_Operators_AddManagedScoped( "76561198000020004", "Cfg", "", false ) == WE_OPERATORS_ADD_EXISTS );
    we_owners.string = "";
}

void test_admin_ui_bots_controls_and_pickers()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000021000", TEAM_ALPHA );
    op.isOperator = true;
    Client @bot1 = WE_Fake_AddClient( 1, "Bot1", "", TEAM_ALPHA );
    bot1.bot = true;
    Client @bot2 = WE_Fake_AddClient( 2, "Bot2", "", TEAM_BETA );
    bot2.bot = true;
    weBotsNumBots.set( 2 );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    String root = WE_Fake_LastCommand();
    WE_Test_Contains( "root lists bots", root, "\"Bots\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "bots" ), "open bots" );
    String bots = WE_Fake_LastCommand();
    WE_Test_Contains( "bots title has active and requested", bots, "mecu \"Bots 2 active, 2 requested\"" );
    WE_Test_Contains( "bots lists add", bots, "\"Add bot\"" );
    WE_Test_Contains( "bots lists remove", bots, "\"Remove bot\"" );
    WE_Test_Contains( "bots lists respawn", bots, "\"Respawn Bots\"" );
    WE_Test_Contains( "bots lists difficulty", bots, "\"Difficulty: Medium\"" );
    WE_Test_Contains( "bots lists personality", bots, "\"Personality: Random\"" );
    WE_Test_Contains( "bots lists dummy", bots, "\"Dummy bots: Off\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "addbot" ), "add bot" );
    WE_Test_EqualInt( "add increases count", weBotsNumBots.integer, 3 );
    WE_Test_Contains( "add reports adding", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_ADDED ) );
    WE_Test_Contains( "add redraws new count", WE_Fake_LastCommand(), "Bots 2 active, 3 requested" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "removebot" ), "remove bot" );
    WE_Test_EqualInt( "remove decreases count", weBotsNumBots.integer, 2 );
    WE_Test_Contains( "remove reports removing", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_REMOVED ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "toggleDummy" ), "toggle dummy" );
    WE_Test_EqualInt( "dummy enabled", weBotsDummy.integer, 1 );
    WE_Test_Contains( "dummy row reflects state", WE_Fake_LastCommand(), "\"Dummy bots: On\"" );
    WE_Test_Contains( "dummy message", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_DUMMY_ON ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "toggleDummy" ), "toggle dummy off" );
    WE_Test_EqualInt( "dummy disabled", weBotsDummy.integer, 0 );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "skillMenu" ), "open difficulty" );
    String skill = WE_Fake_LastCommand();
    WE_Test_Contains( "difficulty menu title", skill, "mecu \"Bot difficulty\"" );
    WE_Test_Contains( "difficulty marks current", skill, "\"Medium (current)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botskill", "botskill 2" ), "set hard" );
    WE_Test_EqualInt( "difficulty cvar updated", weBotsSkill.integer, 2 );
    WE_Test_Contains( "difficulty selection reflected", WE_Fake_LastCommand(), "\"Hard (current)\"" );
    WE_Test_Contains( "difficulty message", WE_StripColors( WE_Fake_Messages() ),
        WE_T( WE_I18N_BOTS_SKILL, "Hard" ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botskill", "back" ), "difficulty back" );
    WE_Test_Contains( "bots shows selected difficulty", WE_Fake_LastCommand(), "\"Difficulty: Hard\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "personalityMenu" ),
        "open personality" );
    String personality = WE_Fake_LastCommand();
    WE_Test_Contains( "personality page title", personality, "mecu \"Bot personality (14 entries, page 1/2)\"" );
    WE_Test_Contains( "personality marks random", personality, "\"Random (current)\"" );
    WE_Test_Contains( "personality first page includes JoeB", personality, "\"JoeB\"" );
    WE_Test_Contains( "personality first page pager", personality, "\"Next page\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "botpersonality 2" ),
        "select Rock" );
    WE_Test_EqualInt( "personality cvar updated", weBotsPersonality.integer, 1 );
    WE_Test_Contains( "personality selection reflected", WE_Fake_LastCommand(), "\"Rock (current)\"" );
    WE_Test_Contains( "personality message", WE_StripColors( WE_Fake_Messages() ),
        WE_T( WE_I18N_BOTS_PERSONALITY, "Rock" ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "next" ),
        "personality page 2" );
    WE_Test_Contains( "personality second page", WE_Fake_LastCommand(), "mecu \"Bot personality (14 entries, page 2/2)\"" );
    WE_Test_Contains( "personality last choice", WE_Fake_LastCommand(), "\"boom\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "botpersonality 13" ),
        "select boom" );
    WE_Test_EqualInt( "boom uses engine index 12", weBotsPersonality.integer, 12 );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "prev" ),
        "personality page 1 again" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "botpersonality 1" ),
        "select JoeB" );
    WE_Test_EqualInt( "JoeB uses wrapping value 13", weBotsPersonality.integer, 13 );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "botpersonality", "back" ),
        "personality back" );
    WE_Test_Contains( "bots shows selected personality", WE_Fake_LastCommand(), "\"Personality: JoeB\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "respawnMenu" ), "open respawn" );
    WE_Test_Contains( "respawn confirmation counts bots", WE_Fake_LastCommand(), "mecu \"Respawn 2 bots?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmrespawnbots", "respawnCancel" ),
        "cancel respawn" );
    WE_Test_Contains( "respawn cancel returns to bots", WE_Fake_LastCommand(), "mecu \"Bots 2 active, 2 requested\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "respawnMenu" ), "reopen respawn" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmrespawnbots", "confirm" ),
        "confirm respawn" );
    WE_Test_Contains( "respawn reports count", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_RESPAWN, "2" ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "back" ), "bots back" );
    WE_Test_Contains( "bots back returns to root", WE_Fake_LastCommand(), "mecu \"Admin\"" );
}

void test_admin_ui_bots_fixed_full_and_domain_edges()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000021100", TEAM_ALPHA );
    op.isOperator = true;
    Client @bot = WE_Fake_AddClient( 1, "Bot1", "", TEAM_ALPHA );
    bot.bot = true;

    gametype.numBots = 1;
    weBotsNumBots.set( 5 );
    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "bots" ), "open fixed bots" );
    WE_Test_Contains( "fixed title", WE_Fake_LastCommand(), "mecu \"Bots 1 (gametype-controlled)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "addbot" ), "fixed add" );
    WE_Test_EqualInt( "fixed add does not touch g_numbots", weBotsNumBots.integer, 5 );
    WE_Test_Contains( "fixed add explains owner", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_FIXED ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "removebot" ), "fixed remove" );
    WE_Test_EqualInt( "fixed remove does not touch g_numbots", weBotsNumBots.integer, 5 );

    gametype.numBots = 0;
    for ( int i = 1; i < maxClients; i++ )
        WE_Fake_AddClient( i, "Human" + i, "7656119800003000" + i, TEAM_ALPHA );
    weBotsNumBots.set( 0 );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "bots", "addbot" ), "full add" );
    WE_Test_EqualInt( "full server rejects add", weBotsNumBots.integer, 0 );
    WE_Test_Contains( "full server explains failure", WE_Fake_Messages(), WE_T( WE_I18N_BOTS_FULL ) );
}

void test_bots_respawn_kicks_every_live_bot_and_normalizes_values()
{
    GT_InitGametype();
    WE_Fake_AddClient( 0, "Human", "76561198000021200", TEAM_ALPHA );
    Client @bot1 = WE_Fake_AddClient( 2, "Bot1", "", TEAM_ALPHA );
    bot1.bot = true;
    Client @bot2 = WE_Fake_AddClient( 5, "Bot2", "", TEAM_BETA );
    bot2.bot = true;
    Client @bot3 = WE_Fake_AddClient( 9, "Bot3", "", TEAM_BETA );
    bot3.bot = true;

    int before = WE_Fake_LastCommandCount();
    WE_Test_EqualInt( "respawn returns live bot count", WE_Bots_RespawnAll(), 3 );
    WE_Test_EqualInt( "respawn kicks every bot", WE_Fake_LastCommandCount() - before, 3 );
    WE_Test_Contains( "last bot kicked by slot", WE_Fake_LastCommand(), "kick 9" );
    bot1.bot = false;
    bot2.bot = false;
    bot3.bot = false;
    before = WE_Fake_LastCommandCount();
    WE_Test_EqualInt( "no bots returns zero", WE_Bots_RespawnAll(), 0 );
    WE_Test_EqualInt( "no bots executes no kick", WE_Fake_LastCommandCount(), before );

    weBotsNumBots.set( -4 );
    WE_Test_EqualInt( "negative count normalizes to zero", WE_Bots_RequestedCount(), 0 );
    WE_Test_EqualInt( "add from normalized zero requests one", WE_Bots_AddOne(), WE_BOTS_OK );
    WE_Test_EqualInt( "add sets one", weBotsNumBots.integer, 1 );
    weBotsNumBots.set( maxClients + 10 );
    WE_Test_EqualInt( "oversized count clamps", WE_Bots_RequestedCount(), maxClients );
    WE_Test_EqualInt( "remove from oversized count", WE_Bots_RemoveOne(), WE_BOTS_OK );
    WE_Test_EqualInt( "remove writes bounded count", weBotsNumBots.integer, maxClients - 1 );

    weBotsPersonality.set( 14 );
    WE_Test_EqualInt( "personality wraps to Rock", WE_Bots_PersonalityChoice(), 2 );
    WE_Test_EqualString( "wrapped personality label", WE_Bots_PersonalityLabel(), "Rock" );
    weBotsPersonality.set( 26 );
    WE_Test_EqualInt( "zero remainder maps to JoeB", WE_Bots_PersonalityChoice(), 1 );
    WE_Test_EqualString( "JoeB label", WE_Bots_PersonalityLabel(), "JoeB" );
    weBotsPersonality.set( -5 );
    WE_Test_EqualInt( "negative personality falls back to random", WE_Bots_PersonalityChoice(), 0 );
    WE_Test_EqualString( "random label", WE_Bots_PersonalityLabel(), "Random" );
    WE_Test_Assert( "invalid personality choice rejected", !WE_Bots_SetPersonalityChoice( 14 ) );
    WE_Test_EqualInt( "rejected choice leaves cvar", weBotsPersonality.integer, -5 );

    weBotsSkill.set( -2 );
    WE_Test_EqualInt( "low skill clamps to easy", WE_Bots_Skill(), WE_BOTS_SKILL_EASY );
    weBotsSkill.set( 9 );
    WE_Test_EqualInt( "high skill clamps to hard", WE_Bots_Skill(), WE_BOTS_SKILL_HARD );
    WE_Test_Assert( "invalid skill rejected", !WE_Bots_SetSkill( 3 ) );
    WE_Test_Assert( "valid skill accepted", WE_Bots_SetSkill( 2 ) );
    WE_Test_EqualInt( "skill set", weBotsSkill.integer, 2 );

    weBotsSkill.set( 1 );
    WE_Fake_Advance( 1000 );
    weBotsPendingSkill = 0;
    weBotsPendingSkillNative = 1;
    weBotsPendingSkillTime = levelTime;
    WE_Test_EqualInt( "latched selection is displayed", WE_Bots_Skill(), 0 );
    WE_Test_Assert( "latched selection marked pending", WE_Bots_SkillPending() );
    levelTime = 0;
    WE_Test_EqualInt( "map reset reveals applied native skill", WE_Bots_Skill(), 1 );
    WE_Test_Assert( "map reset clears pending marker", !WE_Bots_SkillPending() );
}

void test_admin_ui_action_results_keep_menu_open()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000040000", TEAM_ALPHA );
    op.isOperator = true;
    for ( int i = 1; i <= 8; i++ )
        WE_Fake_AddClient( i, "P" + i, "7656119800004000" + i, TEAM_ALPHA );
    for ( int i = 1; i <= 8; i++ )
        WE_Fake_AddItem( i, "weapon_w" + i, "W" + i, IT_WEAPON );

    GT_Command( op, "we_admin", "", 0 );
    WE_UI_Session@ session = @WE_UI_SessionGet( op, false );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "root", "players" ),
        "open players for action flow" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "players", "next" ),
        "go to second players page" );
    AdminUITest_ClickToken( op,
        AdminUITest_FindPickBySteam( session, "76561198000040008" ),
        "pick target on second page" );
    WE_Test_Contains( "target player page opened", WE_Fake_LastCommand(), "mecu \"P8\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "respawn" ),
        "respawn from player page" );
    WE_Test_Contains( "respawn keeps player page open", WE_Fake_LastCommand(), "mecu \"P8\"" );
    WE_Test_Contains( "respawn message shown", WE_Fake_Messages(), WE_T( WE_I18N_RESPAWN_DONE ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "strip" ),
        "strip from player page" );
    WE_Test_Contains( "strip keeps player page open", WE_Fake_LastCommand(), "mecu \"P8\"" );
    WE_Test_Contains( "strip message shown", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_STRIP_DONE ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "giveMenu" ),
        "open weapon picker" );
    WE_Test_Contains( "weapon picker title includes count and page",
        WE_Fake_LastCommand(), "mecu \"Weapon (8 entries, page 1/2)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "giveweapon", "next" ),
        "go to second weapon page" );
    WE_Test_Contains( "second weapon page title",
        WE_Fake_LastCommand(), "mecu \"Weapon (8 entries, page 2/2)\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByPrefix( session, "giveweapon", "item " ),
        "give weapon from second page" );
    WE_Test_Contains( "give weapon keeps weapon page open",
        WE_Fake_LastCommand(), "mecu \"Weapon (8 entries, page 2/2)\"" );
    WE_Test_Contains( "give weapon message shown", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_GIVE_DONE ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "giveweapon", "back" ),
        "back to player from weapon picker" );
    WE_Test_Contains( "weapon back returns to player", WE_Fake_LastCommand(), "mecu \"P8\"" );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "kickMenu" ),
        "open kick confirmation" );
    WE_Test_Contains( "kick confirmation shown", WE_Fake_LastCommand(), "mecu \"Kick P8?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmkick", "confirm" ),
        "confirm kick" );
    WE_Test_Contains( "kick returns to player page", WE_Fake_LastCommand(), "mecu \"P8\"" );
    WE_Test_NotContains( "kick does not redraw confirmation", WE_Fake_LastCommand(), "Kick P8?" );
    WE_Test_Contains( "kick message shown", WE_Fake_Messages(), WE_T( WE_I18N_KICK_DONE ) );

    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "banMenu" ),
        "open ban confirmation" );
    WE_Test_Contains( "ban confirmation shown", WE_Fake_LastCommand(), "mecu \"Ban P8?\"" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "confirmban", "confirm" ),
        "confirm ban" );
    WE_Test_Contains( "ban returns to player page", WE_Fake_LastCommand(), "mecu \"P8\"" );
    WE_Test_Contains( "ban message shown", WE_Fake_Messages(), WE_T( WE_I18N_BAN_DONE ) );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "back" ),
        "back to players after confirm actions" );
    WE_Test_Contains( "confirm flow preserves players origin page",
        WE_Fake_LastCommand(), "mecu \"Players (9 entries, page 2/2)\"" );

    we_feature_respawn.integer = 0;
    AdminUITest_ClickToken( op,
        AdminUITest_FindPickBySteam( session, "76561198000040008" ),
        "pick target again" );
    AdminUITest_ClickToken( op, AdminUITest_FindByAction( session, "player", "respawn" ),
        "disabled respawn" );
    WE_Test_Contains( "disabled respawn keeps player page open",
        WE_Fake_LastCommand(), "mecu \"P8\"" );
    WE_Test_Contains( "disabled respawn reports reason",
        WE_Fake_Messages(), WE_T( WE_I18N_RESPAWN_DISABLED ) );
    we_feature_respawn.integer = 1;
}
