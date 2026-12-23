"""Gametype-specific statistics instrumentation.

Default gametypes expose objective opportunities through their own source
functions rather than a shared engine event. These narrow, validated edits call
the WE statistics bridge at those points. Custom gametypes can call the same
WE_Stats_* functions directly.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Adapter:
    name: str
    path: str
    anchor: str
    replacement: str
    marker: str


def _insert_after(name: str, path: str, anchor: str, call: str, indent: str) -> Adapter:
    marker = f"{indent}{call}"
    lines = anchor.splitlines()
    return Adapter(name, path, anchor, "\n".join(lines + [marker]), marker)


ADAPTERS: tuple[Adapter, ...] = (
    _insert_after(
        "bomb-pickup",
        "gametypes/bomb/we_bomb.as",
        "\tif ( levelTime < bombPickTime && @other == @bombDropper )\n"
        "\t{\n"
        "\t\treturn;\n"
        "\t}\n\n"
        "\tbombSetCarrier( @other );",
        'WE_Stats_ModeEvent( other.client, "bomb_pickup", 1 );',
        "\t",
    ),
    _insert_after(
        "bomb-plant",
        "gametypes/bomb/we_bomb.as",
        "void bombArm(array<Entity @> @nearby)\n{\n"
        "\tbombActionTime = levelTime + int( cvarExplodeTime.value * 1000.0f );",
        'WE_Stats_ModeEventEntities( nearby, "bomb_plant", 1 );',
        "\t",
    ),
    _insert_after(
        "bomb-defuse",
        "gametypes/bomb/we_bomb.as",
        "void bombDefuse(array<Entity @> @nearby)\n{\n"
        "\tbool lastCall;",
        'WE_Stats_ModeEventEntities( nearby, "bomb_defuse", 1 );',
        "\t",
    ),
    _insert_after(
        "bomb-round-win",
        "gametypes/bomb/we_round.as",
        "void roundWonBy( int winner )\n{\n"
        "\tint loser = winner == attackingTeam ? defendingTeam : attackingTeam;",
        'WE_Stats_ModeTeamEvent( winner, "round_win", 1 );',
        "\t",
    ),
    _insert_after(
        "duel-round-win",
        "gametypes/we_duel.as",
        "    if ( @attacker != null && @attacker.client != null )\n"
        "    {\n"
        "        attacker.client.stats.setScore( attacker.client.stats.frags - attacker.client.stats.suicides );\n"
        "        G_GetTeam( attacker.team ).stats.setScore( attacker.client.stats.score );\n"
        "    }",
        'if ( @attacker != null && @attacker.client != null && @attacker != @target )\n'
        '        WE_Stats_ModeEvent( attacker.client, "round_win", 1 );',
        "    ",
    ),
    _insert_after(
        "ca-round-win-alpha",
        "gametypes/we_ca.as",
        "            if ( count_alpha > count_beta )\n"
        "            {\n"
        "                G_GetTeam( TEAM_ALPHA ).stats.addScore( 1 );",
        'WE_Stats_ModeTeamEvent( TEAM_ALPHA, "round_win", 1 );',
        "                ",
    ),
    _insert_after(
        "ca-round-win-beta",
        "gametypes/we_ca.as",
        "            else if ( count_beta > count_alpha )\n"
        "            {\n"
        "                G_GetTeam( TEAM_BETA ).stats.addScore( 1 );",
        'WE_Stats_ModeTeamEvent( TEAM_BETA, "round_win", 1 );',
        "                ",
    ),
    _insert_after(
        "ctf-capture",
        "gametypes/ctf/we_ctf_entities.as",
        "        player.client.stats.addScore( CTF_BONUS_CAPTURE );",
        'WE_Stats_ModeEvent( player.client, "flag_capture", 1 );',
        "        ",
    ),
    _insert_after(
        "ctf-steal",
        "gametypes/ctf/we_ctf_entities.as",
        "            player.client.stats.addScore( CTF_BONUS_STEAL );",
        'WE_Stats_ModeEvent( player.client, "flag_steal", 1 );',
        "            ",
    ),
    _insert_after(
        "ctf-recovery",
        "gametypes/ctf/we_ctf_entities.as",
        "        player.client.stats.addScore( bonus );\n"
        "        if ( bonus == CTF_BONUS_RECOVERY )",
        'WE_Stats_ModeEvent( player.client, "flag_recovery", 1 );',
        "        ",
    ),
    _insert_after(
        "ctf-carrier-kill",
        "gametypes/ctf/we_ctf_entities.as",
        "        if ( @player.client != null )\n"
        "        {\n"
        "            player.client.stats.addScore( bonus );\n\n"
        "            if ( bonus == CTF_BONUS_CARRIER_KILL )",
        'WE_Stats_ModeEvent( player.client, "flag_carrier_kill", 1 );',
        "            ",
    ),
    _insert_after(
        "ctftactics-capture",
        "gametypes/ctftactics/we_ctf_entities.as",
        "        player.client.stats.addScore( CTF_BONUS_CAPTURE );",
        'WE_Stats_ModeEvent( player.client, "flag_capture", 1 );',
        "        ",
    ),
    _insert_after(
        "ctftactics-steal",
        "gametypes/ctftactics/we_ctf_entities.as",
        "            player.client.stats.addScore( CTF_BONUS_STEAL );",
        'WE_Stats_ModeEvent( player.client, "flag_steal", 1 );',
        "            ",
    ),
    _insert_after(
        "ctftactics-recovery",
        "gametypes/ctftactics/we_ctf_entities.as",
        "        player.client.stats.addScore( bonus );\n"
        "        if ( bonus == CTF_BONUS_RECOVERY )",
        'WE_Stats_ModeEvent( player.client, "flag_recovery", 1 );',
        "        ",
    ),
    _insert_after(
        "ctftactics-carrier-kill",
        "gametypes/ctftactics/we_ctf_entities.as",
        "        if ( @player.client != null )\n"
        "        {\n"
        "            player.client.stats.addScore( bonus );\n\n"
        "            if ( bonus == CTF_BONUS_CARRIER_KILL )",
        'WE_Stats_ModeEvent( player.client, "flag_carrier_kill", 1 );',
        "            ",
    ),
    _insert_after(
        "race-finish",
        "gametypes/we_race.as",
        "        this.finishTime = this.raceTime();\n"
        "        this.inRace = false;\n"
        "        this.postRace = true;",
        "WE_Stats_RaceFinish( this.client, this.finishTime );",
        "        ",
    ),
)


def apply_stats_adapters(progs: Path) -> None:
    """Apply validated stock-gametype stat adapters after prefixing."""
    for rule in ADAPTERS:
        path = progs / rule.path
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8")
        if rule.marker in text:
            continue
        occurrences = text.count(rule.anchor)
        if occurrences != 1:
            raise SystemExit(
                f"stats adapter '{rule.name}' expected one anchor in {rule.path}, found {occurrences}"
            )
        path.write_text(text.replace(rule.anchor, rule.replacement), encoding="utf-8")
