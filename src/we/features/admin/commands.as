// Admin console feature — the single registration point for operator commands.
// Handlers own command syntax, target lookup, and user-facing replies only.
// Privilege is enforced once by the command registry; feature enablement and
// domain validation happen in the owning feature API before storage is touched.

bool WE_Cmd_Kick( Client @client, const String &argsString, int argc )
{
    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_KICK_USAGE, true, false );
    if ( @target == null )
        return true;
    if ( !WE_RequireNotSelf( client, target ) )
        return true;

    String reason = WE_SanitizeReason( WE_JoinArgs( argsString, 1, argc ) );
    if ( reason.len() == 0 )
        reason = WE_MSG_NO_REASON;

    WE_KickClient( target, reason );
    WE_Print( client, WE_MSG_KICK_DONE );
    return true;
}

void WE_Cmd_Ban_PrintTargets( Client @client )
{
    WE_Reply reply;
    reply.AddLine( WE_MSG_BAN_USAGE );
    WE_Reply_AddPlayers( reply, true, false );
    if ( WE_RecentDisconnects_LoadListed() <= 0 )
    {
        reply.AddTitle( WE_MSG_TITLE_RECENT );
        reply.AddLine( WE_MSG_RECENT_DISCONNECTS_NONE );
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
        WE_Print( client, WE_MSG_BAN_NO_STEAM );
        return true;
    }

    String actorSteam = WE_SteamId( client );
    if ( actorSteam.len() > 0 && actorSteam == steamid )
    {
        WE_Print( client, WE_MSG_NO_SELF );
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
        WE_Print( client, WE_MSG_BAN_FULL );
        return true;
    }
    if ( addResult != WE_BANLIST_ADD_OK && addResult != WE_BANLIST_ADD_EXISTS )
    {
        WE_Print( client, WE_MSG_STORAGE_FAILED );
        return true;
    }

    Client @online = @WE_FindClientBySteamId( steamid );
    if ( @online != null )
    {
        WE_Print( online, WE_MSG_BAN_NOTIFY_PREFIX + reason + "\n" );
        WE_KickClient( online, reason );
    }

    WE_Print( client, WE_MSG_BAN_DONE );
    return true;
}

bool WE_Cmd_Ban_ApplyClient( Client @client, Client @target, const String &in reason )
{
    if ( !WE_RequireNotSelf( client, target ) )
        return true;
    if ( WE_SteamId( target ).len() == 0 )
    {
        WE_Print( client, WE_MSG_BAN_NO_STEAM );
        return true;
    }

    WE_BanList_Reload();
    int addResult = WE_BanList_Add( client, target, reason );
    if ( addResult == WE_BANLIST_ADD_FULL )
    {
        WE_Print( client, WE_MSG_BAN_FULL );
        return true;
    }
    if ( addResult != WE_BANLIST_ADD_OK && addResult != WE_BANLIST_ADD_EXISTS )
    {
        WE_Print( client, WE_MSG_STORAGE_FAILED );
        return true;
    }

    WE_Print( target, WE_MSG_BAN_NOTIFY_PREFIX + reason + "\n" );
    WE_KickClient( target, reason );
    WE_Print( client, WE_MSG_BAN_DONE );
    return true;
}

bool WE_Cmd_Ban( Client @client, const String &argsString, int argc )
{
    if ( !WE_BanList_Enabled() )
    {
        WE_Print( client, WE_MSG_BAN_DISABLED );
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
        reason = WE_MSG_NO_REASON;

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
        reply.AddLine( WE_MSG_PLAYER_AMBIGUOUS );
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
        reply.AddLine( WE_MSG_PLAYER_AMBIGUOUS );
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
        reply.AddLine( WE_MSG_PLAYER_AMBIGUOUS );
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
        WE_Print( client, WE_MSG_BAN_DISABLED );
        return true;
    }

    WE_BanList_Reload();
    if ( argsString == "" || !argsString.getToken( 0 ).isNumerical() )
    {
        WE_Reply reply;
        reply.AddLine( WE_MSG_UNBAN_USAGE );
        WE_BanList_PrintList( reply );
        reply.Send( client );
        return true;
    }

    int index = argsString.getToken( 0 ).toInt();
    if ( index < 0 || index >= weBanListCount || weBanListSteamId[index].len() == 0 )
    {
        WE_Print( client, WE_MSG_UNBAN_BAD_INDEX );
        return true;
    }

    if ( !WE_BanList_RemoveIndex( index ) )
    {
        WE_Print( client, WE_MSG_STORAGE_FAILED );
        return true;
    }
    WE_Print( client, WE_MSG_UNBAN_DONE );
    return true;
}

bool WE_Cmd_WeaponGive( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_MSG_WEAPON_DISABLED );
        return true;
    }

    Client @target = null;
    Item @item = null;
    if ( !WE_Weapon_ParseArgs( client, argsString, argc, WE_MSG_WEAPON_GIVE_USAGE, target, item ) )
        return true;

    WE_Weapon_Give( target, item );
    WE_Print( client, WE_MSG_WEAPON_GIVE_DONE );
    return true;
}

bool WE_Cmd_WeaponRemove( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_MSG_WEAPON_DISABLED );
        return true;
    }

    Client @target = null;
    Item @item = null;
    if ( !WE_Weapon_ParseArgs( client, argsString, argc, WE_MSG_WEAPON_REMOVE_USAGE, target, item ) )
        return true;

    WE_Weapon_Remove( target, item );
    WE_Print( client, WE_MSG_WEAPON_REMOVE_DONE );
    return true;
}

bool WE_Cmd_WeaponStrip( Client @client, const String &argsString, int argc )
{
    if ( we_feature_weapon.integer != 1 )
    {
        WE_Print( client, WE_MSG_WEAPON_DISABLED );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_WEAPON_STRIP_USAGE, true, true );
    if ( @target == null )
        return true;

    WE_Weapon_Strip( target );
    WE_Print( client, WE_MSG_WEAPON_STRIP_DONE );
    return true;
}

bool WE_Cmd_Respawn( Client @client, const String &argsString, int argc )
{
    if ( we_feature_respawn.integer != 1 )
    {
        WE_Print( client, WE_MSG_RESPAWN_DISABLED );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_RESPAWN_USAGE, true, true );
    if ( @target == null )
        return true;

    if ( !WE_Respawn_Apply( target ) )
    {
        WE_Print( client, WE_MSG_RESPAWN_SPECTATOR );
        return true;
    }

    WE_Print( target, WE_MSG_RESPAWN_NOTIFY );
    WE_Print( client, WE_MSG_RESPAWN_DONE );
    return true;
}

bool WE_Cmd_ChangeTeam( Client @client, const String &argsString, int argc )
{
    if ( we_feature_changeteam.integer != 1 )
    {
        WE_Print( client, WE_MSG_CHANGETEAM_DISABLED );
        return true;
    }

    String userTok = argsString.getToken( 0 );
    String teamTok = argsString.getToken( 1 );
    if ( userTok.len() == 0 || teamTok.len() == 0 )
    {
        WE_ChangeTeam_PrintUsage( client );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_CHANGETEAM_USAGE, true, true );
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
        WE_Print( client, WE_MSG_CHANGETEAM_SAME );
        return true;
    }
    if ( result != WE_CHANGETEAM_OK )
        return true;

    WE_Print( target, WE_MSG_CHANGETEAM_NOTIFY );
    WE_Print( client, WE_MSG_CHANGETEAM_DONE );
    return true;
}

bool WE_Cmd_AwardGive( Client @client, const String &argsString, int argc )
{
    if ( we_feature_awards.integer != 1 )
    {
        WE_Print( client, WE_MSG_AWARDS_DISABLED );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_AWARD_GIVE_USAGE, true, true );
    if ( @target == null )
        return true;

    String id = argsString.getToken( 1 );
    if ( id.len() == 0 )
    {
        WE_Print( client, WE_MSG_AWARD_GIVE_USAGE );
        return true;
    }

    int result = WE_Awards_AdminGrant( target, id );
    if ( result == WE_AWARD_ADMIN_NO_STEAM )
    {
        WE_Print( client, WE_MSG_AWARDS_NO_STEAM );
        return true;
    }
    if ( result != WE_AWARD_ADMIN_OK )
    {
        WE_Print( client, WE_MSG_AWARD_UNKNOWN );
        return true;
    }

    WE_Print( client, WE_MSG_AWARD_GIVE_DONE );
    return true;
}

bool WE_Cmd_AwardRemove( Client @client, const String &argsString, int argc )
{
    if ( we_feature_awards.integer != 1 )
    {
        WE_Print( client, WE_MSG_AWARDS_DISABLED );
        return true;
    }

    Client @target = @WE_ClientFromArg( client, argsString, WE_MSG_AWARD_REMOVE_USAGE, true, true );
    if ( @target == null )
        return true;

    String id = argsString.getToken( 1 );
    if ( id.len() == 0 )
    {
        WE_Print( client, WE_MSG_AWARD_REMOVE_USAGE );
        return true;
    }

    int result = WE_Awards_AdminRemove( target, id );
    if ( result == WE_AWARD_ADMIN_NO_STEAM )
    {
        WE_Print( client, WE_MSG_AWARDS_NO_STEAM );
        return true;
    }
    if ( result == WE_AWARD_ADMIN_UNKNOWN )
    {
        WE_Print( client, WE_MSG_AWARD_UNKNOWN );
        return true;
    }
    if ( result == WE_AWARD_ADMIN_NONE )
    {
        WE_Print( client, WE_MSG_AWARD_REMOVE_NONE );
        return true;
    }
    if ( result != WE_AWARD_ADMIN_OK )
        return true;

    WE_Print( client, WE_MSG_AWARD_REMOVE_DONE );
    return true;
}

bool WE_Cmd_AdminMenu( Client @client, const String &argsString, int argc )
{
    if ( !WE_IsOperator( client ) )
    {
        WE_Print( client, WE_MSG_ADMIN_REQUIRED );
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
    WE_Cmds_Add( "we_users", "", "List connected players", true, @WE_Cmd_Users );
    WE_Cmds_Add( "we_kick", "<userid> [reason]", "Kick a player", true, @WE_Cmd_Kick );
    WE_Cmds_Add( "we_ban", "<userid|name|steam_id> [reason]", "Ban a player", true, @WE_Cmd_Ban );
    WE_Cmds_Add( "we_unban", "[index]", "Unban a player", true, @WE_Cmd_Unban );
    WE_Cmds_Add( "we_weaponGive", "<userid> <weaponid>", "Give an item", true, @WE_Cmd_WeaponGive );
    WE_Cmds_Add( "we_weaponRemove", "<userid> <weaponid>", "Remove an item", true, @WE_Cmd_WeaponRemove );
    WE_Cmds_Add( "we_weaponStrip", "<userid>", "Strip all weapons and ammo", true, @WE_Cmd_WeaponStrip );
    WE_Cmds_Add( "we_respawn", "<userid>", "Force-respawn a player", true, @WE_Cmd_Respawn );
    WE_Cmds_Add( "we_changeteam", "<userid> <team>", "Move player to a team", true, @WE_Cmd_ChangeTeam );
    WE_Cmds_Add( "we_awardGive", "<userid> <award_id>", "Grant a catalog award", true, @WE_Cmd_AwardGive );
    WE_Cmds_Add( "we_awardRemove", "<userid> <award_id>", "Remove one award count", true, @WE_Cmd_AwardRemove );
    WE_Cmds_Add( "we_admin", "", "Open the operator menu", true, @WE_Cmd_AdminMenu );
}
