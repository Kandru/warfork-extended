// Storage engine — owns every persistent document write.
//
// Reads overlay queued changes on the latest file contents. Writes are queued
// per key, coalesced, and flushed as one locked load/merge/write per file.
// Merging only changed keys preserves unknown fields and concurrent changes
// made by another server. Critical operations call WE_StoreFlushPath directly;
// everything else is flushed once per frame or during shutdown.

const int WE_STORE_MAX_PENDING = 1024;
const int WE_STORE_MAX_FLUSH_PATHS = 64;
const int WE_STORE_OP_SET = 0;
const int WE_STORE_OP_DELETE = 1;
const int WE_STORE_OP_ADD = 2;

String[] weStorePath( WE_STORE_MAX_PENDING );
String[] weStoreLock( WE_STORE_MAX_PENDING );
String[] weStoreKey( WE_STORE_MAX_PENDING );
String[] weStoreValue( WE_STORE_MAX_PENDING );
int[] weStoreOp( WE_STORE_MAX_PENDING );
int[] weStoreDelta( WE_STORE_MAX_PENDING );
int weStorePendingCount = 0;

String[] weStoreFlushPaths( WE_STORE_MAX_FLUSH_PATHS );
int weStoreFlushPathCount = 0;

bool WE_Store_PendingHasPath( const String &in path )
{
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] == path )
            return true;
    }
    return false;
}

String WE_Store_ApplyPending( const String &in path, const String &in raw )
{
    String data = raw;
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] != path )
            continue;
        if ( weStoreOp[i] == WE_STORE_OP_DELETE )
        {
            data = WE_DocDelete( data, weStoreKey[i] );
        }
        else if ( weStoreOp[i] == WE_STORE_OP_ADD )
        {
            String current = WE_DocGet( data, weStoreKey[i] );
            int value = ( current.len() > 0 && current.isNumerical() ) ? current.toInt() : 0;
            value += weStoreDelta[i];
            if ( value <= 0 )
                data = WE_DocDelete( data, weStoreKey[i] );
            else
                data = WE_DocSet( data, weStoreKey[i], "" + value );
        }
        else
        {
            data = WE_DocSet( data, weStoreKey[i], weStoreValue[i] );
        }
    }
    return data;
}

void WE_Store_RemovePendingPath( const String &in path )
{
    int write = 0;
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] == path )
            continue;
        if ( write != i )
        {
            weStorePath[write] = weStorePath[i];
            weStoreLock[write] = weStoreLock[i];
            weStoreKey[write] = weStoreKey[i];
            weStoreValue[write] = weStoreValue[i];
            weStoreOp[write] = weStoreOp[i];
            weStoreDelta[write] = weStoreDelta[i];
        }
        write++;
    }
    weStorePendingCount = write;
    for ( int i = weStorePendingCount; i < WE_STORE_MAX_PENDING; i++ )
    {
        weStorePath[i] = "";
        weStoreLock[i] = "";
        weStoreKey[i] = "";
        weStoreValue[i] = "";
        weStoreOp[i] = WE_STORE_OP_SET;
        weStoreDelta[i] = 0;
    }
}

// Merge all pending keys for one file under one lock. On failure changes stay
// queued so a later frame or shutdown can retry without losing the update.
bool WE_StoreFlushPath( const String &in path )
{
    if ( path.len() == 0 || !WE_Store_PendingHasPath( path ) )
        return true;

    String lockName = "";
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] == path )
        {
            lockName = weStoreLock[i];
            break;
        }
    }
    if ( lockName.len() == 0 )
        return false;

    if ( !WE_TryLock( lockName ) )
        return false;

    String data = "";
    WE_LoadFile( path, data );
    data = WE_Store_ApplyPending( path, data );
    if ( !G_WriteFile( path, data ) )
    {
        WE_Unlock( lockName );
        return false;
    }
    WE_Unlock( lockName );
    WE_Store_RemovePendingPath( path );
    return true;
}

bool WE_StoreFlushAll()
{
    weStoreFlushPathCount = 0;
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        bool seen = false;
        for ( int p = 0; p < weStoreFlushPathCount; p++ )
        {
            if ( weStoreFlushPaths[p] == weStorePath[i] )
            {
                seen = true;
                break;
            }
        }
        if ( seen || weStoreFlushPathCount >= WE_STORE_MAX_FLUSH_PATHS )
            continue;
        weStoreFlushPaths[weStoreFlushPathCount] = weStorePath[i];
        weStoreFlushPathCount++;
    }

    bool ok = true;
    for ( int i = 0; i < weStoreFlushPathCount; i++ )
    {
        if ( !WE_StoreFlushPath( weStoreFlushPaths[i] ) )
            ok = false;
    }
    return ok;
}

bool WE_StoreQueue( const String &in path, const String &in lockName,
    const String &in key, const String &in value, int op, int delta )
{
    if ( path.len() == 0 || lockName.len() == 0 || key.len() == 0 )
        return false;

    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] != path || weStoreKey[i] != key )
            continue;
        weStoreLock[i] = lockName;
        if ( op == WE_STORE_OP_ADD && weStoreOp[i] == WE_STORE_OP_ADD )
        {
            weStoreDelta[i] += delta;
            return true;
        }
        if ( op == WE_STORE_OP_ADD && weStoreOp[i] == WE_STORE_OP_SET )
        {
            int base = ( weStoreValue[i].len() > 0 && weStoreValue[i].isNumerical() )
                ? weStoreValue[i].toInt() : 0;
            int nextValue = base + delta;
            if ( nextValue <= 0 )
            {
                weStoreValue[i] = "";
                weStoreOp[i] = WE_STORE_OP_DELETE;
            }
            else
            {
                weStoreValue[i] = "" + nextValue;
            }
            return true;
        }
        if ( op == WE_STORE_OP_ADD && weStoreOp[i] == WE_STORE_OP_DELETE )
        {
            if ( delta <= 0 )
                return true;
            weStoreValue[i] = "" + delta;
            weStoreOp[i] = WE_STORE_OP_SET;
            return true;
        }
        weStoreValue[i] = value;
        weStoreOp[i] = op;
        weStoreDelta[i] = delta;
        return true;
    }

    if ( weStorePendingCount >= WE_STORE_MAX_PENDING )
    {
        WE_StoreFlushAll();
        if ( weStorePendingCount >= WE_STORE_MAX_PENDING )
        {
            G_Print( "WE storage queue full; write dropped.\n" );
            return false;
        }
    }

    int slot = weStorePendingCount;
    weStorePath[slot] = path;
    weStoreLock[slot] = lockName;
    weStoreKey[slot] = key;
    weStoreValue[slot] = value;
    weStoreOp[slot] = op;
    weStoreDelta[slot] = delta;
    weStorePendingCount++;
    return true;
}

bool WE_StoreSet( const String &in path, const String &in lockName,
    const String &in key, const String &in value )
{
    String k = WE_SanitizeKey( key );
    if ( k.len() == 0 )
        return false;
    return WE_StoreQueue( path, lockName, k, WE_SanitizeField( value ),
        WE_STORE_OP_SET, 0 );
}

bool WE_StoreDelete( const String &in path, const String &in lockName,
    const String &in key )
{
    String k = WE_SanitizeKey( key );
    if ( k.len() == 0 )
        return false;
    return WE_StoreQueue( path, lockName, k, "", WE_STORE_OP_DELETE, 0 );
}

// Commit-time numeric addition: concurrent writers add to the latest value
// rather than overwriting a count read in another process.
int WE_StoreAdd( const String &in path, const String &in lockName,
    const String &in key, int delta )
{
    String k = WE_SanitizeKey( key );
    if ( k.len() == 0 )
        return 0;
    String current = WE_StoreGet( path, k );
    int value = ( current.len() > 0 && current.isNumerical() ) ? current.toInt() : 0;
    if ( value < 0 )
        value = 0;
    if ( !WE_StoreQueue( path, lockName, k, "", WE_STORE_OP_ADD, delta ) )
        return value;
    value += delta;
    return value < 0 ? 0 : value;
}

bool WE_StoreSetDocument( const String &in path, const String &in lockName,
    const String &in document )
{
    bool ok = true;
    String line;
    uint pos = 0;
    while ( WE_NextLine( document, pos, line, pos ) )
    {
        if ( line.len() == 0 || line.substr( 0, 1 ) == "#" )
            continue;
        String k;
        String v;
        if ( !WE_SplitKeyValue( line, k, v ) )
            continue;
        if ( !WE_StoreSet( path, lockName, k, v ) )
            ok = false;
    }
    return ok;
}

// Remove one queued key after a failed critical flush so callers can report
// failure without leaving a hidden write that commits later.
bool WE_StoreDiscardPending( const String &in path, const String &in key )
{
    String k = WE_SanitizeKey( key );
    for ( int i = 0; i < weStorePendingCount; i++ )
    {
        if ( weStorePath[i] != path || weStoreKey[i] != k )
            continue;
        for ( int j = i; j < weStorePendingCount - 1; j++ )
        {
            weStorePath[j] = weStorePath[j + 1];
            weStoreLock[j] = weStoreLock[j + 1];
            weStoreKey[j] = weStoreKey[j + 1];
            weStoreValue[j] = weStoreValue[j + 1];
            weStoreOp[j] = weStoreOp[j + 1];
            weStoreDelta[j] = weStoreDelta[j + 1];
        }
        weStorePendingCount--;
        weStorePath[weStorePendingCount] = "";
        weStoreLock[weStorePendingCount] = "";
        weStoreKey[weStorePendingCount] = "";
        weStoreValue[weStorePendingCount] = "";
        weStoreOp[weStorePendingCount] = WE_STORE_OP_SET;
        weStoreDelta[weStorePendingCount] = 0;
        return true;
    }
    return false;
}

bool WE_StoreExists( const String &in path )
{
    return WE_FileExists( path ) || WE_Store_PendingHasPath( path );
}

String WE_StoreLoad( const String &in path )
{
    String data = "";
    WE_LoadFile( path, data );
    return WE_Store_ApplyPending( path, data );
}

String WE_StoreGet( const String &in path, const String &in key )
{
    String k = WE_SanitizeKey( key );
    if ( k.len() == 0 )
        return "";
    return WE_DocGet( WE_StoreLoad( path ), k );
}

// Whole-document replacement is reserved for seeding and one-time migrations.
bool WE_StoreReplace( const String &in path, const String &in lockName,
    const String &in content )
{
    if ( path.len() == 0 || lockName.len() == 0 )
        return false;
    if ( !WE_StoreFlushPath( path ) )
        return false;
    if ( !WE_TryLock( lockName ) )
        return false;
    bool ok = G_WriteFile( path, content );
    WE_Unlock( lockName );
    return ok;
}

bool WE_StoreAppend( const String &in path, const String &in lockName,
    const String &in content )
{
    if ( path.len() == 0 || lockName.len() == 0 || content.len() == 0 )
        return false;
    if ( !WE_TryLock( lockName ) )
        return false;
    bool ok = G_AppendToFile( path, content );
    WE_Unlock( lockName );
    return ok;
}

void WE_Store_OnThink()
{
    WE_StoreFlushAll();
}

void WE_Store_OnShutdown()
{
    WE_StoreFlushAll();
}

void WE_Store_Register()
{
    WE_Hooks_AddThinkAfter( @WE_Store_OnThink );
    WE_Hooks_AddShutdown( @WE_Store_OnShutdown );
}
