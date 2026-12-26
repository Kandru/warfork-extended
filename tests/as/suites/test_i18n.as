// i18n catalog, fallback, placeholder, and UTF-8 behavior.

bool I18nTest_HasPlaceholder( const String &in text, const String &in token )
{
    String needle = "{" + token + "}";
    if ( needle.len() > text.len() )
        return false;
    for ( uint i = 0; i + needle.len() <= text.len(); i++ )
    {
        if ( text.substr( i, needle.len() ) == needle )
            return true;
    }
    return false;
}

bool I18nTest_ValidUtf8( const String &in text )
{
    uint i = 0;
    while ( i < text.len() )
    {
        uint n = 0;
        if ( !WE_Utf8_ValidAt( text, i, n ) )
            return false;
        i += n;
    }
    return true;
}

void test_i18n_language_selection_and_fallback()
{
    GT_InitGametype();
    WE_Test_EqualString( "default cvar is english", we_language.string, "en" );
    we_language.string = "en";
    WE_Test_EqualString( "english default", WE_T( WE_I18N_BAN_DONE ), "Banned." );

    we_language.string = "de";
    WE_Test_EqualString( "german selected", WE_T( WE_I18N_BAN_DONE ), "Gebannt." );

    we_language.string = "DE";
    WE_Test_EqualString( "german case insensitive", WE_T( WE_I18N_BAN_DONE ), "Gebannt." );

    we_language.string = "  de  ";
    WE_Test_EqualString( "german trimmed", WE_T( WE_I18N_BAN_DONE ), "Gebannt." );

    we_language.string = "fr";
    WE_Test_EqualString( "unsupported falls back to english",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );

    we_language.string = "";
    WE_Test_EqualString( "empty falls back to english",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );

    we_language.string = "de-DE";
    WE_Test_EqualString( "unsupported region falls back to english",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );

    we_language.string = "de";
    String savedDe = weI18nDe[WE_I18N_BAN_DONE];
    weI18nDe[WE_I18N_BAN_DONE] = "";
    WE_Test_EqualString( "missing german falls back to english",
        WE_T( WE_I18N_BAN_DONE ), "Banned." );
    weI18nDe[WE_I18N_BAN_DONE] = savedDe;

    we_language.string = "en";
    String savedEn = weI18nEn[WE_I18N_BAN_DONE];
    weI18nEn[WE_I18N_BAN_DONE] = "";
    WE_Test_EqualString( "missing english returns marker",
        WE_T( WE_I18N_BAN_DONE ), "[i18n:" + int( WE_I18N_BAN_DONE ) + "]" );
    weI18nEn[WE_I18N_BAN_DONE] = savedEn;

    WE_Test_EqualString( "out of range key is empty",
        WE_T( WE_I18nKey( 9999 ) ), "" );
}

void test_i18n_placeholders_are_safe_and_reorderable()
{
    we_language.string = "en";
    WE_Test_EqualString( "one placeholder",
        WE_T( WE_I18N_BAN_NOTIFY, "wallhack" ),
        "You were banned. Reason: wallhack" );

    we_language.string = "de";
    WE_Test_EqualString( "german placeholder",
        WE_T( WE_I18N_BAN_NOTIFY, "wallhack" ),
        "Du wurdest gebannt. Grund: wallhack" );

    WE_Test_EqualString( "reordered placeholders",
        WE_I18n_Format( "{1} {0}", "a", "b", "", "", "", "", "", "", "", "", "", "", 2 ),
        "b a" );
    WE_Test_EqualString( "repeated placeholder",
        WE_I18n_Format( "{0} {0}", "x", "", "", "", "", "", "", "", "", "", "", "", 1 ),
        "x x" );
    WE_Test_EqualString( "missing argument stays visible",
        WE_I18n_Format( "{0} {1}", "x", "", "", "", "", "", "", "", "", "", "", "", 1 ),
        "x {1}" );
    WE_Test_EqualString( "extra argument ignored",
        WE_I18n_Format( "{0}", "x", "y", "", "", "", "", "", "", "", "", "", "", 2 ),
        "x" );
    WE_Test_EqualString( "single pass does not expand values",
        WE_I18n_Format( "{0}", "{1}", "evil", "", "", "", "", "", "", "", "", "", "", 1 ),
        "{1}" );
    WE_Test_EqualString( "unknown placeholder stays literal",
        WE_I18n_Format( "{name}", "x", "", "", "", "", "", "", "", "", "", "", "", 1 ),
        "{name}" );
    WE_Test_EqualString( "ten is not parsed as one",
        WE_I18n_Format( "{10}", "a", "", "", "", "", "", "", "", "", "", "", "", 1 ),
        "{10}" );
    WE_Test_EqualString( "twelve arguments supported",
        WE_I18n_Format( "{11}", "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", 12 ),
        "l" );

    we_language.string = "en";
    WE_Test_EqualString( "eleven argument translation",
        WE_T( WE_I18N_STATS_OVERVIEW, "Overall", "1", "100", "90", "10",
            "5", "3", "1", "1", "60%", "1h 0m" ),
        "Overall: rank #1, rating 100 (rank value 90, uncertainty 10), 5 games, 3-1-1, win 60%, 1h 0m" );
}

void test_i18n_catalog_is_complete_and_consistent()
{
    GT_InitGametype();
    for ( int i = 0; i < int( WE_I18N_COUNT ); i++ )
    {
        String en = weI18nEn[i];
        String de = weI18nDe[i];
        WE_Test_Assert( "english catalog entry non-empty", en.len() > 0 );
        WE_Test_Assert( "german catalog entry non-empty", de.len() > 0 );
        WE_Test_NotContains( "english has no newline", en, "\n" );
        WE_Test_NotContains( "german has no newline", de, "\n" );
        WE_Test_NotContains( "english has no color token", en, "^" );
        WE_Test_NotContains( "german has no color token", de, "^" );
        for ( int n = 0; n < 12; n++ )
        {
            String token = "" + n;
            WE_Test_Assert( "placeholder parity",
                I18nTest_HasPlaceholder( en, token ) == I18nTest_HasPlaceholder( de, token ) );
        }
    }
}

void test_i18n_runtime_switching_updates_help_and_ui()
{
    GT_InitGametype();
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000009000", TEAM_ALPHA );
    op.isOperator = true;

    we_language.string = "en";
    GT_Command( op, "we_help", "", 0 );
    WE_Test_Contains( "english help title", WE_Fake_Messages(), "Commands:" );
    WE_Test_Contains( "english help description", WE_Fake_Messages(), "List commands" );

    weFakeMessages.resize( 0 );
    we_language.string = "de";
    GT_Command( op, "we_help", "", 0 );
    WE_Test_Contains( "german help title", WE_Fake_Messages(), "Befehle:" );
    WE_Test_Contains( "german help header", WE_Fake_Messages(), "Befehl" );
    WE_Test_Contains( "german help description", WE_Fake_Messages(), "Befehle auflisten" );

    GT_Command( op, "we_admin", "", 0 );
    String menu = WE_Fake_LastCommand();
    WE_Test_Contains( "german admin menu players", menu, "\"Spieler\"" );
    WE_Test_Contains( "german admin menu settings", menu, "\"Einstellungen\"" );

    WE_AdminSettings_Init();
    WE_Test_EqualString( "german language setting value",
        WE_AdminSettings_ValueLabel( 2 ), "Deutsch" );
    we_language.string = "de";
    WE_Test_EqualString( "german setting umlaut survives ui",
        WE_UI_CleanText( WE_T( WE_I18N_SETTING_PAGE_SIZE ), 46 ), "Seitengröße" );

    WE_Test_EqualString( "german page title",
        WE_UI_PageTitle( "Spieler", 2, 1, 2 ),
        "Spieler (2 Einträge, Seite 1/2)" );
    WE_Test_EqualString( "german singular page title",
        WE_UI_PageTitle( "Spieler", 1, 1, 1 ),
        "Spieler (1 Eintrag)" );

    we_language.string = "en";
    WE_Test_EqualString( "english language setting value",
        WE_AdminSettings_ValueLabel( 2 ), "English" );
    WE_Test_EqualString( "english page title",
        WE_UI_PageTitle( "Players", 2, 1, 2 ),
        "Players (2 entries, page 1/2)" );
}

void test_i18n_utf8_ui_and_printing()
{
    WE_Test_EqualUInt( "utf8 length ascii", WE_Utf8_Length( "abc" ), 3 );
    WE_Test_EqualUInt( "utf8 length umlauts", WE_Utf8_Length( "äöüß" ), 4 );
    WE_Test_Assert( "utf8 valid", I18nTest_ValidUtf8( "äöüß" ) );
    uint seqLen = 0;
    WE_Test_Assert( "utf8 rejects overlong", !WE_Utf8_ValidAt( "\xC0\x80", 0, seqLen ) );
    WE_Test_Assert( "utf8 rejects surrogate", !WE_Utf8_ValidAt( "\xED\xA0\x80", 0, seqLen ) );
    WE_Test_Assert( "utf8 rejects out of range", !WE_Utf8_ValidAt( "\xF4\x90\x80\x80", 0, seqLen ) );
    WE_Test_Assert( "utf8 accepts four byte sequence",
        WE_Utf8_ValidAt( "\xF0\x9F\x98\x80", 0, seqLen ) && seqLen == 4 );
    WE_Test_Assert( "utf8 detects c1 control",
        WE_Utf8_ValidAt( "\xC2\x85", 0, seqLen )
        && WE_Utf8_IsDisallowedControl( "\xC2\x85", 0, seqLen ) );
    WE_Test_Assert( "utf8 detects bidi control",
        WE_Utf8_ValidAt( "\xE2\x80\xAE", 0, seqLen )
        && WE_Utf8_IsDisallowedControl( "\xE2\x80\xAE", 0, seqLen ) );

    WE_Test_EqualString( "ui keeps umlauts",
        WE_UI_CleanText( "Gebannte Spieler: äöüß", 46 ), "Gebannte Spieler: äöüß" );
    WE_Test_EqualString( "ui truncates by codepoint",
        WE_UI_CleanText( "äöü", 2 ), "äö" );
    WE_Test_EqualString( "ui truncates single umlaut",
        WE_UI_CleanText( "äö", 1 ), "ä" );
    WE_Test_EqualString( "ui still strips markup",
        WE_UI_CleanText( "a<b>c", 46 ), "a b c" );
    WE_Test_EqualString( "ui max length includes spaces",
        WE_UI_CleanText( "a<b", 2 ), "a" );

    WE_Test_EqualString( "reason keeps utf8",
        WE_SanitizeReason( "Grund für äöü!" ), "Grund für äöü" );
    WE_Test_EqualString( "reason strips c1 control",
        WE_SanitizeReason( "a\xC2\x85b" ), "ab" );
    WE_Test_EqualString( "ui strips c1 control",
        WE_UI_CleanText( "a\xC2\x85b", 46 ), "a b" );
    WE_Test_EqualString( "ui strips bidi control",
        WE_UI_CleanText( "a\xE2\x80\xAEb", 46 ), "a b" );
    WE_Test_EqualString( "reason strips bidi control",
        WE_SanitizeReason( "a\xE2\x80\xAEb" ), "ab" );

    WE_Test_EqualUInt( "print take backs off utf8 boundary",
        WE_Print_Take( "ääää", 0, 5 ), 4 );
    WE_Test_EqualUInt( "print take fits one utf8 sequence",
        WE_Print_Take( "ääää", 0, 1 ), 2 );
    WE_Test_EqualUInt( "print take ascii plus partial utf8",
        WE_Print_Take( "aä", 0, 2 ), 1 );

    Client @client = WE_Fake_AddClient( 0, "Alice", "76561198000009001", TEAM_ALPHA );
    WE_Reply reply;
    reply.TableHeader2( "Name", "X" );
    reply.TableAddRow();
    reply.TableSet( 0, "Müller" );
    reply.TableSet( 1, "1" );
    reply.TableAddRow();
    reply.TableSet( 0, "Bob" );
    reply.TableSet( 1, "2" );
    reply.Send( client );
    WE_Test_Contains( "table pads by codepoint not byte",
        WE_StripColors( WE_Fake_Messages() ), "- Bob    | 2" );
    weFakeMessages.resize( 0 );

    String msg = "";
    for ( int i = 0; i < 600; i++ )
        msg += "ä";
    msg += "\n";
    WE_Print( client, msg );
    WE_Test_Assert( "utf8 message chunked", weFakeMessages.length() > 1 );
    for ( uint i = 0; i < weFakeMessages.length(); i++ )
    {
        WE_Test_Assert( "chunk is valid utf8", I18nTest_ValidUtf8( weFakeMessages[i] ) );
        WE_Test_Assert( "chunk fits byte budget", weFakeMessages[i].len() <= WE_PRINT_MAX + 4 );
    }
}
