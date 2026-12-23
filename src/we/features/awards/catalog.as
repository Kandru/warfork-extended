// Awards feature — catalog parsing, validation, and rule compilation.
//
// awards.txt is pipe-delimited:
//   id|enabled|limit|title|description|rules
//
// `limit` is exactly one of: once, round, session, hour, day, week, month.
// `rules` contains one or more "; "-separated alternatives. Each alternative
// has the form:
//   trigger [aggregate] [where expression] [for duration]
//
// Aggregates: count >= N within <duration|life|round|session>
//             sum(<numeric_fact>) >= N within <duration|life|round|session>
// Triggers:   kill, death, suicide, damage_dealt, damage_taken, weapon_hit,
//             key, shots, hits, tick, manual
// Durations:  <number>ms | <number>s | <number>m
//
// Expressions support = != < <= > >=, parentheses, and/or/not. Weapon, ammo,
// and key values accept the same friendly names as the old catalog.
// Current runtime state and grant handling live in awards.as; the public
// view lives in public.as.

const int WE_MAX_AWARDS = 64;
const int WE_MAX_RULES = 128;
const int WE_MAX_RULES_PER_AWARD = 4;
const int WE_MAX_RPN = 32;
const int WE_MAX_LINE_FIELDS = 9;
const int WE_MAX_CATALOG_ERRORS = 24;
const uint WE_AWARDS_THINK_MS = 500;
const String WE_AWARDS_PATH = "warfork-extended/awards.txt";
const String WE_AWARD_KEY_PREFIX = "award_";
const String WE_AWARD_CLAIM_KEY_PREFIX = "awardclaim_";
const int WE_AWARD_ITEM_TAG_MAX = 64;

const int WE_AWARD_LIMIT_ONCE = 0;
const int WE_AWARD_LIMIT_ROUND = 1;
const int WE_AWARD_LIMIT_SESSION = 2;
const int WE_AWARD_LIMIT_HOUR = 3;
const int WE_AWARD_LIMIT_DAY = 4;
const int WE_AWARD_LIMIT_WEEK = 5;
const int WE_AWARD_LIMIT_MONTH = 6;

const int WE_AWARD_TRIGGER_MANUAL = 0;
const int WE_AWARD_TRIGGER_KILL = 1;
const int WE_AWARD_TRIGGER_DEATH = 2;
const int WE_AWARD_TRIGGER_SUICIDE = 3;
const int WE_AWARD_TRIGGER_DAMAGE_DEALT = 4;
const int WE_AWARD_TRIGGER_DAMAGE_TAKEN = 5;
const int WE_AWARD_TRIGGER_WEAPON_HIT = 6;
const int WE_AWARD_TRIGGER_KEY = 7;
const int WE_AWARD_TRIGGER_SHOTS = 8;
const int WE_AWARD_TRIGGER_HITS = 9;
const int WE_AWARD_TRIGGER_TICK = 10;
const int WE_AWARD_TRIGGER_TOTAL = 11;

const int WE_AWARD_FACT_NONE = 0;
const int WE_AWARD_FACT_WEAPON = 1;
const int WE_AWARD_FACT_AMMO = 2;
const int WE_AWARD_FACT_KEY = 3;
const int WE_AWARD_FACT_DAMAGE = 4;
const int WE_AWARD_FACT_AMOUNT = 5;
const int WE_AWARD_FACT_DISTANCE = 6;
const int WE_AWARD_FACT_SPEED = 7;
const int WE_AWARD_FACT_VICTIM_AIRBORNE = 8;
const int WE_AWARD_FACT_FIRST_BLOOD = 9;
const int WE_AWARD_FACT_KILL_STREAK = 10;
const int WE_AWARD_FACT_DEATH_STREAK = 11;
const int WE_AWARD_FACT_SUICIDE_STREAK = 12;
const int WE_AWARD_FACT_REVENGE_STREAK = 13;
const int WE_AWARD_FACT_FRAGS = 14;
const int WE_AWARD_FACT_KILLS_LIFE = 15;
const int WE_AWARD_FACT_KILLS_SINCE_DAMAGE = 16;
const int WE_AWARD_FACT_DAMAGE_TAKEN_LIFE = 17;
const int WE_AWARD_FACT_DAMAGE_DEALT_LIFE = 18;
const int WE_AWARD_FACT_DAMAGE_DEALT_SESSION = 19;
const int WE_AWARD_FACT_KILLS_SESSION = 20;
const int WE_AWARD_FACT_DEATHS_SESSION = 21;
const int WE_AWARD_FACT_SINCE_SPAWN = 22;
const int WE_AWARD_FACT_SINCE_LAST_KILL = 23;
const int WE_AWARD_FACT_PING = 24;
const int WE_AWARD_FACT_STILL = 25;
const int WE_AWARD_FACT_ALIVE = 26;
const int WE_AWARD_FACT_SPECTATING = 27;
const int WE_AWARD_FACT_TOTAL = 28;

const int WE_FACT_KIND_NUMBER = 0;
const int WE_FACT_KIND_BOOL = 1;
const int WE_FACT_KIND_TIME = 2;
const int WE_FACT_KIND_WEAPON = 3;
const int WE_FACT_KIND_AMMO = 4;
const int WE_FACT_KIND_KEY = 5;

const int WE_AWARD_AGG_NONE = 0;
const int WE_AWARD_AGG_COUNT = 1;
const int WE_AWARD_AGG_SUM = 2;

const int WE_AWARD_SCOPE_DURATION = 0;
const int WE_AWARD_SCOPE_LIFE = 1;
const int WE_AWARD_SCOPE_ROUND = 2;
const int WE_AWARD_SCOPE_SESSION = 3;

// Lexer token kinds (catalog parser only).
const int WE_LEX_EOF = 0;
const int WE_LEX_IDENT = 1;
const int WE_LEX_VALUE = 2;
const int WE_LEX_OP = 3;
const int WE_LEX_LPAREN = 4;
const int WE_LEX_RPAREN = 5;

// Compiled RPN token kinds.
const int WE_RPN_FACT = 1;
const int WE_RPN_CONST = 2;
const int WE_RPN_EQ = 3;
const int WE_RPN_NE = 4;
const int WE_RPN_LT = 5;
const int WE_RPN_LE = 6;
const int WE_RPN_GT = 7;
const int WE_RPN_GE = 8;
const int WE_RPN_NOT = 9;
const int WE_RPN_AND = 10;
const int WE_RPN_OR = 11;

const String WE_AWARDS_DEFAULT =
    "# id|enabled|limit|title|description|rules\n"
    + "# limit: once | round | session | hour | day | week | month\n"
    + "# triggers: kill | death | suicide | damage_dealt | damage_taken |\n"
    + "#           weapon_hit | key | shots | hits | tick | manual\n"
    + "# rule: trigger [count >= N | sum(fact) >= N within scope] [where expr] [for duration]\n"
    + "# scope: 500ms | 2s | 1m | life | round | session\n"
    + "# Facts: weapon, ammo, key, damage, amount, distance, speed,\n"
    + "#        victim_airborne, first_blood, kill_streak, death_streak,\n"
    + "#        suicide_streak, revenge_streak, frags, kills_life,\n"
    + "#        kills_since_damage, damage_taken_life, damage_dealt_life,\n"
    + "#        damage_dealt_session, kills_session, deaths_session,\n"
    + "#        since_spawn, since_last_kill, ping, still, alive,\n"
    + "#        spectating. Durations use 500ms / 3s / 2m syntax.\n"
    + "first_blood|1|round|First Blood|First kill of the round|kill where first_blood=true\n"
    + "payback|1|round|Payback|Kill a player after they killed you 4 times in a row|kill where revenge_streak>=4\n"
    + "killing_spree|1|round|Killing Spree|8 kills without dying|kill where kill_streak>=8\n"
    + "rampage|1|round|Rampage|12 kills without dying|kill where kill_streak>=12\n"
    + "humiliation|1|session|Humiliation|Gunblade kill|kill where weapon=gunblade\n"
    + "rocket_man|1|session|Rocket Man|3 rocket launcher kills in one session|kill count>=3 within session where weapon=rocketlauncher\n"
    + "excellent|1|day|Excellent|2 kills within 2 seconds|kill count>=2 within 2s\n"
    + "breakneck|1|week|Breakneck|Kill while moving at 1200+ speed|kill where speed>=1200\n"
    + "long_shot|1|week|Long Shot|Electrobolt kill from 2000+ units|kill where weapon=electrobolt and distance>=2000\n"
    + "from_downtown|1|week|From Downtown|Rocket kill from 1500+ units|kill where weapon=rocketlauncher and distance>=1500\n"
    + "midair|1|week|Midair|Rocket kill on an airborne victim from 800+ units|kill where weapon=rocketlauncher and victim_airborne=true and distance>=800\n"
    + "aerial_ace|1|week|Aerial Ace|2 rocket air kills in one life|kill count>=2 within life where weapon=rocketlauncher and victim_airborne=true\n"
    + "eagle_eye|1|month|Eagle Eye|Instagun kill from 2500+ units|kill where weapon=instagun and distance>=2500\n"
    + "untouchable|1|once|Untouchable|5 kills in one life without taking damage|kill where kills_since_damage>=5\n";

String[] weAwardId( WE_MAX_AWARDS );
String[] weAwardTitle( WE_MAX_AWARDS );
String[] weAwardDesc( WE_MAX_AWARDS );
int[] weAwardLimit( WE_MAX_AWARDS );
int weAwardCount = 0;

int[] weAwardRuleAward( WE_MAX_RULES );
int[] weAwardRuleTrigger( WE_MAX_RULES );
int[] weAwardRuleTokenCount( WE_MAX_RULES );
int[] weAwardRuleTokenKind( WE_MAX_RULES * WE_MAX_RPN );
int[] weAwardRuleTokenValue( WE_MAX_RULES * WE_MAX_RPN );
int[] weAwardRuleAggType( WE_MAX_RULES );
int[] weAwardRuleAggThreshold( WE_MAX_RULES );
int[] weAwardRuleAggScope( WE_MAX_RULES );
int[] weAwardRuleAggWindowMs( WE_MAX_RULES );
int[] weAwardRuleAggSumFact( WE_MAX_RULES );
int[] weAwardRuleHoldMs( WE_MAX_RULES );
int weAwardRuleCount = 0;

int[] weAwardRuleBucket( WE_AWARD_TRIGGER_TOTAL * WE_MAX_RULES );
int[] weAwardRuleBucketCount( WE_AWARD_TRIGGER_TOTAL );
int[] weAwardEvalStack( WE_MAX_RPN );
int[] weAwardFacts( WE_AWARD_FACT_TOTAL );

String[] weAwardLoadErrors( WE_MAX_CATALOG_ERRORS );
int weAwardLoadErrorCount = 0;
String[] weAwardLoadWarnings( WE_MAX_CATALOG_ERRORS );
int weAwardLoadWarningCount = 0;

String[] weAwardLineFields( WE_MAX_LINE_FIELDS );
int weAwardLineFieldCount = 0;

class WE_AwardParser
{
    String src;
    uint pos;
    String tok;
    int kind;
    String error;

    WE_AwardParser()
    {
        this.src = "";
        this.pos = 0;
        this.tok = "";
        this.kind = WE_LEX_EOF;
        this.error = "";
    }

    WE_AwardParser( const String &in text )
    {
        this.src = text;
        this.pos = 0;
        this.tok = "";
        this.kind = WE_LEX_EOF;
        this.error = "";
    }

    bool Fail( const String &in msg )
    {
        if ( this.error.len() == 0 )
            this.error = msg;
        return false;
    }

    bool Next()
    {
        this.tok = "";
        this.kind = WE_LEX_EOF;
        uint n = this.src.len();
        while ( this.pos < n )
        {
            String ws = this.src.substr( this.pos, 1 );
            if ( ws != " " && ws != "\t" && ws != "\r" && ws != "\n" )
                break;
            this.pos++;
        }
        if ( this.pos >= n )
            return true;

        String ch = this.src.substr( this.pos, 1 );
        if ( ch == "(" )
        {
            this.tok = "(";
            this.kind = WE_LEX_LPAREN;
            this.pos++;
            return true;
        }
        if ( ch == ")" )
        {
            this.tok = ")";
            this.kind = WE_LEX_RPAREN;
            this.pos++;
            return true;
        }
        if ( ch == "=" || ch == "!" || ch == "<" || ch == ">" )
        {
            uint start = this.pos;
            this.pos++;
            if ( this.pos < n )
            {
                String next = this.src.substr( this.pos, 1 );
                if ( next == "=" )
                    this.pos++;
            }
            this.tok = this.src.substr( start, this.pos - start );
            this.kind = WE_LEX_OP;
            return true;
        }

        bool letter = ( WE_CharInSet( ch, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_" ) );
        bool digit = ( WE_CharInSet( ch, "0123456789" ) );
        if ( letter || digit )
        {
            uint start = this.pos;
            while ( this.pos < n )
            {
                String c = this.src.substr( this.pos, 1 );
                bool ok = WE_CharInSet( c, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_" );
                if ( !ok )
                    break;
                this.pos++;
            }
            this.tok = this.src.substr( start, this.pos - start );
            this.kind = letter ? WE_LEX_IDENT : WE_LEX_VALUE;
            // Numeric literals may carry a duration suffix (2s, 500ms, 1m).
            if ( digit )
            {
                while ( this.pos < n )
                {
                    String c = this.src.substr( this.pos, 1 );
                    bool unit = WE_CharInSet( c, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ" );
                    if ( !unit )
                        break;
                    this.pos++;
                }
                this.tok = this.src.substr( start, this.pos - start );
            }
            return true;
        }

        return this.Fail( "unexpected character '" + ch + "'" );
    }
};

int WE_Awards_ParseUInt( const String &in raw )
{
    if ( raw.len() == 0 || raw.len() > 9 )
        return -1;
    for ( uint i = 0; i < raw.len(); i++ )
    {
        String ch = raw.substr( i, 1 );
        if ( !WE_CharInSet( ch, "0123456789" ) )
            return -1;
    }
    return raw.toInt();
}

// Duration literals require an explicit unit: 500ms, 3s, 2m.
int WE_Awards_ParseDuration( const String &in raw )
{
    String s = raw.tolower();
    String num;
    int mult = 0;
    if ( s.len() > 2 && s.substr( s.len() - 2, 2 ) == "ms" )
    {
        num = s.substr( 0, s.len() - 2 );
        mult = 1;
    }
    else if ( s.len() > 1 && s.substr( s.len() - 1, 1 ) == "s" )
    {
        num = s.substr( 0, s.len() - 1 );
        mult = 1000;
    }
    else if ( s.len() > 1 && s.substr( s.len() - 1, 1 ) == "m" )
    {
        num = s.substr( 0, s.len() - 1 );
        mult = 60000;
    }
    else
        return -1;

    int value = WE_Awards_ParseUInt( num );
    if ( value <= 0 )
        return -1;
    if ( value > 100000000 / mult )
        return -1;
    return value * mult;
}

int WE_Awards_LimitFromName( const String &in name )
{
    String s = name.tolower();
    if ( s == "once" )
        return WE_AWARD_LIMIT_ONCE;
    if ( s == "round" )
        return WE_AWARD_LIMIT_ROUND;
    if ( s == "session" )
        return WE_AWARD_LIMIT_SESSION;
    if ( s == "hour" )
        return WE_AWARD_LIMIT_HOUR;
    if ( s == "day" )
        return WE_AWARD_LIMIT_DAY;
    if ( s == "week" )
        return WE_AWARD_LIMIT_WEEK;
    if ( s == "month" )
        return WE_AWARD_LIMIT_MONTH;
    return -1;
}

String WE_Awards_LimitName( int limit )
{
    if ( limit == WE_AWARD_LIMIT_ONCE )
        return "once";
    if ( limit == WE_AWARD_LIMIT_ROUND )
        return "round";
    if ( limit == WE_AWARD_LIMIT_SESSION )
        return "session";
    if ( limit == WE_AWARD_LIMIT_HOUR )
        return "hour";
    if ( limit == WE_AWARD_LIMIT_DAY )
        return "day";
    if ( limit == WE_AWARD_LIMIT_WEEK )
        return "week";
    if ( limit == WE_AWARD_LIMIT_MONTH )
        return "month";
    return "?";
}

int WE_Awards_TriggerFromName( const String &in name )
{
    String s = name.tolower();
    if ( s == "manual" )
        return WE_AWARD_TRIGGER_MANUAL;
    if ( s == "kill" )
        return WE_AWARD_TRIGGER_KILL;
    if ( s == "death" )
        return WE_AWARD_TRIGGER_DEATH;
    if ( s == "suicide" )
        return WE_AWARD_TRIGGER_SUICIDE;
    if ( s == "damage_dealt" || s == "damage" )
        return WE_AWARD_TRIGGER_DAMAGE_DEALT;
    if ( s == "damage_taken" )
        return WE_AWARD_TRIGGER_DAMAGE_TAKEN;
    if ( s == "weapon_hit" )
        return WE_AWARD_TRIGGER_WEAPON_HIT;
    if ( s == "key" || s == "key_press" )
        return WE_AWARD_TRIGGER_KEY;
    if ( s == "shots" )
        return WE_AWARD_TRIGGER_SHOTS;
    if ( s == "hits" )
        return WE_AWARD_TRIGGER_HITS;
    if ( s == "tick" )
        return WE_AWARD_TRIGGER_TICK;
    return -1;
}

int WE_Awards_FactFromName( const String &in name )
{
    String s = name.tolower();
    if ( s == "weapon" )
        return WE_AWARD_FACT_WEAPON;
    if ( s == "ammo" )
        return WE_AWARD_FACT_AMMO;
    if ( s == "key" )
        return WE_AWARD_FACT_KEY;
    if ( s == "damage" )
        return WE_AWARD_FACT_DAMAGE;
    if ( s == "amount" )
        return WE_AWARD_FACT_AMOUNT;
    if ( s == "distance" )
        return WE_AWARD_FACT_DISTANCE;
    if ( s == "speed" )
        return WE_AWARD_FACT_SPEED;
    if ( s == "victim_airborne" || s == "airborne" )
        return WE_AWARD_FACT_VICTIM_AIRBORNE;
    if ( s == "first_blood" )
        return WE_AWARD_FACT_FIRST_BLOOD;
    if ( s == "kill_streak" )
        return WE_AWARD_FACT_KILL_STREAK;
    if ( s == "death_streak" )
        return WE_AWARD_FACT_DEATH_STREAK;
    if ( s == "suicide_streak" )
        return WE_AWARD_FACT_SUICIDE_STREAK;
    if ( s == "revenge_streak" )
        return WE_AWARD_FACT_REVENGE_STREAK;
    if ( s == "frags" || s == "frags_round" )
        return WE_AWARD_FACT_FRAGS;
    if ( s == "kills_life" )
        return WE_AWARD_FACT_KILLS_LIFE;
    if ( s == "kills_since_damage" )
        return WE_AWARD_FACT_KILLS_SINCE_DAMAGE;
    if ( s == "damage_taken_life" )
        return WE_AWARD_FACT_DAMAGE_TAKEN_LIFE;
    if ( s == "damage_dealt_life" )
        return WE_AWARD_FACT_DAMAGE_DEALT_LIFE;
    if ( s == "damage_dealt_session" )
        return WE_AWARD_FACT_DAMAGE_DEALT_SESSION;
    if ( s == "kills_session" )
        return WE_AWARD_FACT_KILLS_SESSION;
    if ( s == "deaths_session" )
        return WE_AWARD_FACT_DEATHS_SESSION;
    if ( s == "since_spawn" )
        return WE_AWARD_FACT_SINCE_SPAWN;
    if ( s == "since_last_kill" )
        return WE_AWARD_FACT_SINCE_LAST_KILL;
    if ( s == "ping" )
        return WE_AWARD_FACT_PING;
    if ( s == "still" )
        return WE_AWARD_FACT_STILL;
    if ( s == "alive" )
        return WE_AWARD_FACT_ALIVE;
    if ( s == "spectating" )
        return WE_AWARD_FACT_SPECTATING;
    return WE_AWARD_FACT_NONE;
}

int WE_Awards_FactKind( int fact )
{
    if ( fact == WE_AWARD_FACT_WEAPON )
        return WE_FACT_KIND_WEAPON;
    if ( fact == WE_AWARD_FACT_AMMO )
        return WE_FACT_KIND_AMMO;
    if ( fact == WE_AWARD_FACT_KEY )
        return WE_FACT_KIND_KEY;
    if ( fact == WE_AWARD_FACT_VICTIM_AIRBORNE || fact == WE_AWARD_FACT_FIRST_BLOOD
         || fact == WE_AWARD_FACT_STILL || fact == WE_AWARD_FACT_ALIVE
         || fact == WE_AWARD_FACT_SPECTATING )
        return WE_FACT_KIND_BOOL;
    if ( fact == WE_AWARD_FACT_SINCE_SPAWN || fact == WE_AWARD_FACT_SINCE_LAST_KILL )
        return WE_FACT_KIND_TIME;
    return WE_FACT_KIND_NUMBER;
}

bool WE_Awards_ValidId( const String &in id )
{
    if ( id.len() == 0 || id.len() > 32 )
        return false;
    const String allowed = "0123456789abcdefghijklmnopqrstuvwxyz_";
    for ( uint i = 0; i < id.len(); i++ )
    {
        String ch = id.substr( i, 1 );
        bool ok = false;
        for ( uint j = 0; j < allowed.len(); j++ )
        {
            if ( allowed.substr( j, 1 ) == ch )
            {
                ok = true;
                break;
            }
        }
        if ( !ok )
            return false;
    }
    return true;
}

int WE_Awards_FindIndex( const String &in id )
{
    for ( int i = 0; i < weAwardCount; i++ )
    {
        if ( weAwardId[i] == id )
            return i;
    }
    return -1;
}

String WE_Awards_TitleForId( const String &in id )
{
    int idx = WE_Awards_FindIndex( id );
    if ( idx < 0 )
        return id;
    return weAwardTitle[idx];
}

String WE_Awards_DescForId( const String &in id )
{
    int idx = WE_Awards_FindIndex( id );
    if ( idx < 0 )
        return "";
    return weAwardDesc[idx];
}

String WE_Awards_Key( const String &in id )
{
    return WE_AWARD_KEY_PREFIX + id;
}

String WE_Awards_ClaimKey( const String &in id )
{
    return WE_AWARD_CLAIM_KEY_PREFIX + id;
}

bool WE_Awards_InPlaytime()
{
    return ( match.getState() == MATCH_STATE_PLAYTIME );
}

int WE_Awards_ResolveKey( const String &in name )
{
    if ( name.len() > 0 && name.isNumerical() )
    {
        int v = name.toInt();
        if ( v >= KEYICON_FORWARD && v < KEYICON_TOTAL )
            return v;
        return -1;
    }
    if ( WE_EqualsIgnoreCase( name, "forward" ) )
        return KEYICON_FORWARD;
    if ( WE_EqualsIgnoreCase( name, "backward" ) || WE_EqualsIgnoreCase( name, "back" ) )
        return KEYICON_BACKWARD;
    if ( WE_EqualsIgnoreCase( name, "left" ) )
        return KEYICON_LEFT;
    if ( WE_EqualsIgnoreCase( name, "right" ) )
        return KEYICON_RIGHT;
    if ( WE_EqualsIgnoreCase( name, "fire" ) || WE_EqualsIgnoreCase( name, "attack" ) )
        return KEYICON_FIRE;
    if ( WE_EqualsIgnoreCase( name, "jump" ) || WE_EqualsIgnoreCase( name, "space" ) )
        return KEYICON_JUMP;
    if ( WE_EqualsIgnoreCase( name, "crouch" ) || WE_EqualsIgnoreCase( name, "duck" ) )
        return KEYICON_CROUCH;
    if ( WE_EqualsIgnoreCase( name, "special" ) )
        return KEYICON_SPECIAL;
    return -1;
}

int WE_Awards_ResolveAmmoAlias( const String &in name )
{
    if ( WE_EqualsIgnoreCase( name, "gunblade" ) || WE_EqualsIgnoreCase( name, "gb" ) )
        return AMMO_GUNBLADE;
    if ( WE_EqualsIgnoreCase( name, "bullets" ) || WE_EqualsIgnoreCase( name, "bullet" )
         || WE_EqualsIgnoreCase( name, "machinegun" ) || WE_EqualsIgnoreCase( name, "mg" ) )
        return AMMO_BULLETS;
    if ( WE_EqualsIgnoreCase( name, "shells" ) || WE_EqualsIgnoreCase( name, "shell" )
         || WE_EqualsIgnoreCase( name, "riotgun" ) || WE_EqualsIgnoreCase( name, "rg" ) )
        return AMMO_SHELLS;
    if ( WE_EqualsIgnoreCase( name, "grenades" ) || WE_EqualsIgnoreCase( name, "grenade" )
         || WE_EqualsIgnoreCase( name, "grenadelauncher" ) || WE_EqualsIgnoreCase( name, "gl" ) )
        return AMMO_GRENADES;
    if ( WE_EqualsIgnoreCase( name, "rockets" ) || WE_EqualsIgnoreCase( name, "rocket" )
         || WE_EqualsIgnoreCase( name, "rocketlauncher" ) || WE_EqualsIgnoreCase( name, "rl" ) )
        return AMMO_ROCKETS;
    if ( WE_EqualsIgnoreCase( name, "plasma" ) || WE_EqualsIgnoreCase( name, "plasmagun" )
         || WE_EqualsIgnoreCase( name, "pg" ) )
        return AMMO_PLASMA;
    if ( WE_EqualsIgnoreCase( name, "lasers" ) || WE_EqualsIgnoreCase( name, "laser" )
         || WE_EqualsIgnoreCase( name, "lasergun" ) || WE_EqualsIgnoreCase( name, "lg" ) )
        return AMMO_LASERS;
    if ( WE_EqualsIgnoreCase( name, "bolts" ) || WE_EqualsIgnoreCase( name, "bolt" )
         || WE_EqualsIgnoreCase( name, "electrobolt" ) || WE_EqualsIgnoreCase( name, "eb" ) )
        return AMMO_BOLTS;
    if ( WE_EqualsIgnoreCase( name, "instas" ) || WE_EqualsIgnoreCase( name, "insta" )
         || WE_EqualsIgnoreCase( name, "instagun" ) )
        return AMMO_INSTAS;
    if ( WE_EqualsIgnoreCase( name, "weak_gunblade" ) )
        return AMMO_WEAK_GUNBLADE;
    if ( WE_EqualsIgnoreCase( name, "weak_bullets" ) )
        return AMMO_WEAK_BULLETS;
    if ( WE_EqualsIgnoreCase( name, "weak_shells" ) )
        return AMMO_WEAK_SHELLS;
    if ( WE_EqualsIgnoreCase( name, "weak_grenades" ) )
        return AMMO_WEAK_GRENADES;
    if ( WE_EqualsIgnoreCase( name, "weak_rockets" ) )
        return AMMO_WEAK_ROCKETS;
    if ( WE_EqualsIgnoreCase( name, "weak_plasma" ) )
        return AMMO_WEAK_PLASMA;
    if ( WE_EqualsIgnoreCase( name, "weak_lasers" ) )
        return AMMO_WEAK_LASERS;
    if ( WE_EqualsIgnoreCase( name, "weak_bolts" ) )
        return AMMO_WEAK_BOLTS;
    if ( WE_EqualsIgnoreCase( name, "weak_instas" ) )
        return AMMO_WEAK_INSTAS;
    return -1;
}

int WE_Awards_ResolveAmmo( const String &in query )
{
    if ( query.len() == 0 )
        return -1;
    if ( query.isNumerical() )
    {
        int tag = query.toInt();
        Item @item = @G_GetItem( tag );
        if ( @item != null && ( item.type & IT_AMMO ) != 0 )
            return item.tag;
        if ( tag > AMMO_NONE && tag < AMMO_TOTAL )
            return tag;
        return -1;
    }

    int alias = WE_Awards_ResolveAmmoAlias( query );
    if ( alias >= 0 )
        return alias;

    int matchCount = 0;
    int exactCount = 0;
    Item @found = null;
    Item @exact = null;
    for ( int i = 1; i < WE_AWARD_ITEM_TAG_MAX; i++ )
    {
        Item @item = @G_GetItem( i );
        if ( @item == null )
            continue;
        if ( ( item.type & IT_AMMO ) == 0 )
            continue;
        if ( item.name.len() == 0 )
            continue;
        if ( !WE_ContainsIgnoreCase( item.name, query )
             && !WE_ContainsIgnoreCase( item.shortName, query )
             && !WE_ContainsIgnoreCase( item.classname, query ) )
            continue;
        matchCount++;
        @found = @item;
        if ( WE_EqualsIgnoreCase( item.name, query )
             || WE_EqualsIgnoreCase( item.shortName, query )
             || WE_EqualsIgnoreCase( item.classname, query ) )
        {
            exactCount++;
            @exact = @item;
        }
    }
    if ( exactCount == 1 )
        return exact.tag;
    if ( matchCount == 1 )
        return found.tag;
    return -1;
}

int WE_Awards_ResolveWeapon( const String &in query )
{
    if ( query.len() == 0 )
        return -1;
    if ( query.isNumerical() )
    {
        int tag = query.toInt();
        if ( tag == 0 )
            return 0;
        Item @item = @G_GetItem( tag );
        if ( @item != null && ( item.type & IT_WEAPON ) != 0 )
            return item.tag;
        if ( tag >= WEAP_GUNBLADE && tag < WEAP_TOTAL )
            return tag;
        return -1;
    }

    if ( WE_EqualsIgnoreCase( query, "gunblade" ) || WE_EqualsIgnoreCase( query, "gb" ) )
        return WEAP_GUNBLADE;
    if ( WE_EqualsIgnoreCase( query, "machinegun" ) || WE_EqualsIgnoreCase( query, "mg" ) )
        return WEAP_MACHINEGUN;
    if ( WE_EqualsIgnoreCase( query, "riotgun" ) || WE_EqualsIgnoreCase( query, "rg" ) )
        return WEAP_RIOTGUN;
    if ( WE_EqualsIgnoreCase( query, "grenadelauncher" ) || WE_EqualsIgnoreCase( query, "gl" ) )
        return WEAP_GRENADELAUNCHER;
    if ( WE_EqualsIgnoreCase( query, "rocketlauncher" ) || WE_EqualsIgnoreCase( query, "rl" )
         || WE_EqualsIgnoreCase( query, "rocket" ) )
        return WEAP_ROCKETLAUNCHER;
    if ( WE_EqualsIgnoreCase( query, "plasmagun" ) || WE_EqualsIgnoreCase( query, "pg" )
         || WE_EqualsIgnoreCase( query, "plasma" ) )
        return WEAP_PLASMAGUN;
    if ( WE_EqualsIgnoreCase( query, "lasergun" ) || WE_EqualsIgnoreCase( query, "lg" )
         || WE_EqualsIgnoreCase( query, "laser" ) )
        return WEAP_LASERGUN;
    if ( WE_EqualsIgnoreCase( query, "electrobolt" ) || WE_EqualsIgnoreCase( query, "eb" ) )
        return WEAP_ELECTROBOLT;
    if ( WE_EqualsIgnoreCase( query, "instagun" ) || WE_EqualsIgnoreCase( query, "insta" ) )
        return WEAP_INSTAGUN;

    int matchCount = 0;
    int exactCount = 0;
    Item @found = null;
    Item @exact = null;
    for ( int i = 1; i < WE_AWARD_ITEM_TAG_MAX; i++ )
    {
        Item @item = @G_GetItem( i );
        if ( @item == null )
            continue;
        if ( ( item.type & IT_WEAPON ) == 0 )
            continue;
        if ( item.name.len() == 0 )
            continue;
        if ( !WE_ContainsIgnoreCase( item.name, query )
             && !WE_ContainsIgnoreCase( item.shortName, query )
             && !WE_ContainsIgnoreCase( item.classname, query ) )
            continue;
        matchCount++;
        @found = @item;
        if ( WE_EqualsIgnoreCase( item.name, query )
             || WE_EqualsIgnoreCase( item.shortName, query )
             || WE_EqualsIgnoreCase( item.classname, query ) )
        {
            exactCount++;
            @exact = @item;
        }
    }
    if ( exactCount == 1 )
        return exact.tag;
    if ( matchCount == 1 )
        return found.tag;
    return -1;
}

int WE_Awards_AmmoForWeapon( int weapon )
{
    if ( weapon == WEAP_GUNBLADE )
        return AMMO_GUNBLADE;
    if ( weapon == WEAP_MACHINEGUN )
        return AMMO_BULLETS;
    if ( weapon == WEAP_RIOTGUN )
        return AMMO_SHELLS;
    if ( weapon == WEAP_GRENADELAUNCHER )
        return AMMO_GRENADES;
    if ( weapon == WEAP_ROCKETLAUNCHER )
        return AMMO_ROCKETS;
    if ( weapon == WEAP_PLASMAGUN )
        return AMMO_PLASMA;
    if ( weapon == WEAP_LASERGUN )
        return AMMO_LASERS;
    if ( weapon == WEAP_ELECTROBOLT )
        return AMMO_BOLTS;
    if ( weapon == WEAP_INSTAGUN )
        return AMMO_INSTAS;
    return AMMO_NONE;
}

void WE_Awards_AddLoadError( int lineNo, const String &in msg )
{
    if ( weAwardLoadErrorCount >= WE_MAX_CATALOG_ERRORS )
        return;
    weAwardLoadErrors[weAwardLoadErrorCount] = "line " + lineNo + ": " + msg;
    weAwardLoadErrorCount++;
}

void WE_Awards_AddLoadWarning( int lineNo, const String &in msg )
{
    if ( weAwardLoadWarningCount >= WE_MAX_CATALOG_ERRORS )
        return;
    weAwardLoadWarnings[weAwardLoadWarningCount] = "line " + lineNo + ": " + msg;
    weAwardLoadWarningCount++;
}

bool WE_Awards_EmitToken( int rule, int kind, int value )
{
    int count = weAwardRuleTokenCount[rule];
    if ( count < 0 || count >= WE_MAX_RPN )
        return false;
    int idx = rule * WE_MAX_RPN + count;
    weAwardRuleTokenKind[idx] = kind;
    weAwardRuleTokenValue[idx] = value;
    weAwardRuleTokenCount[rule] = count + 1;
    return true;
}

int WE_Awards_RpnOpFromText( const String &in op )
{
    if ( op == "=" )
        return WE_RPN_EQ;
    if ( op == "!=" )
        return WE_RPN_NE;
    if ( op == "<" )
        return WE_RPN_LT;
    if ( op == "<=" )
        return WE_RPN_LE;
    if ( op == ">" )
        return WE_RPN_GT;
    if ( op == ">=" )
        return WE_RPN_GE;
    return -1;
}

bool WE_Awards_ParseFactValue( WE_AwardParser @p, int fact, int &out value )
{
    value = 0;
    String raw = p.tok;
    int kind = WE_Awards_FactKind( fact );
    if ( kind == WE_FACT_KIND_WEAPON )
    {
        value = WE_Awards_ResolveWeapon( raw );
        if ( value < 0 )
            return p.Fail( "unknown weapon '" + raw + "'" );
        return true;
    }
    if ( kind == WE_FACT_KIND_AMMO )
    {
        value = WE_Awards_ResolveAmmo( raw );
        if ( value < 0 )
            return p.Fail( "unknown ammo '" + raw + "'" );
        return true;
    }
    if ( kind == WE_FACT_KIND_KEY )
    {
        value = WE_Awards_ResolveKey( raw );
        if ( value < 0 )
            return p.Fail( "unknown key '" + raw + "'" );
        return true;
    }
    if ( kind == WE_FACT_KIND_BOOL )
    {
        String s = raw.tolower();
        if ( s == "true" || s == "1" )
        {
            value = 1;
            return true;
        }
        if ( s == "false" || s == "0" )
        {
            value = 0;
            return true;
        }
        return p.Fail( "expected true or false, got '" + raw + "'" );
    }
    if ( kind == WE_FACT_KIND_TIME )
    {
        value = WE_Awards_ParseDuration( raw );
        if ( value <= 0 )
            return p.Fail( "expected a duration like 3s or 500ms, got '" + raw + "'" );
        return true;
    }
    value = WE_Awards_ParseUInt( raw );
    if ( value < 0 )
        return p.Fail( "expected a number, got '" + raw + "'" );
    return true;
}

bool WE_Awards_ParseComparison( WE_AwardParser @p, int rule )
{
    if ( p.kind != WE_LEX_IDENT )
        return p.Fail( "expected a fact name" );

    String factName = p.tok;
    int fact = WE_Awards_FactFromName( factName );
    if ( fact == WE_AWARD_FACT_NONE )
        return p.Fail( "unknown fact '" + factName + "'" );
    if ( !p.Next() )
        return false;
    if ( p.kind != WE_LEX_OP )
        return p.Fail( "expected a comparison operator after '" + factName + "'" );

    int rpnOp = WE_Awards_RpnOpFromText( p.tok );
    if ( rpnOp < 0 )
        return p.Fail( "unknown operator '" + p.tok + "'" );

    int factKind = WE_Awards_FactKind( fact );
    bool equalityOnly = ( factKind == WE_FACT_KIND_BOOL || factKind == WE_FACT_KIND_WEAPON
                          || factKind == WE_FACT_KIND_AMMO || factKind == WE_FACT_KIND_KEY );
    if ( equalityOnly && rpnOp != WE_RPN_EQ && rpnOp != WE_RPN_NE )
        return p.Fail( "only = and != are valid for this fact" );

    if ( !p.Next() )
        return false;
    if ( p.kind != WE_LEX_IDENT && p.kind != WE_LEX_VALUE )
        return p.Fail( "expected a comparison value" );

    int value = 0;
    if ( !WE_Awards_ParseFactValue( p, fact, value ) )
        return false;
    if ( !p.Next() )
        return false;

    if ( !WE_Awards_EmitToken( rule, WE_RPN_FACT, fact ) )
        return p.Fail( "condition is too long" );
    if ( !WE_Awards_EmitToken( rule, WE_RPN_CONST, value ) )
        return p.Fail( "condition is too long" );
    if ( !WE_Awards_EmitToken( rule, rpnOp, 0 ) )
        return p.Fail( "condition is too long" );
    return true;
}

// Precedence climbing: or (1) < and (2) < not (3) < comparison/atom.
bool WE_Awards_ParseExpr( WE_AwardParser @p, int rule, int minPrec )
{
    if ( p.kind == WE_LEX_IDENT && p.tok.tolower() == "not" )
    {
        if ( !p.Next() )
            return false;
        if ( !WE_Awards_ParseExpr( p, rule, 3 ) )
            return false;
        if ( !WE_Awards_EmitToken( rule, WE_RPN_NOT, 0 ) )
            return p.Fail( "condition is too long" );
    }
    else if ( p.kind == WE_LEX_LPAREN )
    {
        if ( !p.Next() )
            return false;
        if ( !WE_Awards_ParseExpr( p, rule, 1 ) )
            return false;
        if ( p.kind != WE_LEX_RPAREN )
            return p.Fail( "expected ')'" );
        if ( !p.Next() )
            return false;
    }
    else
    {
        if ( !WE_Awards_ParseComparison( p, rule ) )
            return false;
    }

    while ( p.kind == WE_LEX_IDENT )
    {
        String opName = p.tok.tolower();
        int prec = 0;
        int rpnOp = 0;
        if ( opName == "or" )
        {
            prec = 1;
            rpnOp = WE_RPN_OR;
        }
        else if ( opName == "and" )
        {
            prec = 2;
            rpnOp = WE_RPN_AND;
        }
        if ( prec == 0 || prec < minPrec )
            break;
        if ( !p.Next() )
            return false;
        if ( !WE_Awards_ParseExpr( p, rule, prec + 1 ) )
            return false;
        if ( !WE_Awards_EmitToken( rule, rpnOp, 0 ) )
            return p.Fail( "condition is too long" );
    }
    return true;
}

bool WE_Awards_ParseAggregateScope( WE_AwardParser @p, int &out scope, int &out windowMs )
{
    scope = WE_AWARD_SCOPE_DURATION;
    windowMs = 0;
    if ( p.kind == WE_LEX_IDENT )
    {
        String s = p.tok.tolower();
        if ( s == "life" )
        {
            scope = WE_AWARD_SCOPE_LIFE;
            return p.Next();
        }
        if ( s == "round" )
        {
            scope = WE_AWARD_SCOPE_ROUND;
            return p.Next();
        }
        if ( s == "session" )
        {
            scope = WE_AWARD_SCOPE_SESSION;
            return p.Next();
        }
        return p.Fail( "expected life, round, session, or a duration" );
    }
    if ( p.kind != WE_LEX_VALUE )
        return p.Fail( "expected an aggregate window" );
    windowMs = WE_Awards_ParseDuration( p.tok );
    if ( windowMs <= 0 )
        return p.Fail( "expected a duration like 2s or 500ms" );
    return p.Next();
}

bool WE_Awards_ParseAggregate( WE_AwardParser @p, int rule, int &out aggType,
                              int &out threshold, int &out scope,
                              int &out windowMs, int &out sumFact )
{
    aggType = WE_AWARD_AGG_NONE;
    threshold = 0;
    scope = WE_AWARD_SCOPE_DURATION;
    windowMs = 0;
    sumFact = 0;

    String kindName = p.tok.tolower();
    if ( !p.Next() )
        return false;

    if ( kindName == "sum" )
    {
        if ( p.kind != WE_LEX_LPAREN )
            return p.Fail( "expected '(' after sum" );
        if ( !p.Next() )
            return false;
        if ( p.kind != WE_LEX_IDENT )
            return p.Fail( "expected a numeric fact inside sum(...)" );
        int fact = WE_Awards_FactFromName( p.tok );
        if ( fact == WE_AWARD_FACT_NONE )
            return p.Fail( "unknown fact '" + p.tok + "'" );
        if ( WE_Awards_FactKind( fact ) != WE_FACT_KIND_NUMBER )
            return p.Fail( "sum(...) requires a plain numeric fact" );
        sumFact = fact;
        if ( !p.Next() )
            return false;
        if ( p.kind != WE_LEX_RPAREN )
            return p.Fail( "expected ')' after sum fact" );
        if ( !p.Next() )
            return false;
        aggType = WE_AWARD_AGG_SUM;
    }
    else
    {
        aggType = WE_AWARD_AGG_COUNT;
    }

    if ( p.kind != WE_LEX_OP || p.tok != ">=" )
        return p.Fail( "aggregate threshold must use >=" );
    if ( !p.Next() )
        return false;
    if ( p.kind != WE_LEX_VALUE )
        return p.Fail( "expected a numeric aggregate threshold" );
    threshold = WE_Awards_ParseUInt( p.tok );
    if ( threshold <= 0 )
        return p.Fail( "aggregate threshold must be positive" );
    if ( !p.Next() )
        return false;
    if ( p.kind != WE_LEX_IDENT || p.tok.tolower() != "within" )
        return p.Fail( "expected 'within' after aggregate threshold" );
    if ( !p.Next() )
        return false;
    return WE_Awards_ParseAggregateScope( p, scope, windowMs );
}

bool WE_Awards_StartRule( int awardIdx, int rule, const String &in clause, String &out err )
{
    err = "";
    WE_AwardParser p( clause );
    if ( !p.Next() )
    {
        err = p.error;
        return false;
    }

    weAwardRuleAward[rule] = awardIdx;
    weAwardRuleTrigger[rule] = WE_AWARD_TRIGGER_MANUAL;
    weAwardRuleTokenCount[rule] = 0;
    weAwardRuleAggType[rule] = WE_AWARD_AGG_NONE;
    weAwardRuleAggThreshold[rule] = 0;
    weAwardRuleAggScope[rule] = WE_AWARD_SCOPE_DURATION;
    weAwardRuleAggWindowMs[rule] = 0;
    weAwardRuleAggSumFact[rule] = 0;
    weAwardRuleHoldMs[rule] = 0;

    if ( p.kind != WE_LEX_IDENT )
    {
        err = "rule must start with a trigger";
        return false;
    }
    int trigger = WE_Awards_TriggerFromName( p.tok );
    if ( trigger < 0 )
    {
        err = "unknown trigger '" + p.tok + "'";
        return false;
    }
    weAwardRuleTrigger[rule] = trigger;
    if ( !p.Next() )
    {
        err = p.error;
        return false;
    }

    if ( trigger == WE_AWARD_TRIGGER_MANUAL )
    {
        if ( p.kind != WE_LEX_EOF )
        {
            err = "manual trigger takes no options";
            return false;
        }
        return true;
    }

    int aggType = WE_AWARD_AGG_NONE;
    int threshold = 0;
    int scope = WE_AWARD_SCOPE_DURATION;
    int windowMs = 0;
    int sumFact = 0;
    if ( p.kind == WE_LEX_IDENT )
    {
        String word = p.tok.tolower();
        if ( word == "count" || word == "sum" )
        {
            if ( !WE_Awards_ParseAggregate( p, rule, aggType, threshold,
                                           scope, windowMs, sumFact ) )
            {
                err = p.error;
                return false;
            }
            weAwardRuleAggType[rule] = aggType;
            weAwardRuleAggThreshold[rule] = threshold;
            weAwardRuleAggScope[rule] = scope;
            weAwardRuleAggWindowMs[rule] = windowMs;
            weAwardRuleAggSumFact[rule] = sumFact;
        }
    }

    if ( p.kind == WE_LEX_IDENT && p.tok.tolower() == "where" )
    {
        if ( !p.Next() )
        {
            err = p.error;
            return false;
        }
        if ( p.kind == WE_LEX_EOF )
        {
            err = "where requires a condition";
            return false;
        }
        if ( !WE_Awards_ParseExpr( p, rule, 1 ) )
        {
            err = p.error;
            return false;
        }
    }

    if ( p.kind == WE_LEX_IDENT && p.tok.tolower() == "for" )
    {
        if ( trigger != WE_AWARD_TRIGGER_TICK )
        {
            err = "only tick rules can use for <duration>";
            return false;
        }
        if ( aggType != WE_AWARD_AGG_NONE )
        {
            err = "a rule cannot combine count/sum with for";
            return false;
        }
        if ( !p.Next() )
        {
            err = p.error;
            return false;
        }
        if ( p.kind != WE_LEX_VALUE )
        {
            err = "for requires a duration like 60s";
            return false;
        }
        int holdMs = WE_Awards_ParseDuration( p.tok );
        if ( holdMs <= 0 )
        {
            err = "for requires a positive duration like 60s";
            return false;
        }
        weAwardRuleHoldMs[rule] = holdMs;
        if ( !p.Next() )
        {
            err = p.error;
            return false;
        }
    }

    if ( p.kind != WE_LEX_EOF )
    {
        err = "unexpected token '" + p.tok + "'";
        return false;
    }
    return true;
}

bool WE_Awards_AddRules( int awardIdx, const String &in rules, String &out err )
{
    err = "";
    int startRule = weAwardRuleCount;
    int perAward = 0;
    uint pos = 0;
    bool foundAny = false;
    while ( pos < rules.len() )
    {
        uint start = pos;
        while ( pos < rules.len() && rules.substr( pos, 1 ) != ";" )
            pos++;
        String clause = WE_Trim( rules.substr( start, pos - start ) );
        if ( pos < rules.len() )
            pos++;

        if ( clause.len() == 0 )
            continue;
        foundAny = true;
        if ( perAward >= WE_MAX_RULES_PER_AWARD )
        {
            err = "too many rules for one award (max " + WE_MAX_RULES_PER_AWARD + ")";
            weAwardRuleCount = startRule;
            return false;
        }
        if ( weAwardRuleCount >= WE_MAX_RULES )
        {
            err = "award rule limit reached (max " + WE_MAX_RULES + ")";
            weAwardRuleCount = startRule;
            return false;
        }
        if ( !WE_Awards_StartRule( awardIdx, weAwardRuleCount, clause, err ) )
        {
            weAwardRuleCount = startRule;
            return false;
        }
        weAwardRuleCount++;
        perAward++;
    }
    if ( !foundAny )
    {
        err = "award has no rules";
        return false;
    }
    return true;
}

int WE_Awards_SplitLineFields( const String &in line )
{
    for ( int i = 0; i < WE_MAX_LINE_FIELDS; i++ )
        weAwardLineFields[i] = "";
    weAwardLineFieldCount = 0;
    String current = "";
    for ( uint i = 0; i < line.len(); i++ )
    {
        String ch = line.substr( i, 1 );
        if ( ch == "|" )
        {
            if ( weAwardLineFieldCount < WE_MAX_LINE_FIELDS )
                weAwardLineFields[weAwardLineFieldCount] = current;
            weAwardLineFieldCount++;
            current = "";
        }
        else
            current += ch;
    }
    if ( weAwardLineFieldCount < WE_MAX_LINE_FIELDS )
        weAwardLineFields[weAwardLineFieldCount] = current;
    weAwardLineFieldCount++;
    return weAwardLineFieldCount;
}

bool WE_Awards_AddAward( const String &in id, int limit, const String &in title,
                         const String &in desc, const String &in rules, String &out err )
{
    err = "";
    if ( weAwardCount >= WE_MAX_AWARDS )
    {
        err = "award catalog is full (max " + WE_MAX_AWARDS + ")";
        return false;
    }
    if ( WE_Awards_FindIndex( id ) >= 0 )
    {
        err = "duplicate award id '" + id + "'";
        return false;
    }
    int idx = weAwardCount;
    if ( !WE_Awards_AddRules( idx, rules, err ) )
        return false;

    weAwardId[idx] = id;
    weAwardLimit[idx] = limit;
    weAwardTitle[idx] = title.len() > 0 ? title : id;
    weAwardDesc[idx] = desc;
    weAwardCount++;
    return true;
}

String WE_Awards_LegacyWeaponFilter( const String &in p2 )
{
    if ( p2.len() == 0 || p2 == "0" )
        return "";
    return " where weapon=" + p2;
}

bool WE_Awards_LegacyRule( const String &in kindName, const String &in p1,
                           const String &in p2, String &out rule, String &out err )
{
    rule = "";
    err = "";
    String kind = kindName.tolower();
    String a = p1.len() > 0 ? p1 : "0";
    String b = p2.len() > 0 ? p2 : "0";

    if ( kind == "ping_high" )
    {
        rule = "tick where ping>" + a;
        if ( b != "0" )
            rule += " for " + b + "s";
    }
    else if ( kind == "victim_streak" )
        rule = "death where death_streak>=" + a;
    else if ( kind == "revenge" )
        rule = "kill where revenge_streak>=" + a;
    else if ( kind == "spec_time" )
        rule = "tick where spectating=true for " + a + "s";
    else if ( kind == "suicide" )
        rule = "suicide where suicide_streak>=" + a;
    else if ( kind == "fast_death" )
        rule = "death where since_spawn<=" + a + "s";
    else if ( kind == "kill_then_die" )
        rule = "death where since_last_kill<=" + a + "s";
    else if ( kind == "stillness" )
        rule = "tick where still=true for " + a + "s";
    else if ( kind == "manual" )
        rule = "manual";
    else if ( kind == "kill_streak" )
        rule = "kill where kill_streak>=" + a;
    else if ( kind == "first_blood" )
        rule = "kill where first_blood=true";
    else if ( kind == "alive_time" )
        rule = "tick where alive=true for " + a + "s";
    else if ( kind == "dmg_dealt" )
        rule = "damage_dealt sum(damage)>=" + a + " within round" + WE_Awards_LegacyWeaponFilter( p2 );
    else if ( kind == "dmg_taken" )
        rule = "damage_taken sum(damage)>=" + a + " within round" + WE_Awards_LegacyWeaponFilter( p2 );
    else if ( kind == "weapon_hit" )
        rule = "weapon_hit count>=" + a + " within round where weapon=" + b;
    else if ( kind == "weapon_kill" )
        rule = "kill count>=" + a + " within round where weapon=" + b;
    else if ( kind == "weapon_death" )
        rule = "death count>=" + a + " within round where weapon=" + b;
    else if ( kind == "shots" )
        rule = "shots sum(amount)>=" + a + " within round where ammo=" + b;
    else if ( kind == "hits" )
        rule = "hits sum(amount)>=" + a + " within round where ammo=" + b;
    else if ( kind == "key_press" )
        rule = "key count>=" + a + " within round where key=" + b;
    else if ( kind == "speed_kill" )
    {
        rule = "kill where speed>=" + a;
        if ( p2.len() > 0 && p2 != "0" )
            rule += " and weapon=" + p2;
    }
    else if ( kind == "frags" )
        rule = "kill where frags>=" + a;
    else if ( kind == "range_kill" )
    {
        rule = "kill where distance>=" + a;
        if ( p2.len() > 0 && p2 != "0" )
            rule += " and weapon=" + p2;
    }
    else if ( kind == "air_kill" )
    {
        rule = "kill where victim_airborne=true and distance>=" + a;
        if ( p2.len() > 0 && p2 != "0" )
            rule += " and weapon=" + p2;
    }
    else if ( kind == "multi_kill" )
        rule = "kill count>=" + a + " within " + b + "s";
    else
    {
        err = "unknown legacy award kind '" + kindName + "'";
        return false;
    }
    return true;
}

bool WE_Awards_ParseNewLine( const String &in line, int lineNo, String &out err )
{
    err = "";
    WE_Awards_SplitLineFields( line );
    if ( weAwardLineFieldCount != 6 )
    {
        err = "expected 6 fields (id|enabled|limit|title|description|rules)";
        return false;
    }
    String id = WE_Trim( weAwardLineFields[0] );
    String enabled = WE_Trim( weAwardLineFields[1] );
    String limitName = WE_Trim( weAwardLineFields[2] );
    String title = WE_Trim( weAwardLineFields[3] );
    String desc = WE_Trim( weAwardLineFields[4] );
    String rules = WE_Trim( weAwardLineFields[5] );

    if ( enabled != "1" )
        return true;
    if ( !WE_Awards_ValidId( id ) )
    {
        err = "invalid award id '" + id + "'";
        return false;
    }
    int limit = WE_Awards_LimitFromName( limitName );
    if ( limit < 0 )
    {
        err = "unknown limit '" + limitName + "'";
        return false;
    }
    return WE_Awards_AddAward( id, limit, title, desc, rules, err );
}

bool WE_Awards_ParseLegacyLine( const String &in line, int lineNo, String &out err )
{
    err = "";
    WE_Awards_SplitLineFields( line );
    int count = weAwardLineFieldCount;
    if ( count != 7 && count != 8 )
    {
        err = "expected the new 6-field format";
        return false;
    }
    String id = WE_Trim( weAwardLineFields[0] );
    String enabled = WE_Trim( weAwardLineFields[1] );
    if ( enabled != "1" )
        return true;
    if ( !WE_Awards_ValidId( id ) )
    {
        err = "invalid award id '" + id + "'";
        return false;
    }

    String kindName;
    String freq;
    String p1;
    String p2;
    String title;
    String desc;
    if ( count == 8 )
    {
        kindName = WE_Trim( weAwardLineFields[2] );
        freq = WE_Trim( weAwardLineFields[3] ).tolower();
        p1 = WE_Trim( weAwardLineFields[4] );
        p2 = WE_Trim( weAwardLineFields[5] );
        title = WE_Trim( weAwardLineFields[6] );
        desc = WE_Trim( weAwardLineFields[7] );
    }
    else
    {
        kindName = WE_Trim( weAwardLineFields[2] );
        freq = "every";
        p1 = WE_Trim( weAwardLineFields[3] );
        p2 = WE_Trim( weAwardLineFields[4] );
        title = WE_Trim( weAwardLineFields[5] );
        desc = WE_Trim( weAwardLineFields[6] );
    }

    String limitName = freq;
    bool warnedEvery = false;
    if ( limitName == "" || limitName == "every" )
    {
        limitName = "hour";
        WE_Awards_AddLoadWarning( lineNo, "legacy 'every' converted to 'hour'; update awards.txt" );
        warnedEvery = true;
    }
    else if ( limitName == "map" )
        limitName = "session";
    int limit = WE_Awards_LimitFromName( limitName );
    if ( limit < 0 )
    {
        err = "unknown legacy frequency '" + freq + "'";
        return false;
    }

    String rule;
    String ruleErr;
    if ( !WE_Awards_LegacyRule( kindName, p1, p2, rule, ruleErr ) )
    {
        err = ruleErr;
        return false;
    }
    if ( !warnedEvery )
        WE_Awards_AddLoadWarning( lineNo, "legacy award format converted; update awards.txt" );
    return WE_Awards_AddAward( id, limit, title, desc, rule, err );
}

bool WE_Awards_ParseLine( const String &in line, int lineNo )
{
    String trimmed = WE_Trim( line );
    if ( trimmed.len() == 0 )
        return true;
    if ( trimmed.substr( 0, 1 ) == "#" )
        return true;
    if ( trimmed.substr( 0, 1 ) == "/" && trimmed.len() >= 2
         && trimmed.substr( 1, 1 ) == "/" )
        return true;

    WE_Awards_SplitLineFields( line );
    String err;
    bool ok = false;
    if ( weAwardLineFieldCount == 6 )
        ok = WE_Awards_ParseNewLine( line, lineNo, err );
    else if ( weAwardLineFieldCount == 7 || weAwardLineFieldCount == 8 )
        ok = WE_Awards_ParseLegacyLine( line, lineNo, err );
    else
    {
        err = "expected 6 fields (id|enabled|limit|title|description|rules)";
        ok = false;
    }
    if ( !ok )
    {
        if ( err.len() == 0 )
            err = "invalid award definition";
        WE_Awards_AddLoadError( lineNo, err );
    }
    return ok;
}

void WE_Awards_ClearCatalog()
{
    weAwardCount = 0;
    weAwardRuleCount = 0;
    for ( int i = 0; i < WE_MAX_AWARDS; i++ )
    {
        weAwardId[i] = "";
        weAwardTitle[i] = "";
        weAwardDesc[i] = "";
        weAwardLimit[i] = WE_AWARD_LIMIT_ONCE;
    }
    for ( int i = 0; i < WE_MAX_RULES; i++ )
    {
        weAwardRuleAward[i] = -1;
        weAwardRuleTrigger[i] = WE_AWARD_TRIGGER_MANUAL;
        weAwardRuleTokenCount[i] = 0;
        weAwardRuleAggType[i] = WE_AWARD_AGG_NONE;
        weAwardRuleAggThreshold[i] = 0;
        weAwardRuleAggScope[i] = WE_AWARD_SCOPE_DURATION;
        weAwardRuleAggWindowMs[i] = 0;
        weAwardRuleAggSumFact[i] = 0;
        weAwardRuleHoldMs[i] = 0;
    }
    for ( int i = 0; i < WE_MAX_RULES * WE_MAX_RPN; i++ )
    {
        weAwardRuleTokenKind[i] = 0;
        weAwardRuleTokenValue[i] = 0;
    }
    for ( int i = 0; i < WE_AWARD_TRIGGER_TOTAL; i++ )
        weAwardRuleBucketCount[i] = 0;
    for ( int i = 0; i < WE_AWARD_TRIGGER_TOTAL * WE_MAX_RULES; i++ )
        weAwardRuleBucket[i] = 0;

    weAwardLoadErrorCount = 0;
    weAwardLoadWarningCount = 0;
    for ( int i = 0; i < WE_MAX_CATALOG_ERRORS; i++ )
    {
        weAwardLoadErrors[i] = "";
        weAwardLoadWarnings[i] = "";
    }
}

void WE_Awards_RebuildRuleBuckets()
{
    for ( int t = 0; t < WE_AWARD_TRIGGER_TOTAL; t++ )
        weAwardRuleBucketCount[t] = 0;
    for ( int i = 0; i < WE_AWARD_TRIGGER_TOTAL * WE_MAX_RULES; i++ )
        weAwardRuleBucket[i] = 0;

    for ( int r = 0; r < weAwardRuleCount; r++ )
    {
        int trigger = weAwardRuleTrigger[r];
        if ( trigger < 0 || trigger >= WE_AWARD_TRIGGER_TOTAL )
            continue;
        int pos = weAwardRuleBucketCount[trigger];
        if ( pos >= WE_MAX_RULES )
            continue;
        weAwardRuleBucket[trigger * WE_MAX_RULES + pos] = r;
        weAwardRuleBucketCount[trigger] = pos + 1;
    }
}

void WE_Awards_Load()
{
    WE_Awards_ClearCatalog();

    String data = WE_StoreLoad( WE_AWARDS_PATH );
    String line;
    uint pos = 0;
    int lineNo = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        lineNo++;
        WE_Awards_ParseLine( line, lineNo );
    }
    WE_Awards_RebuildRuleBuckets();

    for ( int i = 0; i < weAwardLoadWarningCount; i++ )
        G_Print( "[WE] awards.txt warning: " + weAwardLoadWarnings[i] + "\n" );
    for ( int i = 0; i < weAwardLoadErrorCount; i++ )
        G_Print( "[WE] awards.txt error: " + weAwardLoadErrors[i] + "\n" );
}

void WE_Awards_SeedIfMissing()
{
    if ( WE_StoreExists( WE_AWARDS_PATH ) )
        return;
    WE_StoreReplace( WE_AWARDS_PATH, "awards", WE_AWARDS_DEFAULT );
}
