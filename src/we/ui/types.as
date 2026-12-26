// Server-owned menu model. Providers describe screens; the framework owns
// rendering, opaque action tokens, policy checks, and sending.

const int WE_UI_MAX_ROWS = 10;
const int WE_UI_MAX_TITLE = 44;
const int WE_UI_MAX_LABEL = 46;
const int WE_UI_MAX_COMMAND = 820;

// Internal client-to-server callback used by rendered menu buttons. Kept
// distinct from player-facing commands and omitted from we_help.
const String WE_UI_ACTION_COMMAND = "we_ui_action";

// Open classes. Locks may suppress anything except their owning provider.
const int WE_UI_KIND_USER = 1;
const int WE_UI_KIND_OPTIONAL = 2;
const int WE_UI_KIND_CRITICAL = 3;
const int WE_UI_KIND_VOTE = 4;

const int WE_UI_LOCK_NORMAL = 0; // critical gamemode menus stay allowed
const int WE_UI_LOCK_STRICT = 1; // only the owner may open menus

const int WE_UI_TRANS_DONE = 0;
const int WE_UI_TRANS_REDRAW = 1;
const int WE_UI_TRANS_GO = 2;

String WE_UI_PageTitle( const String &in base, int total, int page, int pages )
{
    if ( total < 0 )
        total = 0;
    String count = "" + total;
    String title = base + " (" + ( total == 1
        ? WE_T( WE_I18N_UI_ENTRY_ONE, count )
        : WE_T( WE_I18N_UI_ENTRY_MANY, count ) );
    if ( pages > 1 )
        title += WE_T( WE_I18N_UI_PAGE_SUFFIX, "" + page, "" + pages );
    return title + ")";
}

class WE_UI_Screen
{
    String title;
    String[] labels;
    String[] actions;

    WE_UI_Screen()
    {
        this.title = "";
    }

    bool AddRow( const String &in label, const String &in action )
    {
        if ( action.len() == 0 || action.len() > 128 )
            return false;
        if ( this.labels.length() >= WE_UI_MAX_ROWS )
            return false;
        this.labels.insertLast( label );
        this.actions.insertLast( action );
        return true;
    }
}

class WE_UI_Transition
{
    int kind;
    String node;
    String params;
    int page;
    String message;

    WE_UI_Transition()
    {
        this.kind = WE_UI_TRANS_DONE;
        this.node = "";
        this.params = "";
        this.page = 1;
        this.message = "";
    }

    void Done( const String &in message = "" )
    {
        this.kind = WE_UI_TRANS_DONE;
        this.message = message;
    }

    void Redraw( const String &in message = "" )
    {
        this.kind = WE_UI_TRANS_REDRAW;
        this.message = message;
    }

    void Go( const String &in node, const String &in params, int page, const String &in message = "" )
    {
        this.kind = WE_UI_TRANS_GO;
        this.node = node;
        this.params = params;
        this.page = page;
        this.message = message;
    }
}

funcdef bool WE_UI_BuildFn( Client @client, const String &in node, const String &in params, int page, WE_UI_Screen @screen );
funcdef void WE_UI_ActionFn( Client @client, const String &in node, const String &in params, int page, const String &in action, WE_UI_Transition @transition );
// Provider-owned authorization. Invoked before rendering a screen (action is
// empty) and again before executing a stored token action. Must fail closed and
// return a user-facing reason on denial without printing it.
funcdef bool WE_UI_AuthorizeFn( Client @client, const String &in node, const String &in params,
    const String &in action, String &out reason );

class WE_UI_Provider
{
    String id;
    int kind;
    WE_UI_BuildFn@ build;
    WE_UI_ActionFn@ action;
    WE_UI_AuthorizeFn@ authorize;

    WE_UI_Provider()
    {
        this.id = "";
        this.kind = WE_UI_KIND_USER;
    }
}
