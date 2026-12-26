from __future__ import annotations

import re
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
        types = (SRC / "ui" / "types.as").read_text(encoding="utf-8")
        render = (SRC / "ui" / "render.as").read_text(encoding="utf-8")
        gateway = (SRC / "ui" / "gateway.as").read_text(encoding="utf-8")
        self.assertIn('WE_UI_ACTION_COMMAND = "we_ui_action"', types)
        self.assertIn("WE_UI_ACTION_COMMAND + \" \" + token.id", render)
        # CG_SC_MenuCustom prepends "cmd " itself; a second prefix would break.
        self.assertNotIn('"cmd we_ui_action', render)
        self.assertNotIn("we_ui_act", render)
        allowed_line = next(
            line for line in render.splitlines() if "WE_UI_TEXT_CHARS =" in line
        )
        payload = allowed_line.split("=", 1)[1].strip().strip('";')
        for forbidden in ('<', '>', '&', '"', "'", '\\', ';'):
            self.assertNotIn(forbidden, payload)
        # Every provider must register an authorization callback, and the
        # gateway must invoke it before rendering and before executing tokens.
        self.assertIn("WE_UI_AuthorizeFn@ authorize", types)
        providers = (SRC / "ui" / "providers.as").read_text(encoding="utf-8")
        self.assertIn("@authorize == null", providers)
        self.assertIn("provider.authorize(", gateway)
        self.assertIn("WE_UI_ProviderAuthorized(", gateway)

    def test_admin_actions_use_services_not_reconstructed_commands(self):
        menu = (SRC / "features/admin" / "ui" / "menu.as").read_text(encoding="utf-8")
        self.assertIn("WE_UI_RegisterProvider(", menu)
        self.assertIn("@WE_AdminUI_Authorize", menu)
        self.assertNotIn("G_CmdExecute", menu)
        self.assertNotIn("client.execGameCommand", menu)
        commands = (SRC / "features" / "admin" / "commands.as").read_text(encoding="utf-8")
        self.assertIn('WE_Cmds_Add( "we_admin", "", WE_I18N_CMD_ADMIN_DESC, true', commands)

    def test_admin_settings_cover_every_user_cvar(self):
        settings = (SRC / "features" / "admin" / "ui" / "settings.as").read_text(
            encoding="utf-8"
        )
        cvars = (SRC / "core" / "cvars.as").read_text(encoding="utf-8")
        configured = set(re.findall(r"\bCvar\s+(we_[A-Za-z0-9_]+)\s*\(", cvars))
        expected = configured - {"we_owners", "we_startmap_done"}
        listed = set(
            re.findall(r'WE_AdminSettings_Add(?:Choice)?\(\s*"([^"]+)"', settings)
        )
        self.assertEqual(listed, expected)
        get_body = settings.split("String WE_AdminSettings_GetString", 1)[1].split(
            "int WE_AdminSettings_GetInt", 1
        )[0]
        set_body = settings.split("void WE_AdminSettings_SetString", 1)[1].split(
            "String WE_AdminSettings_ValueLabel", 1
        )[0]
        for key in expected:
            self.assertIn(f'"{key}"', get_body, key)
            self.assertIn(f'"{key}"', set_body, key)

    def test_map_vote_registers_authorization(self):
        vote = (SRC / "features" / "mapvote" / "mapvote.as").read_text(encoding="utf-8")
        self.assertIn("@WE_MapVote_Authorize", vote)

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
