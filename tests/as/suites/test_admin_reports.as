void test_operator_command_gate_and_list_refresh()
{
    GT_InitGametype();
    Client @user = WE_Fake_AddClient( 0, "User", "76561198000000010", TEAM_ALPHA );
    Client @target = WE_Fake_AddClient( 1, "Target", "76561198000000011", TEAM_BETA );
    GT_Command( user, "we_kick", "1", 1 );
    WE_Test_Contains( "non-operator denied", WE_Fake_Messages(), WE_T( WE_I18N_ADMIN_REQUIRED ) );
    WE_Test_NotContains( "denied command did not kick", WE_Fake_LastCommand(), "kick" );
    weFakeOrigCommand = 0;

    we_owners.string = "bad, 76561198000000010 76561198000000099x";
    WE_Test_Assert( "listed operator recognized", WE_IsListedOperator( user ) );
    WE_Test_Assert( "invalid operator token ignored", !WE_IsListedOperator( target ) );
    WE_Test_Assert( "listed operator is operator", WE_IsOperator( user ) );
    WE_Test_Assert( "unlisted not operator", !WE_IsOperator( target ) );

    we_owners.string = "";
    Client @fresh = WE_Fake_AddClient( 2, "Fresh", "76561198000000012", TEAM_ALPHA );
    we_owners.string = "76561198000000012";
    GT_ScoreEvent( fresh, "enterGame", "" );
    WE_Test_Assert( "enterGame applies operator flag", fresh.isOperator );
    WE_Test_NotContains( "we command not forwarded", WE_Fake_LastCommand(), "we_kick" );
}

void test_admin_kick_target_resolution_and_self_guard()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000000020", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Bob", "76561198000000021", TEAM_BETA );
    Client @other = WE_Fake_AddClient( 2, "Robert", "76561198000000022", TEAM_BETA );

    GT_Command( op, "we_kick", "0", 1 );
    WE_Test_Contains( "self kick refused", WE_Fake_Messages(), WE_T( WE_I18N_NO_SELF ) );
    WE_Test_EqualInt( "nothing kicked for self", WE_Fake_LastCommandCount(), 0 );

    GT_Command( op, "we_kick", "bob rude", 2 );
    WE_Test_Contains( "kick notification sent to target", WE_Fake_Messages(), "You were kicked. Reason: ^7rude" );
    WE_Test_EqualString( "kick command targets slot", WE_Fake_LastCommand(), "kick 1\n" );
    WE_Test_Contains( "actor sees done", WE_Fake_Messages(), WE_T( WE_I18N_KICK_DONE ) );

    GT_Command( op, "we_kick", "ob", 1 );
    WE_Test_Contains( "ambiguous name reports matches", WE_Fake_Messages(), WE_T( WE_I18N_PLAYER_AMBIGUOUS ) );
    WE_Test_EqualInt( "ambiguous kick did not execute", WE_Fake_LastCommandCount(), 1 );

    GT_Command( op, "we_kick", "2", 1 );
    WE_Test_Contains( "missing reason uses default", WE_Fake_Messages(), WE_T( WE_I18N_NO_REASON ) );
    WE_Test_EqualString( "second kick issued", WE_Fake_LastCommand(), "kick 2\n" );
}

void test_ban_add_enforce_unban_and_persistence()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000000030", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Cheater", "76561198000000031", TEAM_BETA );
    target.clanName = "Evil";

    GT_Command( op, "we_ban", "1 wallhack", 2 );
    WE_Test_Contains( "ban confirmation", WE_Fake_Messages(), WE_T( WE_I18N_BAN_DONE ) );
    WE_Test_EqualInt( "ban stored in memory", weBanListCount, 1 );
    WE_Test_Assert( "ban persisted file", WE_Fake_FSExists( WE_BanListPath() ) );
    String file = WE_Fake_FSGet( WE_BanListPath() );
    WE_Test_Contains( "ban key", file, "ban_76561198000000031=" );
    WE_Test_Contains( "ban record reason escaped", file, "~wallhack\n" );
    WE_Test_Contains( "ban record actor", file, "~Op~76561198000000030~wallhack\n" );
    WE_Test_Contains( "kicked banned client", WE_Fake_Messages(), "You were banned. Reason: ^7wallhack" );
    WE_Test_EqualString( "kick command for target", WE_Fake_LastCommand(), "kick 1\n" );

    int commandsBefore = WE_Fake_LastCommandCount();
    GT_ScoreEvent( target, "enterGame", "" );
    WE_Test_EqualInt( "rejoin triggers another kick", WE_Fake_LastCommandCount(), commandsBefore + 1 );
    WE_Test_EqualString( "rejoin kick command", WE_Fake_LastCommand(), "kick 1\n" );

    GT_Command( op, "we_ban", "0 no", 2 );
    WE_Test_Contains( "cannot ban self", WE_Fake_Messages(), WE_T( WE_I18N_NO_SELF ) );

    GT_Command( op, "we_unban", "0", 1 );
    WE_Test_Contains( "unban confirmation", WE_Fake_Messages(), WE_T( WE_I18N_UNBAN_DONE ) );
    WE_Test_EqualInt( "ban removed from memory", weBanListCount, 0 );
    WE_Test_EqualString( "unban persisted", WE_Fake_FSGet( WE_BanListPath() ), "" );
    GT_Command( op, "we_unban", "9", 1 );
    WE_Test_Contains( "bad unban index", WE_Fake_Messages(), WE_T( WE_I18N_UNBAN_BAD_INDEX ) );
}

void test_ban_failure_rolls_back_and_disabled_feature()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000000040", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Cheater", "76561198000000041", TEAM_BETA );
    WE_Fake_FSFailWritesFor( WE_BanListPath() );
    GT_Command( op, "we_ban", "1 cheating", 2 );
    WE_Test_Contains( "failed ban reported", WE_Fake_Messages(), WE_T( WE_I18N_STORAGE_FAILED ) );
    WE_Test_EqualInt( "failed ban not cached", weBanListCount, 0 );
    WE_Test_EqualInt( "failed ban did not kick", WE_Fake_LastCommandCount(), 0 );
    WE_Fake_FSClearFailures();

    we_feature_banlist.integer = 0;
    GT_Command( op, "we_ban", "1 cheating", 2 );
    WE_Test_Contains( "disabled ban reports", WE_Fake_Messages(), WE_T( WE_I18N_BAN_DISABLED ) );
    GT_Command( op, "we_unban", "0", 1 );
    WE_Test_Contains( "disabled unban reports", WE_Fake_Messages(), WE_T( WE_I18N_BAN_DISABLED ) );
}

void test_report_command_writes_log_and_enforces_cooldown()
{
    GT_InitGametype();
    WE_Fake_SetUnix( 1700000000 );
    we_sv_hostname.string = "My,Server";
    Client @reporter = WE_Fake_AddClient( 0, "Alice", "76561198000000050", TEAM_ALPHA );
    Client @target = WE_Fake_AddClient( 1, "Bob", "76561198000000051", TEAM_BETA );
    target.clanName = "Red,Team";
    target.stats.score = 10;
    target.stats.frags = 3;
    target.stats.deaths = 2;
    target.stats.suicides = 1;

    GT_Command( reporter, "we_report", "1 wall hacks now", 4 );
    String expected = "1700000000, My Server, 76561198000000050, Alice, , "
        + "76561198000000051, Bob, Red Team, 10, 3, 2, 1, wall hacks now\n";
    WE_Test_EqualString( "report line format", WE_Fake_FSGet( WE_ReportPath() ), expected );
    WE_Test_Contains( "report reply", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_FILED, "[Red,Team] Bob" ) );
    WE_Test_Contains( "report broadcast", WE_Fake_Messages(), "reported [Red,Team] Bob" );
    WE_Test_Contains( "report broadcast reason", WE_Fake_Messages(), "wall hacks now" );

    GT_Command( reporter, "we_report", "1 second report", 3 );
    WE_Test_Contains( "cooldown enforced", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_COOLDOWN ) );
    WE_Test_EqualInt( "cooldown leaves one line", int( WE_Fake_FSGet( WE_ReportPath() ).len() ), int( expected.len() ) );

    WE_Fake_SetUnix( 1700000060 );
    GT_Command( reporter, "report", "1 after cooldown", 3 );
    WE_Test_Contains( "alias works after cooldown", WE_Fake_FSGet( WE_ReportPath() ), "after cooldown\n" );
}

void test_report_validation_and_failure_does_not_start_cooldown()
{
    GT_InitGametype();
    Client @reporter = WE_Fake_AddClient( 0, "Alice", "76561198000000060", TEAM_ALPHA );
    Client @target = WE_Fake_AddClient( 1, "Bob", "76561198000000061", TEAM_BETA );

    GT_Command( reporter, "we_report", "1 hi", 2 );
    WE_Test_Contains( "short reason rejected", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_REASON_SHORT ) );
    GT_Command( reporter, "we_report", "0 valid reason", 3 );
    WE_Test_Contains( "self report rejected", WE_Fake_Messages(), WE_T( WE_I18N_NO_SELF ) );
    GT_Command( reporter, "we_report", "1", 1 );
    WE_Test_Contains( "missing reason shows usage", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_USAGE ) );
    GT_Command( reporter, "we_report", "1 !!!", 2 );
    WE_Test_Contains( "reason sanitizes to empty usage", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_USAGE ) );

    WE_Fake_FSFailWritesFor( WE_ReportPath() );
    GT_Command( reporter, "we_report", "1 valid reason", 3 );
    WE_Test_Contains( "append failure reported", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_FAILED ) );
    WE_Test_Assert( "failed report did not mark cooldown", !WE_Report_OnCooldown( reporter ) );
    WE_Fake_FSClearFailures();
    GT_Command( reporter, "we_report", "1 valid reason", 3 );
    WE_Test_Contains( "retry succeeds", WE_Fake_FSGet( WE_ReportPath() ), ", valid reason\n" );

    we_feature_report.integer = 0;
    GT_Command( reporter, "we_report", "1 valid reason", 3 );
    WE_Test_Contains( "disabled report message", WE_Fake_Messages(), WE_T( WE_I18N_REPORT_DISABLED ) );
}

void test_report_kill_hint_via_score_event()
{
    GT_InitGametype();
    Client @killer = WE_Fake_AddClient( 0, "^1Killer", "76561198000000070", TEAM_ALPHA );
    Client @victim = WE_Fake_AddClient( 1, "Victim", "76561198000000071", TEAM_BETA );
    GT_ScoreEvent( killer, "kill", "" + victim.ent.entNum );
    WE_Test_Contains( "kill hint shown to victim", WE_Fake_Messages(), "/report 0" );
    WE_Test_Contains( "kill hint names killer", WE_Fake_Messages(), "Killer" );
    GT_ScoreEvent( killer, "kill", "" + killer.ent.entNum );
    WE_Test_Contains( "self kill hint suppressed", WE_Fake_Messages(), "/report 0" );
}

void test_weapon_commands_and_feature_toggle()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000000080", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Target", "76561198000000081", TEAM_BETA );
    Item @rocket = WE_Fake_AddItem( WEAP_ROCKETLAUNCHER, "weapon_rocketlauncher", "Rocket Launcher", IT_WEAPON );
    rocket.ammoTag = AMMO_ROCKETS;
    rocket.inventoryMax = 10;
    Item @ammo = WE_Fake_AddItem( AMMO_ROCKETS, "ammo_rockets", "Rockets", IT_AMMO );
    ammo.inventoryMax = 20;
    target.inventoryGiveItem( WEAP_GUNBLADE );

    GT_Command( op, "we_weaponGive", "1 rocket launcher", 3 );
    WE_Test_Contains( "give confirmation", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_GIVE_DONE ) );
    WE_Test_EqualInt( "weapon in inventory", target.inventoryCount( rocket.tag ), 1 );
    WE_Test_EqualInt( "ammo filled", target.inventoryCount( AMMO_ROCKETS ), 20 );
    WE_Test_EqualInt( "weapon selected", target.weapon, rocket.tag );

    GT_Command( op, "we_weaponRemove", "1 rocket launcher", 3 );
    WE_Test_Contains( "remove confirmation", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_REMOVE_DONE ) );
    WE_Test_EqualInt( "weapon removed", target.inventoryCount( rocket.tag ), 0 );
    WE_Test_EqualInt( "fallback selects gunblade", target.weapon, WEAP_GUNBLADE );

    target.inventoryGiveItem( WEAP_GUNBLADE );
    target.inventoryGiveItem( AMMO_ROCKETS, 5 );
    target.selectWeapon( WEAP_GUNBLADE );
    GT_Command( op, "we_weaponStrip", "1", 1 );
    WE_Test_Contains( "strip confirmation", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_STRIP_DONE ) );
    WE_Test_EqualInt( "ammo removed with strip", target.inventoryCount( AMMO_ROCKETS ), 0 );

    we_feature_weapon.integer = 0;
    GT_Command( op, "we_weaponGive", "1 rocket launcher", 3 );
    WE_Test_Contains( "weapon feature disabled message", WE_Fake_Messages(), WE_T( WE_I18N_WEAPON_DISABLED ) );
}

void test_respawn_and_changeteam_commands()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000000090", TEAM_ALPHA );
    op.isOperator = true;
    Client @target = WE_Fake_AddClient( 1, "Target", "76561198000000091", TEAM_BETA );
    GT_Command( op, "we_respawn", "1", 1 );
    WE_Test_Contains( "respawn confirmation", WE_Fake_Messages(), WE_T( WE_I18N_RESPAWN_DONE ) );
    WE_Test_EqualInt( "respawn action invoked", target.respawnCount, 1 );
    WE_Test_Assert( "respawn not ghost", !target.lastRespawnGhost );

    target.ent.team = TEAM_SPECTATOR;
    target.team = TEAM_SPECTATOR;
    GT_Command( op, "we_respawn", "1", 1 );
    WE_Test_Contains( "spectator cannot respawn", WE_Fake_Messages(), WE_T( WE_I18N_RESPAWN_SPECTATOR ) );
    WE_Test_EqualInt( "spectator respawn not invoked", target.respawnCount, 1 );

    gametype.isTeamBased = true;
    GT_Command( op, "we_changeteam", "1 alpha", 2 );
    WE_Test_Contains( "changeteam confirmation", WE_Fake_Messages(), WE_T( WE_I18N_CHANGETEAM_DONE ) );
    WE_Test_EqualInt( "target team changed", target.team, TEAM_ALPHA );
    WE_Test_Assert( "changeteam marks ghost after respawn", target.lastRespawnGhost );
    WE_Test_EqualInt( "spawn queued", target.ent.spawnQueueAdds, 1 );
    target.ent.team = TEAM_ALPHA;
    GT_Command( op, "we_changeteam", "1 alpha", 2 );
    WE_Test_Contains( "same team reported", WE_Fake_Messages(), WE_T( WE_I18N_CHANGETEAM_SAME ) );
    GT_Command( op, "we_changeteam", "1 players", 2 );
    WE_Test_Contains( "unlisted named team rejected", WE_Fake_Messages(), WE_T( WE_I18N_TEAM_NOT_FOUND ) );
    GT_Command( op, "we_changeteam", "1 1", 2 );
    WE_Test_Contains( "unjoinable numeric team rejected", WE_Fake_Messages(), WE_T( WE_I18N_CHANGETEAM_INVALID ) );

    we_feature_respawn.integer = 0;
    GT_Command( op, "we_respawn", "1", 1 );
    WE_Test_Contains( "respawn disabled message", WE_Fake_Messages(), WE_T( WE_I18N_RESPAWN_DISABLED ) );
    we_feature_changeteam.integer = 0;
    GT_Command( op, "we_changeteam", "1 beta", 2 );
    WE_Test_Contains( "changeteam disabled message", WE_Fake_Messages(), WE_T( WE_I18N_CHANGETEAM_DISABLED ) );
}
