void test_string_validation_helpers()
{
    WE_Test_Assert( "steam id accepts 17 digits", WE_ValidSteamId( "76561198000000000" ) );
    WE_Test_Assert( "steam id rejects short", !WE_ValidSteamId( "7656119800000000" ) );
    WE_Test_Assert( "steam id rejects path", !WE_ValidSteamId( "../7656119800000" ) );
    WE_Test_Assert( "steam id rejects letters", !WE_ValidSteamId( "7656119800000000a" ) );

    WE_Test_Assert( "ident accepts", WE_IsIdentName( "award_lag-1" ) );
    WE_Test_Assert( "ident rejects empty", !WE_IsIdentName( "" ) );
    WE_Test_Assert( "ident rejects traversal", !WE_IsIdentName( "a/b" ) );
    WE_Test_Assert( "ident rejects equals", !WE_IsIdentName( "a=b" ) );

    WE_Test_EqualString( "field strips delimiters", WE_SanitizeField( "a,b\nc\r\td" ), "a b c  d" );
    WE_Test_EqualString( "key filters", WE_SanitizeKey( "a=b/c d" ), "abcd" );
    WE_Test_EqualString( "reason filters", WE_SanitizeReason( "wall hacks! 123" ), "wall hacks 123" );
    WE_Test_EqualString( "trim spaces and newlines", WE_Trim( "  hello \n" ), "hello" );
    WE_Test_EqualString( "strip colors", WE_StripColors( "^1Red ^7and ^2Green" ), "Red and Green" );
    WE_Test_Assert( "case insensitive equals", WE_EqualsIgnoreCase( "Rocket", "rocket" ) );
    WE_Test_Assert( "case insensitive contains", WE_ContainsIgnoreCase( "Hello World", "WORLD" ) );
    WE_Test_Assert( "empty needle does not match", !WE_ContainsIgnoreCase( "x", "" ) );
    WE_Test_EqualString( "join arguments", WE_JoinArgs( "one two three four", 1, 3 ), "two three four" );
    WE_Test_EqualInt( "match none", WE_UniqueMatchKind( 0, 0 ), WE_MATCH_NONE );
    WE_Test_EqualInt( "match unique", WE_UniqueMatchKind( 1, 0 ), WE_MATCH_UNIQUE );
    WE_Test_EqualInt( "match exact", WE_UniqueMatchKind( 3, 1 ), WE_MATCH_EXACT );
    WE_Test_EqualInt( "match ambiguous", WE_UniqueMatchKind( 2, 0 ), WE_MATCH_AMBIGUOUS );
}

void test_string_lexical_comparison()
{
    WE_Test_Assert( "equal strings are not less", !WE_StringLess( "same", "same" ) );
    WE_Test_Assert( "empty is less than non-empty", WE_StringLess( "", "a" ) );
    WE_Test_Assert( "non-empty is not less than empty", !WE_StringLess( "a", "" ) );
    WE_Test_Assert( "empty equals empty", !WE_StringLess( "", "" ) );
    WE_Test_Assert( "shorter prefix sorts first", WE_StringLess( "map", "map1" ) );
    WE_Test_Assert( "longer prefix does not sort first", !WE_StringLess( "map1", "map" ) );
    WE_Test_Assert( "lexical numeric suffix", WE_StringLess( "map10", "map2" ) );
    WE_Test_Assert( "digits sort before uppercase", WE_StringLess( "9", "A" ) );
    WE_Test_Assert( "uppercase sorts before lowercase", WE_StringLess( "Z", "a" ) );
    WE_Test_Assert( "space sorts before punctuation", WE_StringLess( " ", "!" ) );
    WE_Test_Assert( "quote sorts after exclamation", WE_StringLess( "!", "\"" ) );
    WE_Test_Assert( "backslash sorts between brackets",
        WE_StringLess( "[", "\\" ) && WE_StringLess( "\\", "]" ) );
    WE_Test_Assert( "steam id lexical order", WE_StringLess(
        "76561198000000010", "76561198000000020" ) );
    WE_Test_Assert( "steam id lexical reverse", !WE_StringLess(
        "76561198000000020", "76561198000000010" ) );
    WE_Test_Assert( "unsupported byte sorts after printable", WE_StringLess( "a!", "a\t" ) );
    WE_Test_Assert( "unsupported byte reverse is not less", !WE_StringLess( "a\t", "a!" ) );
    WE_Test_Assert( "unsupported bytes compare equal", !WE_StringLess( "a\t", "a\n" )
        && !WE_StringLess( "a\n", "a\t" ) );
    WE_Test_Assert( "equal-rank bytes continue comparison", WE_StringLess( "a\tb", "a\nc" )
        && !WE_StringLess( "a\nc", "a\tb" ) );
}

void test_print_chunking_respects_limit_and_newlines()
{
    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000000001", TEAM_ALPHA );
    String msg = "";
    for ( int i = 0; i < 70; i++ )
        msg += "0123456789abcdefghi\n";
    WE_Print( client, msg );
    WE_Test_Assert( "message was printed", weFakeMessages.length() > 1 );
    String all = "";
    for ( uint i = 0; i < weFakeMessages.length(); i++ )
        all += weFakeMessages[i];
    WE_Test_Contains( "prefix retained", all, WE_Theme_Prefix() );
    for ( uint i = 0; i < weFakeMessages.length(); i++ )
    {
        String line = weFakeMessages[i];
        WE_Test_Assert( "empty messages are never sent", line.len() > 0 );
        WE_Test_Assert( "chunk fits message budget", line.len() <= WE_PRINT_MAX );
    }
    WE_Test_Assert( "no text dropped", WE_Test_ContainsText( all, "abcdefghi" ) );
}

void test_document_codec_preserves_unknown_and_fixes_duplicates()
{
    String data = "# comment\nknown=one\nbroken\ndup=first\ndup=second\nother=x=y\n";
    WE_Test_EqualString( "get known", WE_DocGet( data, "known" ), "one" );
    WE_Test_EqualString( "get missing", WE_DocGet( data, "missing" ), "" );
    WE_Test_EqualString( "get empty key", WE_DocGet( data, "" ), "" );

    String updated = WE_DocSet( data, "known", "two" );
    WE_Test_EqualString( "updated value", WE_DocGet( updated, "known" ), "two" );
    WE_Test_Contains( "comments retained", updated, "# comment\n" );
    WE_Test_Contains( "malformed line retained", updated, "broken\n" );
    WE_Test_EqualString( "value containing equals", WE_DocGet( updated, "other" ), "x=y" );

    String deduped = WE_DocSet( data, "dup", "fixed" );
    WE_Test_EqualString( "first duplicate wins", WE_DocGet( deduped, "dup" ), "fixed" );
    WE_Test_NotContains( "second duplicate removed", deduped, "dup=second" );

    String appended = WE_DocSet( "a=1", "b", "2" );
    WE_Test_EqualString( "new key appended", WE_DocGet( appended, "b" ), "2" );
    WE_Test_EqualString( "old key kept", WE_DocGet( appended, "a" ), "1" );

    String deleted = WE_DocDelete( data, "known" );
    WE_Test_EqualString( "deleted key gone", WE_DocGet( deleted, "known" ), "" );
    WE_Test_Contains( "unrelated key retained", deleted, "other=x=y\n" );
    WE_Test_Contains( "comment retained after delete", deleted, "# comment\n" );

    WE_Test_EqualString( "delete missing is identity", WE_DocDelete( "a=1\n", "z" ), "a=1\n" );
}

void test_line_parser_handles_crlf_and_eof()
{
    String line;
    uint next = 0;
    WE_Test_Assert( "first line", WE_NextLine( "a\nb\r\nc", 0, line, next ) );
    WE_Test_EqualString( "first line text", line, "a" );
    WE_Test_EqualInt( "first next", int( next ), 2 );
    WE_Test_Assert( "second line", WE_NextLine( "a\nb\r\nc", next, line, next ) );
    WE_Test_EqualString( "second line text", line, "b" );
    WE_Test_Assert( "third line", WE_NextLine( "a\nb\r\nc", next, line, next ) );
    WE_Test_EqualString( "third line text", line, "c" );
    uint afterEof = next;
    WE_Test_Assert( "past eof stops", !WE_NextLine( "a\nb\r\nc", afterEof, line, next ) );
    WE_Test_EqualString( "empty data still yields one line", "x", "x" );
    uint p = 0;
    WE_Test_Assert( "empty data line", WE_NextLine( "", 0, line, p ) );
    WE_Test_EqualString( "empty line text", line, "" );
}

void test_record_codec_roundtrips_all_delimiters()
{
    String[] fields;
    fields.insertLast( "plain" );
    fields.insertLast( "a~b" );
    fields.insertLast( "line\nbreak" );
    fields.insertLast( "carriage\rreturn" );
    fields.insertLast( "back\\slash" );
    fields.insertLast( "" );
    String encoded = WE_Record_Join( fields );
    String[] decoded;
    WE_Record_Split( encoded, decoded );
    WE_Test_EqualUInt( "field count", decoded.length(), fields.length() );
    for ( uint i = 0; i < fields.length(); i++ )
        WE_Test_EqualString( "roundtrip field " + i, decoded[i], fields[i] );

    String[] trailing;
    WE_Record_Split( "a~", trailing );
    WE_Test_EqualUInt( "trailing empty field count", trailing.length(), 2 );
    WE_Test_EqualString( "trailing empty field", trailing[1], "" );

    String[] malformed;
    WE_Record_Split( "tail\\", malformed );
    WE_Test_EqualString( "trailing escape preserved", malformed[0], "tail\\" );

    String[] empty;
    WE_Record_Split( "", empty );
    WE_Test_EqualUInt( "empty record is one empty field", empty.length(), 1 );
    WE_Test_EqualString( "empty record value", empty[0], "" );
}

void test_time_and_calendar_helpers()
{
    WE_Test_Assert( "2000 leap", WE_IsLeapYear( 2000 ) );
    WE_Test_Assert( "1900 not leap", !WE_IsLeapYear( 1900 ) );
    WE_Test_Assert( "2024 leap", WE_IsLeapYear( 2024 ) );
    WE_Test_EqualInt( "feb leap days", WE_DaysInMonth( 2024, 2 ), 29 );
    WE_Test_EqualInt( "feb common days", WE_DaysInMonth( 2023, 2 ), 28 );
    WE_Test_EqualInt( "april days", WE_DaysInMonth( 2024, 4 ), 30 );
    WE_Test_EqualString( "epoch date", WE_FormatUnixDate( 0 ), "1970-01-01" );
    WE_Test_EqualString( "epoch utc", WE_FormatUnixUTC( 0 ), "1970-01-01 00:00:00" );
    WE_Test_EqualString( "known leap day", WE_FormatUnixDate( 1709164800 ), "2024-02-29" );
    WE_Test_EqualString( "known utc time", WE_FormatUnixUTC( 1709164800 + 3661 ), "2024-02-29 01:01:01" );
    WE_Test_EqualString( "pad two", WE_Pad2( 3 ), "03" );
    WE_Test_EqualString( "pad no truncate", WE_Pad2( 123 ), "123" );

    WE_Fake_SetUnix( 1700000000 );
    WE_Test_EqualUInt( "unix seconds", WE_UnixSeconds(), 1700000000 );
    WE_Test_EqualString( "unix timestamp", WE_UnixTimestamp(), "1700000000" );
    WE_Test_EqualString( "human now", WE_HumanTimeNow(), WE_FormatUnixUTC( 1700000000 ) );
}
