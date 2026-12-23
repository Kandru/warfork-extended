# Warfork Extended

Server tools for [Warfork](https://warfork.com): grouped operator commands,
awards, player reports, and small optional gameplay features.

## Install

1. Put `gt_warfork_extended_<version>.pk3` from the latest release in `basewf`.
2. Remove older `gt_warfork_extended_*.pk3` files.
3. Select a wrapped gametype in your server config, for example `set g_gametype "we_bomb"`.
4. Paste the needed settings from [`configs/warfork-extended.cfg.example`](configs/warfork-extended.cfg.example).
5. Restart the server.

The pk3 adds `we_dm`, `we_duel`, `we_ffa`, `we_tdm`, `we_ca`, `we_bomb`, `we_ctf`,
`we_ctftactics`, `we_headhunt`, `we_race`, `we_da`, `we_rekt`, and `we_tutorial`.

## Players

| Command | Purpose |
|---------|---------|
| `we_help` | List available commands and permissions |
| `we_awards` | Show award catalog and your counts |
| `we_report <userid> <reason>` | Report a player (`report` is an alias) |

Reports require a reason of at least three characters and have a 60-second cooldown.

Awards are composable and bounded: every award is either `once`, `always`
(every matching occurrence), or allowed once per `round` (playtime match),
`session` (map), `hour`, `day`, `week`, or `month` (UTC calendar, Monday-start
weeks). Rules combine triggers (kills, damage, item pickups, objective
carrier state, and more), player/event facts, aggregates, and timed conditions.
See [`configs/awards.txt.example`](configs/awards.txt.example) for the complete
format and the curated defaults.

![we_help](images/command_we_help.png)
![we_awards](images/command_we_awards.png)
![report](images/command_report.png)

## Operators

Operators are engine `op` clients or SteamIDs listed in `we_operators`.
Type `we_help` for arguments and availability. The operator commands are:

`we_users`, `we_kick`, `we_ban`, `we_unban`, `we_respawn`, `we_changeteam`,
`we_weaponGive`, `we_weaponRemove`, `we_weaponStrip`, `we_awardGive`,
`we_awardRemove`.

Targets can be a player slot, a unique name fragment, or a SteamID fragment.
Ambiguous targets list the matches instead of acting. Ban and unban also include
recently disconnected players, numbered from 900. Kick, ban, and report refuse
the acting player as their own target.

![we_users](images/command_we_users.png)
![we_ban](images/command_we_ban.png)
![we_weapon](images/command_we_weapon.png)

## Configuration

[`configs/warfork-extended.cfg.example`](configs/warfork-extended.cfg.example) is
the complete annotated settings reference. Server cvars are never written by
the gametype. Features that are off still keep their saved data.

## Server files

Persistent data lives under `basewf/warfork-extended/`:

| File | Contents |
|------|----------|
| `users/<SteamID>.txt` | Player profile snapshot, connection stamps, award counts and period claims |
| `banlist.txt` | Ban records keyed by SteamID |
| `report.txt` | Append-only report log for the notify tool |
| `recent_disconnects.txt` | Bounded recent-player index |
| `awards.txt` | Award catalog, seeded with defaults when missing |
| `theme.txt` | Console color roles, seeded with defaults when missing |
| `kv/<name>.txt` | Named documents exposed to custom gametypes |

Ban and recent-disconnect data use the shared storage format. Report lines keep
their existing format for the notify tool.

The optional Discord watcher is in [`tools/report-notify/`](tools/report-notify/);
its installation examples and service files live beside its source.

## Build

```bash
make test
make prod
make dev
```

Docker and `zip` are required on the host; the Makefile verifies required tools
before running any recipe. Custom gametype packaging and compatibility notes are
in `make help` and the source comments in `scripts/inject/constants.py`. The
custom-gametype public API is documented beside its implementations in
`src/we/player/player_data.as` and `src/we/storage/public.as`.
