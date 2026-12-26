// Native Warfork bot controls. Bots are count-driven fake clients: the engine
// chooses their identity/team and samples skill/personality when creating them.
// This module never invents per-bot state; it only exposes the settings the
// engine actually honours.

Cvar weBotsNumBots( "g_numbots", "0", 0 );
Cvar weBotsSkill( "sv_skilllevel", "1", 0 );
Cvar weBotsPersonality( "sv_botpersonality", "0", 0 );
Cvar weBotsDummy( "bot_dummy", "0", 0 );

const int WE_BOTS_SKILL_EASY = 0;
const int WE_BOTS_SKILL_MEDIUM = 1;
const int WE_BOTS_SKILL_HARD = 2;
const int WE_BOTS_SKILL_COUNT = 3;

const int WE_BOTS_PERSONALITY_COUNT = 13;
const int WE_BOTS_PERSONALITY_CHOICES = 14;

const int WE_BOTS_OK = 0;
const int WE_BOTS_FIXED = 1;
const int WE_BOTS_FULL = 2;
const int WE_BOTS_NONE = 3;

// sv_skilllevel is latched by the engine: the cvar keeps reporting the old
// value until the next map. Remember the selection so repeated clicks cycle
// from what the operator chose instead of the stale native value.
int weBotsPendingSkill = -1;
int weBotsPendingSkillNative = 0;
uint weBotsPendingSkillTime = 0;

bool WE_Bots_IsLiveClient( Client @client )
{
    if ( @client == null )
        return false;
    return client.state() >= CS_CONNECTING;
}

int WE_Bots_ClampCount( int count )
{
    if ( count < 0 )
        return 0;
    if ( count > maxClients )
        return maxClients;
    return count;
}

int WE_Bots_GametypeBotCount()
{
    return WE_Bots_ClampCount( int( gametype.numBots ) );
}

bool WE_Bots_GametypeControlled()
{
    return WE_Bots_GametypeBotCount() > 0;
}

int WE_Bots_CountClients( bool bots )
{
    int count = 0;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( !WE_Bots_IsLiveClient( client ) || client.isBot() != bots )
            continue;
        count++;
    }
    return count;
}

int WE_Bots_ActiveCount()
{
    return WE_Bots_CountClients( true );
}

int WE_Bots_Capacity()
{
    return maxClients - WE_Bots_CountClients( false );
}

int WE_Bots_RequestedCount()
{
    if ( WE_Bots_GametypeControlled() )
        return WE_Bots_GametypeBotCount();
    return WE_Bots_ClampCount( weBotsNumBots.integer );
}

int WE_Bots_AddOne()
{
    if ( WE_Bots_GametypeControlled() )
        return WE_BOTS_FIXED;

    int active = WE_Bots_ActiveCount();
    int requested = WE_Bots_RequestedCount();
    int base = requested > active ? requested : active;
    if ( base >= WE_Bots_Capacity() )
        return WE_BOTS_FULL;

    weBotsNumBots.set( base + 1 );
    return WE_BOTS_OK;
}

int WE_Bots_RemoveOne()
{
    if ( WE_Bots_GametypeControlled() )
        return WE_BOTS_FIXED;

    int requested = WE_Bots_RequestedCount();
    if ( requested <= 0 )
        return WE_BOTS_NONE;

    weBotsNumBots.set( requested - 1 );
    return WE_BOTS_OK;
}

// The engine has no supported "respawn bot" operation. Its native kick command
// drops fake clients; G_CheckNumBots then recreates enough bots to satisfy the
// current count on the next frame. This applies the current skill/personality
// and also works for gametypes that own their bot count.
int WE_Bots_RespawnAll()
{
    int[] slots;

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( !WE_Bots_IsLiveClient( client ) || !client.isBot() )
            continue;
        slots.insertLast( client.playerNum );
    }
    for ( uint i = 0; i < slots.length(); i++ )
        WE_ExecServer( "kick " + slots[i] + "\n" );

    return int( slots.length() );
}

int WE_Bots_ClampSkill( int skill )
{
    if ( skill < WE_BOTS_SKILL_EASY )
        return WE_BOTS_SKILL_EASY;
    if ( skill > WE_BOTS_SKILL_HARD )
        return WE_BOTS_SKILL_HARD;
    return skill;
}

int WE_Bots_Skill()
{
    int value = weBotsSkill.integer;
    if ( weBotsPendingSkill >= 0 )
    {
        // A level reset or any native change means the engine applied or
        // replaced our latched selection.
        if ( levelTime < weBotsPendingSkillTime || value != weBotsPendingSkillNative )
            weBotsPendingSkill = -1;
        else
            return weBotsPendingSkill;
    }
    return WE_Bots_ClampSkill( value );
}

bool WE_Bots_SkillPending()
{
    WE_Bots_Skill();
    return weBotsPendingSkill >= 0 && weBotsPendingSkill != weBotsSkill.integer;
}

bool WE_Bots_SetSkill( int skill )
{
    if ( skill < WE_BOTS_SKILL_EASY || skill > WE_BOTS_SKILL_HARD )
        return false;
    int before = weBotsSkill.integer;
    weBotsSkill.set( skill );
    weBotsPendingSkill = skill;
    weBotsPendingSkillNative = before;
    weBotsPendingSkillTime = levelTime;
    if ( before == skill || weBotsSkill.integer != before )
        weBotsPendingSkill = -1;
    return true;
}

String WE_Bots_SkillLabel( int skill )
{
    if ( skill == WE_BOTS_SKILL_EASY )
        return WE_T( WE_I18N_BOT_SKILL_EASY );
    if ( skill == WE_BOTS_SKILL_MEDIUM )
        return WE_T( WE_I18N_BOT_SKILL_MEDIUM );
    if ( skill == WE_BOTS_SKILL_HARD )
        return WE_T( WE_I18N_BOT_SKILL_HARD );
    return WE_T( WE_I18N_BOT_UNKNOWN );
}

// Choice 0 is random. Values 1..12 address engine personalities 1..12, while
// value 13 wraps to engine personality 0 (JoeB). This exposes all 13 named
// personalities without overloading the cvar value 0.
int WE_Bots_PersonalityValueAt( int choice )
{
    if ( choice <= 0 )
        return 0;
    if ( choice == 1 )
        return WE_BOTS_PERSONALITY_COUNT;
    return choice - 1;
}

String WE_Bots_PersonalityLabelAt( int choice )
{
    if ( choice == 0 ) return WE_T( WE_I18N_BOT_RANDOM );
    if ( choice == 1 ) return "JoeB";
    if ( choice == 2 ) return "Rock";
    if ( choice == 3 ) return "PGuy";
    if ( choice == 4 ) return "proBot";
    if ( choice == 5 ) return "Baas";
    if ( choice == 6 ) return "camB";
    if ( choice == 7 ) return "Ovot";
    if ( choice == 8 ) return "Bumm";
    if ( choice == 9 ) return "Gran";
    if ( choice == 10 ) return "Laaz";
    if ( choice == 11 ) return "Peacy";
    if ( choice == 12 ) return "m-sook";
    if ( choice == 13 ) return "boom";
    return WE_T( WE_I18N_BOT_UNKNOWN );
}

int WE_Bots_PersonalityChoice()
{
    int raw = weBotsPersonality.integer;
    if ( raw <= 0 )
        return 0;

    int effective = raw % WE_BOTS_PERSONALITY_COUNT;
    if ( effective == 0 )
        return 1;
    return effective + 1;
}

String WE_Bots_PersonalityLabel()
{
    return WE_Bots_PersonalityLabelAt( WE_Bots_PersonalityChoice() );
}

bool WE_Bots_SetPersonalityChoice( int choice )
{
    if ( choice < 0 || choice >= WE_BOTS_PERSONALITY_CHOICES )
        return false;
    weBotsPersonality.set( WE_Bots_PersonalityValueAt( choice ) );
    return true;
}

bool WE_Bots_Dummy()
{
    return weBotsDummy.integer != 0;
}

void WE_Bots_SetDummy( bool enabled )
{
    weBotsDummy.set( enabled ? 1 : 0 );
}
