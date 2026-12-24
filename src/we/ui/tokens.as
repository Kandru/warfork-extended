// Per-client opaque action tokens. A client may navigate the RmlUi history
// back to an earlier screen, so tokens remain valid until pruned or revoked
// by a menu lock. They are bound to the player identity and debounced.

const int WE_UI_TOKEN_SLOTS = 192;

class WE_UI_Token
{
    int id;
    String provider;
    int menuClass;
    String node;
    String params;
    int page;
    String action;
    bool used;
    uint lastUsed;
}

class WE_UI_Session
{
    String identity;
    int nextId;
    int cursor;
    WE_UI_Token@[] slots;

    WE_UI_Session()
    {
        this.identity = "";
        this.nextId = 1;
        this.cursor = 0;
        this.slots.resize( WE_UI_TOKEN_SLOTS );
    }
}

WE_UI_Session@[] weUISessions;

void WE_UI_Sessions_Init()
{
    weUISessions.resize( maxClients );
    for ( uint i = 0; i < weUISessions.length(); i++ )
        @weUISessions[i] = null;
}

String WE_UI_ClientIdentity( Client @client )
{
    if ( @client == null )
        return "";
    String steam = WE_SteamId( client );
    if ( steam.len() > 0 )
        return steam;
    return "slot:" + client.playerNum + ":" + client.name;
}

// Scope helper for per-user providers (for example future player settings):
// actions whose target identity is carried in server-owned params/actions can
// require that it matches the caller. This is not a substitute for each
// provider's own authorization callback.
bool WE_UI_ClientOwnsIdentity( Client @client, const String &in identity )
{
    if ( @client == null || identity.len() == 0 )
        return false;
    return WE_UI_ClientIdentity( client ) == identity;
}

int WE_UI_ClientIndex( Client @client )
{
    if ( @client == null )
        return -1;
    int num = client.playerNum;
    if ( num < 0 || num >= maxClients )
        return -1;
    return num;
}

WE_UI_Session@ WE_UI_SessionGet( Client @client, bool create )
{
    int index = WE_UI_ClientIndex( client );
    if ( index < 0 )
        return null;
    if ( weUISessions.length() != uint( maxClients ) )
        WE_UI_Sessions_Init();

    String identity = WE_UI_ClientIdentity( client );
    WE_UI_Session@ session = @weUISessions[index];
    if ( @session != null && session.identity == identity )
        return session;
    if ( !create )
        return null;

    @session = WE_UI_Session();
    session.identity = identity;
    @weUISessions[index] = @session;
    return session;
}

void WE_UI_SessionClear( Client @client )
{
    int index = WE_UI_ClientIndex( client );
    if ( index < 0 )
        return;
    if ( weUISessions.length() != uint( maxClients ) )
        return;
    @weUISessions[index] = null;
}

WE_UI_Token@ WE_UI_TokenAlloc( WE_UI_Session @session, const String &in provider, int menuClass,
    const String &in node, const String &in params, int page, const String &in action )
{
    if ( @session == null )
        return null;

    // IDs are unique among live tokens. Wraparound is harmless and practically
    // unreachable during a session, but is handled.
    for ( int tries = 0; tries < 4; tries++ )
    {
        int id = session.nextId;
        session.nextId++;
        if ( session.nextId < 1 )
            session.nextId = 1;
        bool used = false;
        for ( int i = 0; i < WE_UI_TOKEN_SLOTS; i++ )
        {
            WE_UI_Token@ t = @session.slots[i];
            if ( @t != null && t.id == id )
            {
                used = true;
                break;
            }
        }
        if ( used )
            continue;

        int slot = -1;
        for ( int free = 0; free < WE_UI_TOKEN_SLOTS; free++ )
        {
            if ( @session.slots[free] == null )
            {
                slot = free;
                break;
            }
        }
        if ( slot < 0 )
        {
            slot = session.cursor;
            session.cursor = ( session.cursor + 1 ) % WE_UI_TOKEN_SLOTS;
        }
        WE_UI_Token@ token = WE_UI_Token();
        token.id = id;
        token.provider = provider;
        token.menuClass = menuClass;
        token.node = node;
        token.params = params;
        token.page = page;
        token.action = action;
        token.used = false;
        token.lastUsed = 0;
        @session.slots[slot] = @token;
        return token;
    }
    return null;
}

WE_UI_Token@ WE_UI_TokenFind( WE_UI_Session @session, int id )
{
    if ( @session == null || id < 1 )
        return null;
    for ( int i = 0; i < WE_UI_TOKEN_SLOTS; i++ )
    {
        WE_UI_Token@ token = @session.slots[i];
        if ( @token != null && token.id == id )
            return token;
    }
    return null;
}
