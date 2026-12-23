from __future__ import annotations

from pathlib import Path

from .adapters import apply_stats_adapters
from .constants import ENGINE_HOOKS, WE_GT_DIR, we_include
from .merge import merge_custom_only, merge_sources, read_version
from .menus import instrument_gametype_menus
from .rename import inject_as_files
from .sources import copy_we_sources, patch_gt_files
from .stubs import write_stubs
from .wrappers import generate_wrappers


def _print_stub_summary(per_gt: dict[str, set[str]]) -> None:
    for stem, found in sorted(per_gt.items()):
        missing = [n for n in ENGINE_HOOKS if n not in found]
        if missing:
            print(f"[inject] {stem}: stubs for {', '.join(missing)}")


def run(
    *,
    mode: str,
    root: Path,
    out: Path,
    include_custom: bool = False,
    custom_root: Path | None = None,
) -> int:
    """Inject WE into default (and optionally overlaid custom) gametypes."""
    root = root.resolve()
    out = out.resolve()
    version = read_version(root)
    debug = mode == "debug"

    print(f"[inject] mode={mode} version={version}")
    print(f"[inject] out={out}")

    progs = merge_sources(
        root,
        out,
        include_custom=include_custom,
        custom_root=custom_root if include_custom else None,
    )
    per_gt = inject_as_files(progs)
    apply_stats_adapters(progs)
    instrument_gametype_menus(progs)
    copy_we_sources(root, progs, version)
    stub_includes = write_stubs(progs, per_gt)

    wrappers = generate_wrappers(mode, debug=debug)
    gen = progs / "gametypes" / WE_GT_DIR / "gen"
    gen.mkdir(parents=True, exist_ok=True)
    (gen / "wrappers.as").write_text(wrappers, encoding="utf-8")
    patch_gt_files(progs, stub_includes)

    _print_stub_summary(per_gt)
    print(f"[inject] gametypes: {len(per_gt)}")
    print("[inject] done")
    return 0


def run_custom(
    *,
    mode: str,
    root: Path,
    custom_root: Path,
    out: Path,
) -> int:
    """Thin custom-GT inject: no WE AS copy; stubs/wrappers unique per GT stem.

    The custom .gt lists we/* and we_* shared/generic paths that
    resolve from the WE pk3 on the server VFS at load time.
    """
    root = root.resolve()
    custom_root = custom_root.resolve()
    out = out.resolve()
    version = read_version(root)
    debug = mode == "debug"

    print(f"[inject] mode={mode} version={version} (custom-only)")
    print(f"[inject] custom_root={custom_root}")
    print(f"[inject] out={out}")

    progs = merge_custom_only(custom_root, out)
    per_gt = inject_as_files(progs)
    instrument_gametype_menus(progs)
    # Do not copy src/we — WE modules come from the WE pk3 via VFS.
    stub_includes = write_stubs(progs, per_gt)

    wrappers = generate_wrappers(mode, debug=debug)
    gen = progs / "gametypes" / WE_GT_DIR / "gen"
    gen.mkdir(parents=True, exist_ok=True)

    wrapper_includes: dict[str, str] = {}
    for stem in per_gt:
        name = f"wrappers_{stem}.as"
        (gen / name).write_text(wrappers, encoding="utf-8")
        wrapper_includes[stem] = we_include(f"gen/{name}")

    patch_gt_files(progs, stub_includes, wrapper_includes=wrapper_includes)

    _print_stub_summary(per_gt)
    print(f"[inject] gametypes: {len(per_gt)}")
    print("[inject] done")
    return 0
