const int WE_MATCH_NONE = 0;
const int WE_MATCH_UNIQUE = 1;
const int WE_MATCH_EXACT = 2;
const int WE_MATCH_AMBIGUOUS = 3;

// printMessage / G_PrintMsg truncate around MAX_STRING_CHARS (1024).
const uint WE_PRINT_MAX = 1000;
const String WE_IDENT_CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-";

uint WE_Print_Take( const String &in msg, uint pos, uint room )
{
    if ( room < 1 )
        room = 1;
    if ( pos >= msg.len() )
        return 0;
    uint left = msg.len() - pos;
    if ( left <= room )
        return left;
    uint split = 0;
    for ( uint i = 0; i < room; i++ )
    {
        if ( msg.substr( pos + i, 1 ) == "\n" )
            split = i + 1;
    }
    if ( split > 0 )
        return split;
    uint take = room;
    while ( take > 0 && pos + take < msg.len()
        && WE_Utf8_IsContinuation( msg.substr( pos + take, 1 ) ) )
        take--;
    if ( take == 0 )
    {
        uint n = 0;
        if ( WE_Utf8_ValidAt( msg, pos, n ) )
            take = n;
        else
            take = room;
    }
    return take;
}

void WE_Print( Client @client, const String &in msg )
{
    if ( @client == null )
        return;
    if ( msg.len() == 0 )
        return;

    String prefix = WE_Theme_Prefix();
    uint prefixLen = prefix.len();
    uint pos = 0;
    bool first = true;
    while ( pos < msg.len() )
    {
        uint room = WE_PRINT_MAX;
        if ( first && room > prefixLen )
            room -= prefixLen;
        uint take = WE_Print_Take( msg, pos, room );
        if ( take == 0 )
            break;
        String chunk = msg.substr( pos, take );
        if ( first )
            client.printMessage( prefix + chunk );
        else
            client.printMessage( chunk );
        first = false;
        pos += take;
    }
}

void WE_PrintMsg( Entity @ent, const String &in msg )
{
    if ( msg.len() == 0 )
        return;
    uint pos = 0;
    while ( pos < msg.len() )
    {
        uint take = WE_Print_Take( msg, pos, WE_PRINT_MAX );
        if ( take == 0 )
            break;
        G_PrintMsg( ent, msg.substr( pos, take ) );
        pos += take;
    }
}

String WE_StripColors( const String &in text )
{
    return text.removeColorTokens();
}

bool WE_CharInSet( const String &in ch, const String &in allowed )
{
    if ( ch.len() != 1 )
        return false;
    for ( uint i = 0; i < allowed.len(); i++ )
    {
        if ( allowed.substr( i, 1 ) == ch )
            return true;
    }
    return false;
}

// UTF-8 byte sets (hex escapes keep this source ASCII). Warfork strings are
// byte strings; these helpers let UI/table code count and truncate codepoints.
const String WE_UTF8_CONT = "\x80\x81\x82\x83\x84\x85\x86\x87\x88\x89\x8A\x8B\x8C\x8D\x8E\x8F\x90\x91\x92\x93\x94\x95\x96\x97\x98\x99\x9A\x9B\x9C\x9D\x9E\x9F\xA0\xA1\xA2\xA3\xA4\xA5\xA6\xA7\xA8\xA9\xAA\xAB\xAC\xAD\xAE\xAF\xB0\xB1\xB2\xB3\xB4\xB5\xB6\xB7\xB8\xB9\xBA\xBB\xBC\xBD\xBE\xBF";
const String WE_UTF8_LEAD2 = "\xC2\xC3\xC4\xC5\xC6\xC7\xC8\xC9\xCA\xCB\xCC\xCD\xCE\xCF\xD0\xD1\xD2\xD3\xD4\xD5\xD6\xD7\xD8\xD9\xDA\xDB\xDC\xDD\xDE\xDF";
const String WE_UTF8_LEAD3 = "\xE0\xE1\xE2\xE3\xE4\xE5\xE6\xE7\xE8\xE9\xEA\xEB\xEC\xED\xEE\xEF";
const String WE_UTF8_LEAD4 = "\xF0\xF1\xF2\xF3\xF4";
const String WE_UTF8_E0_SECOND = "\xA0\xA1\xA2\xA3\xA4\xA5\xA6\xA7\xA8\xA9\xAA\xAB\xAC\xAD\xAE\xAF\xB0\xB1\xB2\xB3\xB4\xB5\xB6\xB7\xB8\xB9\xBA\xBB\xBC\xBD\xBE\xBF";
const String WE_UTF8_ED_SECOND = "\x80\x81\x82\x83\x84\x85\x86\x87\x88\x89\x8A\x8B\x8C\x8D\x8E\x8F\x90\x91\x92\x93\x94\x95\x96\x97\x98\x99\x9A\x9B\x9C\x9D\x9E\x9F";
const String WE_UTF8_F0_SECOND = "\x90\x91\x92\x93\x94\x95\x96\x97\x98\x99\x9A\x9B\x9C\x9D\x9E\x9F\xA0\xA1\xA2\xA3\xA4\xA5\xA6\xA7\xA8\xA9\xAA\xAB\xAC\xAD\xAE\xAF\xB0\xB1\xB2\xB3\xB4\xB5\xB6\xB7\xB8\xB9\xBA\xBB\xBC\xBD\xBE\xBF";
const String WE_UTF8_F4_SECOND = "\x80\x81\x82\x83\x84\x85\x86\x87\x88\x89\x8A\x8B\x8C\x8D\x8E\x8F";
const String WE_UTF8_C1_SECOND = "\x80\x81\x82\x83\x84\x85\x86\x87\x88\x89\x8A\x8B\x8C\x8D\x8E\x8F\x90\x91\x92\x93\x94\x95\x96\x97\x98\x99\x9A\x9B\x9C\x9D\x9E\x9F";
const String WE_UTF8_DISALLOWED_TRIPLES = "\xE2\x80\x8B\xE2\x80\x8C\xE2\x80\x8D\xE2\x80\x8E\xE2\x80\x8F\xE2\x80\xA8\xE2\x80\xA9\xE2\x80\xAA\xE2\x80\xAB\xE2\x80\xAC\xE2\x80\xAD\xE2\x80\xAE\xE2\x81\xA0\xE2\x81\xA6\xE2\x81\xA7\xE2\x81\xA8\xE2\x81\xA9\xEF\xBB\xBF";
const String WE_ASCII_BYTES = "\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0A\x0B\x0C\x0D\x0E\x0F\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1A\x1B\x1C\x1D\x1E\x1F\x20\x21\x22\x23\x24\x25\x26\x27\x28\x29\x2A\x2B\x2C\x2D\x2E\x2F\x30\x31\x32\x33\x34\x35\x36\x37\x38\x39\x3A\x3B\x3C\x3D\x3E\x3F\x40\x41\x42\x43\x44\x45\x46\x47\x48\x49\x4A\x4B\x4C\x4D\x4E\x4F\x50\x51\x52\x53\x54\x55\x56\x57\x58\x59\x5A\x5B\x5C\x5D\x5E\x5F\x60\x61\x62\x63\x64\x65\x66\x67\x68\x69\x6A\x6B\x6C\x6D\x6E\x6F\x70\x71\x72\x73\x74\x75\x76\x77\x78\x79\x7A\x7B\x7C\x7D\x7E\x7F";

bool WE_Utf8_IsContinuation( const String &in ch )
{
    return WE_CharInSet( ch, WE_UTF8_CONT );
}

uint WE_Utf8_SeqLen( const String &in ch )
{
    if ( WE_CharInSet( ch, WE_ASCII_BYTES ) )
        return 1;
    if ( WE_CharInSet( ch, WE_UTF8_LEAD2 ) )
        return 2;
    if ( WE_CharInSet( ch, WE_UTF8_LEAD3 ) )
        return 3;
    if ( WE_CharInSet( ch, WE_UTF8_LEAD4 ) )
        return 4;
    return 0;
}

// Validate one UTF-8 sequence at pos and return its byte length.
bool WE_Utf8_ValidAt( const String &in text, uint pos, uint &out seqLen )
{
    seqLen = 0;
    if ( pos >= text.len() )
        return false;
    String ch = text.substr( pos, 1 );
    uint n = WE_Utf8_SeqLen( ch );
    if ( n == 0 || pos + n > text.len() )
        return false;
    if ( n == 3 )
    {
        String second = text.substr( pos + 1, 1 );
        if ( ch == "\xE0" && !WE_CharInSet( second, WE_UTF8_E0_SECOND ) )
            return false;
        if ( ch == "\xED" && !WE_CharInSet( second, WE_UTF8_ED_SECOND ) )
            return false;
    }
    if ( n == 4 )
    {
        String second = text.substr( pos + 1, 1 );
        if ( ch == "\xF0" && !WE_CharInSet( second, WE_UTF8_F0_SECOND ) )
            return false;
        if ( ch == "\xF4" && !WE_CharInSet( second, WE_UTF8_F4_SECOND ) )
            return false;
    }
    for ( uint i = 1; i < n; i++ )
    {
        if ( !WE_Utf8_IsContinuation( text.substr( pos + i, 1 ) ) )
            return false;
    }
    seqLen = n;
    return true;
}

bool WE_Utf8_IsDisallowedControl( const String &in text, uint pos, uint seqLen )
{
    if ( seqLen == 2 && pos + 1 < text.len() && text.substr( pos, 1 ) == "\xC2" )
    {
        if ( WE_CharInSet( text.substr( pos + 1, 1 ), WE_UTF8_C1_SECOND ) )
            return true;
    }
    if ( seqLen != 3 || pos + 3 > text.len() )
        return false;
    String seq = text.substr( pos, 3 );
    for ( uint i = 0; i + 3 <= WE_UTF8_DISALLOWED_TRIPLES.len(); i += 3 )
    {
        if ( WE_UTF8_DISALLOWED_TRIPLES.substr( i, 3 ) == seq )
            return true;
    }
    return false;
}

uint WE_Utf8_Length( const String &in text )
{
    uint count = 0;
    uint i = 0;
    while ( i < text.len() )
    {
        uint n = 0;
        if ( WE_Utf8_ValidAt( text, i, n ) )
            i += n;
        else
            i++;
        count++;
    }
    return count;
}

bool WE_ValidSteamId( const String &in steamid )
{
    if ( steamid.len() != 17 )
        return false;
    for ( uint i = 0; i < 17; i++ )
    {
        if ( !WE_CharInSet( steamid.substr( i, 1 ), "0123456789" ) )
            return false;
    }
    return true;
}

bool WE_IsIdentName( const String &in name )
{
    if ( name.len() == 0 )
        return false;
    for ( uint i = 0; i < name.len(); i++ )
    {
        if ( !WE_CharInSet( name.substr( i, 1 ), WE_IDENT_CHARS ) )
            return false;
    }
    return true;
}

String WE_SanitizeField( const String &in text )
{
    String result = "";
    for ( uint i = 0; i < text.len(); i++ )
    {
        String ch = text.substr( i, 1 );
        if ( ch == "," || ch == "\n" || ch == "\r" || ch == "\t" )
            result += " ";
        else
            result += ch;
    }
    return result;
}

String WE_SanitizeKey( const String &in text )
{
    String result = "";
    for ( uint i = 0; i < text.len(); i++ )
    {
        String ch = text.substr( i, 1 );
        if ( WE_CharInSet( ch, WE_IDENT_CHARS ) )
            result += ch;
    }
    return result;
}

String WE_JoinArgs( const String &in argsString, int startToken, int argc )
{
    String message;
    for ( int i = startToken; i <= argc; i++ )
    {
        String token = argsString.getToken( i );
        if ( token.len() == 0 )
            break;
        if ( message.len() > 0 )
            message += " ";
        message += token;
    }
    return message;
}

bool WE_IsAlnumOrSpace( const String &in ch )
{
    return WE_CharInSet( ch, "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz " );
}

String WE_SanitizeReason( const String &in text )
{
    String result = "";
    uint i = 0;
    while ( i < text.len() )
    {
        String ch = text.substr( i, 1 );
        if ( WE_IsAlnumOrSpace( ch ) )
        {
            result += ch;
            i++;
            continue;
        }
        uint n = 0;
        if ( WE_Utf8_ValidAt( text, i, n ) && n > 1 )
        {
            if ( !WE_Utf8_IsDisallowedControl( text, i, n ) )
                result += text.substr( i, n );
            i += n;
            continue;
        }
        i++;
    }
    return result;
}

String WE_Trim( const String &in text )
{
    String v = text;
    while ( v.len() > 0 && v.substr( 0, 1 ) == " " )
        v = v.substr( 1, v.len() - 1 );
    while ( v.len() > 0 )
    {
        String last = v.substr( v.len() - 1, 1 );
        if ( last != "\n" && last != "\r" && last != " " )
            break;
        v = v.substr( 0, v.len() - 1 );
    }
    return v;
}

// Printable ASCII in lexical order. Bytes outside this set share one trailing
// rank, which keeps the comparison a valid strict weak ordering.
const String WE_STRING_ASCII_ORDER = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~";

bool WE_EqualsIgnoreCase( const String &in a, const String &in b )
{
    return a.tolower() == b.tolower();
}

uint WE_StringCharRank( const String &in ch )
{
    for ( uint i = 0; i < WE_STRING_ASCII_ORDER.len(); i++ )
    {
        if ( WE_STRING_ASCII_ORDER.substr( i, 1 ) == ch )
            return i;
    }
    return WE_STRING_ASCII_ORDER.len();
}

bool WE_StringLess( const String &in a, const String &in b )
{
    uint common = a.len() < b.len() ? a.len() : b.len();
    for ( uint i = 0; i < common; i++ )
    {
        String ac = a.substr( i, 1 );
        String bc = b.substr( i, 1 );
        if ( ac == bc )
            continue;
        uint ar = WE_StringCharRank( ac );
        uint br = WE_StringCharRank( bc );
        if ( ar != br )
            return ar < br;
    }
    return a.len() < b.len();
}

bool WE_ContainsIgnoreCase( const String &in haystack, const String &in needle )
{
    String h = haystack.tolower();
    String n = needle.tolower();
    if ( n.len() == 0 )
        return false;
    if ( n.len() > h.len() )
        return false;

    uint maxStart = h.len() - n.len();
    for ( uint i = 0; i <= maxStart; i++ )
    {
        if ( h.substr( i, n.len() ) == n )
            return true;
    }
    return false;
}

// Advance pos through data; write next line (without newline). True until past EOF.
bool WE_NextLine( const String &in data, uint pos, String &out line, uint &out nextPos )
{
    line = "";
    nextPos = pos;
    if ( pos > data.len() )
        return false;

    while ( pos < data.len() )
    {
        String ch = data.substr( pos, 1 );
        pos++;
        if ( ch == "\n" || ch == "\r" )
        {
            if ( ch == "\r" && pos < data.len() && data.substr( pos, 1 ) == "\n" )
                pos++;
            nextPos = pos;
            return true;
        }
        line += ch;
    }

    nextPos = data.len() + 1;
    return true;
}

bool WE_SplitKeyValue( const String &in line, String &out key, String &out value )
{
    key = "";
    value = "";
    for ( uint j = 0; j < line.len(); j++ )
    {
        if ( line.substr( j, 1 ) != "=" )
            continue;
        if ( j == 0 )
            return false;
        key = line.substr( 0, j );
        value = line.substr( j + 1, line.len() - ( j + 1 ) );
        return true;
    }
    return false;
}

int WE_UniqueMatchKind( int matchCount, int exactCount )
{
    if ( matchCount == 1 )
        return WE_MATCH_UNIQUE;
    if ( exactCount == 1 )
        return WE_MATCH_EXACT;
    if ( matchCount > 1 )
        return WE_MATCH_AMBIGUOUS;
    return WE_MATCH_NONE;
}
