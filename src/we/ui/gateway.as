// Single admission gate for framework screens and instrumented native menus.

void WE_UI_PrintLine( Client @client, const String &in text )
{
    if ( @client == null || text.len() == 0 )
        return;
    String msg = text;
    if ( msg.substr( msg.len() - 1, 1 ) != "\n" )
        msg += "\n";
    WE_Print( client, msg );
}

void WE_UI_DebugAction( Client @client, const String &in detail )
{
    if ( we_debug.integer != 1 )
        return;
    int num = -1;
    if ( @client != null )
        num = client.playerNum;
    G_Print( "WE UI action denied for client " + num + ": " + detail + "\n" );
}

// Provider authorization is mandatory and fail-closed. Providers return a
// user-facing reason on denial without printing it themselves, so callers can
// decide whether the denial is visible (interactive action) or silent
// (opportunistic menu offer).
bool WE_UI_ProviderAuthorized( WE_UI_Provider @provider, Client @client, const String &in node,
    const String &in params, const String &in action, bool explainDenied )
{
    if ( @provider == null || @client == null )
        return false;

    String reason = "";
    if ( @provider.authorize != null
        && provider.authorize( client, node, params, action, reason ) )
        return true;
    if ( !explainDenied )
        return false;
    if ( reason.len() == 0 )
        reason = WE_T( WE_I18N_UI_ACTION_DENIED );
    WE_UI_PrintLine( client, reason );
    return false;
}

// A native command is treated as a gateable menu only when it is exactly one
// top-level "mecu" command (possibly with a trailing newline). Compound
// commands and commands containing top-level separators pass through untouched
// so denial can never suppress unrelated actions.
bool WE_UI_IsPureMecuCommand( const String &in raw )
{
    String text = raw;
    // Trim surrounding whitespace/newlines.
    while ( text.len() > 0 )
    {
        String first = text.substr( 0, 1 );
        if ( first != " " && first != "\t" && first != "\n" && first != "\r" )
            break;
        text = text.substr( 1 );
    }
    while ( text.len() > 0 )
    {
        String last = text.substr( text.len() - 1, 1 );
        if ( last != " " && last != "\t" && last != "\n" && last != "\r" )
            break;
        text = text.substr( 0, text.len() - 1 );
    }
    if ( text.len() < 4 || text.substr( 0, 4 ) != "mecu" )
        return false;
    if ( text.len() > 4 )
    {
        String next = text.substr( 4, 1 );
        if ( next != " " && next != "\t" )
            return false;
    }

    bool quoted = false;
    bool escaped = false;
    for ( uint i = 0; i < text.len(); i++ )
    {
        String ch = text.substr( i, 1 );
        if ( escaped )
        {
            escaped = false;
            continue;
        }
        if ( ch == "\\" && quoted )
        {
            escaped = true;
            continue;
        }
        if ( ch == "\"" )
        {
            quoted = !quoted;
            continue;
        }
        if ( quoted )
            continue;
        if ( ch == ";" || ch == "\n" || ch == "\r" )
            return false;
    }
    return !quoted;
}

int WE_UI_OpenProviderExInner( Client @client, const String &in providerId, const String &in node,
    const String &in params, int page, bool explainDenied )
{
    if ( @client == null )
        return 0;
    WE_UI_Provider@ provider = @WE_UI_FindProvider( providerId );
    if ( @provider == null )
        return 0;
    if ( !WE_UI_PolicyAllows( provider.id, provider.kind ) )
    {
        if ( explainDenied )
            WE_UI_PrintLine( client, WE_UI_PolicyReason() );
        return 0;
    }
    if ( !WE_UI_ProviderAuthorized( provider, client, node, params, "", explainDenied ) )
        return 0;
    if ( @client == null )
        return 0;

    WE_UI_Screen@ screen = WE_UI_Screen();
    if ( !provider.build( client, node, params, page, screen ) )
        return 0;
    if ( @client == null )
        return 0;
    if ( !WE_UI_PolicyAllows( provider.id, provider.kind ) )
        return 0;
    if ( !WE_UI_ProviderAuthorized( provider, client, node, params, "", false ) )
        return 0;
    return WE_UI_SendScreen( client, provider, node, params, page, screen );
}

int WE_UI_OpenProviderEx( Client @client, const String &in providerId, const String &in node,
    const String &in params, int page, bool explainDenied )
{
    if ( @client == null )
        return 0;
    int previous = WE_I18n_EnterClient( client );
    int result = WE_UI_OpenProviderExInner( client, providerId, node, params, page, explainDenied );
    WE_I18n_Leave( previous );
    return result;
}

int WE_UI_OpenProvider( Client @client, const String &in providerId, const String &in node,
    const String &in params, int page )
{
    return WE_UI_OpenProviderEx( client, providerId, node, params, page, true );
}

int WE_UI_OpenRoot( Client @client, const String &in providerId )
{
    return WE_UI_OpenProviderEx( client, providerId, "root", "", 1, true );
}

// Called by generated/instrumented gametype code in place of a raw
// Client.execGameCommand when the command may be a mucu menu. Non-menu
// commands always pass through unchanged.
bool WE_UI_ExecGameCommand( Client @client, const String &in command, const String &in owner, int menuClass )
{
    if ( @client == null )
        return false;
    if ( !WE_UI_IsPureMecuCommand( command ) )
    {
        client.execGameCommand( command );
        return true;
    }
    if ( !WE_UI_PolicyAllows( owner, menuClass ) )
    {
        if ( we_debug.integer == 1 )
            G_Print( "WE UI denied mecu from " + owner + "\n" );
        return false;
    }
    client.execGameCommand( command );
    return true;
}

void WE_UI_ActionExpired( Client @client, const String &in detail )
{
    WE_UI_DebugAction( client, detail );
    WE_Print( client, WE_T( WE_I18N_UI_ACTION_EXPIRED ) + "\n" );
}

bool WE_UI_Cmd_ActionInner( Client @client, const String &argsString, int argc )
{
    if ( @client == null )
        return true;

    String tok = argsString.getToken( 0 );
    if ( tok.len() == 0 || tok.len() > 10 || !tok.isNumerical() )
    {
        WE_UI_ActionExpired( client, "invalid token argument" );
        return true;
    }

    WE_UI_Session@ session = WE_UI_SessionGet( client, false );
    if ( @session == null )
    {
        WE_UI_ActionExpired( client, "no session for token " + tok );
        return true;
    }

    WE_UI_Token@ token = WE_UI_TokenFind( session, tok.toInt() );
    if ( @token == null )
    {
        WE_UI_ActionExpired( client, "token not found: " + tok );
        return true;
    }

    // Tokens remain reusable so the client's native Back navigation can return
    // to an earlier screen. Debounce duplicate clicks/datagrams instead of
    // consuming the token permanently.
    const uint cooldownMs = 400;
    if ( token.used )
    {
        uint elapsed = levelTime - token.lastUsed;
        if ( elapsed < cooldownMs )
            return true;
    }
    token.used = true;
    token.lastUsed = levelTime;

    WE_UI_Provider@ provider = @WE_UI_FindProvider( token.provider );
    if ( @provider == null )
    {
        WE_UI_DebugAction( client, "provider not found: " + token.provider );
        return true;
    }

    if ( !WE_UI_PolicyAllows( provider.id, provider.kind ) )
    {
        WE_UI_PrintLine( client, WE_UI_PolicyReason() );
        return true;
    }

    // Revalidate authorization at click time: privileges may have been revoked
    // or the target state may have changed since the screen was rendered.
    if ( !WE_UI_ProviderAuthorized( provider, client, token.node, token.params,
        token.action, true ) )
    {
        WE_UI_DebugAction( client, "unauthorized provider " + provider.id
            + " node " + token.node + " action " + token.action );
        return true;
    }
    if ( @client == null )
        return true;

    WE_UI_Transition@ transition = WE_UI_Transition();
    provider.action( client, token.node, token.params, token.page, token.action, transition );
    if ( @client == null )
        return true;

    if ( transition.message.len() > 0 )
        WE_UI_PrintLine( client, transition.message );

    if ( transition.kind == WE_UI_TRANS_GO )
    {
        WE_UI_OpenProviderEx( client, provider.id, transition.node, transition.params,
            transition.page, true );
    }
    else if ( transition.kind == WE_UI_TRANS_REDRAW )
    {
        WE_UI_OpenProviderEx( client, provider.id, token.node, token.params,
            token.page, true );
    }
    return true;
}

bool WE_UI_Cmd_Action( Client @client, const String &argsString, int argc )
{
    if ( @client == null )
        return true;
    int previous = WE_I18n_EnterClient( client );
    bool handled = WE_UI_Cmd_ActionInner( client, argsString, argc );
    WE_I18n_Leave( previous );
    return handled;
}

void WE_UI_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( score_event == "disconnect" && @client != null )
        WE_UI_SessionClear( client );
}

void WE_UI_Init()
{
    WE_UI_Sessions_Init();
    WE_UI_Policy_Init();
}

void WE_UI_Register()
{
    WE_Cmds_AddAlias( WE_UI_ACTION_COMMAND, @WE_UI_Cmd_Action );
    WE_Hooks_AddScoreEventAfter( @WE_UI_OnScoreEvent );
}
