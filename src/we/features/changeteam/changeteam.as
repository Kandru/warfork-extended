// Change-team action — resolves joinable teams and moves a client. Console
// syntax and permissions live in admin; callers receive a typed result code.

bool WE_ChangeTeam_IsJoinable( int teamId )
{
    return WE_Console_TeamIsJoinable( teamId );
}

void WE_ChangeTeam_PrintUsage( Client @client )
{
    WE_Reply reply;
    reply.AddLine( WE_T( WE_I18N_CHANGETEAM_USAGE ) );
    WE_Reply_AddPlayers( reply, true, true );
    WE_Reply_AddTeams( reply );
    reply.Send( client );
}

bool WE_ChangeTeam_TextMatches( Team @team, const String &in query )
{
    if ( @team == null )
        return false;
    if ( WE_ContainsIgnoreCase( WE_StripColors( team.name ), query ) )
        return true;
    if ( WE_ContainsIgnoreCase( team.defaultName, query ) )
        return true;
    return false;
}

bool WE_ChangeTeam_TextEquals( Team @team, const String &in query )
{
    if ( @team == null )
        return false;
    if ( WE_EqualsIgnoreCase( WE_StripColors( team.name ), query ) )
        return true;
    if ( WE_EqualsIgnoreCase( team.defaultName, query ) )
        return true;
    return false;
}

// Resolve team by id or unique name / defaultName fragment (e.g. "spec").
// Returns -1 on failure (messages already printed).
int WE_ChangeTeam_TeamFromQuery( Client @client, const String &in query )
{
    if ( query.len() == 0 )
        return -1;

    if ( query.isNumerical() )
    {
        int id = query.toInt();
        if ( WE_ChangeTeam_IsJoinable( id ) && @G_GetTeam( id ) != null )
            return id;
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_CHANGETEAM_INVALID ) );
        WE_Reply_AddTeams( reply );
        reply.Send( client );
        return -1;
    }

    int matchCount = 0;
    int exactCount = 0;
    int foundId = -1;
    int exactId = -1;

    for ( int t = TEAM_SPECTATOR; t < GS_MAX_TEAMS; t++ )
    {
        if ( !WE_ChangeTeam_IsJoinable( t ) )
            continue;
        Team @team = @G_GetTeam( t );
        if ( @team == null )
            continue;
        if ( !WE_ChangeTeam_TextMatches( team, query ) )
            continue;

        matchCount++;
        foundId = t;
        if ( WE_ChangeTeam_TextEquals( team, query ) )
        {
            exactCount++;
            exactId = t;
        }
    }

    int kind = WE_UniqueMatchKind( matchCount, exactCount );
    if ( kind == WE_MATCH_UNIQUE )
        return foundId;
    if ( kind == WE_MATCH_EXACT )
        return exactId;

    if ( kind == WE_MATCH_AMBIGUOUS )
    {
        WE_Reply reply;
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_TEAM_AMBIGUOUS ) );
        WE_Reply_AddTeams( reply );
        reply.Send( client );
        return -1;
    }

    WE_Reply reply;
    reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_TEAM_NOT_FOUND ) );
    WE_Reply_AddTeams( reply );
    reply.Send( client );
    return -1;
}

const int WE_CHANGETEAM_OK = 0;
const int WE_CHANGETEAM_SAME = 1;
const int WE_CHANGETEAM_FAILED = -1;

int WE_ChangeTeam_Apply( Client @target, int teamId )
{
    if ( we_feature_changeteam.integer != 1 )
        return WE_CHANGETEAM_FAILED;
    if ( @target == null )
        return WE_CHANGETEAM_FAILED;

    Entity @ent = @target.getEnt();
    if ( @ent == null )
        return WE_CHANGETEAM_FAILED;
    if ( target.team == teamId && ent.team == teamId )
        return WE_CHANGETEAM_SAME;

    // Client.team is a raw field write; G_Teams_SetTeam ghosts then queues spawn.
    target.team = teamId;
    target.respawn( true );
    @ent = @target.getEnt();
    if ( @ent != null )
        ent.spawnqueueAdd();
    return WE_CHANGETEAM_OK;
}
