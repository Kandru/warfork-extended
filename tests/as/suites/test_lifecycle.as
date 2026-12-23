void test_bootstrap_registers_commands_and_runs_original_init()
{
    GT_InitGametype();
    WE_Test_EqualInt( "original init called once", weFakeOrigInit, 1 );
    WE_Test_Contains( "initialized message", WE_Fake_Printed(), "warfork-extended " + WE_VERSION + " initialized" );
    WE_Test_Assert( "help registered", WE_Fake_RegisteredCommand( "we_help" ) );
    WE_Test_Assert( "report registered", WE_Fake_RegisteredCommand( "we_report" ) );
    WE_Test_Assert( "admin command registered", WE_Fake_RegisteredCommand( "we_users" ) );
    WE_Test_Assert( "stats command registered", WE_Fake_RegisteredCommand( "we_stats" ) );
}

void test_gt_command_returns_original_when_feature_unknown()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000000001", TEAM_ALPHA );
    bool handled = GT_Command( client, "not_we", "args", 1 );
    WE_Test_EqualBool( "unknown command passes through", handled, weFakeOrigCommandHandled );
    WE_Test_EqualInt( "original called", weFakeOrigCommand, 1 );
    WE_Test_EqualString( "original saw command", weFakeOrigCommandName, "not_we" );
}

void test_gt_command_intercepts_we_command()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000000001", TEAM_ALPHA );
    bool handled = GT_Command( client, "we_help", "", 0 );
    WE_Test_EqualBool( "we command handled", handled, true );
    WE_Test_EqualInt( "original not called", weFakeOrigCommand, 0 );
    WE_Test_Contains( "help reply sent", WE_Fake_Messages(), "Commands:" );
}

void test_gt_think_and_shutdown_dispatch_once()
{
    GT_InitGametype();
    GT_ThinkRules();
    WE_Test_EqualInt( "think original called", weFakeOrigThink, 1 );
    GT_Shutdown();
    WE_Test_EqualInt( "shutdown original called", weFakeOrigShutdown, 1 );
}
