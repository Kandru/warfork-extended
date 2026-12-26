// Console reply builder — one WE_Print per command; themed lists/tables.

const int WE_REPLY_MAX_COLS = 8;
const int WE_REPLY_MAX_ROWS = 96;
const int WE_REPLY_MAX_CELLS = 768; // 8 * 96
const int WE_ITEM_TAG_MAX = 64;

// Resolve a localized message in a recipient's language without permanently
// changing the caller's active language context.
String WE_Localized_ResolveFor( Client @client, WE_LocalizedText @text )
{
    if ( @text == null )
        return "";
    int previous = WE_I18n_EnterClient( client );
    String result = text.Resolve();
    WE_I18n_Leave( previous );
    return result;
}

// Console message (WE_Print adds the theme prefix) in one recipient's language.
void WE_Localized_Print( Client @client, const String &in prefix,
    WE_LocalizedText @text, const String &in suffix )
{
    if ( @client == null || @text == null )
        return;
    WE_Print( client, prefix + WE_Localized_ResolveFor( client, text ) + suffix );
}

// Engine chat message (G_PrintMsg) to one client in that client's language.
// Never call G_PrintMsg with a null entity here: it would broadcast the
// recipient's text to everyone.
void WE_Localized_Chat( Client @client, const String &in prefix,
    WE_LocalizedText @text, const String &in suffix )
{
    if ( @client == null || @text == null )
        return;
    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return;
    WE_PrintMsg( ent, prefix + WE_Localized_ResolveFor( client, text ) + suffix );
}

void WE_Localized_ChatAllInternal( Client @skip, const String &in lead,
    WE_I18nKey prefixKey, const String &in middle,
    WE_LocalizedText @text, const String &in suffix )
{
    if ( @text == null )
        return;
    bool hasPrefix = int( prefixKey ) >= 0 && int( prefixKey ) < int( WE_I18N_COUNT );
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @client = @G_GetClient( i );
        if ( @client == null || client.state() <= CS_CONNECTING )
            continue;
        if ( @skip != null && client.playerNum == skip.playerNum )
            continue;
        Entity @ent = @client.getEnt();
        if ( @ent == null )
            continue;

        int previous = WE_I18n_EnterClient( client );
        String message = lead;
        if ( hasPrefix )
            message += WE_T( prefixKey );
        message += middle + text.Resolve() + suffix;
        WE_I18n_Leave( previous );
        WE_PrintMsg( ent, message );
    }
}

// Broadcast on the engine chat channel, resolving the message separately for
// each connected recipient so personal language preferences are respected.
void WE_Localized_ChatAll( Client @skip, const String &in prefix,
    WE_LocalizedText @text, const String &in suffix )
{
    WE_Localized_ChatAllInternal( skip, prefix, WE_I18N_COUNT, "", text, suffix );
}

// Same as WE_Localized_ChatAll, with a translated banner (for example the map
// vote prefix) resolved in each recipient's language.
void WE_Localized_ChatAllPrefixed( Client @skip, const String &in lead,
    WE_I18nKey prefixKey, const String &in middle,
    WE_LocalizedText @text, const String &in suffix )
{
    WE_Localized_ChatAllInternal( skip, lead, prefixKey, middle, text, suffix );
}

String[] weReplyCells( WE_REPLY_MAX_CELLS );
int weReplyTableCols = 0;
int weReplyTableRows = 0;
bool weReplyTableOpen = false;

class WE_Reply
{
    String text;

    WE_Reply()
    {
        this.text = "";
    }

    void Clear()
    {
        this.text = "";
        weReplyTableCols = 0;
        weReplyTableRows = 0;
        weReplyTableOpen = false;
    }

    void AddLine( const String &in line )
    {
        this.FlushTable();
        this.text += line;
        if ( line.len() == 0 || line.substr( line.len() - 1, 1 ) != "\n" )
            this.text += "\n";
    }

    // Section title (header color). Prefer this as the first line so [WE] is not on a table header.
    void AddTitle( const String &in title )
    {
        this.FlushTable();
        this.text += WE_Theme_Color( "header" ) + title;
        if ( title.len() == 0 || title.substr( title.len() - 1, 1 ) != "\n" )
            this.text += "\n";
    }

    void AddItem( const String &in line )
    {
        this.FlushTable();
        this.text += WE_Theme_Color( "marker" ) + "- " + WE_Theme_Color( "body" ) + line;
        if ( line.len() == 0 || line.substr( line.len() - 1, 1 ) != "\n" )
            this.text += "\n";
    }

    void TableBegin( int cols )
    {
        this.FlushTable();
        if ( cols < 1 )
            cols = 1;
        if ( cols > WE_REPLY_MAX_COLS )
            cols = WE_REPLY_MAX_COLS;
        weReplyTableCols = cols;
        weReplyTableRows = 0;
        weReplyTableOpen = true;
        for ( int i = 0; i < WE_REPLY_MAX_CELLS; i++ )
            weReplyCells[i] = "";
    }

    void TableAddRow()
    {
        if ( !weReplyTableOpen )
            return;
        if ( weReplyTableRows >= WE_REPLY_MAX_ROWS )
            return;
        weReplyTableRows++;
    }

    void TableSet( int col, const String &in value )
    {
        if ( !weReplyTableOpen )
            return;
        if ( weReplyTableRows <= 0 )
            return;
        if ( col < 0 || col >= weReplyTableCols )
            return;
        int idx = ( weReplyTableRows - 1 ) * weReplyTableCols + col;
        if ( idx < 0 || idx >= WE_REPLY_MAX_CELLS )
            return;
        weReplyCells[idx] = value;
    }

    void TableHeader2( const String &in a, const String &in b )
    {
        this.TableBegin( 2 );
        this.TableAddRow();
        this.TableSet( 0, a );
        this.TableSet( 1, b );
    }

    void TableHeader3( const String &in a, const String &in b, const String &in c )
    {
        this.TableBegin( 3 );
        this.TableAddRow();
        this.TableSet( 0, a );
        this.TableSet( 1, b );
        this.TableSet( 2, c );
    }

    void TableHeader4( const String &in a, const String &in b, const String &in c,
        const String &in d )
    {
        this.TableBegin( 4 );
        this.TableAddRow();
        this.TableSet( 0, a );
        this.TableSet( 1, b );
        this.TableSet( 2, c );
        this.TableSet( 3, d );
    }

    void TableHeader6( const String &in a, const String &in b, const String &in c,
        const String &in d, const String &in e, const String &in f )
    {
        this.TableBegin( 6 );
        this.TableAddRow();
        this.TableSet( 0, a );
        this.TableSet( 1, b );
        this.TableSet( 2, c );
        this.TableSet( 3, d );
        this.TableSet( 4, e );
        this.TableSet( 5, f );
    }

    void TableHeader7( const String &in a, const String &in b, const String &in c,
        const String &in d, const String &in e, const String &in f, const String &in g )
    {
        this.TableBegin( 7 );
        this.TableAddRow();
        this.TableSet( 0, a );
        this.TableSet( 1, b );
        this.TableSet( 2, c );
        this.TableSet( 3, d );
        this.TableSet( 4, e );
        this.TableSet( 5, f );
        this.TableSet( 6, g );
    }

    void FlushTable()
    {
        if ( !weReplyTableOpen )
            return;
        weReplyTableOpen = false;
        if ( weReplyTableRows <= 0 || weReplyTableCols <= 0 )
            return;

        int[] widths( WE_REPLY_MAX_COLS );
        for ( int c = 0; c < weReplyTableCols; c++ )
            widths[c] = 0;

        for ( int r = 0; r < weReplyTableRows; r++ )
        {
            for ( int c = 0; c < weReplyTableCols; c++ )
            {
                int idx = r * weReplyTableCols + c;
                uint vis = WE_Utf8_Length( WE_StripColors( weReplyCells[idx] ) );
                if ( int( vis ) > widths[c] )
                    widths[c] = int( vis );
            }
        }

        String sep = WE_Theme_Color( "sep" );
        String header = WE_Theme_Color( "header" );
        String body = WE_Theme_Color( "body" );
        String marker = WE_Theme_Color( "marker" );

        for ( int r = 0; r < weReplyTableRows; r++ )
        {
            bool isHeader = ( r == 0 );
            // Match visible width of data-row "- " so columns line up.
            if ( isHeader )
                this.text += "  " + header;
            else
                this.text += marker + "- " + body;

            for ( int c = 0; c < weReplyTableCols; c++ )
            {
                if ( c > 0 )
                {
                    this.text += sep + " | ";
                    if ( isHeader )
                        this.text += header;
                    else
                        this.text += body;
                }

                int idx = r * weReplyTableCols + c;
                String cell = weReplyCells[idx];
                this.text += cell;

                uint vis = WE_Utf8_Length( WE_StripColors( cell ) );
                int pad = widths[c] - int( vis );
                for ( int p = 0; p < pad; p++ )
                    this.text += " ";
            }
            this.text += "\n";
        }

        // Blank line before the next section / table.
        this.text += "\n";

        weReplyTableCols = 0;
        weReplyTableRows = 0;
    }

    void Send( Client @client )
    {
        this.FlushTable();
        if ( @client == null )
            return;
        if ( this.text.len() == 0 )
            return;

        // Drop trailing blank lines from the post-table spacer.
        while ( this.text.len() >= 2
            && this.text.substr( this.text.len() - 2, 2 ) == "\n\n" )
        {
            this.text = this.text.substr( 0, this.text.len() - 1 );
        }

        WE_Print( client, this.text );
    }
}

String WE_Console_TeamName( Client @client )
{
    if ( @client == null )
        return "-";
    Entity @ent = @client.getEnt();
    if ( @ent == null )
        return "-";
    Team @team = @G_GetTeam( ent.team );
    if ( @team == null )
        return "-";
    if ( team.name.len() > 0 )
        return team.name;
    if ( team.defaultName.len() > 0 )
        return team.defaultName;
    return "" + ent.team;
}

String WE_Console_SteamLabel( Client @client )
{
    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
        return WE_T( WE_I18N_NO_STEAM_LABEL );
    return steamid;
}

String WE_Console_SteamLabelFromId( const String &in steamid )
{
    if ( steamid.len() == 0 )
        return WE_T( WE_I18N_NO_STEAM_LABEL );
    return steamid;
}

bool WE_Console_TeamIsJoinable( int teamId )
{
    if ( teamId == TEAM_SPECTATOR )
        return true;
    if ( gametype.isTeamBased )
        return teamId == TEAM_ALPHA || teamId == TEAM_BETA;
    return teamId == TEAM_PLAYERS;
}

void WE_Reply_AddPlayerRow( WE_Reply @reply, Client @other, bool withTeam )
{
    if ( @reply == null || @other == null )
        return;

    reply.TableAddRow();
    int col = 0;
    reply.TableSet( col++, "" + other.playerNum );
    reply.TableSet( col++, other.name );
    reply.TableSet( col++, other.clanName );
    if ( withTeam )
        reply.TableSet( col++, WE_Console_TeamName( other ) );
    reply.TableSet( col++, "" + other.stats.score );
    reply.TableSet( col++, "" + other.stats.frags );
    reply.TableSet( col++, WE_Console_SteamLabel( other ) );
}

void WE_Reply_BeginPlayersTable( WE_Reply @reply, bool withTeam )
{
    if ( @reply == null )
        return;
    if ( withTeam )
    {
        reply.TableHeader7( WE_T( WE_I18N_COL_ID ), WE_T( WE_I18N_COL_NAME ),
            WE_T( WE_I18N_COL_CLAN ), WE_T( WE_I18N_COL_TEAM ),
            WE_T( WE_I18N_COL_SCORE ), WE_T( WE_I18N_COL_FRAGS ),
            WE_T( WE_I18N_COL_STEAMID ) );
    }
    else
    {
        reply.TableHeader6( WE_T( WE_I18N_COL_ID ), WE_T( WE_I18N_COL_NAME ),
            WE_T( WE_I18N_COL_CLAN ), WE_T( WE_I18N_COL_SCORE ),
            WE_T( WE_I18N_COL_FRAGS ), WE_T( WE_I18N_COL_STEAMID ) );
    }
}

void WE_Reply_AddPlayers( WE_Reply @reply, bool includeSpectators, bool withTeam )
{
    if ( @reply == null )
        return;

    reply.AddTitle( WE_T( WE_I18N_TITLE_PLAYERS ) );
    WE_Reply_BeginPlayersTable( reply, withTeam );
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, includeSpectators ) )
            continue;
        WE_Reply_AddPlayerRow( reply, other, withTeam );
    }
}

void WE_Reply_AddPlayerMatches( WE_Reply @reply, const String &in query, bool includeSpectators, bool withTeam )
{
    if ( @reply == null )
        return;

    bool started = false;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, includeSpectators ) )
            continue;
        if ( !WE_ClientNameMatches( other, query ) )
            continue;
        if ( !started )
        {
            reply.AddTitle( WE_T( WE_I18N_TITLE_PLAYERS ) );
            WE_Reply_BeginPlayersTable( reply, withTeam );
            started = true;
        }
        WE_Reply_AddPlayerRow( reply, other, withTeam );
    }
}

void WE_Reply_AddPlayerSteamMatches( WE_Reply @reply, const String &in query, bool includeSpectators, bool withTeam )
{
    if ( @reply == null )
        return;

    bool started = false;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, includeSpectators ) )
            continue;
        if ( !WE_ClientSteamMatches( other, query ) )
            continue;
        if ( !started )
        {
            reply.AddTitle( WE_T( WE_I18N_TITLE_PLAYERS ) );
            WE_Reply_BeginPlayersTable( reply, withTeam );
            started = true;
        }
        WE_Reply_AddPlayerRow( reply, other, withTeam );
    }
}

void WE_Reply_AddOfflineRow( WE_Reply @reply, int id, const String &in name, const String &in clan,
    const String &in steamid, bool withTeam )
{
    if ( @reply == null )
        return;

    String displayName = name;
    if ( displayName.len() == 0 )
        displayName = WE_T( WE_I18N_UNKNOWN );

    reply.TableAddRow();
    int col = 0;
    reply.TableSet( col++, "" + id );
    reply.TableSet( col++, displayName );
    reply.TableSet( col++, clan );
    if ( withTeam )
        reply.TableSet( col++, "-" );
    reply.TableSet( col++, "-" );
    reply.TableSet( col++, "-" );
    reply.TableSet( col++, WE_Console_SteamLabelFromId( steamid ) );
}

void WE_Reply_AddRecentDisconnects( WE_Reply @reply )
{
    if ( @reply == null )
        return;

    if ( WE_RecentDisconnects_LoadListed() <= 0 )
        return;

    reply.AddTitle( WE_T( WE_I18N_TITLE_RECENT ) );
    WE_Reply_BeginPlayersTable( reply, false );
    for ( int i = 0; i < weRecentCount; i++ )
    {
        String steamid = weRecentIds[i];
        String data;
        WE_UserLoad( steamid, data );
        String name = WE_DocGet( data, "name" );
        String clan = WE_DocGet( data, "clan" );
        WE_Reply_AddOfflineRow( reply, WE_RECENT_ID_BASE + i, name, clan, steamid, false );
    }
}

void WE_Reply_AddRecentMatches( WE_Reply @reply, const String &in query, bool byName )
{
    if ( @reply == null )
        return;

    WE_RecentDisconnects_LoadListed();
    bool started = false;
    for ( int i = 0; i < weRecentCount; i++ )
    {
        String steamid = weRecentIds[i];
        String data;
        WE_UserLoad( steamid, data );

        bool matches = byName
            ? WE_RecentDisconnects_NameMatchesData( data, query )
            : WE_RecentDisconnects_SteamMatches( steamid, query );
        if ( !matches )
            continue;
        if ( !started )
        {
            reply.AddTitle( WE_T( WE_I18N_TITLE_RECENT ) );
            WE_Reply_BeginPlayersTable( reply, false );
            started = true;
        }
        String name = WE_DocGet( data, "name" );
        String clan = WE_DocGet( data, "clan" );
        WE_Reply_AddOfflineRow( reply, WE_RECENT_ID_BASE + i, name, clan, steamid, false );
    }
}

void WE_Reply_AddItems( WE_Reply @reply )
{
    if ( @reply == null )
        return;

    reply.AddTitle( WE_T( WE_I18N_TITLE_ITEMS ) );
    reply.TableHeader3( WE_T( WE_I18N_COL_ID ), WE_T( WE_I18N_COL_NAME ),
        WE_T( WE_I18N_COL_SLUG ) );
    for ( int i = 1; i < WE_ITEM_TAG_MAX; i++ )
    {
        Item @item = @G_GetItem( i );
        if ( @item == null )
            continue;
        if ( item.name.len() == 0 )
            continue;
        reply.TableAddRow();
        reply.TableSet( 0, "" + item.tag );
        reply.TableSet( 1, item.name );
        reply.TableSet( 2, item.shortName );
    }
}

void WE_Reply_AddTeams( WE_Reply @reply )
{
    if ( @reply == null )
        return;

    reply.AddTitle( WE_T( WE_I18N_TITLE_TEAMS ) );
    reply.TableHeader3( WE_T( WE_I18N_COL_ID ), WE_T( WE_I18N_COL_NAME ),
        WE_T( WE_I18N_COL_SLUG ) );
    for ( int t = TEAM_SPECTATOR; t < GS_MAX_TEAMS; t++ )
    {
        if ( !WE_Console_TeamIsJoinable( t ) )
            continue;
        Team @team = @G_GetTeam( t );
        if ( @team == null )
            continue;
        reply.TableAddRow();
        reply.TableSet( 0, "" + t );
        String teamName = team.name;
        if ( teamName.len() == 0 )
            teamName = "?";
        reply.TableSet( 1, teamName );
        reply.TableSet( 2, team.defaultName );
    }
}

void WE_Reply_AddAwardsTable( WE_Reply @reply )
{
    if ( @reply == null )
        return;
    reply.AddTitle( WE_T( WE_I18N_TITLE_AWARDS ) );
    reply.TableHeader3( WE_T( WE_I18N_COL_COUNT ), WE_T( WE_I18N_COL_AWARD ),
        WE_T( WE_I18N_COL_DESCRIPTION ) );
}

void WE_Reply_AddUsagePlayers( WE_Reply @reply, const String &in usage, bool includeSpectators, bool withTeam )
{
    if ( @reply == null )
        return;
    reply.AddLine( usage );
    WE_Reply_AddPlayers( reply, includeSpectators, withTeam );
}

// Resolve query; print usage + player table, or the ambiguous matches.
Client @WE_ClientFromQuery( Client @actor, const String &in query, const String &in usage,
    bool includeSpectators, bool withTeam )
{
    if ( query.len() == 0 )
    {
        WE_Reply reply;
        WE_Reply_AddUsagePlayers( reply, usage, includeSpectators, withTeam );
        reply.Send( actor );
        return null;
    }

    if ( query.isNumerical() )
    {
        int num = query.toInt();
        if ( num >= 0 && num < WE_RECENT_ID_BASE )
        {
            Client @byNum = @G_GetClient( num );
            if ( WE_ClientListed( byNum, includeSpectators ) )
                return byNum;
        }
    }

    int matchCount = 0;
    int exactCount = 0;
    Client @found = null;
    Client @exact = null;

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, includeSpectators ) )
            continue;
        if ( !WE_ClientNameMatches( other, query ) )
            continue;

        matchCount++;
        @found = @other;
        if ( WE_ClientNameEquals( other, query ) )
        {
            exactCount++;
            @exact = @other;
        }
    }

    int kind = WE_UniqueMatchKind( matchCount, exactCount );
    if ( kind == WE_MATCH_UNIQUE )
        return found;
    if ( kind == WE_MATCH_EXACT )
        return exact;

    if ( kind == WE_MATCH_AMBIGUOUS )
    {
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_PLAYER_AMBIGUOUS ) );
        WE_Reply_AddPlayerMatches( reply, query, includeSpectators, withTeam );
        reply.Send( actor );
        return null;
    }

    WE_Reply reply;
    WE_Reply_AddUsagePlayers( reply, usage, includeSpectators, withTeam );
    reply.Send( actor );
    return null;
}

// First args token as userid. withTeam=true for most cmds; false for kick/ban.
Client @WE_ClientFromArg( Client @actor, const String &in argsString, const String &in usage,
    bool includeSpectators, bool withTeam )
{
    return WE_ClientFromQuery( actor, argsString.getToken( 0 ), usage, includeSpectators, withTeam );
}
