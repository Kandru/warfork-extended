// Awards runtime — fact collection, composable rule evaluation, period claims,
// grants, and display. Catalog definitions/compilation live in catalog.as;
// player counters use the shared storage API.

class WE_AwardClient
{
    bool loaded;
    int lastKiller;
    int deathStreak;
    int suicideStreak;
    int killStreak;
    int killsLife;
    int killsSinceDamage;
    int damageTakenLife;
    int damageDealtLife;
    int fragsRound;
    int killsSession;
    int deathsSession;
    int damageDealtSession;
    uint spawnTime;
    bool hasSpawn;
    uint lastKillTime;
    bool hasLastKill;
    float stillX;
    float stillY;
    float stillZ;
    bool stillInit;
    bool stillFlag;
    uint lastPressedKeys;
    bool statsInit;
    bool itemBaselineReady;
    bool carrierInit;
    bool carrierFlag;
    int[] statsShotsBase;
    int[] statsHitsBase;
    int[] itemCounts;

    int[] lifetime;
    String[] claim;

    int[] aggCount;
    int[] aggSum;
    uint[] aggWindowStart;
    bool[] aggWindowActive;
    uint[] holdStart;
    bool[] holdActive;

    WE_AwardClient()
    {
        this.statsShotsBase.resize( AMMO_TOTAL );
        this.statsHitsBase.resize( AMMO_TOTAL );
        this.itemCounts.resize( WE_AWARD_ITEM_TAG_MAX );
        this.lifetime.resize( WE_MAX_AWARDS );
        this.claim.resize( WE_MAX_AWARDS );
        this.aggCount.resize( WE_MAX_RULES );
        this.aggSum.resize( WE_MAX_RULES );
        this.aggWindowStart.resize( WE_MAX_RULES );
        this.aggWindowActive.resize( WE_MAX_RULES );
        this.holdStart.resize( WE_MAX_RULES );
        this.holdActive.resize( WE_MAX_RULES );
        this.Clear();
    }

    void ClearLife()
    {
        this.killsLife = 0;
        this.killsSinceDamage = 0;
        this.damageTakenLife = 0;
        this.damageDealtLife = 0;
        this.stillInit = false;
        this.stillFlag = false;
        this.itemBaselineReady = false;
        this.carrierInit = false;
        this.carrierFlag = false;
        for ( int r = 0; r < WE_MAX_RULES; r++ )
        {
            this.holdStart[r] = 0;
            this.holdActive[r] = false;
            if ( weAwardRuleAggScope[r] == WE_AWARD_SCOPE_LIFE )
            {
                this.aggCount[r] = 0;
                this.aggSum[r] = 0;
                this.aggWindowStart[r] = 0;
                this.aggWindowActive[r] = false;
            }
        }
    }

    void ClearRound()
    {
        this.lastKiller = -1;
        this.deathStreak = 0;
        this.suicideStreak = 0;
        this.killStreak = 0;
        this.fragsRound = 0;
        this.killsLife = 0;
        this.killsSinceDamage = 0;
        this.damageTakenLife = 0;
        this.damageDealtLife = 0;
        this.spawnTime = 0;
        this.hasSpawn = false;
        this.lastKillTime = 0;
        this.hasLastKill = false;
        this.stillInit = false;
        this.stillFlag = false;
        this.itemBaselineReady = false;
        this.carrierInit = false;
        this.carrierFlag = false;
        this.lastPressedKeys = 0;
        this.statsInit = false;
        for ( int r = 0; r < WE_MAX_RULES; r++ )
        {
            this.holdStart[r] = 0;
            this.holdActive[r] = false;
            if ( weAwardRuleAggScope[r] == WE_AWARD_SCOPE_LIFE
                 || weAwardRuleAggScope[r] == WE_AWARD_SCOPE_ROUND
                 || weAwardRuleAggScope[r] == WE_AWARD_SCOPE_DURATION )
            {
                this.aggCount[r] = 0;
                this.aggSum[r] = 0;
                this.aggWindowStart[r] = 0;
                this.aggWindowActive[r] = false;
            }
        }
    }

    void ResetHolds()
    {
        for ( int r = 0; r < WE_MAX_RULES; r++ )
        {
            this.holdStart[r] = 0;
            this.holdActive[r] = false;
        }
    }

    void Clear()
    {
        this.loaded = false;
        this.lastKiller = -1;
        this.deathStreak = 0;
        this.suicideStreak = 0;
        this.killStreak = 0;
        this.killsLife = 0;
        this.killsSinceDamage = 0;
        this.damageTakenLife = 0;
        this.damageDealtLife = 0;
        this.fragsRound = 0;
        this.killsSession = 0;
        this.deathsSession = 0;
        this.damageDealtSession = 0;
        this.spawnTime = 0;
        this.hasSpawn = false;
        this.lastKillTime = 0;
        this.hasLastKill = false;
        this.stillX = 0;
        this.stillY = 0;
        this.stillZ = 0;
        this.stillInit = false;
        this.stillFlag = false;
        this.itemBaselineReady = false;
        this.carrierInit = false;
        this.carrierFlag = false;
        this.lastPressedKeys = 0;
        this.statsInit = false;
        for ( int i = 0; i < WE_AWARD_ITEM_TAG_MAX; i++ )
            this.itemCounts[i] = 0;
        for ( int i = 0; i < AMMO_TOTAL; i++ )
        {
            this.statsShotsBase[i] = 0;
            this.statsHitsBase[i] = 0;
        }
        for ( int i = 0; i < WE_MAX_AWARDS; i++ )
        {
            this.lifetime[i] = 0;
            this.claim[i] = "";
        }
        for ( int i = 0; i < WE_MAX_RULES; i++ )
        {
            this.aggCount[i] = 0;
            this.aggSum[i] = 0;
            this.aggWindowStart[i] = 0;
            this.aggWindowActive[i] = false;
            this.holdStart[i] = 0;
            this.holdActive[i] = false;
        }
    }
};

WE_AwardClient[] weAwardClients( maxClients );

String weAwardsRoundToken = "r:0";
String weAwardsSessionToken = "s:0";
uint weAwardsRoundSeq = 0;
uint weAwardsNextThink = 0;
bool weAwardsFirstBloodTaken = false;

String[] weAwardsCalendarToken( WE_AWARD_LIMIT_MONTH + 1 );
bool weAwardsCalendarValid = false;
uint weAwardsCalendarSecond = 0;
bool[] weAwardVictimCarrier( maxClients );

const int WE_AWARD_TIME_NONE = 2147483647;

void WE_Awards_ResetFacts()
{
    for ( int i = 0; i < WE_AWARD_FACT_TOTAL; i++ )
        weAwardFacts[i] = 0;
}

int WE_Awards_ElapsedMs( bool valid, uint start )
{
    if ( !valid || levelTime < start )
        return WE_AWARD_TIME_NONE;
    uint delta = levelTime - start;
    if ( delta >= uint( WE_AWARD_TIME_NONE ) )
        return WE_AWARD_TIME_NONE;
    return int( delta );
}

void WE_Awards_FillCommonFacts( Client @client, WE_AwardClient @st )
{
    weAwardFacts[WE_AWARD_FACT_WEAPON] = client.weapon;
    weAwardFacts[WE_AWARD_FACT_AMMO] = WE_Awards_AmmoForWeapon( client.weapon );
    weAwardFacts[WE_AWARD_FACT_KILL_STREAK] = st.killStreak;
    weAwardFacts[WE_AWARD_FACT_DEATH_STREAK] = st.deathStreak;
    weAwardFacts[WE_AWARD_FACT_SUICIDE_STREAK] = st.suicideStreak;
    weAwardFacts[WE_AWARD_FACT_FRAGS] = st.fragsRound;
    weAwardFacts[WE_AWARD_FACT_KILLS_LIFE] = st.killsLife;
    weAwardFacts[WE_AWARD_FACT_KILLS_SINCE_DAMAGE] = st.killsSinceDamage;
    weAwardFacts[WE_AWARD_FACT_DAMAGE_TAKEN_LIFE] = st.damageTakenLife;
    weAwardFacts[WE_AWARD_FACT_DAMAGE_DEALT_LIFE] = st.damageDealtLife;
    weAwardFacts[WE_AWARD_FACT_DAMAGE_DEALT_SESSION] = st.damageDealtSession;
    weAwardFacts[WE_AWARD_FACT_KILLS_SESSION] = st.killsSession;
    weAwardFacts[WE_AWARD_FACT_DEATHS_SESSION] = st.deathsSession;
    weAwardFacts[WE_AWARD_FACT_SINCE_SPAWN] = WE_Awards_ElapsedMs( st.hasSpawn, st.spawnTime );
    weAwardFacts[WE_AWARD_FACT_SINCE_LAST_KILL] = WE_Awards_ElapsedMs( st.hasLastKill, st.lastKillTime );
    weAwardFacts[WE_AWARD_FACT_PING] = client.ping;
    weAwardFacts[WE_AWARD_FACT_STILL] = st.stillFlag ? 1 : 0;

    Entity @ent = @client.getEnt();
    bool spectating = false;
    bool alive = false;
    bool carrier = false;
    if ( @ent != null )
    {
        spectating = ( ent.team == TEAM_SPECTATOR );
        alive = ( !spectating && !ent.isGhosting() && ent.health > 0 );
        carrier = ( ( ent.effects & EF_CARRIER ) != 0 );
    }
    weAwardFacts[WE_AWARD_FACT_SPECTATING] = spectating ? 1 : 0;
    weAwardFacts[WE_AWARD_FACT_ALIVE] = alive ? 1 : 0;
    weAwardFacts[WE_AWARD_FACT_CARRIER] = carrier ? 1 : 0;
}

void WE_Awards_BeginEvent( Client @client, WE_AwardClient @st )
{
    WE_Awards_ResetFacts();
    WE_Awards_FillCommonFacts( client, st );
}

void WE_Awards_EnsureLoaded( Client @client, WE_AwardClient @st )
{
    if ( st.loaded )
        return;
    st.loaded = true;
    for ( int i = 0; i < WE_MAX_AWARDS; i++ )
    {
        st.lifetime[i] = 0;
        st.claim[i] = "";
    }

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    String data;
    if ( !WE_UserLoad( steamid, data ) )
        return;

    const uint prefixLen = WE_AWARD_KEY_PREFIX.len();
    const uint claimPrefixLen = WE_AWARD_CLAIM_KEY_PREFIX.len();
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( line.len() == 0 )
            continue;
        String key;
        String value;
        if ( !WE_SplitKeyValue( line, key, value ) )
            continue;

        if ( key.len() > claimPrefixLen
             && key.substr( 0, claimPrefixLen ) == WE_AWARD_CLAIM_KEY_PREFIX )
        {
            String id = key.substr( claimPrefixLen, key.len() - claimPrefixLen );
            int idx = WE_Awards_FindIndex( id );
            if ( idx >= 0 )
                st.claim[idx] = value;
            continue;
        }

        if ( key.len() <= prefixLen || key.substr( 0, prefixLen ) != WE_AWARD_KEY_PREFIX )
            continue;
        String rest = key.substr( prefixLen, key.len() - prefixLen );
        int idx = WE_Awards_FindIndex( rest );
        if ( idx >= 0 && value.len() > 0 && value.isNumerical() && value.toInt() > 0 )
            st.lifetime[idx] = value.toInt();
    }
}

int WE_Awards_YearMonth( uint unixSec )
{
    int days = int( unixSec / 86400 );
    int year = 1970;
    while ( true )
    {
        int diy = WE_IsLeapYear( year ) ? 366 : 365;
        if ( days < diy )
            break;
        days -= diy;
        year++;
    }
    int month = 1;
    while ( month <= 12 )
    {
        int dim = WE_DaysInMonth( year, month );
        if ( days < dim )
            break;
        days -= dim;
        month++;
    }
    return year * 12 + month;
}

void WE_Awards_RefreshCalendarTokens()
{
    uint now = WE_UnixSeconds();
    if ( weAwardsCalendarValid && now == weAwardsCalendarSecond )
        return;
    weAwardsCalendarValid = true;
    weAwardsCalendarSecond = now;
    uint days = now / 86400;
    weAwardsCalendarToken[WE_AWARD_LIMIT_HOUR] = "h:" + ( now / 3600 );
    weAwardsCalendarToken[WE_AWARD_LIMIT_DAY] = "d:" + days;
    // 1970-01-01 was Thursday; Monday-start weeks begin at day -3.
    weAwardsCalendarToken[WE_AWARD_LIMIT_WEEK] = "w:" + ( ( days + 3 ) / 7 );
    weAwardsCalendarToken[WE_AWARD_LIMIT_MONTH] = "m:" + WE_Awards_YearMonth( now );
}

bool WE_Awards_CurrentToken( int limit, String &out token, bool &out calendar )
{
    token = "";
    calendar = false;
    if ( limit == WE_AWARD_LIMIT_ROUND )
    {
        token = weAwardsRoundToken;
        return token.len() > 0;
    }
    if ( limit == WE_AWARD_LIMIT_SESSION )
    {
        token = weAwardsSessionToken;
        return token.len() > 0;
    }
    if ( limit >= WE_AWARD_LIMIT_HOUR && limit <= WE_AWARD_LIMIT_MONTH )
    {
        WE_Awards_RefreshCalendarTokens();
        token = weAwardsCalendarToken[limit];
        calendar = true;
        return token.len() > 0;
    }
    return false;
}

bool WE_Awards_CalendarAllows( const String &in stored, const String &in current )
{
    if ( stored.len() == 0 )
        return true;
    if ( stored == current )
        return false;

    uint colon = 0;
    bool found = false;
    for ( uint i = 0; i < stored.len(); i++ )
    {
        if ( stored.substr( i, 1 ) == ":" )
        {
            colon = i;
            found = true;
            break;
        }
    }
    if ( !found || colon == 0 )
        return true;

    String storedPrefix = stored.substr( 0, colon );
    String currentPrefix = current.substr( 0, colon );
    if ( storedPrefix != currentPrefix )
        return true;

    String storedValue = stored.substr( colon + 1, stored.len() - ( colon + 1 ) );
    String currentValue = current.substr( colon + 1, current.len() - ( colon + 1 ) );
    if ( storedValue.len() == 0 || storedValue.len() > 9
         || currentValue.len() == 0 || currentValue.len() > 9
         || !storedValue.isNumerical() || !currentValue.isNumerical() )
        return true;

    // Require forward progress so clock rollback cannot re-open a claim.
    return currentValue.toInt() > storedValue.toInt();
}

bool WE_Awards_CanGrant( WE_AwardClient @st, int idx, String &out token )
{
    token = "";
    if ( idx < 0 || idx >= weAwardCount )
        return false;
    if ( weAwardLimit[idx] == WE_AWARD_LIMIT_ONCE )
        return st.lifetime[idx] <= 0;
    if ( weAwardLimit[idx] == WE_AWARD_LIMIT_ALWAYS )
        return true;

    bool calendar = false;
    if ( !WE_Awards_CurrentToken( weAwardLimit[idx], token, calendar ) )
        return false;
    if ( calendar )
        return WE_Awards_CalendarAllows( st.claim[idx], token );
    return st.claim[idx] != token;
}

void WE_Awards_ApplyGrant( Client @client, WE_AwardClient @st, int idx )
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( @client == null )
        return;
    if ( idx < 0 || idx >= weAwardCount )
        return;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return;

    WE_Awards_EnsureLoaded( client, st );

    String key = WE_Awards_Key( weAwardId[idx] );
    int count = WE_UserAdd( steamid, key, 1 );
    st.lifetime[idx] = count;

    if ( WE_Awards_LimitUsesClaim( weAwardLimit[idx] ) )
    {
        String token;
        bool calendar = false;
        if ( WE_Awards_CurrentToken( weAwardLimit[idx], token, calendar ) )
        {
            st.claim[idx] = token;
            WE_UserSet( steamid, WE_Awards_ClaimKey( weAwardId[idx] ), token );
        }
    }

    String title = weAwardTitle[idx];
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

bool WE_Awards_TryGrantIndex( Client @client, int idx )
{
    if ( we_feature_awards.integer != 1 )
        return false;
    if ( @client == null )
        return false;
    if ( idx < 0 || idx >= weAwardCount )
        return false;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return false;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return false;
    WE_AwardClient @st = @weAwardClients[pn];
    WE_Awards_EnsureLoaded( client, st );

    String token;
    if ( !WE_Awards_CanGrant( st, idx, token ) )
        return false;

    WE_Awards_ApplyGrant( client, st, idx );
    return true;
}

bool WE_Awards_RemoveIndex( Client @client, int idx )
{
    if ( we_feature_awards.integer != 1 )
        return false;
    if ( @client == null )
        return false;
    if ( idx < 0 || idx >= weAwardCount )
        return false;

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return false;

    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return false;
    WE_AwardClient @st = @weAwardClients[pn];
    WE_Awards_EnsureLoaded( client, st );

    if ( st.lifetime[idx] <= 0 )
        return false;

    int count = WE_UserAdd( steamid, WE_Awards_Key( weAwardId[idx] ), -1 );
    if ( count < 0 )
        count = 0;
    st.lifetime[idx] = count;
    if ( WE_Awards_LimitUsesClaim( weAwardLimit[idx] ) )
    {
        WE_UserDelete( steamid, WE_Awards_ClaimKey( weAwardId[idx] ) );
        st.claim[idx] = "";
    }

    String title = weAwardTitle[idx];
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
    if ( we_feature_awards.integer != 1 )
        return WE_AWARD_ADMIN_UNKNOWN;
    int idx = WE_Awards_FindIndex( id );
    if ( idx < 0 )
        return WE_AWARD_ADMIN_UNKNOWN;
    if ( @target == null || WE_SteamId( target ).len() == 0 )
        return WE_AWARD_ADMIN_NO_STEAM;
    int pn = target.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return WE_AWARD_ADMIN_NO_STEAM;
    WE_AwardClient @st = @weAwardClients[pn];
    WE_Awards_EnsureLoaded( target, st );
    WE_Awards_ApplyGrant( target, st, idx );
    return WE_AWARD_ADMIN_OK;
}

int WE_Awards_AdminRemove( Client @target, const String &in id )
{
    if ( we_feature_awards.integer != 1 )
        return WE_AWARD_ADMIN_UNKNOWN;
    int idx = WE_Awards_FindIndex( id );
    if ( idx < 0 )
        return WE_AWARD_ADMIN_UNKNOWN;
    if ( @target == null || WE_SteamId( target ).len() == 0 )
        return WE_AWARD_ADMIN_NO_STEAM;
    if ( !WE_Awards_RemoveIndex( target, idx ) )
        return WE_AWARD_ADMIN_NONE;
    return WE_AWARD_ADMIN_OK;
}

void WE_Awards_ClearSlot( int playerNum )
{
    if ( playerNum < 0 || playerNum >= maxClients )
        return;
    weAwardClients[playerNum].Clear();
}

bool WE_Awards_EvalCondition( int rule )
{
    int count = weAwardRuleTokenCount[rule];
    if ( count <= 0 )
        return true;
    int sp = 0;
    int base = rule * WE_MAX_RPN;
    for ( int t = 0; t < count; t++ )
    {
        int kind = weAwardRuleTokenKind[base + t];
        int value = weAwardRuleTokenValue[base + t];
        if ( kind == WE_RPN_FACT )
        {
            if ( sp >= WE_MAX_RPN )
                return false;
            weAwardEvalStack[sp] = weAwardFacts[value];
            sp++;
        }
        else if ( kind == WE_RPN_CONST )
        {
            if ( sp >= WE_MAX_RPN )
                return false;
            weAwardEvalStack[sp] = value;
            sp++;
        }
        else if ( kind == WE_RPN_NOT )
        {
            if ( sp < 1 )
                return false;
            weAwardEvalStack[sp - 1] = weAwardEvalStack[sp - 1] != 0 ? 0 : 1;
        }
        else
        {
            if ( sp < 2 )
                return false;
            int b = weAwardEvalStack[sp - 1];
            int a = weAwardEvalStack[sp - 2];
            sp -= 2;
            int result = 0;
            if ( kind == WE_RPN_AND )
                result = ( a != 0 && b != 0 ) ? 1 : 0;
            else if ( kind == WE_RPN_OR )
                result = ( a != 0 || b != 0 ) ? 1 : 0;
            else if ( kind == WE_RPN_EQ )
                result = ( a == b ) ? 1 : 0;
            else if ( kind == WE_RPN_NE )
                result = ( a != b ) ? 1 : 0;
            else if ( kind == WE_RPN_LT )
                result = ( a < b ) ? 1 : 0;
            else if ( kind == WE_RPN_LE )
                result = ( a <= b ) ? 1 : 0;
            else if ( kind == WE_RPN_GT )
                result = ( a > b ) ? 1 : 0;
            else if ( kind == WE_RPN_GE )
                result = ( a >= b ) ? 1 : 0;
            if ( sp >= WE_MAX_RPN )
                return false;
            weAwardEvalStack[sp] = result;
            sp++;
        }
    }
    return sp == 1 && weAwardEvalStack[0] != 0;
}

void WE_Awards_ClearAggregate( WE_AwardClient @st, int rule )
{
    st.aggCount[rule] = 0;
    st.aggSum[rule] = 0;
    st.aggWindowStart[rule] = 0;
    st.aggWindowActive[rule] = false;
}

bool WE_Awards_EvaluateRule( Client @client, WE_AwardClient @st, int rule )
{
    if ( rule < 0 || rule >= weAwardRuleCount )
        return false;
    int idx = weAwardRuleAward[rule];
    if ( idx < 0 || idx >= weAwardCount )
        return false;

    // Skip rules whose award is already claimed for this period. This keeps
    // spammy trigger conditions cheap and prevents stale aggregate/hold state
    // from leaking into the next period.
    String token;
    if ( !WE_Awards_CanGrant( st, idx, token ) )
    {
        if ( st.holdStart[rule] != 0 || st.holdActive[rule] )
        {
            st.holdStart[rule] = 0;
            st.holdActive[rule] = false;
        }
        if ( st.aggCount[rule] != 0 || st.aggSum[rule] != 0 || st.aggWindowActive[rule] )
            WE_Awards_ClearAggregate( st, rule );
        return false;
    }

    bool matched = WE_Awards_EvalCondition( rule );
    int trigger = weAwardRuleTrigger[rule];
    int holdMs = weAwardRuleHoldMs[rule];
    if ( trigger == WE_AWARD_TRIGGER_TICK && holdMs > 0 )
    {
        if ( !matched )
        {
            st.holdStart[rule] = 0;
            st.holdActive[rule] = false;
            return false;
        }
        if ( !st.holdActive[rule] || levelTime < st.holdStart[rule] )
        {
            st.holdActive[rule] = true;
            st.holdStart[rule] = levelTime;
        }
        if ( levelTime - st.holdStart[rule] < uint( holdMs ) )
            return false;
        if ( WE_Awards_TryGrantIndex( client, idx ) )
        {
            st.holdStart[rule] = 0;
            st.holdActive[rule] = false;
            return true;
        }
        return false;
    }

    if ( !matched )
        return false;

    int agg = weAwardRuleAggType[rule];
    if ( agg == WE_AWARD_AGG_NONE )
        return WE_Awards_TryGrantIndex( client, idx );

    int scope = weAwardRuleAggScope[rule];
    if ( scope == WE_AWARD_SCOPE_DURATION )
    {
        uint windowMs = uint( weAwardRuleAggWindowMs[rule] );
        if ( !st.aggWindowActive[rule] || levelTime < st.aggWindowStart[rule]
             || levelTime - st.aggWindowStart[rule] > windowMs )
        {
            st.aggWindowActive[rule] = true;
            st.aggWindowStart[rule] = levelTime;
            st.aggCount[rule] = 0;
            st.aggSum[rule] = 0;
        }
    }

    if ( agg == WE_AWARD_AGG_COUNT )
        st.aggCount[rule] += 1;
    else if ( agg == WE_AWARD_AGG_SUM )
        st.aggSum[rule] += weAwardFacts[weAwardRuleAggSumFact[rule]];

    int threshold = weAwardRuleAggThreshold[rule];
    bool reached = false;
    if ( agg == WE_AWARD_AGG_COUNT )
        reached = ( st.aggCount[rule] >= threshold );
    else
        reached = ( st.aggSum[rule] >= threshold );
    if ( !reached )
        return false;

    if ( WE_Awards_TryGrantIndex( client, idx ) )
    {
        WE_Awards_ClearAggregate( st, rule );
        return true;
    }
    return false;
}

void WE_Awards_Dispatch( Client @client, WE_AwardClient @st, int trigger )
{
    if ( @client == null || @st == null )
        return;
    if ( trigger < 0 || trigger >= WE_AWARD_TRIGGER_TOTAL )
        return;
    if ( WE_SteamId( client ).len() == 0 )
        return;
    int count = weAwardRuleBucketCount[trigger];
    if ( count <= 0 )
        return;
    WE_Awards_EnsureLoaded( client, st );
    int base = trigger * WE_MAX_RULES;
    for ( int i = 0; i < count; i++ )
        WE_Awards_EvaluateRule( client, st, weAwardRuleBucket[base + i] );
}

void WE_Awards_UpdateStillState( Client @client, WE_AwardClient @st )
{
    Entity @ent = @client.getEnt();
    if ( @ent == null || ent.team == TEAM_SPECTATOR || ent.isGhosting()
         || ent.health <= 0 )
    {
        st.stillInit = false;
        st.stillFlag = false;
        return;
    }

    float x = ent.origin.x;
    float y = ent.origin.y;
    float z = ent.origin.z;
    if ( !st.stillInit )
    {
        st.stillX = x;
        st.stillY = y;
        st.stillZ = z;
        st.stillInit = true;
        st.stillFlag = false;
        return;
    }
    if ( x == st.stillX && y == st.stillY && z == st.stillZ )
        st.stillFlag = true;
    else
    {
        st.stillX = x;
        st.stillY = y;
        st.stillZ = z;
        st.stillFlag = false;
    }
}

void WE_Awards_ThinkCarrierClient( Client @client, WE_AwardClient @st, Entity @ent )
{
    bool carrying = ( ( ent.effects & EF_CARRIER ) != 0 );
    if ( !st.carrierInit )
    {
        st.carrierInit = true;
        st.carrierFlag = carrying;
        return;
    }
    if ( carrying && !st.carrierFlag )
    {
        WE_Awards_BeginEvent( client, st );
        weAwardFacts[WE_AWARD_FACT_CARRIER] = 1;
        WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_CARRIER );
    }
    st.carrierFlag = carrying;
}

void WE_Awards_ThinkItemsClient( Client @client, WE_AwardClient @st )
{
    if ( !st.itemBaselineReady )
    {
        for ( int tag = 0; tag < WE_AWARD_ITEM_TAG_MAX; tag++ )
            st.itemCounts[tag] = client.inventoryCount( tag );
        st.itemBaselineReady = true;
        return;
    }
    for ( int tag = 1; tag < WE_AWARD_ITEM_TAG_MAX; tag++ )
    {
        int current = client.inventoryCount( tag );
        int previous = st.itemCounts[tag];
        if ( current < previous )
        {
            st.itemCounts[tag] = current;
            continue;
        }
        if ( current <= previous )
            continue;
        int gained = current - previous;
        st.itemCounts[tag] = current;
        WE_Awards_BeginEvent( client, st );
        weAwardFacts[WE_AWARD_FACT_ITEM] = tag;
        weAwardFacts[WE_AWARD_FACT_AMOUNT] = gained;
        WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_ITEM );
    }
}

void WE_Awards_ThinkSlowClient( Client @client )
{
    if ( @client == null )
        return;
    if ( client.state() <= CS_CONNECTING )
        return;
    if ( WE_SteamId( client ).len() == 0 )
        return;
    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return;
    int pn = client.playerNum;
    if ( pn < 0 || pn >= maxClients )
        return;

    WE_AwardClient @st = @weAwardClients[pn];
    WE_Awards_UpdateStillState( client, st );

    if ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_TICK] > 0 )
    {
        WE_Awards_BeginEvent( client, st );
        Vec3 vel = ent.velocity;
        vel.z = 0;
        weAwardFacts[WE_AWARD_FACT_SPEED] = int( vel.length() );
        WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_TICK );
    }
    if ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_CARRIER] > 0 )
        WE_Awards_ThinkCarrierClient( client, st, ent );
    if ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_ITEM] > 0 )
        WE_Awards_ThinkItemsClient( client, st );

    bool needShots = ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_SHOTS] > 0 );
    bool needHits = ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_HITS] > 0 );
    if ( !needShots && !needHits )
        return;

    if ( !st.statsInit )
    {
        for ( int ammo = 1; ammo < AMMO_TOTAL; ammo++ )
        {
            st.statsShotsBase[ammo] = client.stats.accuracyShots( ammo );
            st.statsHitsBase[ammo] = client.stats.accuracyHits( ammo );
        }
        st.statsInit = true;
        return;
    }

    for ( int ammo = 1; ammo < AMMO_TOTAL; ammo++ )
    {
        if ( needShots )
        {
            int shots = client.stats.accuracyShots( ammo );
            int deltaShots = shots - st.statsShotsBase[ammo];
            if ( deltaShots < 0 )
                deltaShots = 0;
            st.statsShotsBase[ammo] = shots;
            if ( deltaShots > 0 )
            {
                WE_Awards_BeginEvent( client, st );
                weAwardFacts[WE_AWARD_FACT_AMMO] = ammo;
                weAwardFacts[WE_AWARD_FACT_AMOUNT] = deltaShots;
                WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_SHOTS );
            }
        }
        if ( needHits )
        {
            int hits = client.stats.accuracyHits( ammo );
            int deltaHits = hits - st.statsHitsBase[ammo];
            if ( deltaHits < 0 )
                deltaHits = 0;
            st.statsHitsBase[ammo] = hits;
            if ( deltaHits > 0 )
            {
                WE_Awards_BeginEvent( client, st );
                weAwardFacts[WE_AWARD_FACT_AMMO] = ammo;
                weAwardFacts[WE_AWARD_FACT_AMOUNT] = deltaHits;
                WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_HITS );
            }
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
    if ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_KEY] == 0 )
        return;

    for ( int key = 0; key < KEYICON_TOTAL && key < 32; key++ )
    {
        uint bit = uint( 1 ) << uint( key );
        if ( ( risen & bit ) == 0 )
            continue;
        WE_Awards_BeginEvent( client, st );
        weAwardFacts[WE_AWARD_FACT_KEY] = key;
        WE_Awards_Dispatch( client, st, WE_AWARD_TRIGGER_KEY );
    }
}

void WE_Awards_OnDmg( Client @attackerClient, const String &args )
{
    if ( !WE_Awards_InPlaytime() )
        return;
    int victimEntNum = args.getToken( 0 ).toInt();
    float damage = args.getToken( 1 ).toFloat();
    if ( damage <= 0 )
        return;
    int dmg = int( damage );
    if ( dmg <= 0 )
        return;

    Entity @victimEnt = @G_GetEntity( victimEntNum );
    if ( @victimEnt == null )
        return;
    Client @victim = @victimEnt.client;
    int vpn = -1;
    bool hasVictim = false;
    WE_AwardClient @vst = null;
    if ( @victim != null )
    {
        vpn = victim.playerNum;
        if ( vpn >= 0 && vpn < maxClients )
        {
            hasVictim = true;
            @vst = @weAwardClients[vpn];
        }
    }

    bool selfDmg = ( @attackerClient == null
                     || ( hasVictim && attackerClient.playerNum == victim.playerNum ) );
    int attackerWeapon = 0;
    if ( @attackerClient != null )
        attackerWeapon = attackerClient.weapon;
    int attackerAmmo = WE_Awards_AmmoForWeapon( attackerWeapon );

    float horizSpeed = 0;
    float separation = 0;
    Entity @attackerEnt = null;
    if ( @attackerClient != null )
        @attackerEnt = @attackerClient.getEnt();
    if ( @attackerEnt != null )
    {
        Vec3 vel = attackerEnt.velocity;
        vel.z = 0;
        horizSpeed = vel.length();
        Vec3 delta = attackerEnt.origin - victimEnt.origin;
        separation = delta.length();
    }
    bool victimAir = ( @victimEnt.groundEntity == null && victimEnt.waterLevel == 0 );
    bool victimCarrier = ( ( victimEnt.effects & EF_CARRIER ) != 0 );

    if ( hasVictim )
    {
        if ( vst.damageTakenLife > WE_AWARD_TIME_NONE - dmg )
            vst.damageTakenLife = WE_AWARD_TIME_NONE;
        else
            vst.damageTakenLife += dmg;
        vst.killsSinceDamage = 0;

        WE_Awards_BeginEvent( victim, vst );
        weAwardFacts[WE_AWARD_FACT_DAMAGE] = dmg;
        weAwardFacts[WE_AWARD_FACT_WEAPON] = attackerWeapon;
        weAwardFacts[WE_AWARD_FACT_AMMO] = attackerAmmo;
        weAwardFacts[WE_AWARD_FACT_DISTANCE] = int( separation );
        weAwardFacts[WE_AWARD_FACT_SPEED] = int( horizSpeed );
        weAwardFacts[WE_AWARD_FACT_VICTIM_AIRBORNE] = victimAir ? 1 : 0;
        weAwardFacts[WE_AWARD_FACT_VICTIM_CARRIER] = victimCarrier ? 1 : 0;
        WE_Awards_Dispatch( victim, vst, WE_AWARD_TRIGGER_DAMAGE_TAKEN );
    }

    if ( selfDmg || @attackerClient == null )
        return;
    int apn = attackerClient.playerNum;
    if ( apn < 0 || apn >= maxClients )
        return;
    WE_AwardClient @ast = @weAwardClients[apn];
    if ( ast.damageDealtLife > WE_AWARD_TIME_NONE - dmg )
        ast.damageDealtLife = WE_AWARD_TIME_NONE;
    else
        ast.damageDealtLife += dmg;
    if ( ast.damageDealtSession > WE_AWARD_TIME_NONE - dmg )
        ast.damageDealtSession = WE_AWARD_TIME_NONE;
    else
        ast.damageDealtSession += dmg;
    WE_Awards_BeginEvent( attackerClient, ast );
    weAwardFacts[WE_AWARD_FACT_DAMAGE] = dmg;
    weAwardFacts[WE_AWARD_FACT_WEAPON] = attackerWeapon;
    weAwardFacts[WE_AWARD_FACT_AMMO] = attackerAmmo;
    weAwardFacts[WE_AWARD_FACT_DISTANCE] = int( separation );
    weAwardFacts[WE_AWARD_FACT_SPEED] = int( horizSpeed );
    weAwardFacts[WE_AWARD_FACT_VICTIM_AIRBORNE] = victimAir ? 1 : 0;
    weAwardFacts[WE_AWARD_FACT_VICTIM_CARRIER] = victimCarrier ? 1 : 0;
    WE_Awards_Dispatch( attackerClient, ast, WE_AWARD_TRIGGER_DAMAGE_DEALT );
    WE_Awards_Dispatch( attackerClient, ast, WE_AWARD_TRIGGER_WEAPON_HIT );
}

void WE_Awards_OnKill( Client @attackerClient, const String &args )
{
    if ( !WE_Awards_InPlaytime() )
        return;
    int victimEntNum = args.getToken( 0 ).toInt();
    Entity @victimEnt = @G_GetEntity( victimEntNum );
    if ( @victimEnt == null || @victimEnt.client == null )
        return;
    Client @victim = @victimEnt.client;
    int vpn = victim.playerNum;
    if ( vpn < 0 || vpn >= maxClients )
        return;
    WE_AwardClient @vst = @weAwardClients[vpn];

    bool suicide = ( @attackerClient == null || attackerClient.playerNum == victim.playerNum );
    int attackerNum = suicide ? -1 : attackerClient.playerNum;

    if ( suicide )
    {
        vst.lastKiller = -1;
        vst.deathStreak = 0;
        vst.suicideStreak++;
        vst.killStreak = 0;
        vst.killsSinceDamage = 0;
        vst.deathsSession++;
        vst.ResetHolds();
        WE_Awards_BeginEvent( victim, vst );
        WE_Awards_Dispatch( victim, vst, WE_AWARD_TRIGGER_SUICIDE );
        return;
    }

    if ( attackerNum < 0 || attackerNum >= maxClients )
        return;
    WE_AwardClient @ast = @weAwardClients[attackerNum];

    int revenge = 0;
    if ( ast.lastKiller == victim.playerNum )
        revenge = ast.deathStreak;
    int deathStreak = 1;
    if ( vst.lastKiller == attackerNum )
        deathStreak = vst.deathStreak + 1;

    bool firstBlood = !weAwardsFirstBloodTaken;
    if ( firstBlood )
        weAwardsFirstBloodTaken = true;

    int attackerWeapon = attackerClient.weapon;
    int attackerAmmo = WE_Awards_AmmoForWeapon( attackerWeapon );

    float horizSpeed = 0;
    float separation = 0;
    bool victimAir = false;
    Entity @attackerEnt = @attackerClient.getEnt();
    if ( @attackerEnt != null )
    {
        Vec3 vel = attackerEnt.velocity;
        vel.z = 0;
        horizSpeed = vel.length();
        Vec3 delta = attackerEnt.origin - victimEnt.origin;
        separation = delta.length();
    }
    victimAir = ( @victimEnt.groundEntity == null && victimEnt.waterLevel == 0 );
    // Carrier effects may already be cleared by the gametype's kill handler;
    // the before-hook snapshot preserves the pre-kill state.
    bool victimCarrier = weAwardVictimCarrier[vpn]
                         || ( ( victimEnt.effects & EF_CARRIER ) != 0 );
    weAwardVictimCarrier[vpn] = false;

    // Victim state moved first so both event contexts see post-kill streaks.
    vst.lastKiller = attackerNum;
    vst.deathStreak = deathStreak;
    vst.suicideStreak = 0;
    vst.killStreak = 0;
    vst.killsSinceDamage = 0;
    vst.deathsSession++;
    vst.ResetHolds();

    ast.lastKillTime = levelTime;
    ast.hasLastKill = true;
    ast.killStreak++;
    ast.fragsRound++;
    ast.killsLife++;
    ast.killsSinceDamage++;
    ast.killsSession++;
    if ( ast.lastKiller == victim.playerNum )
    {
        ast.lastKiller = -1;
        ast.deathStreak = 0;
    }

    if ( WE_SteamId( attackerClient ).len() > 0 )
    {
        WE_Awards_BeginEvent( attackerClient, ast );
        weAwardFacts[WE_AWARD_FACT_WEAPON] = attackerWeapon;
        weAwardFacts[WE_AWARD_FACT_AMMO] = attackerAmmo;
        weAwardFacts[WE_AWARD_FACT_DISTANCE] = int( separation );
        weAwardFacts[WE_AWARD_FACT_SPEED] = int( horizSpeed );
        weAwardFacts[WE_AWARD_FACT_VICTIM_AIRBORNE] = victimAir ? 1 : 0;
        weAwardFacts[WE_AWARD_FACT_VICTIM_CARRIER] = victimCarrier ? 1 : 0;
        weAwardFacts[WE_AWARD_FACT_FIRST_BLOOD] = firstBlood ? 1 : 0;
        weAwardFacts[WE_AWARD_FACT_REVENGE_STREAK] = revenge;
        WE_Awards_Dispatch( attackerClient, ast, WE_AWARD_TRIGGER_KILL );
    }

    if ( WE_SteamId( victim ).len() > 0 )
    {
        WE_Awards_BeginEvent( victim, vst );
        weAwardFacts[WE_AWARD_FACT_WEAPON] = attackerWeapon;
        weAwardFacts[WE_AWARD_FACT_AMMO] = attackerAmmo;
        weAwardFacts[WE_AWARD_FACT_VICTIM_CARRIER] = victimCarrier ? 1 : 0;
        WE_Awards_Dispatch( victim, vst, WE_AWARD_TRIGGER_DEATH );
    }
}

void WE_Awards_OnPlayerSpawn( Client @client, WE_AwardClient @st )
{
    st.ClearLife();
    st.spawnTime = levelTime;
    st.hasSpawn = true;

    for ( int tag = 0; tag < WE_AWARD_ITEM_TAG_MAX; tag++ )
        st.itemCounts[tag] = client.inventoryCount( tag );
    st.itemBaselineReady = true;

    Entity @ent = @client.getEnt();
    st.carrierInit = true;
    st.carrierFlag = ( @ent != null && ( ent.effects & EF_CARRIER ) != 0 );
}

void WE_Awards_Think()
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( !WE_Awards_InPlaytime() )
        return;

    if ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_KEY] > 0 )
    {
        for ( int i = 0; i < maxClients; i++ )
            WE_Awards_ThinkKeysClient( G_GetClient( i ) );
    }

    bool needSlow = ( weAwardRuleBucketCount[WE_AWARD_TRIGGER_TICK] > 0
                      || weAwardRuleBucketCount[WE_AWARD_TRIGGER_SHOTS] > 0
                      || weAwardRuleBucketCount[WE_AWARD_TRIGGER_HITS] > 0
                      || weAwardRuleBucketCount[WE_AWARD_TRIGGER_ITEM] > 0
                      || weAwardRuleBucketCount[WE_AWARD_TRIGGER_CARRIER] > 0 );
    if ( !needSlow )
        return;
    if ( weAwardsNextThink > levelTime )
        return;
    weAwardsNextThink = levelTime + WE_AWARDS_THINK_MS;

    for ( int i = 0; i < maxClients; i++ )
        WE_Awards_ThinkSlowClient( G_GetClient( i ) );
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

int WE_Awards_OnScoreEventBefore( Client @client, const String &score_event, const String &args )
{
    if ( we_feature_awards.integer != 1 || score_event != "kill" )
        return WE_HOOK_CONTINUE;
    if ( !WE_Awards_InPlaytime() )
        return WE_HOOK_CONTINUE;

    Entity @victimEnt = @G_GetEntity( args.getToken( 0 ).toInt() );
    if ( @victimEnt == null || @victimEnt.client == null )
        return WE_HOOK_CONTINUE;
    int vpn = victimEnt.client.playerNum;
    if ( vpn >= 0 && vpn < maxClients )
        weAwardVictimCarrier[vpn] = ( ( victimEnt.effects & EF_CARRIER ) != 0 );
    return WE_HOOK_CONTINUE;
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

void WE_Awards_BeginNewRound()
{
    weAwardsRoundSeq++;
    weAwardsRoundToken = "r:" + weAwardsSessionToken + ":" + weAwardsRoundSeq;
}

void WE_Awards_OnMatchStateStarted()
{
    if ( we_feature_awards.integer != 1 )
        return;
    if ( match.getState() != MATCH_STATE_PLAYTIME )
        return;

    WE_Awards_BeginNewRound();
    weAwardsNextThink = 0;
    weAwardsFirstBloodTaken = false;
    for ( int i = 0; i < maxClients; i++ )
        weAwardClients[i].ClearRound();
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
    WE_Awards_OnPlayerSpawn( client, weAwardClients[pn] );
}

void WE_Awards_Init()
{
    if ( we_feature_awards.integer != 1 )
        return;

    WE_Awards_SeedIfMissing();
    WE_Awards_Load();
    weAwardsNextThink = 0;
    weAwardsFirstBloodTaken = false;
    weAwardsRoundSeq = 0;
    weAwardsRoundToken = "r:none";
    weAwardsSessionToken = "s:" + WE_UnixSeconds() + ":" + uint( rand() ) + ":" + uint( rand() );
    weAwardsCalendarValid = false;
    weAwardsCalendarSecond = 0;

    for ( int i = 0; i < maxClients; i++ )
    {
        weAwardVictimCarrier[i] = false;
        weAwardClients[i].Clear();
    }
}

void WE_Awards_Register()
{
    WE_Hooks_AddThinkAfter( @WE_Awards_Think );
    WE_Hooks_AddScoreEventBefore( @WE_Awards_OnScoreEventBefore );
    WE_Hooks_AddScoreEventAfter( @WE_Awards_OnScoreEvent );
    WE_Hooks_AddMatchStateStartedAfter( @WE_Awards_OnMatchStateStarted );
    WE_Hooks_AddPlayerRespawnAfter( @WE_Awards_OnPlayerRespawn );
}
