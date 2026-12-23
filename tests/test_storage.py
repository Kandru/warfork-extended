from __future__ import annotations

import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"
if str(SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SCRIPTS))

from inject.constants import MAX_SCRIPT_SECTION, WE_MODULES  # noqa: E402
from inject.sources import script_section_path  # noqa: E402

SRC = ROOT / "src/we"
RAW_IO = re.compile(
    r"\b(?:WE_LoadFile|WE_WriteFile|WE_TryLock|WE_Unlock|G_WriteFile|G_AppendToFile)\s*\("
)


class TestSourceLayout(unittest.TestCase):
    def test_manifest_lists_every_source_once(self):
        actual = sorted(
            p.relative_to(SRC).as_posix()
            for p in SRC.rglob("*.as")
            if p.name != "version.as"
        )
        self.assertEqual(len(WE_MODULES), len(set(WE_MODULES)), "duplicate module")
        listed = [m for m in WE_MODULES if m != "core/version.as"]
        self.assertEqual(sorted(listed), actual)

    def test_injected_paths_fit_engine_limit(self):
        for module in WE_MODULES:
            path = script_section_path(f"we/{module}")
            self.assertLessEqual(len(path), MAX_SCRIPT_SECTION, path)

    def test_features_do_not_own_file_io_or_locking(self):
        allowed = {"storage", "utils"}
        for path in SRC.rglob("*.as"):
            rel = path.relative_to(SRC)
            if rel.parts[0] in allowed:
                continue
            text = path.read_text(encoding="utf-8")
            self.assertIsNone(RAW_IO.search(text), f"raw storage access in {rel}")


class TestCommandOwnership(unittest.TestCase):
    def test_admin_commands_are_operator_only(self):
        admin = (SRC / "features/admin/commands.as").read_text(encoding="utf-8")
        calls = re.findall(r"WE_Cmds_Add\s*\((.*?)\);", admin, re.S)
        self.assertGreater(len(calls), 0)
        for call in calls:
            args = [a.strip() for a in call.split(",")]
            self.assertIn("true", args, call)

    def test_only_admin_registers_operator_commands(self):
        for path in SRC.rglob("*.as"):
            if path.name == "commands.as" and path.parent.name == "admin":
                continue
            text = path.read_text(encoding="utf-8")
            for call in re.findall(r"WE_Cmds_Add\s*\((.*?)\);", text, re.S):
                args = [a.strip() for a in call.split(",")]
                self.assertNotIn("true", args, str(path.relative_to(SRC)))


if __name__ == "__main__":
    unittest.main()
