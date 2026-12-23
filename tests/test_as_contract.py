from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / "tests/as/tools"
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

from generate_contract import generate  # noqa: E402


class TestApiContractGenerator(unittest.TestCase):
    def test_full_contract_covers_api_headers(self):
        text, _ = generate(ROOT / "AS_API/v2")
        for expected in (
            "class Client",
            "class Entity",
            "class Match",
            "enum hudstats_e",
            "enum matchstates_e",
            "funcdef void entTouch(",
            "int get_playerNum()",
            "Entity @ G_GetEntity(int entNum)",
            "const uint levelTime = 0;",
        ):
            self.assertIn(expected, text)

    def test_parameter_names_are_valid_angel_script(self):
        text, _ = generate(ROOT / "AS_API/v2")
        self.assertNotIn("@item a", text)
        self.assertNotIn("int a1 a", text)
        self.assertNotIn("String @ a1", text)
        self.assertIn("G_PrintMsg(Entity @a1, const String &in a2)", text)
        self.assertIn("getItemWeight(const Item @item)", text)

    def test_constants_are_enum_only(self):
        text, _ = generate(ROOT / "AS_API/v2", constants_only=True)
        self.assertIn("enum", text)
        self.assertIn("MATCH_STATE_PLAYTIME", text)
        self.assertNotIn("class Client", text)
        self.assertNotIn("G_GetClient", text)

    def test_generation_is_deterministic(self):
        first, _ = generate(ROOT / "AS_API/v2")
        second, _ = generate(ROOT / "AS_API/v2")
        self.assertEqual(first, second)


if __name__ == "__main__":
    unittest.main()
