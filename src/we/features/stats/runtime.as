// Statistics capture: one live session per competitively played map. Events
// cover instant facts (kills, damage); monotonic engine counters are sampled
// for score/accuracy/pickup totals. A session becomes eligible once at least
// we_stats_min_players distinct humans are playing; from then on it records
// until the map ends. Bots are never participants.

int weStatsSessionSeq = 0;

bool WE_Stats_FeatureEnabled()
{
    return ( we_feature_stats.integer == 1 );
}

int WE_Stats_MinPlayers()
{
    int minimum = we_stats_min_players.integer;
    if ( minimum < 1 )
        minimum = 1;
    return minimum;
}

bool WE_Stats_IncludeBots()
{
    return ( we_stats_include_bots.integer == 1 );
}

bool WE_Stats_IsHuman( Client @client )
{
    if ( @client == null || client.isBot() )
        return false;
    String steamid = WE_SteamId( client );
    return WE_ValidSteamId( steamid );
}

bool WE_Stats_ClientPlaying( Client @client )
{
    if ( !WE_Stats_IsHuman( client ) )
        return false;
    if ( client.state() < CS_SPAWNED )
        return false;
    Entity @ent = @client.getEnt();
    if ( @ent == null || ent.team == TEAM_SPECTATOR )
        return false;
    return true;
}

// Distinct playing humans; bots and SteamID-less clients cannot satisfy the
// minimum, so a single human with bots cannot create a ranked session.
int WE_Stats_ActiveHumans()
{
    String[] seen;
    int count = 0;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( !WE_Stats_ClientPlaying( client ) )
            continue;
        String steamid = WE_SteamId( client );
        bool duplicate = false;
        for ( uint s = 0; s < seen.length(); s++ )
        {
            if ( seen[s] == steamid )
            {
                duplicate = true;
                break;
            }
        }
        if ( duplicate )
            continue;
        seen.insertLast( steamid );
        count++;
    }
    return count;
}

bool WE_Stats_EventsAllowed()
{
    if ( !WE_Stats_FeatureEnabled() || @weStatsSession == null )
        return false;
    if ( !weStatsSession.active || !weStatsSession.eligible )
        return false;
    if ( match.getState() != MATCH_STATE_PLAYTIME )
        return false;
    return !gametype.isTutorial;
}

WE_StatsParticipant@ WE_Stats_FindParticipant( WE_StatsSession @session, const String &in steamid )
{
    if ( @session == null || steamid.len() == 0 )
        return null;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p != null && p.steamid == steamid )
            return p;
    }
    return null;
}

WE_StatsParticipant@ WE_Stats_FindParticipantByNum( WE_StatsSession @session, int playerNum )
{
    if ( @session == null || playerNum < 0 )
        return null;
    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p != null && p.playerNum == playerNum )
            return p;
    }
    return null;
}

void WE_Stats_InitBaselines( WE_StatsParticipant @p, Client @client )
{
    if ( @p == null || @client == null )
        return;
    p.lastScore = client.stats.score;
    p.lastHealthTaken = client.stats.healthTaken;
    p.lastArmorTaken = client.stats.armorTaken;
    p.lastAwards = client.stats.awards;
    for ( int ammo = 0; ammo < AMMO_TOTAL; ammo++ )
    {
        int base = ammo * WE_STATS_AMMO_STAT_COUNT;
        p.lastAmmo[base + WE_STATS_AMMO_SHOTS] = client.stats.accuracyShots( ammo );
        p.lastAmmo[base + WE_STATS_AMMO_HITS] = client.stats.accuracyHits( ammo );
        p.lastAmmo[base + WE_STATS_AMMO_DIRECT] = client.stats.accuracyHitsDirect( ammo );
        p.lastAmmo[base + WE_STATS_AMMO_AIR] = client.stats.accuracyHitsAir( ammo );
        p.lastAmmo[base + WE_STATS_AMMO_DAMAGE] = client.stats.accuracyDamage( ammo );
    }
    p.syncReady = true;
}

WE_StatsParticipant@ WE_Stats_EnsureParticipant( Client @client )
{
    if ( !WE_Stats_FeatureEnabled() || @weStatsSession == null || !weStatsSession.active )
        return null;
    if ( !weStatsSession.eligible || @client == null || client.isBot() )
        return null;
    if ( client.state() < CS_SPAWNED )
        return null;
    Entity @ent = @client.getEnt();
    if ( @ent == null || ent.team == TEAM_SPECTATOR )
        return null;
    String steamid = WE_SteamId( client );
    if ( !WE_ValidSteamId( steamid ) )
        return null;

    WE_StatsParticipant@ p = WE_Stats_FindParticipant( weStatsSession, steamid );
    if ( @p == null )
    {
        @p = WE_StatsParticipant();
        p.steamid = steamid;
        p.name = WE_SanitizeField( WE_StripColors( client.name ) );
        p.playerNum = client.playerNum;
        p.team = ent.team;
        p.connected = true;
        p.playing = true;
        p.counters[WE_STATS_SPAWNS] = 1;
        WE_Stats_InitBaselines( p, client );
        weStatsSession.participants.insertLast( @p );
        return p;
    }

    bool reconnect = !p.connected || p.playerNum != client.playerNum;
    p.connected = true;
    p.playerNum = client.playerNum;
    p.name = WE_SanitizeField( WE_StripColors( client.name ) );
    if ( ent.team != TEAM_SPECTATOR )
        p.team = ent.team;
    p.playing = ( client.state() >= CS_SPAWNED && ent.team != TEAM_SPECTATOR );
    if ( reconnect )
        WE_Stats_InitBaselines( p, client );
    return p;
}

void WE_Stats_SyncClient( WE_StatsParticipant @p, Client @client )
{
    if ( @p == null || @client == null )
        return;
    if ( !p.syncReady )
    {
        WE_Stats_InitBaselines( p, client );
        return;
    }

    // Engine score can legitimately decrease (for example team-damage
    // penalties), so preserve its signed delta rather than clamping at zero.
    int value = client.stats.score;
    p.counters[WE_STATS_SCORE] += value - p.lastScore;
    p.lastScore = value;

    value = client.stats.healthTaken;
    if ( value >= p.lastHealthTaken )
        p.counters[WE_STATS_HEALTH_TAKEN] += value - p.lastHealthTaken;
    p.lastHealthTaken = value;

    value = client.stats.armorTaken;
    if ( value >= p.lastArmorTaken )
        p.counters[WE_STATS_ARMOR_TAKEN] += value - p.lastArmorTaken;
    p.lastArmorTaken = value;

    value = client.stats.awards;
    if ( value >= p.lastAwards )
        p.counters[WE_STATS_AWARDS] += value - p.lastAwards;
    p.lastAwards = value;

    for ( int ammo = 1; ammo < AMMO_TOTAL; ammo++ )
    {
        int base = ammo * WE_STATS_AMMO_STAT_COUNT;
        int current = client.stats.accuracyShots( ammo );
        int previous = p.lastAmmo[base + WE_STATS_AMMO_SHOTS];
        if ( current > previous )
        {
            int delta = current - previous;
            int idx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_SHOTS );
            if ( idx >= 0 )
                p.counters[idx] += delta;
            p.counters[WE_STATS_SHOTS] += delta;
        }
        p.lastAmmo[base + WE_STATS_AMMO_SHOTS] = current;

        current = client.stats.accuracyHits( ammo );
        previous = p.lastAmmo[base + WE_STATS_AMMO_HITS];
        if ( current > previous )
        {
            int delta = current - previous;
            int idx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_HITS );
            if ( idx >= 0 )
                p.counters[idx] += delta;
            p.counters[WE_STATS_HITS] += delta;
        }
        p.lastAmmo[base + WE_STATS_AMMO_HITS] = current;

        current = client.stats.accuracyHitsDirect( ammo );
        previous = p.lastAmmo[base + WE_STATS_AMMO_DIRECT];
        if ( current > previous )
        {
            int delta = current - previous;
            int idx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_DIRECT );
            if ( idx >= 0 )
                p.counters[idx] += delta;
            p.counters[WE_STATS_DIRECT_HITS] += delta;
        }
        p.lastAmmo[base + WE_STATS_AMMO_DIRECT] = current;

        current = client.stats.accuracyHitsAir( ammo );
        previous = p.lastAmmo[base + WE_STATS_AMMO_AIR];
        if ( current > previous )
        {
            int delta = current - previous;
            int idx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_AIR );
            if ( idx >= 0 )
                p.counters[idx] += delta;
            p.counters[WE_STATS_AIR_HITS] += delta;
        }
        p.lastAmmo[base + WE_STATS_AMMO_AIR] = current;

        current = client.stats.accuracyDamage( ammo );
        previous = p.lastAmmo[base + WE_STATS_AMMO_DAMAGE];
        if ( current > previous )
        {
            int delta = current - previous;
            int idx = WE_Stats_AmmoCounter( ammo, WE_STATS_AMMO_DAMAGE );
            if ( idx >= 0 )
                p.counters[idx] += delta;
            p.counters[WE_STATS_ACCURACY_DAMAGE] += delta;
        }
        p.lastAmmo[base + WE_STATS_AMMO_DAMAGE] = current;
    }
}

void WE_Stats_StartSession()
{
    if ( !WE_Stats_FeatureEnabled()
         || ( weStatsSession != null && weStatsSession.active ) )
        return;
    String mode = WE_Stats_ModeKey();
    if ( mode.len() == 0 )
        return;

    weStatsSessionSeq++;
    uint stamp = WE_UnixSeconds();
    WE_StatsSession@ session = WE_StatsSession();
    session.active = true;
    session.eligible = false;
    session.completed = false;
    session.teamBased = gametype.isTeamBased;
    session.race = gametype.isRace;
    session.inverseScore = gametype.inverseScore;
    session.id = WE_SanitizeKey( "s" + stamp + "_" + uint( levelTime ) + "_"
        + uint( rand() ) + "_" + weStatsSessionSeq );
    session.mode = mode;
    session.period = WE_Stats_CurrentPeriod();
    session.map = WE_Stats_MapName();
    session.startUnix = stamp;
    session.startLevelTime = levelTime;
    session.lastThink = levelTime;
    session.nextSync = levelTime;
    @weStatsSession = @session;
}

void WE_Stats_FinalizeSession( bool completed )
{
    if ( @weStatsSession == null )
        return;
    WE_StatsSession@ session = weStatsSession;
    if ( !session.active )
    {
        @weStatsSession = null;
        return;
    }
    session.completed = completed;
    if ( session.eligible )
    {
        // Last sample catches score/accuracy changes since the previous poll.
        for ( uint i = 0; i < session.participants.length(); i++ )
        {
            WE_StatsParticipant@ p = session.participants[i];
            if ( @p == null || !p.connected )
                continue;
            Client @client = @G_GetClient( p.playerNum );
            if ( @client != null && WE_SteamId( client ) == p.steamid )
                WE_Stats_SyncClient( p, client );
        }
        WE_Stats_CommitSession( session );
    }
    @weStatsSession = null;
}

void WE_Stats_TickSession( WE_StatsSession @session )
{
    if ( @session == null || !session.active )
        return;

    if ( !session.eligible )
    {
        if ( WE_Stats_ActiveHumans() < WE_Stats_MinPlayers() )
            return;
        session.eligible = true;
        session.lastThink = levelTime;
    }

    uint now = levelTime;
    bool timeReset = ( now < session.lastThink );
    int deltaMs = 0;
    if ( !timeReset && now - session.lastThink <= 2000 )
        deltaMs = int( now - session.lastThink );
    session.lastThink = now;

    // Ensure all actively playing humans have a participant row before ticking.
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( WE_Stats_ClientPlaying( client ) )
            WE_Stats_EnsureParticipant( client );
    }

    for ( uint i = 0; i < session.participants.length(); i++ )
    {
        WE_StatsParticipant@ p = session.participants[i];
        if ( @p == null || !p.connected )
            continue;
        Client @client = @G_GetClient( p.playerNum );
        if ( @client == null || WE_SteamId( client ) != p.steamid )
        {
            p.connected = false;
            p.playing = false;
            continue;
        }
        Entity @ent = @client.getEnt();
        bool playing = ( client.state() >= CS_SPAWNED && @ent != null
                         && ent.team != TEAM_SPECTATOR );
        p.playing = playing;
        if ( @ent != null && ent.team != TEAM_SPECTATOR )
            p.team = ent.team;
        p.name = WE_SanitizeField( WE_StripColors( client.name ) );
        if ( deltaMs <= 0 || !playing )
            continue;

        p.playMs += deltaMs;
        if ( p.playMs >= 1000 )
        {
            int whole = p.playMs / 1000;
            p.counters[WE_STATS_PLAYTIME] += whole;
            p.playMs -= whole * 1000;
        }
        if ( @ent != null && ent.health > 0 )
        {
            p.aliveMs += deltaMs;
            if ( p.aliveMs >= 1000 )
            {
                int wholeAlive = p.aliveMs / 1000;
                p.counters[WE_STATS_ALIVE] += wholeAlive;
                p.aliveMs -= wholeAlive * 1000;
            }
        }
    }

    if ( timeReset )
        session.nextSync = now;
    if ( now >= session.nextSync )
    {
        session.nextSync = now + 250;
        for ( uint i = 0; i < session.participants.length(); i++ )
        {
            WE_StatsParticipant@ p = session.participants[i];
            if ( @p == null || !p.connected )
                continue;
            Client @client = @G_GetClient( p.playerNum );
            if ( @client != null && WE_SteamId( client ) == p.steamid )
                WE_Stats_SyncClient( p, client );
        }
    }
}

void WE_Stats_OnKill( Client @client, const String &args )
{
    Entity @victim = @G_GetEntity( args.getToken( 0 ).toInt() );
    if ( @victim == null || @victim.client == null )
        return;
    Client @victimClient = @victim.client;
    bool victimBot = victimClient.isBot();
    bool victimHuman = WE_Stats_IsHuman( victimClient );

    Client @attackerClient = @client;
    Entity @attacker = null;
    if ( @attackerClient != null )
        @attacker = @attackerClient.getEnt();
    bool attackerBot = ( @attackerClient != null && attackerClient.isBot() );
    bool attackerHuman = ( WE_Stats_IsHuman( attackerClient ) );

    if ( victimBot )
    {
        if ( !WE_Stats_IncludeBots() || !attackerHuman || @attacker == null )
            return;
        WE_StatsParticipant@ attackerP = WE_Stats_EnsureParticipant( attackerClient );
        if ( @attackerP == null )
            return;
        if ( attacker.team == victim.team && attacker.team != TEAM_SPECTATOR )
            attackerP.counters[WE_STATS_TEAM_KILLS] += 1;
        else
            attackerP.counters[WE_STATS_KILLS] += 1;
        return;
    }
    if ( !victimHuman )
        return;

    WE_StatsParticipant@ victimP = WE_Stats_EnsureParticipant( victimClient );
    if ( @victimP == null )
        return;

    if ( attackerBot )
    {
        if ( !WE_Stats_IncludeBots() )
            return;
        victimP.counters[WE_STATS_DEATHS] += 1;
        if ( @attacker != null && attacker.team == victim.team
             && attacker.team != TEAM_SPECTATOR )
            victimP.counters[WE_STATS_TEAM_DEATHS] += 1;
        return;
    }
    if ( @attackerClient == null || @attacker == null || !attackerHuman )
    {
        victimP.counters[WE_STATS_DEATHS] += 1;
        victimP.counters[WE_STATS_WORLD_DEATHS] += 1;
        return;
    }

    WE_StatsParticipant@ attackerP = WE_Stats_EnsureParticipant( attackerClient );
    if ( @attackerP == null )
    {
        // The victim's death is still a real fact even if the attacker cannot
        // receive credit (for example, a stale or non-playing attacker).
        victimP.counters[WE_STATS_DEATHS] += 1;
        return;
    }
    if ( @attacker == @victim || @attackerClient == @victimClient )
    {
        victimP.counters[WE_STATS_DEATHS] += 1;
        victimP.counters[WE_STATS_SUICIDES] += 1;
    }
    else if ( attacker.team == victim.team && attacker.team != TEAM_SPECTATOR )
    {
        victimP.counters[WE_STATS_DEATHS] += 1;
        victimP.counters[WE_STATS_TEAM_DEATHS] += 1;
        attackerP.counters[WE_STATS_TEAM_KILLS] += 1;
    }
    else
    {
        victimP.counters[WE_STATS_DEATHS] += 1;
        attackerP.counters[WE_STATS_KILLS] += 1;
    }
}

void WE_Stats_AddDamage( WE_StatsParticipant @p, int counter, float amount )
{
    if ( @p == null )
        return;
    float fraction = 0.0f;
    if ( counter == WE_STATS_DAMAGE_DEALT )
        fraction = p.fracDealt;
    else if ( counter == WE_STATS_DAMAGE_TAKEN )
        fraction = p.fracTaken;
    else if ( counter == WE_STATS_TEAM_DAMAGE_DEALT )
        fraction = p.fracTeamDealt;
    else if ( counter == WE_STATS_TEAM_DAMAGE_TAKEN )
        fraction = p.fracTeamTaken;
    else if ( counter == WE_STATS_SELF_DAMAGE )
        fraction = p.fracSelf;
    else
        return;

    fraction += amount;
    int whole = int( fraction );
    if ( whole > 0 )
        p.counters[counter] += whole;
    fraction -= float( whole );

    if ( counter == WE_STATS_DAMAGE_DEALT )
        p.fracDealt = fraction;
    else if ( counter == WE_STATS_DAMAGE_TAKEN )
        p.fracTaken = fraction;
    else if ( counter == WE_STATS_TEAM_DAMAGE_DEALT )
        p.fracTeamDealt = fraction;
    else if ( counter == WE_STATS_TEAM_DAMAGE_TAKEN )
        p.fracTeamTaken = fraction;
    else
        p.fracSelf = fraction;
}

void WE_Stats_OnDamage( Client @client, const String &args )
{
    Entity @victim = @G_GetEntity( args.getToken( 0 ).toInt() );
    if ( @victim == null || @victim.client == null )
        return;
    float rawDamage = args.getToken( 1 ).toFloat();
    if ( rawDamage <= 0.0f || rawDamage > 100000.0f )
        return;

    Client @victimClient = @victim.client;
    bool victimBot = victimClient.isBot();
    bool victimHuman = WE_Stats_IsHuman( victimClient );
    if ( !victimBot && !victimHuman )
        return;

    Client @attackerClient = @client;
    Entity @attacker = null;
    if ( @attackerClient != null )
        @attacker = @attackerClient.getEnt();
    bool attackerBot = ( @attackerClient != null && attackerClient.isBot() );
    bool attackerHuman = WE_Stats_IsHuman( attackerClient );

    if ( @attackerClient == null || @attacker == null )
    {
        if ( victimHuman )
        {
            WE_StatsParticipant@ victimP = WE_Stats_EnsureParticipant( victimClient );
            if ( @victimP != null )
                WE_Stats_AddDamage( victimP, WE_STATS_DAMAGE_TAKEN, rawDamage );
        }
        return;
    }

    if ( attackerBot && !WE_Stats_IncludeBots() )
        return;
    if ( victimBot && !WE_Stats_IncludeBots() )
        return;

    if ( attackerHuman )
    {
        WE_StatsParticipant@ attackerP = WE_Stats_EnsureParticipant( attackerClient );
        if ( @attackerP == null )
        {
            if ( victimHuman )
            {
                WE_StatsParticipant@ victimOnly = WE_Stats_EnsureParticipant( victimClient );
                if ( @victimOnly != null )
                    WE_Stats_AddDamage( victimOnly, WE_STATS_DAMAGE_TAKEN, rawDamage );
            }
            return;
        }

        if ( victimHuman )
        {
            WE_StatsParticipant@ victimP = WE_Stats_EnsureParticipant( victimClient );
            if ( @victimP == null )
                return;
            if ( @attacker == @victim || @attackerClient == @victimClient )
            {
                WE_Stats_AddDamage( victimP, WE_STATS_SELF_DAMAGE, rawDamage );
            }
            else if ( attacker.team == victim.team && attacker.team != TEAM_SPECTATOR )
            {
                WE_Stats_AddDamage( attackerP, WE_STATS_TEAM_DAMAGE_DEALT, rawDamage );
                WE_Stats_AddDamage( victimP, WE_STATS_TEAM_DAMAGE_TAKEN, rawDamage );
            }
            else
            {
                WE_Stats_AddDamage( attackerP, WE_STATS_DAMAGE_DEALT, rawDamage );
                WE_Stats_AddDamage( victimP, WE_STATS_DAMAGE_TAKEN, rawDamage );
            }
        }
        else
        {
            if ( attacker.team == victim.team && attacker.team != TEAM_SPECTATOR )
                WE_Stats_AddDamage( attackerP, WE_STATS_TEAM_DAMAGE_DEALT, rawDamage );
            else
                WE_Stats_AddDamage( attackerP, WE_STATS_DAMAGE_DEALT, rawDamage );
        }
        return;
    }

    if ( attackerBot && victimHuman )
    {
        WE_StatsParticipant@ victimP = WE_Stats_EnsureParticipant( victimClient );
        if ( @victimP == null )
            return;
        if ( attacker.team == victim.team && attacker.team != TEAM_SPECTATOR )
            WE_Stats_AddDamage( victimP, WE_STATS_TEAM_DAMAGE_TAKEN, rawDamage );
        else
            WE_Stats_AddDamage( victimP, WE_STATS_DAMAGE_TAKEN, rawDamage );
    }
}

void WE_Stats_ModeEvent( Client @client, const String &event, int amount )
{
    if ( amount <= 0 || !WE_Stats_EventsAllowed() || @client == null || client.isBot() )
        return;
    int counter = WE_Stats_ModeCounter( event );
    if ( counter < 0 )
        return;
    WE_StatsParticipant@ p = WE_Stats_EnsureParticipant( client );
    if ( @p == null )
        return;
    p.counters[counter] += amount;
}

void WE_Stats_ModeEventEntities( array<Entity @> @entities, const String &event, int amount )
{
    if ( @entities == null || amount <= 0 || !WE_Stats_EventsAllowed() )
        return;
    for ( uint i = 0; i < entities.length(); i++ )
    {
        Entity @ent = entities[i];
        if ( @ent != null && @ent.client != null )
            WE_Stats_ModeEvent( ent.client, event, amount );
    }
}

void WE_Stats_ModeTeamEvent( int team, const String &event, int amount )
{
    if ( amount <= 0 || !WE_Stats_EventsAllowed() )
        return;
    Team @teamRef = @G_GetTeam( team );
    if ( @teamRef == null )
        return;
    for ( int i = 0; @teamRef.ent( i ) != null; i++ )
    {
        Entity @ent = teamRef.ent( i );
        if ( @ent != null && @ent.client != null )
            WE_Stats_ModeEvent( ent.client, event, amount );
    }
}

void WE_Stats_RaceFinish( Client @client, uint timeMs )
{
    if ( !WE_Stats_EventsAllowed() || @client == null || client.isBot() )
        return;
    if ( timeMs == 0 || timeMs > 86400000 )
        return;
    WE_StatsParticipant@ p = WE_Stats_EnsureParticipant( client );
    if ( @p == null )
        return;

    int timeInt = int( timeMs );
    p.counters[WE_STATS_RACE_FINISHES] += 1;
    if ( p.raceBestMs == 0 || timeInt < p.raceBestMs )
        p.raceBestMs = timeInt;

    bool improved = false;
    WE_Stats_UpdateRaceBest( p.steamid, p.name, weStatsSession.map, timeInt,
        WE_UnixSeconds(), improved );
    if ( improved )
        p.raceBestDirty = true;
}

void WE_Stats_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( !WE_Stats_FeatureEnabled() )
        return;

    if ( score_event == "kill" )
    {
        if ( WE_Stats_EventsAllowed() )
            WE_Stats_OnKill( client, args );
        return;
    }
    if ( score_event == "dmg" )
    {
        if ( WE_Stats_EventsAllowed() )
            WE_Stats_OnDamage( client, args );
        return;
    }
    if ( score_event == "disconnect" )
    {
        if ( @weStatsSession == null || !weStatsSession.eligible || @client == null )
            return;
        String steamid = WE_SteamId( client );
        WE_StatsParticipant@ p = WE_Stats_FindParticipant( weStatsSession, steamid );
        if ( @p == null )
        {
            // If userinfo was already cleared, fall back to the slot but do not
            // sample engine counters from a possibly reused client slot.
            if ( WE_ValidSteamId( steamid ) )
                return;
            @p = WE_Stats_FindParticipantByNum( weStatsSession, client.playerNum );
            if ( @p == null )
                return;
            p.connected = false;
            p.playing = false;
            return;
        }
        if ( p.connected )
            WE_Stats_SyncClient( p, client );
        p.connected = false;
        p.playing = false;
        return;
    }
}

void WE_Stats_OnPlayerRespawn( Entity @ent, int old_team, int new_team )
{
    if ( !WE_Stats_EventsAllowed() || @ent == null || @ent.client == null )
        return;
    if ( ent.isGhosting() || ent.team == TEAM_SPECTATOR )
        return;
    String steamid = WE_SteamId( ent.client );
    WE_StatsParticipant@ existing = WE_Stats_FindParticipant( weStatsSession, steamid );
    if ( @existing == null )
    {
        // Creation already accounts for this spawn.
        WE_Stats_EnsureParticipant( ent.client );
        return;
    }
    existing.counters[WE_STATS_SPAWNS] += 1;
}

void WE_Stats_Think()
{
    if ( !WE_Stats_FeatureEnabled() )
    {
        if ( @weStatsSession != null && weStatsSession.active )
            WE_Stats_FinalizeSession( false );
        return;
    }

    int state = match.getState();
    if ( state == MATCH_STATE_PLAYTIME && !gametype.isTutorial )
    {
        if ( @weStatsSession == null || !weStatsSession.active )
            WE_Stats_StartSession();
        if ( @weStatsSession != null && weStatsSession.active )
            WE_Stats_TickSession( weStatsSession );
    }
    else if ( @weStatsSession != null && weStatsSession.active )
    {
        // Only POSTMATCH is a completed match; warmup/map changes/aborts keep
        // individual counters but do not rate a result.
        WE_Stats_FinalizeSession( state == MATCH_STATE_POSTMATCH );
    }

    if ( levelTime >= weStatsNextMaintenance || weStatsNextMaintenance == 0 )
    {
        weStatsNextMaintenance = levelTime + 30000;
        WE_Stats_MaintenanceStep();
    }
}

void WE_Stats_OnShutdown()
{
    if ( @weStatsSession != null && weStatsSession.active )
        WE_Stats_FinalizeSession( false );
    WE_StoreFlushAll();
}

void WE_Stats_Init()
{
    weStatsSessionSeq = 0;
    @weStatsSession = null;
    WE_Stats_LoadAll();
}

void WE_Stats_Register()
{
    WE_Hooks_AddThinkAfter( @WE_Stats_Think );
    WE_Hooks_AddScoreEventAfter( @WE_Stats_OnScoreEvent );
    WE_Hooks_AddPlayerRespawnAfter( @WE_Stats_OnPlayerRespawn );
    WE_Hooks_AddShutdown( @WE_Stats_OnShutdown );
}
