from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
I18N = ROOT / "src" / "we" / "core" / "i18n.as"
CVARS = ROOT / "src" / "we" / "core" / "cvars.as"
CONFIG = ROOT / "configs" / "warfork-extended.cfg.example"


class TestI18nCatalog(unittest.TestCase):
    def test_enum_and_catalog_are_contiguous_and_aligned(self):
        text = I18N.read_text(encoding="utf-8")
        enum = re.findall(
            r"^\s*WE_I18N_([A-Z0-9_]+) = (\d+),?$", text, re.MULTILINE
        )
        keys = [key for key, _ in enum if key != "COUNT"]
        numbers = [int(value) for key, value in enum if key != "COUNT"]
        self.assertEqual(numbers, list(range(len(keys))), "enum values must be contiguous")

        catalog = re.findall(
            r"^\s*WE_I18n_Add\( WE_I18N_([A-Z0-9_]+),", text, re.MULTILINE
        )
        self.assertEqual(catalog, keys, "catalog order must match enum order")
        self.assertEqual(len(catalog), len(set(catalog)), "duplicate catalog key")

        count = re.search(r"WE_I18N_COUNT = (\d+)", text)
        self.assertIsNotNone(count)
        self.assertEqual(int(count.group(1)), len(keys))

    def test_catalog_entries_have_no_colors_or_newlines(self):
        for line in I18N.read_text(encoding="utf-8").splitlines():
            if "WE_I18n_Add(" not in line:
                continue
            self.assertNotIn("^", line, line)
            self.assertNotIn("\\n", line, line)

    def test_language_cvar_defaults_and_example(self):
        cvars = CVARS.read_text(encoding="utf-8")
        self.assertRegex(
            cvars,
            r'Cvar\s+we_language\s*\(\s*"we_language"\s*,\s*"en"\s*,\s*0\s*\)',
        )
        config = CONFIG.read_text(encoding="utf-8")
        self.assertIn('set we_language "en"', config)


if __name__ == "__main__":
    unittest.main()
