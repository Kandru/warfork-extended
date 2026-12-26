// Minimal, deterministic Warfork engine used by executable AngelScript tests.
// Only script-visible behavior the framework consumes is modeled. Anything new
// a feature needs must be added here deliberately instead of silently no-oping.

const int maxClients = 32;
const int maxEntities = 512;
int numEntities = 0;

uint levelTime = 0;
uint frameTime = 0;
uint realTime = 0;
uint64 localTime = 1700000000;
int weFakeRandNext = 1;

int rand()
{
    weFakeRandNext++;
    return weFakeRandNext;
}

class Stats
{
    int score;
    int deaths;
    int frags;
    int suicides;
    int teamFrags;
    int awards;
    int totalDamageGiven;
    int totalDamageReceived;
    int totalTeamDamageGiven;
    int totalTeamDamageReceived;
    int healthTaken;
    int armorTaken;
    int[] shots;
    int[] hits;
    int[] hitsDirect;
    int[] hitsAir;
    int[] damage;

    Stats()
    {
        shots.resize( AMMO_TOTAL );
        hits.resize( AMMO_TOTAL );
        hitsDirect.resize( AMMO_TOTAL );
        hitsAir.resize( AMMO_TOTAL );
        damage.resize( AMMO_TOTAL );
    }

    void setScore( int value ) { score = value; }
    void addScore( int value ) { score += value; }
    void addRound() {}
    void clear() { score = 0; deaths = 0; frags = 0; }
    int accuracyShots( int ammo ) const { return inAmmo( ammo ) ? shots[ammo] : 0; }
    int accuracyHits( int ammo ) const { return inAmmo( ammo ) ? hits[ammo] : 0; }
    int accuracyHitsDirect( int ammo ) const { return inAmmo( ammo ) ? hitsDirect[ammo] : 0; }
    int accuracyHitsAir( int ammo ) const { return inAmmo( ammo ) ? hitsAir[ammo] : 0; }
    int accuracyDamage( int ammo ) const { return inAmmo( ammo ) ? damage[ammo] : 0; }
    bool inAmmo( int ammo ) const { return ammo >= 0 && ammo < AMMO_TOTAL; }
}

class Entity
{
    int entNum;
    int team;
    float health;
    Vec3 origin;
    Vec3 velocity;
    uint effects;
    int waterLevel;
    Client @client;
    Entity @groundEntity;
    bool ghost;
    int spawnQueueAdds;

    Entity()
    {
        team = TEAM_SPECTATOR;
        health = 100;
    }

    bool isGhosting() const { return ghost; }
    void spawnqueueAdd() { spawnQueueAdds++; }
}

class Client
{
    int playerNum;
    String name;
    String clanName;
    String steamId;
    int ping;
    int team;
    bool isOperator;
    bool bot;
    bool connecting;
    int connState;
    int weapon;
    int pendingWeapon;
    uint pressedKeys;
    Stats stats;
    Entity @ent;
    int[] inventory;
    String[] userInfoKeys;
    String[] userInfoValues;
    int awardsGranted;
    int respawnCount;
    bool lastRespawnGhost;

    Client()
    {
        inventory.resize( 128 );
        connState = CS_CONNECTED;
        team = TEAM_SPECTATOR;
        weapon = WEAP_NONE;
        stats = Stats();
    }

    int get_playerNum() const { return playerNum; }
    bool isReady() const { return connState >= CS_CONNECTED; }
    bool isBot() const { return bot; }
    int state() const { return connState; }
    Entity @getEnt() const { return ent; }
    int inventoryCount( int tag ) const
    {
        if ( tag < 0 || tag >= int( inventory.length() ) ) return 0;
        return inventory[tag];
    }
    void inventorySetCount( int tag, int count )
    {
        if ( tag >= 0 && tag < int( inventory.length() ) ) inventory[tag] = count;
    }
    void inventoryGiveItem( int tag, int count ) { inventorySetCount( tag, inventoryCount( tag ) + count ); }
    void inventoryGiveItem( int tag ) { inventoryGiveItem( tag, 1 ); }
    void inventoryClear() { inventory.resize( 0 ); inventory.resize( 128 ); }
    bool canSelectWeapon( int tag ) const { return inventoryCount( tag ) > 0; }
    void selectWeapon( int tag ) { weapon = tag; }
    void addAward( const String &in id ) { awardsGranted++; }
    void execGameCommand( const String &in command ) { WE_Fake_RecordCommand( command ); }
    void printMessage( const String &in message ) { WE_Fake_RecordMessage( playerNum, message ); }
    void respawn( bool ghost )
    {
        respawnCount++;
        lastRespawnGhost = ghost;
        if ( @ent != null ) ent.ghost = ghost;
    }
    String getUserInfoKey( const String &in key ) const
    {
        for ( uint i = 0; i < userInfoKeys.length(); i++ )
            if ( userInfoKeys[i] == key )
                return userInfoValues[i];
        return "";
    }
}

class Item
{
    int tag;
    uint type;
    String name;
    String shortName;
    String classname;
    int ammoTag;
    int weakAmmoTag;
    int inventoryMax;
    int flags;
    int quantity;
}

class Team
{
    int teamNum;
    String name;
    String defaultName;
    Stats stats;
    array<Entity @> members;

    int team() const { return teamNum; }
    Entity @ent( int index )
    {
        if ( index < 0 || index >= int( members.length() ) ) return null;
        return members[index];
    }
}

class Match
{
    int state;
    String mapName;

    Match()
    {
        state = MATCH_STATE_WARMUP;
    }
    void launchState( int nextState ) { state = nextState; }
    int getState() const { return state; }
    String get_name() const { return mapName; }
}

class GametypeDesc
{
    bool isTeamBased;
    bool isRace;
    bool isTutorial;
    bool inverseScore;
    String name;
    String title;
    uint numBots;
}

GametypeDesc gametype;
Match match;

// ---- Virtual filesystem ----------------------------------------------------
// Files survive server restarts; tests inspect bytes exactly as the engine saw
// them. Failure injection models a full disk / denied write without relying on
// host filesystem permissions.

String[] weFakeFilePaths;
String[] weFakeFileData;
String[] weFakeFailWritePrefixes;

int WE_Fake_FSFind( const String &in path )
{
    for ( uint i = 0; i < weFakeFilePaths.length(); i++ )
        if ( weFakeFilePaths[i] == path )
            return int( i );
    return -1;
}

void WE_Fake_FSSeed( const String &in path, const String &in data )
{
    int idx = WE_Fake_FSFind( path );
    if ( idx < 0 )
    {
        weFakeFilePaths.insertLast( path );
        weFakeFileData.insertLast( data );
    }
    else
    {
        weFakeFileData[idx] = data;
    }
}

String WE_Fake_FSGet( const String &in path )
{
    int idx = WE_Fake_FSFind( path );
    return idx < 0 ? "" : weFakeFileData[idx];
}

bool WE_Fake_FSExists( const String &in path )
{
    return WE_Fake_FSFind( path ) >= 0;
}

void WE_Fake_FSFailWritesFor( const String &in prefix )
{
    weFakeFailWritePrefixes.insertLast( prefix );
}

void WE_Fake_FSClearFailures()
{
    weFakeFailWritePrefixes.resize( 0 );
}

bool WE_Fake_FSShouldFail( const String &in path )
{
    for ( uint i = 0; i < weFakeFailWritePrefixes.length(); i++ )
        if ( path.substr( 0, weFakeFailWritePrefixes[i].len() ) == weFakeFailWritePrefixes[i] )
            return true;
    return false;
}

bool G_WriteFile( const String &in path, const String &in data )
{
    if ( WE_Fake_FSShouldFail( path ) ) return false;
    WE_Fake_FSSeed( path, data );
    return true;
}

bool G_AppendToFile( const String &in path, const String &in data )
{
    if ( WE_Fake_FSShouldFail( path ) ) return false;
    WE_Fake_FSSeed( path, WE_Fake_FSGet( path ) + data );
    return true;
}

const String @G_LoadFile( const String &in path )
{
    int idx = WE_Fake_FSFind( path );
    if ( idx < 0 ) return null;
    return weFakeFileData[idx];
}

int G_FileLength( const String &in path )
{
    int idx = WE_Fake_FSFind( path );
    return idx < 0 ? -1 : int( weFakeFileData[idx].len() );
}

bool ML_FilenameExists( const String &in name )
{
    return WE_Fake_MapExists( name );
}

// ---- Observable engine side effects ---------------------------------------

String[] weFakePrint;
String[] weFakeCommands;
String[] weFakeMessages;
String[] weFakeDeliveries;
String[] weFakeRegisteredCommands;

int WE_Fake_LastCommandCount() { return int( weFakeCommands.length() ); }
String WE_Fake_LastCommand() { return weFakeCommands.length() == 0 ? "" : weFakeCommands[weFakeCommands.length() - 1]; }
String WE_Fake_Printed() { return joinLines( weFakePrint ); }
String WE_Fake_Messages() { return joinLines( weFakeMessages ); }
bool WE_Fake_RegisteredCommand( const String &in name )
{
    for ( uint i = 0; i < weFakeRegisteredCommands.length(); i++ )
        if ( weFakeRegisteredCommands[i] == name ) return true;
    return false;
}

String joinLines( array<String> @lines )
{
    String result = "";
    for ( uint i = 0; i < lines.length(); i++ )
        result += lines[i];
    return result;
}

void WE_Fake_RecordCommand( const String &in command )
{
    weFakeCommands.insertLast( command );
}
void WE_Fake_RecordMessage( int clientNum, const String &in message )
{
    weFakeMessages.insertLast( "[" + clientNum + "] " + message );
    weFakeDeliveries.insertLast( "[" + clientNum + "] " + message );
}
String WE_Fake_DeliveriesFor( int clientNum )
{
    String prefix = "[" + clientNum + "] ";
    String result = "";
    for ( uint i = 0; i < weFakeDeliveries.length(); i++ )
    {
        String line = weFakeDeliveries[i];
        if ( line.len() < prefix.len()
            || line.substr( 0, prefix.len() ) != prefix )
            continue;
        result += line.substr( prefix.len() ) + "\n";
    }
    return result;
}
void G_Print( const String &in message ) { weFakePrint.insertLast( message ); }
void G_PrintMsg( Entity @ent, const String &in message )
{
    weFakeMessages.insertLast( message );
    if ( @ent != null && @ent.client != null )
        weFakeDeliveries.insertLast( "[" + ent.client.playerNum + "] " + message );
}
void G_CmdExecute( const String &in command ) { WE_Fake_RecordCommand( command ); }
void G_RegisterCommand( const String &in command ) { weFakeRegisteredCommands.insertLast( command ); }

// ---- World -----------------------------------------------------------------

array<Client @> weFakeClients;
array<Entity @> weFakeEntities;
array<Item @> weFakeItemsByTag;
array<Team @> weFakeTeams;
String[] weFakeInstalledMaps;

void WE_Fake_WorldInit()
{
    weFakeClients.resize( maxClients );
    weFakeEntities.resize( maxEntities );
    weFakeItemsByTag.resize( 256 );
    weFakeTeams.resize( GS_MAX_TEAMS );
    for ( int t = 0; t < GS_MAX_TEAMS; t++ )
    {
        @weFakeTeams[t] = Team();
        weFakeTeams[t].teamNum = t;
        weFakeTeams[t].name = "team" + t;
        weFakeTeams[t].defaultName = "default" + t;
    }
    weFakeTeams[TEAM_ALPHA].name = "Alpha";
    weFakeTeams[TEAM_ALPHA].defaultName = "Alpha";
    weFakeTeams[TEAM_BETA].name = "Beta";
    weFakeTeams[TEAM_BETA].defaultName = "Beta";
    weFakeTeams[TEAM_PLAYERS].name = "Players";
    weFakeTeams[TEAM_PLAYERS].defaultName = "Players";
    weFakeTeams[TEAM_SPECTATOR].name = "Spectators";
    weFakeTeams[TEAM_SPECTATOR].defaultName = "Spectators";
}

Client @G_GetClient( int clientNum )
{
    if ( clientNum < 0 || clientNum >= int( weFakeClients.length() ) ) return null;
    return weFakeClients[clientNum];
}

Entity @G_GetEntity( int entNum )
{
    if ( entNum < 0 || entNum >= int( weFakeEntities.length() ) ) return null;
    return weFakeEntities[entNum];
}

Item @G_GetItem( int tag )
{
    if ( tag < 0 || tag >= int( weFakeItemsByTag.length() ) ) return null;
    return weFakeItemsByTag[tag];
}

Team @G_GetTeam( int team )
{
    if ( team < 0 || team >= int( weFakeTeams.length() ) ) return null;
    return weFakeTeams[team];
}

// ---- Test-facing fixture builders -----------------------------------------

Client @WE_Fake_AddClient( int playerNum, const String &in name, const String &in steamId, int team )
{
    Client @client = Client();
    client.playerNum = playerNum;
    client.name = name;
    client.steamId = steamId;
    client.team = team;
    client.connState = CS_SPAWNED;
    if ( steamId.len() > 0 )
    {
        client.userInfoKeys.insertLast( "steam_id" );
        client.userInfoValues.insertLast( steamId );
    }
    Entity @ent = Entity();
    ent.entNum = playerNum + 1;
    ent.team = team;
    @ent.client = client;
    @client.ent = ent;
    @weFakeClients[playerNum] = client;
    @weFakeEntities[ent.entNum] = ent;
    if ( ent.entNum >= numEntities ) numEntities = ent.entNum + 1;
    if ( team >= 0 && team < int( weFakeTeams.length() ) )
    {
        weFakeTeams[team].members.insertLast( ent );
    }
    return client;
}

Item @WE_Fake_AddItem( int tag, const String &in classname, const String &in name, uint type )
{
    Item @item = Item();
    item.tag = tag;
    item.classname = classname;
    item.name = name;
    item.shortName = name;
    item.type = type;
    @weFakeItemsByTag[tag] = item;
    return item;
}

void WE_Fake_AddMap( const String &in name ) { weFakeInstalledMaps.insertLast( name ); }
bool WE_Fake_MapExists( const String &in name )
{
    for ( uint i = 0; i < weFakeInstalledMaps.length(); i++ )
        if ( weFakeInstalledMaps[i] == name ) return true;
    return false;
}

void WE_Fake_Advance( uint ms )
{
    levelTime += ms;
    realTime += ms;
    frameTime = ms;
}

void WE_Fake_SetUnix( uint unixSec )
{
    localTime = uint64( unixSec );
}

class WE_FakeBootstrap
{
    WE_FakeBootstrap()
    {
        WE_Fake_WorldInit();
    }
}

WE_FakeBootstrap weFakeBootstrap;
