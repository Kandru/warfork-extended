// Statistics catalog: stable counter layout, runtime classes, and shared
// formatting helpers. Counter values are primitives so summaries remain
// additive; ratios are never persisted.

const int WE_STATS_VERSION = 4;

// Per-player, additive counters (seconds keep totals well inside int range).
const int WE_STATS_SESSIONS = 0;
const int WE_STATS_WINS = 1;
const int WE_STATS_LOSSES = 2;
const int WE_STATS_DRAWS = 3;
const int WE_STATS_PLAYTIME = 4;
const int WE_STATS_ALIVE = 5;
const int WE_STATS_SPAWNS = 6;
const int WE_STATS_SCORE = 7;
const int WE_STATS_KILLS = 8;
const int WE_STATS_DEATHS = 9;
const int WE_STATS_SUICIDES = 10;
const int WE_STATS_TEAM_KILLS = 11;
const int WE_STATS_TEAM_DEATHS = 12;
const int WE_STATS_WORLD_DEATHS = 13;
const int WE_STATS_DAMAGE_DEALT = 14;
const int WE_STATS_DAMAGE_TAKEN = 15;
const int WE_STATS_TEAM_DAMAGE_DEALT = 16;
const int WE_STATS_TEAM_DAMAGE_TAKEN = 17;
const int WE_STATS_SELF_DAMAGE = 18;
const int WE_STATS_SHOTS = 19;
const int WE_STATS_HITS = 20;
const int WE_STATS_DIRECT_HITS = 21;
const int WE_STATS_AIR_HITS = 22;
const int WE_STATS_ACCURACY_DAMAGE = 23;
const int WE_STATS_HEALTH_TAKEN = 24;
const int WE_STATS_ARMOR_TAKEN = 25;
const int WE_STATS_AWARDS = 26;
const int WE_STATS_ROUND_WINS = 27;
const int WE_STATS_BOMB_PICKUPS = 28;
const int WE_STATS_BOMB_PLANTS = 29;
const int WE_STATS_BOMB_DEFUSES = 30;
const int WE_STATS_FLAG_CAPTURES = 31;
const int WE_STATS_FLAG_STEALS = 32;
const int WE_STATS_FLAG_RECOVERIES = 33;
const int WE_STATS_FLAG_CARRIER_KILLS = 34;
const int WE_STATS_RACE_FINISHES = 35;
const int WE_STATS_BASE_COUNT = 36;

const int WE_STATS_AMMO_STAT_COUNT = 5;
const int WE_STATS_AMMO_SHOTS = 0;
const int WE_STATS_AMMO_HITS = 1;
const int WE_STATS_AMMO_DIRECT = 2;
const int WE_STATS_AMMO_AIR = 3;
const int WE_STATS_AMMO_DAMAGE = 4;
const int WE_STATS_AMMO_BASE = WE_STATS_BASE_COUNT;
const int WE_STATS_COUNT = WE_STATS_BASE_COUNT + AMMO_TOTAL * WE_STATS_AMMO_STAT_COUNT;

// Results are stored as small codes so history and summaries share one format.
const int WE_STATS_RESULT_NONE = 0;
const int WE_STATS_RESULT_LOSS = 1;
const int WE_STATS_RESULT_WIN = 2;
const int WE_STATS_RESULT_DRAW = 3;

const int WE_STATS_RATING_START = 1500;
const int WE_STATS_RD_START = 350;
const int WE_STATS_RD_MIN = 60;
const int WE_STATS_MAX_HISTORY = 64;

const String WE_STATS_SCOPE_ALL = "all";
const String WE_STATS_SCOPE_PERIOD = "period";
String WE_StatsPrefix() { return WE_LocalPath( "stats/" ); }
String WE_StatsIndexPath() { return WE_LocalPath( "stats/index.txt" ); }

class WE_StatsRaceBest
{
    String steamid;
    String name;
    String map;
    int timeMs;
    uint updated;

    WE_StatsRaceBest()
    {
        this.steamid = "";
        this.name = "";
        this.map = "";
        this.timeMs = 0;
        this.updated = 0;
    }
};

class WE_StatsSummary
{
    String steamid;
    String name;
    String mode;
    String scope;
    String period;
    uint updated;
    int rating;
    int rd;
    int rated;
    int[] counters;

    WE_StatsSummary()
    {
        this.steamid = "";
        this.name = "";
        this.mode = "";
        this.scope = "";
        this.period = "";
        this.updated = 0;
        this.rating = WE_STATS_RATING_START;
        this.rd = WE_STATS_RD_START;
        this.rated = 0;
        this.counters.resize( WE_STATS_COUNT );
        for ( int i = 0; i < WE_STATS_COUNT; i++ )
            this.counters[i] = 0;
    }
};

class WE_StatsParticipant
{
    String steamid;
    String name;
    int playerNum;
    int team;
    bool playing;
    bool connected;
    bool syncReady;
    int playMs;
    int aliveMs;
    int lastScore;
    int lastHealthTaken;
    int lastArmorTaken;
    int lastAwards;
    int[] lastAmmo;
    int result;
    int actualMilli;
    float fracDealt;
    float fracTaken;
    float fracTeamDealt;
    float fracTeamTaken;
    float fracSelf;
    int raceBestMs;
    bool raceBestDirty;
    int[] counters;

    WE_StatsParticipant()
    {
        this.steamid = "";
        this.name = "";
        this.playerNum = -1;
        this.team = TEAM_SPECTATOR;
        this.playing = false;
        this.connected = false;
        this.syncReady = false;
        this.playMs = 0;
        this.aliveMs = 0;
        this.lastScore = 0;
        this.lastHealthTaken = 0;
        this.lastArmorTaken = 0;
        this.lastAwards = 0;
        this.lastAmmo.resize( AMMO_TOTAL * WE_STATS_AMMO_STAT_COUNT );
        for ( int i = 0; i < AMMO_TOTAL * WE_STATS_AMMO_STAT_COUNT; i++ )
            this.lastAmmo[i] = 0;
        this.result = WE_STATS_RESULT_NONE;
        this.actualMilli = 500;
        this.fracDealt = 0.0f;
        this.fracTaken = 0.0f;
        this.fracTeamDealt = 0.0f;
        this.fracTeamTaken = 0.0f;
        this.fracSelf = 0.0f;
        this.raceBestMs = 0;
        this.raceBestDirty = false;
        this.counters.resize( WE_STATS_COUNT );
        for ( int i = 0; i < WE_STATS_COUNT; i++ )
            this.counters[i] = 0;
    }
};

class WE_StatsSession
{
    bool active;
    bool eligible;
    bool completed;
    bool teamBased;
    bool race;
    bool inverseScore;
    String id;
    String mode;
    String period;
    String map;
    uint endUnix;
    uint startLevelTime;
    uint lastThink;
    uint nextSync;
    array<WE_StatsParticipant@> participants;

    WE_StatsSession()
    {
        this.active = false;
        this.eligible = false;
        this.completed = false;
        this.teamBased = false;
        this.race = false;
        this.inverseScore = false;
        this.id = "";
        this.mode = "";
        this.period = "";
        this.map = "";
        this.endUnix = 0;
        this.startLevelTime = 0;
        this.lastThink = 0;
        this.nextSync = 0;
    }
};

// Active capture session (declared before aggregate/query modules use it).
WE_StatsSession@ weStatsSession = null;

class WE_StatsRow
{
    String steamid;
    String name;
    uint lastSeen;
    int rating;
    int rd;
    int rated;
    bool live;
    int[] counters;

    WE_StatsRow()
    {
        this.steamid = "";
        this.name = "";
        this.lastSeen = 0;
        this.rating = WE_STATS_RATING_START;
        this.rd = WE_STATS_RD_START;
        this.rated = 0;
        this.live = false;
        this.counters.resize( WE_STATS_COUNT );
        for ( int i = 0; i < WE_STATS_COUNT; i++ )
            this.counters[i] = 0;
    }
};

class WE_StatsHistory
{
    String sessionId;
    String mode;
    String map;
    String period;
    uint endUnix;
    int result;
    int[] counters;

    WE_StatsHistory()
    {
        this.sessionId = "";
        this.mode = "";
        this.map = "";
        this.period = "";
        this.endUnix = 0;
        this.result = WE_STATS_RESULT_NONE;
        this.counters.resize( WE_STATS_COUNT );
        for ( int i = 0; i < WE_STATS_COUNT; i++ )
            this.counters[i] = 0;
    }
};

int WE_Stats_Clamp( int value, int low, int high )
{
    if ( value < low )
        return low;
    if ( value > high )
        return high;
    return value;
}

String WE_Stats_DisplayValue( const String &in value )
{
    if ( value == "unknown" )
        return WE_T( WE_I18N_STATS_UNKNOWN );
    return value;
}

String WE_Stats_ResultLabel( int result )
{
    if ( result == WE_STATS_RESULT_WIN )
        return WE_T( WE_I18N_STATS_RESULT_WIN );
    if ( result == WE_STATS_RESULT_LOSS )
        return WE_T( WE_I18N_STATS_RESULT_LOSS );
    if ( result == WE_STATS_RESULT_DRAW )
        return WE_T( WE_I18N_STATS_RESULT_DRAW );
    return "-";
}

String WE_Stats_ModeKey()
{
    if ( gametype.isTutorial )
        return "";
    String mode = WE_SanitizeKey( gametype.name.tolower() );
    if ( mode.len() == 0 )
        return "unknown";
    return mode;
}

String WE_Stats_MapName()
{
    Cvar mapVar( "mapname", "", 0 );
    String name = WE_SanitizeField( WE_StripColors( mapVar.string ) );
    if ( name.len() == 0 )
        return "unknown";
    return name;
}

int WE_Stats_RetentionDays()
{
    int days = we_stats_retention_days.integer;
    // Zero/negative keeps detail indefinitely; the period rollup still needs
    // a bounded window, so it falls back to the default retention length.
    if ( days <= 0 )
        return 30;
    if ( days > 36500 )
        return 36500;
    return days;
}

uint WE_Stats_PeriodStartDay()
{
    uint dayIndex = WE_UnixSeconds() / 86400;
    uint days = uint( WE_Stats_RetentionDays() );
    return ( dayIndex / days ) * days;
}

String WE_Stats_CurrentPeriod()
{
    return "p" + WE_Stats_PeriodStartDay();
}

String WE_Stats_PeriodLabel()
{
    uint days = uint( WE_Stats_RetentionDays() );
    uint startDay = WE_Stats_PeriodStartDay();
    uint endDay = startDay + days - 1;
    return WE_T( WE_I18N_STATS_PERIOD_RANGE,
        WE_FormatUnixDate( startDay * 86400 ),
        WE_FormatUnixDate( endDay * 86400 ), "" + days );
}

String WE_Stats_ScopeLabel( const String &in scope )
{
    if ( scope == WE_STATS_SCOPE_ALL )
        return WE_T( WE_I18N_STATS_OVERALL );
    return WE_T( WE_I18N_STATS_PERIOD, WE_Stats_PeriodLabel() );
}

int WE_Stats_ModeCounter( const String &in event )
{
    if ( event == "round_win" )
        return WE_STATS_ROUND_WINS;
    if ( event == "bomb_pickup" )
        return WE_STATS_BOMB_PICKUPS;
    if ( event == "bomb_plant" )
        return WE_STATS_BOMB_PLANTS;
    if ( event == "bomb_defuse" )
        return WE_STATS_BOMB_DEFUSES;
    if ( event == "flag_capture" )
        return WE_STATS_FLAG_CAPTURES;
    if ( event == "flag_steal" )
        return WE_STATS_FLAG_STEALS;
    if ( event == "flag_recovery" )
        return WE_STATS_FLAG_RECOVERIES;
    if ( event == "flag_carrier_kill" )
        return WE_STATS_FLAG_CARRIER_KILLS;
    return -1;
}

String WE_Stats_FmtRaceTime( int timeMs )
{
    if ( timeMs < 0 )
        timeMs = 0;
    int minutes = timeMs / 60000;
    int seconds = ( timeMs % 60000 ) / 1000;
    int millis = timeMs % 1000;
    String ms = "" + millis;
    if ( millis < 100 )
        ms = "0" + ms;
    if ( millis < 10 )
        ms = "0" + ms;
    String mins = minutes < 10 ? "0" + minutes : "" + minutes;
    return mins + ":" + WE_Pad2( seconds ) + "." + ms;
}

String WE_Stats_AmmoLabel( int ammo )
{
    switch ( ammo )
    {
    case AMMO_GUNBLADE: return "Gunblade";
    case AMMO_BULLETS: return "Machinegun";
    case AMMO_SHELLS: return "Riotgun";
    case AMMO_GRENADES: return "Grenades";
    case AMMO_ROCKETS: return "Rockets";
    case AMMO_PLASMA: return "Plasma";
    case AMMO_LASERS: return "Lasers";
    case AMMO_BOLTS: return "Electrobolt";
    case AMMO_INSTAS: return "Instagun";
    case AMMO_WEAK_GUNBLADE: return "Weak gunblade";
    case AMMO_WEAK_BULLETS: return "Weak bullets";
    case AMMO_WEAK_SHELLS: return "Weak shells";
    case AMMO_WEAK_GRENADES: return "Weak grenades";
    case AMMO_WEAK_ROCKETS: return "Weak rockets";
    case AMMO_WEAK_PLASMA: return "Weak plasma";
    case AMMO_WEAK_LASERS: return "Weak lasers";
    case AMMO_WEAK_BOLTS: return "Weak bolts";
    case AMMO_WEAK_INSTAS: return "Weak instas";
    }
    return WE_T( WE_I18N_STATS_AMMO, "" + ammo );
}

String WE_Stats_FmtTwoDecimals( int numerator, int denominator )
{
    if ( denominator <= 0 )
        return "0.00";
    bool negative = numerator < 0;
    if ( negative )
        numerator = -numerator;
    int scaled = ( numerator * 100 ) / denominator;
    String text = "" + ( scaled / 100 ) + "." + WE_Pad2( scaled % 100 );
    if ( negative )
        return "-" + text;
    return text;
}

String WE_Stats_FmtPercent( int numerator, int denominator )
{
    if ( denominator <= 0 )
        return "0%";
    int pct = ( numerator * 100 ) / denominator;
    return "" + pct + "%";
}

String WE_Stats_FmtDuration( int seconds )
{
    if ( seconds < 0 )
        seconds = 0;
    int hours = seconds / 3600;
    int minutes = ( seconds % 3600 ) / 60;
    if ( hours > 0 )
        return "" + hours + "h " + minutes + "m";
    if ( minutes > 0 )
        return "" + minutes + "m " + ( seconds % 60 ) + "s";
    return "" + ( seconds % 60 ) + "s";
}

String WE_Stats_PlayerLabel( const String &in name, const String &in steamid )
{
    String label = WE_StripColors( name );
    if ( label.len() == 0 )
        label = WE_T( WE_I18N_UNKNOWN );
    if ( steamid.len() == 0 )
        return label;
    return label + " (" + steamid + ")";
}

int WE_Stats_AmmoCounter( int ammo, int field )
{
    if ( ammo < 0 || ammo >= AMMO_TOTAL )
        return -1;
    if ( field < 0 || field >= WE_STATS_AMMO_STAT_COUNT )
        return -1;
    return WE_STATS_AMMO_BASE + ammo * WE_STATS_AMMO_STAT_COUNT + field;
}
