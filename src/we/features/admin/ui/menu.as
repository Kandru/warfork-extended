// Operator menu provider. Every screen is generated from current server state;
// every action revalidates operator privilege and target identity before
// calling the same domain APIs used by the console commands.

const String WE_ADMIN_UI_PROVIDER = "admin";
const int WE_ADMIN_UI_PAGE_SIZE = 7;
const int WE_ADMIN_UI_ADMIN_PAGE_SIZE = 6;
const int WE_ADMIN_UI_BOT_PAGE_SIZE = 7;
const String WE_ADMIN_UI_REASON = "admin menu";

bool WE_AdminUI_HasAccess( Client @client )
{
    if ( we_enabled.integer != 1 || @client == null )
        return false;
    return WE_IsOperator( client );
}

bool WE_AdminUI_Authorize( Client @client, const String &in node, const String &in params,
    const String &in action, String &out reason )
{
    reason = "";
    if ( WE_AdminUI_HasAccess( client ) )
        return true;
    reason = WE_MSG_ADMIN_REQUIRED;
    return false;
}

int WE_AdminUI_IdentityHash( const String &in text )
{
    int hash = 5381;
    for ( uint i = 0; i < text.len(); i++ )
    {
        String ch = text.substr( i, 1 );
        int code = 1;
        for ( uint k = 0; k < WE_UI_TEXT_CHARS.len(); k++ )
        {
            if ( WE_UI_TEXT_CHARS.substr( k, 1 ) == ch )
            {
                code = int( k ) + 2;
                break;
            }
        }
        hash = hash * 33 + code;
    }
    return hash & 0x7fffffff;
}

String WE_AdminUI_TargetKey( Client @client )
{
    if ( @client == null )
        return "";
    String steam = WE_SteamId( client );
    String steamTok = steam.len() > 0 ? steam : "-";
    int hash = WE_AdminUI_IdentityHash( WE_UI_ClientIdentity( client ) );
    return client.playerNum + " " + steamTok + " " + hash;
}

String WE_AdminUI_TargetParams( Client @client, int originPage )
{
    if ( originPage < 1 )
        originPage = 1;
    return WE_AdminUI_TargetKey( client ) + " " + originPage;
}

int WE_AdminUI_TargetOriginPage( const String &in params )
{
    String tok = params.getToken( 3 );
    if ( tok.len() > 0 && tok.isNumerical() )
    {
        int origin = tok.toInt();
        if ( origin >= 1 )
            return origin;
    }
    return 1;
}

Client @WE_AdminUI_Target( const String &in params )
{
    String slotTok = params.getToken( 0 );
    if ( slotTok.len() == 0 || !slotTok.isNumerical() )
        return null;
    int slot = slotTok.toInt();
    if ( slot < 0 || slot >= maxClients )
        return null;
    Client @target = @G_GetClient( slot );
    if ( !WE_ClientListed( target, true ) )
        return null;
    String steamTok = params.getToken( 1 );
    String expectedSteam = steamTok == "-" ? "" : steamTok;
    if ( WE_SteamId( target ) != expectedSteam )
        return null;
    String hashTok = params.getToken( 2 );
    int expectedHash = hashTok.isNumerical() ? hashTok.toInt() : -1;
    if ( expectedHash != WE_AdminUI_IdentityHash( WE_UI_ClientIdentity( target ) ) )
        return null;
    return target;
}

void WE_AdminUI_AddPager( WE_UI_Screen @screen, int page, int pages )
{
    if ( page > 1 )
        screen.AddRow( "Previous page", "prev" );
    if ( page < pages )
        screen.AddRow( "Next page", "next" );
}

void WE_AdminUI_AddPagerFor( WE_UI_Screen @screen, int total, int page, int pageSize )
{
    int pages = ( total + pageSize - 1 ) / pageSize;
    if ( pages < 1 )
        pages = 1;
    WE_AdminUI_AddPager( screen, page, pages );
}

int WE_AdminUI_ClampPage( int page, int pages )
{
    if ( pages < 1 )
        return 1;
    if ( page < 1 )
        return 1;
    if ( page > pages )
        return pages;
    return page;
}

int WE_AdminUI_BeginPage( int total, int page, int pageSize, const String &in title,
    WE_UI_Screen @screen, int &out start, int &out end )
{
    int pages = ( total + pageSize - 1 ) / pageSize;
    if ( pages < 1 )
        pages = 1;
    page = WE_AdminUI_ClampPage( page, pages );
    screen.title = title + " " + page + "/" + pages;
    start = ( page - 1 ) * pageSize;
    end = start + pageSize;
    if ( end > total )
        end = total;
    return page;
}

String WE_AdminUI_FormatDisplay( const String &in name, const String &in clan,
    const String &in fallback )
{
    String cleanName = WE_Trim( WE_StripColors( name ) );
    String cleanClan = WE_Trim( WE_StripColors( clan ) );
    if ( cleanName.len() == 0 )
        cleanName = fallback;
    if ( cleanClan.len() == 0 )
        return cleanName;
    return "[" + cleanClan + "] " + cleanName;
}

String WE_AdminUI_ResolveSteamDisplay( const String &in steamid, const String &in fallbackName,
    const String &in fallbackClan )
{
    Client @online = @WE_FindClientBySteamId( steamid );
    if ( @online != null )
        return WE_ClientDisplayName( online );

    String data;
    if ( WE_UserLoad( steamid, data ) )
    {
        String name = WE_DocGet( data, "name" );
        String clan = WE_DocGet( data, "clan" );
        if ( name.len() > 0 || clan.len() > 0 )
            return WE_AdminUI_FormatDisplay( name, clan, steamid );
    }
    if ( fallbackName.len() > 0 || fallbackClan.len() > 0 )
        return WE_AdminUI_FormatDisplay( fallbackName, fallbackClan, steamid );
    return steamid;
}

bool WE_AdminUI_ListContains( String[]@ values, const String &in value )
{
    if ( @values == null )
        return false;
    for ( uint i = 0; i < values.length(); i++ )
    {
        if ( values[i] == value )
            return true;
    }
    return false;
}

uint WE_AdminUI_BanUnix( int index )
{
    if ( index < 0 || index >= weBanListCount )
        return 0;
    String value = weBanListUnix[index];
    if ( value.len() > 0 && value.isNumerical() )
        return uint( value.toInt() );
    return 0;
}

bool WE_AdminUI_BanComesBefore( int first, int second )
{
    uint a = WE_AdminUI_BanUnix( first );
    uint b = WE_AdminUI_BanUnix( second );
    if ( a != b )
        return a > b;
    return first < second;
}

String WE_AdminUI_BanDisplay( int index )
{
    if ( index < 0 || index >= weBanListCount )
        return "";
    return WE_AdminUI_FormatDisplay( weBanListUsername[index], weBanListClan[index],
        weBanListSteamId[index] );
}

String WE_AdminUI_BanLabel( int index )
{
    if ( index < 0 || index >= weBanListCount )
        return "";
    return WE_FormatUnixDate( WE_AdminUI_BanUnix( index ) ) + " - " + WE_AdminUI_BanDisplay( index );
}

bool WE_AdminUI_FindBanIndex( const String &in steamid, int &out result )
{
    result = -1;
    for ( int i = 0; i < weBanListCount; i++ )
    {
        if ( weBanListSteamId[i] == steamid )
        {
            result = i;
            return true;
        }
    }
    return false;
}

bool WE_AdminUI_BuildRoot( WE_UI_Screen @screen )
{
    screen.title = "Admin";
    screen.AddRow( "Players", "players" );
    screen.AddRow( "Bots", "bots" );
    if ( WE_BanList_Enabled() )
        screen.AddRow( "Banned players", "bans" );
    screen.AddRow( "Admins", "admins" );
    screen.AddRow( "Settings", "settings" );
    return true;
}

bool WE_AdminUI_BuildPlayers( Client @client, int page, WE_UI_Screen @screen )
{
    array<Client@> listed;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( WE_ClientListed( other, true ) )
            listed.insertLast( @other );
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( int( listed.length() ), page, WE_ADMIN_UI_PAGE_SIZE,
        "Players", screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        Client @other = @listed[i];
        String label = "#" + ( i + 1 ) + " " + WE_ClientDisplayName( other );
        screen.AddRow( label, "pick " + WE_AdminUI_TargetParams( other, page ) );
    }
    WE_AdminUI_AddPagerFor( screen, int( listed.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildBans( int page, WE_UI_Screen @screen )
{
    WE_BanList_Reload();

    array<int> active;
    for ( int i = 0; i < weBanListCount; i++ )
    {
        if ( weBanListSteamId[i].len() > 0 )
            active.insertLast( i );
    }
    for ( uint i = 1; i < active.length(); i++ )
    {
        int current = active[i];
        int j = int( i ) - 1;
        while ( j >= 0 && WE_AdminUI_BanComesBefore( current, active[j] ) )
        {
            active[j + 1] = active[j];
            j--;
        }
        active[j + 1] = current;
    }

    int total = int( active.length() );
    int start;
    int end;
    page = WE_AdminUI_BeginPage( total, page, WE_ADMIN_UI_PAGE_SIZE,
        "Bans", screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        int index = active[i];
        String steamid = weBanListSteamId[index];
        screen.AddRow( WE_AdminUI_BanLabel( index ), "unban " + steamid );
    }
    WE_AdminUI_AddPagerFor( screen, total, page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildAdmins( Client @client, int page, WE_UI_Screen @screen )
{
    WE_Operators_Reload();

    array<String> ids;
    array<String> labels;
    array<String> codes;

    for ( uint i = 0; i < weOperatorsManagedIds.length(); i++ )
    {
        String id = weOperatorsManagedIds[i];
        String display = WE_AdminUI_ResolveSteamDisplay( id,
            weOperatorsManagedNames[i], weOperatorsManagedClans[i] );
        bool isGlobal = weOperatorsManagedGlobal[i];
        String source = isGlobal ? "Global" : "Local";
        if ( WE_Operators_IsConfiguredSteamId( id ) )
            source += "+Config";
        ids.insertLast( id );
        labels.insertLast( "[" + source + "] " + display );
        codes.insertLast( isGlobal ? "g" : "l" );
    }

    String[] cvarIds;
    WE_Operators_GetCvarSteamIds( cvarIds );
    for ( uint i = 0; i < cvarIds.length(); i++ )
    {
        String id = cvarIds[i];
        if ( WE_AdminUI_ListContains( ids, id ) )
            continue;
        ids.insertLast( id );
        labels.insertLast( "[Config] " + WE_AdminUI_ResolveSteamDisplay( id, "", "" ) );
        codes.insertLast( "c" );
    }

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, true ) || !other.isOperator )
            continue;
        String id = WE_SteamId( other );
        if ( id.len() == 0 || WE_AdminUI_ListContains( ids, id ) )
            continue;
        ids.insertLast( id );
        labels.insertLast( "[Engine] " + WE_ClientDisplayName( other ) );
        codes.insertLast( "e" );
    }

    int total = int( ids.length() );
    int start;
    int end;
    page = WE_AdminUI_BeginPage( total, page, WE_ADMIN_UI_ADMIN_PAGE_SIZE,
        "Admins", screen, start, end );
    screen.AddRow( "Add local admin", "addadminMenu" );
    if ( WE_Operators_CanManageGlobal( client ) )
        screen.AddRow( "Add global admin", "addglobaladminMenu" );
    for ( int i = start; i < end; i++ )
        screen.AddRow( labels[i], "admin " + codes[i] + " " + ids[i] );

    WE_AdminUI_AddPagerFor( screen, total, page, WE_ADMIN_UI_ADMIN_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildAddAdmin( const String &in params, int page, WE_UI_Screen @screen )
{
    bool isGlobal = params == "g";
    array<Client@> eligible;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, true ) )
            continue;
        if ( WE_IsOperator( other ) )
            continue;
        if ( WE_SteamId( other ).len() == 0 )
            continue;
        eligible.insertLast( @other );
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( int( eligible.length() ), page, WE_ADMIN_UI_PAGE_SIZE,
        isGlobal ? "Add global admin" : "Add local admin", screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        Client @other = @eligible[i];
        String label = "#" + ( i + 1 ) + " " + WE_ClientDisplayName( other );
        String suffix = isGlobal ? " g" : "";
        screen.AddRow( label, "addadmin " + WE_AdminUI_TargetKey( other ) + suffix );
    }
    WE_AdminUI_AddPagerFor( screen, int( eligible.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildPlayer( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Back", "back" );
        return true;
    }
    screen.title = WE_ClientDisplayName( target );
    screen.AddRow( "Respawn", "respawn" );
    screen.AddRow( "Strip weapons and ammo", "strip" );
    screen.AddRow( "Change team", "teamMenu" );
    screen.AddRow( "Give weapon", "giveMenu" );
    screen.AddRow( "Remove weapon", "removeMenu" );
    screen.AddRow( "Give award", "awardGiveMenu" );
    screen.AddRow( "Remove award", "awardRemoveMenu" );
    screen.AddRow( "Kick", "kickMenu" );
    screen.AddRow( "Ban", "banMenu" );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildTeams( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Back", "back" );
        return true;
    }
    screen.title = "Team for " + WE_ClientDisplayName( target );
    for ( int t = TEAM_SPECTATOR; t < GS_MAX_TEAMS; t++ )
    {
        if ( !WE_ChangeTeam_IsJoinable( t ) )
            continue;
        Team @team = @G_GetTeam( t );
        if ( @team == null )
            continue;
        screen.AddRow( WE_StripColors( team.name ), "team " + t );
    }
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildWeapons( const String &in params, int page, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Back", "back" );
        return true;
    }

    array<int> tags;
    array<String> labels;
    for ( int i = 1; i < WE_ITEM_TAG_MAX; i++ )
    {
        Item @item = @G_GetItem( i );
        if ( @item == null || item.name.len() == 0 )
            continue;
        if ( ( item.type & IT_WEAPON ) == 0 )
            continue;
        tags.insertLast( i );
        labels.insertLast( item.name );
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( int( tags.length() ), page, WE_ADMIN_UI_PAGE_SIZE,
        "Weapon", screen, start, end );
    for ( int i = start; i < end; i++ )
        screen.AddRow( labels[i], "item " + tags[i] );
    WE_AdminUI_AddPagerFor( screen, int( tags.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildAwards( const String &in params, int page, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Back", "back" );
        return true;
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( weAwardCount, page, WE_ADMIN_UI_PAGE_SIZE,
        "Award", screen, start, end );
    for ( int i = start; i < end; i++ )
        screen.AddRow( weAwardTitle[i] + " (" + weAwardId[i] + ")", "award " + i );
    WE_AdminUI_AddPagerFor( screen, weAwardCount, page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildConfirm( const String &in node, const String &in params, WE_UI_Screen @screen )
{
    if ( node == "confirmunban" )
    {
        String steamid = params;
        int index = -1;
        WE_BanList_Reload();
        if ( WE_AdminUI_FindBanIndex( steamid, index ) )
        {
            screen.title = "Unban " + WE_AdminUI_BanDisplay( index ) + "?";
            screen.AddRow( "Confirm unban", "confirm" );
        }
        else
        {
            screen.title = "Ban unavailable";
        }
        screen.AddRow( "Cancel", "confirmunbanCancel" );
        return true;
    }

    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Back", "playerCancel" );
        return true;
    }
    if ( node == "confirmban" )
    {
        screen.title = "Ban " + WE_ClientDisplayName( target ) + "?";
        screen.AddRow( "Confirm ban", "confirm" );
    }
    else
    {
        screen.title = "Kick " + WE_ClientDisplayName( target ) + "?";
        screen.AddRow( "Confirm kick", "confirm" );
    }
    screen.AddRow( "Cancel", "playerCancel" );
    return true;
}

bool WE_AdminUI_BuildConfirmAddAdmin( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = "Player unavailable";
        screen.AddRow( "Cancel", "addadminCancel" );
        return true;
    }
    bool isGlobal = params.getToken( 3 ) == "g";
    screen.title = "Add " + ( isGlobal ? "global" : "local" ) + " admin "
        + WE_ClientDisplayName( target ) + "?";
    screen.AddRow( "Confirm add", "confirm" );
    screen.AddRow( "Cancel", "addadminCancel" );
    return true;
}

bool WE_AdminUI_BuildConfirmRemoveAdmin( const String &in params, WE_UI_Screen @screen )
{
    WE_Operators_EnsureLoaded();
    String steamid = params.getToken( 0 );
    String scopeText = params.getToken( 1 );
    bool isGlobal = scopeText == "g";
    int index = WE_Operators_FindManagedScoped( steamid, isGlobal );
    if ( index < 0 )
    {
        screen.title = "Admin unavailable";
        screen.AddRow( "Cancel", "removeadminCancel" );
        return true;
    }
    String display = WE_AdminUI_ResolveSteamDisplay( steamid,
        weOperatorsManagedNames[index], weOperatorsManagedClans[index] );
    screen.title = "Remove " + ( isGlobal ? "global" : "local" ) + " admin " + display + "?";
    screen.AddRow( "Confirm remove", "confirm" );
    screen.AddRow( "Cancel", "removeadminCancel" );
    return true;
}

bool WE_AdminUI_BuildAdminInfo( const String &in params, WE_UI_Screen @screen )
{
    String code = params.getToken( 0 );
    String steamid = params.getToken( 1 );
    String display = WE_AdminUI_ResolveSteamDisplay( steamid, "", "" );
    if ( code == "c" )
        screen.title = "Config admin: " + display;
    else
        screen.title = "Engine op: " + display;
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildBots( WE_UI_Screen @screen )
{
    int active = WE_Bots_ActiveCount();
    int requested = WE_Bots_RequestedCount();
    if ( WE_Bots_GametypeControlled() )
        screen.title = "Bots " + active + " (gametype-controlled)";
    else
        screen.title = "Bots " + active + " active, " + requested + " requested";

    screen.AddRow( "Add bot", "addbot" );
    screen.AddRow( "Remove bot", "removebot" );
    screen.AddRow( "Respawn Bots", "respawnMenu" );
    screen.AddRow( "Difficulty: " + WE_Bots_SkillLabel( WE_Bots_Skill() ), "skillMenu" );
    screen.AddRow( "Personality: " + WE_Bots_PersonalityLabel(), "personalityMenu" );
    screen.AddRow( "Dummy bots: " + ( WE_Bots_Dummy() ? "On" : "Off" ), "toggleDummy" );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildBotSkill( WE_UI_Screen @screen )
{
    screen.title = WE_Bots_SkillPending() ? "Bot difficulty (next map)" : "Bot difficulty";
    int current = WE_Bots_Skill();
    for ( int skill = 0; skill < WE_BOTS_SKILL_COUNT; skill++ )
    {
        String label = WE_Bots_SkillLabel( skill );
        if ( skill == current )
            label += " (current)";
        screen.AddRow( label, "botskill " + skill );
    }
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildBotPersonality( int page, WE_UI_Screen @screen )
{
    int start;
    int end;
    page = WE_AdminUI_BeginPage( WE_BOTS_PERSONALITY_CHOICES, page, WE_ADMIN_UI_BOT_PAGE_SIZE,
        "Bot personality", screen, start, end );
    int current = WE_Bots_PersonalityChoice();
    for ( int i = start; i < end; i++ )
    {
        String label = WE_Bots_PersonalityLabelAt( i );
        if ( i == current )
            label += " (current)";
        screen.AddRow( label, "botpersonality " + i );
    }
    WE_AdminUI_AddPagerFor( screen, WE_BOTS_PERSONALITY_CHOICES, page, WE_ADMIN_UI_BOT_PAGE_SIZE );
    screen.AddRow( "Back", "back" );
    return true;
}

bool WE_AdminUI_BuildConfirmRespawnBots( WE_UI_Screen @screen )
{
    int active = WE_Bots_ActiveCount();
    if ( active <= 0 )
    {
        screen.title = "No bots to respawn";
        screen.AddRow( "Cancel", "respawnCancel" );
        return true;
    }
    screen.title = "Respawn " + active + " bots?";
    screen.AddRow( "Confirm respawn", "confirm" );
    screen.AddRow( "Cancel", "respawnCancel" );
    return true;
}

bool WE_AdminUI_Build( Client @client, const String &in node, const String &in params, int page, WE_UI_Screen @screen )
{
    if ( !WE_AdminUI_HasAccess( client ) )
        return false;

    if ( node == "root" || node.len() == 0 )
        return WE_AdminUI_BuildRoot( screen );
    if ( node == "players" )
        return WE_AdminUI_BuildPlayers( client, page, screen );
    if ( node == "bots" )
        return WE_AdminUI_BuildBots( screen );
    if ( node == "botskill" )
        return WE_AdminUI_BuildBotSkill( screen );
    if ( node == "botpersonality" )
        return WE_AdminUI_BuildBotPersonality( page, screen );
    if ( node == "confirmrespawnbots" )
        return WE_AdminUI_BuildConfirmRespawnBots( screen );
    if ( node == "bans" )
        return WE_AdminUI_BuildBans( page, screen );
    if ( node == "admins" )
        return WE_AdminUI_BuildAdmins( client, page, screen );
    if ( node == "addadmin" )
        return WE_AdminUI_BuildAddAdmin( params, page, screen );
    if ( node == "player" )
        return WE_AdminUI_BuildPlayer( params, screen );
    if ( node == "team" )
        return WE_AdminUI_BuildTeams( params, screen );
    if ( node == "giveweapon" || node == "removeweapon" )
        return WE_AdminUI_BuildWeapons( params, page, screen );
    if ( node == "giveaward" || node == "removeaward" )
        return WE_AdminUI_BuildAwards( params, page, screen );
    if ( node == "confirmkick" || node == "confirmban" || node == "confirmunban" )
        return WE_AdminUI_BuildConfirm( node, params, screen );
    if ( node == "confirmaddadmin" )
        return WE_AdminUI_BuildConfirmAddAdmin( params, screen );
    if ( node == "confirmremoveadmin" )
        return WE_AdminUI_BuildConfirmRemoveAdmin( params, screen );
    if ( node == "admininfo" )
        return WE_AdminUI_BuildAdminInfo( params, screen );
    if ( node == "settings" )
        return WE_AdminSettings_BuildList( page, screen );
    if ( node == "setting" )
        return WE_AdminSettings_BuildDetail( params, screen );
    return false;
}

int WE_AdminUI_ParseIntAfter( const String &in action, const String &in prefix, int fallback )
{
    if ( action.len() <= prefix.len() )
        return fallback;
    String rest = action.substr( prefix.len() );
    if ( !rest.isNumerical() )
        return fallback;
    return rest.toInt();
}

void WE_AdminUI_PlayerFallback( WE_UI_Transition @transition, const String &in message )
{
    transition.Go( "players", "", 1, message );
}

void WE_AdminUI_HandleBack( const String &in node, const String &in params, int page,
    WE_UI_Transition @transition )
{
    if ( node == "player" )
    {
        transition.Go( "players", "", WE_AdminUI_TargetOriginPage( params ) );
        return;
    }
    if ( node == "team" || node == "giveweapon" || node == "removeweapon"
        || node == "giveaward" || node == "removeaward" )
    {
        transition.Go( "player", params, 1 );
        return;
    }
    if ( node == "botskill" || node == "botpersonality" || node == "confirmrespawnbots" )
    {
        transition.Go( "bots", "", 1 );
        return;
    }
    if ( node == "admins" || node == "bans" || node == "players" || node == "settings"
        || node == "bots" )
    {
        transition.Go( "root", "", 1 );
        return;
    }
    if ( node == "addadmin" )
    {
        transition.Go( "admins", "", 1 );
        return;
    }
    if ( node == "admininfo" )
    {
        transition.Go( "admins", "", page );
        return;
    }
    if ( node == "setting" )
    {
        transition.Go( "settings", "", page );
        return;
    }
    transition.Go( "root", "", 1 );
}

void WE_AdminUI_Act( Client @client, const String &in node, const String &in params, int page,
    const String &in action, WE_UI_Transition @transition )
{
    if ( !WE_AdminUI_HasAccess( client ) )
    {
        transition.Done();
        return;
    }

    if ( action == "players" )
    {
        transition.Go( "players", "", 1 );
        return;
    }
    if ( action == "bots" )
    {
        transition.Go( "bots", "", 1 );
        return;
    }
    if ( action == "bans" )
    {
        transition.Go( "bans", "", 1 );
        return;
    }
    if ( action == "admins" )
    {
        transition.Go( "admins", "", 1 );
        return;
    }
    if ( action == "settings" )
    {
        transition.Go( "settings", "", 1 );
        return;
    }
    if ( action == "addadminMenu" )
    {
        transition.Go( "addadmin", "", 1 );
        return;
    }
    if ( action == "addglobaladminMenu" )
    {
        if ( !WE_Operators_CanManageGlobal( client ) )
            return;
        transition.Go( "addadmin", "g", 1 );
        return;
    }
    if ( action == "prev" ) { transition.Go( node, params, page > 1 ? page - 1 : 1 ); return; }
    if ( action == "next" ) { transition.Go( node, params, page + 1 ); return; }
    if ( action == "back" )
    {
        WE_AdminUI_HandleBack( node, params, page, transition );
        return;
    }
    if ( action.len() > 5 && action.substr( 0, 5 ) == "pick " )
    {
        transition.Go( "player", action.substr( 5 ), 1 );
        return;
    }
    if ( action.len() > 6 && action.substr( 0, 6 ) == "unban " )
    {
        transition.Go( "confirmunban", action.substr( 6 ), page );
        return;
    }
    if ( action.len() > 8 && action.substr( 0, 8 ) == "setting " )
    {
        transition.Go( "setting", action.substr( 8 ), page );
        return;
    }
    if ( action.len() > 9 && action.substr( 0, 9 ) == "addadmin " )
    {
        transition.Go( "confirmaddadmin", action.substr( 9 ), page );
        return;
    }
    if ( action.len() > 6 && action.substr( 0, 6 ) == "admin " )
    {
        String rest = action.substr( 6 );
        String code = rest.getToken( 0 );
        String steamid = rest.getToken( 1 );
        if ( !WE_ValidSteamId( steamid ) )
            return;
        if ( code == "g" || code == "l" )
        {
            transition.Go( "confirmremoveadmin", steamid + " " + code, page );
            return;
        }
        if ( code == "c" || code == "e" )
        {
            transition.Go( "admininfo", code + " " + steamid, page );
            return;
        }
        return;
    }

    if ( node == "bots" )
    {
        if ( action == "addbot" )
        {
            int result = WE_Bots_AddOne();
            if ( result == WE_BOTS_FIXED )
                transition.Redraw( WE_MSG_BOTS_FIXED );
            else if ( result == WE_BOTS_FULL )
                transition.Redraw( WE_MSG_BOTS_FULL );
            else
                transition.Redraw( WE_MSG_BOTS_ADDED );
            return;
        }
        if ( action == "removebot" )
        {
            int result = WE_Bots_RemoveOne();
            if ( result == WE_BOTS_FIXED )
                transition.Redraw( WE_MSG_BOTS_FIXED );
            else if ( result == WE_BOTS_NONE )
                transition.Redraw( WE_MSG_BOTS_NONE );
            else
                transition.Redraw( WE_MSG_BOTS_REMOVED );
            return;
        }
        if ( action == "respawnMenu" )
        {
            if ( WE_Bots_ActiveCount() <= 0 )
            {
                transition.Redraw( WE_MSG_BOTS_NO_ACTIVE );
                return;
            }
            transition.Go( "confirmrespawnbots", "", 1 );
            return;
        }
        if ( action == "skillMenu" )
        {
            transition.Go( "botskill", "", 1 );
            return;
        }
        if ( action == "personalityMenu" )
        {
            transition.Go( "botpersonality", "", 1 );
            return;
        }
        if ( action == "toggleDummy" )
        {
            bool enabled = !WE_Bots_Dummy();
            WE_Bots_SetDummy( enabled );
            transition.Redraw( enabled ? WE_MSG_BOTS_DUMMY_ON : WE_MSG_BOTS_DUMMY_OFF );
            return;
        }
        return;
    }

    if ( node == "botskill" && action.len() > 9 && action.substr( 0, 9 ) == "botskill " )
    {
        int skill = WE_AdminUI_ParseIntAfter( action, "botskill ", -1 );
        if ( skill < 0 )
            return;
        if ( !WE_Bots_SetSkill( skill ) )
            return;
        String message = WE_MSG_BOTS_SKILL_PREFIX + WE_Bots_SkillLabel( skill )
            + WE_MSG_BOTS_SKILL_SUFFIX;
        transition.Redraw( message );
        return;
    }

    if ( node == "botpersonality" && action.len() > 15
        && action.substr( 0, 15 ) == "botpersonality " )
    {
        int choice = WE_AdminUI_ParseIntAfter( action, "botpersonality ", -1 );
        if ( choice < 0 )
            return;
        if ( !WE_Bots_SetPersonalityChoice( choice ) )
            return;
        String message = WE_MSG_BOTS_PERSONALITY_PREFIX
            + WE_Bots_PersonalityLabelAt( choice ) + WE_MSG_BOTS_PERSONALITY_SUFFIX;
        transition.Redraw( message );
        return;
    }

    if ( node == "confirmrespawnbots" )
    {
        if ( action == "respawnCancel" )
        {
            transition.Go( "bots", "", 1 );
            return;
        }
        if ( action != "confirm" )
            return;
        int count = WE_Bots_RespawnAll();
        if ( count <= 0 )
        {
            transition.Go( "bots", "", 1, WE_MSG_BOTS_NO_ACTIVE );
            return;
        }
        transition.Go( "bots", "", 1, WE_MSG_BOTS_RESPAWN_PREFIX + count + ".\n" );
        return;
    }

    if ( node == "setting" )
    {
        WE_AdminSettings_Act( params, action, transition );
        return;
    }

    if ( node == "confirmunban" )
    {
        if ( action == "confirmunbanCancel" )
        {
            transition.Go( "bans", "", page );
            return;
        }
        if ( action == "confirm" )
        {
            if ( !WE_BanList_Enabled() )
            {
                transition.Done( WE_MSG_BAN_DISABLED );
                return;
            }
            WE_BanList_Reload();
            int found = -1;
            if ( !WE_AdminUI_FindBanIndex( params, found ) )
            {
                transition.Go( "bans", "", page, WE_MSG_UNBAN_GONE );
                return;
            }
            if ( !WE_BanList_RemoveIndex( found ) )
            {
                transition.Done( WE_MSG_STORAGE_FAILED );
                return;
            }
            transition.Go( "bans", "", page, WE_MSG_UNBAN_DONE );
        }
        return;
    }

    if ( node == "confirmremoveadmin" )
    {
        if ( action == "removeadminCancel" )
        {
            transition.Go( "admins", "", page );
            return;
        }
        if ( action != "confirm" )
            return;
        String steamid = params.getToken( 0 );
        bool isGlobal = params.getToken( 1 ) == "g";
        if ( !WE_ValidSteamId( steamid ) )
        {
            transition.Go( "admins", "", page, WE_MSG_ADMIN_MISSING );
            return;
        }
        if ( steamid == WE_SteamId( client ) )
        {
            transition.Done( WE_MSG_NO_SELF );
            return;
        }
        if ( isGlobal && !WE_Operators_CanManageGlobal( client ) )
        {
            transition.Go( "admins", "", page, WE_MSG_STORAGE_FAILED );
            return;
        }
        WE_Operators_Reload();
        if ( WE_Operators_FindManagedScoped( steamid, isGlobal ) < 0 )
        {
            transition.Go( "admins", "", page, WE_MSG_ADMIN_MISSING );
            return;
        }
        if ( !WE_Operators_RemoveManagedScoped( steamid, isGlobal ) )
        {
            transition.Done( WE_MSG_STORAGE_FAILED );
            return;
        }
        transition.Go( "admins", "", page, WE_MSG_ADMIN_REMOVED );
        return;
    }

    if ( node == "confirmaddadmin" )
    {
        if ( action == "addadminCancel" )
        {
            transition.Go( "addadmin", "", page );
            return;
        }
        if ( action != "confirm" )
            return;
        Client @target = @WE_AdminUI_Target( params );
        if ( @target == null )
        {
            transition.Go( "addadmin", "", 1, "Target disconnected." );
            return;
        }
        String steamid = WE_SteamId( target );
        if ( steamid.len() == 0 )
        {
            transition.Go( "addadmin", "", 1, WE_MSG_ADMIN_NO_STEAM );
            return;
        }
        if ( WE_IsOperator( target ) )
        {
            transition.Go( "admins", "", 1, WE_MSG_ADMIN_EXISTS );
            return;
        }
        bool isGlobal = params.getToken( 3 ) == "g";
        if ( isGlobal && !WE_Operators_CanManageGlobal( client ) )
        {
            transition.Done( WE_MSG_STORAGE_FAILED );
            return;
        }
        int result = WE_Operators_AddManagedScoped( steamid, target.name, target.clanName, isGlobal );
        if ( result == WE_OPERATORS_ADD_FULL )
        {
            transition.Done( WE_MSG_ADMIN_FULL );
            return;
        }
        if ( result == WE_OPERATORS_ADD_FAILED )
        {
            transition.Done( WE_MSG_STORAGE_FAILED );
            return;
        }
        if ( result == WE_OPERATORS_ADD_EXISTS )
        {
            transition.Go( "admins", "", 1, WE_MSG_ADMIN_EXISTS );
            return;
        }
        transition.Go( "admins", "", 1, WE_MSG_ADMIN_GRANTED );
        return;
    }

    if ( node == "confirmkick" || node == "confirmban" )
    {
        if ( action == "playerCancel" )
        {
            transition.Go( "player", params, 1 );
            return;
        }
        if ( action != "confirm" )
            return;
        Client @target = @WE_AdminUI_Target( params );
        if ( @target == null )
        {
            WE_AdminUI_PlayerFallback( transition, "Target disconnected." );
            return;
        }
        if ( @target == @client )
        {
            transition.Done( WE_MSG_NO_SELF );
            return;
        }
        if ( node == "confirmkick" )
        {
            WE_KickClient( target, WE_ADMIN_UI_REASON );
            transition.Done( WE_MSG_KICK_DONE );
            return;
        }
        if ( !WE_BanList_Enabled() )
        {
            transition.Done( WE_MSG_BAN_DISABLED );
            return;
        }
        WE_Cmd_Ban_ApplyClient( client, target, WE_ADMIN_UI_REASON );
        transition.Done();
        return;
    }

    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        WE_AdminUI_PlayerFallback( transition, "Target disconnected." );
        return;
    }

    if ( node == "player" )
    {
        if ( action == "respawn" )
        {
            if ( we_feature_respawn.integer != 1 )
            {
                transition.Done( WE_MSG_RESPAWN_DISABLED );
                return;
            }
            if ( !WE_Respawn_Apply( target ) )
            {
                transition.Done( WE_MSG_RESPAWN_SPECTATOR );
                return;
            }
            WE_Print( target, WE_MSG_RESPAWN_NOTIFY );
            transition.Done( WE_MSG_RESPAWN_DONE );
            return;
        }
        if ( action == "strip" )
        {
            if ( we_feature_weapon.integer != 1 )
            {
                transition.Done( WE_MSG_WEAPON_DISABLED );
                return;
            }
            WE_Weapon_Strip( target );
            transition.Done( WE_MSG_WEAPON_STRIP_DONE );
            return;
        }
        if ( action == "teamMenu" ) { transition.Go( "team", params, 1 ); return; }
        if ( action == "giveMenu" ) { transition.Go( "giveweapon", params, 1 ); return; }
        if ( action == "removeMenu" ) { transition.Go( "removeweapon", params, 1 ); return; }
        if ( action == "awardGiveMenu" )
        {
            if ( we_feature_awards.integer != 1 )
            {
                transition.Done( WE_MSG_AWARDS_DISABLED );
                return;
            }
            transition.Go( "giveaward", params, 1 );
            return;
        }
        if ( action == "awardRemoveMenu" )
        {
            if ( we_feature_awards.integer != 1 )
            {
                transition.Done( WE_MSG_AWARDS_DISABLED );
                return;
            }
            transition.Go( "removeaward", params, 1 );
            return;
        }
        if ( action == "kickMenu" ) { transition.Go( "confirmkick", params, 1 ); return; }
        if ( action == "banMenu" )
        {
            if ( !WE_BanList_Enabled() )
            {
                transition.Done( WE_MSG_BAN_DISABLED );
                return;
            }
            transition.Go( "confirmban", params, 1 );
            return;
        }
        return;
    }

    if ( node == "team" && action.len() > 5 && action.substr( 0, 5 ) == "team " )
    {
        if ( we_feature_changeteam.integer != 1 )
        {
            transition.Done( WE_MSG_CHANGETEAM_DISABLED );
            return;
        }
        int teamId = WE_AdminUI_ParseIntAfter( action, "team ", -1 );
        if ( teamId < 0 )
            return;
        int result = WE_ChangeTeam_Apply( target, teamId );
        if ( result == WE_CHANGETEAM_SAME )
        {
            transition.Done( WE_MSG_CHANGETEAM_SAME );
            return;
        }
        if ( result != WE_CHANGETEAM_OK )
        {
            transition.Done();
            return;
        }
        WE_Print( target, WE_MSG_CHANGETEAM_NOTIFY );
        transition.Done( WE_MSG_CHANGETEAM_DONE );
        return;
    }

    if ( node == "giveweapon" || node == "removeweapon" )
    {
        if ( we_feature_weapon.integer != 1 )
        {
            transition.Done( WE_MSG_WEAPON_DISABLED );
            return;
        }
        int tag = WE_AdminUI_ParseIntAfter( action, "item ", -1 );
        if ( tag < 0 )
            return;
        Item @item = @G_GetItem( tag );
        if ( @item == null || ( item.type & IT_WEAPON ) == 0 )
        {
            transition.Done( WE_MSG_ITEM_NOT_FOUND );
            return;
        }
        if ( node == "giveweapon" )
        {
            WE_Weapon_Give( target, item );
            transition.Done( WE_MSG_WEAPON_GIVE_DONE );
        }
        else
        {
            WE_Weapon_Remove( target, item );
            transition.Done( WE_MSG_WEAPON_REMOVE_DONE );
        }
        return;
    }

    if ( node == "giveaward" || node == "removeaward" )
    {
        if ( we_feature_awards.integer != 1 )
        {
            transition.Done( WE_MSG_AWARDS_DISABLED );
            return;
        }
        int idx = WE_AdminUI_ParseIntAfter( action, "award ", -1 );
        if ( idx < 0 || idx >= weAwardCount )
            return;
        String id = weAwardId[idx];
        if ( node == "giveaward" )
        {
            int result = WE_Awards_AdminGrant( target, id );
            if ( result == WE_AWARD_ADMIN_NO_STEAM )
            {
                transition.Done( WE_MSG_AWARDS_NO_STEAM );
                return;
            }
            if ( result != WE_AWARD_ADMIN_OK )
            {
                transition.Done( WE_MSG_AWARD_UNKNOWN );
                return;
            }
            transition.Done( WE_MSG_AWARD_GIVE_DONE );
            return;
        }
        int result = WE_Awards_AdminRemove( target, id );
        if ( result == WE_AWARD_ADMIN_NO_STEAM )
        {
            transition.Done( WE_MSG_AWARDS_NO_STEAM );
            return;
        }
        if ( result == WE_AWARD_ADMIN_UNKNOWN )
        {
            transition.Done( WE_MSG_AWARD_UNKNOWN );
            return;
        }
        if ( result == WE_AWARD_ADMIN_NONE )
        {
            transition.Done( WE_MSG_AWARD_REMOVE_NONE );
            return;
        }
        if ( result != WE_AWARD_ADMIN_OK )
            return;
        transition.Done( WE_MSG_AWARD_REMOVE_DONE );
    }
}

void WE_AdminUI_Register()
{
    WE_UI_RegisterProvider( WE_ADMIN_UI_PROVIDER, WE_UI_KIND_USER,
        @WE_AdminUI_Build, @WE_AdminUI_Act, @WE_AdminUI_Authorize );
}
