from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src" / "we"
if str(ROOT / "scripts") not in sys.path:
    sys.path.insert(0, str(ROOT / "scripts"))

from inject.constants import WE_MODULES  # noqa: E402


class TestMenuFrameworkWiring(unittest.TestCase):
    def test_ui_modules_are_in_dependency_order(self):
        names = list(WE_MODULES)
        order = [
            "ui/types.as",
            "ui/tokens.as",
            "ui/policy.as",
            "ui/providers.as",
            "ui/render.as",
            "ui/gateway.as",
        ]
        positions = [names.index(name) for name in order]
        self.assertEqual(positions, sorted(positions))
        for feature in ("features/admin/ui/menu.as", "features/mapvote/mapvote.as"):
            self.assertGreater(names.index(feature), names.index("ui/gateway.as"))

    def test_renderer_stays_below_client_expansion_budget(self):
        types = (SRC / "ui" / "types.as").read_text(encoding="utf-8")
        self.assertIn("WE_UI_MAX_ROWS = 10", types)
        self.assertIn("WE_UI_MAX_TITLE = 44", types)
        self.assertIn("WE_UI_MAX_LABEL = 46", types)
        self.assertIn("WE_UI_MAX_COMMAND = 820", types)

    def test_buttons_delegate_to_server_action_and_not_raw_commands(self):
        render = (SRC / "ui" / "render.as").read_text(encoding="utf-8")
        self.assertIn('"we_ui_act " + token.id', render)
        # CG_SC_MenuCustom prepends "cmd " itself; a second prefix would break.
        self.assertNotIn('"cmd we_ui_act', render)
        allowed_line = next(
            line for line in render.splitlines() if "WE_UI_TEXT_CHARS =" in line
        )
        payload = allowed_line.split("=", 1)[1].strip().strip('";')
        for forbidden in ('<', '>', '&', '"', "'", '\\', ';'):
            self.assertNotIn(forbidden, payload)

    def test_admin_actions_use_services_not_reconstructed_commands(self):
        menu = (SRC / "features/admin" / "ui" / "menu.as").read_text(encoding="utf-8")
        self.assertIn("WE_UI_RegisterProvider(", menu)
        self.assertNotIn("G_CmdExecute", menu)
        self.assertNotIn("client.execGameCommand", menu)
        commands = (SRC / "features" / "admin" / "commands.as").read_text(encoding="utf-8")
        self.assertIn('WE_Cmds_Add( "we_admin", "", "Open the operator menu", true', commands)

    def test_map_vote_holds_transition_and_lock(self):
        vote = (SRC / "features" / "mapvote" / "mapvote.as").read_text(encoding="utf-8")
        self.assertIn("WE_UI_PolicyAcquire", vote)
        self.assertIn("WE_UI_PolicyRelease", vote)
        self.assertIn("WE_Hooks_AddMatchStateFinishedBefore", vote)
        self.assertIn("WE_Hooks_AddCommandBefore", vote)
        self.assertIn("WE_Hooks_AddShutdown", vote)
        self.assertIn("callvotevalidate", vote)


if __name__ == "__main__":
    unittest.main()
