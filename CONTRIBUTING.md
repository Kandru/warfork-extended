# Contributing

- Features go in `src/we/` (`core/`, `utils/`, `player/`, `features/`). Do not edit `gamemodes/default/**` for features.
- Host tools: `make`, `zip`, `docker`. Python, Go, and AngelScript tests run in Docker via the Makefile; missing tools fail before any recipe runs.
- `make test` then `make prod` before a PR. `make test` runs the AngelScript API compile gate and executable suites, Python tool checks, Go tests, and a prod pk3 smoke.
- AngelScript tests live in `tests/as/suites/test_*.as` and use the deterministic fake engine in `tests/as/support/fake_engine.as`; `tests/as/README.md` explains how to add a test.
- New engine `GT_*` hook: add it to `ENGINE_HOOKS` and `HOOK_SIGS` in `scripts/inject/constants.py`.
- Release: bump `VERSION` (semver) on `main`. Actions builds the pk3 and `we-report-notify-linux-amd64`.

Command replies: `WE_Reply` + one `Send`. See `.cursor/rules/we-console.mdc` if you use Cursor.
