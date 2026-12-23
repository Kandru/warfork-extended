#!/usr/bin/env python3
"""Compile the Warfork API contract and run the AngelScript test suites.

The native host only embeds AngelScript and exposes a few diagnostics. This
script prepares production-shaped injection output, generates the compiler
contract from AS_API/v2, and drives the host. No Python code mirrors game logic.
"""

from __future__ import annotations

import argparse
import contextlib
import io
import os
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"
AS_DIR = ROOT / "tests/as"
TOOLS = AS_DIR / "tools"

if str(SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SCRIPTS))
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

from inject.constants import WE_MODULES  # noqa: E402
from inject.pipeline import run as inject_run, run_custom as inject_custom  # noqa: E402
from generate_contract import generate as generate_contract  # noqa: E402


class TestFailure(RuntimeError):
    pass


def quiet_call(label: str, fn) -> None:
    captured = io.StringIO()
    try:
        with contextlib.redirect_stdout(captured), contextlib.redirect_stderr(captured):
            fn()
    except SystemExit as exc:
        raise TestFailure(f"{label} failed:\n{captured.getvalue()}") from exc
    except BaseException:
        sys.stderr.write(captured.getvalue())
        raise


def run_command(command: list[str], *, capture: bool, verbose: bool) -> str:
    if verbose:
        print("$", " ".join(command))
    proc = subprocess.run(
        command,
        cwd=ROOT,
        text=True,
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.STDOUT if capture else None,
    )
    output = proc.stdout or ""
    if capture and proc.returncode != 0 and output:
        print(output, end="")
    if proc.returncode != 0:
        raise TestFailure(f"command failed ({proc.returncode}): {' '.join(command)}")
    return output


def compile_we_sources(out: pathlib.Path) -> list[pathlib.Path]:
    return [
        out / "progs" / "gametypes" / "we" / module
        for module in WE_MODULES
    ]


def prepare_environment(tmp: pathlib.Path) -> dict[str, pathlib.Path]:
    api_contract, _ = generate_contract(ROOT / "AS_API/v2")
    api_constants, _ = generate_contract(ROOT / "AS_API/v2", constants_only=True)
    contract_path = tmp / "api_contract.as"
    constants_path = tmp / "api_constants.as"
    contract_path.write_text(api_contract, encoding="utf-8")
    constants_path.write_text(api_constants, encoding="utf-8")

    outputs: dict[str, pathlib.Path] = {"contract": contract_path, "constants": constants_path}
    for mode in ("debug", "prod"):
        out = tmp / f"inject_{mode}"
        quiet_call(f"injection ({mode})",
                   lambda out=out, mode=mode: inject_run(mode=mode, root=ROOT, out=out))
        outputs[mode] = out

    custom = tmp / "inject_custom"
    quiet_call(
        "custom fixture injection",
        lambda: inject_custom(
            mode="prod", root=ROOT, custom_root=ROOT / "tests/fixtures/gt_minimal", out=custom
        ),
    )
    outputs["custom"] = custom
    return outputs


def contract_compile_files(env: dict[str, pathlib.Path], mode: str) -> list[pathlib.Path]:
    out = env[mode]
    return [
        AS_DIR / "support/foundation.as",
        AS_DIR / "support/contract_support.as",
        env["contract"],
        ROOT / "gamemodes/default/progs/shared/constants.as",
        *compile_we_sources(out),
        AS_DIR / "support/gt_orig.as",
        out / "progs/gametypes/we/gen/wrappers.as",
    ]


def runtime_files(env: dict[str, pathlib.Path], suites: list[pathlib.Path]) -> list[pathlib.Path]:
    out = env["prod"]
    return [
        env["constants"],
        ROOT / "gamemodes/default/progs/shared/constants.as",
        AS_DIR / "support/foundation.as",
        AS_DIR / "support/fake_engine.as",
        AS_DIR / "support/gt_orig.as",
        *compile_we_sources(out),
        out / "progs/gametypes/we/gen/wrappers.as",
        AS_DIR / "support/test_api.as",
        *suites,
    ]


def custom_contract_files(env: dict[str, pathlib.Path]) -> list[pathlib.Path]:
    custom = env["custom"]
    return [
        AS_DIR / "support/foundation.as",
        AS_DIR / "support/contract_support.as",
        env["contract"],
        ROOT / "gamemodes/default/progs/shared/constants.as",
        *compile_we_sources(env["prod"]),
        custom / "progs/gametypes/generic/shared.as",
        custom / "progs/gametypes/mini.as",
        custom / "progs/gametypes/we/gen/stubs_mini.as",
        custom / "progs/gametypes/we/gen/wrappers_mini.as",
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--runner",
        default=os.environ.get("WE_AS_RUNNER", ""),
        help="path to the native we-as-runner executable",
    )
    parser.add_argument("--filter", default="", help="only run tests whose name contains this text")
    parser.add_argument("--verbose", action="store_true", help="show compiler info and commands")
    args = parser.parse_args()

    runner = pathlib.Path(args.runner).expanduser() if args.runner else None
    if not runner or not runner.is_file():
        print(
            "AngelScript runner not found. Build tests/as or set WE_AS_RUNNER.",
            file=sys.stderr,
        )
        return 2
    runner = runner.resolve()

    suites = sorted((AS_DIR / "suites").glob("test_*.as"))
    if not suites:
        print("No AngelScript test suites found.", file=sys.stderr)
        return 1

    try:
        with tempfile.TemporaryDirectory(prefix="we-as-") as td:
            tmp = pathlib.Path(td)
            env = prepare_environment(tmp)

            print("== API compile gate ==")
            for label, files in (
                ("full/debug", contract_compile_files(env, "debug")),
                ("full/prod", contract_compile_files(env, "prod")),
                ("thin custom", custom_contract_files(env)),
            ):
                command = [
                    str(runner), "compile", "--module", "api_contract",
                    *(["--verbose"] if args.verbose else []),
                    *[str(path) for path in files],
                ]
                output = run_command(command, capture=True, verbose=args.verbose)
                if args.verbose and output:
                    print(output, end="")
                print(f"ok - compile {label}")

            print("== AngelScript runtime suites ==")
            files = runtime_files(env, suites)
            command = [
                str(runner), "run", "--module", "we_tests",
                *(["--filter", args.filter] if args.filter else []),
                *(["--verbose"] if args.verbose else []),
                *[str(path) for path in files],
            ]
            # Runtime output is the test report; stream it directly.
            proc = subprocess.run(command, cwd=ROOT)
            if proc.returncode != 0:
                raise TestFailure(f"AngelScript tests failed ({proc.returncode})")
    except TestFailure as exc:
        print(f"\nFAILED: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
