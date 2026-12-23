// Awards feature — catalog loading, trigger matching, per-player counters, and
// display. Counters use player-key storage; this file never reads files directly.
// we_awards stays here as the public view; grant/remove commands live in admin.

// Custom awards — catalog + grant + session tracking
// Format: id|enabled|kind|freq|p1|p2|title|description
// Kinds are WE_AWARD_KIND_* below; p2 filters weapon, ammo, or key when used.
// Maximum 32 entries. Unknown lines are ignored; missing coarse values error.

// Catalog data, validation, and value resolution. Runtime grants and hooks
// are in awards.as; public view commands are in public.as.

const int WE_MAX_AWARDS = 32;
const uint WE_AWARDS_THINK_MS = 500;
const String WE_AWARDS_PATH = "warfork-extended/awards.txt";
const String WE_AWARD_KEY_PREFIX = "award_";
const int WE_AWARD_ITEM_TAG_MAX = 64;

const int WE_AWARD_KIND_NONE = 0;
const int WE_AWARD_KIND_PING_HIGH = 1;
const int WE_AWARD_KIND_VICTIM_STREAK = 2;
const int WE_AWARD_KIND_REVENGE = 3;
const int WE_AWARD_KIND_SPEC_TIME = 4;
const int WE_AWARD_KIND_SUICIDE = 5;
const int WE_AWARD_KIND_FAST_DEATH = 6;
const int WE_AWARD_KIND_KILL_THEN_DIE = 7;
const int WE_AWARD_KIND_STILLNESS = 8;
const int WE_AWARD_KIND_MANUAL = 9;
const int WE_AWARD_KIND_KILL_STREAK = 10;
const int WE_AWARD_KIND_FIRST_BLOOD = 11;
const int WE_AWARD_KIND_ALIVE_TIME = 12;
const int WE_AWARD_KIND_DMG_DEALT = 13;
const int WE_AWARD_KIND_DMG_TAKEN = 14;
const int WE_AWARD_KIND_WEAPON_HIT = 15;
const int WE_AWARD_KIND_WEAPON_KILL = 16;
const int WE_AWARD_KIND_WEAPON_DEATH = 17;
const int WE_AWARD_KIND_SHOTS = 18;
const int WE_AWARD_KIND_HITS = 19;
const int WE_AWARD_KIND_KEY_PRESS = 20;
const int WE_AWARD_KIND_SPEED_KILL = 21;
const int WE_AWARD_KIND_FRAGS = 22;
const int WE_AWARD_KIND_RANGE_KILL = 23;
const int WE_AWARD_KIND_AIR_KILL = 24;
const int WE_AWARD_KIND_MULTI_KILL = 25;

const int WE_AWARD_FREQ_EVERY = 0;
const int WE_AWARD_FREQ_MAP = 1;
const int WE_AWARD_FREQ_ROUND = 2;
const int WE_AWARD_FREQ_ONCE = 3;

// p2 filter class for resolve
const int WE_AWARD_FILTER_NONE = 0;
const int WE_AWARD_FILTER_WEAPON = 1;
const int WE_AWARD_FILTER_AMMO = 2;
const int WE_AWARD_FILTER_KEY = 3;

const String WE_AWARDS_DEFAULT =
    "# id|enabled|kind|freq|p1|p2|title|description\n"
    + "# freq: every | map | round | once (see WE_AWARD_FREQ_*)\n"
    + "# Duration params are seconds. ping_high p2=0 = spike (re-arm below).\n"
    + "# round = once per match playtime (not CA/bomb intra-match rounds).\n"
    + "# range_kill / air_kill p1 = minimum 3D distance (units). air_kill also needs an airborne victim.\n"
    + "# multi_kill p1 = frag count, p2 = window seconds.\n"
    + "lag_lord|1|ping_high|every|100|60|Lag Lord|Held ping over 100 for 60 seconds\n"
    + "first_blood|1|first_blood|round|0|0|First Blood|First kill of the match\n"
    + "killing_spree|1|kill_streak|round|8|0|Killing Spree|8 kills without dying\n"
    + "rampage|1|kill_streak|round|12|0|Rampage|12 kills without dying\n"
    + "payback|1|revenge|round|4|0|Payback|Killed the player who got 4 consecutive kills on you\n"
    + "breakneck|1|speed_kill|every|1200|0|Breakneck|Frag while moving at least 1200 ups\n"
    + "long_shot|1|range_kill|every|2000|electrobolt|Long Shot|Electrobolt frag from at least 2000 units\n"
    + "from_downtown|1|range_kill|every|1500|rocketlauncher|From Downtown|Rocket frag from at least 1500 units\n"
    + "eagle_eye|1|range_kill|every|2500|instagun|Eagle Eye|Instagun frag from at least 2500 units\n"
    + "excellent|1|multi_kill|every|2|2|Excellent|2 frags within 2 seconds\n"
    + "midair|1|air_kill|every|800|rocketlauncher|Midair|Rocket frag on an airborne player at least 800 units away\n"
    + "humiliation|1|weapon_kill|round|1|gunblade|Humiliation|Frag with the gunblade\n"
    + "rocket_man|1|weapon_kill|round|3|rocketlauncher|Rocket Man|3 kills with the rocket launcher\n";

String[] weAwardId( WE_MAX_AWARDS );
String[] weAwardTitle( WE_MAX_AWARDS );
String[] weAwardDesc( WE_MAX_AWARDS );
int[] weAwardKind( WE_MAX_AWARDS );
int[] weAwardFreq( WE_MAX_AWARDS );
int[] weAwardP1( WE_MAX_AWARDS );
int[] weAwardP2( WE_MAX_AWARDS );
int weAwardCount = 0;

int[] weAwardBucketPing( WE_MAX_AWARDS );
int weAwardBucketPingCount = 0;
int[] weAwardBucketSpec( WE_MAX_AWARDS );
int weAwardBucketSpecCount = 0;
int[] weAwardBucketStill( WE_MAX_AWARDS );
int weAwardBucketStillCount = 0;
int[] weAwardBucketAlive( WE_MAX_AWARDS );
int weAwardBucketAliveCount = 0;
int[] weAwardBucketKill( WE_MAX_AWARDS );
int weAwardBucketKillCount = 0;
int[] weAwardBucketDmg( WE_MAX_AWARDS );
int weAwardBucketDmgCount = 0;
int[] weAwardBucketStats( WE_MAX_AWARDS );
int weAwardBucketStatsCount = 0;
int[] weAwardBucketKey( WE_MAX_AWARDS );
int weAwardBucketKeyCount = 0;

uint weAwardsNextThink = 0;
bool weAwardsFirstBloodTaken = false;

String[] weAwardMaskSteam( maxClients );
uint[] weAwardMapMask( maxClients );
uint[] weAwardRoundMask( maxClients );

int WE_Awards_KindFromName( const String &in name )
{
    if ( name == "ping_high" )
        return WE_AWARD_KIND_PING_HIGH;
    if ( name == "victim_streak" )
        return WE_AWARD_KIND_VICTIM_STREAK;
    if ( name == "revenge" )
        return WE_AWARD_KIND_REVENGE;
    if ( name == "spec_time" )
        return WE_AWARD_KIND_SPEC_TIME;
    if ( name == "suicide" )
        return WE_AWARD_KIND_SUICIDE;
    if ( name == "fast_death" )
        return WE_AWARD_KIND_FAST_DEATH;
    if ( name == "kill_then_die" )
        return WE_AWARD_KIND_KILL_THEN_DIE;
    if ( name == "stillness" )
        return WE_AWARD_KIND_STILLNESS;
    if ( name == "manual" )
        return WE_AWARD_KIND_MANUAL;
    if ( name == "kill_streak" )
        return WE_AWARD_KIND_KILL_STREAK;
    if ( name == "first_blood" )
        return WE_AWARD_KIND_FIRST_BLOOD;
    if ( name == "alive_time" )
        return WE_AWARD_KIND_ALIVE_TIME;
    if ( name == "dmg_dealt" )
        return WE_AWARD_KIND_DMG_DEALT;
    if ( name == "dmg_taken" )
        return WE_AWARD_KIND_DMG_TAKEN;
    if ( name == "weapon_hit" )
        return WE_AWARD_KIND_WEAPON_HIT;
    if ( name == "weapon_kill" )
        return WE_AWARD_KIND_WEAPON_KILL;
    if ( name == "weapon_death" )
        return WE_AWARD_KIND_WEAPON_DEATH;
    if ( name == "shots" )
        return WE_AWARD_KIND_SHOTS;
    if ( name == "hits" )
        return WE_AWARD_KIND_HITS;
    if ( name == "key_press" )
        return WE_AWARD_KIND_KEY_PRESS;
    if ( name == "speed_kill" )
        return WE_AWARD_KIND_SPEED_KILL;
    if ( name == "frags" )
        return WE_AWARD_KIND_FRAGS;
    if ( name == "range_kill" )
        return WE_AWARD_KIND_RANGE_KILL;
    if ( name == "air_kill" )
        return WE_AWARD_KIND_AIR_KILL;
    if ( name == "multi_kill" )
        return WE_AWARD_KIND_MULTI_KILL;
    return WE_AWARD_KIND_NONE;
}

int WE_Awards_FreqFromName( const String &in name )
{
    if ( name == "every" )
        return WE_AWARD_FREQ_EVERY;
    if ( name == "map" )
        return WE_AWARD_FREQ_MAP;
    if ( name == "round" )
        return WE_AWARD_FREQ_ROUND;
    if ( name == "once" )
        return WE_AWARD_FREQ_ONCE;
    return -1;
}

String WE_Awards_KindName( int kind )
{
    if ( kind == WE_AWARD_KIND_PING_HIGH )
        return "ping_high";
    if ( kind == WE_AWARD_KIND_VICTIM_STREAK )
        return "victim_streak";
    if ( kind == WE_AWARD_KIND_REVENGE )
        return "revenge";
    if ( kind == WE_AWARD_KIND_SPEC_TIME )
        return "spec_time";
    if ( kind == WE_AWARD_KIND_SUICIDE )
        return "suicide";
    if ( kind == WE_AWARD_KIND_FAST_DEATH )
        return "fast_death";
    if ( kind == WE_AWARD_KIND_KILL_THEN_DIE )
        return "kill_then_die";
    if ( kind == WE_AWARD_KIND_STILLNESS )
        return "stillness";
    if ( kind == WE_AWARD_KIND_MANUAL )
        return "manual";
    if ( kind == WE_AWARD_KIND_KILL_STREAK )
        return "kill_streak";
    if ( kind == WE_AWARD_KIND_FIRST_BLOOD )
        return "first_blood";
    if ( kind == WE_AWARD_KIND_ALIVE_TIME )
        return "alive_time";
    if ( kind == WE_AWARD_KIND_DMG_DEALT )
        return "dmg_dealt";
    if ( kind == WE_AWARD_KIND_DMG_TAKEN )
        return "dmg_taken";
    if ( kind == WE_AWARD_KIND_WEAPON_HIT )
        return "weapon_hit";
    if ( kind == WE_AWARD_KIND_WEAPON_KILL )
        return "weapon_kill";
    if ( kind == WE_AWARD_KIND_WEAPON_DEATH )
        return "weapon_death";
    if ( kind == WE_AWARD_KIND_SHOTS )
        return "shots";
    if ( kind == WE_AWARD_KIND_HITS )
        return "hits";
    if ( kind == WE_AWARD_KIND_KEY_PRESS )
        return "key_press";
    if ( kind == WE_AWARD_KIND_SPEED_KILL )
        return "speed_kill";
    if ( kind == WE_AWARD_KIND_FRAGS )
        return "frags";
    if ( kind == WE_AWARD_KIND_RANGE_KILL )
        return "range_kill";
    if ( kind == WE_AWARD_KIND_AIR_KILL )
        return "air_kill";
    if ( kind == WE_AWARD_KIND_MULTI_KILL )
        return "multi_kill";
    return "?";
}

String WE_Awards_FreqName( int freq )
{
    if ( freq == WE_AWARD_FREQ_EVERY )
        return "every";
    if ( freq == WE_AWARD_FREQ_MAP )
        return "map";
    if ( freq == WE_AWARD_FREQ_ROUND )
        return "round";
    if ( freq == WE_AWARD_FREQ_ONCE )
        return "once";
    return "?";
}

String WE_Awards_ItemLabel( int tag )
{
    Item @item = @G_GetItem( tag );
    if ( @item != null )
    {
        if ( item.shortName.len() > 0 )
            return item.shortName;
        if ( item.name.len() > 0 )
            return item.name;
    }
    return "" + tag;
}

String WE_Awards_KeyName( int tag )
{
    if ( tag == KEYICON_FORWARD )
        return "forward";
    if ( tag == KEYICON_BACKWARD )
        return "backward";
    if ( tag == KEYICON_LEFT )
        return "left";
    if ( tag == KEYICON_RIGHT )
        return "right";
    if ( tag == KEYICON_FIRE )
        return "fire";
    if ( tag == KEYICON_JUMP )
        return "jump";
    if ( tag == KEYICON_CROUCH )
        return "crouch";
    if ( tag == KEYICON_SPECIAL )
        return "special";
    return "" + tag;
}

int WE_Awards_FilterClass( int kind )
{
    if ( kind == WE_AWARD_KIND_DMG_DEALT || kind == WE_AWARD_KIND_DMG_TAKEN
         || kind == WE_AWARD_KIND_WEAPON_HIT || kind == WE_AWARD_KIND_WEAPON_KILL
         || kind == WE_AWARD_KIND_WEAPON_DEATH || kind == WE_AWARD_KIND_SPEED_KILL
         || kind == WE_AWARD_KIND_RANGE_KILL || kind == WE_AWARD_KIND_AIR_KILL )
        return WE_AWARD_FILTER_WEAPON;
    if ( kind == WE_AWARD_KIND_SHOTS || kind == WE_AWARD_KIND_HITS )
        return WE_AWARD_FILTER_AMMO;
    if ( kind == WE_AWARD_KIND_KEY_PRESS )
        return WE_AWARD_FILTER_KEY;
    return WE_AWARD_FILTER_NONE;
}

String WE_Awards_P2Label( int kind, int p2 )
{
    int filter = WE_Awards_FilterClass( kind );
    if ( filter == WE_AWARD_FILTER_NONE )
        return "" + p2;
    if ( p2 == 0 )
        return "any";
    if ( filter == WE_AWARD_FILTER_WEAPON || filter == WE_AWARD_FILTER_AMMO )
        return WE_Awards_ItemLabel( p2 );
    if ( filter == WE_AWARD_FILTER_KEY )
        return WE_Awards_KeyName( p2 );
    return "" + p2;
}

bool WE_Awards_FilterRequired( int kind )
{
    return ( kind == WE_AWARD_KIND_WEAPON_HIT || kind == WE_AWARD_KIND_WEAPON_KILL
             || kind == WE_AWARD_KIND_WEAPON_DEATH || kind == WE_AWARD_KIND_SHOTS
             || kind == WE_AWARD_KIND_HITS || kind == WE_AWARD_KIND_KEY_PRESS );
}

bool WE_Awards_ValidId( const String &in id )
{
    if ( id.len() == 0 )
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

bool WE_Awards_InPlaytime()
{
    return ( match.getState() == MATCH_STATE_PLAYTIME );
}

int WE_Awards_ResolveKey( const String &in name )
{
    if ( name.isNumerical() )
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

    // Common short names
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

// Resolve p2 filter. Returns false on invalid required/optional filter.
bool WE_Awards_ResolveP2( int kind, const String &in p2s, int &out p2 )
{
    p2 = 0;
    int filter = WE_Awards_FilterClass( kind );
    bool required = WE_Awards_FilterRequired( kind );

    if ( filter == WE_AWARD_FILTER_NONE )
    {
        if ( p2s.len() > 0 && p2s.isNumerical() )
            p2 = p2s.toInt();
        return true;
    }

    if ( p2s.len() == 0 || p2s == "0" )
    {
        if ( required )
            return false;
        p2 = 0;
        return true;
    }

    if ( filter == WE_AWARD_FILTER_WEAPON )
    {
        int tag = WE_Awards_ResolveWeapon( p2s );
        if ( tag < 0 )
            return false;
        if ( required && tag == 0 )
            return false;
        p2 = tag;
        return true;
    }
    if ( filter == WE_AWARD_FILTER_AMMO )
    {
        int tag = WE_Awards_ResolveAmmo( p2s );
        if ( tag < 0 )
            return false;
        p2 = tag;
        return true;
    }
    if ( filter == WE_AWARD_FILTER_KEY )
    {
        int tag = WE_Awards_ResolveKey( p2s );
        if ( tag < 0 )
            return false;
        p2 = tag;
        return true;
    }
    return false;
}

void WE_Awards_ClearCatalog()
{
    weAwardCount = 0;
    weAwardBucketPingCount = 0;
    weAwardBucketSpecCount = 0;
    weAwardBucketStillCount = 0;
    weAwardBucketAliveCount = 0;
    weAwardBucketKillCount = 0;
    weAwardBucketDmgCount = 0;
    weAwardBucketStatsCount = 0;
    weAwardBucketKeyCount = 0;
}

void WE_Awards_ClearFreqMasks()
{
    for ( int i = 0; i < maxClients; i++ )
    {
        weAwardMaskSteam[i] = "";
        weAwardMapMask[i] = 0;
        weAwardRoundMask[i] = 0;
    }
}

void WE_Awards_ClearRoundMasks()
{
    for ( int i = 0; i < maxClients; i++ )
        weAwardRoundMask[i] = 0;
}

int WE_Awards_FindMaskSlot( const String &in steamid )
{
    if ( steamid.len() == 0 )
        return -1;
    for ( int i = 0; i < maxClients; i++ )
    {
        if ( weAwardMaskSteam[i] == steamid )
            return i;
    }
    return -1;
}

int WE_Awards_AcquireMaskSlot( const String &in steamid )
{
    int slot = WE_Awards_FindMaskSlot( steamid );
    if ( slot >= 0 )
        return slot;
    for ( int i = 0; i < maxClients; i++ )
    {
        if ( weAwardMaskSteam[i].len() == 0 )
        {
            weAwardMaskSteam[i] = steamid;
            weAwardMapMask[i] = 0;
            weAwardRoundMask[i] = 0;
            return i;
        }
    }
    weAwardMaskSteam[0] = steamid;
    weAwardMapMask[0] = 0;
    weAwardRoundMask[0] = 0;
    return 0;
}

void WE_Awards_AddToBucketPing( int index )
{
    if ( weAwardBucketPingCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketPing[weAwardBucketPingCount] = index;
    weAwardBucketPingCount++;
}

void WE_Awards_AddToBucketSpec( int index )
{
    if ( weAwardBucketSpecCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketSpec[weAwardBucketSpecCount] = index;
    weAwardBucketSpecCount++;
}

void WE_Awards_AddToBucketStill( int index )
{
    if ( weAwardBucketStillCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketStill[weAwardBucketStillCount] = index;
    weAwardBucketStillCount++;
}

void WE_Awards_AddToBucketAlive( int index )
{
    if ( weAwardBucketAliveCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketAlive[weAwardBucketAliveCount] = index;
    weAwardBucketAliveCount++;
}

void WE_Awards_AddToBucketKill( int index )
{
    if ( weAwardBucketKillCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketKill[weAwardBucketKillCount] = index;
    weAwardBucketKillCount++;
}

void WE_Awards_AddToBucketDmg( int index )
{
    if ( weAwardBucketDmgCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketDmg[weAwardBucketDmgCount] = index;
    weAwardBucketDmgCount++;
}

void WE_Awards_AddToBucketStats( int index )
{
    if ( weAwardBucketStatsCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketStats[weAwardBucketStatsCount] = index;
    weAwardBucketStatsCount++;
}

void WE_Awards_AddToBucketKey( int index )
{
    if ( weAwardBucketKeyCount >= WE_MAX_AWARDS )
        return;
    weAwardBucketKey[weAwardBucketKeyCount] = index;
    weAwardBucketKeyCount++;
}

void WE_Awards_AddToBuckets( int kind, int index )
{
    if ( kind == WE_AWARD_KIND_PING_HIGH )
        WE_Awards_AddToBucketPing( index );
    else if ( kind == WE_AWARD_KIND_SPEC_TIME )
        WE_Awards_AddToBucketSpec( index );
    else if ( kind == WE_AWARD_KIND_STILLNESS )
        WE_Awards_AddToBucketStill( index );
    else if ( kind == WE_AWARD_KIND_ALIVE_TIME )
        WE_Awards_AddToBucketAlive( index );
    else if ( kind == WE_AWARD_KIND_DMG_DEALT
              || kind == WE_AWARD_KIND_DMG_TAKEN
              || kind == WE_AWARD_KIND_WEAPON_HIT )
        WE_Awards_AddToBucketDmg( index );
    else if ( kind == WE_AWARD_KIND_SHOTS || kind == WE_AWARD_KIND_HITS )
        WE_Awards_AddToBucketStats( index );
    else if ( kind == WE_AWARD_KIND_KEY_PRESS )
        WE_Awards_AddToBucketKey( index );
    else if ( kind == WE_AWARD_KIND_VICTIM_STREAK
              || kind == WE_AWARD_KIND_REVENGE
              || kind == WE_AWARD_KIND_SUICIDE
              || kind == WE_AWARD_KIND_FAST_DEATH
              || kind == WE_AWARD_KIND_KILL_THEN_DIE
              || kind == WE_AWARD_KIND_KILL_STREAK
              || kind == WE_AWARD_KIND_FIRST_BLOOD
              || kind == WE_AWARD_KIND_WEAPON_KILL
              || kind == WE_AWARD_KIND_WEAPON_DEATH
              || kind == WE_AWARD_KIND_SPEED_KILL
              || kind == WE_AWARD_KIND_FRAGS
              || kind == WE_AWARD_KIND_RANGE_KILL
              || kind == WE_AWARD_KIND_AIR_KILL
              || kind == WE_AWARD_KIND_MULTI_KILL )
        WE_Awards_AddToBucketKill( index );
}

bool WE_Awards_ParseField( const String &in line, uint pos, String &out field, uint &out nextPos )
{
    field = "";
    nextPos = pos;
    if ( pos > line.len() )
        return false;
    while ( pos < line.len() )
    {
        String ch = line.substr( pos, 1 );
        pos++;
        if ( ch == "|" )
        {
            nextPos = pos;
            return true;
        }
        field += ch;
    }
    nextPos = line.len() + 1;
    return true;
}

bool WE_Awards_ParseLine( const String &in line )
{
    if ( line.len() == 0 )
        return true;
    if ( line.substr( 0, 1 ) == "#" )
        return true;
    if ( weAwardCount >= WE_MAX_AWARDS )
        return false;

    uint pos = 0;
    String id;
    String enabled;
    String kindName;
    String field4;
    String field5;
    String field6;
    String field7;
    String field8;

    if ( !WE_Awards_ParseField( line, pos, id, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, enabled, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, kindName, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, field4, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, field5, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, field6, pos ) )
        return false;
    if ( !WE_Awards_ParseField( line, pos, field7, pos ) )
        return false;
    WE_Awards_ParseField( line, pos, field8, pos );

    id = WE_Trim( id );
    enabled = WE_Trim( enabled );
    kindName = WE_Trim( kindName );
    field4 = WE_Trim( field4 );
    field5 = WE_Trim( field5 );
    field6 = WE_Trim( field6 );
    field7 = WE_Trim( field7 );
    field8 = WE_Trim( field8 );

    if ( enabled != "1" )
        return true;
    if ( !WE_Awards_ValidId( id ) )
        return false;
    if ( WE_Awards_FindIndex( id ) >= 0 )
        return false;

    int kind = WE_Awards_KindFromName( kindName );
    if ( kind == WE_AWARD_KIND_NONE )
        return false;

    String p1s;
    String p2s;
    String title;
    String desc;
    int freq = WE_AWARD_FREQ_EVERY;

    if ( field4.len() == 0 || field4.isNumerical() )
    {
        p1s = field4;
        p2s = field5;
        title = field6;
        desc = field7;
    }
    else
    {
        freq = WE_Awards_FreqFromName( field4 );
        if ( freq < 0 )
            return false;
        p1s = field5;
        p2s = field6;
        title = field7;
        desc = field8;
    }

    int p1 = 0;
    if ( p1s.len() > 0 && p1s.isNumerical() )
        p1 = p1s.toInt();

    int p2 = 0;
    if ( !WE_Awards_ResolveP2( kind, p2s, p2 ) )
        return false;

    if ( title.len() == 0 )
        title = id;

    int index = weAwardCount;
    weAwardId[index] = id;
    weAwardTitle[index] = title;
    weAwardDesc[index] = desc;
    weAwardKind[index] = kind;
    weAwardFreq[index] = freq;
    weAwardP1[index] = p1;
    weAwardP2[index] = p2;
    weAwardCount++;

    WE_Awards_AddToBuckets( kind, index );
    return true;
}

void WE_Awards_Load()
{
    WE_Awards_ClearCatalog();

    String data = WE_StoreLoad( WE_AWARDS_PATH );

    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
        WE_Awards_ParseLine( line );
}

void WE_Awards_SeedIfMissing()
{
    if ( WE_StoreExists( WE_AWARDS_PATH ) )
        return;
    WE_StoreReplace( WE_AWARDS_PATH, "awards", WE_AWARDS_DEFAULT );
}

