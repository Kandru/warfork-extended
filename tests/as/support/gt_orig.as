// Stand-ins for a wrapped gametype's entry points. Generated wrappers call
// these names after WE dispatch; tests assert both that the wrapper called the
// original and what the WE layer did around it.

int weFakeOrigInit = 0;
int weFakeOrigSpawn = 0;
int weFakeOrigThink = 0;
int weFakeOrigShutdown = 0;
int weFakeOrigCommand = 0;
String weFakeOrigCommandName = "";
bool weFakeOrigCommandHandled = false;
bool weFakeOrigMatchFinishedResult = false;
int weFakeOrigMatchFinishedState = -1;
String weFakeOrigScoreboard = "orig-scoreboard";

void GT_InitGametype__orig() { weFakeOrigInit++; }
void GT_SpawnGametype__orig() { weFakeOrigSpawn++; }
bool GT_UpdateBotStatus__orig( Entity @ent ) { return false; }
Entity @GT_SelectSpawnPoint__orig( Entity @self ) { return null; }
String @GT_ScoreboardMessage__orig( uint maxlen )
{
    String msg = weFakeOrigScoreboard;
    return msg;
}
void GT_ScoreEvent__orig( Client @client, const String &score_event, const String &args ) {}
void GT_PlayerRespawn__orig( Entity @ent, int old_team, int new_team ) {}
void GT_ThinkRules__orig() { weFakeOrigThink++; }
bool GT_MatchStateFinished__orig( int incomingMatchState )
{
    weFakeOrigMatchFinishedState = incomingMatchState;
    return weFakeOrigMatchFinishedResult;
}
void GT_MatchStateStarted__orig() {}
void GT_Shutdown__orig() { weFakeOrigShutdown++; }
bool GT_Command__orig( Client @client, const String &cmdString, const String &argsString, int argc )
{
    weFakeOrigCommand++;
    weFakeOrigCommandName = cmdString;
    return weFakeOrigCommandHandled;
}
