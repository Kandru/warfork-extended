// Operator join announcement — reads operator identity from core/access and
// emits a themed chat line on enterGame. Controlled by its feature cvar.

void WE_OpAnnounce_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( we_feature_opannounce.integer != 1 )
        return;
    if ( score_event != "enterGame" || @client == null )
        return;
    if ( !WE_IsOperator( client ) )
        return;

    WE_LocalizedText announce( WE_I18N_OPANNOUNCE,
        WE_StripColors( client.name ) + WE_Theme_Color( "accent" ) );
    WE_Localized_ChatAll( null, WE_Theme_Prefix(), announce, "\n" );
}

void WE_OpAnnounce_Register()
{
    WE_Hooks_AddScoreEventAfter( @WE_OpAnnounce_OnScoreEvent );
}
