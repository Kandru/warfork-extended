from __future__ import annotations

import ast
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "src/we/features/awards/catalog.as"
EXAMPLE = ROOT / "configs/awards.txt.example"

ALLOWED_LIMITS = {"once", "always", "round", "session", "hour", "day", "week", "month"}
TRIGGERS = {
    "kill",
    "death",
    "suicide",
    "damage_dealt",
    "damage_taken",
    "weapon_hit",
    "key",
    "shots",
    "hits",
    "item",
    "carrier",
    "tick",
    "manual",
}


def built_in_catalog() -> str:
    text = CATALOG.read_text(encoding="utf-8")
    block = re.search(r"const String WE_AWARDS_DEFAULT =\s*(.*?);\s*\n", text, re.S)
    if not block:
        raise AssertionError("WE_AWARDS_DEFAULT not found")
    parts = re.findall(r'"((?:\\.|[^"\\])*)"', block.group(1))
    return "".join(ast.literal_eval(f'"{part}"') for part in parts)


def active_lines(text: str) -> list[str]:
    return [
        line.strip()
        for line in text.splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]


def split_award(line: str) -> tuple[str, str, str, str, str, str]:
    fields = line.split("|")
    if len(fields) != 6:
        raise AssertionError(f"expected 6 fields, got {len(fields)}: {line}")
    return tuple(field.strip() for field in fields)  # type: ignore[return-value]


class TestAwardCatalog(unittest.TestCase):
    def test_default_seed_matches_example(self):
        builtin = active_lines(built_in_catalog())
        example = active_lines(EXAMPLE.read_text(encoding="utf-8"))
        self.assertEqual(example, builtin)

    def test_defaults_have_only_bounded_limits(self):
        ids: set[str] = set()
        expected = {
            "first_blood": "round",
            "payback": "always",
            "killing_spree": "always",
            "rampage": "month",
            "excellent": "day",
            "triple_threat": "hour",
            "massacre": "week",
            "untouchable": "once",
            "long_shot": "week",
            "midair": "week",
            "aerial_ace": "week",
            "breakneck": "week",
            "humiliation": "session",
            "killing_machine": "session",
            "heavy_hitter": "round",
            "objective_carrier": "session",
            "carrier_hunter": "session",
            "power_player": "day",
            "armored": "day",
        }
        lines = active_lines(built_in_catalog())
        self.assertEqual(len(lines), len(expected))
        for line in lines:
            ident, enabled, limit, title, desc, rules = split_award(line)
            self.assertNotIn(ident, ids)
            ids.add(ident)
            self.assertEqual(enabled, "1", ident)
            self.assertIn(limit, ALLOWED_LIMITS, ident)
            self.assertEqual(limit, expected[ident], ident)
            self.assertNotEqual(limit, "every", ident)
            self.assertTrue(title, ident)
            self.assertTrue(desc, ident)
            clauses = [part.strip() for part in rules.split(";") if part.strip()]
            self.assertGreater(len(clauses), 0, ident)
            for clause in clauses:
                trigger = clause.split()[0]
                self.assertIn(trigger, TRIGGERS, f"{ident}: {clause}")
        self.assertEqual(ids, set(expected))

    def test_example_documents_limits_and_rule_shape(self):
        text = EXAMPLE.read_text(encoding="utf-8")
        for limit in ALLOWED_LIMITS:
            self.assertIn(limit, text)
        self.assertIn("id|enabled|limit|title|description|rules", text)
        self.assertIn("manual", text)
        self.assertIn("item", text)
        self.assertIn("carrier", text)
        self.assertNotIn("freq:", text)
        self.assertLessEqual(len(active_lines(text)), 20)

    def test_claim_keys_do_not_share_lifetime_namespace(self):
        text = CATALOG.read_text(encoding="utf-8")
        self.assertIn('WE_AWARD_KEY_PREFIX = "award_"', text)
        self.assertIn('WE_AWARD_CLAIM_KEY_PREFIX = "awardclaim_"', text)
        self.assertNotIn("WE_AWARD_CLAIM_SUFFIX", text)


if __name__ == "__main__":
    unittest.main()
