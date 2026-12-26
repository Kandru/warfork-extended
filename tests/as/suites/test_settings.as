// Personal settings UI, per-user language contexts, broadcast localization,
// and targeted notifications in the recipient's language.

WE_UI_Token@ SettingsTest_FindToken( WE_UI_Session @session, const String &in node,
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

void SettingsTest_Click( Client @client, const String &in node,
    const String &in action, const String &in label )
{
    WE_UI_Session@ session = WE_UI_SessionGet( client, false );
    WE_UI_Token@ token = @SettingsTest_FindToken( session, node, action );
    WE_Test_Assert( label + ": token exists", @token != null );
    if ( @token == null )
        return;
    GT_Command( client, WE_UI_ACTION_COMMAND, "" + token.id, 1 );
}

void test_settings_ui_personal_language_persists_and_resets()
{
    GT_InitGametype();
    we_language.string = "en";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091001", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000091002", TEAM_BETA );
    String alicePath = WE_UserPath( WE_SteamId( alice ) );

    GT_Command( alice, "we_settings", "", 0 );
    WE_UI_Session@ session = WE_UI_SessionGet( alice, false );
    WE_Test_Assert( "non-operator opens settings session", @session != null );
    String root = WE_Fake_LastCommand();
    WE_Test_Contains( "settings root title", root, "mecu \"Settings\"" );
    WE_Test_Contains( "settings root language row", root,
        "Language: Server default (English)" );

    SettingsTest_Click( alice, "root", "language", "open language" );
    String languageMenu = WE_Fake_LastCommand();
    WE_Test_Contains( "language detail title", languageMenu,
        "mecu \"Language: Server default (English)\"" );
    WE_Test_Contains( "language detail english", languageMenu, "\"English\"" );
    WE_Test_Contains( "language detail german", languageMenu, "\"Deutsch\"" );
    WE_Test_Contains( "language detail default", languageMenu,
        "\"Use server default\"" );
    WE_Test_Contains( "language detail back", languageMenu, "\"Back\"" );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    SettingsTest_Click( alice, "language", "set de", "choose german" );
    WE_Test_Contains( "confirmation uses new language", WE_Fake_DeliveriesFor( 0 ),
        "Sprache gespeichert." );
    WE_Test_Contains( "redraw uses new language", WE_Fake_LastCommand(),
        "mecu \"Sprache: Deutsch\"" );
    WE_Test_EqualString( "profile stores override",
        WE_UserGet( WE_SteamId( alice ), WE_SETTINGS_USER_KEY ), "de" );
    WE_Test_Contains( "override committed to disk", WE_Fake_FSGet( alicePath ),
        "ui_language=de" );

    // Reload from disk after dropping all in-memory caches.
    WE_Store_ClearCache();
    WE_Settings_ClearSlot( alice.playerNum );
    WE_Test_EqualString( "override survives cache reload",
        WE_Settings_GetLanguage( alice ), "de" );
    WE_Test_EqualInt( "effective language after reload",
        WE_I18n_ClientLanguage( alice ), 1 );

    // Another user is unaffected and still sees the server default.
    GT_Command( bob, "we_settings", "", 0 );
    WE_Test_Contains( "other user stays english", WE_Fake_LastCommand(),
        "mecu \"Settings\"" );

    // Reset clears the stored override and immediately returns to English.
    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    SettingsTest_Click( alice, "language", "set default", "reset default" );
    WE_Test_EqualString( "profile override deleted",
        WE_UserGet( WE_SteamId( alice ), WE_SETTINGS_USER_KEY ), "" );
    WE_Test_NotContains( "deleted key gone from disk", WE_Fake_FSGet( alicePath ),
        "ui_language=" );
    WE_Test_Contains( "reset confirmation uses server language",
        WE_Fake_DeliveriesFor( 0 ), "Language saved." );
    WE_Test_Contains( "reset redraw uses server language", WE_Fake_LastCommand(),
        "mecu \"Language: Server default (English)\"" );
}

void test_settings_server_default_inheritance_and_override_precedence()
{
    GT_InitGametype();
    we_language.string = "de";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091011", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000091012", TEAM_BETA );

    // Inherited default follows the server cvar.
    GT_Command( bob, "we_settings", "", 0 );
    WE_Test_Contains( "inherited server default title",
        WE_Fake_LastCommand(), "mecu \"Einstellungen\"" );
    WE_Test_Contains( "inherited default shows effective language",
        WE_Fake_LastCommand(), "Sprache: Serverstandard (Deutsch)" );

    // Explicit override wins over the server cvar.
    WE_Test_Assert( "set english override",
        WE_Settings_SetLanguage( alice, "en" ) );
    GT_Command( alice, "we_settings", "", 0 );
    WE_Test_Contains( "override screen uses english",
        WE_Fake_LastCommand(), "mecu \"Settings\"" );
    WE_Test_Contains( "override label shows english",
        WE_Fake_LastCommand(), "Language: English" );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_Command( alice, "we_help", "", 0 );
    GT_Command( bob, "we_help", "", 0 );
    WE_Test_Contains( "alice command output english",
        WE_Fake_DeliveriesFor( 0 ), "Commands:" );
    WE_Test_Contains( "bob command output german",
        WE_Fake_DeliveriesFor( 1 ), "Befehle:" );

    // Clearing the override returns to the current server default.
    WE_Test_Assert( "clear override", WE_Settings_SetLanguage( alice, "" ) );
    GT_Command( alice, "we_settings", "", 0 );
    WE_Test_Contains( "cleared override follows server default",
        WE_Fake_LastCommand(), "mecu \"Einstellungen\"" );
}

void test_settings_guest_session_and_validation_edges()
{
    GT_InitGametype();
    we_language.string = "en";
    Client @guest = WE_Fake_AddClient( 2, "Guest", "", TEAM_BETA );

    WE_Test_Assert( "guest can set session language",
        WE_Settings_SetLanguage( guest, "de" ) );
    WE_Test_EqualString( "guest preference active",
        WE_Settings_GetLanguage( guest ), "de" );
    WE_Test_EqualInt( "guest effective language",
        WE_I18n_ClientLanguage( guest ), 1 );
    GT_ScoreEvent( guest, "enterGame", "" );
    WE_Test_EqualString( "guest override survives join events",
        WE_Settings_GetLanguage( guest ), "de" );

    // Invalid values are rejected without changing the active preference.
    WE_Test_Assert( "invalid language rejected",
        !WE_Settings_SetLanguage( guest, "fr" ) );
    WE_Test_EqualString( "invalid leaves guest preference",
        WE_Settings_GetLanguage( guest ), "de" );

    // Disconnect clears the per-slot session override.
    GT_ScoreEvent( guest, "disconnect", "" );
    WE_Test_EqualString( "guest reset after disconnect",
        WE_Settings_GetLanguage( guest ), "" );

    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091021", TEAM_ALPHA );
    WE_Test_Assert( "trimmed uppercase value accepted",
        WE_Settings_SetLanguage( alice, "  DE  " ) );
    WE_Test_EqualString( "normalized stored value",
        WE_UserGet( WE_SteamId( alice ), WE_SETTINGS_USER_KEY ), "de" );
    WE_Test_Assert( "invalid persisted write rejected without change",
        !WE_Settings_SetLanguage( alice, "English" ) );
    WE_Test_EqualString( "preference unchanged after invalid",
        WE_Settings_GetLanguage( alice ), "de" );

    // Invalid values already on disk fall back to the server default.
    WE_UserSet( WE_SteamId( alice ), WE_SETTINGS_USER_KEY, "fr" );
    WE_StoreFlushPath( WE_UserPath( WE_SteamId( alice ) ) );
    WE_Settings_ClearSlot( alice.playerNum );
    WE_Test_EqualString( "invalid disk value inherits default",
        WE_Settings_GetLanguage( alice ), "" );
    WE_Test_EqualInt( "effective fallback is server language",
        WE_I18n_ClientLanguage( alice ), 0 );
    WE_Test_Assert( "clearing invalid persisted value succeeds",
        WE_Settings_SetLanguage( alice, "" ) );
    WE_Test_EqualString( "invalid persisted key removed",
        WE_UserGet( WE_SteamId( alice ), WE_SETTINGS_USER_KEY ), "" );
}

void test_settings_storage_failure_rolls_back()
{
    GT_InitGametype();
    we_language.string = "en";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091031", TEAM_ALPHA );
    String path = WE_UserPath( WE_SteamId( alice ) );
    WE_Test_Assert( "seed english override",
        WE_Settings_SetLanguage( alice, "en" ) );
    String before = WE_Fake_FSGet( path );
    WE_Test_Contains( "seed on disk", before, "ui_language=en" );

    WE_Fake_FSFailWritesFor( path );
    WE_Test_Assert( "failed persistence returns false",
        !WE_Settings_SetLanguage( alice, "de" ) );
    WE_Test_EqualString( "preference rolled back after failure",
        WE_Settings_GetLanguage( alice ), "en" );
    WE_Test_EqualString( "disk unchanged after failure",
        WE_Fake_FSGet( path ), before );
    WE_Test_Assert( "no hidden pending write remains", WE_StoreFlushAll() );
    WE_Test_EqualString( "flush did not apply failed write",
        WE_Fake_FSGet( path ), before );

    WE_Fake_FSClearFailures();
    WE_Test_Assert( "retry succeeds", WE_Settings_SetLanguage( alice, "de" ) );
    WE_Test_Contains( "retry persisted", WE_Fake_FSGet( path ), "ui_language=de" );

    // UI reports the failure in the current language and keeps the old value.
    GT_Command( alice, "we_settings", "", 0 );
    SettingsTest_Click( alice, "root", "language", "open language for failure" );
    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    WE_Fake_FSFailWritesFor( path );
    SettingsTest_Click( alice, "language", "set en", "failed ui change" );
    WE_Test_Contains( "ui shows storage failure",
        WE_Fake_DeliveriesFor( 0 ), "Daten konnten nicht gespeichert werden" );
    WE_Test_Contains( "ui redraw stays in old language",
        WE_Fake_LastCommand(), "mecu \"Sprache: Deutsch\"" );
    WE_Test_EqualString( "ui failure keeps old preference",
        WE_Settings_GetLanguage( alice ), "de" );
    WE_Fake_FSClearFailures();
}

void test_i18n_context_nesting_and_restoration()
{
    GT_InitGametype();
    we_language.string = "de";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091041", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000091042", TEAM_BETA );
    WE_Test_Assert( "alice english", WE_Settings_SetLanguage( alice, "en" ) );
    WE_Test_Assert( "bob german", WE_Settings_SetLanguage( bob, "de" ) );

    WE_Test_EqualInt( "no active override initially",
        WE_I18n_ActiveLanguage(), -1 );
    WE_Test_EqualString( "outside context uses server default",
        WE_T( WE_I18N_BAN_DONE ), "Gebannt." );

    int outer = WE_I18n_EnterClient( alice );
    WE_Test_EqualInt( "outer previous is default", outer, -1 );
    WE_Test_EqualString( "alice context english",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );
    int inner = WE_I18n_EnterClient( bob );
    WE_Test_EqualInt( "inner previous is alice", inner, 0 );
    WE_Test_EqualString( "bob context german",
        WE_T( WE_I18N_BAN_DONE ), "Gebannt." );
    WE_I18n_Leave( inner );
    WE_Test_EqualString( "alice context restored",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );
    WE_I18n_Leave( outer );
    WE_Test_EqualInt( "default context restored",
        WE_I18n_ActiveLanguage(), -1 );
    WE_Test_EqualString( "server context restored",
        WE_T( WE_I18N_BAN_DONE ), "Gebannt." );

    // Null enters the server-default context explicitly.
    outer = WE_I18n_EnterClient( alice );
    int nullPrev = WE_I18n_EnterClient( null );
    WE_Test_EqualInt( "null remembers previous context", nullPrev, 0 );
    WE_Test_EqualString( "null context uses server default",
        WE_T( WE_I18N_BAN_DONE ), "Gebannt." );
    WE_I18n_Leave( nullPrev );
    WE_Test_EqualString( "previous context restored after null",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );
    WE_I18n_Leave( outer );

    // Changing server default affects inheriting users, not overrides.
    WE_Test_Assert( "clear alice override",
        WE_Settings_SetLanguage( alice, "" ) );
    outer = WE_I18n_EnterClient( alice );
    WE_Test_EqualString( "inheriting user follows server",
        WE_T( WE_I18N_BAN_DONE ), "Gebannt." );
    we_language.string = "en";
    WE_Test_EqualString( "inheriting user sees changed server default",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );
    WE_I18n_Leave( outer );
}

void test_broadcast_language_per_recipient()
{
    GT_InitGametype();
    we_language.string = "en";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091051", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000091052", TEAM_BETA );
    WE_Fake_AddClient( 2, "Carol", "76561198000091053", TEAM_ALPHA );
    alice.isOperator = true;
    WE_Test_Assert( "alice english", WE_Settings_SetLanguage( alice, "en" ) );
    WE_Test_Assert( "bob german", WE_Settings_SetLanguage( bob, "de" ) );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_ScoreEvent( alice, "enterGame", "" );
    WE_Test_Contains( "english recipient operator announce",
        WE_StripColors( WE_Fake_DeliveriesFor( 0 ) ), "Alice is an operator" );
    WE_Test_Contains( "german recipient operator announce",
        WE_StripColors( WE_Fake_DeliveriesFor( 1 ) ), "Alice ist Operator" );
    WE_Test_Contains( "second english recipient operator announce",
        WE_StripColors( WE_Fake_DeliveriesFor( 2 ) ), "Alice is an operator" );
    WE_Test_EqualInt( "score hook restores default context",
        WE_I18n_ActiveLanguage(), -1 );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    WE_LocalizedText voteNotice( WE_I18N_MAPVOTE_NO_VOTES );
    WE_MapVote_Announce( voteNotice );
    WE_Test_Contains( "english map vote broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 0 ) ), "[Map vote] No votes were cast" );
    WE_Test_Contains( "german map vote broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 1 ) ), "[Kartenabstimmung] Es wurden keine Stimmen" );
    WE_Test_Contains( "second english map vote broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 2 ) ), "[Map vote] No votes were cast" );

    // Targeted notification uses the recipient's language while the actor
    // keeps their own language.
    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_Command( alice, "we_respawn", "1", 1 );
    WE_Test_Contains( "actor sees english result",
        WE_Fake_DeliveriesFor( 0 ), "Respawned." );
    WE_Test_Contains( "target sees german notification",
        WE_Fake_DeliveriesFor( 1 ),
        "Du wurdest von einem Operator neu gespawnt." );
    WE_Test_EqualInt( "command restores default context",
        WE_I18n_ActiveLanguage(), -1 );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_Command( alice, "we_kick", "1 rude", 2 );
    WE_Test_Contains( "kick actor english result",
        WE_Fake_DeliveriesFor( 0 ), "Kicked." );
    WE_Test_Contains( "kick target german notification",
        WE_Fake_DeliveriesFor( 1 ), "Du wurdest gekickt. Grund: ^7rude" );

    // Kill hint is target-specific, not sent in the attacker's language.
    Client @carol = @G_GetClient( 2 );
    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_ScoreEvent( carol, "kill", "" + bob.getEnt().entNum );
    WE_Test_Contains( "victim sees german report hint",
        WE_Fake_DeliveriesFor( 1 ), "in die Konsole ein" );
    WE_Test_NotContains( "victim does not get english hint",
        WE_Fake_DeliveriesFor( 1 ), "into the console" );
}

void test_mapvote_lock_reason_localized_per_viewer()
{
    GT_InitGametype();
    we_language.string = "en";
    we_feature_mapvote.integer = 1;
    we_mapvote_min_players.integer = 2;
    we_mapvote_candidates.integer = 2;
    we_mapvote_time.integer = 30;
    WE_Fake_AddMap( "race1" );
    WE_Fake_AddMap( "race2" );
    we_mapvote_list.string = "race1 race2";
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000091061", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000091062", TEAM_BETA );
    WE_Test_Assert( "alice english override",
        WE_Settings_SetLanguage( alice, "en" ) );
    WE_Test_Assert( "bob german override",
        WE_Settings_SetLanguage( bob, "de" ) );
    WE_Test_Assert( "map vote starts", WE_MapVote_Start() );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    WE_UI_OpenRoot( alice, "admin" );
    WE_UI_OpenRoot( bob, "admin" );
    WE_Test_Contains( "english viewer sees localized lock reason",
        WE_Fake_DeliveriesFor( 0 ), "Map voting is in progress" );
    WE_Test_Contains( "german viewer sees localized lock reason",
        WE_Fake_DeliveriesFor( 1 ), "Eine Kartenabstimmung läuft" );
}

void test_report_and_award_broadcasts_use_recipient_language()
{
    WE_Fake_FSSeed( WE_AwardsPath(),
        "daily|1|always|Daily|Desc|manual\n" );
    GT_InitGametype();
    we_language.string = "en";
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000091071", TEAM_ALPHA );
    Client @target = WE_Fake_AddClient( 1, "Target", "76561198000091072", TEAM_BETA );
    Client @observer = WE_Fake_AddClient( 2, "Observer", "76561198000091073", TEAM_ALPHA );
    op.isOperator = true;
    WE_Test_Assert( "op english", WE_Settings_SetLanguage( op, "en" ) );
    WE_Test_Assert( "target german", WE_Settings_SetLanguage( target, "de" ) );
    WE_Test_Assert( "observer english", WE_Settings_SetLanguage( observer, "en" ) );

    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_Command( op, "we_awardGive", "1 daily", 2 );
    WE_Test_Contains( "target award message localized",
        WE_StripColors( WE_Fake_DeliveriesFor( 1 ) ),
        "Auszeichnung: Daily (x1)" );
    WE_Test_Contains( "other english recipient award broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 2 ) ),
        "Target got the award: Daily (x1)" );
    WE_Test_NotContains( "target not sent other-player english broadcast",
        WE_Fake_DeliveriesFor( 1 ), "got the award" );

    // Report feedback uses the reporter language; public chat is per recipient.
    weFakeMessages.resize( 0 );
    weFakeDeliveries.resize( 0 );
    GT_Command( op, "we_report", "1 wallhack", 2 );
    WE_Test_Contains( "english reporter private reply",
        WE_StripColors( WE_Fake_DeliveriesFor( 0 ) ),
        "Report filed against Target." );
    WE_Test_Contains( "english observer report broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 2 ) ),
        "Op reported Target for wallhack" );
    WE_Test_Contains( "german target report broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 1 ) ),
        "Op hat Target wegen wallhack gemeldet" );
    WE_Test_Contains( "english reporter also gets english broadcast",
        WE_StripColors( WE_Fake_DeliveriesFor( 0 ) ),
        "Op reported Target for wallhack" );
}
