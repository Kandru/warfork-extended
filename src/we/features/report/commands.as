// Public report command and kill hint — validates a report and passes it to
// the report log. The command is player-facing and therefore not part of admin.

bool WE_Cmd_Report( Client @client, const String &argsString, int argc )
{
    if ( we_feature_report.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_REPORT_DISABLED ) + "\n" );
        return true;
    }

    if ( argsString.getToken( 1 ).len() == 0 )
    {
        WE_Print( client, WE_T( WE_I18N_REPORT_USAGE ) + "\n" );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_REPORT_USAGE ), true, true );
    if ( @target == null )
        return true;
    if ( !WE_RequireNotSelf( client, target ) )
        return true;

    if ( WE_Report_OnCooldown( client ) )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_REPORT_COOLDOWN ) + "\n" );
        return true;
    }

    String reason = WE_Trim( WE_SanitizeReason( WE_JoinArgs( argsString, 1, argc ) ) );
    if ( reason.len() == 0 )
    {
        WE_Print( client, WE_T( WE_I18N_REPORT_USAGE ) + "\n" );
        return true;
    }
    if ( reason.len() < WE_REPORT_REASON_MIN_LEN )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_REPORT_REASON_SHORT ) + "\n" );
        return true;
    }

    if ( !WE_Report_Add( client, target, reason ) )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_REPORT_FAILED ) + "\n" );
        return true;
    }

    WE_Reply reply;
    reply.AddLine( WE_Theme_Color( "success" )
        + WE_T( WE_I18N_REPORT_FILED, WE_ClientDisplayName( target ) ) );
    reply.AddLine( WE_T( WE_I18N_REPORT_REASON, reason ) );
    reply.AddLine( WE_T( WE_I18N_REPORT_REVIEW ) );
    reply.Send( client );

    WE_LocalizedText chat( WE_I18N_REPORT_CHAT, WE_StripColors( client.name ),
        WE_ClientDisplayName( target ), S_COLOR_CYAN + reason );
    WE_Localized_ChatAll( null, S_COLOR_YELLOW + "[WE] " + S_COLOR_WHITE,
        chat, "\n" );
    return true;
}

void WE_Report_OnKill( Client @attackerClient, const String &args )
{
    if ( @attackerClient == null )
        return;

    int victimEntNum = args.getToken( 0 ).toInt();
    Entity @victimEnt = @G_GetEntity( victimEntNum );
    if ( @victimEnt == null || @victimEnt.client == null )
        return;

    Client @victim = @victimEnt.client;
    if ( attackerClient.playerNum == victim.playerNum )
        return;

    String body = WE_Theme_Color( "body" );
    String accent = WE_Theme_Color( "accent" );
    WE_LocalizedText hint( WE_I18N_REPORT_DEATH_HINT,
        accent + "/report " + attackerClient.playerNum + body,
        WE_StripColors( attackerClient.name ) );
    WE_Localized_Print( victim, "", hint, "\n" );
}

void WE_Report_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( we_feature_report.integer != 1 )
        return;
    if ( score_event != "kill" )
        return;

    WE_Report_OnKill( client, args );
}

void WE_Report_Register()
{
    WE_Hooks_AddScoreEventAfter( @WE_Report_OnScoreEvent );
    WE_Cmds_AddEx( "we_report", "<userid> <reason>", WE_I18N_CMD_REPORT_DESC, false, @WE_Cmd_Report, "report" );
    WE_Cmds_AddAlias( "report", @WE_Cmd_Report );
}
