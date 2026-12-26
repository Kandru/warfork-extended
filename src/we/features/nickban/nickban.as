// Nickname-change protection — counts in-match name changes and uses the
// ban-list API after repeated warnings. Runtime counters are per client slot.

const uint WE_NICKBAN_INTERVAL = 11000;

String[] weNickBanLastNick( maxClients );
int[] weNickBanStrikes( maxClients );
uint weNickBanNextCheck = 0;

void WE_NickBan_Think()
{
    if ( we_feature_nickban.integer != 1 )
        return;
    if ( weNickBanNextCheck > levelTime )
        return;
    weNickBanNextCheck = levelTime + WE_NICKBAN_INTERVAL;

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null )
            continue;

        Entity @ent = @client.getEnt();
        if ( @ent == null )
            continue;

        String name = client.name;

        if ( client.state() < CS_SPAWNED || ent.team == TEAM_SPECTATOR )
        {
            weNickBanLastNick[i] = name;
            weNickBanStrikes[i] = 0;
            continue;
        }

        // Bots / no auth — ignore (empty steam_id).
        if ( WE_SteamId( client ).len() == 0 )
            continue;
        if ( WE_IsOperator( client ) )
        {
            weNickBanLastNick[i] = name;
            weNickBanStrikes[i] = 0;
            continue;
        }

        String last = weNickBanLastNick[i];
        if ( last.len() == 0 )
        {
            weNickBanLastNick[i] = name;
            weNickBanStrikes[i] = 0;
            continue;
        }

        if ( last == name )
        {
            weNickBanStrikes[i] = 0;
            continue;
        }

        weNickBanLastNick[i] = name;
        int strikes = weNickBanStrikes[i] + 1;
        weNickBanStrikes[i] = strikes;

        if ( strikes == 1 )
        {
            WE_LocalizedText warn( WE_I18N_NICKBAN_WARN1 );
            WE_Localized_Chat( client, WE_Theme_Prefix(), warn, "\n" );
            continue;
        }
        if ( strikes == 2 )
        {
            WE_LocalizedText warn( WE_I18N_NICKBAN_WARN2 );
            WE_Localized_Chat( client, WE_Theme_Prefix(), warn, "\n" );
            continue;
        }
        if ( strikes < 3 )
            continue;

        WE_LocalizedText notice( WE_I18N_NICKBAN_PUBLIC, WE_StripColors( name ) );
        WE_Localized_ChatAll( null, WE_Theme_Prefix(), notice, "\n" );
        String reason = WE_T( WE_I18N_NICKBAN_REASON );
        WE_BanList_Add( null, client, reason );
        WE_KickClient( client, reason );
        weNickBanStrikes[i] = 0;
    }
}

void WE_NickBan_Register()
{
    WE_Hooks_AddThinkAfter( @WE_NickBan_Think );
}
