bool WE_IsOperator( Client @client )
{
    if ( @client == null )
        return false;
    if ( client.isOperator )
        return true;
    return WE_IsListedOperator( client );
}

bool WE_RequireOperator( Client @client )
{
    if ( WE_IsOperator( client ) )
        return true;
    WE_Print( client, WE_Theme_Color( "error" )
        + WE_T( WE_I18N_ADMIN_REQUIRED ) + "\n" );
    return false;
}

bool WE_RequireNotSelf( Client @actor, Client @target )
{
    if ( @actor == null || @target == null )
        return true;
    if ( actor.playerNum != target.playerNum )
        return true;
    WE_Print( actor, WE_Theme_Color( "error" )
        + WE_T( WE_I18N_NO_SELF ) + "\n" );
    return false;
}

void WE_ExecServer( const String &in cmd )
{
    G_CmdExecute( cmd );
}

void WE_KickClient( Client @client, const String &in reason )
{
    if ( @client == null )
        return;
    if ( reason.len() > 0 )
    {
        WE_LocalizedText notify( WE_I18N_KICK_NOTIFY, S_COLOR_WHITE + reason );
        WE_Localized_Print( client, WE_Theme_Color( "error" ), notify, "\n" );
    }
    WE_ExecServer( "kick " + client.playerNum + "\n" );
}
