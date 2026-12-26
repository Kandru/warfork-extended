// Operator menu provider. Every screen is generated from current server state;
// every action revalidates operator privilege and target identity before
// calling the same domain APIs used by the console commands.

const String WE_ADMIN_UI_PROVIDER = "admin";
const int WE_ADMIN_UI_PAGE_SIZE = 7;
const int WE_ADMIN_UI_ADMIN_PAGE_SIZE = 6;
const int WE_ADMIN_UI_BOT_PAGE_SIZE = 7;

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
    reason = WE_Theme_Color( "error" ) + WE_T( WE_I18N_ADMIN_REQUIRED );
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
        screen.AddRow( WE_T( WE_I18N_UI_PREV_PAGE ), "prev" );
    if ( page < pages )
        screen.AddRow( WE_T( WE_I18N_UI_NEXT_PAGE ), "next" );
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
    screen.title = WE_UI_PageTitle( title, total, page, pages );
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
    screen.title = WE_T( WE_I18N_ADMIN_TITLE );
    screen.AddRow( WE_T( WE_I18N_ADMIN_PLAYERS ), "players" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_BOTS ), "bots" );
    if ( WE_BanList_Enabled() )
        screen.AddRow( WE_T( WE_I18N_ADMIN_BANNED_PLAYERS ), "bans" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_ADMINS ), "admins" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_SETTINGS ), "settings" );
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
        WE_T( WE_I18N_ADMIN_PLAYERS ), screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        Client @other = @listed[i];
        String label = "#" + ( i + 1 ) + " " + WE_ClientDisplayName( other );
        screen.AddRow( label, "pick " + WE_AdminUI_TargetParams( other, page ) );
    }
    WE_AdminUI_AddPagerFor( screen, int( listed.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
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
        WE_T( WE_I18N_ADMIN_BANS ), screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        int index = active[i];
        String steamid = weBanListSteamId[index];
        screen.AddRow( WE_AdminUI_BanLabel( index ), "unban " + steamid );
    }
    WE_AdminUI_AddPagerFor( screen, total, page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildAdmins( WE_UI_Screen @screen )
{
    screen.title = WE_T( WE_I18N_ADMIN_ADMINS );
    screen.AddRow( WE_T( WE_I18N_ADMIN_OWNER ), "owners" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_MANAGE_ADMINS ), "manageadmins" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

void WE_AdminUI_CollectOwners( String[]@ ids, String[]@ labels )
{
    ids.resize( 0 );
    labels.resize( 0 );

    String[] ownerIds;
    WE_Operators_GetOwnerSteamIds( ownerIds );
    for ( uint i = 0; i < ownerIds.length(); i++ )
    {
        String id = ownerIds[i];
        ids.insertLast( id );
        labels.insertLast( WE_T( WE_I18N_ADMIN_OWNER_TAG ) + WE_AdminUI_ResolveSteamDisplay( id, "", "" ) );
    }

    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, true ) || !other.isOperator )
            continue;
        String id = WE_SteamId( other );
        if ( id.len() == 0 || WE_AdminUI_ListContains( ids, id ) )
            continue;
        if ( WE_Operators_IsManaged( id ) )
            continue;
        ids.insertLast( id );
        labels.insertLast( WE_T( WE_I18N_ADMIN_OWNER_TAG ) + WE_ClientDisplayName( other ) );
    }
}

bool WE_AdminUI_BuildOwners( int page, WE_UI_Screen @screen )
{
    WE_Operators_Reload();

    String[] ownerIds;
    String[] ownerLabels;
    WE_AdminUI_CollectOwners( ownerIds, ownerLabels );

    int start;
    int end;
    page = WE_AdminUI_BeginPage( int( ownerIds.length() ), page, WE_ADMIN_UI_PAGE_SIZE,
        WE_T( WE_I18N_ADMIN_OWNER ), screen, start, end );
    for ( int i = start; i < end; i++ )
        screen.AddRow( ownerLabels[i], "ownerRefresh" );
    WE_AdminUI_AddPagerFor( screen, int( ownerIds.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildManageAdmins( int page, WE_UI_Screen @screen )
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
        String source = isGlobal ? WE_T( WE_I18N_ADMIN_SCOPE_GLOBAL )
            : WE_T( WE_I18N_ADMIN_SCOPE_LOCAL );
        ids.insertLast( id );
        labels.insertLast( source + display );
        codes.insertLast( isGlobal ? "g" : "l" );
    }

    String[] ownerIds;
    String[] ownerLabels;
    WE_AdminUI_CollectOwners( ownerIds, ownerLabels );
    for ( uint i = 0; i < ownerIds.length(); i++ )
    {
        String id = ownerIds[i];
        if ( WE_AdminUI_ListContains( ids, id ) )
            continue;
        ids.insertLast( id );
        labels.insertLast( ownerLabels[i] );
        codes.insertLast( "o" );
    }

    int total = int( ids.length() );
    int start;
    int end;
    page = WE_AdminUI_BeginPage( total, page, WE_ADMIN_UI_ADMIN_PAGE_SIZE,
        WE_T( WE_I18N_ADMIN_MANAGE_ADMINS ), screen, start, end );
    screen.AddRow( WE_T( WE_I18N_ADMIN_ADD_ADMIN ), "addadminMenu " + page );
    for ( int i = start; i < end; i++ )
        screen.AddRow( labels[i], "admin " + codes[i] + " " + ids[i] );

    WE_AdminUI_AddPagerFor( screen, total, page, WE_ADMIN_UI_ADMIN_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildAddAdmin( int page, WE_UI_Screen @screen )
{
    array<Client@> eligible;
    for ( int i = 0; i < maxClients; i++ )
    {
        Client @other = @G_GetClient( i );
        if ( !WE_ClientListed( other, true ) )
            continue;
        eligible.insertLast( @other );
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( int( eligible.length() ), page, WE_ADMIN_UI_PAGE_SIZE,
        WE_T( WE_I18N_ADMIN_ADD_ADMIN ), screen, start, end );
    for ( int i = start; i < end; i++ )
    {
        Client @other = @eligible[i];
        String label = "#" + ( i + 1 ) + " " + WE_ClientDisplayName( other );
        screen.AddRow( label, "addadmin " + WE_AdminUI_TargetKey( other ) );
    }
    WE_AdminUI_AddPagerFor( screen, int( eligible.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildAddScope( Client @client, const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
        return true;
    }
    screen.title = WE_T( WE_I18N_ADMIN_ADD_ADMIN_TITLE, WE_ClientDisplayName( target ) );
    screen.AddRow( WE_T( WE_I18N_ADMIN_LOCAL_ADMIN ), "addscope l" );
    if ( WE_Operators_CanManageGlobal( client ) )
        screen.AddRow( WE_T( WE_I18N_ADMIN_GLOBAL_ADMIN ), "addscope g" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildPlayer( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
        return true;
    }
    screen.title = WE_ClientDisplayName( target );
    screen.AddRow( WE_T( WE_I18N_ADMIN_RESPAWN ), "respawn" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_STRIP ), "strip" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CHANGE_TEAM ), "teamMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_GIVE_WEAPON ), "giveMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_REMOVE_WEAPON ), "removeMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_GIVE_AWARD ), "awardGiveMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_REMOVE_AWARD ), "awardRemoveMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_KICK ), "kickMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_BAN ), "banMenu" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildTeams( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
        return true;
    }
    screen.title = WE_T( WE_I18N_ADMIN_TEAM_FOR, WE_ClientDisplayName( target ) );
    for ( int t = TEAM_SPECTATOR; t < GS_MAX_TEAMS; t++ )
    {
        if ( !WE_ChangeTeam_IsJoinable( t ) )
            continue;
        Team @team = @G_GetTeam( t );
        if ( @team == null )
            continue;
        screen.AddRow( WE_StripColors( team.name ), "team " + t );
    }
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildWeapons( const String &in params, int page, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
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
        WE_T( WE_I18N_ADMIN_WEAPON ), screen, start, end );
    for ( int i = start; i < end; i++ )
        screen.AddRow( labels[i], "item " + tags[i] );
    WE_AdminUI_AddPagerFor( screen, int( tags.length() ), page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildAwards( const String &in params, int page, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
        return true;
    }

    int start;
    int end;
    page = WE_AdminUI_BeginPage( weAwardCount, page, WE_ADMIN_UI_PAGE_SIZE,
        WE_T( WE_I18N_ADMIN_AWARD ), screen, start, end );
    for ( int i = start; i < end; i++ )
        screen.AddRow( weAwardTitle[i] + " (" + weAwardId[i] + ")", "award " + i );
    WE_AdminUI_AddPagerFor( screen, weAwardCount, page, WE_ADMIN_UI_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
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
            screen.title = WE_T( WE_I18N_ADMIN_UNBAN_TITLE, WE_AdminUI_BanDisplay( index ) );
            screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_UNBAN ), "confirm" );
        }
        else
        {
            screen.title = WE_T( WE_I18N_ADMIN_BAN_UNAVAILABLE );
        }
        screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "confirmunbanCancel" );
        return true;
    }

    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_UI_BACK ), "playerCancel" );
        return true;
    }
    if ( node == "confirmban" )
    {
        screen.title = WE_T( WE_I18N_ADMIN_BAN_TITLE, WE_ClientDisplayName( target ) );
        screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_BAN ), "confirm" );
    }
    else
    {
        screen.title = WE_T( WE_I18N_ADMIN_KICK_TITLE, WE_ClientDisplayName( target ) );
        screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_KICK ), "confirm" );
    }
    screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "playerCancel" );
    return true;
}

bool WE_AdminUI_BuildConfirmAddAdmin( const String &in params, WE_UI_Screen @screen )
{
    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        screen.title = WE_T( WE_I18N_ADMIN_PLAYER_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "addadminCancel" );
        return true;
    }
    bool isGlobal = params.getToken( 3 ) == "g";
    String scope = isGlobal ? WE_T( WE_I18N_ADMIN_GLOBAL ) : WE_T( WE_I18N_ADMIN_LOCAL );
    screen.title = WE_T( WE_I18N_ADMIN_ADD_ADMIN_CONFIRM, scope,
        WE_ClientDisplayName( target ) );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_ADD ), "confirm" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "addadminCancel" );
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
        screen.title = WE_T( WE_I18N_ADMIN_ADMIN_UNAVAILABLE );
        screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "removeadminCancel" );
        return true;
    }
    String display = WE_AdminUI_ResolveSteamDisplay( steamid,
        weOperatorsManagedNames[index], weOperatorsManagedClans[index] );
    String scope = isGlobal ? WE_T( WE_I18N_ADMIN_GLOBAL ) : WE_T( WE_I18N_ADMIN_LOCAL );
    screen.title = WE_T( WE_I18N_ADMIN_REMOVE_ADMIN_CONFIRM, scope, display );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_REMOVE ), "confirm" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "removeadminCancel" );
    return true;
}

bool WE_AdminUI_BuildAdminInfo( const String &in params, WE_UI_Screen @screen )
{
    screen.title = WE_T( WE_I18N_ADMIN_OWNER_TITLE,
        WE_AdminUI_ResolveSteamDisplay( params, "", "" ) );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildBots( WE_UI_Screen @screen )
{
    int active = WE_Bots_ActiveCount();
    int requested = WE_Bots_RequestedCount();
    if ( WE_Bots_GametypeControlled() )
        screen.title = WE_T( WE_I18N_ADMIN_BOTS_TITLE_CONTROLLED, "" + active );
    else
        screen.title = WE_T( WE_I18N_ADMIN_BOTS_TITLE, "" + active, "" + requested );

    screen.AddRow( WE_T( WE_I18N_ADMIN_ADD_BOT ), "addbot" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_REMOVE_BOT ), "removebot" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_RESPAWN_BOTS ), "respawnMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_DIFFICULTY,
        WE_Bots_SkillLabel( WE_Bots_Skill() ) ), "skillMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_PERSONALITY,
        WE_Bots_PersonalityLabel() ), "personalityMenu" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_DUMMY,
        WE_Bots_Dummy() ? WE_T( WE_I18N_ADMIN_ON ) : WE_T( WE_I18N_ADMIN_OFF ) ),
        "toggleDummy" );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildBotSkill( WE_UI_Screen @screen )
{
    screen.title = WE_Bots_SkillPending() ? WE_T( WE_I18N_ADMIN_BOT_DIFFICULTY_NEXT ) : WE_T( WE_I18N_ADMIN_BOT_DIFFICULTY );
    int current = WE_Bots_Skill();
    for ( int skill = 0; skill < WE_BOTS_SKILL_COUNT; skill++ )
    {
        String label = WE_Bots_SkillLabel( skill );
        if ( skill == current )
            label += WE_T( WE_I18N_ADMIN_CURRENT );
        screen.AddRow( label, "botskill " + skill );
    }
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildBotPersonality( int page, WE_UI_Screen @screen )
{
    int start;
    int end;
    page = WE_AdminUI_BeginPage( WE_BOTS_PERSONALITY_CHOICES, page, WE_ADMIN_UI_BOT_PAGE_SIZE,
        WE_T( WE_I18N_ADMIN_BOT_PERSONALITY ), screen, start, end );
    int current = WE_Bots_PersonalityChoice();
    for ( int i = start; i < end; i++ )
    {
        String label = WE_Bots_PersonalityLabelAt( i );
        if ( i == current )
            label += WE_T( WE_I18N_ADMIN_CURRENT );
        screen.AddRow( label, "botpersonality " + i );
    }
    WE_AdminUI_AddPagerFor( screen, WE_BOTS_PERSONALITY_CHOICES, page, WE_ADMIN_UI_BOT_PAGE_SIZE );
    screen.AddRow( WE_T( WE_I18N_UI_BACK ), "back" );
    return true;
}

bool WE_AdminUI_BuildConfirmRespawnBots( WE_UI_Screen @screen )
{
    int active = WE_Bots_ActiveCount();
    if ( active <= 0 )
    {
        screen.title = WE_T( WE_I18N_ADMIN_NO_BOTS_RESPAWN );
        screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "respawnCancel" );
        return true;
    }
    screen.title = WE_T( WE_I18N_ADMIN_RESPAWN_BOTS_TITLE, "" + active );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CONFIRM_RESPAWN ), "confirm" );
    screen.AddRow( WE_T( WE_I18N_ADMIN_CANCEL ), "respawnCancel" );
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
        return WE_AdminUI_BuildAdmins( screen );
    if ( node == "owners" )
        return WE_AdminUI_BuildOwners( page, screen );
    if ( node == "manageadmins" )
        return WE_AdminUI_BuildManageAdmins( page, screen );
    if ( node == "addadmin" )
        return WE_AdminUI_BuildAddAdmin( page, screen );
    if ( node == "addscope" )
        return WE_AdminUI_BuildAddScope( client, params, screen );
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

int WE_AdminUI_PageToken( const String &in params, int index, int fallback )
{
    String tok = params.getToken( index );
    if ( tok.len() > 0 && tok.isNumerical() )
    {
        int page = tok.toInt();
        if ( page >= 1 )
            return page;
    }
    return fallback;
}

void WE_AdminUI_PlayerFallback( WE_UI_Transition @transition, const String &in params,
    const String &in message )
{
    transition.Go( "players", "", WE_AdminUI_PageToken( params, 3, 1 ), message );
}

void WE_AdminUI_HandleBack( const String &in node, const String &in params, int page,
    WE_UI_Transition @transition )
{
    if ( node == "player" )
    {
        transition.Go( "players", "", WE_AdminUI_PageToken( params, 3, 1 ) );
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
    if ( node == "owners" || node == "manageadmins" )
    {
        transition.Go( "admins", "", 1 );
        return;
    }
    if ( node == "addadmin" )
    {
        transition.Go( "manageadmins", "", WE_AdminUI_PageToken( params, 0, 1 ) );
        return;
    }
    if ( node == "addscope" )
    {
        transition.Go( "addadmin", "" + WE_AdminUI_PageToken( params, 3, 1 ), page );
        return;
    }
    if ( node == "admininfo" )
    {
        transition.Go( "manageadmins", "", page );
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
    if ( action == "owners" )
    {
        transition.Go( "owners", "", 1 );
        return;
    }
    if ( action == "manageadmins" )
    {
        transition.Go( "manageadmins", "", 1 );
        return;
    }
    if ( node == "owners" && action == "ownerRefresh" )
    {
        transition.Redraw();
        return;
    }
    if ( action == "settings" )
    {
        transition.Go( "settings", "", 1 );
        return;
    }
    if ( action.len() > 13 && action.substr( 0, 13 ) == "addadminMenu " )
    {
        int origin = WE_AdminUI_ParseIntAfter( action, "addadminMenu ", 1 );
        if ( origin < 1 )
            origin = 1;
        transition.Go( "addadmin", "" + origin, 1 );
        return;
    }
    if ( node == "addscope" && action.len() > 9 && action.substr( 0, 9 ) == "addscope " )
    {
        String scope = action.substr( 9 );
        if ( scope != "l" && scope != "g" )
            return;
        if ( scope == "g" && !WE_Operators_CanManageGlobal( client ) )
            return;
        int originPage = WE_AdminUI_PageToken( params, 3, 1 );
        Client @scopeTarget = @WE_AdminUI_Target( params );
        if ( @scopeTarget == null )
        {
            transition.Go( "addadmin", "" + originPage, page, WE_T( WE_I18N_ADMIN_TARGET_DISCONNECTED ) );
            return;
        }
        transition.Go( "confirmaddadmin",
            WE_AdminUI_TargetKey( scopeTarget ) + " " + scope + " " + originPage, page );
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
    if ( node == "addadmin" && action.len() > 9 && action.substr( 0, 9 ) == "addadmin " )
    {
        String targetKey = action.substr( 9 );
        if ( targetKey.len() == 0 )
            return;
        int originPage = WE_AdminUI_PageToken( params, 0, 1 );
        transition.Go( "addscope", targetKey + " " + originPage, page );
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
        if ( code == "o" )
        {
            transition.Go( "admininfo", steamid, page );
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
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BOTS_FIXED ) );
            else if ( result == WE_BOTS_FULL )
                transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_BOTS_FULL ) );
            else
                transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_BOTS_ADDED ) );
            return;
        }
        if ( action == "removebot" )
        {
            int result = WE_Bots_RemoveOne();
            if ( result == WE_BOTS_FIXED )
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BOTS_FIXED ) );
            else if ( result == WE_BOTS_NONE )
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BOTS_NONE ) );
            else
                transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_BOTS_REMOVED ) );
            return;
        }
        if ( action == "respawnMenu" )
        {
            if ( WE_Bots_ActiveCount() <= 0 )
            {
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BOTS_NO_ACTIVE ) );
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
            transition.Redraw( enabled ? WE_Theme_Color( "success" ) + WE_T( WE_I18N_BOTS_DUMMY_ON ) : WE_Theme_Color( "success" ) + WE_T( WE_I18N_BOTS_DUMMY_OFF ) );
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
        String message = WE_T( WE_I18N_BOTS_SKILL,
            WE_Theme_Color( "success" ) + WE_Bots_SkillLabel( skill )
            + WE_Theme_Color( "warn" ) );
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
        String message = WE_T( WE_I18N_BOTS_PERSONALITY,
            WE_Theme_Color( "success" ) + WE_Bots_PersonalityLabelAt( choice )
            + WE_Theme_Color( "warn" ) );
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
            transition.Go( "bots", "", 1, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BOTS_NO_ACTIVE ) );
            return;
        }
        transition.Go( "bots", "", 1, WE_Theme_Color( "success" ) + WE_T( WE_I18N_BOTS_RESPAWN, "" + count ) );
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
                transition.Go( "bans", "", page, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BAN_DISABLED ) );
                return;
            }
            WE_BanList_Reload();
            int found = -1;
            if ( !WE_AdminUI_FindBanIndex( params, found ) )
            {
                transition.Go( "bans", "", page, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_UNBAN_GONE ) );
                return;
            }
            if ( !WE_BanList_RemoveIndex( found ) )
            {
                transition.Go( "bans", "", page, WE_Theme_Color( "error" ) + WE_T( WE_I18N_STORAGE_FAILED ) );
                return;
            }
            transition.Go( "bans", "", page, WE_Theme_Color( "success" ) + WE_T( WE_I18N_UNBAN_DONE ) );
        }
        return;
    }

    if ( node == "confirmremoveadmin" )
    {
        if ( action == "removeadminCancel" )
        {
            transition.Go( "manageadmins", "", page );
            return;
        }
        if ( action != "confirm" )
            return;
        String steamid = params.getToken( 0 );
        bool isGlobal = params.getToken( 1 ) == "g";
        if ( !WE_ValidSteamId( steamid ) )
        {
            transition.Go( "manageadmins", "", page, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_ADMIN_MISSING ) );
            return;
        }
        if ( steamid == WE_SteamId( client ) )
        {
            transition.Go( "manageadmins", "", page, WE_Theme_Color( "error" ) + WE_T( WE_I18N_NO_SELF ) );
            return;
        }
        if ( isGlobal && !WE_Operators_CanManageGlobal( client ) )
        {
            transition.Go( "manageadmins", "", page, WE_Theme_Color( "error" ) + WE_T( WE_I18N_STORAGE_FAILED ) );
            return;
        }
        WE_Operators_Reload();
        if ( WE_Operators_FindManagedScoped( steamid, isGlobal ) < 0 )
        {
            transition.Go( "manageadmins", "", page, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_ADMIN_MISSING ) );
            return;
        }
        if ( !WE_Operators_RemoveManagedScoped( steamid, isGlobal ) )
        {
            transition.Go( "manageadmins", "", page, WE_Theme_Color( "error" ) + WE_T( WE_I18N_STORAGE_FAILED ) );
            return;
        }
        transition.Go( "manageadmins", "", page, WE_Theme_Color( "success" ) + WE_T( WE_I18N_ADMIN_REMOVED ) );
        return;
    }

    if ( node == "confirmaddadmin" )
    {
        int originPage = WE_AdminUI_PageToken( params, 4, 1 );
        if ( action == "addadminCancel" )
        {
            transition.Go( "addadmin", "" + originPage, page );
            return;
        }
        if ( action != "confirm" )
            return;
        Client @target = @WE_AdminUI_Target( params );
        if ( @target == null )
        {
            transition.Go( "addadmin", "" + originPage, page, WE_T( WE_I18N_ADMIN_TARGET_DISCONNECTED ) );
            return;
        }
        String steamid = WE_SteamId( target );
        if ( steamid.len() == 0 )
        {
            transition.Go( "addadmin", "" + originPage, page, WE_Theme_Color( "error" ) + WE_T( WE_I18N_ADMIN_NO_STEAM ) );
            return;
        }
        if ( WE_IsOperator( target ) )
        {
            transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_ADMIN_EXISTS ) );
            return;
        }
        bool isGlobal = params.getToken( 3 ) == "g";
        if ( isGlobal && !WE_Operators_CanManageGlobal( client ) )
        {
            transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "error" ) + WE_T( WE_I18N_STORAGE_FAILED ) );
            return;
        }
        int result = WE_Operators_AddManagedScoped( steamid, target.name, target.clanName, isGlobal );
        if ( result == WE_OPERATORS_ADD_FULL )
        {
            transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "error" ) + WE_T( WE_I18N_ADMIN_FULL ) );
            return;
        }
        if ( result == WE_OPERATORS_ADD_FAILED )
        {
            transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "error" ) + WE_T( WE_I18N_STORAGE_FAILED ) );
            return;
        }
        if ( result == WE_OPERATORS_ADD_EXISTS )
        {
            transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_ADMIN_EXISTS ) );
            return;
        }
        transition.Go( "manageadmins", "", originPage, WE_Theme_Color( "success" ) + WE_T( WE_I18N_ADMIN_GRANTED ) );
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
            WE_AdminUI_PlayerFallback( transition, params, WE_T( WE_I18N_ADMIN_TARGET_DISCONNECTED ) );
            return;
        }
        if ( @target == @client )
        {
            transition.Go( "player", params, 1, WE_Theme_Color( "error" ) + WE_T( WE_I18N_NO_SELF ) );
            return;
        }
        if ( node == "confirmkick" )
        {
            WE_KickClient( target, WE_T( WE_I18N_ADMIN_REASON ) );
            transition.Go( "player", params, 1, WE_Theme_Color( "success" ) + WE_T( WE_I18N_KICK_DONE ) );
            return;
        }
        if ( !WE_BanList_Enabled() )
        {
            transition.Go( "player", params, 1, WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BAN_DISABLED ) );
            return;
        }
        WE_Cmd_Ban_ApplyClient( client, target, WE_T( WE_I18N_ADMIN_REASON ) );
        transition.Go( "player", params, 1 );
        return;
    }

    Client @target = @WE_AdminUI_Target( params );
    if ( @target == null )
    {
        WE_AdminUI_PlayerFallback( transition, params, WE_T( WE_I18N_ADMIN_TARGET_DISCONNECTED ) );
        return;
    }

    if ( node == "player" )
    {
        if ( action == "respawn" )
        {
            if ( we_feature_respawn.integer != 1 )
            {
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_RESPAWN_DISABLED ) );
                return;
            }
            if ( !WE_Respawn_Apply( target ) )
            {
                transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_RESPAWN_SPECTATOR ) );
                return;
            }
            WE_LocalizedText notify( WE_I18N_RESPAWN_NOTIFY );
            WE_Localized_Print( target, WE_Theme_Color( "warn" ), notify, "\n" );
            transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_RESPAWN_DONE ) );
            return;
        }
        if ( action == "strip" )
        {
            if ( we_feature_weapon.integer != 1 )
            {
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_WEAPON_DISABLED ) );
                return;
            }
            WE_Weapon_Strip( target );
            transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_WEAPON_STRIP_DONE ) );
            return;
        }
        if ( action == "teamMenu" ) { transition.Go( "team", params, 1 ); return; }
        if ( action == "giveMenu" ) { transition.Go( "giveweapon", params, 1 ); return; }
        if ( action == "removeMenu" ) { transition.Go( "removeweapon", params, 1 ); return; }
        if ( action == "awardGiveMenu" )
        {
            if ( we_feature_awards.integer != 1 )
            {
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARDS_DISABLED ) );
                return;
            }
            transition.Go( "giveaward", params, 1 );
            return;
        }
        if ( action == "awardRemoveMenu" )
        {
            if ( we_feature_awards.integer != 1 )
            {
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARDS_DISABLED ) );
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
                transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_BAN_DISABLED ) );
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
            transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_CHANGETEAM_DISABLED ) );
            return;
        }
        int teamId = WE_AdminUI_ParseIntAfter( action, "team ", -1 );
        if ( teamId < 0 )
            return;
        int result = WE_ChangeTeam_Apply( target, teamId );
        if ( result == WE_CHANGETEAM_SAME )
        {
            transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_CHANGETEAM_SAME ) );
            return;
        }
        if ( result != WE_CHANGETEAM_OK )
        {
            transition.Redraw();
            return;
        }
        WE_LocalizedText notify( WE_I18N_CHANGETEAM_NOTIFY );
        WE_Localized_Print( target, WE_Theme_Color( "warn" ), notify, "\n" );
        transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_CHANGETEAM_DONE ) );
        return;
    }

    if ( node == "giveweapon" || node == "removeweapon" )
    {
        if ( we_feature_weapon.integer != 1 )
        {
            transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_WEAPON_DISABLED ) );
            return;
        }
        int tag = WE_AdminUI_ParseIntAfter( action, "item ", -1 );
        if ( tag < 0 )
            return;
        Item @item = @G_GetItem( tag );
        if ( @item == null || ( item.type & IT_WEAPON ) == 0 )
        {
            transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_ITEM_NOT_FOUND ) );
            return;
        }
        if ( node == "giveweapon" )
        {
            WE_Weapon_Give( target, item );
            transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_WEAPON_GIVE_DONE ) );
        }
        else
        {
            WE_Weapon_Remove( target, item );
            transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_WEAPON_REMOVE_DONE ) );
        }
        return;
    }

    if ( node == "giveaward" || node == "removeaward" )
    {
        if ( we_feature_awards.integer != 1 )
        {
            transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARDS_DISABLED ) );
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
                transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_AWARDS_NO_STEAM ) );
                return;
            }
            if ( result != WE_AWARD_ADMIN_OK )
            {
                transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_AWARD_UNKNOWN ) );
                return;
            }
            transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_AWARD_GIVE_DONE ) );
            return;
        }
        int result = WE_Awards_AdminRemove( target, id );
        if ( result == WE_AWARD_ADMIN_NO_STEAM )
        {
            transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_AWARDS_NO_STEAM ) );
            return;
        }
        if ( result == WE_AWARD_ADMIN_UNKNOWN )
        {
            transition.Redraw( WE_Theme_Color( "error" ) + WE_T( WE_I18N_AWARD_UNKNOWN ) );
            return;
        }
        if ( result == WE_AWARD_ADMIN_NONE )
        {
            transition.Redraw( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARD_REMOVE_NONE ) );
            return;
        }
        if ( result != WE_AWARD_ADMIN_OK )
            return;
        transition.Redraw( WE_Theme_Color( "success" ) + WE_T( WE_I18N_AWARD_REMOVE_DONE ) );
    }
}

void WE_AdminUI_Register()
{
    WE_UI_RegisterProvider( WE_ADMIN_UI_PROVIDER, WE_UI_KIND_USER,
        @WE_AdminUI_Build, @WE_AdminUI_Act, @WE_AdminUI_Authorize );
}
