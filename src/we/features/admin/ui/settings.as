// Admin settings screens for every user-facing `we_*` configuration cvar.
// Changes apply to the running server immediately; server.cfg remains the
// persistent source of truth (the framework never rewrites config files).

const int WE_ADMIN_SETTINGS_PAGE_SIZE = 7;
const int WE_ADMIN_SETTINGS_MAX = 41;

const int WE_ADMIN_SETTING_INFO = 0;
const int WE_ADMIN_SETTING_TOGGLE = 1;
const int WE_ADMIN_SETTING_NUMERIC = 2;
const int WE_ADMIN_SETTING_TEXT = 3;
const int WE_ADMIN_SETTING_CHOICE = 4;

String[] weAdminSettingKey( WE_ADMIN_SETTINGS_MAX );
int[] weAdminSettingLabelKey( WE_ADMIN_SETTINGS_MAX );
int[] weAdminSettingKind( WE_ADMIN_SETTINGS_MAX );
int[] weAdminSettingMin( WE_ADMIN_SETTINGS_MAX );
int[] weAdminSettingMax( WE_ADMIN_SETTINGS_MAX );
int[] weAdminSettingStep( WE_ADMIN_SETTINGS_MAX );
String[] weAdminSettingDefault( WE_ADMIN_SETTINGS_MAX );
String[] weAdminSettingOption0( WE_ADMIN_SETTINGS_MAX );
String[] weAdminSettingOption1( WE_ADMIN_SETTINGS_MAX );
int weAdminSettingCount = 0;
bool weAdminSettingsReady = false;

void WE_AdminSettings_Add( const String &in key, WE_I18nKey labelKey, int kind,
    int minValue, int maxValue, int step, const String &in defaultValue )
{
    if ( weAdminSettingCount >= WE_ADMIN_SETTINGS_MAX )
        return;
    int i = weAdminSettingCount;
    weAdminSettingKey[i] = key;
    weAdminSettingLabelKey[i] = int( labelKey );
    weAdminSettingKind[i] = kind;
    weAdminSettingMin[i] = minValue;
    weAdminSettingMax[i] = maxValue;
    weAdminSettingStep[i] = step;
    weAdminSettingDefault[i] = defaultValue;
    weAdminSettingOption0[i] = "";
    weAdminSettingOption1[i] = "";
    weAdminSettingCount++;
}

void WE_AdminSettings_AddChoice( const String &in key, WE_I18nKey labelKey,
    const String &in option0, const String &in option1, const String &in defaultValue )
{
    int before = weAdminSettingCount;
    WE_AdminSettings_Add( key, labelKey, WE_ADMIN_SETTING_CHOICE, 0, 1, 1, defaultValue );
    if ( weAdminSettingCount != before + 1 )
        return;
    weAdminSettingOption0[before] = option0;
    weAdminSettingOption1[before] = option1;
}

void WE_AdminSettings_Init()
{
    if ( weAdminSettingsReady )
        return;
    weAdminSettingsReady = true;
    weAdminSettingCount = 0;

    WE_AdminSettings_Add( "we_enabled", WE_I18N_SETTING_ENABLED, WE_ADMIN_SETTING_INFO, 0, 0, 0, "1" );
    WE_AdminSettings_Add( "we_debug", WE_I18N_SETTING_DEBUG, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "0" );
    WE_AdminSettings_AddChoice( "we_language", WE_I18N_SETTING_LANGUAGE, "en", "de", "en" );
    WE_AdminSettings_Add( "we_pagination_page_size", WE_I18N_SETTING_PAGE_SIZE, WE_ADMIN_SETTING_NUMERIC, 1, 50, 1, "10" );
    WE_AdminSettings_Add( "we_feature_banlist", WE_I18N_SETTING_BANLIST, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_weapon", WE_I18N_SETTING_WEAPON, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_respawn", WE_I18N_SETTING_RESPAWN, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_changeteam", WE_I18N_SETTING_CHANGETEAM, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_awards", WE_I18N_SETTING_AWARDS, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_awards_center_message", WE_I18N_SETTING_AWARD_CENTER, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_awards_chat_message", WE_I18N_SETTING_AWARD_CHAT, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_stats", WE_I18N_SETTING_STATS, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_stats_min_players", WE_I18N_SETTING_STATS_MIN_PLAYERS, WE_ADMIN_SETTING_NUMERIC, 1, maxClients, 1, "2" );
    WE_AdminSettings_Add( "we_stats_include_bots", WE_I18N_SETTING_STATS_INCLUDE_BOTS, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "0" );
    WE_AdminSettings_Add( "we_stats_retention_days", WE_I18N_SETTING_STATS_RETENTION, WE_ADMIN_SETTING_NUMERIC, 0, 36500, 1, "30" );
    WE_AdminSettings_Add( "we_feature_report", WE_I18N_SETTING_REPORT, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_welcome", WE_I18N_SETTING_WELCOME, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_opannounce", WE_I18N_SETTING_OPANNOUNCE, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_feature_clan", WE_I18N_SETTING_CLAN, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "0" );
    WE_AdminSettings_Add( "we_clan_tag", WE_I18N_SETTING_CLAN_TAG, WE_ADMIN_SETTING_TEXT, 0, 0, 0, "" );
    WE_AdminSettings_Add( "we_clan_reserved", WE_I18N_SETTING_CLAN_RESERVED, WE_ADMIN_SETTING_TEXT, 0, 0, 0, "" );
    WE_AdminSettings_Add( "we_feature_nickban", WE_I18N_SETTING_NICKBAN, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "0" );
    WE_AdminSettings_Add( "we_feature_startmap", WE_I18N_SETTING_STARTMAP, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
    WE_AdminSettings_Add( "we_startmap_list", WE_I18N_SETTING_STARTMAP_LIST, WE_ADMIN_SETTING_TEXT, 0, 0, 0, "" );
    WE_AdminSettings_Add( "we_feature_mapvote", WE_I18N_SETTING_MAPVOTE, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "0" );
    WE_AdminSettings_Add( "we_mapvote_list", WE_I18N_SETTING_MAPVOTE_LIST, WE_ADMIN_SETTING_TEXT, 0, 0, 0, "" );
    WE_AdminSettings_Add( "we_mapvote_time", WE_I18N_SETTING_MAPVOTE_TIME, WE_ADMIN_SETTING_NUMERIC, 5, 300, 1, "30" );
    WE_AdminSettings_Add( "we_mapvote_min_players", WE_I18N_SETTING_MAPVOTE_MIN_PLAYERS, WE_ADMIN_SETTING_NUMERIC, 1, maxClients, 1, "2" );
    WE_AdminSettings_Add( "we_mapvote_candidates", WE_I18N_SETTING_MAPVOTE_CANDIDATES, WE_ADMIN_SETTING_NUMERIC, 2, WE_UI_MAX_ROWS - 2, 1, "5" );
    WE_AdminSettings_Add( "we_mapvote_strict", WE_I18N_SETTING_MAPVOTE_STRICT, WE_ADMIN_SETTING_TOGGLE, 0, 1, 1, "1" );
}

String WE_AdminSettings_GetString( const String &in key )
{
    if ( key == "we_enabled" ) return "" + we_enabled.integer;
    if ( key == "we_debug" ) return "" + we_debug.integer;
    if ( key == "we_language" ) return we_language.string;
    if ( key == "we_pagination_page_size" ) return "" + we_pagination_page_size.integer;
    if ( key == "we_feature_banlist" ) return "" + we_feature_banlist.integer;
    if ( key == "we_feature_weapon" ) return "" + we_feature_weapon.integer;
    if ( key == "we_feature_respawn" ) return "" + we_feature_respawn.integer;
    if ( key == "we_feature_changeteam" ) return "" + we_feature_changeteam.integer;
    if ( key == "we_feature_awards" ) return "" + we_feature_awards.integer;
    if ( key == "we_awards_center_message" ) return "" + we_awards_center_message.integer;
    if ( key == "we_awards_chat_message" ) return "" + we_awards_chat_message.integer;
    if ( key == "we_feature_stats" ) return "" + we_feature_stats.integer;
    if ( key == "we_stats_min_players" ) return "" + we_stats_min_players.integer;
    if ( key == "we_stats_include_bots" ) return "" + we_stats_include_bots.integer;
    if ( key == "we_stats_retention_days" ) return "" + we_stats_retention_days.integer;
    if ( key == "we_feature_report" ) return "" + we_feature_report.integer;
    if ( key == "we_feature_welcome" ) return "" + we_feature_welcome.integer;
    if ( key == "we_feature_opannounce" ) return "" + we_feature_opannounce.integer;
    if ( key == "we_feature_clan" ) return "" + we_feature_clan.integer;
    if ( key == "we_clan_tag" ) return we_clan_tag.string;
    if ( key == "we_clan_reserved" ) return we_clan_reserved.string;
    if ( key == "we_feature_nickban" ) return "" + we_feature_nickban.integer;
    if ( key == "we_feature_startmap" ) return "" + we_feature_startmap.integer;
    if ( key == "we_startmap_list" ) return we_startmap_list.string;
    if ( key == "we_feature_mapvote" ) return "" + we_feature_mapvote.integer;
    if ( key == "we_mapvote_list" ) return we_mapvote_list.string;
    if ( key == "we_mapvote_time" ) return "" + we_mapvote_time.integer;
    if ( key == "we_mapvote_min_players" ) return "" + we_mapvote_min_players.integer;
    if ( key == "we_mapvote_candidates" ) return "" + we_mapvote_candidates.integer;
    if ( key == "we_mapvote_strict" ) return "" + we_mapvote_strict.integer;
    return "";
}

int WE_AdminSettings_GetInt( const String &in key )
{
    String value = WE_AdminSettings_GetString( key );
    if ( value.len() > 0 && value.isNumerical() )
        return value.toInt();
    return 0;
}

void WE_AdminSettings_SetString( const String &in key, const String &in value )
{
    if ( key == "we_enabled" ) we_enabled.set( value.toInt() );
    else if ( key == "we_debug" ) we_debug.set( value.toInt() );
    else if ( key == "we_language" ) we_language.set( value );
    else if ( key == "we_pagination_page_size" ) we_pagination_page_size.set( value.toInt() );
    else if ( key == "we_feature_banlist" ) we_feature_banlist.set( value.toInt() );
    else if ( key == "we_feature_weapon" ) we_feature_weapon.set( value.toInt() );
    else if ( key == "we_feature_respawn" ) we_feature_respawn.set( value.toInt() );
    else if ( key == "we_feature_changeteam" ) we_feature_changeteam.set( value.toInt() );
    else if ( key == "we_feature_awards" ) we_feature_awards.set( value.toInt() );
    else if ( key == "we_awards_center_message" ) we_awards_center_message.set( value.toInt() );
    else if ( key == "we_awards_chat_message" ) we_awards_chat_message.set( value.toInt() );
    else if ( key == "we_feature_stats" ) we_feature_stats.set( value.toInt() );
    else if ( key == "we_stats_min_players" ) we_stats_min_players.set( value.toInt() );
    else if ( key == "we_stats_include_bots" ) we_stats_include_bots.set( value.toInt() );
    else if ( key == "we_stats_retention_days" ) we_stats_retention_days.set( value.toInt() );
    else if ( key == "we_feature_report" ) we_feature_report.set( value.toInt() );
    else if ( key == "we_feature_welcome" ) we_feature_welcome.set( value.toInt() );
    else if ( key == "we_feature_opannounce" ) we_feature_opannounce.set( value.toInt() );
    else if ( key == "we_feature_clan" ) we_feature_clan.set( value.toInt() );
    else if ( key == "we_clan_tag" ) we_clan_tag.set( value );
    else if ( key == "we_clan_reserved" ) we_clan_reserved.set( value );
    else if ( key == "we_feature_nickban" ) we_feature_nickban.set( value.toInt() );
    else if ( key == "we_feature_startmap" ) we_feature_startmap.set( value.toInt() );
    else if ( key == "we_startmap_list" ) we_startmap_list.set( value );
    else if ( key == "we_feature_mapvote" ) we_feature_mapvote.set( value.toInt() );
    else if ( key == "we_mapvote_list" ) we_mapvote_list.set( value );
    else if ( key == "we_mapvote_time" ) we_mapvote_time.set( value.toInt() );
    else if ( key == "we_mapvote_min_players" ) we_mapvote_min_players.set( value.toInt() );
    else if ( key == "we_mapvote_candidates" ) we_mapvote_candidates.set( value.toInt() );
    else if ( key == "we_mapvote_strict" ) we_mapvote_strict.set( value.toInt() );
}

String WE_AdminSettings_ChoiceLabel( int index, int choice )
{
    String key = weAdminSettingKey[index];
    if ( key == "we_language" )
        return choice == 0 ? WE_T( WE_I18N_ADMIN_LANGUAGE_EN )
            : WE_T( WE_I18N_ADMIN_LANGUAGE_DE );
    return choice == 0 ? weAdminSettingOption0[index] : weAdminSettingOption1[index];
}

String WE_AdminSettings_ValueLabel( int index )
{
    String value = WE_AdminSettings_GetString( weAdminSettingKey[index] );
    int kind = weAdminSettingKind[index];
    if ( kind == WE_ADMIN_SETTING_INFO || kind == WE_ADMIN_SETTING_TOGGLE )
        return value == "1" ? WE_T( WE_I18N_ADMIN_ON ) : WE_T( WE_I18N_ADMIN_OFF );
    if ( kind == WE_ADMIN_SETTING_TEXT && value.len() == 0 )
        return WE_T( WE_I18N_ADMIN_EMPTY );
    if ( kind == WE_ADMIN_SETTING_CHOICE )
    {
        if ( value == weAdminSettingOption0[index] )
            return WE_AdminSettings_ChoiceLabel( index, 0 );
        if ( value == weAdminSettingOption1[index] )
            return WE_AdminSettings_ChoiceLabel( index, 1 );
    }
    return value;
}

bool WE_AdminSettings_BuildList( int page, WE_UI_Screen @screen )
{
    WE_AdminSettings_Init();

    int pages = ( weAdminSettingCount + WE_ADMIN_SETTINGS_PAGE_SIZE - 1 )
        / WE_ADMIN_SETTINGS_PAGE_SIZE;
    if ( pages < 1 )
        pages = 1;
    if ( page < 1 )
        page = 1;
    if ( page > pages )
        page = pages;
    screen.title = WE_UI_PageTitle( WE_T( WE_I18N_ADMIN_SETTINGS ), weAdminSettingCount, page, pages );

    int start = ( page - 1 ) * WE_ADMIN_SETTINGS_PAGE_SIZE;
    int end = start + WE_ADMIN_SETTINGS_PAGE_SIZE;
    if ( end > weAdminSettingCount )
        end = weAdminSettingCount;
    for ( int i = start; i < end; i++ )
    {
        String label = WE_T( WE_I18nKey( weAdminSettingLabelKey[i] ) ) + ": "
            + WE_AdminSettings_ValueLabel( i );
        screen.AddRow( label, "setting " + i );
    }
    if ( page > 1 )
        screen.AddRow( WE_T( WE_I18N_UI_PREV_PAGE ), "prev" );
    if ( page < pages )
        screen.AddRow( WE_T( WE_I18N_UI_NEXT_PAGE ), "next" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminSettings_ResolveIndex( const String &in params, int &out index )
{
    index = -1;
    String token = params.getToken( 0 );
    if ( token.len() == 0 || !token.isNumerical() )
        return false;
    int parsed = token.toInt();
    if ( parsed < 0 || parsed >= weAdminSettingCount )
        return false;
    index = parsed;
    return true;
}

bool WE_AdminSettings_BuildDetail( const String &in params, WE_UI_Screen @screen )
{
    WE_AdminSettings_Init();
    int index = -1;
    if ( !WE_AdminSettings_ResolveIndex( params, index ) )
    {
        screen.title = WE_T( WE_I18N_ADMIN_SETTING_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
        return true;
    }

    String key = weAdminSettingKey[index];
    int kind = weAdminSettingKind[index];
    screen.title = WE_T( WE_I18nKey( weAdminSettingLabelKey[index] ) ) + ": "
        + WE_AdminSettings_ValueLabel( index );
    if ( kind == WE_ADMIN_SETTING_TOGGLE )
    {
        screen.AddRow( WE_AdminSettings_GetInt( key ) == 1
            ? WE_T( WE_I18N_ADMIN_TURN_OFF ) : WE_T( WE_I18N_ADMIN_TURN_ON ),
            "toggleSetting" );
        screen.AddRow( WE_T( WE_I18N_ADMIN_RESET_DEFAULT ), "defaultSetting" );
    }
    else if ( kind == WE_ADMIN_SETTING_NUMERIC )
    {
        screen.AddRow( WE_T( WE_I18N_ADMIN_DECREASE ), "decSetting" );
        screen.AddRow( WE_T( WE_I18N_ADMIN_INCREASE ), "incSetting" );
        screen.AddRow( WE_T( WE_I18N_ADMIN_RESET_DEFAULT ), "defaultSetting" );
    }
    else if ( kind == WE_ADMIN_SETTING_TEXT )
    {
        screen.AddRow( WE_T( WE_I18N_ADMIN_CLEAR ), "clearSetting" );
        screen.AddRow( WE_T( WE_I18N_ADMIN_RESET_DEFAULT ), "defaultSetting" );
    }
    else if ( kind == WE_ADMIN_SETTING_CHOICE )
    {
        screen.AddRow( WE_AdminSettings_ChoiceLabel( index, 0 ), "choice0" );
        screen.AddRow( WE_AdminSettings_ChoiceLabel( index, 1 ), "choice1" );
        screen.AddRow( WE_T( WE_I18N_ADMIN_RESET_DEFAULT ), "defaultSetting" );
    }
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

void WE_AdminSettings_ChangeStep( int index, int delta )
{
    String key = weAdminSettingKey[index];
    int value = WE_AdminSettings_GetInt( key ) + delta * weAdminSettingStep[index];
    if ( value < weAdminSettingMin[index] )
        value = weAdminSettingMin[index];
    if ( value > weAdminSettingMax[index] )
        value = weAdminSettingMax[index];
    WE_AdminSettings_SetString( key, "" + value );
}

void WE_AdminSettings_Act( const String &in params, const String &in action,
    WE_UI_Transition @transition )
{
    WE_AdminSettings_Init();
    int index = -1;
    if ( !WE_AdminSettings_ResolveIndex( params, index ) )
    {
        transition.Go( "settings", "", 1 );
        return;
    }

    String key = weAdminSettingKey[index];
    int kind = weAdminSettingKind[index];
    if ( action == "toggleSetting" && kind == WE_ADMIN_SETTING_TOGGLE )
    {
        WE_AdminSettings_SetString( key, WE_AdminSettings_GetInt( key ) == 1 ? "0" : "1" );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "decSetting" && kind == WE_ADMIN_SETTING_NUMERIC )
    {
        WE_AdminSettings_ChangeStep( index, -1 );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "incSetting" && kind == WE_ADMIN_SETTING_NUMERIC )
    {
        WE_AdminSettings_ChangeStep( index, 1 );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "choice0" && kind == WE_ADMIN_SETTING_CHOICE )
    {
        WE_AdminSettings_SetString( key, weAdminSettingOption0[index] );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "choice1" && kind == WE_ADMIN_SETTING_CHOICE )
    {
        WE_AdminSettings_SetString( key, weAdminSettingOption1[index] );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "defaultSetting" && kind != WE_ADMIN_SETTING_INFO )
    {
        WE_AdminSettings_SetString( key, weAdminSettingDefault[index] );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
    if ( action == "clearSetting" && kind == WE_ADMIN_SETTING_TEXT )
    {
        WE_AdminSettings_SetString( key, "" );
        transition.Redraw( WE_Theme_Color( "success" )
            + WE_T( WE_I18N_SETTING_UPDATED ) );
        return;
    }
}
