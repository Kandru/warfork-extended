// Welcome message — themed first-join hint for players with a valid SteamID.
// Hooks only; no command or persistent state.

void WE_Welcome_OnEnterGame( Client @client )
{
    if ( we_feature_welcome.integer != 1 )
        return;
    if ( @client == null )
        return;
    if ( WE_SteamId( client ).len() == 0 )
        return;

    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return;

    String body = WE_Theme_Color( "body" );
    String accent = WE_Theme_Color( "accent" );
    WE_LocalizedText welcome( WE_I18N_WELCOME, WE_StripColors( client.name ),
        accent + "we_help" + body );
    WE_Localized_Chat( client, WE_Theme_Prefix(), welcome, "\n" );
}

void WE_Welcome_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( score_event != "enterGame" )
        return;
    WE_Welcome_OnEnterGame( client );
}

void WE_Welcome_Register()
{
    WE_Hooks_AddScoreEventAfter( @WE_Welcome_OnScoreEvent );
}
