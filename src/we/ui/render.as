// Safe mucu rendering. Warfork's client builds an RmlUi request of at most
// MAX_STRING_CHARS (1024), then prepends "cmd " to every button command.
// Labels are inserted as innerRML, so titles/labels are restricted to safe
// printable ASCII plus valid UTF-8 sequences (for example German umlauts).

const String WE_UI_TEXT_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 _-.,:!?/+=()@[]#%";

String WE_UI_CleanText( const String &in text, uint maxLen )
{
    if ( text.len() == 0 || maxLen == 0 )
        return "";
    String stripped = WE_StripColors( text );
    String clean = "";
    uint chars = 0;
    uint i = 0;
    while ( i < stripped.len() && chars < maxLen )
    {
        String ch = stripped.substr( i, 1 );
        if ( WE_CharInSet( ch, WE_UI_TEXT_CHARS ) )
        {
            clean += ch;
            chars++;
            i++;
            continue;
        }
        uint n = 0;
        if ( WE_Utf8_ValidAt( stripped, i, n ) && n > 1 )
        {
            if ( WE_Utf8_IsDisallowedControl( stripped, i, n ) )
            {
                if ( clean.len() > 0 && clean.substr( clean.len() - 1, 1 ) != " " )
                {
                    clean += " ";
                    chars++;
                }
            }
            else if ( chars < maxLen )
            {
                clean += stripped.substr( i, n );
                chars++;
            }
            i += n;
            continue;
        }
        if ( clean.len() > 0 && clean.substr( clean.len() - 1, 1 ) != " " )
        {
            clean += " ";
            chars++;
        }
        i++;
    }
    return WE_Trim( clean );
}

String WE_UI_Quote( const String &in clean )
{
    return "\"" + clean + "\"";
}

// Allocate one token per rendered row and emit a single mucu page. Returns the
// number of rows emitted, or 0 if nothing could be rendered.
int WE_UI_SendScreenInner( Client @client, WE_UI_Provider @provider, const String &in node,
    const String &in params, int page, WE_UI_Screen @screen )
{
    if ( @client == null || @provider == null || @screen == null )
        return 0;

    WE_UI_Session@ session = WE_UI_SessionGet( client, true );
    if ( @session == null )
        return 0;

    String title = WE_UI_CleanText( screen.title, WE_UI_MAX_TITLE );
    if ( title.len() == 0 )
        title = WE_T( WE_I18N_UI_MENU );

    String command = "mecu " + WE_UI_Quote( title );
    int rows = 0;
    int rowCount = screen.labels.length();
    if ( screen.actions.length() < uint( rowCount ) )
        rowCount = screen.actions.length();
    if ( rowCount > WE_UI_MAX_ROWS )
        rowCount = WE_UI_MAX_ROWS;

    for ( int i = 0; i < rowCount; i++ )
    {
        if ( screen.actions[i].len() == 0 )
            continue;
        String label = WE_UI_CleanText( screen.labels[i], WE_UI_MAX_LABEL );
        if ( label.len() == 0 )
            label = "-";

        // nextId is the ID the allocator will hand out unless a live-token
        // collision skips it. Keep a safety margin below the client cap.
        int estimateId = session.nextId;
        String line = " " + WE_UI_Quote( label ) + " "
            + WE_UI_Quote( WE_UI_ACTION_COMMAND + " " + estimateId );
        if ( command.len() + line.len() + 8 > WE_UI_MAX_COMMAND )
            break;

        WE_UI_Token@ token = WE_UI_TokenAlloc( session, provider.id, provider.kind,
            node, params, page, screen.actions[i] );
        if ( @token == null )
            break;
        command += " " + WE_UI_Quote( label ) + " "
            + WE_UI_Quote( WE_UI_ACTION_COMMAND + " " + token.id );
        rows++;
    }

    client.execGameCommand( command );
    return rows;
}

int WE_UI_SendScreen( Client @client, WE_UI_Provider @provider, const String &in node,
    const String &in params, int page, WE_UI_Screen @screen )
{
    if ( @client == null )
        return 0;
    int previous = WE_I18n_EnterClient( client );
    int result = WE_UI_SendScreenInner( client, provider, node, params, page, screen );
    WE_I18n_Leave( previous );
    return result;
}
