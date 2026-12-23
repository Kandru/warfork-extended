// Public named-document API for features and custom gametypes.
// Paths and writes stay inside storage; callers only supply a validated name.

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

String WE_KvFilePath( const String &in name )
{
    String n = WE_KvFileName( name );
    if ( n.len() == 0 )
        return "";
    return WE_ROOT + "kv/" + n + ".txt";
}

String WE_KvFileGet( const String &in name, const String &in key )
{
    if ( we_enabled.integer != 1 )
        return "";

    String path = WE_KvFilePath( name );
    if ( path.len() == 0 )
        return "";
    return WE_StoreGet( path, key );
}

void WE_KvFileSet( const String &in name, const String &in key, const String &in value )
{
    if ( we_enabled.integer != 1 )
        return;

    String n = WE_KvFileName( name );
    if ( n.len() == 0 )
        return;

    String path = WE_KvFilePath( n );
    if ( !WE_StoreSet( path, "kv_" + n, key, value ) )
        return;
    WE_StoreFlushPath( path );
}
