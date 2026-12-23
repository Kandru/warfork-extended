// Document codec — the only parser and encoder for persistent key=value data.
// Unknown keys, comments, and malformed lines are retained when updating so an
// older build cannot delete data it does not understand.

String WE_DocGet( const String &in data, const String &in key )
{
    String line;
    uint pos = 0;
    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( line.len() == 0 || line.substr( 0, 1 ) == "#" )
            continue;
        String k;
        String v;
        if ( !WE_SplitKeyValue( line, k, v ) )
            continue;
        if ( k == key )
            return v;
    }
    return "";
}

String WE_DocSet( const String &in data, const String &in key, const String &in value )
{
    String result = "";
    String line;
    uint pos = 0;
    bool replaced = false;

    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( line.len() == 0 )
            continue;
        if ( line.substr( 0, 1 ) == "#" )
        {
            result += line + "\n";
            continue;
        }

        String k;
        String v;
        if ( WE_SplitKeyValue( line, k, v ) && k == key )
        {
            if ( !replaced )
            {
                result += key + "=" + value + "\n";
                replaced = true;
            }
            continue;
        }
        result += line + "\n";
    }

    if ( !replaced )
        result += key + "=" + value + "\n";
    return result;
}

String WE_DocDelete( const String &in data, const String &in key )
{
    String result = "";
    String line;
    uint pos = 0;

    while ( WE_NextLine( data, pos, line, pos ) )
    {
        if ( line.len() == 0 )
            continue;
        String k;
        String v;
        if ( line.substr( 0, 1 ) != "#" && WE_SplitKeyValue( line, k, v ) && k == key )
            continue;
        result += line + "\n";
    }
    return result;
}
