// Startup is split: Register() wires hooks/commands without touching engine
// state; Init_After() runs once the wrapped gametype has initialized.
void WE_Init()
{
    WE_I18n_Init();
    WE_Layout_Init();
    WE_Locks_Register();
    WE_Theme_Init();
    WE_CoreCmds_Register();
    WE_UI_Init();
    WE_Users_Register();
    WE_Settings_Register();
    WE_Operators_Register();
    WE_BanList_Register();
    WE_Awards_Register();
    WE_Awards_RegisterCmds();
    WE_Stats_Register();
    WE_Stats_RegisterCmds();
    WE_Report_Register();
    WE_Welcome_Register();
    WE_OpAnnounce_Register();
    WE_Clan_Register();
    WE_NickBan_Register();
    WE_Startmap_Register();
    WE_Admin_Register();
    WE_AdminUI_Register();
    WE_SettingsUI_Register();
    WE_MapVote_Register();
    WE_UI_Register();
    // Last, so shutdown stamps disconnect data before the final storage flush.
    WE_Store_Register();
}

// Preload fixed documents at map start. Discoverable player documents are
// loaded by their owning feature inits (stats index/players at map start and
// user profiles when a player joins).
void WE_Preload_OnMapStart()
{
    WE_Store_ClearCache();
    WE_Store_Preload( WE_ThemePath() );
    WE_Store_Preload( WE_AwardsPath() );
    WE_Store_Preload( WE_OperatorsGlobalPath() );
    WE_Store_Preload( WE_BanListPath() );
    WE_Store_Preload( WE_RecentDisconnectsPath() );
    WE_Store_Preload( WE_StatsIndexPath() );
}

void WE_Init_After()
{
    WE_Preload_OnMapStart();
    WE_Cmds_RegisterEngine();
    WE_Users_Init();
    WE_Operators_Init();
    WE_BanList_Init();
    WE_Awards_Init();
    WE_Stats_Init();
    G_Print( "warfork-extended " + WE_VERSION + " initialized\n" );
    G_Print( "WE storage server id: " + WE_Layout_ServerId() + "\n" );
}
