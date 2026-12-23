"""Route gametype execGameCommand calls through the WE menu admission gate.

The helper only gates commands that are exactly one top-level ``mecu`` command;
all other commands pass through unchanged. This lets dynamic menu command
builders (for example bomb's weapon selection) be covered without parsing
buttons into framework actions.
"""

from __future__ import annotations

import re
from pathlib import Path

DEFAULT_MENU_CLASS = 3  # WE_UI_KIND_CRITICAL: never suppressed by a normal lock

# Optional per-file overrides, keyed by normalized progs-relative suffix.
# Stock gametype menus are all gameplay-critical (class/loadout selection).
MENU_CLASS_BY_FILE: dict[str, int] = {}


def _code_mask(src: str) -> str:
    """Replace strings and comments with spaces while preserving offsets/newlines."""
    out = list(src)
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if ch == "/" and nxt == "/":
            out[i] = out[i + 1] = " "
            i += 2
            while i < n and src[i] != "\n":
                out[i] = " "
                i += 1
            continue
        if ch == "/" and nxt == "*":
            out[i] = out[i + 1] = " "
            i += 2
            while i < n:
                if src[i] == "*" and i + 1 < n and src[i + 1] == "/":
                    out[i] = out[i + 1] = " "
                    i += 2
                    break
                if src[i] != "\n":
                    out[i] = " "
                i += 1
            continue
        if ch in ('"', "'"):
            quote = ch
            out[i] = " "
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    out[i] = " "
                    if src[i + 1] != "\n":
                        out[i + 1] = " "
                    i += 2
                    continue
                c = src[i]
                if c != "\n":
                    out[i] = " "
                i += 1
                if c == quote:
                    break
            continue
        i += 1
    return "".join(out)


_CALL_RE = re.compile(r"\.\s*execGameCommand\s*\(")
_RECEIVER_RE = re.compile(r"([A-Za-z_][A-Za-z0-9_]*(?:\s*\.\s*[A-Za-z_][A-Za-z0-9_]*)*)\s*$")


def _line_for(src: str, pos: int) -> int:
    return src.count("\n", 0, pos) + 1


def instrument_source(src: str, rel: str, menu_class: int = DEFAULT_MENU_CLASS) -> tuple[str, int]:
    """Return (rewritten source, number of calls routed through the gate)."""
    mask = _code_mask(src)
    edits: list[tuple[int, int, str]] = []
    last_end = -1

    for match in _CALL_RE.finditer(mask):
        dot = match.start()
        if dot < last_end:
            continue
        prefix = mask[:dot]
        recv = _RECEIVER_RE.search(prefix)
        if not recv:
            raise ValueError(
                f"{rel}:{_line_for(src, dot)}: unsupported execGameCommand receiver; "
                "route it through WE_UI_ExecGameCommand manually"
            )
        recv_start = recv.start()
        open_paren = mask.find("(", match.start())
        if open_paren < 0:
            raise ValueError(f"{rel}:{_line_for(src, dot)}: malformed execGameCommand call")

        depth = 0
        close = -1
        for i in range(open_paren, len(mask)):
            ch = mask[i]
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    close = i
                    break
        if close < 0:
            raise ValueError(f"{rel}:{_line_for(src, dot)}: unterminated execGameCommand call")

        receiver = src[recv_start:dot].strip()
        argument = src[open_paren + 1 : close].strip()
        if not argument:
            raise ValueError(f"{rel}:{_line_for(src, dot)}: empty execGameCommand argument")

        escaped = rel.replace("\\", "/").replace('"', "")
        replacement = (
            f'WE_UI_ExecGameCommand( {receiver}, {argument}, "{escaped}", {menu_class} )'
        )
        edits.append((recv_start, close + 1, replacement))
        last_end = close + 1

    if not edits:
        return src, 0
    out = src
    for start, end, replacement in reversed(edits):
        out = out[:start] + replacement + out[end:]
    return out, len(edits)


def instrument_gametype_menus(progs: Path) -> int:
    """Rewrite execGameCommand calls in packaged gametypes (not WE modules)."""
    gametypes = progs / "gametypes"
    if not gametypes.is_dir():
        return 0
    changed = 0
    for path in sorted(gametypes.rglob("*.as")):
        rel = path.relative_to(progs).as_posix()
        if rel.startswith("gametypes/we/"):
            continue
        src = path.read_text(encoding="utf-8", errors="replace")
        menu_class = DEFAULT_MENU_CLASS
        for suffix, cls in MENU_CLASS_BY_FILE.items():
            if rel.endswith(suffix):
                menu_class = cls
                break
        try:
            updated, count = instrument_source(src, rel, menu_class)
        except ValueError as exc:
            raise SystemExit(f"[inject] menu instrumentation failed: {exc}") from exc
        if count == 0:
            continue
        path.write_text(updated, encoding="utf-8")
        changed += count
        print(f"[inject] routed {count} execGameCommand call(s) in {rel}")
    return changed
