// Storage engine — owns every persistent document read and write.
//
// Documents are loaded once into an in-memory cache and become the running
// source of truth for this map. Writes update the cached document immediately,
// are coalesced per key, and are flushed as one locked merge/write per file.
// Flushes happen at map end (shutdown), for critical operations, and on
// explicit reloads. Merging only changed keys preserves unknown fields and
// concurrent changes made by another server.

const int WE_STORE_MAX_PENDING = 1024;
const int WE_STORE_MAX_FLUSH_PATHS = 64;
const int WE_STORE_OP_SET = 0;
const int WE_STORE_OP_DELETE = 1;
const int WE_STORE_OP_ADD = 2;

String[] weStoreDocPath;
String[] weStoreDocData;
int[] weStoreBuckets;

String[] weStorePath( WE_STORE_MAX_PENDING );
String[] weStoreLock( WE_STORE_MAX_PENDING );
String[] weStoreKey( WE_STORE_MAX_PENDING );
String[] weStoreValue( WE_STORE_MAX_PENDING );
int[] weStoreOp( WE_STORE_MAX_PENDING );
int[] weStoreDelta( WE_STORE_MAX_PENDING );
int weStorePendingCount = 0;

String[] weStoreFlushPaths( WE_STORE_MAX_FLUSH_PATHS );
int weStoreFlushPathCount = 0;

uint WE_Store_HashPath( const String &in path )
{
    uint hash = 2166136261;
    for ( uint i = 0; i < path.len(); i++ )
    {
        hash = hash ^ WE_StringCharRank( path.substr( i, 1 ) );
        hash = hash * 16777619;
    }
    return hash;
}

void WE_Store_BucketInsert( const String &in path, int docIdx )
{
    uint mask = uint( weStoreBuckets.length() - 1 );
    uint slot = WE_Store_HashPath( path ) & mask;
    while ( weStoreBuckets[int( slot )] != 0 )
        slot = ( slot + 1 ) & mask;
    weStoreBuckets[int( slot )] = docIdx + 1;
}

void WE_Store_Rehash( int size )
{
    if ( size < 64 )
        size = 64;
    // Power of two keeps probing cheap with a mask.
    int pow2 = 64;
    while ( pow2 < size )
        pow2 *= 2;
    weStoreBuckets.resize( pow2 );
    for ( int i = 0; i < pow2; i++ )
        weStoreBuckets[i] = 0;
    for ( uint i = 0; i < weStoreDocPath.length(); i++ )
        WE_Store_BucketInsert( weStoreDocPath[i], int( i ) );
}

int WE_Store_FindDoc( const String &in path )
{
    if ( path.len() == 0 || weStoreBuckets.length() == 0 )
        return -1;
    uint mask = uint( weStoreBuckets.length() - 1 );
    uint slot = WE_Store_HashPath( path ) & mask;
    uint probes = 0;
    while ( probes < weStoreBuckets.length() )
    {
        int entry = weStoreBuckets[int( slot )];
        if ( entry == 0 )
            return -1;
        int idx = entry - 1;
        if ( weStoreDocPath[idx] == path )
            return idx;
        slot = ( slot + 1 ) & mask;
        probes++;
    }
    return -1;
}

int WE_Store_AddDoc( const String &in path, const String &in data )
{
    int idx = int( weStoreDocPath.length() );
    weStoreDocPath.insertLast( path );
    weStoreDocData.insertLast( data );
    if ( weStoreBuckets.length() == 0
         || weStoreDocPath.length() * 10 > weStoreBuckets.length() * 7 )
    {
        int nextSize = weStoreBuckets.length() == 0 ? 64 : int( weStoreBuckets.length() ) * 2;
        WE_Store_Rehash( nextSize );
    }
    else
    {
        WE_Store_BucketInsert( path, idx );
    }
    return idx;
}

void WE_Store_SetDoc( const String &in path, const String &in data )
{
    int idx = WE_Store_FindDoc( path );
    if ( idx >= 0 )
    {
        weStoreDocData[idx] = data;
        return;
    }
    WE_Store_AddDoc( path, data );
}

void WE_Store_RemoveDoc( const String &in path )
{
    int idx = WE_Store_FindDoc( path );
    if ( idx < 0 )
        return;
    uint len = weStoreDocPath.length();
    for ( uint i = uint( idx ); i + 1 < len; i++ )
    {
        weStoreDocPath[i] = weStoreDocPath[i + 1];
        weStoreDocData[i] = weStoreDocData[i + 1];
    }
    weStoreDocPath.resize( len - 1 );
    weStoreDocData.resize( len - 1 );
    WE_Store_Rehash( int( weStoreBuckets.length() ) );
}

void WE_Store_ClearCache()
{
    if ( weStorePendingCount > 0 )
        return;
    weStoreDocPath.resize( 0 );
    weStoreDocData.resize( 0 );
    weStoreBuckets.resize( 0 );
}

// Loads an existing file once. Missing files are intentionally left uncached
// so a file created later (for example before the first join) can be read.
int WE_Store_LoadIntoCache( const String &in path )
{
    int idx = WE_Store_FindDoc( path );
    if ( idx >= 0 )
        return idx;
    String data = "";
    if ( !WE_LoadFile( path, data ) )
        return -1;
    return WE_Store_AddDoc( path, data );
}

int WE_Store_EnsureDocForWrite( const String &in path )
{
    int idx = WE_Store_LoadIntoCache( path );
    if ( idx >= 0 )
        return idx;
    return WE_Store_AddDoc( path, "" );
}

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

void WE_StoreReload( const String &in path )
{
    if ( path.len() == 0 )
        return;
    String data = "";
    bool exists = WE_LoadFile( path, data );
    if ( exists || WE_Store_PendingHasPath( path ) )
    {
        data = WE_Store_ApplyPending( path, data );
        WE_Store_SetDoc( path, data );
        return;
    }
    WE_Store_RemoveDoc( path );
}

void WE_Store_Preload( const String &in path )
{
    if ( path.len() > 0 )
        WE_Store_LoadIntoCache( path );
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
    int oldCount = weStorePendingCount;
    weStorePendingCount = write;
    for ( int i = weStorePendingCount; i < oldCount; i++ )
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
// queued so map end or a later critical flush can retry without losing data.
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
    // Keep the cached document identical to the merged file on disk.
    WE_Store_SetDoc( path, data );
    return true;
}

bool WE_StoreFlushPathAttempted( array<String> @attempted, const String &in path )
{
    if ( @attempted == null )
        return false;
    for ( uint i = 0; i < attempted.length(); i++ )
    {
        if ( attempted[i] == path )
            return true;
    }
    return false;
}

bool WE_StoreFlushAll()
{
    bool ok = true;
    array<String> attempted;
    while ( true )
    {
        weStoreFlushPathCount = 0;
        for ( int i = 0; i < weStorePendingCount; i++ )
        {
            String path = weStorePath[i];
            bool seen = false;
            for ( int p = 0; p < weStoreFlushPathCount; p++ )
            {
                if ( weStoreFlushPaths[p] == path )
                {
                    seen = true;
                    break;
                }
            }
            if ( seen || WE_StoreFlushPathAttempted( attempted, path ) )
                continue;
            if ( weStoreFlushPathCount >= WE_STORE_MAX_FLUSH_PATHS )
                break;
            weStoreFlushPaths[weStoreFlushPathCount] = path;
            weStoreFlushPathCount++;
        }
        if ( weStoreFlushPathCount == 0 )
            break;

        for ( int i = 0; i < weStoreFlushPathCount; i++ )
        {
            String path = weStoreFlushPaths[i];
            attempted.insertLast( path );
            if ( !WE_StoreFlushPath( path ) )
                ok = false;
        }
    }
    return ok;
}

void WE_Store_ApplyQueuedOp( const String &in path, const String &in key,
    const String &in value, int op, int delta )
{
    int idx = WE_Store_EnsureDocForWrite( path );
    if ( idx < 0 )
        return;
    if ( op == WE_STORE_OP_DELETE )
    {
        weStoreDocData[idx] = WE_DocDelete( weStoreDocData[idx], key );
    }
    else if ( op == WE_STORE_OP_ADD )
    {
        String current = WE_DocGet( weStoreDocData[idx], key );
        int count = ( current.len() > 0 && current.isNumerical() ) ? current.toInt() : 0;
        count += delta;
        if ( count <= 0 )
            weStoreDocData[idx] = WE_DocDelete( weStoreDocData[idx], key );
        else
            weStoreDocData[idx] = WE_DocSet( weStoreDocData[idx], key, "" + count );
    }
    else
    {
        weStoreDocData[idx] = WE_DocSet( weStoreDocData[idx], key, value );
    }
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
            weStoreDelta[i] += delta;
        else if ( op == WE_STORE_OP_ADD && weStoreOp[i] == WE_STORE_OP_SET )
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
        }
        else if ( op == WE_STORE_OP_ADD && weStoreOp[i] == WE_STORE_OP_DELETE )
        {
            if ( delta <= 0 )
            {
                WE_Store_ApplyQueuedOp( path, key, value, op, delta );
                return true;
            }
            weStoreValue[i] = "" + delta;
            weStoreOp[i] = WE_STORE_OP_SET;
        }
        else
        {
            weStoreValue[i] = value;
            weStoreOp[i] = op;
            weStoreDelta[i] = delta;
        }
        WE_Store_ApplyQueuedOp( path, key, value, op, delta );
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
    WE_Store_ApplyQueuedOp( path, key, value, op, delta );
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
        // Rebuild the cached view from disk plus remaining pending changes so
        // the discarded write is not visible to in-memory reads.
        WE_StoreReload( path );
        return true;
    }
    return false;
}

bool WE_StoreExists( const String &in path )
{
    if ( WE_Store_FindDoc( path ) >= 0 )
        return true;
    return WE_FileExists( path );
}

String WE_StoreLoad( const String &in path )
{
    int idx = WE_Store_LoadIntoCache( path );
    if ( idx < 0 )
        return "";
    return weStoreDocData[idx];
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
    if ( ok )
        WE_Store_SetDoc( path, content );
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
    if ( ok )
    {
        int idx = WE_Store_FindDoc( path );
        if ( idx >= 0 )
            weStoreDocData[idx] += content;
    }
    return ok;
}

void WE_Store_OnShutdown()
{
    WE_StoreFlushAll();
}

void WE_Store_Register()
{
    WE_Hooks_AddShutdown( @WE_Store_OnShutdown );
}
