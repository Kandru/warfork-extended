// Modal admission policy. Locks are tied to server lifecycle (for example an
// active map vote), never to whether a client still has a menu open.

const int WE_UI_MAX_LOCKS = 8;

class WE_UI_Lock
{
    bool active;
    String owner;
    int mode;
    String reason;
    int reasonKey;

    WE_UI_Lock()
    {
        this.active = false;
        this.owner = "";
        this.mode = WE_UI_LOCK_NORMAL;
        this.reason = "";
        this.reasonKey = -1;
    }
}

WE_UI_Lock@[] weUILocks;

void WE_UI_Policy_Init()
{
    weUILocks.resize( WE_UI_MAX_LOCKS );
    for ( uint i = 0; i < weUILocks.length(); i++ )
        @weUILocks[i] = WE_UI_Lock();
}

bool WE_UI_PolicyAllows( const String &in provider, int menuClass )
{
    for ( uint i = 0; i < weUILocks.length(); i++ )
    {
        WE_UI_Lock@ lock = @weUILocks[i];
        if ( @lock == null || !lock.active )
            continue;
        if ( provider == lock.owner )
            continue;
        if ( lock.mode == WE_UI_LOCK_STRICT )
            return false;
        if ( menuClass != WE_UI_KIND_CRITICAL )
            return false;
    }
    return true;
}

String WE_UI_PolicyReason()
{
    for ( uint i = 0; i < weUILocks.length(); i++ )
    {
        WE_UI_Lock@ lock = @weUILocks[i];
        if ( @lock == null || !lock.active )
            continue;
        if ( lock.reasonKey >= 0 && lock.reasonKey < int( WE_I18N_COUNT ) )
            return WE_T( WE_I18nKey( lock.reasonKey ) );
        if ( lock.reason.len() > 0 )
            return lock.reason;
    }
    return WE_T( WE_I18N_UI_UNAVAILABLE );
}

// Remove outstanding tokens denied by current locks.
void WE_UI_PolicyRevokeTokens()
{
    if ( weUISessions.length() != uint( maxClients ) )
        return;
    for ( int c = 0; c < maxClients; c++ )
    {
        WE_UI_Session@ session = @weUISessions[c];
        if ( @session == null )
            continue;
        for ( int i = 0; i < WE_UI_TOKEN_SLOTS; i++ )
        {
            WE_UI_Token@ token = @session.slots[i];
            if ( @token == null )
                continue;
            if ( WE_UI_PolicyAllows( token.provider, token.menuClass ) )
                continue;
            @session.slots[i] = null;
        }
    }
}


// Idempotent for the same owner: updating mode replaces the old mode and
// revokes tokens that the new policy denies.
bool WE_UI_PolicyAcquireInternal( const String &in owner, int mode,
    const String &in reason, int reasonKey )
{
    if ( owner.len() == 0 )
        return false;
    if ( mode != WE_UI_LOCK_NORMAL && mode != WE_UI_LOCK_STRICT )
        return false;
    if ( weUILocks.length() != uint( WE_UI_MAX_LOCKS ) )
        WE_UI_Policy_Init();

    WE_UI_Lock@ target = null;
    for ( uint i = 0; i < weUILocks.length(); i++ )
    {
        WE_UI_Lock@ lock = @weUILocks[i];
        if ( @lock == null )
            continue;
        if ( lock.active && lock.owner == owner )
        {
            @target = @lock;
            break;
        }
        if ( !lock.active && @target == null )
            @target = @lock;
    }
    if ( @target == null )
        return false;

    target.active = true;
    target.owner = owner;
    target.mode = mode;
    target.reason = reason;
    target.reasonKey = reasonKey;
    WE_UI_PolicyRevokeTokens();
    return true;
}

bool WE_UI_PolicyAcquire( const String &in owner, int mode, const String &in reason )
{
    return WE_UI_PolicyAcquireInternal( owner, mode, reason, -1 );
}

// Store an i18n key rather than a pretranslated string so every viewer reads
// the modal denial reason in their own language.
bool WE_UI_PolicyAcquireKey( const String &in owner, int mode, WE_I18nKey reasonKey )
{
    return WE_UI_PolicyAcquireInternal( owner, mode, "", int( reasonKey ) );
}


bool WE_UI_PolicyRelease( const String &in owner )
{
    bool found = false;
    for ( uint i = 0; i < weUILocks.length(); i++ )
    {
        WE_UI_Lock@ lock = @weUILocks[i];
        if ( @lock == null || !lock.active || lock.owner != owner )
            continue;
        lock.active = false;
        lock.owner = "";
        lock.reason = "";
        lock.reasonKey = -1;
        found = true;
    }
    return found;
}
