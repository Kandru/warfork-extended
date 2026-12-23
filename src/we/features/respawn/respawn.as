// Respawn action — validates a living target and respawns it. Console syntax
// and the feature toggle belong to admin/commands.as.

bool WE_Respawn_Apply( Client @target )
{
    if ( we_feature_respawn.integer != 1 )
        return false;
    if ( @target == null )
        return false;
    Entity @ent = @target.getEnt();
    if ( @ent == null || ent.team == TEAM_SPECTATOR )
        return false;
    target.respawn( false );
    return true;
}
