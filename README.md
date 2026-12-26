# Warfork Extended

[![CI](https://github.com/derkalle4/warfork-extended/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/derkalle4/warfork-extended/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/derkalle4/warfork-extended?display_name=tag&sort=semver)](https://github.com/derkalle4/warfork-extended/releases/latest)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

Warfork Extended is a server-side framework for [Warfork](https://warfork.com).
It wraps the stock gametypes as `we_*` variants and adds persistent player
profiles, statistics, operator tools, awards, player reports, and optional
moderation and convenience features.

The wrapped gametypes keep their original rules. Features can be enabled or
disabled independently, and disabling a feature does not delete its stored data.

## Features

| Feature | What it provides | Control (default) |
|---------|------------------|-------------------|
| Statistics | Server-wide and per-player leaderboards, per-mode ratings, overall and current-period totals, and per-map race bests through `we_stats` / `we_statistics`. | `we_feature_stats` (`1`) |
| Persistent profiles | SteamID64-keyed player profiles, connection history, recent-disconnect lookup, and public player-data storage for custom gametypes. | Always available with `we_enabled` (`1`) |
| Operator administration | Player lookup, kick, ban/unban, respawn, team changes, item management, award administration, and menu-managed admin grants. Operators are engine `op` clients, SteamIDs listed in `we_owners`, or menu-managed SteamIDs stored in `warfork-extended/admins.txt`. | `we_owners` (empty) |
| Awards | A data-driven catalog of composable awards using event triggers, player facts, aggregates, and time windows. Awards can be granted once per player, every time, or at most once per round, map session, UTC hour/day/week/month. Operators can also grant or remove counts. | `we_feature_awards` (`1`), `awards.txt` |
| Player reports | Players can report another player with a reason. Entries are appended to a report log and can be forwarded to Discord by the optional notifier. | `we_feature_report` (`1`) |
| Discord report notifications | Optional Go tool that watches `report.txt` and posts new reports to Discord webhooks. | Optional, in [`tools/report-notify/`](tools/report-notify/) |
| Ban list | SteamID-keyed bans with enforcement on join and periodic checks. Banning also supports recently disconnected players. | `we_feature_banlist` (`1`) |
| Weapon controls | Operators can give or remove items selected by item tag, name, short name, or classname, and strip all weapons and ammo from a player. | `we_feature_weapon` (`1`) |
| Respawn | Operators can force-respawn a player. | `we_feature_respawn` (`1`) |
| Team changes | Operators can move a player to any joinable team. | `we_feature_changeteam` (`1`) |
| Start-map selection | Picks a random installed map once per server process from `we_startmap_list`, falling back to `g_maplist`. | `we_feature_startmap` (`1`) |
| End-of-match map vote | Holds postmatch, offers a graphical `mecu` ballot with live totals and vote changes, blocks native map callvotes while active, and loads the winning map. | `we_feature_mapvote` (`0`), `we_mapvote_list` |
| Welcome message | Gives authenticated players a short welcome message and points them to `we_help`. | `we_feature_welcome` (`1`) |
| Operator announcements | Announces when an operator joins the game. | `we_feature_opannounce` (`1`) |
| Scoreboard clan tags | Applies an operator clan tag and hides a configured reserved clan tag for non-operators. | `we_feature_clan` (`0`) |
| Nickname moderation | Warns players who repeatedly change their name in-game, then bans and kicks them. | `we_feature_nickban` (`0`) |
| Console theme | Assigns colors to roles such as accents, errors, warnings, and success messages. | `theme.txt` |
| Localization | Server-wide English and German (informal Du) default plus per-user language overrides through `we_settings` for messages, command help, and menus sent to that user. Unsupported values fall back to English. | `we_language` (`en`) |
| Custom gametype API | Player-data accessors and named key-value documents that custom gametypes can use through the public API. | Available with `we_enabled` (`1`) |

Feature toggles control runtime behavior only; server files and saved player
data remain in place when a feature is turned off.

### Commands

Run `we_help` in game for the authoritative list of commands, arguments, and
permissions.

| Command | Access | Purpose |
|---------|--------|---------|
| `we_help` | Everyone | List commands, parameters, descriptions, and permissions. |
| `we_stats` / `we_statistics` | Everyone | Show global, player, and race statistics. Run `we_help` for the available filters. |
| `we_awards` | Everyone | Show the award catalog and your own award counts. |
| `we_report <userid> <reason>` / `report` | Everyone | Report a player. The reason must be at least three characters, with a 60-second cooldown between reports. |
| `we_users` | Operator | List connected players. |
| `we_kick <userid> [reason]` | Operator | Kick a player. |
| `we_ban <target> [reason]` | Operator | Ban a player by userid, name, or SteamID. |
| `we_unban [index]` | Operator | Remove a ban by its list index. Run without arguments to show the list. |
| `we_weaponGive <userid> <weaponid>` | Operator | Give an item to a player. |
| `we_weaponRemove <userid> <weaponid>` | Operator | Remove an item from a player. |
| `we_weaponStrip <userid>` | Operator | Remove all weapons and ammo from a player. |
| `we_respawn <userid>` | Operator | Force-respawn a player. |
| `we_changeteam <userid> <team>` | Operator | Move a player to a joinable team. |
| `we_awardGive <userid> <award_id>` | Operator | Grant a catalog award. |
| `we_awardRemove <userid> <award_id>` | Operator | Remove one count of a catalog award. |
| `we_admin` | Operator | Open the server-driven operator menu. Nested screens have Back navigation; the menu manages active bans (newest first), lists owners, lets operators use Manage admins to add or remove local UI-managed admins and owners additionally manage global admins, controls Warfork's native bot count/difficulty/personality/dummy settings (including respawning bots), and shows every `we_*` setting with runtime editing for toggles/numeric values. |
| `we_settings` | Everyone | Open your personal settings menu. Choose English, Deutsch, or inherit the server default (`we_language`). The choice applies immediately to messages, command help, and menus sent to you, including your share of server-wide announcements. |
| `we_vote` | Everyone | Open the active end-of-match map vote. |

Most player-targeted commands accept a player slot/userid or a unique,
case-insensitive name fragment. `we_ban` also accepts SteamID fragments and
recently disconnected players, which are numbered from 900 in the target list.
Ambiguous targets show the matches instead of acting. Kick, ban, and report
refuse the acting player as their own target.

<details>
<summary>Command screenshots</summary>

![we_help command output](images/command_we_help.png)

![we_awards command output](images/command_we_awards.png)

![we_report command output](images/command_report.png)

![we_users command output](images/command_we_users.png)

![we_ban command output](images/command_we_ban.png)

![we_weaponGive command output](images/command_we_weapon.png)

</details>

## Installation and configuration

### Install on a server

You need a Warfork dedicated server and its `basewf` game directory. Building
from source is not required to install a release.

1. Download `gt_warfork_extended_<version>.pk3` from the
   [latest release](https://github.com/derkalle4/warfork-extended/releases/latest).
2. Place it directly in `basewf`. Remove any older
   `gt_warfork_extended_*.pk3` files first; do not keep multiple versions
   installed.
3. Select a wrapped gametype in your server configuration, for example
   `set g_gametype "we_bomb"`.
4. Add the settings you need to `server.cfg`. Start from
   [`configs/warfork-extended.cfg.example`](configs/warfork-extended.cfg.example),
   which documents all user-facing settings. Do not load its settings from the
   gametype.
5. Restart the server. A successful load prints
   `warfork-extended <version> initialized` in the server console.

The release includes wrappers for all stock Warfork gametypes: `we_dm`,
`we_duel`, `we_ffa`, `we_tdm`, `we_ca`, `we_bomb`, `we_ctf`, `we_ctftactics`,
`we_headhunt`, `we_race`, `we_da`, `we_rekt`, and `we_tutorial`. The original
gametypes remain available.

### Configure

A minimal server configuration is:

```cfg
set we_enabled "1"
set we_owners "76561198000000000, 76561198000000001"
set g_gametype "we_bomb"
```

- `we_enabled` (`1`) is the master switch for framework commands, hooks, and
  feature behavior. Setting it to `0` leaves wrapped gametypes running their
  original rules.
- `we_owners` is a comma-separated list of SteamID64 owners. Spaces and
  tabs are allowed. They receive the same privileges as engine `op` clients and
  appear as owners in the `we_admin` menu. Admins granted through `we_admin` are
  stored separately in `warfork-extended/admins.txt`; configured `we_owners`
  entries are read-only in the menu.
- Feature toggles use `we_feature_*` cvars; see the feature table for names and
  defaults. The framework does not rewrite your configuration files; you
  control all settings through server cvars. The `we_admin` Settings screen
  reflects every user-facing `we_*` cvar and can change toggles/numeric values
  for the current server session; edit `server.cfg` to persist changes.
- The `we_admin` **Bots** screen exposes Warfork's native bot controls: add or
  remove one bot, respawn all current bots, difficulty (`sv_skilllevel`),
  personality (`sv_botpersonality`), and dummy mode (`bot_dummy`). Warfork has
  no per-bot identity or team editing API, so the engine chooses bot names,
  models, skins, and teams from the current population rules. Gametypes with a
  fixed `numBots` own their bot count and reject add/remove. Difficulty is
  latched by the engine and applies on the next map; personality applies when
  bots spawn, so use **Respawn Bots** to apply it to the current population.
- Statistics behavior is tuned with `we_stats_min_players` (`2`),
  `we_stats_include_bots` (`0`), and `we_stats_retention_days` (`30`). Bots
  never own statistics, and the player minimum counts distinct humans.
- Award messages can be controlled separately with `we_awards_center_message`
  and `we_awards_chat_message` (both `1` by default).
- `we_startmap_list` overrides `g_maplist` for start-map selection.
- `we_clan_tag` sets the operator clan tag; `we_clan_reserved` sets the clan
  tag to hide for non-operators.
- `we_pagination_page_size` (`10`, range 1–50) sets the shared page size for
  paginated output.
- `we_debug` (`0`) enables extra wrapper debug prints in debug builds;
  production builds do not include those prints.
- `we_language` (`en`) selects the **server-wide default** language for
  player/operator messages, command help, and menus. Supported values are `en`
  (English) and `de` (German, informal Du). Unsupported or empty values fall
  back to `en`; missing German entries fall back to English. Changes apply
  immediately and are also available in the `we_admin` Settings screen.
  Individual players can override the default for themselves through
  `we_settings`; the personal choice is stored in their profile as
  `ui_language` and also applies to their share of broadcasts. Clearing the
  override inherits the current server default again. See
  [`docs/i18n.md`](docs/i18n.md) for the translation and localization guide.

The full annotated settings reference is
[`configs/warfork-extended.cfg.example`](configs/warfork-extended.cfg.example).

Two runtime files are intended to be edited by server owners:

- [`configs/awards.txt.example`](configs/awards.txt.example) documents the
  award catalog format, limits, and defaults. When awards are enabled and
  `warfork-extended/global/awards.txt` is missing, the framework writes the default
  catalog there. Awards are loaded when the gametype initializes, so edit the
  runtime file and restart the server or change maps.
- [`configs/theme.txt.example`](configs/theme.txt.example) lists the console
  color roles and available color names. Defaults are written to
  `warfork-extended/global/theme.txt` when it is missing. The theme loads when the
  gametype initializes, so restart the server or change maps after editing it.

### Optional Discord report notifications

The report notifier is a separate optional Go tool; the server does not require
it. It watches one or more `report.txt` files and posts new report entries to
Discord webhooks. See [`tools/report-notify/`](tools/report-notify/) for its
source, configuration, and service files.

1. From a checkout, build and install it with `make go-install`; otherwise
   download `we-report-notify-linux-amd64` from the latest release, place it
   next to a `config.yaml`, and make it executable.
2. Copy
   [`config.yaml.example`](tools/report-notify/config.yaml.example) to
   `config.yaml` and set at least one webhook and the path to each server's
   `warfork-extended/servers/<server-id>/report.txt`.
3. Run it as a long-running service using
   [`we-report-notify.service.example`](tools/report-notify/we-report-notify.service.example),
   or run it periodically with `-cron` using
   [`crontab.example`](tools/report-notify/crontab.example).

After successfully posting reports, the notifier truncates the processed report
file.

## Server files and folders

All paths below are relative to the server's `basewf/` directory. Persistent
data lives under `warfork-extended/`.

Persistent data is split into a global area shared by every server and a
server-local area selected by `we_server_id`. When `we_server_id` is empty, an
ID is generated from the normalized `sv_hostname` and `net_port`. Set an
explicit, stable ID if either value can change.

| Path | Created or updated when | Purpose |
|------|-------------------------|---------|
| `warfork-extended/global/` | Shared data is first written | Documents used by every server on this host. |
| `warfork-extended/global/banlist.txt` | A ban is added or removed | Global ban records keyed by SteamID. |
| `warfork-extended/global/admins.txt` | A global admin grant is changed | Global managed operator grants, merged with `we_owners`, local grants, and engine `op` status. |
| `warfork-extended/global/awards.txt` | Initialization with awards enabled if missing; edited by server owners | Shared award catalog. |
| `warfork-extended/global/theme.txt` | First initialization if missing; edited by server owners | Shared console color roles. |
| `warfork-extended/global/kv/<name>.txt` | A gamemode calls `WE_KvGlobalSet` | Public key-value document shared by all servers. |
| `warfork-extended/servers/<server-id>/` | Local data is first written | Documents owned by one server. |
| `warfork-extended/servers/<server-id>/users/<SteamID>.txt` | A player joins or changes userinfo, changes a personal setting, or custom data is written | Profile snapshot, connection stamps, award progress, personal settings (`ui_language`), and `cust_*` fields. |
| `warfork-extended/servers/<server-id>/stats/` | The first eligible statistics session is recorded | Per-server player and race statistics. |
| `warfork-extended/servers/<server-id>/stats/index.txt` | The first player is added to statistics | Index of known SteamIDs and display names. |
| `warfork-extended/servers/<server-id>/stats/players/<SteamID>.txt` | A player's session finishes | Summaries, recent-session history, and race bests. |
| `warfork-extended/servers/<server-id>/admins.txt` | A local admin grant is changed | Operator grants for this server only. |
| `warfork-extended/servers/<server-id>/recent_disconnects.txt` | A player disconnects | Recent-player index for this server. |
| `warfork-extended/servers/<server-id>/report.txt` | A player report is filed | Report log consumed by the optional notifier. |
| `warfork-extended/servers/<server-id>/kv/<name>.txt` | A gamemode calls `WE_KvLocalSet` | Public key-value document for this server only. |
| `warfork-extended/lock.txt` | A storage batch acquires or releases the host-wide lease | Empty when free; otherwise a token, server ID, acquisition time, and two-second expiry. |

A batch groups all dirty documents and commits them under one lock acquisition;
concurrent updates are re-read and merged after the lease is held. An expired or
foreign lease is never cleared by an old holder because release checks the exact
token. Runtime files are created automatically; copy the whole directory to back
up data.

All persistent documents are loaded once at map start into an in-memory cache,
which is the source of truth for that map; player profile documents are loaded
when the player joins. Changes update the cache immediately and dirty documents
are flushed at map end (or immediately for critical operations). The optional
notifier may truncate `report.txt`; do not treat it as archival storage if the
notifier is running.

## Development and build

Python, Go, and AngelScript test toolchains run in Docker through the Makefile,
so no local Python, Go, or C++ installation is required. On the host you need
`make`, a POSIX shell, Docker (with the daemon running), `zip`, and standard
coreutils. The Makefile checks required host tools before running recipes.

`make dev` and `make install-dev` also need the path to your local Warfork
server's `basewf` directory. Copy the example configuration and set it:

```bash
cp config.mk.example config.mk
# Edit WARFORK_BASEWF in config.mk
```

A typical workflow is `make test` before committing, `make prod` to produce the
release package, and `make dev` to build and install a debug package locally.

| Target | What it does | Output or destination |
|--------|--------------|-----------------------|
| `make help` | Show targets, options, and configuration help. This is the default target. | Console output |
| `make test` | Run the AngelScript API compile gate and suites, Python tool tests, Go tests and vet, then the production package smoke test. | Test results; also builds `dist/prod/gt_warfork_extended_<version>.pk3` |
| `make test-as` | Compile injected scripts against `AS_API/v2` and run executable AngelScript suites against the deterministic fake engine. | Test results |
| `make test-py` | Run the Python unit test suite in Docker. | Test results |
| `make test-go` | Run `go test ./...` and `go vet ./...` for the report notifier in Docker. | Test results |
| `make test-pk3` | Build the production package and run its smoke test. | `dist/prod/gt_warfork_extended_<version>.pk3` |
| `make dev` | Inject in debug mode, package, and install into `WARFORK_BASEWF`. Removes existing `gt_warfork_extended_*.pk3` files from that folder first. | `WARFORK_BASEWF/gt_warfork_extended_<version>.pk3` |
| `make prod` | Inject in production mode and package the release. | `dist/prod/gt_warfork_extended_<version>.pk3` |
| `make inject-dev` | Run the debug injection step without packaging. | `dist/debug/progs/` |
| `make inject-prod` | Run the production injection step without packaging. | `dist/prod/progs/` |
| `make pack-dev` | Run `inject-dev` and zip the result. | `dist/debug/gt_warfork_extended_<version>.pk3` |
| `make pack-prod` | Run `inject-prod` and zip the result. | `dist/prod/gt_warfork_extended_<version>.pk3` |
| `make install-dev` | Run `pack-dev` and copy the package into `WARFORK_BASEWF`, replacing existing `gt_warfork_extended_*.pk3` files there. | `WARFORK_BASEWF/gt_warfork_extended_<version>.pk3` |
| `make custom CUSTOM_ROOT=<gt-repo> PK3=<out.pk3>` | Inject hooks into a custom gametype and package a thin pk3. The WE pk3 must already be installed on the server. | `<out.pk3>`; staging in `dist/custom/` |
| `make go` | Build the report notifier in Docker. | `dist/go/we-report-notify` |
| `make go-release` | Build a static Linux amd64 report notifier for CI and releases. | `dist/go/we-report-notify-linux-amd64` |
| `make go-install` | Build the notifier, install it under `PREFIX`, and copy the example config as `config.yaml` unless one already exists. | `PREFIX/we-report-notify` and `PREFIX/config.yaml` (default `PREFIX=/opt/we-report-notify`) |
| `make clean` | Remove generated build output. | Deletes `dist/` and top-level `gt_warfork_extended_*.pk3` files |

Options can be passed on the command line:

| Option | Default | Effect |
|--------|---------|--------|
| `WARFORK_BASEWF` | None; required for `dev` and `install-dev` | Local server `basewf` directory, normally set in `config.mk`. |
| `CUSTOM_ROOT` | None | Custom gametype source directory. Required by `custom`; also used as the overlay source with `INCLUDE_CUSTOM=1`. |
| `PK3` | None | Output path required by `custom`. |
| `MODE` | `prod` | Injection mode for `custom`: `prod` or `debug`. |
| `INCLUDE_CUSTOM` | `0` | Set to `1` to overlay `gamemodes/custom` (or `CUSTOM_ROOT`) into a normal WE package for local builds. |
| `PREFIX` | `/opt/we-report-notify` | Install directory for `go-install`. |
| `PY_IMAGE` | `python:3.12-alpine` | Docker image used for Python targets. |
| `GO_IMAGE` | `golang:1.22-alpine` | Docker image used for Go targets. |
| `AS_IMAGE` | `warfork-extended-as-test:local` | Local image built for the AngelScript test host. |
| `AS_FILTER` | Empty | Run only AngelScript tests whose name contains this text. |
| `AS_RUNNER` | Empty | Use an existing native `we-as-runner` binary instead of Docker. |

Custom gametypes can use the public APIs documented in
[`src/we/player/player_data.as`](src/we/player/player_data.as) and
[`src/we/storage/public.as`](src/we/storage/public.as). Packaging options are
listed by `make help`; engine hook definitions, script-path limits, and module
order are documented in
[`scripts/inject/constants.py`](scripts/inject/constants.py).

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for contribution guidelines,
[`tests/as/README.md`](tests/as/README.md) for the AngelScript test harness, and
[`SECURITY.md`](SECURITY.md) for vulnerability reporting. Warfork Extended is
licensed under [GPL-3.0](LICENSE).
