void WE_Test_LoadAwardsText( const String &in text )
{
    WE_Fake_FSSeed( WE_AwardsPath(), text );
    WE_Awards_Load();
}

void test_award_duration_and_limit_parsing()
{
    WE_Test_EqualInt( "duration ms", WE_Awards_ParseDuration( "500ms" ), 500 );
    WE_Test_EqualInt( "duration seconds", WE_Awards_ParseDuration( "2s" ), 2000 );
    WE_Test_EqualInt( "duration uppercase", WE_Awards_ParseDuration( "2S" ), 2000 );
    WE_Test_EqualInt( "duration minutes", WE_Awards_ParseDuration( "1m" ), 60000 );
    WE_Test_EqualInt( "duration zero rejected", WE_Awards_ParseDuration( "0s" ), -1 );
    WE_Test_EqualInt( "duration unit required", WE_Awards_ParseDuration( "10" ), -1 );
    WE_Test_EqualInt( "duration unknown unit", WE_Awards_ParseDuration( "2h" ), -1 );
    WE_Test_EqualInt( "duration overflow", WE_Awards_ParseDuration( "999999999s" ), -1 );
    WE_Test_EqualInt( "duration text rejected", WE_Awards_ParseDuration( "xs" ), -1 );

    WE_Test_EqualInt( "once limit", WE_Awards_LimitFromName( "ONCE" ), WE_AWARD_LIMIT_ONCE );
    WE_Test_EqualInt( "always limit", WE_Awards_LimitFromName( "always" ), WE_AWARD_LIMIT_ALWAYS );
    WE_Test_EqualInt( "unknown limit", WE_Awards_LimitFromName( "every" ), -1 );
    WE_Test_EqualString( "limit name", WE_Awards_LimitName( WE_AWARD_LIMIT_MONTH ), "month" );
    WE_Test_EqualString( "unknown limit name", WE_Awards_LimitName( 99 ), "?" );
    WE_Test_Assert( "once has no claim", !WE_Awards_LimitUsesClaim( WE_AWARD_LIMIT_ONCE ) );
    WE_Test_Assert( "always has no claim", !WE_Awards_LimitUsesClaim( WE_AWARD_LIMIT_ALWAYS ) );
    WE_Test_Assert( "day has claim", WE_Awards_LimitUsesClaim( WE_AWARD_LIMIT_DAY ) );
}

void test_award_catalog_parses_rules_and_aggregates()
{
    WE_Test_LoadAwardsText(
        "combo|1|hour|Combo|Desc|tick where (ping>=100 or ping<=5) and not spectating=true for 60s; kill where weapon=rocketlauncher and victim_airborne=true and distance>=800\n"
        "agg|1|day|Agg|Desc|kill count>=2 within 2s; damage_dealt sum(damage)>=500 within round where weapon=rocketlauncher; shots sum(amount)>=100 within session where ammo=rockets\n"
    );
    WE_Test_EqualInt( "two awards", weAwardCount, 2 );
    WE_Test_EqualInt( "five rules", weAwardRuleCount, 5 );
    WE_Test_EqualInt( "no catalog errors", weAwardLoadErrorCount, 0 );
    WE_Test_EqualInt( "combo first rule", weAwardRuleAward[0], 0 );
    WE_Test_EqualInt( "combo second rule", weAwardRuleAward[1], 0 );
    WE_Test_EqualInt( "combo hold", weAwardRuleHoldMs[0], 60000 );
    WE_Test_EqualInt( "tick bucket", weAwardRuleBucketCount[WE_AWARD_TRIGGER_TICK], 1 );
    WE_Test_EqualInt( "kill bucket", weAwardRuleBucketCount[WE_AWARD_TRIGGER_KILL], 2 );
    WE_Test_EqualInt( "sum aggregate", weAwardRuleAggType[3], WE_AWARD_AGG_SUM );
    WE_Test_EqualInt( "sum fact", weAwardRuleAggSumFact[3], WE_AWARD_FACT_DAMAGE );
    WE_Test_EqualInt( "sum threshold", weAwardRuleAggThreshold[3], 500 );
    WE_Test_EqualInt( "sum round scope", weAwardRuleAggScope[3], WE_AWARD_SCOPE_ROUND );
    WE_Test_EqualInt( "count aggregate", weAwardRuleAggType[2], WE_AWARD_AGG_COUNT );
    WE_Test_EqualInt( "count duration scope", weAwardRuleAggScope[2], WE_AWARD_SCOPE_DURATION );
    WE_Test_EqualInt( "count window", weAwardRuleAggWindowMs[2], 2000 );
    WE_Test_EqualInt( "shots sum fact", weAwardRuleAggSumFact[4], WE_AWARD_FACT_AMOUNT );
    WE_Test_EqualInt( "shots session scope", weAwardRuleAggScope[4], WE_AWARD_SCOPE_SESSION );
    WE_Test_EqualInt( "find id", WE_Awards_FindIndex( "agg" ), 1 );
    WE_Test_EqualInt( "find missing", WE_Awards_FindIndex( "missing" ), -1 );
}

void test_award_catalog_rejects_invalid_definitions()
{
    array<String> bad = {
        "bad|1|every|Bad|Desc|kill where weapon=rocketlauncher\n",
        "bad|1|day|Bad|Desc|kill where nope=true\n",
        "bad|1|day|Bad|Desc|kill where first_blood>=1\n",
        "bad|1|day|Bad|Desc|kill for 3s\n",
        "bad|1|day|Bad|Desc|kill where unknown=true or weapon=rocketlauncher\n",
        "bad|1|day|Bad|Desc|kill where (weapon=rocketlauncher\n",
        "bad id|1|day|Bad|Desc|manual\n",
        "bad|1|day|Bad|Desc|manual|extra\n",
        "bad|1|day|Bad|Desc\n",
        "bad|1|day|Bad|Desc|notatrigger\n",
        "bad|1|day|Bad|Desc|kill count>=0 within 2s\n"
    };
    for ( uint i = 0; i < bad.length(); i++ )
    {
        WE_Test_LoadAwardsText( bad[i] );
        WE_Test_EqualInt( "case " + i + " awards rejected", weAwardCount, 0 );
        WE_Test_EqualInt( "case " + i + " error recorded", weAwardLoadErrorCount, 1 );
    }

    WE_Test_LoadAwardsText(
        "off|0|every|Off|ignored even though invalid|nonsense\n"
        "# comment\n\n"
        "ok|1|always|OK|valid|manual\n"
    );
    WE_Test_EqualInt( "disabled award skipped without error", weAwardLoadErrorCount, 0 );
    WE_Test_EqualInt( "enabled award loaded", weAwardCount, 1 );
    WE_Test_EqualString( "only enabled id", weAwardId[0], "ok" );
}

void test_award_condition_expression_precedence()
{
    WE_Test_LoadAwardsText(
        "combo|1|hour|Combo|Desc|tick where (ping>=100 or ping<=5) and not spectating=true for 60s; "
        "kill where weapon=rocketlauncher and victim_airborne=true and distance>=800\n"
    );
    WE_Awards_ResetFacts();
    weAwardFacts[WE_AWARD_FACT_PING] = 120;
    weAwardFacts[WE_AWARD_FACT_SPECTATING] = 0;
    WE_Test_Assert( "parenthesized or true", WE_Awards_EvalCondition( 0 ) );
    weAwardFacts[WE_AWARD_FACT_SPECTATING] = 1;
    WE_Test_Assert( "not spectating false", !WE_Awards_EvalCondition( 0 ) );
    WE_Awards_ResetFacts();
    weAwardFacts[WE_AWARD_FACT_PING] = 50;
    WE_Test_Assert( "middle ping false", !WE_Awards_EvalCondition( 0 ) );
    weAwardFacts[WE_AWARD_FACT_PING] = 5;
    WE_Test_Assert( "low ping true", WE_Awards_EvalCondition( 0 ) );

    WE_Awards_ResetFacts();
    weAwardFacts[WE_AWARD_FACT_WEAPON] = 5;
    weAwardFacts[WE_AWARD_FACT_VICTIM_AIRBORNE] = 1;
    weAwardFacts[WE_AWARD_FACT_DISTANCE] = 800;
    WE_Test_Assert( "all kill conditions true", WE_Awards_EvalCondition( 1 ) );
    weAwardFacts[WE_AWARD_FACT_DISTANCE] = 799;
    WE_Test_Assert( "distance boundary false", !WE_Awards_EvalCondition( 1 ) );
    weAwardFacts[WE_AWARD_FACT_DISTANCE] = 900;
    weAwardFacts[WE_AWARD_FACT_VICTIM_AIRBORNE] = 0;
    WE_Test_Assert( "airborne required", !WE_Awards_EvalCondition( 1 ) );
}

void test_award_calendar_claims_roll_forward_only()
{
    WE_Test_Assert( "empty stored claim allowed", WE_Awards_CalendarAllows( "", "h:10" ) );
    WE_Test_Assert( "same claim denied", !WE_Awards_CalendarAllows( "h:10", "h:10" ) );
    WE_Test_Assert( "next token allowed", WE_Awards_CalendarAllows( "h:10", "h:11" ) );
    WE_Test_Assert( "clock rollback denied", !WE_Awards_CalendarAllows( "h:11", "h:10" ) );
    WE_Test_Assert( "different prefix allowed", WE_Awards_CalendarAllows( "h:10", "d:10" ) );
    WE_Test_Assert( "corrupt stored fails closed", !WE_Awards_CalendarAllows( "garbage", "garbage" ) );
    WE_Test_Assert( "corrupt stored allows different valid", WE_Awards_CalendarAllows( "garbage", "h:10" ) );
    WE_Test_Assert( "nonnumeric stored fails closed", !WE_Awards_CalendarAllows( "h:x", "h:x" ) );
    WE_Test_Assert( "nonnumeric stored allows later", WE_Awards_CalendarAllows( "h:x", "h:2" ) );

    WE_Fake_SetUnix( 0 );
    weAwardsCalendarValid = false;
    WE_Awards_RefreshCalendarTokens();
    WE_Test_EqualInt( "epoch year-month", WE_Awards_YearMonth( 0 ), 1970 * 12 + 1 );
    WE_Test_EqualInt( "epoch week token", weAwardsCalendarToken[WE_AWARD_LIMIT_WEEK] == "w:0" ? 0 : 1, 0 );
    WE_Fake_SetUnix( 4 * 86400 );
    weAwardsCalendarValid = false;
    WE_Awards_RefreshCalendarTokens();
    WE_Test_EqualString( "monday starts next week", weAwardsCalendarToken[WE_AWARD_LIMIT_WEEK], "w:1" );
}

void test_award_grant_claims_and_removal_persist()
{
    WE_Test_LoadAwardsText(
        "daily|1|day|Daily|Once a day|manual\n"
        "always|1|always|Always|Every time|manual\n"
        "once|1|once|Once|Only once|manual\n"
    );
    WE_Fake_SetUnix( 1700000000 );
    WE_Awards_Init();
    String steam = "76561198000000003";
    Client @client = WE_Fake_AddClient( 0, "Alice", steam, TEAM_ALPHA );
    we_awards_center_message.integer = 1;
    we_awards_chat_message.integer = 1;

    int daily = WE_Awards_FindIndex( "daily" );
    WE_Test_Assert( "first daily grant", WE_Awards_TryGrantIndex( client, daily ) );
    WE_Test_Assert( "second daily grant same token denied", !WE_Awards_TryGrantIndex( client, daily ) );
    WE_Test_Assert( "center message sent", client.awardsGranted == 1 );
    WE_Test_Contains( "chat announcement", WE_Fake_Printed(), "earned award: Daily (x1)" );

    WE_Fake_SetUnix( 1700000000 + 86400 );
    WE_Test_Assert( "next day grant allowed", WE_Awards_TryGrantIndex( client, daily ) );
    WE_Test_Assert( "persisted count two", WE_UserGet( steam, WE_Awards_Key( "daily" ) ) == "2" );
    WE_Test_EqualString( "claim saved", WE_UserGet( steam, WE_Awards_ClaimKey( "daily" ) ), "d:19676" );

    int always = WE_Awards_FindIndex( "always" );
    WE_Test_Assert( "always first", WE_Awards_TryGrantIndex( client, always ) );
    WE_Test_Assert( "always second", WE_Awards_TryGrantIndex( client, always ) );
    WE_Test_EqualString( "always count two", WE_UserGet( steam, WE_Awards_Key( "always" ) ), "2" );

    int once = WE_Awards_FindIndex( "once" );
    WE_Test_Assert( "once first", WE_Awards_TryGrantIndex( client, once ) );
    WE_Test_Assert( "once second denied", !WE_Awards_TryGrantIndex( client, once ) );
    WE_Test_EqualInt( "admin unknown id", WE_Awards_AdminGrant( client, "nope" ), WE_AWARD_ADMIN_UNKNOWN );
    WE_Test_EqualInt( "admin grant existing", WE_Awards_AdminGrant( client, "once" ), WE_AWARD_ADMIN_OK );
    WE_Test_EqualString( "admin grant increments lifetime", WE_UserGet( steam, WE_Awards_Key( "once" ) ), "2" );

    WE_Test_Assert( "remove award", WE_Awards_RemoveIndex( client, daily ) );
    WE_Test_Assert( "claim cleared after removal", WE_UserGet( steam, WE_Awards_ClaimKey( "daily" ) ) == "" );
    WE_Test_Assert( "grant allowed again same day after removal", WE_Awards_TryGrantIndex( client, daily ) );
    WE_Test_Assert( "remove missing returns false", !WE_Awards_RemoveIndex( client, 99 ) );
    WE_Test_Assert( "flush awards", WE_StoreFlushAll() );
    WE_Test_EqualString( "award key in user file", WE_DocGet( WE_Fake_FSGet( WE_UserPath( steam ) ), WE_Awards_Key( "daily" ) ), "2" );
    WE_Test_Assert( "remove admin existing", WE_Awards_AdminRemove( client, "always" ) == WE_AWARD_ADMIN_OK );
    WE_Test_Assert( "remove admin second charge", WE_Awards_AdminRemove( client, "always" ) == WE_AWARD_ADMIN_OK );
    WE_Test_Assert( "remove admin missing", WE_Awards_AdminRemove( client, "always" ) == WE_AWARD_ADMIN_NONE );
}

void test_awards_load_user_on_join_during_warmup_and_flush_on_map_end()
{
    String steam = "76561198000003001";
    WE_Fake_FSSeed( WE_AwardsPath(),
        "daily|1|day|Daily|Once a day|manual\n"
        "once|1|once|Once|Only once|manual\n" );
    WE_Fake_FSSeed( WE_UserPath( steam ), WE_Awards_Key( "once" ) + "=1\n" );
    WE_Fake_SetUnix( 1700000000 );

    // Map start while the match is still in warmup.
    GT_InitGametype();
    Client @client = WE_Fake_AddClient( 0, "Alice", steam, TEAM_ALPHA );
    GT_ScoreEvent( client, "enterGame", "" );

    // The joined player's document is now cached; disk edits after the join
    // must not affect awards during this map.
    WE_Fake_FSSeed( WE_UserPath( steam ), WE_Awards_Key( "once" ) + "=0\n" );
    int once = WE_Awards_FindIndex( "once" );
    int daily = WE_Awards_FindIndex( "daily" );
    WE_Test_Assert( "once award blocked from cached join data",
        !WE_Awards_TryGrantIndex( client, once ) );
    WE_Test_Assert( "daily award granted during warmup",
        WE_Awards_TryGrantIndex( client, daily ) );
    WE_Test_EqualString( "grant stored in cache", WE_UserGet( steam, WE_Awards_Key( "daily" ) ), "1" );
    WE_Test_EqualString( "grant not flushed early",
        WE_DocGet( WE_Fake_FSGet( WE_UserPath( steam ) ), WE_Awards_Key( "daily" ) ), "" );

    GT_Shutdown();
    WE_Test_EqualString( "award flushed on map end",
        WE_DocGet( WE_Fake_FSGet( WE_UserPath( steam ) ), WE_Awards_Key( "daily" ) ), "1" );
}

void test_award_commands_grant_remove_and_list()
{
    WE_Fake_FSSeed( WE_AwardsPath(),
        "daily|1|day|Daily|Once a day|manual\n"
        "second|1|always|Second|Another|manual\n" );
    GT_InitGametype();
    WE_Fake_SetUnix( 1700000000 );
    Client @op = WE_Fake_AddClient( 0, "Op", "76561198000001050", TEAM_ALPHA );
    Client @target = WE_Fake_AddClient( 1, "Target", "76561198000001051", TEAM_BETA );
    op.isOperator = true;
    String steam = target.steamId;

    GT_Command( target, "we_awards", "", 0 );
    WE_Test_Contains( "awards command lists catalog", WE_Fake_Messages(), "Available awards" );
    WE_Test_Contains( "awards command shows no awards", WE_Fake_Messages(), WE_T( WE_I18N_AWARDS_NONE ) );

    GT_Command( op, "we_awardGive", "1 daily", 2 );
    WE_Test_Contains( "award give command confirmation", WE_Fake_Messages(), WE_T( WE_I18N_AWARD_GIVE_DONE ) );
    WE_Test_EqualString( "award give increments lifetime", WE_UserGet( steam, WE_Awards_Key( "daily" ) ), "1" );
    GT_Command( op, "we_awardGive", "1 missing", 2 );
    WE_Test_Contains( "unknown award rejected", WE_Fake_Messages(), WE_T( WE_I18N_AWARD_UNKNOWN ) );
    GT_Command( op, "we_awardRemove", "1 daily", 2 );
    WE_Test_Contains( "award remove command confirmation", WE_Fake_Messages(), WE_T( WE_I18N_AWARD_REMOVE_DONE ) );
    WE_Test_EqualString( "award remove decrements lifetime", WE_UserGet( steam, WE_Awards_Key( "daily" ) ), "" );
    GT_Command( op, "we_awardRemove", "1 daily", 2 );
    WE_Test_Contains( "removing absent award reports none", WE_Fake_Messages(), WE_T( WE_I18N_AWARD_REMOVE_NONE ) );
    GT_Command( op, "we_awardRemove", "1 missing", 2 );
    WE_Test_Contains( "remove unknown award rejected", WE_Fake_Messages(), WE_T( WE_I18N_AWARD_UNKNOWN ) );

    GT_Command( op, "we_awardGive", "1 second", 2 );
    GT_Command( target, "we_awards", "", 0 );
    WE_Test_Contains( "awards command lists owned award", WE_Fake_Messages(), "Second" );
}
