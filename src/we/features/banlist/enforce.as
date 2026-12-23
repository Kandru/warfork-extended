// Ban-list enforcement — kicks matching SteamIDs on join and periodically
// refreshes the cached list so bans added by another server take effect.
// Records and migration live in store.as; console commands live in admin.

void WE_BanList_CheckClient( Client @client )
{
    if ( @client == null )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;
    if ( !WE_BanList_IsSteamBanned( steamid ) )
        return;

    WE_KickClient( client, "banned" );
}

void WE_BanList_Think()
{
    if ( !WE_BanList_Enabled() )
        return;

    if ( weBanListNextReload < levelTime )
    {
        WE_BanList_Reload();
        weBanListNextReload = levelTime + WE_BANLIST_RELOAD_INTERVAL_MS;
    }

    if ( weBanListCount == 0 )
        return;

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null )
            continue;
        if ( client.state() <= CS_CONNECTING )
            continue;
        WE_BanList_CheckClient( client );
    }
}

void WE_BanList_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( !WE_BanList_Enabled() )
        return;
    if ( score_event != "enterGame" )
        return;
    WE_BanList_CheckClient( client );
}

void WE_BanList_Init()
{
    if ( !WE_BanList_Enabled() )
        return;
    WE_BanList_Reload();
    weBanListNextReload = levelTime + WE_BANLIST_RELOAD_INTERVAL_MS;
}

void WE_BanList_Register()
{
    WE_Hooks_AddThinkAfter( @WE_BanList_Think );
    WE_Hooks_AddScoreEventAfter( @WE_BanList_OnScoreEvent );
}
