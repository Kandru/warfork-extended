// Host-wide storage lease.
//
// lock.txt is either empty or contains one short record naming the holder,
// acquisition time, and expiry. A lease lasts two seconds. Expiry only permits
// another server to replace the record; release is always conditional on the
// exact token written by this acquisition, so an old holder cannot clear a
// newer server's lease.

const uint WE_LOCK_TTL_SEC = 2;

String weLockToken = "";
uint weLockNonce = 0;
uint weLockSequence = 0;
int weLockDepth = 0;
bool weLockNonceReady = false;

void WE_Lock_EnsureNonce()
{
    if ( weLockNonceReady )
        return;
    weLockNonceReady = true;
    weLockNonce = ( uint( rand() ) << 16 ) ^ uint( rand() );
}

String WE_Lock_OwnerId()
{
    String ip = WE_Trim( we_net_ip.string );
    if ( ip.len() == 0 )
        ip = "0.0.0.0";
    String port = WE_Trim( we_net_port.string );
    if ( port.len() == 0 )
        port = "0";
    return ip + ":" + port;
}

String WE_Lock_NextToken( uint nowSec )
{
    WE_Lock_EnsureNonce();
    weLockSequence++;
    return WE_Layout_ServerId() + "-" + nowSec + "-" + weLockNonce + "-" + weLockSequence;
}

bool WE_Lock_RecordActive( const String &in data, uint nowSec )
{
    String acquiredText = WE_DocGet( data, "acquired" );
    String expiresText = WE_DocGet( data, "expires" );
    String token = WE_DocGet( data, "token" );
    if ( token.len() == 0 || acquiredText.len() == 0 || expiresText.len() == 0 )
        return false;
    if ( !acquiredText.isNumerical() || !expiresText.isNumerical() )
        return false;
    uint acquired = uint( acquiredText.toInt() );
    uint expires = uint( expiresText.toInt() );
    if ( acquired == 0 || expires <= acquired || expires - acquired > WE_LOCK_TTL_SEC )
        return false;
    return nowSec >= acquired && nowSec < expires;
}

String WE_Lock_ReadRaw()
{
    String data = "";
    WE_LoadFile( WE_StorageLockPath(), data );
    return data;
}

bool WE_Lock_ReadRecord( String &out token, uint &out acquired, uint &out expires )
{
    token = "";
    acquired = 0;
    expires = 0;
    String data = WE_Lock_ReadRaw();
    String tokenText = WE_DocGet( data, "token" );
    String acquiredText = WE_DocGet( data, "acquired" );
    String expiresText = WE_DocGet( data, "expires" );
    if ( tokenText.len() == 0 || acquiredText.len() == 0 || expiresText.len() == 0 )
        return false;
    if ( !acquiredText.isNumerical() || !expiresText.isNumerical() )
        return false;
    token = tokenText;
    acquired = uint( acquiredText.toInt() );
    expires = uint( expiresText.toInt() );
    return true;
}

bool WE_Lock_Acquire()
{
    if ( weLockDepth > 0 )
    {
        weLockDepth++;
        return true;
    }

    uint nowSec = WE_UnixSeconds();
    String token;
    uint acquired;
    uint expires;
    String data = WE_Lock_ReadRaw();
    if ( WE_Lock_ReadRecord( token, acquired, expires )
         && WE_Lock_RecordActive( data, nowSec ) )
    {
        return false;
    }

    token = WE_Lock_NextToken( nowSec );
    String record = "";
    record = WE_DocSet( record, "token", token );
    record = WE_DocSet( record, "server", WE_Layout_ServerId() );
    record = WE_DocSet( record, "owner", WE_Lock_OwnerId() );
    record = WE_DocSet( record, "acquired", "" + nowSec );
    record = WE_DocSet( record, "expires", "" + ( nowSec + WE_LOCK_TTL_SEC ) );
    if ( !G_WriteFile( WE_StorageLockPath(), record ) )
        return false;

    // A concurrent writer may have replaced the record between our read and
    // write. At least reject an acquisition whose token is no longer present;
    // release will also verify the token before clearing the file.
    String check = WE_DocGet( WE_Lock_ReadRaw(), "token" );
    if ( check != token )
        return false;

    weLockToken = token;
    weLockDepth = 1;
    return true;
}

void WE_Lock_Release()
{
    if ( weLockDepth <= 0 )
        return;
    weLockDepth--;
    if ( weLockDepth > 0 )
        return;

    String token = "";
    uint acquired;
    uint expires;
    bool hasRecord = WE_Lock_ReadRecord( token, acquired, expires );
    if ( hasRecord && token != weLockToken )
    {
        // Superseded by a newer holder: never clear their record.
        weLockToken = "";
        return;
    }
    if ( !hasRecord && WE_Lock_ReadRaw().len() == 0 )
    {
        weLockToken = "";
        return;
    }
    if ( G_WriteFile( WE_StorageLockPath(), "" ) )
    {
        weLockToken = "";
        return;
    }
    // Do not continue as if unlocked when clearing failed. The unexpired
    // record blocks this process until another holder replaces it or it ages
    // out; operations then acquire normally instead of writing outside a lock.
    weLockToken = "";
    weLockDepth = 0;
}

bool WE_Lock_IsHeld()
{
    return weLockDepth > 0;
}

void WE_Locks_ReleaseAll()
{
    if ( weLockDepth <= 0 )
        return;
    weLockDepth = 1;
    WE_Lock_Release();
}

void WE_Locks_Register()
{
    WE_Hooks_AddShutdown( @WE_Locks_ReleaseAll );
}
