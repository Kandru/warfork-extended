void test_stats_catalog_formatting_and_labels()
{
    WE_Test_EqualInt( "clamp below", WE_Stats_Clamp( -5, 0, 10 ), 0 );
    WE_Test_EqualInt( "clamp inside", WE_Stats_Clamp( 4, 0, 10 ), 4 );
    WE_Test_EqualInt( "clamp above", WE_Stats_Clamp( 50, 0, 10 ), 10 );
    WE_Test_EqualString( "result win", WE_Stats_ResultLabel( WE_STATS_RESULT_WIN ), "Win" );
    WE_Test_EqualString( "result loss", WE_Stats_ResultLabel( WE_STATS_RESULT_LOSS ), "Loss" );
    WE_Test_EqualString( "result draw", WE_Stats_ResultLabel( WE_STATS_RESULT_DRAW ), "Draw" );
    WE_Test_EqualString( "result unknown", WE_Stats_ResultLabel( 99 ), "-" );

    gametype.isTutorial = true;
    WE_Test_EqualString( "tutorial has no stats mode", WE_Stats_ModeKey(), "" );
    gametype.isTutorial = false;
    gametype.name = "Duel Mode!";
    WE_Test_EqualString( "mode key sanitized", WE_Stats_ModeKey(), "duelmode" );
    gametype.name = "";
    WE_Test_EqualString( "empty mode key fallback", WE_Stats_ModeKey(), "unknown" );

    WE_Test_EqualString( "race time zero", WE_Stats_FmtRaceTime( 0 ), "00:00.000" );
    WE_Test_EqualString( "race time negative clamped", WE_Stats_FmtRaceTime( -1 ), "00:00.000" );
    WE_Test_EqualString( "race time millis padded", WE_Stats_FmtRaceTime( 59660 ), "00:59.660" );
    WE_Test_EqualString( "race time minutes", WE_Stats_FmtRaceTime( 125007 ), "02:05.007" );
    WE_Test_EqualString( "race time milliseconds", WE_Stats_FmtRaceTime( 5 ), "00:00.005" );
    WE_Test_EqualString( "ammo label rocket", WE_Stats_AmmoLabel( AMMO_ROCKETS ), "Rockets" );
    WE_Test_EqualString( "ammo label unknown", WE_Stats_AmmoLabel( 999 ), "Ammo 999" );

    WE_Test_EqualString( "two decimals", WE_Stats_FmtTwoDecimals( 5, 4 ), "1.25" );
    WE_Test_EqualString( "two decimals negative", WE_Stats_FmtTwoDecimals( -1, 3 ), "-0.33" );
    WE_Test_EqualString( "two decimals zero denom", WE_Stats_FmtTwoDecimals( 1, 0 ), "0.00" );
    WE_Test_EqualString( "percent truncates", WE_Stats_FmtPercent( 2, 3 ), "66%" );
    WE_Test_EqualString( "percent zero denom", WE_Stats_FmtPercent( 2, 0 ), "0%" );
    WE_Test_EqualString( "duration seconds", WE_Stats_FmtDuration( 59 ), "59s" );
    WE_Test_EqualString( "duration minutes", WE_Stats_FmtDuration( 125 ), "2m 5s" );
    WE_Test_EqualString( "duration hours", WE_Stats_FmtDuration( 3725 ), "1h 2m" );
    WE_Test_EqualString( "duration negative", WE_Stats_FmtDuration( -9 ), "0s" );
    WE_Test_EqualString( "player label", WE_Stats_PlayerLabel( "^1Alice", "123" ), "Alice (123)" );
    WE_Test_EqualString( "empty player label", WE_Stats_PlayerLabel( "", "" ), "(unknown)" );
    WE_Test_EqualInt( "ammo counter first", WE_Stats_AmmoCounter( AMMO_ROCKETS, WE_STATS_AMMO_HITS ),
        WE_STATS_AMMO_BASE + AMMO_ROCKETS * WE_STATS_AMMO_STAT_COUNT + WE_STATS_AMMO_HITS );
    WE_Test_EqualInt( "ammo counter invalid ammo", WE_Stats_AmmoCounter( -1, 0 ), -1 );
    WE_Test_EqualInt( "ammo counter invalid field", WE_Stats_AmmoCounter( 0, 5 ), -1 );

    WE_Test_EqualInt( "mode counter bomb", WE_Stats_ModeCounter( "bomb_plant" ), WE_STATS_BOMB_PLANTS );
    WE_Test_EqualInt( "mode counter flag", WE_Stats_ModeCounter( "flag_capture" ), WE_STATS_FLAG_CAPTURES );
    WE_Test_EqualInt( "mode counter race", WE_Stats_ModeCounter( "race_finish" ), -1 );
    WE_Test_EqualInt( "mode counter unknown", WE_Stats_ModeCounter( "nope" ), -1 );
}

void test_stats_retention_period_and_scope_labels()
{
    WE_Fake_SetUnix( 1700000000 );
    we_stats_retention_days.integer = 7;
    WE_Test_EqualInt( "retention explicit", WE_Stats_RetentionDays(), 7 );
    WE_Test_EqualUInt( "period start aligns to window", WE_Stats_PeriodStartDay(), 19670 );
    WE_Test_EqualString( "period key", WE_Stats_CurrentPeriod(), "p19670" );
    WE_Test_EqualString( "period label", WE_Stats_PeriodLabel(),
        WE_FormatUnixDate( 19670 * 86400 ) + " to " + WE_FormatUnixDate( 19676 * 86400 ) + " (7d)" );
    WE_Test_EqualString( "overall scope label", WE_Stats_ScopeLabel( WE_STATS_SCOPE_ALL ), "Overall" );
    WE_Test_Contains( "period scope label", WE_Stats_ScopeLabel( WE_STATS_SCOPE_PERIOD ), "Period " );

    we_stats_retention_days.integer = 0;
    WE_Test_EqualInt( "zero retention defaults", WE_Stats_RetentionDays(), 30 );
    we_stats_retention_days.integer = -10;
    WE_Test_EqualInt( "negative retention defaults", WE_Stats_RetentionDays(), 30 );
    we_stats_retention_days.integer = 999999;
    WE_Test_EqualInt( "retention capped", WE_Stats_RetentionDays(), 36500 );
}

void test_stats_summary_codec_roundtrip_and_validation()
{
    String steam = "76561198000002000";
    WE_StatsSummary @summary = WE_StatsSummary();
    summary.steamid = steam;
    summary.name = "^1Alice";
    summary.mode = "duel";
    summary.scope = WE_STATS_SCOPE_ALL;
    summary.period = "";
    summary.updated = 1234;
    summary.rating = 1650;
    summary.rd = 120;
    summary.rated = 7;
    summary.counters[WE_STATS_KILLS] = 42;
    summary.counters[WE_STATS_DAMAGE_DEALT] = 9001;
    summary.counters[WE_STATS_AMMO_BASE + AMMO_ROCKETS * WE_STATS_AMMO_STAT_COUNT] = 17;

    String encoded = WE_Stats_EncodeSummary( summary );
    WE_Test_EqualString( "null summary encodes empty", WE_Stats_EncodeSummary( null ), "" );
    WE_StatsSummary @decoded = @WE_Stats_DecodeSummary( encoded );
    WE_Test_Assert( "summary decodes", @decoded != null );
    WE_Test_EqualString( "summary mode", decoded.mode, "duel" );
    WE_Test_EqualString( "summary scope", decoded.scope, WE_STATS_SCOPE_ALL );
    WE_Test_EqualString( "summary steam", decoded.steamid, steam );
    WE_Test_EqualString( "summary stripped name", decoded.name, "Alice" );
    WE_Test_EqualUInt( "summary updated", decoded.updated, 1234 );
    WE_Test_EqualInt( "summary rating", decoded.rating, 1650 );
    WE_Test_EqualInt( "summary rd", decoded.rd, 120 );
    WE_Test_EqualInt( "summary rated", decoded.rated, 7 );
    WE_Test_EqualInt( "summary kills", decoded.counters[WE_STATS_KILLS], 42 );
    WE_Test_EqualInt( "summary damage", decoded.counters[WE_STATS_DAMAGE_DEALT], 9001 );
    WE_Test_EqualInt( "summary ammo", decoded.counters[WE_STATS_AMMO_BASE + AMMO_ROCKETS * WE_STATS_AMMO_STAT_COUNT], 17 );

    WE_Test_Assert( "empty summary rejected", @WE_Stats_DecodeSummary( "" ) == null );
    WE_Test_Assert( "wrong version rejected", @WE_Stats_DecodeSummary( "1~duel~all~~~" + steam + "~n~0~1500~350~0~0~0" ) == null );
    String[] fields;
    WE_Record_Split( encoded, fields );
    fields[4] = "bad";
    WE_Test_Assert( "invalid steam rejected", @WE_Stats_DecodeSummary( WE_Record_Join( fields ) ) == null );
    WE_Record_Split( encoded, fields );
    fields[2] = "weird";
    WE_Test_Assert( "invalid scope rejected", @WE_Stats_DecodeSummary( WE_Record_Join( fields ) ) == null );
    WE_Record_Split( encoded, fields );
    fields[10] = "" + ( WE_STATS_COUNT + 1 );
    WE_Test_Assert( "oversized counter count rejected", @WE_Stats_DecodeSummary( WE_Record_Join( fields ) ) == null );
    WE_Test_EqualString( "summary player path", WE_Stats_PlayerPath( steam ),
        WE_StatsPrefix() + "players/" + steam + ".txt" );
    WE_Test_EqualString( "summary player path invalid", WE_Stats_PlayerPath( "../bad" ), "" );
}

void test_stats_history_codec_and_pruning()
{
    String steam = "76561198000002010";
    uint now = 1700000000;
    WE_StatsHistory @recent = WE_StatsHistory();
    recent.sessionId = "s-recent";
    recent.mode = "dm";
    recent.map = "wfdm1";
    recent.period = "p19670";
    recent.endUnix = now - 86400;
    recent.result = WE_STATS_RESULT_WIN;
    recent.counters[WE_STATS_SCORE] = 12;
    WE_StatsHistory @old = WE_StatsHistory();
    old.sessionId = "s-old";
    old.mode = "dm";
    old.map = "wfdm2";
    old.period = "p19669";
    old.endUnix = now - 10 * 86400;
    old.result = WE_STATS_RESULT_LOSS;
    old.counters[WE_STATS_SCORE] = 3;

    String encoded = WE_Stats_EncodeHistory( recent );
    WE_StatsHistory @decoded = @WE_Stats_DecodeHistory( encoded );
    WE_Test_Assert( "history decodes", @decoded != null );
    WE_Test_EqualString( "history session", decoded.sessionId, "s-recent" );
    WE_Test_EqualString( "history map", decoded.map, "wfdm1" );
    WE_Test_EqualUInt( "history end", decoded.endUnix, recent.endUnix );
    WE_Test_EqualInt( "history result", decoded.result, WE_STATS_RESULT_WIN );
    WE_Test_EqualInt( "history counter", decoded.counters[WE_STATS_SCORE], 12 );
    WE_Test_Assert( "empty history rejected", @WE_Stats_DecodeHistory( "" ) == null );
    WE_Test_Assert( "malformed history rejected", @WE_Stats_DecodeHistory( "4~x~dm~m~p~bad~0~0" ) == null );

    we_stats_retention_days.integer = 2;
    WE_Test_Assert( "old history expires", WE_Stats_HistoryExpired( old.endUnix, now ) );
    WE_Test_Assert( "recent history retained", !WE_Stats_HistoryExpired( recent.endUnix, now ) );
    WE_Test_Assert( "future timestamp not expired", !WE_Stats_HistoryExpired( now + 10, now ) );
    we_stats_retention_days.integer = 0;
    WE_Test_Assert( "zero retention keeps history", !WE_Stats_HistoryExpired( 1, now ) );
    we_stats_retention_days.integer = 2;

    String path = WE_Stats_PlayerPath( steam );
    String summaryKey = WE_Stats_SummaryKey( "dm", WE_STATS_SCOPE_ALL );
    WE_Fake_FSSeed( path,
        summaryKey + "=keep\n"
        + WE_Stats_HistoryKey( recent.sessionId ) + "=" + encoded + "\n"
        + WE_Stats_HistoryKey( old.sessionId ) + "=" + WE_Stats_EncodeHistory( old ) + "\n"
        + "h_corrupt=notarecord\n"
    );
    WE_Stats_PruneHistory( steam, now );
    WE_Test_EqualString( "expired history deleted", WE_StoreGet( path, WE_Stats_HistoryKey( old.sessionId ) ), "" );
    WE_Test_EqualString( "corrupt history deleted", WE_StoreGet( path, "h_corrupt" ), "" );
    WE_Test_EqualString( "recent history retained by prune",
        WE_StoreGet( path, WE_Stats_HistoryKey( recent.sessionId ) ), encoded );
    WE_Test_EqualString( "summary retained by prune", WE_StoreGet( path, summaryKey ), "keep" );
}

void test_stats_race_bests_and_rating_math()
{
    String steam = "76561198000002020";
    bool improved = false;
    WE_Stats_UpdateRaceBest( steam, "^1Alice", "race1", 50000, 100, improved );
    WE_Test_Assert( "first race time improves", improved );
    WE_StatsRaceBest @best = WE_Stats_FindRaceBest( steam, "race1" );
    WE_Test_Assert( "race best stored", @best != null );
    WE_Test_EqualInt( "race best time", best.timeMs, 50000 );
    WE_Test_EqualString( "race best stripped name", best.name, "Alice" );

    WE_Stats_UpdateRaceBest( steam, "Alice", "race1", 60000, 200, improved );
    WE_Test_Assert( "slower race time rejected", !improved );
    WE_Test_EqualInt( "race best unchanged", best.timeMs, 50000 );
    WE_Stats_UpdateRaceBest( steam, "Alice", "race1", 45000, 300, improved );
    WE_Test_Assert( "faster race time accepted", improved );
    WE_Test_EqualInt( "race best updated", best.timeMs, 45000 );
    WE_Test_EqualUInt( "race best updated timestamp", best.updated, 300 );

    String encoded = WE_Stats_EncodeRaceBest( best );
    WE_StatsRaceBest @decoded = @WE_Stats_DecodeRaceBest( steam, encoded );
    WE_Test_Assert( "race record decodes", @decoded != null );
    WE_Test_EqualString( "race decoded map", decoded.map, "race1" );
    WE_Test_EqualString( "race decoded key lowercase", WE_Stats_RaceBestKey( "Race1" ), "t_race1" );
    WE_Test_Assert( "race invalid steam rejected", @WE_Stats_DecodeRaceBest( "../bad", encoded ) == null );
    WE_Test_Assert( "race zero time rejected",
        @WE_Stats_DecodeRaceBest( steam, "4~race1~0~100~Alice" ) == null );

    WE_Test_EqualInt( "even rating expected half", WE_Stats_ExpectedMilli( 1500, 1500 ), 500 );
    WE_Test_EqualInt( "higher rated expected more", WE_Stats_ExpectedMilli( 1800, 1500 ), 849 );
    WE_Test_EqualInt( "lower rated expected less", WE_Stats_ExpectedMilli( 1500, 1800 ), 151 );
    WE_Test_EqualInt( "expected complements", WE_Stats_ExpectedMilli( 1600, 1700 )
        + WE_Stats_ExpectedMilli( 1700, 1600 ), 1000 );
    WE_Test_EqualInt( "huge gap clamps", WE_Stats_ExpectedMilli( 3000, 1000 ), 990 );

    WE_Test_EqualInt( "rd lower clamp", WE_Stats_DecayedRd( 1, 0, 100 ), WE_STATS_RD_MIN );
    WE_Test_EqualInt( "rd upper clamp", WE_Stats_DecayedRd( 999, 0, 100 ), WE_STATS_RD_START );
    WE_Test_EqualInt( "rd no time elapsed", WE_Stats_DecayedRd( 100, 100, 100 ), 100 );
    WE_Test_EqualInt( "rd decays weekly", WE_Stats_DecayedRd( 100, 100, 100 + 604800 ), 115 );
    WE_Test_EqualInt( "rd decay caps", WE_Stats_DecayedRd( 300, 100, 100 + 604800 * 10 ), WE_STATS_RD_START );

    WE_StatsSession @session = WE_StatsSession();
    session.race = true;
    WE_StatsParticipant @participant = WE_StatsParticipant();
    participant.raceBestMs = 42000;
    WE_Test_EqualInt( "race ffa score uses time", WE_Stats_FfaScore( session, participant ), 42000 );
    participant.raceBestMs = 0;
    WE_Test_EqualInt( "missing race time sorts last", WE_Stats_FfaScore( session, participant ), 2000000000 );
    session.race = false;
    participant.counters[WE_STATS_KILLS] = 3;
    participant.counters[WE_STATS_DAMAGE_DEALT] = 450;
    WE_Test_EqualInt( "ffa score combines kills and damage", WE_Stats_FfaScore( session, participant ), 3450 );
}

void test_stats_runtime_session_captures_events_and_commits()
{
    GT_InitGametype();
    we_feature_stats.integer = 1;
    we_stats_min_players.integer = 2;
    we_stats_include_bots.integer = 0;
    gametype.name = "duel";
    gametype.isTeamBased = false;
    match.launchState( MATCH_STATE_PLAYTIME );
    WE_Fake_SetUnix( 1700000000 );
    WE_Fake_AddMap( "wfdm1" );
    Client @alice = WE_Fake_AddClient( 0, "Alice", "76561198000002030", TEAM_ALPHA );
    Client @bob = WE_Fake_AddClient( 1, "Bob", "76561198000002031", TEAM_BETA );
    String aliceSteam = alice.steamId;
    String bobSteam = bob.steamId;

    levelTime = 1000;
    GT_ThinkRules();
    WE_Test_Assert( "session starts in playtime", @weStatsSession != null && weStatsSession.active );
    WE_Test_Assert( "two humans make session eligible", weStatsSession.eligible );
    WE_Test_EqualUInt( "both players are participants", weStatsSession.participants.length(), 2 );

    WE_Fake_Advance( 1000 );
    GT_ThinkRules();
    WE_StatsParticipant@ aliceP = WE_Stats_FindParticipant( weStatsSession, aliceSteam );
    WE_Test_Assert( "alice participant found", @aliceP != null );
    WE_Test_Assert( "playtime counted", aliceP.counters[WE_STATS_PLAYTIME] >= 1 );
    WE_Test_Assert( "alive time counted", aliceP.counters[WE_STATS_ALIVE] >= 1 );

    GT_ScoreEvent( alice, "kill", "" + bob.ent.entNum + " 5 0" );
    WE_Test_EqualInt( "kill attributed to attacker", aliceP.counters[WE_STATS_KILLS], 1 );
    WE_StatsParticipant@ bobP = WE_Stats_FindParticipant( weStatsSession, bobSteam );
    WE_Test_EqualInt( "death attributed to victim", bobP.counters[WE_STATS_DEATHS], 1 );

    GT_ScoreEvent( alice, "dmg", "" + bob.ent.entNum + " 60.5" );
    WE_Test_EqualInt( "damage dealt whole points", aliceP.counters[WE_STATS_DAMAGE_DEALT], 60 );
    WE_Test_EqualInt( "damage taken whole points", bobP.counters[WE_STATS_DAMAGE_TAKEN], 60 );
    WE_Stats_OnDamage( alice, "" + bob.ent.entNum + " 0.5" );
    WE_Test_EqualInt( "fractional damage accumulates", aliceP.counters[WE_STATS_DAMAGE_DEALT], 61 );

    WE_Stats_RaceFinish( alice, 42000 );
    WE_Test_EqualInt( "race finish counted", aliceP.counters[WE_STATS_RACE_FINISHES], 1 );
    WE_Test_EqualInt( "race personal best", aliceP.raceBestMs, 42000 );
    WE_Test_Assert( "race best marked dirty", aliceP.raceBestDirty );

    match.launchState( MATCH_STATE_POSTMATCH );
    GT_ThinkRules();
    WE_Test_Assert( "postmatch finalizes session", @weStatsSession == null );
    WE_Test_Assert( "summary created", @WE_Stats_FindSummary( aliceSteam, "duel", WE_STATS_SCOPE_ALL ) != null );
    WE_Test_Assert( "history persisted", WE_StoreExists( WE_Stats_PlayerPath( aliceSteam ) ) );
    WE_Test_Contains( "summary key persisted", WE_Fake_FSGet( WE_Stats_PlayerPath( aliceSteam ) ), "b4_duelall=" );
}

void test_stats_command_shows_card_and_validates_arguments()
{
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000002040", TEAM_ALPHA );
    String steam = client.steamId;
    WE_StatsSummary @summary = WE_Stats_EnsureSummary( steam, "Alice", "duel",
        WE_STATS_SCOPE_ALL, "", 100 );
    summary.counters[WE_STATS_KILLS] = 4;
    summary.counters[WE_STATS_DEATHS] = 2;

    GT_Command( client, "we_stats", "mode duel scope overall me", 5 );
    WE_Test_Contains( "stats card title", WE_Fake_Messages(), "Statistics - Alice" );
    WE_Test_Contains( "stats card combat value", WE_Fake_Messages(), "2.00" );
    GT_Command( client, "we_stats", "scope nonsense", 2 );
    WE_Test_Contains( "invalid scope rejected", WE_Fake_Messages(), WE_T( WE_I18N_STATS_USAGE ) );
    GT_Command( client, "we_statistics", "mode duel scope overall #1", 5 );
    WE_Test_Contains( "stats alias and rank lookup work", WE_Fake_Messages(), steam );
    we_feature_stats.integer = 0;
    GT_Command( client, "we_stats", "", 0 );
    WE_Test_Contains( "disabled stats command message", WE_Fake_Messages(), "Statistics feature disabled" );
    WE_Test_EqualInt( "summary survives display", WE_Stats_FindSummary( steam, "duel", WE_STATS_SCOPE_ALL ) != null ? 1 : 0, 1 );
}

void test_stats_minimum_counts_humans_only_and_bots_are_ignored()
{
    GT_InitGametype();
    we_feature_stats.integer = 1;
    we_stats_min_players.integer = 2;
    we_stats_include_bots.integer = 0;
    gametype.name = "duel";
    match.launchState( MATCH_STATE_PLAYTIME );
    Client @human = WE_Fake_AddClient( 0, "Human", "76561198000002050", TEAM_ALPHA );
    Client @bot = WE_Fake_AddClient( 1, "Bot", "", TEAM_BETA );
    bot.bot = true;
    levelTime = 1000;
    GT_ThinkRules();
    WE_Test_Assert( "session starts with one human", @weStatsSession != null && weStatsSession.active );
    WE_Test_Assert( "bot does not satisfy minimum", !weStatsSession.eligible );
    WE_Test_EqualUInt( "no participants before eligibility", weStatsSession.participants.length(), 0 );

    WE_Fake_AddClient( 2, "Human2", "76561198000002051", TEAM_BETA );
    WE_Fake_Advance( 100 );
    GT_ThinkRules();
    WE_Test_Assert( "second human makes session eligible", weStatsSession.eligible );
    WE_StatsParticipant@ humanP = WE_Stats_FindParticipant( weStatsSession, human.steamId );
    WE_Test_Assert( "human participant tracked", @humanP != null );
    WE_Test_Assert( "bot never becomes a participant", @WE_Stats_FindParticipant( weStatsSession, "" ) == null );
    WE_Test_EqualUInt( "two human participants", weStatsSession.participants.length(), 2 );
}

void test_stats_preloads_indexed_players_at_map_start()
{
    String steam = "76561198000002070";
    String path = WE_Stats_PlayerPath( steam );
    String summaryKey = WE_Stats_SummaryKey( "dm", WE_STATS_SCOPE_ALL );
    WE_StatsSummary@ summary = WE_StatsSummary();
    summary.steamid = steam;
    summary.name = "Alice";
    summary.mode = "dm";
    summary.scope = WE_STATS_SCOPE_ALL;
    summary.updated = 100;
    summary.counters[WE_STATS_KILLS] = 7;
    WE_Fake_FSSeed( WE_StatsIndexPath(), "p_" + steam + "=Alice\n" );
    WE_Fake_FSSeed( path, summaryKey + "=" + WE_Stats_EncodeSummary( summary ) + "\n" );

    GT_InitGametype();
    // The document was loaded into memory at map start; a later disk change
    // must not affect the cached statistics document for this map.
    WE_Fake_FSSeed( path, "" );
    WE_StatsSummary @loaded = WE_Stats_FindSummary( steam, "dm", WE_STATS_SCOPE_ALL );
    WE_Test_Assert( "indexed summary loaded at map start", @loaded != null );
    WE_Test_EqualInt( "preloaded summary counters", loaded.counters[WE_STATS_KILLS], 7 );
    WE_Test_Contains( "preloaded stats document cached",
        WE_StoreGet( path, summaryKey ), "" + WE_STATS_VERSION );
}

void test_stats_string_tiebreakers_and_sorting()
{
    String steamA = "76561198000000010";
    String steamB = "76561198000000020";
    String steamC = "76561198000000030";

    WE_StatsRow@ a = WE_StatsRow();
    a.steamid = steamA;
    WE_StatsRow@ b = WE_StatsRow();
    b.steamid = steamB;
    WE_StatsRow@ c = WE_StatsRow();
    c.steamid = steamC;
    WE_Test_Assert( "row equal primary uses steamid", WE_Stats_RowBetter( a, b ) );
    WE_Test_Assert( "row equal primary reverse", !WE_Stats_RowBetter( b, a ) );
    WE_Test_Assert( "row identical is not better", !WE_Stats_RowBetter( a, a ) );
    c.rating = 1600;
    WE_Test_Assert( "row higher rating wins", WE_Stats_RowBetter( c, a ) );

    array<WE_StatsRow@> rows;
    rows.insertLast( @b );
    rows.insertLast( @c );
    rows.insertLast( @a );
    WE_Stats_SortRows( rows );
    WE_Test_EqualString( "rows sort by rating then steamid (first)", rows[0].steamid, steamC );
    WE_Test_EqualString( "rows sort by rating then steamid (second)", rows[1].steamid, steamA );
    WE_Test_EqualString( "rows sort by rating then steamid (third)", rows[2].steamid, steamB );

    WE_StatsRaceBest@ raceA = WE_StatsRaceBest();
    raceA.steamid = steamA;
    raceA.timeMs = 42000;
    raceA.updated = 100;
    WE_StatsRaceBest@ raceB = WE_StatsRaceBest();
    raceB.steamid = steamB;
    raceB.timeMs = 42000;
    raceB.updated = 100;
    WE_Test_Assert( "race equal time uses steamid", WE_Stats_RaceRecordBetter( raceA, raceB ) );
    WE_Test_Assert( "race equal time reverse", !WE_Stats_RaceRecordBetter( raceB, raceA ) );
    WE_Test_Assert( "race identical is not better", !WE_Stats_RaceRecordBetter( raceA, raceA ) );
    raceB.updated = 99;
    WE_Test_Assert( "race earlier timestamp wins", WE_Stats_RaceRecordBetter( raceB, raceA ) );

    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", steamA, TEAM_ALPHA );
    WE_Stats_EnsureSummary( steamA, "Alice", "race", WE_STATS_SCOPE_ALL, "", 100 );
    bool improved = false;
    WE_Stats_UpdateRaceBest( steamA, "Alice", "zmap", 42000, 100, improved );
    WE_Stats_UpdateRaceBest( steamA, "Alice", "amap", 42000, 100, improved );
    WE_Stats_UpdateRaceBest( steamA, "Alice", "mmap", 42000, 100, improved );
    WE_Stats_ShowCard( client, "race", WE_STATS_SCOPE_ALL, steamA );
    String card = WE_Fake_Messages();
    int aPos = WE_Test_FindText( card, "amap" );
    int mPos = WE_Test_FindText( card, "mmap" );
    int zPos = WE_Test_FindText( card, "zmap" );
    WE_Test_Assert( "personal card lists race maps", aPos >= 0 && mPos >= 0 && zPos >= 0 );
    WE_Test_Assert( "personal card sorts race maps", aPos < mPos && mPos < zPos );
}

void test_stats_period_rollover_resets_in_place()
{
    String steam = "76561198000002060";
    WE_StatsSummary@ first = WE_Stats_EnsureSummary( steam, "Alice", "duel",
        WE_STATS_SCOPE_PERIOD, "p1", 100 );
    first.counters[WE_STATS_KILLS] = 9;
    first.rating = 1700;
    first.rd = 100;
    first.rated = 1;
    WE_StatsSummary@ second = WE_Stats_EnsureSummary( steam, "Alice", "duel",
        WE_STATS_SCOPE_PERIOD, "p2", 200 );
    WE_Test_Assert( "rollover reuses same summary", @second == @first );
    WE_Test_EqualString( "period updated", second.period, "p2" );
    WE_Test_EqualUInt( "updated timestamp advanced", second.updated, 200 );
    WE_Test_EqualInt( "counters reset", second.counters[WE_STATS_KILLS], 0 );
    WE_Test_EqualInt( "rating reset", second.rating, WE_STATS_RATING_START );
    WE_Test_EqualInt( "rd reset", second.rd, WE_STATS_RD_START );
    WE_Test_EqualInt( "rated reset", second.rated, 0 );
}
