// Admin console feature — the single registration point for operator commands.
// Handlers own command syntax, target lookup, and user-facing replies only.
// Privilege is enforced once by the command registry; feature enablement and
// domain validation happen in the owning feature API before storage is touched.

bool WE_Cmd_Kick( Client @client, const String &argsString, int argc )
{
    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_KICK_USAGE ), true, false );
    if ( @target == null )
        return true;
    if ( !WE_RequireNotSelf( client, target ) )
        return true;

    String reason = WE_SanitizeReason( WE_JoinArgs( argsString, 1, argc ) );
    if ( reason.len() == 0 )
        reason = WE_T( WE_I18N_NO_REASON );

    WE_KickClient( target, reason );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_KICK_DONE ) + "\n" );
    return true;
}

void WE_Cmd_Ban_PrintTargets( Client @client )
{
    WE_Reply reply;
    reply.AddLine( WE_T( WE_I18N_BAN_USAGE ) );
    WE_Reply_AddPlayers( reply, true, false );
    if ( WE_RecentDisconnects_LoadListed() <= 0 )
    {
        reply.AddTitle( WE_T( WE_I18N_TITLE_RECENT ) );
        reply.AddLine( WE_T( WE_I18N_RECENT_DISCONNECTS_NONE ) );
    }
    else
    {
        WE_Reply_AddRecentDisconnects( reply );
    }
    reply.Send( client );
}

bool WE_Cmd_Ban_ApplySteam( Client @client, const String &in steamid, const String &in reason )
{
    if ( !WE_ValidSteamId( steamid ) )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_BAN_NO_STEAM ) + "\n" );
        return true;
    }

    String actorSteam = WE_SteamId( client );
    if ( actorSteam.len() > 0 && actorSteam == steamid )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_NO_SELF ) + "\n" );
        return true;
    }

    String name = "";
    String clan = "";
    String data;
    if ( WE_UserLoad( steamid, data ) )
    {
        name = WE_DocGet( data, "name" );
        clan = WE_DocGet( data, "clan" );
    }

    WE_BanList_Reload();
    int addResult = WE_BanList_AddSteam( client, steamid, name, clan, reason );
    if ( addResult == WE_BANLIST_ADD_FULL )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_BAN_FULL ) + "\n" );
        return true;
    }
    if ( addResult != WE_BANLIST_ADD_OK && addResult != WE_BANLIST_ADD_EXISTS )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_STORAGE_FAILED ) + "\n" );
        return true;
    }

    Client @online = @WE_FindClientBySteamId( steamid );
    if ( @online != null )
    {
        WE_LocalizedText notify( WE_I18N_BAN_NOTIFY, S_COLOR_WHITE + reason );
        WE_Localized_Print( online, WE_Theme_Color( "error" ), notify, "\n" );
        WE_KickClient( online, reason );
    }

    WE_Print( client, WE_Theme_Color( "success" )
            + WE_T( WE_I18N_BAN_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_Ban_ApplyClient( Client @client, Client @target, const String &in reason )
{
    if ( !WE_RequireNotSelf( client, target ) )
        return true;
    if ( WE_SteamId( target ).len() == 0 )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_BAN_NO_STEAM ) + "\n" );
        return true;
    }

    WE_BanList_Reload();
    int addResult = WE_BanList_Add( client, target, reason );
    if ( addResult == WE_BANLIST_ADD_FULL )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_BAN_FULL ) + "\n" );
        return true;
    }
    if ( addResult != WE_BANLIST_ADD_OK && addResult != WE_BANLIST_ADD_EXISTS )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_STORAGE_FAILED ) + "\n" );
        return true;
    }

    WE_LocalizedText notify( WE_I18N_BAN_NOTIFY, S_COLOR_WHITE + reason );
    WE_Localized_Print( target, WE_Theme_Color( "error" ), notify, "\n" );
    WE_KickClient( target, reason );
    WE_Print( client, WE_Theme_Color( "success" )
            + WE_T( WE_I18N_BAN_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_Ban( Client @client, const String &argsString, int argc )
{
    if ( !WE_BanList_Enabled() )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_BAN_DISABLED ) + "\n" );
        return true;
    }

    String query = argsString.getToken( 0 );
    if ( query.len() == 0 )
    {
        WE_Cmd_Ban_PrintTargets( client );
        return true;
    }

    String reason = WE_SanitizeReason( WE_JoinArgs( argsString, 1, argc ) );
    if ( reason.len() == 0 )
        reason = WE_T( WE_I18N_NO_REASON );

    // Recent offline slot ids start at 900.
    if ( query.isNumerical() )
    {
        int listId = query.toInt();
        if ( listId >= WE_RECENT_ID_BASE )
        {
            WE_RecentDisconnects_LoadListed();
            String recentById = WE_RecentDisconnects_SteamIdByListId( listId );
            if ( recentById.len() > 0 )
                return WE_Cmd_Ban_ApplySteam( client, recentById, reason );
            WE_Cmd_Ban_PrintTargets( client );
            return true;
        }
    }

    Client @target = @WE_FindClient( query, true );
    if ( @target != null )
        return WE_Cmd_Ban_ApplyClient( client, target, reason );

    if ( WE_ClientQueryAmbiguous( query, true ) )
    {
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_PLAYER_AMBIGUOUS ) );
        WE_Reply_AddPlayerMatches( reply, query, true, false );
        reply.Send( client );
        return true;
    }

    Client @bySteam = @WE_FindClientBySteamIdFragment( query, true );
    String recentSteam = WE_RecentDisconnects_FindSteam( query );
    bool steamAmbiguous = WE_ClientSteamQueryAmbiguous( query, true )
        || WE_RecentDisconnects_QueryAmbiguousBy( query, false );
    if ( @bySteam != null && recentSteam.len() > 0 && WE_SteamId( bySteam ) != recentSteam )
        steamAmbiguous = true;

    if ( steamAmbiguous )
    {
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_PLAYER_AMBIGUOUS ) );
        WE_Reply_AddPlayerSteamMatches( reply, query, true, false );
        WE_Reply_AddRecentMatches( reply, query, false );
        reply.Send( client );
        return true;
    }

    if ( @bySteam != null )
        return WE_Cmd_Ban_ApplyClient( client, bySteam, reason );
    if ( recentSteam.len() > 0 )
        return WE_Cmd_Ban_ApplySteam( client, recentSteam, reason );

    String recentName = WE_RecentDisconnects_FindName( query );
    if ( recentName.len() > 0 )
        return WE_Cmd_Ban_ApplySteam( client, recentName, reason );

    if ( WE_RecentDisconnects_QueryAmbiguousBy( query, true ) )
    {
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_PLAYER_AMBIGUOUS ) );
        WE_Reply_AddRecentMatches( reply, query, true );
        reply.Send( client );
        return true;
    }

    // Offline ban by full steam_id (user file or recent list).
    if ( WE_RecentDisconnects_IsKnown( query ) )
        return WE_Cmd_Ban_ApplySteam( client, query, reason );

    WE_Cmd_Ban_PrintTargets( client );
    return true;
}

bool WE_Cmd_Unban( Client @client, const String &argsString, int argc )
{
    if ( !WE_BanList_Enabled() )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_BAN_DISABLED ) + "\n" );
        return true;
    }

    WE_BanList_Reload();
    if ( argsString == "" || !argsString.getToken( 0 ).isNumerical() )
    {
        WE_Reply reply;
        reply.AddLine( WE_T( WE_I18N_UNBAN_USAGE ) );
        WE_BanList_PrintList( reply );
        reply.Send( client );
        return true;
    }

    int index = argsString.getToken( 0 ).toInt();
    if ( index < 0 || index >= weBanListCount || weBanListSteamId[index].len() == 0 )
    {
        WE_Print( client, WE_Theme_Color( "error" )
        + WE_T( WE_I18N_UNBAN_BAD_INDEX ) + "\n" );
        return true;
    }

    if ( !WE_BanList_RemoveIndex( index ) )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_STORAGE_FAILED ) + "\n" );
        return true;
    }
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_UNBAN_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_WeaponGive( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_WEAPON_DISABLED ) + "\n" );
        return true;
    }

    Client @target = null;
    Item @item = null;
    if ( !WE_Weapon_ParseArgs( client, argsString, argc, WE_T( WE_I18N_WEAPON_GIVE_USAGE ), target, item ) )
        return true;

    WE_Weapon_Give( target, item );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_WEAPON_GIVE_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_WeaponRemove( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_WEAPON_DISABLED ) + "\n" );
        return true;
    }

    Client @target = null;
    Item @item = null;
    if ( !WE_Weapon_ParseArgs( client, argsString, argc, WE_T( WE_I18N_WEAPON_REMOVE_USAGE ), target, item ) )
        return true;

    WE_Weapon_Remove( target, item );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_WEAPON_REMOVE_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_WeaponStrip( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_WEAPON_DISABLED ) + "\n" );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_WEAPON_STRIP_USAGE ), true, true );
    if ( @target == null )
        return true;

    WE_Weapon_Strip( target );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_WEAPON_STRIP_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_Respawn( Client @client, const String &argsString, int argc )
{
    if ( we_feature_respawn.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_RESPAWN_DISABLED ) + "\n" );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_RESPAWN_USAGE ), true, true );
    if ( @target == null )
        return true;

    if ( !WE_Respawn_Apply( target ) )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_RESPAWN_SPECTATOR ) + "\n" );
        return true;
    }

    WE_LocalizedText notify( WE_I18N_RESPAWN_NOTIFY );
    WE_Localized_Print( target, WE_Theme_Color( "warn" ), notify, "\n" );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_RESPAWN_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_ChangeTeam( Client @client, const String &argsString, int argc )
{
    if ( we_feature_changeteam.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_CHANGETEAM_DISABLED ) + "\n" );
        return true;
    }

    String userTok = argsString.getToken( 0 );
    String teamTok = argsString.getToken( 1 );
    if ( userTok.len() == 0 || teamTok.len() == 0 )
    {
        WE_ChangeTeam_PrintUsage( client );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_CHANGETEAM_USAGE ), true, true );
    if ( @target == null )
    {
        WE_Reply reply;
        WE_Reply_AddTeams( reply );
        reply.Send( client );
        return true;
    }
    if ( !WE_ClientListed( target, true ) )
    {
        WE_ChangeTeam_PrintUsage( client );
        return true;
    }

    int teamId = WE_ChangeTeam_TeamFromQuery( client, teamTok );
    if ( teamId < 0 )
        return true;

    int result = WE_ChangeTeam_Apply( target, teamId );
    if ( result == WE_CHANGETEAM_SAME )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_CHANGETEAM_SAME ) + "\n" );
        return true;
    }
    if ( result != WE_CHANGETEAM_OK )
        return true;

    WE_LocalizedText notify( WE_I18N_CHANGETEAM_NOTIFY );
    WE_Localized_Print( target, WE_Theme_Color( "warn" ), notify, "\n" );
    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_CHANGETEAM_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_AwardGive( Client @client, const String &argsString, int argc )
{
    if ( we_feature_awards.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_AWARDS_DISABLED ) + "\n" );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_AWARD_GIVE_USAGE ), true, true );
    if ( @target == null )
        return true;

    String id = argsString.getToken( 1 );
    if ( id.len() == 0 )
    {
        WE_Print( client, WE_T( WE_I18N_AWARD_GIVE_USAGE ) + "\n" );
        return true;
    }

    int result = WE_Awards_AdminGrant( target, id );
    if ( result == WE_AWARD_ADMIN_NO_STEAM )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_AWARDS_NO_STEAM ) + "\n" );
        return true;
    }
    if ( result != WE_AWARD_ADMIN_OK )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_AWARD_UNKNOWN ) + "\n" );
        return true;
    }

    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_AWARD_GIVE_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_AwardRemove( Client @client, const String &argsString, int argc )
{
    if ( we_feature_awards.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_AWARDS_DISABLED ) + "\n" );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_T( WE_I18N_AWARD_REMOVE_USAGE ), true, true );
    if ( @target == null )
        return true;

    String id = argsString.getToken( 1 );
    if ( id.len() == 0 )
    {
        WE_Print( client, WE_T( WE_I18N_AWARD_REMOVE_USAGE ) + "\n" );
        return true;
    }

    int result = WE_Awards_AdminRemove( target, id );
    if ( result == WE_AWARD_ADMIN_NO_STEAM )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_AWARDS_NO_STEAM ) + "\n" );
        return true;
    }
    if ( result == WE_AWARD_ADMIN_UNKNOWN )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_AWARD_UNKNOWN ) + "\n" );
        return true;
    }
    if ( result == WE_AWARD_ADMIN_NONE )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_AWARD_REMOVE_NONE ) + "\n" );
        return true;
    }
    if ( result != WE_AWARD_ADMIN_OK )
        return true;

    WE_Print( client, WE_Theme_Color( "success" )
        + WE_T( WE_I18N_AWARD_REMOVE_DONE ) + "\n" );
    return true;
}

bool WE_Cmd_AdminMenu( Client @client, const String &argsString, int argc )
{
    if ( !WE_IsOperator( client ) )
    {
        WE_Print( client, WE_Theme_Color( "error" )
            + WE_T( WE_I18N_ADMIN_REQUIRED ) + "\n" );
        return true;
    }
    WE_UI_OpenRoot( client, "admin" );
    return true;
}

bool WE_Cmd_Users( Client @client, const String &argsString, int argc )
{
    WE_Reply reply;
    WE_Reply_AddPlayers( reply, true, true );
    reply.Send( client );
    return true;
}

void WE_Admin_Register()
{
    WE_Cmds_Add( "we_users", "", WE_I18N_CMD_USERS_DESC, true, @WE_Cmd_Users );
    WE_Cmds_Add( "we_kick", "<userid> [reason]", WE_I18N_CMD_KICK_DESC, true, @WE_Cmd_Kick );
    WE_Cmds_Add( "we_ban", "<userid|name|steam_id> [reason]", WE_I18N_CMD_BAN_DESC, true, @WE_Cmd_Ban );
    WE_Cmds_Add( "we_unban", "[index]", WE_I18N_CMD_UNBAN_DESC, true, @WE_Cmd_Unban );
    WE_Cmds_Add( "we_weaponGive", "<userid> <weaponid>", WE_I18N_CMD_WEAPON_GIVE_DESC, true, @WE_Cmd_WeaponGive );
    WE_Cmds_Add( "we_weaponRemove", "<userid> <weaponid>", WE_I18N_CMD_WEAPON_REMOVE_DESC, true, @WE_Cmd_WeaponRemove );
    WE_Cmds_Add( "we_weaponStrip", "<userid>", WE_I18N_CMD_WEAPON_STRIP_DESC, true, @WE_Cmd_WeaponStrip );
    WE_Cmds_Add( "we_respawn", "<userid>", WE_I18N_CMD_RESPAWN_DESC, true, @WE_Cmd_Respawn );
    WE_Cmds_Add( "we_changeteam", "<userid> <team>", WE_I18N_CMD_CHANGETEAM_DESC, true, @WE_Cmd_ChangeTeam );
    WE_Cmds_Add( "we_awardGive", "<userid> <award_id>", WE_I18N_CMD_AWARD_GIVE_DESC, true, @WE_Cmd_AwardGive );
    WE_Cmds_Add( "we_awardRemove", "<userid> <award_id>", WE_I18N_CMD_AWARD_REMOVE_DESC, true, @WE_Cmd_AwardRemove );
    WE_Cmds_Add( "we_admin", "", WE_I18N_CMD_ADMIN_DESC, true, @WE_Cmd_AdminMenu );
}
