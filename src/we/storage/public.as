// Public named-document API for features and custom gametypes.
//
// Global documents are shared by every server on the host. Local documents are
// isolated under the current server ID. Callers supply a validated name and a
// scope; they never supply a path or interact with storage locks.

const int WE_KV_GLOBAL = 0;
const int WE_KV_LOCAL = 1;

String WE_KvFileName( const String &in name )
{
    if ( name.len() == 0 )
        return "";

    String n = name;
    if ( n.len() >= 4 && n.substr( n.len() - 4, 4 ).tolower() == ".txt" )
        n = n.substr( 0, n.len() - 4 );
    if ( !WE_IsIdentName( n ) )
        return "";
    return n;
}

String WE_KvFilePathScoped( const String &in name, int scope )
{
    String n = WE_KvFileName( name );
    if ( n.len() == 0 )
        return "";
    if ( scope == WE_KV_LOCAL )
        return WE_LocalPath( "kv/" + n + ".txt" );
    if ( scope == WE_KV_GLOBAL )
        return WE_GlobalPath( "kv/" + n + ".txt" );
    return "";
}

// Compatibility entry point: the original KV API is the global namespace.
String WE_KvFilePath( const String &in name )
{
    return WE_KvFilePathScoped( name, WE_KV_GLOBAL );
}

String WE_KvFileGetScoped( const String &in name, const String &in key, int scope )
{
    if ( we_enabled.integer != 1 )
        return "";

    String path = WE_KvFilePathScoped( name, scope );
    if ( path.len() == 0 )
        return "";
    return WE_StoreGet( path, key );
}

bool WE_KvFileSetScoped( const String &in name, const String &in key,
    const String &in value, int scope )
{
    if ( we_enabled.integer != 1 )
        return false;

    String n = WE_KvFileName( name );
    String path = WE_KvFilePathScoped( n, scope );
    if ( n.len() == 0 || path.len() == 0 )
        return false;

    String lockName = ( scope == WE_KV_LOCAL ? "kvl_" : "kvg_" ) + n;
    if ( !WE_StoreSet( path, lockName, key, value ) )
        return false;
    return WE_StoreFlushPath( path );
}

String WE_KvFileGet( const String &in name, const String &in key )
{
    return WE_KvFileGetScoped( name, key, WE_KV_GLOBAL );
}

void WE_KvFileSet( const String &in name, const String &in key, const String &in value )
{
    WE_KvFileSetScoped( name, key, value, WE_KV_GLOBAL );
}

String WE_KvGlobalGet( const String &in name, const String &in key )
{
    return WE_KvFileGetScoped( name, key, WE_KV_GLOBAL );
}

bool WE_KvGlobalSet( const String &in name, const String &in key, const String &in value )
{
    return WE_KvFileSetScoped( name, key, value, WE_KV_GLOBAL );
}

String WE_KvLocalGet( const String &in name, const String &in key )
{
    return WE_KvFileGetScoped( name, key, WE_KV_LOCAL );
}

bool WE_KvLocalSet( const String &in name, const String &in key, const String &in value )
{
    return WE_KvFileSetScoped( name, key, value, WE_KV_LOCAL );
}
