from __future__ import annotations

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATS = ROOT / "src/we/features/stats"
CVARS = ROOT / "src/we/core/cvars.as"
CONFIG = ROOT / "configs/warfork-extended.cfg.example"
MODULES = ROOT / "scripts/inject/constants.py"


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


if __name__ == "__main__":
    unittest.main()
