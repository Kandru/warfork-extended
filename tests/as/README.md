# AngelScript tests

The framework is written in AngelScript, so its tests are too. Python does not
reimplement framework helpers; it only prepares the build, invokes the native
runner, and tests Python-side tools.

## What runs

`make test-as` runs three phases:

1. **API compile gate** — generates a compilable contract from `AS_API/v2` and
   compiles every WE module plus generated wrappers in production and debug
   modes. It also compiles a thin custom gametype (`tests/fixtures/gt_minimal`)
   against the WE API.
2. **Runtime suites** — compiles all `suites/test_*.as` with the production
   wrapper and a deterministic fake Warfork engine, then runs every discovered
   `void test_*()` function in a fresh script engine.
3. **Failure report** — each test runs in isolation; failures include the test
   name, assertion label, and expected/actual values. An uncaught AngelScript
   exception names the script function and line.

```sh
make test-as
make test-as AS_FILTER=store
# With a locally built host:
cmake -S tests/as -B build/as && cmake --build build/as
make test-as AS_RUNNER=$PWD/build/as/we-as-runner
```

The Docker image pins AngelScript 2.38.0 (see `CMakeLists.txt`). No Warfork
server binary is required.

## Layout

| Path | Purpose |
|------|---------|
| `host/we_as_runner.cpp` | Native AngelScript host, bytecode isolation, diagnostics |
| `host/script_string.cpp` | Warfork-compatible `String` script type |
| `tools/generate_contract.py` | Generate declarations/constants from `AS_API/v2` |
| `support/contract_support.as` | Non-game foundation types for the compile gate |
| `support/fake_engine.as` | Deterministic fake engine, filesystem, world |
| `support/gt_orig.as` | Stand-ins for a wrapped gametype's original hooks |
| `support/test_api.as` | Assertions and small test helpers |
| `suites/test_*.as` | Executable tests, auto-discovered by prefix |

## Adding a test

Add a `void test_something()` function to a suite (or a new
`suites/test_area.as`). Start a server with `GT_InitGametype()` if the test goes
through commands or hooks. Build state with helpers from `fake_engine.as`:

- `WE_Fake_AddClient`, `WE_Fake_AddItem`, `WE_Fake_AddMap`
- `WE_Fake_Advance`, `WE_Fake_SetUnix`
- `WE_Fake_FSSeed`, `WE_Fake_FSGet`, `WE_Fake_FSExists`
- `WE_Fake_FSFailWritesFor` and `WE_Fake_FSClearFailures`

Use `WE_Test_Assert`, `WE_Test_EqualInt`, `WE_Test_EqualString`,
`WE_Test_Contains`, and the other helpers in `test_api.as`. A test function
must be self-contained; it gets a fresh engine, world, filesystem, and clock.

Prefer testing through the real boundary:

- commands: `GT_Command(client, "we_name", "args", argc)`
- hooks: `GT_ScoreEvent`, `GT_ThinkRules`, `GT_PlayerRespawn`,
  `GT_ScoreboardMessage`, `GT_MatchStateFinished`, `GT_Shutdown`
- durable effects: stored document contents and captured commands/messages

Use internal functions for pure codecs, parsers, and edge-case matrices.

`suites/test_i18n.as` enforces catalog completeness, English/German placeholder
parity, fallback behavior, and UTF-8 UI/printing. When adding user-facing text,
add the key and both translations first; the catalog test fails on missing or
mismatched entries. See `docs/i18n.md`.

## When production code uses a new engine API

1. Add and bind the behavior in `support/fake_engine.as`.
2. If it is part of the documented API, update `AS_API/v2`; the compile gate
   picks it up automatically.
3. Do not make a new call a silent no-op. Tests should be able to observe or
   control behavior the framework relies on.

The compile gate uses declarations generated from `AS_API/v2`; runtime tests use
the fake engine. Both compile the shipped scripts unmodified, so missing
symbols, signature changes, invalid AngelScript, and wrapper drift fail before
any test runs.

## Boundary

The fake engine covers the script-visible API and deterministic behavior the
framework uses. It does not emulate physics, networking, or real engine timing.
Use a real Warfork server for release smoke checks.
