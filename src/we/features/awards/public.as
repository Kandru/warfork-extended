void WE_Awards_AddCatalogTable( WE_Reply @reply )
{
    if ( @reply == null )
        return;

    reply.AddTitle( WE_T( WE_I18N_TITLE_AWARDS_AVAILABLE ) );
    if ( weAwardCount <= 0 )
    {
        reply.AddLine( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARDS_CATALOG_NONE ) );
        reply.AddLine( "" );
        return;
    }

    reply.TableHeader4( WE_T( WE_I18N_COL_ID_LOWER ), WE_T( WE_I18N_COL_AWARD ),
        WE_T( WE_I18N_COL_LIMIT ), WE_T( WE_I18N_COL_DESCRIPTION ) );
    for ( int i = 0; i < weAwardCount; i++ )
    {
        reply.TableAddRow();
        reply.TableSet( 0, weAwardId[i] );
        reply.TableSet( 1, weAwardTitle[i] );
        reply.TableSet( 2, WE_Awards_LimitName( weAwardLimit[i] ) );
        reply.TableSet( 3, weAwardDesc[i] );
    }
    if ( weAwardLoadErrorCount > 0 )
    {
        reply.FlushTable();
        reply.AddLine( S_COLOR_YELLOW
            + WE_T( WE_I18N_AWARDS_CATALOG_ISSUES, "" + weAwardLoadErrorCount ) );
    }
}

bool WE_Cmd_Awards( Client @client, const String &argsString, int argc )
{
    if ( we_feature_awards.integer != 1 )
    {
        WE_Print( client, WE_Theme_Color( "warn" )
            + WE_T( WE_I18N_AWARDS_DISABLED ) + "\n" );
        return true;
    }

    WE_Reply reply;
    WE_Awards_AddCatalogTable( reply );

    String steamid = WE_SteamId( client );
    if ( steamid.len() == 0 )
    {
        reply.AddTitle( WE_T( WE_I18N_TITLE_AWARDS ) );
        reply.AddLine( WE_Theme_Color( "error" ) + WE_T( WE_I18N_AWARDS_NO_STEAM ) );
        reply.Send( client );
        return true;
    }

    String data;
    String[] titles( WE_MAX_AWARDS );
    String[] descs( WE_MAX_AWARDS );
    int[] counts( WE_MAX_AWARDS );
    int found = 0;

    if ( WE_UserLoad( steamid, data ) )
    {
        String line;
        uint pos = 0;
        while ( WE_NextLine( data, pos, line, pos ) )
        {
            if ( line.len() == 0 )
                continue;
            String key;
            String value;
            if ( !WE_SplitKeyValue( line, key, value ) )
                continue;
            if ( value.len() == 0 || !value.isNumerical() || value.toInt() <= 0 )
                continue;

            int idx = -1;
            for ( int i = 0; i < weAwardCount; i++ )
            {
                if ( key == WE_Awards_Key( weAwardId[i] ) )
                {
                    idx = i;
                    break;
                }
            }
            if ( idx < 0 )
                continue;
            if ( found >= WE_MAX_AWARDS )
                break;

            titles[found] = weAwardTitle[idx];
            descs[found] = weAwardDesc[idx];
            counts[found] = value.toInt();
            found++;
        }
    }

    if ( found == 0 )
    {
        reply.AddTitle( WE_T( WE_I18N_TITLE_AWARDS ) );
        reply.AddLine( WE_Theme_Color( "warn" ) + WE_T( WE_I18N_AWARDS_NONE ) );
        reply.Send( client );
        return true;
    }

    // Sort high to low by lifetime count.
    for ( int i = 0; i < found - 1; i++ )
    {
        for ( int j = 0; j < found - 1 - i; j++ )
        {
            if ( counts[j] >= counts[j + 1] )
                continue;
            int tmpCount = counts[j];
            counts[j] = counts[j + 1];
            counts[j + 1] = tmpCount;
            String tmpTitle = titles[j];
            titles[j] = titles[j + 1];
            titles[j + 1] = tmpTitle;
            String tmpDesc = descs[j];
            descs[j] = descs[j + 1];
            descs[j + 1] = tmpDesc;
        }
    }

    WE_Reply_AddAwardsTable( reply );
    for ( int i = 0; i < found; i++ )
    {
        reply.TableAddRow();
        reply.TableSet( 0, "" + counts[i] );
        reply.TableSet( 1, titles[i] );
        reply.TableSet( 2, descs[i] );
    }
    reply.Send( client );
    return true;
}

void WE_Awards_RegisterCmds()
{
    WE_Cmds_Add( "we_awards", "", WE_I18N_CMD_AWARDS_DESC, false, @WE_Cmd_Awards );
}
