from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATS = ROOT / "src/we/features/stats"
CVARS = ROOT / "src/we/core/cvars.as"
CONFIG = ROOT / "configs/warfork-extended.cfg.example"
MODULES = ROOT / "scripts/inject/constants.py"
MAIN = ROOT / "src/we/core/main.as"


class TestStatsConfiguration(unittest.TestCase):
    def test_cvar_defaults(self):
        text = CVARS.read_text(encoding="utf-8")
        expected = {
            "we_feature_stats": "1",
            "we_stats_min_players": "2",
            "we_stats_include_bots": "0",
            "we_stats_retention_days": "30",
            "we_pagination_page_size": "10",
        }
        for name, default in expected.items():
            self.assertRegex(
                text,
                rf'Cvar\s+{name}\s*\(\s*"{name}"\s*,\s*"{default}"\s*,\s*0\s*\)',
            )

    def test_single_time_window_and_shared_page_size(self):
        cvars = CVARS.read_text(encoding="utf-8")
        config = CONFIG.read_text(encoding="utf-8")
        self.assertNotIn("we_stats_period", cvars)
        self.assertNotIn("we_stats_page_size", cvars)
        self.assertNotIn("we_stats_period", config)
        self.assertNotIn("we_stats_page_size", config)
        self.assertIn("we_stats_retention_days", cvars)
        self.assertIn("we_pagination_page_size", cvars)

    def test_example_documents_admin_controls(self):
        text = CONFIG.read_text(encoding="utf-8")
        for name in (
            "we_feature_stats",
            "we_stats_min_players",
            "we_stats_include_bots",
            "we_stats_retention_days",
            "we_pagination_page_size",
        ):
            self.assertIn(f'set {name} "', text)
        self.assertIn("never own statistics", text)
        self.assertIn("minimum counts", text)


class TestStatsWiring(unittest.TestCase):
    def test_modules_registered_in_dependency_order(self):
        text = MODULES.read_text(encoding="utf-8")
        order = [
            "features/stats/catalog.as",
            "features/stats/rating.as",
            "features/stats/store.as",
            "features/stats/aggregate.as",
            "features/stats/runtime.as",
            "features/stats/commands.as",
        ]
        positions = [text.index(name) for name in order]
        self.assertEqual(positions, sorted(positions))
        self.assertLess(text.index("features/stats/commands.as"), text.index("core/main.as"))

    def test_main_registers_and_initializes(self):
        text = MAIN.read_text(encoding="utf-8")
        self.assertIn("WE_Stats_Register();", text)
        self.assertIn("WE_Stats_RegisterCmds();", text)
        self.assertIn("WE_Stats_Init();", text)

    def test_runtime_uses_existing_hooks(self):
        text = (STATS / "runtime.as").read_text(encoding="utf-8")
        for hook in (
            "WE_Hooks_AddThinkAfter",
            "WE_Hooks_AddScoreEventAfter",
            "WE_Hooks_AddPlayerRespawnAfter",
            "WE_Hooks_AddShutdown",
        ):
            self.assertIn(hook, text)

    def test_commands(self):
        text = (STATS / "commands.as").read_text(encoding="utf-8")
        self.assertIn('WE_Cmds_AddEx( "we_stats"', text)
        self.assertIn('"we_statistics"', text)
        self.assertIn('WE_Cmds_AddAlias( "we_statistics"', text)
        self.assertIn('WE_EqualsIgnoreCase( target, "me" )', text)
        self.assertIn("WE_ValidSteamId( numeric )", text)
        self.assertIn("rows[rank - 1]", text)


class TestStatsInvariants(unittest.TestCase):
    def test_minimum_and_bots_are_human_only(self):
        text = (STATS / "runtime.as").read_text(encoding="utf-8")
        humans = text[text.index("bool WE_Stats_IsHuman") : text.index("bool WE_Stats_EventsAllowed")]
        self.assertIn("client.isBot()", humans)
        active = text[text.index("int WE_Stats_ActiveHumans") : text.index("bool WE_Stats_EventsAllowed")]
        self.assertIn("WE_Stats_ClientPlaying", active)
        ensure = text[text.index("WE_StatsParticipant@ WE_Stats_EnsureParticipant") : text.index("void WE_Stats_SyncClient")]
        self.assertIn("client.isBot()", ensure)
        self.assertNotIn("WE_Stats_EnsureSummary", ensure)
        self.assertNotIn("EnsureSummary", text)

    def test_bot_interactions_are_gated(self):
        text = (STATS / "runtime.as").read_text(encoding="utf-8")
        kill = text[text.index("void WE_Stats_OnKill") : text.index("void WE_Stats_OnDamage")]
        dmg = text[text.index("void WE_Stats_OnDamage") : text.index("void WE_Stats_OnScoreEvent")]
        self.assertGreaterEqual(kill.count("WE_Stats_IncludeBots()"), 2)
        self.assertGreaterEqual(dmg.count("WE_Stats_IncludeBots()"), 2)

    def test_minimum_creates_eligibility_once(self):
        text = (STATS / "runtime.as").read_text(encoding="utf-8")
        tick = text[text.index("void WE_Stats_TickSession") : text.index("void WE_Stats_OnKill")]
        self.assertIn("WE_Stats_ActiveHumans() < WE_Stats_MinPlayers()", tick)
        self.assertIn("session.eligible = true;", tick)

    def test_live_overlay_and_final_fold_share_rating(self):
        agg = (STATS / "aggregate.as").read_text(encoding="utf-8")
        self.assertIn("WE_Stats_ApplySessionRatings( session, rows );", agg)
        self.assertIn("WE_Stats_AddParticipantToRow( row, p );", agg)
        commit = agg[agg.index("void WE_Stats_CommitSession") :]
        self.assertIn("WE_Stats_FoldScope( session, WE_STATS_SCOPE_ALL )", commit)
        self.assertIn("WE_Stats_FoldScope( session, WE_STATS_SCOPE_PERIOD )", commit)

    def test_history_expiry_never_removes_summaries(self):
        store = (STATS / "store.as").read_text(encoding="utf-8")
        prune = store[store.index("void WE_Stats_PruneHistory") : store.index("void WE_Stats_LoadHistory")]
        self.assertIn('k.substr( 0, 2 ) != "h_"', prune)
        self.assertNotIn("WE_StoreDelete( path, WE_Stats_PlayerLock( steamid ), we", prune)
        self.assertIn("WE_StoreDelete( path, WE_Stats_PlayerLock( steamid ), keys[i] );", prune)
        self.assertIn("WE_StoreDelete( path, WE_Stats_PlayerLock( steamid ), k );", prune)
        self.assertIn("WE_STATS_MAX_HISTORY", prune)
        self.assertIn("WE_Stats_HistoryExpired", prune)

    def test_incomplete_sessions_do_not_rate(self):
        rating = (STATS / "rating.as").read_text(encoding="utf-8")
        outcomes = rating[rating.index("void WE_Stats_ComputeOutcomes") : rating.index("int WE_Stats_ContributionPct")]
        self.assertIn("if ( !live && !session.completed )", outcomes)
        runtime = (STATS / "runtime.as").read_text(encoding="utf-8")
        self.assertIn("WE_Stats_FinalizeSession( state == MATCH_STATE_POSTMATCH )", runtime)

    def test_ranking_uses_filtered_combat_facts(self):
        rating = (STATS / "rating.as").read_text(encoding="utf-8")
        ffa = rating[rating.index("int WE_Stats_FfaScore") : rating.index("int WE_Stats_ExpectedLookup")]
        self.assertIn("WE_STATS_KILLS", ffa)
        self.assertIn("WE_STATS_DAMAGE_DEALT", ffa)
        self.assertIn("if ( session.race )", ffa)
        self.assertIn("2000000000", ffa)
        contribution = rating[rating.index("int WE_Stats_ContributionPct") : rating.index("void WE_Stats_ApplySessionRatings")]
        self.assertIn("WE_STATS_KILLS", contribution)
        self.assertNotIn("WE_STATS_SCORE", contribution)

    def test_period_rollover_resets_in_place(self):
        store = (STATS / "store.as").read_text(encoding="utf-8")
        ensure = store[store.index("WE_Stats_EnsureSummary") : store.index("String WE_Stats_EncodeSummary")]
        self.assertIn("s.period != period", ensure)
        self.assertIn("WE_STATS_RATING_START", ensure)
        agg = (STATS / "aggregate.as").read_text(encoding="utf-8")
        self.assertIn("session.period == WE_Stats_CurrentPeriod()", agg)
        catalog = (STATS / "catalog.as").read_text(encoding="utf-8")
        self.assertIn("WE_Stats_RetentionDays()", catalog)
        self.assertIn("dayIndex / days", catalog)
        self.assertNotIn("WE_Stats_CurrentScope", catalog)

    def test_mode_counters_and_race_records_are_wired(self):
        catalog = (STATS / "catalog.as").read_text(encoding="utf-8")
        for counter in (
            "WE_STATS_ROUND_WINS",
            "WE_STATS_BOMB_PICKUPS",
            "WE_STATS_BOMB_PLANTS",
            "WE_STATS_BOMB_DEFUSES",
            "WE_STATS_FLAG_CAPTURES",
            "WE_STATS_RACE_FINISHES",
        ):
            self.assertIn(counter, catalog)
        runtime = (STATS / "runtime.as").read_text(encoding="utf-8")
        for fn in ("WE_Stats_ModeEvent(", "WE_Stats_ModeTeamEvent(",
                   "WE_Stats_ModeEventEntities(", "WE_Stats_RaceFinish("):
            self.assertIn(fn, runtime)
        store = (STATS / "store.as").read_text(encoding="utf-8")
        self.assertIn("WE_Stats_FindRaceBest", store)
        self.assertIn('k.substr( 0, 2 ) == "t_"', store)
        commands = (STATS / "commands.as").read_text(encoding="utf-8")
        self.assertIn("WE_Stats_ShowRaceBoard", commands)
        self.assertIn('argsString.getToken( 0 ), "race"', commands)

    def test_stock_gametype_adapters_cover_objectives(self):
        adapters = (ROOT / "scripts/inject/adapters.py").read_text(encoding="utf-8")
        for event in (
            "bomb_pickup", "bomb_plant", "bomb_defuse", "round_win",
            "flag_capture", "flag_steal", "flag_recovery", "flag_carrier_kill",
        ):
            self.assertIn(f'"{event}"', adapters)
        self.assertIn("WE_Stats_RaceFinish", adapters)
        self.assertIn("race-finish", adapters)
        pipeline = (ROOT / "scripts/inject/pipeline.py").read_text(encoding="utf-8")
        self.assertIn("apply_stats_adapters(progs)", pipeline)

    def test_pagination_is_shared(self):
        console = (ROOT / "src/we/utils/pagination.as").read_text(encoding="utf-8")
        self.assertIn("int WE_PaginationPageSize()", console)
        self.assertIn("bool WE_PaginationRange(", console)
        commands = (STATS / "commands.as").read_text(encoding="utf-8")
        self.assertIn("WE_PaginationRange(", commands)
        self.assertNotIn("we_stats_page_size", commands)


class TestRatingTable(unittest.TestCase):
    def test_expected_table_matches_elo_curve(self):
        text = (STATS / "rating.as").read_text(encoding="utf-8")
        block = text[text.index("int WE_Stats_ExpectedLookup") : text.index("// Expected score")]
        values = [int(v) for v in re.findall(r"case \d+: return (\d+);", block)]
        self.assertEqual(len(values), 17)
        self.assertEqual(values[0], 500)
        for index, value in enumerate(values):
            diff = index * 50
            logistic = 1.0 / (1.0 + 10 ** (-diff / 400.0))
            self.assertAlmostEqual(value / 1000.0, logistic, delta=0.012)
        self.assertEqual(values, sorted(values))


if __name__ == "__main__":
    unittest.main()
