"""Inject warfork-extended hooks into gametype sources."""

from __future__ import annotations

# Pk3 AngelScript folder under progs/gametypes/. Keep short: engine QPATH is
# 64 including NUL (63 usable). Full section name is progs/gametypes/<include>.
WE_GT_DIR = "we"
MAX_SCRIPT_SECTION = 63


def we_include(rel: str) -> str:
    return f"{WE_GT_DIR}/{rel.lstrip('/')}"


def is_we_include(inc: str) -> bool:
    return inc.replace("\\", "/").startswith(f"{WE_GT_DIR}/")


# Engine-called gametype entry points only (not helpers like GT_updateScore).
ENGINE_HOOKS = (
    "GT_Command",
    "GT_UpdateBotStatus",
    "GT_SelectSpawnPoint",
    "GT_ScoreboardMessage",
    "GT_ScoreEvent",
    "GT_PlayerRespawn",
    "GT_ThinkRules",
    "GT_MatchStateFinished",
    "GT_MatchStateStarted",
    "GT_Shutdown",
    "GT_SpawnGametype",
    "GT_InitGametype",
)

# rettype, params, call-args
HOOK_SIGS: dict[str, tuple[str, str, str]] = {
    "GT_Command": (
        "bool",
        "Client @client, const String &cmdString, const String &argsString, int argc",
        "client, cmdString, argsString, argc",
    ),
    "GT_UpdateBotStatus": ("bool", "Entity @ent", "ent"),
    "GT_SelectSpawnPoint": ("Entity @", "Entity @self", "self"),
    "GT_ScoreboardMessage": ("String @", "uint maxlen", "maxlen"),
    "GT_ScoreEvent": (
        "void",
        "Client @client, const String &score_event, const String &args",
        "client, score_event, args",
    ),
    "GT_PlayerRespawn": (
        "void",
        "Entity @ent, int old_team, int new_team",
        "ent, old_team, new_team",
    ),
    "GT_ThinkRules": ("void", "", ""),
    "GT_MatchStateFinished": ("bool", "int incomingMatchState", "incomingMatchState"),
    "GT_MatchStateStarted": ("void", "", ""),
    "GT_Shutdown": ("void", "", ""),
    "GT_SpawnGametype": ("void", "", ""),
    "GT_InitGametype": ("void", "", ""),
}

# Relative to src/we/ — order matters (deps first).
WE_MODULES = (
    "core/version.as",
    "core/cvars.as",
    "core/hook_types.as",
    "core/hooks.as",
    "utils/time.as",
    "utils/pagination.as",
    "utils/string.as",
    "core/i18n.as",
    "core/cmds.as",
    "utils/files.as",
    "storage/layout.as",
    "storage/locks.as",
    "storage/document.as",
    "storage/records.as",
    "storage/store.as",
    "storage/public.as",
    "core/theme.as",
    "utils/clients.as",
    "player/userinfo.as",
    "ui/types.as",
    "ui/tokens.as",
    "ui/policy.as",
    "ui/providers.as",
    "ui/render.as",
    "ui/gateway.as",
    "core/operators.as",
    "utils/perms.as",
    "player/users.as",
    "utils/console.as",
    "features/settings/settings.as",
    "features/settings/ui.as",
    "player/player_data.as",
    "player/register.as",
    "features/banlist/store.as",
    "features/banlist/enforce.as",
    "features/weapon/weapon.as",
    "features/respawn/respawn.as",
    "features/changeteam/changeteam.as",
    "features/awards/catalog.as",
    "features/awards/awards.as",
    "features/awards/public.as",
    "features/stats/catalog.as",
    "features/stats/rating.as",
    "features/stats/store.as",
    "features/stats/aggregate.as",
    "features/stats/runtime.as",
    "features/stats/commands.as",
    "features/report/store.as",
    "features/report/commands.as",
    "features/welcome/welcome.as",
    "features/opannounce/opannounce.as",
    "features/clan/clan.as",
    "features/nickban/nickban.as",
    "features/startmap/startmap.as",
    "features/admin/commands.as",
    "features/admin/bots.as",
    "features/admin/ui/settings.as",
    "features/admin/ui/menu.as",
    "features/mapvote/mapvote.as",
    "core/help.as",
    "core/main.as",
)

SKIP_NAMES = {".gitkeep", ".keep"}
