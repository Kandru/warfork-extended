// Personal settings menu for the acting user. The screen always edits only
// the caller's own preference and is re-authorized on every token action.

const String WE_SETTINGS_UI_PROVIDER = "settings";

bool WE_SettingsUI_HasAccess( Client @client )
{
    return we_enabled.integer == 1 && @client != null;
}

bool WE_SettingsUI_Authorize( Client @client, const String &in node,
    const String &in params, const String &in action, String &out reason )
{
    reason = "";
    if ( WE_SettingsUI_HasAccess( client ) )
        return true;
    reason = WE_Theme_Color( "error" ) + WE_T( WE_I18N_UI_ACTION_DENIED );
    return false;
}

String WE_SettingsUI_LanguageLabel( Client @client )
{
    String preference = WE_Settings_GetLanguage( client );
    if ( preference == "en" )
        return WE_T( WE_I18N_ADMIN_LANGUAGE_EN );
    if ( preference == "de" )
        return WE_T( WE_I18N_ADMIN_LANGUAGE_DE );

    String effective = WE_I18n_ServerLanguage() == 1
        ? WE_T( WE_I18N_ADMIN_LANGUAGE_DE )
        : WE_T( WE_I18N_ADMIN_LANGUAGE_EN );
    return WE_T( WE_I18N_SETTINGS_DEFAULT_LANGUAGE, effective );
}

bool WE_SettingsUI_BuildRoot( Client @client, WE_UI_Screen @screen )
{
    screen.title = WE_T( WE_I18N_SETTINGS_TITLE );
    screen.AddRow( WE_T( WE_I18N_SETTING_LANGUAGE ) + ": "
        + WE_SettingsUI_LanguageLabel( client ), "language" );
    return true;
}

bool WE_SettingsUI_BuildLanguage( Client @client, WE_UI_Screen @screen )
{
    screen.title = WE_T( WE_I18N_SETTING_LANGUAGE ) + ": "
        + WE_SettingsUI_LanguageLabel( client );
    screen.AddRow( WE_T( WE_I18N_ADMIN_LANGUAGE_EN ), "set en" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_LANGUAGE_DE ), "set de" );
    screen.AddRow( WE_T( WE_I18N_SETTINGS_USE_DEFAULT ), "set default" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_SettingsUI_Build( Client @client, const String &in node,
    const String &in params, int page, WE_UI_Screen @screen )
{
    if ( !WE_SettingsUI_HasAccess( client ) )
        return false;
    if ( node == "language" )
        return WE_SettingsUI_BuildLanguage( client, screen );
    return WE_SettingsUI_BuildRoot( client, screen );
}

void WE_SettingsUI_Act( Client @client, const String &in node, const String &in params,
    int page, const String &in action, WE_UI_Transition @transition )
{
    if ( !WE_SettingsUI_HasAccess( client ) )
    {
        transition.Done();
        return;
    }

    if ( node != "language" )
    {
        if ( action == "language" )
            transition.Go( "language", "", 1 );
        return;
    }

    if ( action == "back" )
    {
        transition.Go( "root", "", 1 );
        return;
    }

    String desired = "";
    if ( action == "set en" )
        desired = "en";
    else if ( action == "set de" )
        desired = "de";
    else if ( action == "set default" )
        desired = "";
    else
        return;

    if ( !WE_Settings_SetLanguage( client, desired ) )
    {
        transition.Redraw( WE_Theme_Color( "error" )
            + WE_T( WE_I18N_STORAGE_FAILED ) );
        return;
    }

    // Apply the new preference to the rest of this request so the confirmation
    // and redraw are in the newly selected language.
    WE_I18n_RefreshClient( client );
    transition.Redraw( WE_Theme_Color( "success" )
        + WE_T( WE_I18N_SETTINGS_UPDATED ) );
}

bool WE_Cmd_Settings( Client @client, const String &argsString, int argc )
{
    WE_UI_OpenRoot( client, WE_SETTINGS_UI_PROVIDER );
    return true;
}

void WE_SettingsUI_Register()
{
    WE_Cmds_Add( "we_settings", "", WE_I18N_CMD_SETTINGS_DESC, false,
        @WE_Cmd_Settings );
    WE_UI_RegisterProvider( WE_SETTINGS_UI_PROVIDER, WE_UI_KIND_USER,
        @WE_SettingsUI_Build, @WE_SettingsUI_Act, @WE_SettingsUI_Authorize );
}
