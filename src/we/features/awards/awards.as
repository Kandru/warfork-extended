// Awards runtime — trigger evaluation, session state, grants, and display.
// Catalog constants and parsing live in catalog.as; player counters use the
// shared storage API. Public view stays in public.as, admin commands in admin.

class WE_AwardClient
{
    int lastKiller;
    int deathStreak;
    int suicideStreak;
    int killStreak;
    int fragCount;
    uint specSince;
    uint spawnTime;
    uint lastKillTime;
    float stillX;
    float stillY;
    float stillZ;
    uint stillSince;
    uint[] pingSince;
    uint pingArmedMask;
    uint aliveDoneMask;
    uint lastPressedKeys;
    int[] accum;      // per-award counters (dmg, hits, keys, weapon kills, …)
    uint[] windowUntil; // multi_kill: levelTime when the current window ends; 0 = none
    int[] statsBase;  // accuracy baseline; -1 = unset
    bool statsReady;

    WE_AwardClient()
    {
        this.pingSince.resize( WE_MAX_AWARDS );
        this.accum.resize( WE_MAX_AWARDS );
        this.windowUntil.resize( WE_MAX_AWARDS );
        this.statsBase.resize( WE_MAX_AWARDS );
        this.Clear();
    }

    void Clear()
    {
        this.lastKiller = -1;
        this.deathStreak = 0;
        this.suicideStreak = 0;
        this.killStreak = 0;
        this.fragCount = 0;
        this.specSince = 0;
        this.spawnTime = 0;
        this.lastKillTime = 0;
        this.stillX = 0;
        this.stillY = 0;
        this.stillZ = 0;
        this.stillSince = 0;
        this.pingArmedMask = 0xffffffff;
        this.aliveDoneMask = 0;
        this.lastPressedKeys = 0;
        this.statsReady = false;
        for ( int i = 0; i < WE_MAX_AWARDS; i++ )
        {
            this.pingSince[i] = 0;
            this.accum[i] = 0;
            this.windowUntil[i] = 0;
            this.statsBase[i] = -1;
        }
    }

    void ResetPlaytimeCounters()
    {
        this.fragCount = 0;
        this.killStreak = 0;
        this.deathStreak = 0;
        this.suicideStreak = 0;
        this.lastKiller = -1;
        this.lastPressedKeys = 0;
        this.statsReady = false;
        for ( int i = 0; i < WE_MAX_AWARDS; i++ )
        {
            this.accum[i] = 0;
            this.windowUntil[i] = 0;
            this.statsBase[i] = -1;
        }
    }
}

WE_AwardClient[] weAwardClients( maxClients );


void WE_Awards_GrantIndex( Client @client, int index )
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( @client == null )
        return;
    if ( index < 0 || index >= weAwardCount )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    String key = WE_Awards_Key( weAwardId[index] );
    int count = WE_UserAdd( steamid, key, 1 );

    String title = weAwardTitle[index];
    String awardMsg = S_COLOR_YELLOW + "Award: " + S_COLOR_WHITE + title
                      + S_COLOR_YELLOW + " (x" + count + ")";

    if ( we_awards_center_message.integer == 1 )
        client.addAward( awardMsg );

    if ( we_awards_chat_message.integer == 1 )
    {
        String prefix = WE_Theme_Prefix();
        Entity @selfEnt = @client.getEnt();
        if ( @selfEnt != null )
            WE_PrintMsg( selfEnt, prefix + awardMsg + "\n" );

        String others = prefix + WE_StripColors( client.name ) + WE_MSG_AWARD_CHAT_GOT
                        + S_COLOR_YELLOW + title
                        + S_COLOR_YELLOW + " (x" + count + ")\n";
        for ( int i = 0; i < maxClients; i++ )
        {
            Client @other = @G_GetClient( i );
            if ( @other == null )
                continue;
            if ( other.playerNum == client.playerNum )
                continue;
            if ( other.state() <= CS_CONNECTING )
                continue;
            Entity @otherEnt = @other.getEnt();
            if ( @otherEnt == null )
                continue;
            WE_PrintMsg( otherEnt, others );
        }
    }

    G_Print( WE_StripColors( client.name ) + " earned award: " + title + " (x" + count + ")\n" );
}

bool WE_Awards_TryGrantIndex( Client @client, int index )
{
    if ( @client == null )
        return false;
    if ( index < 0 || index >= weAwardCount )
        return false;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return false;

    int freq = weAwardFreq[index];
    uint bit = uint( 1 ) << uint( index );

    if ( freq == WE_AWARD_FREQ_ONCE )
    {
        String key = WE_Awards_Key( weAwardId[index] );
        String raw = WE_UserGet( steamid, key );
        int count = 0;
        if ( raw.len() > 0 && raw.isNumerical() )
            count = raw.toInt();
        if ( count > 0 )
            return false;
    }
    else if ( freq == WE_AWARD_FREQ_MAP || freq == WE_AWARD_FREQ_ROUND )
    {
        int slot = WE_Awards_AcquireMaskSlot( steamid );
        if ( slot < 0 )
            return false;
        if ( freq == WE_AWARD_FREQ_MAP )
        {
            if ( ( weAwardMapMask[slot] & bit ) != 0 )
                return false;
            weAwardMapMask[slot] |= bit;
        }
        else
        {
            if ( ( weAwardRoundMask[slot] & bit ) != 0 )
                return false;
            weAwardRoundMask[slot] |= bit;
        }
    }

    WE_Awards_GrantIndex( client, index );
    return true;
}

void WE_Awards_GrantId( Client @client, const String &in id )
{
    int index = WE_Awards_FindIndex( id );
    if ( index < 0 )
        return;
    WE_Awards_GrantIndex( client, index );
}

bool WE_Awards_RemoveIndex( Client @client, int index )
{
    if ( we_feature_awards.integer != 1 )
        return false;
    if ( @client == null )
        return false;
    if ( index < 0 || index >= weAwardCount )
        return false;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return false;

    String key = WE_Awards_Key( weAwardId[index] );
    String raw = WE_UserGet( steamid, key );
    if ( raw.len() == 0 || !raw.isNumerical() || raw.toInt() <= 0 )
        return false;

    int count = WE_UserAdd( steamid, key, -1 );

    String title = weAwardTitle[index];
    if ( count > 0 )
        WE_Print( client, S_COLOR_YELLOW + "Award removed: " + S_COLOR_WHITE + title
                             + S_COLOR_YELLOW + " (now x" + count + ")\n" );
    else
        WE_Print( client, S_COLOR_YELLOW + "Award removed: " + S_COLOR_WHITE + title + "\n" );
    return true;
}

const int WE_AWARD_ADMIN_OK = 0;
const int WE_AWARD_ADMIN_UNKNOWN = -1;
const int WE_AWARD_ADMIN_NONE = -2;
const int WE_AWARD_ADMIN_NO_STEAM = -3;

int WE_Awards_AdminGrant( Client @target, const String &in id )
{
    int index = WE_Awards_FindIndex( id );
    if ( index < 0 )
        return WE_AWARD_ADMIN_UNKNOWN;
    if ( @target == null || WE_SteamId( target ).len() == 0 )
        return WE_AWARD_ADMIN_NO_STEAM;
    WE_Awards_GrantIndex( target, index );
    return WE_AWARD_ADMIN_OK;
}

int WE_Awards_AdminRemove( Client @target, const String &in id )
{
    int index = WE_Awards_FindIndex( id );
    if ( index < 0 )
        return WE_AWARD_ADMIN_UNKNOWN;
    if ( @target == null || WE_SteamId( target ).len() == 0 )
        return WE_AWARD_ADMIN_NO_STEAM;
    if ( !WE_Awards_RemoveIndex( target, index ) )
        return WE_AWARD_ADMIN_NONE;
    return WE_AWARD_ADMIN_OK;
}

void WE_Awards_ClearSlot( int playerNum )
{
    if ( playerNum < 0 || playerNum >= maxClients )
        return;
    weAwardClients[playerNum].Clear();
}

void WE_Awards_OnSpawn( WE_AwardClient @st )
{
    st.spawnTime = levelTime;
    st.stillSince = 0;
    st.aliveDoneMask = 0;
}

void WE_Awards_TryAccumGrant( Client @client, WE_AwardClient @st, int idx, int add )
{
    if ( add <= 0 )
        return;
    int need = weAwardP1[idx];
    if ( need <= 0 )
        return;
    st.accum[idx] += add;
    while ( st.accum[idx] >= need )
    {
        WE_Awards_TryGrantIndex( client, idx );
        st.accum[idx] -= need;
        // map/round/once: stop looping so we don't burn CPU after freq blocks
        if ( weAwardFreq[idx] != WE_AWARD_FREQ_EVERY )
        {
            st.accum[idx] = 0;
            break;
        }
    }
}

void WE_Awards_ThinkKeysClient( Client @client )
{
    if ( @client == null )
        return;
    if ( client.state() <= CS_CONNECTING )
        return;
    if ( WE_SteamId( client ).len() == 0 )
        return;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;

    WE_AwardClient @st = @weAwardClients[pn];
    uint keys = client.pressedKeys;
    uint prev = st.lastPressedKeys;
    uint risen = keys & ~prev;
    st.lastPressedKeys = keys;

    if ( risen == 0 )
        return;

    for ( int b = 0; b < weAwardBucketKeyCount; b++ )
    {
        int idx = weAwardBucketKey[b];
        int keyIcon = weAwardP2[idx];
        if ( keyIcon < KEYICON_FORWARD || keyIcon >= KEYICON_TOTAL )
            continue;
        uint bit = uint( 1 ) << uint( keyIcon );
        if ( ( risen & bit ) == 0 )
            continue;
        WE_Awards_TryAccumGrant( client, st, idx, 1 );
    }
}

void WE_Awards_ThinkStatsClient( Client @client )
{
    if ( @client == null )
        return;
    if ( client.state() <= CS_CONNECTING )
        return;
    if ( WE_SteamId( client ).len() == 0 )
        return;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;

    WE_AwardClient @st = @weAwardClients[pn];
    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return;
    if ( ent.team == TEAM_SPECTATOR || ent.isGhosting() )
        return;

    for ( int b = 0; b < weAwardBucketStatsCount; b++ )
    {
        int idx = weAwardBucketStats[b];
        int ammo = weAwardP2[idx];
        if ( ammo <= AMMO_NONE )
            continue;

        int cur = 0;
        if ( weAwardKind[idx] == WE_AWARD_KIND_SHOTS )
            cur = client.stats.accuracyShots( ammo );
        else
            cur = client.stats.accuracyHits( ammo );

        if ( st.statsBase[idx] < 0 )
        {
            st.statsBase[idx] = cur;
            continue;
        }

        int delta = cur - st.statsBase[idx];
        if ( delta < 0 )
        {
            // stats cleared mid-match
            st.statsBase[idx] = cur;
            continue;
        }

        int need = weAwardP1[idx];
        if ( need <= 0 )
            continue;
        if ( delta < need )
            continue;

        WE_Awards_TryGrantIndex( client, idx );
        st.statsBase[idx] = cur;
        if ( weAwardFreq[idx] != WE_AWARD_FREQ_EVERY )
        {
            // keep base advanced; further deltas won't re-fire until reset
        }
    }
}

void WE_Awards_ThinkSlowClient( Client @client )
{
    if ( @client == null )
        return;
    if ( client.state() <= CS_CONNECTING )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;

    WE_AwardClient @st = @weAwardClients[pn];
    bool spectating = ( ent.team == TEAM_SPECTATOR );
    bool ghosting = ent.isGhosting();

    if ( weAwardBucketSpecCount > 0 )
    {
        if ( spectating )
        {
            if ( st.specSince == 0 )
                st.specSince = levelTime;
            else
            {
                for ( int b = 0; b < weAwardBucketSpecCount; b++ )
                {
                    int idx = weAwardBucketSpec[b];
                    int needMs = weAwardP1[idx] * 1000;
                    if ( needMs <= 0 )
                        continue;
                    if ( levelTime >= st.specSince + uint( needMs ) )
                    {
                        WE_Awards_TryGrantIndex( client, idx );
                        st.specSince = levelTime;
                    }
                }
            }
        }
        else
        {
            st.specSince = 0;
        }
    }

    if ( spectating || ghosting )
    {
        st.stillSince = 0;
        for ( int i = 0; i < WE_MAX_AWARDS; i++ )
            st.pingSince[i] = 0;
        return;
    }

    if ( weAwardBucketPingCount > 0 )
    {
        int ping = client.ping;
        for ( int b = 0; b < weAwardBucketPingCount; b++ )
        {
            int idx = weAwardBucketPing[b];
            int thresh = weAwardP1[idx];
            int secs = weAwardP2[idx];
            uint bit = uint( 1 ) << uint( idx );

            if ( ping > thresh )
            {
                if ( secs <= 0 )
                {
                    if ( ( st.pingArmedMask & bit ) != 0 )
                    {
                        WE_Awards_TryGrantIndex( client, idx );
                        st.pingArmedMask &= ~bit;
                    }
                }
                else
                {
                    if ( st.pingSince[idx] == 0 )
                        st.pingSince[idx] = levelTime;
                    else if ( levelTime >= st.pingSince[idx] + uint( secs * 1000 ) )
                    {
                        WE_Awards_TryGrantIndex( client, idx );
                        st.pingSince[idx] = 0;
                    }
                }
            }
            else
            {
                st.pingSince[idx] = 0;
                if ( secs <= 0 )
                    st.pingArmedMask |= bit;
            }
        }
    }

    if ( weAwardBucketStillCount > 0 )
    {
        float x = ent.origin.x;
        float y = ent.origin.y;
        float z = ent.origin.z;
        if ( st.stillSince == 0 )
        {
            st.stillX = x;
            st.stillY = y;
            st.stillZ = z;
            st.stillSince = levelTime;
        }
        else if ( x != st.stillX || y != st.stillY || z != st.stillZ )
        {
            st.stillX = x;
            st.stillY = y;
            st.stillZ = z;
            st.stillSince = levelTime;
        }
        else
        {
            for ( int b = 0; b < weAwardBucketStillCount; b++ )
            {
                int idx = weAwardBucketStill[b];
                int needMs = weAwardP1[idx] * 1000;
                if ( needMs <= 0 )
                    continue;
                if ( levelTime >= st.stillSince + uint( needMs ) )
                {
                    WE_Awards_TryGrantIndex( client, idx );
                    st.stillSince = levelTime;
                }
            }
        }
    }

    if ( weAwardBucketAliveCount > 0 && st.spawnTime != 0 )
    {
        for ( int b = 0; b < weAwardBucketAliveCount; b++ )
        {
            int idx = weAwardBucketAlive[b];
            uint bit = uint( 1 ) << uint( idx );
            if ( ( st.aliveDoneMask & bit ) != 0 )
                continue;
            int needMs = weAwardP1[idx] * 1000;
            if ( needMs <= 0 )
                continue;
            if ( levelTime >= st.spawnTime + uint( needMs ) )
            {
                WE_Awards_TryGrantIndex( client, idx );
                st.aliveDoneMask |= bit;
            }
        }
    }

    if ( weAwardBucketStatsCount > 0 )
        WE_Awards_ThinkStatsClient( client );
}

void WE_Awards_Think()
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( !WE_Awards_InPlaytime() )
        return;

    bool needKeys = ( weAwardBucketKeyCount > 0 );
    bool needSlow = ( weAwardBucketPingCount > 0 || weAwardBucketSpecCount > 0
                      || weAwardBucketStillCount > 0 || weAwardBucketAliveCount > 0
                      || weAwardBucketStatsCount > 0 );
    if ( !needKeys && !needSlow )
        return;

    if ( needKeys )
    {
        for ( int i = 0; i < maxClients; i++ )
            WE_Awards_ThinkKeysClient( G_GetClient( i ) );
    }

    if ( !needSlow )
        return;
    if ( weAwardsNextThink > levelTime )
        return;
    weAwardsNextThink = levelTime + WE_AWARDS_THINK_MS;

    for ( int i = 0; i < maxClients; i++ )
        WE_Awards_ThinkSlowClient( G_GetClient( i ) );
}

void WE_Awards_OnDmg( Client @attackerClient, const String &args )
{
    if ( !WE_Awards_InPlaytime() )
        return;
    if ( weAwardBucketDmgCount == 0 )
        return;

    int victimEntNum = args.getToken( 0 ).toInt();
    float damage = args.getToken( 1 ).toFloat();
    if ( damage <= 0 )
        return;

    Entity @victimEnt = @G_GetEntity( victimEntNum );
    if ( @victimEnt == null || @victimEnt.client == null )
        return;

    Client @victim = @victimEnt.client;
    int attackerWeapon = 0;
    if ( @attackerClient != null )
        attackerWeapon = attackerClient.weapon;

    // Self-damage: still counts as taken; dealt only if attacker != victim for dealt awards
    bool selfDmg = ( @attackerClient == null || attackerClient.playerNum == victim.playerNum );

    for ( int b = 0; b < weAwardBucketDmgCount; b++ )
    {
        int idx = weAwardBucketDmg[b];
        int kind = weAwardKind[idx];
        int filter = weAwardP2[idx];

        if ( kind == WE_AWARD_KIND_DMG_DEALT )
        {
            if ( selfDmg || @attackerClient == null )
                continue;
            if ( WE_SteamId( attackerClient ).len() == 0 )
                continue;
            if ( filter != 0 && attackerWeapon != filter )
                continue;
            int apn = attackerClient.playerNum;
            if ( apn < 0 || apn >= maxClients )
                continue;
            WE_Awards_TryAccumGrant( attackerClient, weAwardClients[apn], idx, int( damage ) );
        }
        else if ( kind == WE_AWARD_KIND_DMG_TAKEN )
        {
            if ( WE_SteamId( victim ).len() == 0 )
                continue;
            if ( filter != 0 && attackerWeapon != filter )
                continue;
            int vpn = victim.playerNum;
            if ( vpn < 0 || vpn >= maxClients )
                continue;
            WE_Awards_TryAccumGrant( victim, weAwardClients[vpn], idx, int( damage ) );
        }
        else if ( kind == WE_AWARD_KIND_WEAPON_HIT )
        {
            if ( selfDmg || @attackerClient == null )
                continue;
            if ( WE_SteamId( attackerClient ).len() == 0 )
                continue;
            if ( filter == 0 || attackerWeapon != filter )
                continue;
            int apn = attackerClient.playerNum;
            if ( apn < 0 || apn >= maxClients )
                continue;
            WE_Awards_TryAccumGrant( attackerClient, weAwardClients[apn], idx, 1 );
        }
    }
}

void WE_Awards_ResetMultiKill( WE_AwardClient @st )
{
    for ( int b = 0; b < weAwardBucketKillCount; b++ )
    {
        int idx = weAwardBucketKill[b];
        if ( weAwardKind[idx] != WE_AWARD_KIND_MULTI_KILL )
            continue;
        st.windowUntil[idx] = 0;
        st.accum[idx] = 0;
    }
}

void WE_Awards_OnKill( Client @attackerClient, const String &args )
{
    if ( !WE_Awards_InPlaytime() )
        return;
    if ( weAwardBucketKillCount == 0 )
        return;

    int victimEntNum = args.getToken( 0 ).toInt();
    Entity @victimEnt = @G_GetEntity( victimEntNum );
    if ( @victimEnt == null || @victimEnt.client == null )
        return;

    Client @victim = @victimEnt.client;
    if ( WE_SteamId( victim ).len() == 0 )
        return;

    int vpn = victim.playerNum;
    if ( vpn < 0 || vpn >= maxClients )
        return;

    WE_AwardClient @vst = @weAwardClients[vpn];
    WE_Awards_ResetMultiKill( vst );

    bool suicide = ( @attackerClient == null || attackerClient.playerNum == victim.playerNum );
    int attackerNum = suicide ? -1 : attackerClient.playerNum;
    int attackerWeapon = 0;
    if ( !suicide && @attackerClient != null )
        attackerWeapon = attackerClient.weapon;

    vst.killStreak = 0;

    if ( !suicide && @attackerClient != null )
    {
        int apn = attackerClient.playerNum;
        if ( apn >= 0 && apn < maxClients && WE_SteamId( attackerClient ).len() > 0 )
        {
            WE_AwardClient @ast = @weAwardClients[apn];
            ast.lastKillTime = levelTime;
            ast.killStreak++;
            ast.fragCount++;

            Entity @attackerEnt = @attackerClient.getEnt();
            float horizSpeed = 0;
            float separation = 0;
            bool victimAir = false;
            if ( @attackerEnt != null )
            {
                Vec3 vel = attackerEnt.velocity;
                vel.z = 0;
                horizSpeed = vel.length();
                Vec3 delta = attackerEnt.origin - victimEnt.origin;
                separation = delta.length();
                victimAir = ( @victimEnt.groundEntity == null && victimEnt.waterLevel == 0 );
            }

            for ( int b = 0; b < weAwardBucketKillCount; b++ )
            {
                int idx = weAwardBucketKill[b];
                int kind = weAwardKind[idx];

                if ( kind == WE_AWARD_KIND_REVENGE )
                {
                    if ( ast.lastKiller == victim.playerNum && ast.deathStreak >= weAwardP1[idx] )
                    {
                        WE_Awards_TryGrantIndex( attackerClient, idx );
                        ast.lastKiller = -1;
                        ast.deathStreak = 0;
                    }
                }
                else if ( kind == WE_AWARD_KIND_KILL_STREAK )
                {
                    if ( weAwardP1[idx] > 0 && ast.killStreak == weAwardP1[idx] )
                        WE_Awards_TryGrantIndex( attackerClient, idx );
                }
                else if ( kind == WE_AWARD_KIND_FIRST_BLOOD )
                {
                    if ( !weAwardsFirstBloodTaken )
                    {
                        if ( WE_Awards_TryGrantIndex( attackerClient, idx ) )
                            weAwardsFirstBloodTaken = true;
                    }
                }
                else if ( kind == WE_AWARD_KIND_WEAPON_KILL )
                {
                    if ( weAwardP2[idx] != 0 && attackerWeapon == weAwardP2[idx] )
                        WE_Awards_TryAccumGrant( attackerClient, ast, idx, 1 );
                }
                else if ( kind == WE_AWARD_KIND_SPEED_KILL )
                {
                    int needSpeed = weAwardP1[idx];
                    if ( needSpeed > 0 && horizSpeed >= float( needSpeed ) )
                    {
                        if ( weAwardP2[idx] == 0 || attackerWeapon == weAwardP2[idx] )
                            WE_Awards_TryGrantIndex( attackerClient, idx );
                    }
                }
                else if ( kind == WE_AWARD_KIND_FRAGS )
                {
                    if ( weAwardP1[idx] > 0 && ast.fragCount == weAwardP1[idx] )
                        WE_Awards_TryGrantIndex( attackerClient, idx );
                }
                else if ( kind == WE_AWARD_KIND_RANGE_KILL || kind == WE_AWARD_KIND_AIR_KILL )
                {
                    int needDist = weAwardP1[idx];
                    if ( needDist <= 0 || separation < float( needDist ) )
                        continue;
                    if ( kind == WE_AWARD_KIND_AIR_KILL && !victimAir )
                        continue;
                    if ( weAwardP2[idx] != 0 && attackerWeapon != weAwardP2[idx] )
                        continue;
                    WE_Awards_TryGrantIndex( attackerClient, idx );
                }
                else if ( kind == WE_AWARD_KIND_MULTI_KILL )
                {
                    int needKills = weAwardP1[idx];
                    int windowMs = weAwardP2[idx] * 1000;
                    if ( needKills <= 0 || windowMs <= 0 )
                        continue;
                    if ( ast.windowUntil[idx] == 0 || levelTime > ast.windowUntil[idx] )
                    {
                        ast.windowUntil[idx] = levelTime + uint( windowMs );
                        ast.accum[idx] = 1;
                    }
                    else
                        ast.accum[idx]++;
                    if ( ast.accum[idx] == needKills )
                    {
                        WE_Awards_TryGrantIndex( attackerClient, idx );
                        ast.windowUntil[idx] = 0;
                        ast.accum[idx] = 0;
                    }
                }
            }
        }
    }

    if ( suicide )
    {
        vst.lastKiller = -1;
        vst.deathStreak = 0;
        vst.suicideStreak++;
        for ( int b = 0; b < weAwardBucketKillCount; b++ )
        {
            int idx = weAwardBucketKill[b];
            if ( weAwardKind[idx] != WE_AWARD_KIND_SUICIDE )
                continue;
            if ( vst.suicideStreak >= weAwardP1[idx] )
            {
                WE_Awards_TryGrantIndex( victim, idx );
                vst.suicideStreak = 0;
            }
        }
        return;
    }

    vst.suicideStreak = 0;

    if ( vst.lastKiller == attackerNum )
        vst.deathStreak++;
    else
    {
        vst.lastKiller = attackerNum;
        vst.deathStreak = 1;
    }

    for ( int b = 0; b < weAwardBucketKillCount; b++ )
    {
        int idx = weAwardBucketKill[b];
        int kind = weAwardKind[idx];

        if ( kind == WE_AWARD_KIND_FAST_DEATH )
        {
            int needMs = weAwardP1[idx] * 1000;
            if ( needMs > 0 && vst.spawnTime != 0 && levelTime <= vst.spawnTime + uint( needMs ) )
                WE_Awards_TryGrantIndex( victim, idx );
        }
        else if ( kind == WE_AWARD_KIND_KILL_THEN_DIE )
        {
            int needMs = weAwardP1[idx] * 1000;
            if ( needMs > 0 && vst.lastKillTime != 0 && levelTime <= vst.lastKillTime + uint( needMs ) )
                WE_Awards_TryGrantIndex( victim, idx );
        }
        else if ( kind == WE_AWARD_KIND_VICTIM_STREAK )
        {
            if ( vst.deathStreak == weAwardP1[idx] )
                WE_Awards_TryGrantIndex( victim, idx );
        }
        else if ( kind == WE_AWARD_KIND_WEAPON_DEATH )
        {
            if ( weAwardP2[idx] != 0 && attackerWeapon == weAwardP2[idx] )
                WE_Awards_TryAccumGrant( victim, vst, idx, 1 );
        }
    }
}

void WE_Awards_OnEnterGame( Client @client )
{
    if ( @client == null )
        return;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;
    weAwardClients[pn].Clear();
}

void WE_Awards_OnDisconnect( Client @client )
{
    if ( @client == null )
        return;
    WE_Awards_ClearSlot( client.playerNum );
}

void WE_Awards_OnScoreEvent( Client @client, const String &score_event, const String &args )
{
    if ( we_feature_awards.integer != 1 )
        return;

    if ( score_event == "kill" )
    {
        WE_Awards_OnKill( client, args );
        return;
    }
    if ( score_event == "dmg" )
    {
        WE_Awards_OnDmg( client, args );
        return;
    }
    if ( score_event == "enterGame" )
    {
        WE_Awards_OnEnterGame( client );
        return;
    }
    if ( score_event == "disconnect" )
    {
        WE_Awards_OnDisconnect( client );
        return;
    }
}

void WE_Awards_OnMatchStateStarted()
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( match.getState() != MATCH_STATE_PLAYTIME )
        return;

    WE_Awards_ClearRoundMasks();
    weAwardsFirstBloodTaken = false;
    for ( int i = 0; i < maxClients; i++ )
        weAwardClients[i].ResetPlaytimeCounters();
}

void WE_Awards_OnPlayerRespawn( Entity @ent, int old_team, int new_team )
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( @ent == null || @ent.client == null )
        return;
    if ( ent.isGhosting() )
        return;
    if ( ent.team == TEAM_SPECTATOR )
        return;

    Client @client = @ent.client;
    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;

    WE_Awards_OnSpawn( weAwardClients[pn] );
}

void WE_Awards_Init()
{
    if ( we_feature_awards.integer != 1 )
        return;

    WE_Awards_SeedIfMissing();
    WE_Awards_Load();
    weAwardsNextThink = 0;
    weAwardsFirstBloodTaken = false;
    WE_Awards_ClearFreqMasks();

    for ( int i = 0; i < maxClients; i++ )
        weAwardClients[i].Clear();
}

void WE_Awards_Register()
{
    WE_Hooks_AddThinkAfter( @WE_Awards_Think );
    WE_Hooks_AddScoreEventAfter( @WE_Awards_OnScoreEvent );
    WE_Hooks_AddMatchStateStartedAfter( @WE_Awards_OnMatchStateStarted );
    WE_Hooks_AddPlayerRespawnAfter( @WE_Awards_OnPlayerRespawn );
}
