void test_storage_lease_record_ttl_and_conditional_release()
{
    we_net_ip.string = "10.0.0.1";
    we_net_port.string = "44400";
    WE_Fake_SetUnix( 100 );
    WE_Fake_FSSeed( WE_StorageLockPath(),
        "token=other\nacquired=100\nexpires=102\n" );
    WE_Test_Assert( "active foreign lease blocks acquisition", !WE_Lock_Acquire() );

    WE_Fake_SetUnix( 102 );
    WE_Test_Assert( "expired lease can be replaced", WE_Lock_Acquire() );
    String first = WE_DocGet( WE_Fake_FSGet( WE_StorageLockPath() ), "token" );
    WE_Test_Assert( "new token differs from foreign token", first != "other" );
    WE_Test_EqualString( "lease stores expiry", WE_DocGet(
        WE_Fake_FSGet( WE_StorageLockPath() ), "expires" ), "104" );
    WE_Test_Assert( "nested acquisition is reentrant", WE_Lock_Acquire() );
    WE_Lock_Release();
    WE_Test_Assert( "outer acquisition still held", WE_Lock_IsHeld() );
    WE_Lock_Release();
    WE_Test_EqualString( "release empties lock file", WE_Fake_FSGet( WE_StorageLockPath() ), "" );

    WE_Fake_SetUnix( 200 );
    WE_Test_Assert( "acquire again", WE_Lock_Acquire() );
    WE_Fake_FSSeed( WE_StorageLockPath(), "token=newer\nacquired=200\nexpires=202\n" );
    WE_Lock_Release();
    WE_Test_Contains( "stale release does not clear newer lease",
        WE_Fake_FSGet( WE_StorageLockPath() ), "token=newer" );
}

void test_store_batches_all_files_under_one_lease()
{
    String a = "warfork-extended/batch-a.txt";
    String b = "warfork-extended/batch-b.txt";
    WE_Fake_SetUnix( 300 );
    WE_Fake_FSSeed( WE_StorageLockPath(), "token=other\nacquired=300\nexpires=302\n" );
    WE_StoreSet( a, "batch", "k", "a" );
    WE_StoreSet( b, "batch", "k", "b" );
    WE_Test_Assert( "busy lock fails whole batch", !WE_StoreFlushAll() );
    WE_Test_Assert( "no file written while another lease is active", !WE_Fake_FSExists( a ) );
    WE_Test_Assert( "both documents remain queued", WE_Store_PendingHasPath( a )
        && WE_Store_PendingHasPath( b ) );

    WE_Fake_SetUnix( 302 );
    WE_Test_Assert( "expired lease unblocks batch", WE_StoreFlushAll() );
    WE_Test_EqualString( "first document committed", WE_DocGet( WE_Fake_FSGet( a ), "k" ), "a" );
    WE_Test_EqualString( "second document committed", WE_DocGet( WE_Fake_FSGet( b ), "k" ), "b" );
    WE_Test_EqualString( "lease cleared after batch", WE_Fake_FSGet( WE_StorageLockPath() ), "" );
}

void test_store_queue_overlay_and_sanitization()
{
    String path = "warfork-extended/unit.txt";
    WE_Test_Assert( "queue set", WE_StoreSet( path, "unit", "alpha", " one,two\n" ) );
    WE_Test_EqualString( "overlay sanitizes field", WE_StoreGet( path, "alpha" ), " one two " );
    WE_Test_Assert( "pending path is visible", WE_StoreExists( path ) );
    WE_Test_Assert( "file is not written early", !WE_Fake_FSExists( path ) );
    WE_Test_Assert( "invalid key rejected", !WE_StoreSet( path, "unit", "!!", "x" ) );
    WE_Test_Assert( "empty key rejected", !WE_StoreSet( path, "unit", "", "x" ) );
    WE_Test_Assert( "empty path rejected", !WE_StoreSet( "", "unit", "k", "v" ) );
    WE_Test_Assert( "empty lock rejected", !WE_StoreSet( path, "", "k", "v" ) );

    WE_StoreSet( path, "unit", "alpha", "two" );
    WE_StoreSet( path, "unit", "beta", "x=y" );
    WE_Test_EqualString( "coalesced pending value", WE_StoreGet( path, "alpha" ), "two" );
    WE_Test_Assert( "flush succeeds", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "flushed alpha", WE_DocGet( WE_Fake_FSGet( path ), "alpha" ), "two" );
    WE_Test_EqualString( "flushed value with equals", WE_DocGet( WE_Fake_FSGet( path ), "beta" ), "x=y" );
    WE_Test_Assert( "pending removed after flush", !WE_Store_PendingHasPath( path ) );
}

void test_store_add_merges_against_latest_file()
{
    String path = "warfork-extended/counter.txt";
    WE_Fake_FSSeed( path, "# keep\ncount=5\nother=keep\n" );
    WE_Test_EqualInt( "add returns new value", WE_StoreAdd( path, "cnt", "count", 2 ), 7 );
    WE_Test_EqualInt( "second add coalesces", WE_StoreAdd( path, "cnt", "count", 3 ), 10 );
    WE_Test_EqualString( "overlay sees total", WE_StoreGet( path, "count" ), "10" );
    WE_Test_Assert( "flush", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "merged count", WE_DocGet( WE_Fake_FSGet( path ), "count" ), "10" );
    WE_Test_EqualString( "unknown key preserved", WE_DocGet( WE_Fake_FSGet( path ), "other" ), "keep" );
    WE_Test_Contains( "comment preserved", WE_Fake_FSGet( path ), "# keep\n" );

    WE_Test_EqualInt( "negative add clamps to zero", WE_StoreAdd( path, "cnt", "count", -50 ), 0 );
    WE_Test_Assert( "flush delete", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "zero count removed", WE_DocGet( WE_Fake_FSGet( path ), "count" ), "" );

    WE_Test_EqualInt( "add after deletion", WE_StoreAdd( path, "cnt", "count", 4 ), 4 );
    WE_Test_Assert( "flush recreate", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "recreated count", WE_DocGet( WE_Fake_FSGet( path ), "count" ), "4" );

    WE_StoreSet( path, "cnt", "score", "8" );
    WE_Test_EqualInt( "add after pending set", WE_StoreAdd( path, "cnt", "score", 2 ), 10 );
    WE_Test_Assert( "flush set-add", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "set-add committed", WE_DocGet( WE_Fake_FSGet( path ), "score" ), "10" );

    WE_StoreDelete( path, "cnt", "score" );
    WE_Test_EqualInt( "add after pending delete", WE_StoreAdd( path, "cnt", "score", 3 ), 3 );
    WE_Test_Assert( "flush delete-add", WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "delete-add committed", WE_DocGet( WE_Fake_FSGet( path ), "score" ), "3" );
}

void test_store_write_failure_keeps_pending_for_retry()
{
    String path = "warfork-extended/retry.txt";
    WE_Fake_FSSeed( path, "a=1\n" );
    WE_StoreSet( path, "retry", "a", "2" );
    WE_Fake_FSFailWritesFor( path );
    WE_Test_Assert( "failed flush reports failure", !WE_StoreFlushPath( path ) );
    WE_Test_EqualString( "disk unchanged after failure", WE_DocGet( WE_Fake_FSGet( path ), "a" ), "1" );
    WE_Test_Assert( "pending retained after failure", WE_Store_PendingHasPath( path ) );
    WE_Test_EqualString( "overlay still correct", WE_StoreGet( path, "a" ), "2" );
    WE_Fake_FSClearFailures();
    WE_Test_Assert( "retry without failure succeeds", WE_StoreFlushAll() );
    WE_Test_EqualString( "retry wrote value", WE_DocGet( WE_Fake_FSGet( path ), "a" ), "2" );
}




void test_store_replace_and_append_roundtrips()
{
    String path = "warfork-extended/replace.txt";
    WE_StoreSet( path, "rep", "old", "queued" );
    WE_Test_Assert( "replace flushes then writes", WE_StoreReplace( path, "rep", "fresh=1\n" ) );
    WE_Test_EqualString( "replace exact contents", WE_Fake_FSGet( path ), "fresh=1\n" );
    WE_Test_Assert( "pending consumed by replace", !WE_Store_PendingHasPath( path ) );
    WE_Test_Assert( "append succeeds", WE_StoreAppend( path, "rep", "more=2\n" ) );
    WE_Test_EqualString( "append preserves existing", WE_Fake_FSGet( path ), "fresh=1\nmore=2\n" );
    WE_Test_Assert( "append rejects empty content", !WE_StoreAppend( path, "rep", "" ) );
    WE_Test_Assert( "replace rejects empty lock", !WE_StoreReplace( path, "", "x" ) );
    WE_Fake_FSFailWritesFor( path );
    WE_Test_Assert( "failed append reports false", !WE_StoreAppend( path, "rep", "x=1\n" ) );
    WE_Test_EqualString( "failed append leaves file", WE_Fake_FSGet( path ), "fresh=1\nmore=2\n" );
}

void test_named_kv_documents()
{
    WE_Test_EqualString( "kv filename strips txt", WE_KvFileName( "clan-stats.TXT" ), "clan-stats" );
    WE_Test_EqualString( "kv filename rejects traversal", WE_KvFileName( "../evil" ), "" );
    WE_Test_EqualString( "kv filename rejects empty", WE_KvFileName( "" ), "" );
    WE_Test_EqualString( "kv filepath", WE_KvFilePath( "stats.txt" ), WE_GlobalPath( "kv/stats.txt" ) );
    WE_Test_EqualString( "kv filepath invalid", WE_KvFilePath( "a/b" ), "" );

    WE_KvFileSet( "stats", "wins", "4" );
    WE_Test_EqualString( "kv immediate get", WE_KvFileGet( "stats.txt", "wins" ), "4" );
    WE_Test_EqualString( "kv file flushed", WE_DocGet( WE_Fake_FSGet( WE_GlobalPath( "kv/stats.txt" ) ), "wins" ), "4" );
    WE_Test_EqualString( "kv missing key", WE_KvFileGet( "stats", "nope" ), "" );
    WE_KvFileSet( "../bad", "wins", "9" );
    WE_Test_EqualString( "kv invalid name ignored", WE_KvFileGet( "stats", "wins" ), "4" );

    we_enabled.integer = 0;
    WE_Test_EqualString( "kv disabled read", WE_KvFileGet( "stats", "wins" ), "" );
    WE_KvFileSet( "stats", "wins", "5" );
    WE_Test_EqualString( "kv disabled write ignored", WE_KvFileGet( "stats", "wins" ), "" );
}

void test_player_data_api_prefix_validation_and_flush()
{
    String steam = "76561198000000002";
    String path = WE_LocalPath( "users/" + steam + ".txt" );
    WE_Test_EqualString( "player key prefix", WE_PlayerDataKey( "score" ), "cust_score" );
    WE_Test_EqualString( "player key avoids double prefix", WE_PlayerDataKey( "cust_score" ), "cust_score" );
    WE_Test_EqualString( "player key rejects junk", WE_PlayerDataKey( "!!" ), "" );

    WE_SetPlayerDataBySteamId( steam, "score", "12" );
    WE_Test_EqualString( "offline pending read", WE_GetPlayerDataBySteamId( steam, "score" ), "12" );
    WE_Test_Assert( "player write queued, not flushed", !WE_Fake_FSExists( path ) );
    WE_Test_Assert( "flush all", WE_StoreFlushAll() );
    WE_Test_EqualString( "stored under sanitized key", WE_DocGet( WE_Fake_FSGet( path ), "cust_score" ), "12" );
    WE_Test_EqualString( "read after flush", WE_GetPlayerDataBySteamId( steam, "score" ), "12" );

    Client @client = WE_Fake_AddClient( 0, "Alice", steam, TEAM_ALPHA );
    WE_Test_EqualString( "client read", WE_GetPlayerData( client, "score" ), "12" );
    WE_SetPlayerData( client, "clan", "Blue,Team\nX" );
    WE_Test_EqualString( "client write sanitized", WE_GetPlayerData( client, "clan" ), "Blue Team X" );

    WE_SetPlayerDataBySteamId( "../bad", "score", "99" );
    WE_SetPlayerDataBySteamId( "12345", "score", "99" );
    WE_Test_EqualString( "invalid steam write ignored", WE_GetPlayerDataBySteamId( "12345", "score" ), "" );

    we_enabled.integer = 0;
    WE_Test_EqualString( "disabled player data read", WE_GetPlayerDataBySteamId( steam, "score" ), "" );
    WE_SetPlayerDataBySteamId( steam, "score", "0" );
    we_enabled.integer = 1;
    WE_Test_EqualString( "disabled write had no effect", WE_GetPlayerDataBySteamId( steam, "score" ), "12" );
}

void test_store_preload_cache_reload_and_map_end_flush()
{
    String path = "warfork-extended/cache.txt";
    WE_Fake_FSSeed( path, "a=1\n" );
    WE_Store_Preload( path );
    WE_Fake_FSSeed( path, "a=2\n" );
    WE_Test_EqualString( "preloaded cache is source of truth", WE_StoreGet( path, "a" ), "1" );
    WE_StoreReload( path );
    WE_Test_EqualString( "explicit reload refreshes cache", WE_StoreGet( path, "a" ), "2" );

    GT_InitGametype();
    String dirty = "warfork-extended/map-end.txt";
    WE_Fake_FSSeed( dirty, "keep=old\n" );
    WE_StoreSet( dirty, "mapend", "new", "value" );
    WE_Test_EqualString( "cached write visible immediately", WE_StoreGet( dirty, "new" ), "value" );
    WE_Test_EqualString( "write queued in memory", WE_DocGet( WE_Fake_FSGet( dirty ), "new" ), "" );
    GT_Shutdown();
    WE_Test_EqualString( "queued write flushed on map end",
        WE_DocGet( WE_Fake_FSGet( dirty ), "new" ), "value" );
    WE_Test_EqualString( "unknown disk field preserved on map end",
        WE_DocGet( WE_Fake_FSGet( dirty ), "keep" ), "old" );
}

void test_store_document_and_discard_pending()
{
    String path = "warfork-extended/doc.txt";
    WE_Test_Assert( "set document", WE_StoreSetDocument( path, "doc", "# ignore\na=1\nbroken\nb=2\n" ) );
    WE_Test_EqualString( "doc a", WE_StoreGet( path, "a" ), "1" );
    WE_Test_EqualString( "doc b", WE_StoreGet( path, "b" ), "2" );
    WE_Test_Assert( "pending exists", WE_Store_PendingHasPath( path ) );
    WE_Test_Assert( "discard pending", WE_StoreDiscardPending( path, "a" ) );
    WE_Test_EqualString( "discarded key gone", WE_StoreGet( path, "a" ), "" );
    WE_Test_EqualString( "other key stays", WE_StoreGet( path, "b" ), "2" );
    WE_Test_Assert( "discard missing false", !WE_StoreDiscardPending( path, "a" ) );
    WE_Test_EqualInt( "scan cap exists", WE_STORE_MAX_PENDING > 0 ? 1 : 0, 1 );
}

void test_layout_server_ids_and_global_local_paths()
{
    we_sv_hostname.string = "^1EU Server";
    we_net_port.string = "44400";
    we_server_id.string = "";
    WE_Layout_Init();
    String generated = WE_Layout_ServerId();
    WE_Test_Assert( "generated ID starts with hostname slug", generated.substr( 0, 2 ) == "eu" );
    WE_Test_Assert( "generated ID is valid", WE_Layout_ValidServerId( generated ) );
    WE_Test_Assert( "generated ID rejects separators", !WE_Layout_ValidServerId( "../bad" ) );
    WE_Test_Assert( "generated ID rejects dots", !WE_Layout_ValidServerId( "a.b" ) );
    WE_Test_Assert( "generated ID rejects leading punctuation", !WE_Layout_ValidServerId( "-bad" ) );
    WE_Test_Assert( "generated ID rejects overlong IDs", !WE_Layout_ValidServerId(
        "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopq" ) );

    WE_Fake_SetUnix( 900 );
    WE_Test_EqualString( "local path carries server ID", WE_LocalPath( "users/x.txt" ),
        "warfork-extended/servers/" + generated + "/users/x.txt" );
    WE_Test_EqualString( "global path has no server ID", WE_GlobalPath( "banlist.txt" ),
        "warfork-extended/global/banlist.txt" );

    we_server_id.string = "eu-east-2";
    WE_Layout_Init();
    WE_Test_EqualString( "explicit valid ID selected", WE_Layout_ServerId(), "eu-east-2" );
    WE_Test_EqualString( "path follows explicit ID", WE_LocalPath( "kv/a.txt" ),
        "warfork-extended/servers/eu-east-2/kv/a.txt" );

    WE_Fake_SetUnix( 1000 );
    we_server_id.string = "one";
    WE_Layout_Init();
    WE_KvLocalSet( "shared-name", "value", "from-one" );
    WE_KvGlobalSet( "global-name", "value", "everyone" );
    we_server_id.string = "two";
    WE_Layout_Init();
    WE_KvLocalSet( "shared-name", "value", "from-two" );
    WE_Test_EqualString( "local KV isolated by server ID", WE_KvLocalGet( "shared-name", "value" ), "from-two" );
    WE_Test_EqualString( "global KV shared between servers", WE_KvGlobalGet( "global-name", "value" ), "everyone" );
    we_server_id.string = "one";
    WE_Layout_Init();
    WE_Test_EqualString( "first server retains its local KV", WE_KvLocalGet( "shared-name", "value" ), "from-one" );
    WE_Test_Assert( "invalid KV scope rejected", WE_KvFilePathScoped( "a", 99 ) == "" );
    WE_Test_Assert( "local KV rejects traversal", !WE_KvLocalSet( "../evil", "k", "v" ) );
}
