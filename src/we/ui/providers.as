// Provider registry. Providers own node/action semantics; the UI layer owns
// admission, tokens, rendering, and delivery.

WE_UI_Provider@[] weUIProviders;

WE_UI_Provider@ WE_UI_FindProvider( const String &in id )
{
    if ( id.len() == 0 )
        return null;
    for ( uint i = 0; i < weUIProviders.length(); i++ )
    {
        WE_UI_Provider@ provider = @weUIProviders[i];
        if ( @provider != null && provider.id == id )
            return provider;
    }
    return null;
}

bool WE_UI_RegisterProvider( const String &in id, int kind, WE_UI_BuildFn @build,
    WE_UI_ActionFn @action, WE_UI_AuthorizeFn @authorize )
{
    if ( id.len() == 0 || id.len() > 32 || @build == null || @action == null || @authorize == null )
        return false;
    if ( kind != WE_UI_KIND_USER && kind != WE_UI_KIND_OPTIONAL
        && kind != WE_UI_KIND_CRITICAL && kind != WE_UI_KIND_VOTE )
        return false;
    if ( @WE_UI_FindProvider( id ) != null )
        return false;

    WE_UI_Provider@ provider = WE_UI_Provider();
    provider.id = id;
    provider.kind = kind;
    @provider.build = @build;
    @provider.action = @action;
    @provider.authorize = @authorize;
    weUIProviders.insertLast( @provider );
    return true;
}
