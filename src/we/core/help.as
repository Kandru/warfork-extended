void WE_Cmd_Help_AddRows( WE_Reply @reply, bool operatorOnly )
{
    if ( @reply == null )
        return;

    String who = operatorOnly ? WE_T( WE_I18N_HELP_PERM_OPERATOR )
        : WE_T( WE_I18N_HELP_PERM_EVERYONE );
    for ( int i = 0; i < weCmdCount; i++ )
    {
        if ( weCmdNames[i].len() == 0 )
            continue;
        String description = weCmdDescs[i];
        if ( weCmdDescKeys[i] >= 0 )
            description = WE_T( WE_I18nKey( weCmdDescKeys[i] ) );
        if ( description.len() == 0 )
            continue;
        if ( weCmdOperatorOnly[i] != operatorOnly )
            continue;
        String cmdName = weCmdNames[i];
        if ( weCmdAliases[i].len() > 0 )
            cmdName += " / " + weCmdAliases[i];
        reply.TableAddRow();
        reply.TableSet( 0, WE_Theme_Color( "accent" ) + cmdName );
        reply.TableSet( 1, weCmdParams[i] );
        reply.TableSet( 2, description );
        reply.TableSet( 3, who );
    }
}

bool WE_Cmd_Help( Client @client, const String &argsString, int argc )
{
    WE_Reply reply;
    reply.AddTitle( WE_T( WE_I18N_TITLE_COMMANDS ) );
    reply.TableHeader4( WE_T( WE_I18N_HELP_COL_COMMAND ), WE_T( WE_I18N_HELP_COL_PARAMS ),
        WE_T( WE_I18N_HELP_COL_DESC ), WE_T( WE_I18N_HELP_COL_PERM ) );
    WE_Cmd_Help_AddRows( reply, false );
    WE_Cmd_Help_AddRows( reply, true );
    reply.Send( client );
    return true;
}

void WE_CoreCmds_Register()
{
    WE_Cmds_Add( "we_help", "", WE_I18N_CMD_HELP_DESC, false, @WE_Cmd_Help );
}
