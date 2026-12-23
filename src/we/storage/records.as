// Record codec — one delimited, escaped representation for non-KV datasets.
// The separator and escape byte can never occur unescaped in a field, so
// commas, newlines, and empty trailing fields round-trip without data loss.

const String WE_RECORD_SEPARATOR = "~";

String WE_Record_Escape( const String &in value )
{
    String result = "";
    for ( uint i = 0; i < value.len(); i++ )
    {
        String ch = value.substr( i, 1 );
        if ( ch == "\\" )
            result += "\\\\";
        else if ( ch == WE_RECORD_SEPARATOR )
            result += "\\~";
        else if ( ch == "\n" )
            result += "\\n";
        else if ( ch == "\r" )
            result += "\\r";
        else
            result += ch;
    }
    return result;
}

void WE_Record_Split( const String &in line, String[]@ parts )
{
    if ( @parts == null )
        return;
    parts.resize( 0 );

    String field = "";
    bool escaped = false;
    for ( uint i = 0; i < line.len(); i++ )
    {
        String ch = line.substr( i, 1 );
        if ( escaped )
        {
            if ( ch == "n" )
                field += "\n";
            else if ( ch == "r" )
                field += "\r";
            else
                field += ch;
            escaped = false;
        }
        else if ( ch == "\\" )
        {
            escaped = true;
        }
        else if ( ch == WE_RECORD_SEPARATOR )
        {
            parts.insertLast( field );
            field = "";
        }
        else
        {
            field += ch;
        }
    }
    if ( escaped )
        field += "\\";
    parts.insertLast( field );
}

String WE_Record_Join( String[]@ fields )
{
    if ( @fields == null )
        return "";

    String line = "";
    for ( uint i = 0; i < fields.length(); i++ )
    {
        if ( i > 0 )
            line += WE_RECORD_SEPARATOR;
        line += WE_Record_Escape( fields[i] );
    }
    return line;
}
