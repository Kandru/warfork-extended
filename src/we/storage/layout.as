// Storage identity and directory layout.
//
// Every persisted document is either global (shared by all servers on this
// host) or local (owned by one server). Nothing outside storage builds these
// paths directly.

const String WE_GLOBAL_ROOT = "global/";
const String WE_SERVERS_ROOT = "servers/";
const String WE_STORAGE_ROOT = ".storage/";
const int WE_SERVER_ID_MAX = 40;

Cvar we_server_id( "we_server_id", "", 0 );
Cvar we_sv_hostname( "sv_hostname", "", 0 );
Cvar we_net_ip( "net_ip", "", 0 );
Cvar we_net_port( "net_port", "44400", 0 );

String weServerId = "";
bool weServerIdResolved = false;

bool WE_Layout_ValidServerId( const String &in id )
{
    if ( id.len() == 0 || id.len() > WE_SERVER_ID_MAX )
        return false;
    for ( uint i = 0; i < id.len(); i++ )
    {
        String ch = id.substr( i, 1 );
        bool alpha = WE_CharInSet( ch, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ" );
        bool digit = WE_CharInSet( ch, "0123456789" );
        if ( i == 0 )
        {
            if ( !alpha && !digit )
                return false;
        }
        else if ( !alpha && !digit && ch != "_" && ch != "-" )
        {
            return false;
        }
    }
    return true;
}

String WE_Layout_Hash8( const String &in text )
{
    uint hash = 2166136261;
    for ( uint i = 0; i < text.len(); i++ )
    {
        hash = hash ^ WE_StringCharRank( text.substr( i, 1 ) );
        hash = hash * 16777619;
    }
    String hex = "0123456789abcdef";
    String result = "";
    for ( int shift = 28; shift >= 0; shift -= 4 )
        result += hex.substr( int( ( hash >> shift ) & 15 ), 1 );
    return result;
}

String WE_Layout_HostSlug( const String &in host )
{
    String result = "";
    bool lastDash = true;
    for ( uint i = 0; i < host.len(); i++ )
    {
        String ch = host.substr( i, 1 ).tolower();
        bool alpha = WE_CharInSet( ch, "abcdefghijklmnopqrstuvwxyz" );
        bool digit = WE_CharInSet( ch, "0123456789" );
        if ( alpha || digit )
        {
            if ( result.len() < 24 )
                result += ch;
            lastDash = false;
        }
        else if ( !lastDash && result.len() < 24 )
        {
            result += "-";
            lastDash = true;
        }
    }
    while ( result.len() > 0 && result.substr( result.len() - 1, 1 ) == "-" )
        result = result.substr( 0, result.len() - 1 );
    return result.len() > 0 ? result : "server";
}

String WE_Layout_AutoServerId()
{
    String host = WE_Trim( WE_StripColors( we_sv_hostname.string ) ).tolower();
    String port = WE_Trim( we_net_port.string );
    if ( port.len() == 0 )
        port = "0";
    String slug = WE_Layout_HostSlug( host );
    String id = slug + "-" + WE_Layout_Hash8( host + ":" + port );
    if ( !WE_Layout_ValidServerId( id ) )
        return "server-" + WE_Layout_Hash8( host + ":" + port );
    return id;
}

void WE_Layout_Init()
{
    String configured = WE_Trim( we_server_id.string );
    if ( configured.len() == 0 )
    {
        weServerId = WE_Layout_AutoServerId();
        weServerIdResolved = true;
        return;
    }
    if ( !WE_Layout_ValidServerId( configured ) )
    {
        G_Print( "WE: invalid we_server_id; using generated server ID.\n" );
        weServerId = WE_Layout_AutoServerId();
        weServerIdResolved = true;
        return;
    }
    weServerId = configured;
    weServerIdResolved = true;
}

void WE_Layout_Ensure()
{
    if ( !weServerIdResolved )
        WE_Layout_Init();
}

String WE_Layout_ServerId()
{
    WE_Layout_Ensure();
    return weServerId;
}

String WE_GlobalPath( const String &in relative )
{
    return WE_ROOT + WE_GLOBAL_ROOT + relative;
}

String WE_LocalPath( const String &in relative )
{
    WE_Layout_Ensure();
    return WE_ROOT + WE_SERVERS_ROOT + weServerId + "/" + relative;
}

String WE_StoragePath( const String &in relative )
{
    return WE_ROOT + WE_STORAGE_ROOT + relative;
}

// One host-wide lock covers every persisted document, including local files.
// Keeping a single lock lets a batch spanning global and local documents commit
// under one acquisition and avoids lock-ordering deadlocks.
String WE_StorageLockPath()
{
    return WE_ROOT + "lock.txt";
}
