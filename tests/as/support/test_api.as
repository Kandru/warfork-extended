// Assertions are plain AngelScript so the production code and the tests share
// one language and one compiler. The native host only receives failure text.

void WE_Test_Assert( const String &in label, bool condition )
{
    if ( !condition )
        __WE_AS_Fail( label + ": condition was false" );
}

void WE_Test_EqualInt( const String &in label, int actual, int expected )
{
    if ( actual != expected )
        __WE_AS_Fail( label + ": expected " + expected + ", got " + actual );
}

void WE_Test_EqualUInt( const String &in label, uint actual, uint expected )
{
    if ( actual != expected )
        __WE_AS_Fail( label + ": expected " + expected + ", got " + actual );
}

void WE_Test_EqualString( const String &in label, const String &in actual, const String &in expected )
{
    if ( actual != expected )
        __WE_AS_Fail( label + ": expected '" + expected + "', got '" + actual + "'" );
}

void WE_Test_EqualBool( const String &in label, bool actual, bool expected )
{
    if ( actual != expected )
        __WE_AS_Fail( label + ": expected " + ( expected ? "true" : "false" )
            + ", got " + ( actual ? "true" : "false" ) );
}

int WE_Test_FindText( const String &in haystack, const String &in needle )
{
    if ( needle.len() == 0 ) return 0;
    if ( needle.len() > haystack.len() ) return -1;
    for ( uint i = 0; i + needle.len() <= haystack.len(); i++ )
        if ( haystack.substr( i, needle.len() ) == needle )
            return int( i );
    return -1;
}

bool WE_Test_ContainsText( const String &in haystack, const String &in needle )
{
    return WE_Test_FindText( haystack, needle ) >= 0;
}

void WE_Test_Contains( const String &in label, const String &in haystack, const String &in needle )
{
    if ( !WE_Test_ContainsText( haystack, needle ) )
        __WE_AS_Fail( label + ": '" + haystack + "' does not contain '" + needle + "'" );
}

void WE_Test_NotContains( const String &in label, const String &in haystack, const String &in needle )
{
    if ( WE_Test_ContainsText( haystack, needle ) )
        __WE_AS_Fail( label + ": '" + haystack + "' unexpectedly contains '" + needle + "'" );
}


