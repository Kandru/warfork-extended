// Framework i18n: compile-time catalog, O(1) lookup, positional placeholders.
//
// Add a key to WE_I18nKey and one WE_I18n_Add line with both English and
// German text. English is the source of truth; German uses informal "du".
// Catalog strings contain no color codes and no trailing newlines. Call sites
// own theme colors and newlines. Placeholders are {0}..{11}.

enum WE_I18nKey
{
    WE_I18N_ADMIN_REQUIRED = 0,
    WE_I18N_ADMIN_GRANTED = 1,
    WE_I18N_ADMIN_REMOVED = 2,
    WE_I18N_ADMIN_FULL = 3,
    WE_I18N_ADMIN_EXISTS = 4,
    WE_I18N_ADMIN_MISSING = 5,
    WE_I18N_ADMIN_NO_STEAM = 6,
    WE_I18N_SETTING_UPDATED = 7,
    WE_I18N_NO_SELF = 8,
    WE_I18N_BAN_DISABLED = 9,
    WE_I18N_WEAPON_DISABLED = 10,
    WE_I18N_RESPAWN_DISABLED = 11,
    WE_I18N_CHANGETEAM_DISABLED = 12,
    WE_I18N_NO_REASON = 13,
    WE_I18N_TITLE_COMMANDS = 14,
    WE_I18N_TITLE_PLAYERS = 15,
    WE_I18N_TITLE_ITEMS = 16,
    WE_I18N_TITLE_TEAMS = 17,
    WE_I18N_TITLE_AWARDS = 18,
    WE_I18N_TITLE_AWARDS_AVAILABLE = 19,
    WE_I18N_TITLE_RECENT = 20,
    WE_I18N_TITLE_BANNED = 21,
    WE_I18N_PLAYER_AMBIGUOUS = 22,
    WE_I18N_ITEM_AMBIGUOUS = 23,
    WE_I18N_ITEM_NOT_FOUND = 24,
    WE_I18N_TEAM_AMBIGUOUS = 25,
    WE_I18N_TEAM_NOT_FOUND = 26,
    WE_I18N_KICK_USAGE = 27,
    WE_I18N_KICK_DONE = 28,
    WE_I18N_KICK_NOTIFY = 29,
    WE_I18N_BAN_USAGE = 30,
    WE_I18N_BAN_DONE = 31,
    WE_I18N_BAN_FULL = 32,
    WE_I18N_STORAGE_FAILED = 33,
    WE_I18N_BAN_NO_STEAM = 34,
    WE_I18N_BAN_NOTIFY = 35,
    WE_I18N_RECENT_DISCONNECTS_NONE = 36,
    WE_I18N_UNBAN_USAGE = 37,
    WE_I18N_UNBAN_NONE = 38,
    WE_I18N_UNBAN_DONE = 39,
    WE_I18N_UNBAN_BAD_INDEX = 40,
    WE_I18N_UNBAN_GONE = 41,
    WE_I18N_WEAPON_GIVE_USAGE = 42,
    WE_I18N_WEAPON_REMOVE_USAGE = 43,
    WE_I18N_WEAPON_STRIP_USAGE = 44,
    WE_I18N_WEAPON_GIVE_DONE = 45,
    WE_I18N_WEAPON_REMOVE_DONE = 46,
    WE_I18N_WEAPON_STRIP_DONE = 47,
    WE_I18N_RESPAWN_USAGE = 48,
    WE_I18N_RESPAWN_DONE = 49,
    WE_I18N_RESPAWN_NOTIFY = 50,
    WE_I18N_RESPAWN_SPECTATOR = 51,
    WE_I18N_CHANGETEAM_USAGE = 52,
    WE_I18N_CHANGETEAM_DONE = 53,
    WE_I18N_CHANGETEAM_NOTIFY = 54,
    WE_I18N_CHANGETEAM_SAME = 55,
    WE_I18N_CHANGETEAM_INVALID = 56,
    WE_I18N_BOTS_FIXED = 57,
    WE_I18N_BOTS_FULL = 58,
    WE_I18N_BOTS_NONE = 59,
    WE_I18N_BOTS_NO_ACTIVE = 60,
    WE_I18N_BOTS_ADDED = 61,
    WE_I18N_BOTS_REMOVED = 62,
    WE_I18N_BOTS_RESPAWN = 63,
    WE_I18N_BOTS_SKILL = 64,
    WE_I18N_BOTS_PERSONALITY = 65,
    WE_I18N_BOTS_DUMMY_ON = 66,
    WE_I18N_BOTS_DUMMY_OFF = 67,
    WE_I18N_AWARDS_DISABLED = 68,
    WE_I18N_AWARDS_NONE = 69,
    WE_I18N_AWARDS_CATALOG_NONE = 70,
    WE_I18N_AWARDS_NO_STEAM = 71,
    WE_I18N_AWARD_GIVE_USAGE = 72,
    WE_I18N_AWARD_GIVE_DONE = 73,
    WE_I18N_AWARD_REMOVE_USAGE = 74,
    WE_I18N_AWARD_REMOVE_DONE = 75,
    WE_I18N_AWARD_REMOVE_NONE = 76,
    WE_I18N_AWARD_UNKNOWN = 77,
    WE_I18N_AWARD_CHAT_GOT = 78,
    WE_I18N_REPORT_DISABLED = 79,
    WE_I18N_REPORT_USAGE = 80,
    WE_I18N_REPORT_REASON_SHORT = 81,
    WE_I18N_REPORT_COOLDOWN = 82,
    WE_I18N_REPORT_FAILED = 83,
    WE_I18N_REPORT_FILED = 84,
    WE_I18N_REPORT_REASON = 85,
    WE_I18N_REPORT_REVIEW = 86,
    WE_I18N_REPORT_DEATH_HINT = 87,
    WE_I18N_REPORT_CHAT = 88,
    WE_I18N_WELCOME = 89,
    WE_I18N_OPANNOUNCE = 90,
    WE_I18N_NICKBAN_WARN1 = 91,
    WE_I18N_NICKBAN_WARN2 = 92,
    WE_I18N_NICKBAN_PUBLIC = 93,
    WE_I18N_NICKBAN_REASON = 94,
    WE_I18N_HELP_COL_COMMAND = 95,
    WE_I18N_HELP_COL_PARAMS = 96,
    WE_I18N_HELP_COL_DESC = 97,
    WE_I18N_HELP_COL_PERM = 98,
    WE_I18N_HELP_PERM_OPERATOR = 99,
    WE_I18N_HELP_PERM_EVERYONE = 100,
    WE_I18N_CMD_HELP_DESC = 101,
    WE_I18N_CMD_AWARDS_DESC = 102,
    WE_I18N_CMD_REPORT_DESC = 103,
    WE_I18N_CMD_USERS_DESC = 104,
    WE_I18N_CMD_KICK_DESC = 105,
    WE_I18N_CMD_BAN_DESC = 106,
    WE_I18N_CMD_UNBAN_DESC = 107,
    WE_I18N_CMD_WEAPON_GIVE_DESC = 108,
    WE_I18N_CMD_WEAPON_REMOVE_DESC = 109,
    WE_I18N_CMD_WEAPON_STRIP_DESC = 110,
    WE_I18N_CMD_RESPAWN_DESC = 111,
    WE_I18N_CMD_CHANGETEAM_DESC = 112,
    WE_I18N_CMD_AWARD_GIVE_DESC = 113,
    WE_I18N_CMD_AWARD_REMOVE_DESC = 114,
    WE_I18N_CMD_ADMIN_DESC = 115,
    WE_I18N_CMD_STATS_DESC = 116,
    WE_I18N_CMD_VOTE_DESC = 117,
    WE_I18N_COL_ID = 118,
    WE_I18N_COL_NAME = 119,
    WE_I18N_COL_CLAN = 120,
    WE_I18N_COL_TEAM = 121,
    WE_I18N_COL_SCORE = 122,
    WE_I18N_COL_FRAGS = 123,
    WE_I18N_COL_STEAMID = 124,
    WE_I18N_COL_SLUG = 125,
    WE_I18N_COL_COUNT = 126,
    WE_I18N_COL_AWARD = 127,
    WE_I18N_COL_DESCRIPTION = 128,
    WE_I18N_COL_LIMIT = 129,
    WE_I18N_COL_ID_LOWER = 130,
    WE_I18N_UNKNOWN = 131,
    WE_I18N_NO_STEAM_LABEL = 132,
    WE_I18N_UI_MENU = 133,
    WE_I18N_UI_ENTRY_ONE = 134,
    WE_I18N_UI_ENTRY_MANY = 135,
    WE_I18N_UI_PAGE_SUFFIX = 136,
    WE_I18N_UI_PREV_PAGE = 137,
    WE_I18N_UI_NEXT_PAGE = 138,
    WE_I18N_UI_BACK = 139,
    WE_I18N_UI_UNAVAILABLE = 140,
    WE_I18N_UI_ACTION_EXPIRED = 141,
    WE_I18N_UI_ACTION_DENIED = 142,
    WE_I18N_ADMIN_TITLE = 143,
    WE_I18N_ADMIN_PLAYERS = 144,
    WE_I18N_ADMIN_BOTS = 145,
    WE_I18N_ADMIN_BANNED_PLAYERS = 146,
    WE_I18N_ADMIN_ADMINS = 147,
    WE_I18N_ADMIN_SETTINGS = 148,
    WE_I18N_ADMIN_BANS = 149,
    WE_I18N_ADMIN_OWNER = 150,
    WE_I18N_ADMIN_MANAGE_ADMINS = 151,
    WE_I18N_ADMIN_ADD_ADMIN = 152,
    WE_I18N_ADMIN_PLAYER_UNAVAILABLE = 153,
    WE_I18N_ADMIN_ADD_ADMIN_TITLE = 154,
    WE_I18N_ADMIN_LOCAL_ADMIN = 155,
    WE_I18N_ADMIN_GLOBAL_ADMIN = 156,
    WE_I18N_ADMIN_RESPAWN = 157,
    WE_I18N_ADMIN_STRIP = 158,
    WE_I18N_ADMIN_CHANGE_TEAM = 159,
    WE_I18N_ADMIN_GIVE_WEAPON = 160,
    WE_I18N_ADMIN_REMOVE_WEAPON = 161,
    WE_I18N_ADMIN_GIVE_AWARD = 162,
    WE_I18N_ADMIN_REMOVE_AWARD = 163,
    WE_I18N_ADMIN_KICK = 164,
    WE_I18N_ADMIN_BAN = 165,
    WE_I18N_ADMIN_TEAM_FOR = 166,
    WE_I18N_ADMIN_WEAPON = 167,
    WE_I18N_ADMIN_AWARD = 168,
    WE_I18N_ADMIN_UNBAN_TITLE = 169,
    WE_I18N_ADMIN_CONFIRM_UNBAN = 170,
    WE_I18N_ADMIN_BAN_UNAVAILABLE = 171,
    WE_I18N_ADMIN_CANCEL = 172,
    WE_I18N_ADMIN_BAN_TITLE = 173,
    WE_I18N_ADMIN_CONFIRM_BAN = 174,
    WE_I18N_ADMIN_KICK_TITLE = 175,
    WE_I18N_ADMIN_CONFIRM_KICK = 176,
    WE_I18N_ADMIN_ADD_ADMIN_CONFIRM = 177,
    WE_I18N_ADMIN_CONFIRM_ADD = 178,
    WE_I18N_ADMIN_ADMIN_UNAVAILABLE = 179,
    WE_I18N_ADMIN_REMOVE_ADMIN_CONFIRM = 180,
    WE_I18N_ADMIN_CONFIRM_REMOVE = 181,
    WE_I18N_ADMIN_OWNER_TITLE = 182,
    WE_I18N_ADMIN_BOTS_TITLE_CONTROLLED = 183,
    WE_I18N_ADMIN_BOTS_TITLE = 184,
    WE_I18N_ADMIN_ADD_BOT = 185,
    WE_I18N_ADMIN_REMOVE_BOT = 186,
    WE_I18N_ADMIN_RESPAWN_BOTS = 187,
    WE_I18N_ADMIN_DIFFICULTY = 188,
    WE_I18N_ADMIN_PERSONALITY = 189,
    WE_I18N_ADMIN_DUMMY = 190,
    WE_I18N_ADMIN_BOT_DIFFICULTY_NEXT = 191,
    WE_I18N_ADMIN_BOT_DIFFICULTY = 192,
    WE_I18N_ADMIN_CURRENT = 193,
    WE_I18N_ADMIN_BOT_PERSONALITY = 194,
    WE_I18N_ADMIN_NO_BOTS_RESPAWN = 195,
    WE_I18N_ADMIN_RESPAWN_BOTS_TITLE = 196,
    WE_I18N_ADMIN_CONFIRM_RESPAWN = 197,
    WE_I18N_ADMIN_TARGET_DISCONNECTED = 198,
    WE_I18N_ADMIN_GLOBAL = 199,
    WE_I18N_ADMIN_LOCAL = 200,
    WE_I18N_ADMIN_OWNER_TAG = 201,
    WE_I18N_ADMIN_SCOPE_GLOBAL = 202,
    WE_I18N_ADMIN_SCOPE_LOCAL = 203,
    WE_I18N_ADMIN_REASON = 204,
    WE_I18N_ADMIN_SETTING_UNAVAILABLE = 205,
    WE_I18N_ADMIN_TURN_OFF = 206,
    WE_I18N_ADMIN_TURN_ON = 207,
    WE_I18N_ADMIN_RESET_DEFAULT = 208,
    WE_I18N_ADMIN_DECREASE = 209,
    WE_I18N_ADMIN_INCREASE = 210,
    WE_I18N_ADMIN_CLEAR = 211,
    WE_I18N_ADMIN_ON = 212,
    WE_I18N_ADMIN_OFF = 213,
    WE_I18N_ADMIN_EMPTY = 214,
    WE_I18N_ADMIN_LANGUAGE_EN = 215,
    WE_I18N_ADMIN_LANGUAGE_DE = 216,
    WE_I18N_SETTING_ENABLED = 217,
    WE_I18N_SETTING_DEBUG = 218,
    WE_I18N_SETTING_PAGE_SIZE = 219,
    WE_I18N_SETTING_BANLIST = 220,
    WE_I18N_SETTING_WEAPON = 221,
    WE_I18N_SETTING_RESPAWN = 222,
    WE_I18N_SETTING_CHANGETEAM = 223,
    WE_I18N_SETTING_AWARDS = 224,
    WE_I18N_SETTING_AWARD_CENTER = 225,
    WE_I18N_SETTING_AWARD_CHAT = 226,
    WE_I18N_SETTING_STATS = 227,
    WE_I18N_SETTING_STATS_MIN_PLAYERS = 228,
    WE_I18N_SETTING_STATS_INCLUDE_BOTS = 229,
    WE_I18N_SETTING_STATS_RETENTION = 230,
    WE_I18N_SETTING_REPORT = 231,
    WE_I18N_SETTING_WELCOME = 232,
    WE_I18N_SETTING_OPANNOUNCE = 233,
    WE_I18N_SETTING_CLAN = 234,
    WE_I18N_SETTING_CLAN_TAG = 235,
    WE_I18N_SETTING_CLAN_RESERVED = 236,
    WE_I18N_SETTING_NICKBAN = 237,
    WE_I18N_SETTING_STARTMAP = 238,
    WE_I18N_SETTING_STARTMAP_LIST = 239,
    WE_I18N_SETTING_MAPVOTE = 240,
    WE_I18N_SETTING_MAPVOTE_LIST = 241,
    WE_I18N_SETTING_MAPVOTE_TIME = 242,
    WE_I18N_SETTING_MAPVOTE_MIN_PLAYERS = 243,
    WE_I18N_SETTING_MAPVOTE_CANDIDATES = 244,
    WE_I18N_SETTING_MAPVOTE_STRICT = 245,
    WE_I18N_SETTING_LANGUAGE = 246,
    WE_I18N_BOT_SKILL_EASY = 247,
    WE_I18N_BOT_SKILL_MEDIUM = 248,
    WE_I18N_BOT_SKILL_HARD = 249,
    WE_I18N_BOT_UNKNOWN = 250,
    WE_I18N_BOT_RANDOM = 251,
    WE_I18N_AWARDS_CATALOG_ISSUES = 252,
    WE_I18N_AWARD_GRANTED_CENTER = 253,
    WE_I18N_AWARD_REMOVED = 254,
    WE_I18N_AWARD_REMOVED_LAST = 255,
    WE_I18N_AWARD_LIMIT_ONCE = 256,
    WE_I18N_AWARD_LIMIT_ROUND = 257,
    WE_I18N_AWARD_LIMIT_SESSION = 258,
    WE_I18N_AWARD_LIMIT_HOUR = 259,
    WE_I18N_AWARD_LIMIT_DAY = 260,
    WE_I18N_AWARD_LIMIT_WEEK = 261,
    WE_I18N_AWARD_LIMIT_MONTH = 262,
    WE_I18N_AWARD_LIMIT_ALWAYS = 263,
    WE_I18N_MAPVOTE_ENDED = 264,
    WE_I18N_MAPVOTE_NOT_ELIGIBLE = 265,
    WE_I18N_MAPVOTE_IN_PROGRESS = 266,
    WE_I18N_MAPVOTE_ANNOUNCE_START = 267,
    WE_I18N_MAPVOTE_NO_VOTES = 268,
    WE_I18N_MAPVOTE_WINNER = 269,
    WE_I18N_MAPVOTE_TITLE = 270,
    WE_I18N_MAPVOTE_VOTES_ONE = 271,
    WE_I18N_MAPVOTE_VOTES_MANY = 272,
    WE_I18N_MAPVOTE_YOURS = 273,
    WE_I18N_MAPVOTE_REFRESH = 274,
    WE_I18N_MAPVOTE_CHANGED = 275,
    WE_I18N_MAPVOTE_VOTED = 276,
    WE_I18N_MAPVOTE_CANCELLED_STATE = 277,
    WE_I18N_MAPVOTE_CANCELLED_DISABLED = 278,
    WE_I18N_MAPVOTE_ALREADY = 279,
    WE_I18N_MAPVOTE_DISABLED = 280,
    WE_I18N_MAPVOTE_NONE = 281,
    WE_I18N_MAPVOTE_PREFIX = 282,
    WE_I18N_STATS_USAGE = 283,
    WE_I18N_STATS_UNKNOWN = 284,
    WE_I18N_STATS_SERVER_TOTALS = 285,
    WE_I18N_STATS_GLOBAL_TITLE = 286,
    WE_I18N_STATS_NO_DATA = 287,
    WE_I18N_STATS_NO_PLAYERS_PAGE = 288,
    WE_I18N_STATS_COL_PLAYER = 289,
    WE_I18N_STATS_COL_RATING = 290,
    WE_I18N_STATS_COL_GAMES = 291,
    WE_I18N_STATS_COL_WLD = 292,
    WE_I18N_STATS_COL_WINPCT = 293,
    WE_I18N_STATS_COL_KD = 294,
    WE_I18N_STATS_COL_STATUS = 295,
    WE_I18N_STATS_LIVE = 296,
    WE_I18N_STATS_PAGE_FOOTER = 297,
    WE_I18N_STATS_NEXT = 298,
    WE_I18N_STATS_PAGE_SUFFIX_MODE = 299,
    WE_I18N_STATS_PAGE_SUFFIX_SCOPE = 300,
    WE_I18N_STATS_OVERVIEW_NONE = 301,
    WE_I18N_STATS_OVERVIEW = 302,
    WE_I18N_STATS_NO_PLAYER_SCOPE = 303,
    WE_I18N_STATS_TITLE = 304,
    WE_I18N_STATS_DETAIL_SCOPE = 305,
    WE_I18N_STATS_PROVISIONAL = 306,
    WE_I18N_STATS_COL_STAT = 307,
    WE_I18N_STATS_COL_TOTAL = 308,
    WE_I18N_STATS_SESSIONS = 309,
    WE_I18N_STATS_RECORD = 310,
    WE_I18N_STATS_WIN_RATE = 311,
    WE_I18N_STATS_PLAYTIME = 312,
    WE_I18N_STATS_ALIVE_TIME = 313,
    WE_I18N_STATS_SPAWNS = 314,
    WE_I18N_STATS_SCORE = 315,
    WE_I18N_STATS_KILLS = 316,
    WE_I18N_STATS_DEATHS = 317,
    WE_I18N_STATS_SUICIDES_WORLD = 318,
    WE_I18N_STATS_TEAM_KILLS_DEATHS = 319,
    WE_I18N_STATS_DAMAGE_DEALT = 320,
    WE_I18N_STATS_DAMAGE_TAKEN = 321,
    WE_I18N_STATS_DAMAGE_PER_MIN = 322,
    WE_I18N_STATS_TEAM_DAMAGE = 323,
    WE_I18N_STATS_SELF_DAMAGE = 324,
    WE_I18N_STATS_SHOTS_HITS_ACC = 325,
    WE_I18N_STATS_DIRECT_AIR = 326,
    WE_I18N_STATS_HEALTH_ARMOR = 327,
    WE_I18N_STATS_AWARDS = 328,
    WE_I18N_STATS_MODE_STAT = 329,
    WE_I18N_STATS_TOTAL = 330,
    WE_I18N_STATS_ROUND_WINS = 331,
    WE_I18N_STATS_BOMB_PICKUPS = 332,
    WE_I18N_STATS_BOMB_PLANTS = 333,
    WE_I18N_STATS_BOMB_DEFUSES = 334,
    WE_I18N_STATS_FLAG_CAPTURES = 335,
    WE_I18N_STATS_FLAG_STEALS = 336,
    WE_I18N_STATS_FLAG_RECOVERIES = 337,
    WE_I18N_STATS_FLAG_CARRIER_KILLS = 338,
    WE_I18N_STATS_RACE_FINISHES = 339,
    WE_I18N_STATS_COL_WEAPON = 340,
    WE_I18N_STATS_COL_SHOTS = 341,
    WE_I18N_STATS_COL_HITS = 342,
    WE_I18N_STATS_COL_ACCURACY = 343,
    WE_I18N_STATS_COL_DAMAGE = 344,
    WE_I18N_STATS_RACE_MAP = 345,
    WE_I18N_STATS_PERSONAL_BEST = 346,
    WE_I18N_STATS_SET = 347,
    WE_I18N_STATS_DATE = 348,
    WE_I18N_STATS_RESULT = 349,
    WE_I18N_STATS_MAP = 350,
    WE_I18N_STATS_RACE_TITLE = 351,
    WE_I18N_STATS_NO_RACE = 352,
    WE_I18N_STATS_COL_BEST_TIME = 353,
    WE_I18N_STATS_RACE_NEXT = 354,
    WE_I18N_STATS_DISABLED = 355,
    WE_I18N_STATS_NO_OWN = 356,
    WE_I18N_STATS_NO_STEAMID = 357,
    WE_I18N_STATS_RANK_MISSING = 358,
    WE_I18N_STATS_RANK_HINT = 359,
    WE_I18N_STATS_NO_MATCH = 360,
    WE_I18N_STATS_AMBIGUOUS = 361,
    WE_I18N_STATS_RESULT_WIN = 362,
    WE_I18N_STATS_RESULT_LOSS = 363,
    WE_I18N_STATS_RESULT_DRAW = 364,
    WE_I18N_STATS_OVERALL = 365,
    WE_I18N_STATS_PERIOD = 366,
    WE_I18N_STATS_PERIOD_RANGE = 367,
    WE_I18N_STATS_AMMO = 368,
    WE_I18N_CMD_SETTINGS_DESC = 369,
    WE_I18N_SETTINGS_TITLE = 370,
    WE_I18N_SETTINGS_UPDATED = 371,
    WE_I18N_SETTINGS_DEFAULT_LANGUAGE = 372,
    WE_I18N_SETTINGS_USE_DEFAULT = 373,
    WE_I18N_COUNT = 374
};

String[] weI18nEn;
String[] weI18nDe;
bool weI18nReady = false;

void WE_I18n_Add( WE_I18nKey key, const String &in en, const String &in de )
{
    int index = int( key );
    if ( index < 0 || index >= int( WE_I18N_COUNT ) )
        return;
    weI18nEn[index] = en;
    weI18nDe[index] = de;
}

void WE_I18n_Init()
{
    if ( weI18nReady )
        return;
    weI18nReady = true;
    weI18nEn.resize( uint( WE_I18N_COUNT ) );
    weI18nDe.resize( uint( WE_I18N_COUNT ) );
    for ( uint i = 0; i < weI18nEn.length(); i++ )
    {
        weI18nEn[i] = "";
        weI18nDe[i] = "";
    }

    WE_I18n_Add( WE_I18N_ADMIN_REQUIRED, "Operator privileges required.", "Operatorrechte erforderlich." );
    WE_I18n_Add( WE_I18N_ADMIN_GRANTED, "Admin permissions granted.", "Adminrechte gewährt." );
    WE_I18n_Add( WE_I18N_ADMIN_REMOVED, "Admin permissions removed.", "Adminrechte entfernt." );
    WE_I18n_Add( WE_I18N_ADMIN_FULL, "Admin list is full.", "Die Adminliste ist voll." );
    WE_I18n_Add( WE_I18N_ADMIN_EXISTS, "Player is already an admin.", "Der Spieler ist bereits Admin." );
    WE_I18n_Add( WE_I18N_ADMIN_MISSING, "That admin is no longer present.", "Dieser Admin ist nicht mehr vorhanden." );
    WE_I18n_Add( WE_I18N_ADMIN_NO_STEAM, "Target has no steam_id (ignored).", "Ziel hat keine steam_id (ignoriert)." );
    WE_I18n_Add( WE_I18N_SETTING_UPDATED, "Setting updated for this server session.", "Einstellung für diese Serversitzung aktualisiert." );
    WE_I18n_Add( WE_I18N_NO_SELF, "You cannot do that to yourself.", "Das kannst du nicht mit dir selbst machen." );
    WE_I18n_Add( WE_I18N_BAN_DISABLED, "Ban list disabled (we_feature_banlist 0).", "Bannliste deaktiviert (we_feature_banlist 0)." );
    WE_I18n_Add( WE_I18N_WEAPON_DISABLED, "Weapon feature disabled (we_feature_weapon 0).", "Waffen-Funktion deaktiviert (we_feature_weapon 0)." );
    WE_I18n_Add( WE_I18N_RESPAWN_DISABLED, "Respawn feature disabled (we_feature_respawn 0).", "Respawn-Funktion deaktiviert (we_feature_respawn 0)." );
    WE_I18n_Add( WE_I18N_CHANGETEAM_DISABLED, "Changeteam feature disabled (we_feature_changeteam 0).", "Teamwechsel-Funktion deaktiviert (we_feature_changeteam 0)." );
    WE_I18n_Add( WE_I18N_NO_REASON, "no reason given", "kein Grund angegeben" );
    WE_I18n_Add( WE_I18N_TITLE_COMMANDS, "Commands:", "Befehle:" );
    WE_I18n_Add( WE_I18N_TITLE_PLAYERS, "Players:", "Spieler:" );
    WE_I18n_Add( WE_I18N_TITLE_ITEMS, "Items:", "Gegenstände:" );
    WE_I18n_Add( WE_I18N_TITLE_TEAMS, "Teams:", "Teams:" );
    WE_I18n_Add( WE_I18N_TITLE_AWARDS, "Your awards:", "Deine Auszeichnungen:" );
    WE_I18n_Add( WE_I18N_TITLE_AWARDS_AVAILABLE, "Available awards:", "Verfügbare Auszeichnungen:" );
    WE_I18n_Add( WE_I18N_TITLE_RECENT, "Recently disconnected:", "Zuletzt getrennt:" );
    WE_I18n_Add( WE_I18N_TITLE_BANNED, "Banned players:", "Gebannte Spieler:" );
    WE_I18n_Add( WE_I18N_PLAYER_AMBIGUOUS, "Ambiguous player (matches more than one). Be more specific.", "Mehrdeutiger Spieler (mehr als ein Treffer). Sei genauer." );
    WE_I18n_Add( WE_I18N_ITEM_AMBIGUOUS, "Ambiguous item (matches more than one). Be more specific.", "Mehrdeutiges Item (mehr als ein Treffer). Sei genauer." );
    WE_I18n_Add( WE_I18N_ITEM_NOT_FOUND, "Unknown item.", "Unbekanntes Item." );
    WE_I18n_Add( WE_I18N_TEAM_AMBIGUOUS, "Ambiguous team (matches more than one). Be more specific.", "Mehrdeutiges Team (mehr als ein Treffer). Sei genauer." );
    WE_I18n_Add( WE_I18N_TEAM_NOT_FOUND, "Unknown team.", "Unbekanntes Team." );
    WE_I18n_Add( WE_I18N_KICK_USAGE, "usage: we_kick <userid> [reason]", "Verwendung: we_kick <userid> [Grund]" );
    WE_I18n_Add( WE_I18N_KICK_DONE, "Kicked.", "Gekickt." );
    WE_I18n_Add( WE_I18N_KICK_NOTIFY, "You were kicked. Reason: {0}", "Du wurdest gekickt. Grund: {0}" );
    WE_I18n_Add( WE_I18N_BAN_USAGE, "usage: we_ban <userid|name|steam_id> [reason]", "Verwendung: we_ban <userid|name|steam_id> [Grund]" );
    WE_I18n_Add( WE_I18N_BAN_DONE, "Banned.", "Gebannt." );
    WE_I18n_Add( WE_I18N_BAN_FULL, "Ban list is full.", "Die Bannliste ist voll." );
    WE_I18n_Add( WE_I18N_STORAGE_FAILED, "Could not save data (try again).", "Daten konnten nicht gespeichert werden (versuche es erneut)." );
    WE_I18n_Add( WE_I18N_BAN_NO_STEAM, "Target has no steam_id (ignored).", "Ziel hat keine steam_id (ignoriert)." );
    WE_I18n_Add( WE_I18N_BAN_NOTIFY, "You were banned. Reason: {0}", "Du wurdest gebannt. Grund: {0}" );
    WE_I18n_Add( WE_I18N_RECENT_DISCONNECTS_NONE, "No recent disconnects.", "Keine kürzlichen Trennungen." );
    WE_I18n_Add( WE_I18N_UNBAN_USAGE, "usage: we_unban <index>", "Verwendung: we_unban <index>" );
    WE_I18n_Add( WE_I18N_UNBAN_NONE, "No players banned.", "Keine Spieler gebannt." );
    WE_I18n_Add( WE_I18N_UNBAN_DONE, "Unbanned.", "Entbannt." );
    WE_I18n_Add( WE_I18N_UNBAN_BAD_INDEX, "Invalid ban index.", "Ungültiger Bann-Index." );
    WE_I18n_Add( WE_I18N_UNBAN_GONE, "That ban is no longer present.", "Dieser Bann ist nicht mehr vorhanden." );
    WE_I18n_Add( WE_I18N_WEAPON_GIVE_USAGE, "usage: we_weaponGive <userid> <weaponid>", "Verwendung: we_weaponGive <userid> <weaponid>" );
    WE_I18n_Add( WE_I18N_WEAPON_REMOVE_USAGE, "usage: we_weaponRemove <userid> <weaponid>", "Verwendung: we_weaponRemove <userid> <weaponid>" );
    WE_I18n_Add( WE_I18N_WEAPON_STRIP_USAGE, "usage: we_weaponStrip <userid>", "Verwendung: we_weaponStrip <userid>" );
    WE_I18n_Add( WE_I18N_WEAPON_GIVE_DONE, "Gave item.", "Item gegeben." );
    WE_I18n_Add( WE_I18N_WEAPON_REMOVE_DONE, "Removed item.", "Item entfernt." );
    WE_I18n_Add( WE_I18N_WEAPON_STRIP_DONE, "Stripped weapons.", "Waffen entfernt." );
    WE_I18n_Add( WE_I18N_RESPAWN_USAGE, "usage: we_respawn <userid>", "Verwendung: we_respawn <userid>" );
    WE_I18n_Add( WE_I18N_RESPAWN_DONE, "Respawned.", "Neu gespawnt." );
    WE_I18n_Add( WE_I18N_RESPAWN_NOTIFY, "You were respawned by an operator.", "Du wurdest von einem Operator neu gespawnt." );
    WE_I18n_Add( WE_I18N_RESPAWN_SPECTATOR, "Cannot respawn a spectator.", "Ein Zuschauer kann nicht neu gespawnt werden." );
    WE_I18n_Add( WE_I18N_CHANGETEAM_USAGE, "usage: we_changeteam <userid> <team>", "Verwendung: we_changeteam <userid> <team>" );
    WE_I18n_Add( WE_I18N_CHANGETEAM_DONE, "Team changed.", "Team gewechselt." );
    WE_I18n_Add( WE_I18N_CHANGETEAM_NOTIFY, "Your team was changed by an operator.", "Dein Team wurde von einem Operator geändert." );
    WE_I18n_Add( WE_I18N_CHANGETEAM_SAME, "Player is already on that team.", "Der Spieler ist bereits in diesem Team." );
    WE_I18n_Add( WE_I18N_CHANGETEAM_INVALID, "Cannot join that team in this gametype.", "Diesem Team kann in diesem Spielmodus nicht beigetreten werden." );
    WE_I18n_Add( WE_I18N_BOTS_FIXED, "Bot count is controlled by the gametype.", "Die Bot-Anzahl wird vom Spielmodus gesteuert." );
    WE_I18n_Add( WE_I18N_BOTS_FULL, "No free player slot for another bot.", "Kein freier Spielerplatz für einen weiteren Bot." );
    WE_I18n_Add( WE_I18N_BOTS_NONE, "No bots to remove.", "Keine Bots zum Entfernen." );
    WE_I18n_Add( WE_I18N_BOTS_NO_ACTIVE, "No bots are active.", "Es sind keine Bots aktiv." );
    WE_I18n_Add( WE_I18N_BOTS_ADDED, "Adding one bot.", "Ein Bot wird hinzugefügt." );
    WE_I18n_Add( WE_I18N_BOTS_REMOVED, "Removing one bot.", "Ein Bot wird entfernt." );
    WE_I18n_Add( WE_I18N_BOTS_RESPAWN, "Respawning bots: {0}.", "Bots werden neu gespawnt: {0}." );
    WE_I18n_Add( WE_I18N_BOTS_SKILL, "Difficulty set to {0}. It applies on the next map.", "Schwierigkeit auf {0} gesetzt. Sie gilt ab der nächsten Karte." );
    WE_I18n_Add( WE_I18N_BOTS_PERSONALITY, "Personality set to {0}. Respawn bots to apply it.", "Persönlichkeit auf {0} gesetzt. Spawne Bots neu, um sie anzuwenden." );
    WE_I18n_Add( WE_I18N_BOTS_DUMMY_ON, "Dummy bots enabled.", "Dummy-Bots aktiviert." );
    WE_I18n_Add( WE_I18N_BOTS_DUMMY_OFF, "Dummy bots disabled.", "Dummy-Bots deaktiviert." );
    WE_I18n_Add( WE_I18N_AWARDS_DISABLED, "Awards feature disabled (we_feature_awards 0).", "Auszeichnungs-Funktion deaktiviert (we_feature_awards 0)." );
    WE_I18n_Add( WE_I18N_AWARDS_NONE, "No awards yet.", "Noch keine Auszeichnungen." );
    WE_I18n_Add( WE_I18N_AWARDS_CATALOG_NONE, "No awards defined.", "Keine Auszeichnungen definiert." );
    WE_I18n_Add( WE_I18N_AWARDS_NO_STEAM, "No steam_id (ignored).", "Keine steam_id (ignoriert)." );
    WE_I18n_Add( WE_I18N_AWARD_GIVE_USAGE, "usage: we_awardGive <userid> <award_id>", "Verwendung: we_awardGive <userid> <award_id>" );
    WE_I18n_Add( WE_I18N_AWARD_GIVE_DONE, "Award granted.", "Auszeichnung vergeben." );
    WE_I18n_Add( WE_I18N_AWARD_REMOVE_USAGE, "usage: we_awardRemove <userid> <award_id>", "Verwendung: we_awardRemove <userid> <award_id>" );
    WE_I18n_Add( WE_I18N_AWARD_REMOVE_DONE, "Award removed.", "Auszeichnung entfernt." );
    WE_I18n_Add( WE_I18N_AWARD_REMOVE_NONE, "Player does not have that award.", "Der Spieler hat diese Auszeichnung nicht." );
    WE_I18n_Add( WE_I18N_AWARD_UNKNOWN, "Unknown award id.", "Unbekannte Auszeichnungs-ID." );
    WE_I18n_Add( WE_I18N_AWARD_CHAT_GOT, "{0} got the award: {1} (x{2})", "{0} hat die Auszeichnung erhalten: {1} (x{2})" );
    WE_I18n_Add( WE_I18N_REPORT_DISABLED, "Report feature disabled (we_feature_report 0).", "Melde-Funktion deaktiviert (we_feature_report 0)." );
    WE_I18n_Add( WE_I18N_REPORT_USAGE, "usage: /report <userid> <reason>", "Verwendung: /report <userid> <Grund>" );
    WE_I18n_Add( WE_I18N_REPORT_REASON_SHORT, "Reason must be at least 3 characters.", "Der Grund muss mindestens 3 Zeichen lang sein." );
    WE_I18n_Add( WE_I18N_REPORT_COOLDOWN, "Please wait before filing another report.", "Bitte warte, bevor du eine weitere Meldung einreichst." );
    WE_I18n_Add( WE_I18N_REPORT_FAILED, "Could not write report (try again).", "Meldung konnte nicht geschrieben werden (versuche es erneut)." );
    WE_I18n_Add( WE_I18N_REPORT_FILED, "Report filed against {0}.", "Meldung gegen {0} eingereicht." );
    WE_I18n_Add( WE_I18N_REPORT_REASON, "Reason: {0}", "Grund: {0}" );
    WE_I18n_Add( WE_I18N_REPORT_REVIEW, "An admin will review it.", "Ein Admin wird sie prüfen." );
    WE_I18n_Add( WE_I18N_REPORT_DEATH_HINT, "Type {0} into the console to report {1}", "Gib {0} in die Konsole ein, um {1} zu melden" );
    WE_I18n_Add( WE_I18N_REPORT_CHAT, "{0} reported {1} for {2}", "{0} hat {1} wegen {2} gemeldet" );
    WE_I18n_Add( WE_I18N_WELCOME, "Hey {0}, type {1} into the console", "Hey {0}, gib {1} in die Konsole ein" );
    WE_I18n_Add( WE_I18N_OPANNOUNCE, "{0} is an operator", "{0} ist Operator" );
    WE_I18n_Add( WE_I18N_NICKBAN_WARN1, "Changing your name too often will get you banned.", "Zu häufige Namensänderungen führen zu einem Ban." );
    WE_I18n_Add( WE_I18N_NICKBAN_WARN2, "One more name change will get you banned.", "Eine weitere Namensänderung führt zu einem Ban." );
    WE_I18n_Add( WE_I18N_NICKBAN_PUBLIC, "{0} was banned for changing name too often.", "{0} wurde wegen zu häufiger Namensänderungen gebannt." );
    WE_I18n_Add( WE_I18N_NICKBAN_REASON, "name change spam", "Namensänderungs-Spam" );
    WE_I18n_Add( WE_I18N_HELP_COL_COMMAND, "Command", "Befehl" );
    WE_I18n_Add( WE_I18N_HELP_COL_PARAMS, "Parameters", "Parameter" );
    WE_I18n_Add( WE_I18N_HELP_COL_DESC, "Description", "Beschreibung" );
    WE_I18n_Add( WE_I18N_HELP_COL_PERM, "Permission", "Berechtigung" );
    WE_I18n_Add( WE_I18N_HELP_PERM_OPERATOR, "operator", "Operator" );
    WE_I18n_Add( WE_I18N_HELP_PERM_EVERYONE, "everyone", "alle" );
    WE_I18n_Add( WE_I18N_CMD_HELP_DESC, "List commands", "Befehle auflisten" );
    WE_I18n_Add( WE_I18N_CMD_AWARDS_DESC, "List available awards and your counts", "Verfügbare Auszeichnungen und deine Zähler auflisten" );
    WE_I18n_Add( WE_I18N_CMD_REPORT_DESC, "File a player report", "Spieler melden" );
    WE_I18n_Add( WE_I18N_CMD_USERS_DESC, "List connected players", "Verbundene Spieler auflisten" );
    WE_I18n_Add( WE_I18N_CMD_KICK_DESC, "Kick a player", "Spieler kicken" );
    WE_I18n_Add( WE_I18N_CMD_BAN_DESC, "Ban a player", "Spieler bannen" );
    WE_I18n_Add( WE_I18N_CMD_UNBAN_DESC, "Unban a player", "Spieler entbannen" );
    WE_I18n_Add( WE_I18N_CMD_WEAPON_GIVE_DESC, "Give an item", "Item geben" );
    WE_I18n_Add( WE_I18N_CMD_WEAPON_REMOVE_DESC, "Remove an item", "Item entfernen" );
    WE_I18n_Add( WE_I18N_CMD_WEAPON_STRIP_DESC, "Strip all weapons and ammo", "Alle Waffen und Munition entfernen" );
    WE_I18n_Add( WE_I18N_CMD_RESPAWN_DESC, "Force-respawn a player", "Spieler zwangsweise neu spawnen" );
    WE_I18n_Add( WE_I18N_CMD_CHANGETEAM_DESC, "Move player to a team", "Spieler in ein Team verschieben" );
    WE_I18n_Add( WE_I18N_CMD_AWARD_GIVE_DESC, "Grant a catalog award", "Katalog-Auszeichnung vergeben" );
    WE_I18n_Add( WE_I18N_CMD_AWARD_REMOVE_DESC, "Remove one award count", "Einen Auszeichnungszähler entfernen" );
    WE_I18n_Add( WE_I18N_CMD_ADMIN_DESC, "Open the operator menu", "Operatormenü öffnen" );
    WE_I18n_Add( WE_I18N_CMD_STATS_DESC, "Show global, player, and race statistics", "Globale, Spieler- und Rennstatistiken anzeigen" );
    WE_I18n_Add( WE_I18N_CMD_VOTE_DESC, "Open the active map vote", "Aktive Kartenabstimmung öffnen" );
    WE_I18n_Add( WE_I18N_COL_ID, "#ID", "#ID" );
    WE_I18n_Add( WE_I18N_COL_NAME, "Name", "Name" );
    WE_I18n_Add( WE_I18N_COL_CLAN, "Clan", "Clan" );
    WE_I18n_Add( WE_I18N_COL_TEAM, "Team", "Team" );
    WE_I18n_Add( WE_I18N_COL_SCORE, "Score", "Punkte" );
    WE_I18n_Add( WE_I18N_COL_FRAGS, "Frags", "Frags" );
    WE_I18n_Add( WE_I18N_COL_STEAMID, "SteamID", "SteamID" );
    WE_I18n_Add( WE_I18N_COL_SLUG, "Slug", "Slug" );
    WE_I18n_Add( WE_I18N_COL_COUNT, "#Count", "#Anzahl" );
    WE_I18n_Add( WE_I18N_COL_AWARD, "Award", "Auszeichnung" );
    WE_I18n_Add( WE_I18N_COL_DESCRIPTION, "Description", "Beschreibung" );
    WE_I18n_Add( WE_I18N_COL_LIMIT, "Limit", "Limit" );
    WE_I18n_Add( WE_I18N_COL_ID_LOWER, "#Id", "#Id" );
    WE_I18n_Add( WE_I18N_UNKNOWN, "(unknown)", "(unbekannt)" );
    WE_I18n_Add( WE_I18N_NO_STEAM_LABEL, "[no steam_id]", "[keine steam_id]" );
    WE_I18n_Add( WE_I18N_UI_MENU, "Menu", "Menü" );
    WE_I18n_Add( WE_I18N_UI_ENTRY_ONE, "{0} entry", "{0} Eintrag" );
    WE_I18n_Add( WE_I18N_UI_ENTRY_MANY, "{0} entries", "{0} Einträge" );
    WE_I18n_Add( WE_I18N_UI_PAGE_SUFFIX, ", page {0}/{1}", ", Seite {0}/{1}" );
    WE_I18n_Add( WE_I18N_UI_PREV_PAGE, "Previous page", "Vorherige Seite" );
    WE_I18n_Add( WE_I18N_UI_NEXT_PAGE, "Next page", "Nächste Seite" );
    WE_I18n_Add( WE_I18N_UI_BACK, "Back", "Zurück" );
    WE_I18n_Add( WE_I18N_UI_UNAVAILABLE, "Menus are temporarily unavailable.", "Menüs sind vorübergehend nicht verfügbar." );
    WE_I18n_Add( WE_I18N_UI_ACTION_EXPIRED, "Menu action expired. Reopen the menu from its command.", "Menüaktion abgelaufen. Öffne das Menü erneut über seinen Befehl." );
    WE_I18n_Add( WE_I18N_UI_ACTION_DENIED, "You do not have permission to use this menu.", "Du hast keine Berechtigung, dieses Menü zu verwenden." );
    WE_I18n_Add( WE_I18N_ADMIN_TITLE, "Admin", "Admin" );
    WE_I18n_Add( WE_I18N_ADMIN_PLAYERS, "Players", "Spieler" );
    WE_I18n_Add( WE_I18N_ADMIN_BOTS, "Bots", "Bots" );
    WE_I18n_Add( WE_I18N_ADMIN_BANNED_PLAYERS, "Banned players", "Gebannte Spieler" );
    WE_I18n_Add( WE_I18N_ADMIN_ADMINS, "Admins", "Admins" );
    WE_I18n_Add( WE_I18N_ADMIN_SETTINGS, "Settings", "Einstellungen" );
    WE_I18n_Add( WE_I18N_ADMIN_BANS, "Bans", "Gebannte" );
    WE_I18n_Add( WE_I18N_ADMIN_OWNER, "Owner", "Inhaber" );
    WE_I18n_Add( WE_I18N_ADMIN_MANAGE_ADMINS, "Manage admins", "Admins verwalten" );
    WE_I18n_Add( WE_I18N_ADMIN_ADD_ADMIN, "Add admin", "Admin hinzufügen" );
    WE_I18n_Add( WE_I18N_ADMIN_PLAYER_UNAVAILABLE, "Player unavailable", "Spieler nicht verfügbar" );
    WE_I18n_Add( WE_I18N_ADMIN_ADD_ADMIN_TITLE, "Add admin {0}", "Admin {0} hinzufügen" );
    WE_I18n_Add( WE_I18N_ADMIN_LOCAL_ADMIN, "Local admin", "Lokaler Admin" );
    WE_I18n_Add( WE_I18N_ADMIN_GLOBAL_ADMIN, "Global admin", "Globaler Admin" );
    WE_I18n_Add( WE_I18N_ADMIN_RESPAWN, "Respawn", "Respawn" );
    WE_I18n_Add( WE_I18N_ADMIN_STRIP, "Strip weapons and ammo", "Waffen und Munition entfernen" );
    WE_I18n_Add( WE_I18N_ADMIN_CHANGE_TEAM, "Change team", "Team wechseln" );
    WE_I18n_Add( WE_I18N_ADMIN_GIVE_WEAPON, "Give weapon", "Waffe geben" );
    WE_I18n_Add( WE_I18N_ADMIN_REMOVE_WEAPON, "Remove weapon", "Waffe entfernen" );
    WE_I18n_Add( WE_I18N_ADMIN_GIVE_AWARD, "Give award", "Auszeichnung geben" );
    WE_I18n_Add( WE_I18N_ADMIN_REMOVE_AWARD, "Remove award", "Auszeichnung entfernen" );
    WE_I18n_Add( WE_I18N_ADMIN_KICK, "Kick", "Kicken" );
    WE_I18n_Add( WE_I18N_ADMIN_BAN, "Ban", "Bannen" );
    WE_I18n_Add( WE_I18N_ADMIN_TEAM_FOR, "Team for {0}", "Team für {0}" );
    WE_I18n_Add( WE_I18N_ADMIN_WEAPON, "Weapon", "Waffe" );
    WE_I18n_Add( WE_I18N_ADMIN_AWARD, "Award", "Auszeichnung" );
    WE_I18n_Add( WE_I18N_ADMIN_UNBAN_TITLE, "Unban {0}?", "{0} entbannen?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_UNBAN, "Confirm unban", "Entbannen bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_BAN_UNAVAILABLE, "Ban unavailable", "Bann nicht verfügbar" );
    WE_I18n_Add( WE_I18N_ADMIN_CANCEL, "Cancel", "Abbrechen" );
    WE_I18n_Add( WE_I18N_ADMIN_BAN_TITLE, "Ban {0}?", "{0} bannen?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_BAN, "Confirm ban", "Bannen bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_KICK_TITLE, "Kick {0}?", "{0} kicken?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_KICK, "Confirm kick", "Kicken bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_ADD_ADMIN_CONFIRM, "Add {0} admin {1}?", "{0} Admin {1} hinzufügen?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_ADD, "Confirm add", "Hinzufügen bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_ADMIN_UNAVAILABLE, "Admin unavailable", "Admin nicht verfügbar" );
    WE_I18n_Add( WE_I18N_ADMIN_REMOVE_ADMIN_CONFIRM, "Remove {0} admin {1}?", "{0} Admin {1} entfernen?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_REMOVE, "Confirm remove", "Entfernen bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_OWNER_TITLE, "Owner: {0}", "Inhaber: {0}" );
    WE_I18n_Add( WE_I18N_ADMIN_BOTS_TITLE_CONTROLLED, "Bots {0} (gametype-controlled)", "Bots {0} (vom Spielmodus gesteuert)" );
    WE_I18n_Add( WE_I18N_ADMIN_BOTS_TITLE, "Bots {0} active, {1} requested", "Bots {0} aktiv, {1} angefordert" );
    WE_I18n_Add( WE_I18N_ADMIN_ADD_BOT, "Add bot", "Bot hinzufügen" );
    WE_I18n_Add( WE_I18N_ADMIN_REMOVE_BOT, "Remove bot", "Bot entfernen" );
    WE_I18n_Add( WE_I18N_ADMIN_RESPAWN_BOTS, "Respawn Bots", "Bots neu spawnen" );
    WE_I18n_Add( WE_I18N_ADMIN_DIFFICULTY, "Difficulty: {0}", "Schwierigkeit: {0}" );
    WE_I18n_Add( WE_I18N_ADMIN_PERSONALITY, "Personality: {0}", "Persönlichkeit: {0}" );
    WE_I18n_Add( WE_I18N_ADMIN_DUMMY, "Dummy bots: {0}", "Dummy-Bots: {0}" );
    WE_I18n_Add( WE_I18N_ADMIN_BOT_DIFFICULTY_NEXT, "Bot difficulty (next map)", "Bot-Schwierigkeit (nächste Karte)" );
    WE_I18n_Add( WE_I18N_ADMIN_BOT_DIFFICULTY, "Bot difficulty", "Bot-Schwierigkeit" );
    WE_I18n_Add( WE_I18N_ADMIN_CURRENT, " (current)", " (aktuell)" );
    WE_I18n_Add( WE_I18N_ADMIN_BOT_PERSONALITY, "Bot personality", "Bot-Persönlichkeit" );
    WE_I18n_Add( WE_I18N_ADMIN_NO_BOTS_RESPAWN, "No bots to respawn", "Keine Bots zum Neu-Spawnen" );
    WE_I18n_Add( WE_I18N_ADMIN_RESPAWN_BOTS_TITLE, "Respawn {0} bots?", "{0} Bots neu spawnen?" );
    WE_I18n_Add( WE_I18N_ADMIN_CONFIRM_RESPAWN, "Confirm respawn", "Neu-Spawnen bestätigen" );
    WE_I18n_Add( WE_I18N_ADMIN_TARGET_DISCONNECTED, "Target disconnected.", "Ziel wurde getrennt." );
    WE_I18n_Add( WE_I18N_ADMIN_GLOBAL, "global", "global" );
    WE_I18n_Add( WE_I18N_ADMIN_LOCAL, "local", "lokal" );
    WE_I18n_Add( WE_I18N_ADMIN_OWNER_TAG, "[Owner] ", "[Inhaber] " );
    WE_I18n_Add( WE_I18N_ADMIN_SCOPE_GLOBAL, "[global] ", "[global] " );
    WE_I18n_Add( WE_I18N_ADMIN_SCOPE_LOCAL, "[local] ", "[lokal] " );
    WE_I18n_Add( WE_I18N_ADMIN_REASON, "admin menu", "Adminmenü" );
    WE_I18n_Add( WE_I18N_ADMIN_SETTING_UNAVAILABLE, "Setting unavailable", "Einstellung nicht verfügbar" );
    WE_I18n_Add( WE_I18N_ADMIN_TURN_OFF, "Turn off", "Ausschalten" );
    WE_I18n_Add( WE_I18N_ADMIN_TURN_ON, "Turn on", "Einschalten" );
    WE_I18n_Add( WE_I18N_ADMIN_RESET_DEFAULT, "Reset default", "Standard wiederherstellen" );
    WE_I18n_Add( WE_I18N_ADMIN_DECREASE, "Decrease", "Verringern" );
    WE_I18n_Add( WE_I18N_ADMIN_INCREASE, "Increase", "Erhöhen" );
    WE_I18n_Add( WE_I18N_ADMIN_CLEAR, "Clear", "Leeren" );
    WE_I18n_Add( WE_I18N_ADMIN_ON, "On", "An" );
    WE_I18n_Add( WE_I18N_ADMIN_OFF, "Off", "Aus" );
    WE_I18n_Add( WE_I18N_ADMIN_EMPTY, "(empty)", "(leer)" );
    WE_I18n_Add( WE_I18N_ADMIN_LANGUAGE_EN, "English", "Englisch" );
    WE_I18n_Add( WE_I18N_ADMIN_LANGUAGE_DE, "Deutsch", "Deutsch" );
    WE_I18n_Add( WE_I18N_SETTING_ENABLED, "Framework enabled", "Framework aktiviert" );
    WE_I18n_Add( WE_I18N_SETTING_DEBUG, "Debug prints", "Debug-Ausgaben" );
    WE_I18n_Add( WE_I18N_SETTING_PAGE_SIZE, "Page size", "Seitengröße" );
    WE_I18n_Add( WE_I18N_SETTING_BANLIST, "Ban list", "Bannliste" );
    WE_I18n_Add( WE_I18N_SETTING_WEAPON, "Weapons", "Waffen" );
    WE_I18n_Add( WE_I18N_SETTING_RESPAWN, "Respawn", "Respawn" );
    WE_I18n_Add( WE_I18N_SETTING_CHANGETEAM, "Change team", "Teamwechsel" );
    WE_I18n_Add( WE_I18N_SETTING_AWARDS, "Awards", "Auszeichnungen" );
    WE_I18n_Add( WE_I18N_SETTING_AWARD_CENTER, "Award center msg", "Auszeichnung Mitte" );
    WE_I18n_Add( WE_I18N_SETTING_AWARD_CHAT, "Award chat msg", "Auszeichnung im Chat" );
    WE_I18n_Add( WE_I18N_SETTING_STATS, "Statistics", "Statistiken" );
    WE_I18n_Add( WE_I18N_SETTING_STATS_MIN_PLAYERS, "Stats min players", "Statistik Mindestspieler" );
    WE_I18n_Add( WE_I18N_SETTING_STATS_INCLUDE_BOTS, "Stats include bots", "Statistik Bots einbeziehen" );
    WE_I18n_Add( WE_I18N_SETTING_STATS_RETENTION, "Stats retention days", "Statistik Aufbewahrungstage" );
    WE_I18n_Add( WE_I18N_SETTING_REPORT, "Player reports", "Spielermeldungen" );
    WE_I18n_Add( WE_I18N_SETTING_WELCOME, "Welcome message", "Willkommensnachricht" );
    WE_I18n_Add( WE_I18N_SETTING_OPANNOUNCE, "Operator announce", "Operator-Ankündigung" );
    WE_I18n_Add( WE_I18N_SETTING_CLAN, "Clan tags", "Clan-Tags" );
    WE_I18n_Add( WE_I18N_SETTING_CLAN_TAG, "Operator clan tag", "Operator-Clan-Tag" );
    WE_I18n_Add( WE_I18N_SETTING_CLAN_RESERVED, "Reserved clan tag", "Reservierter Clan-Tag" );
    WE_I18n_Add( WE_I18N_SETTING_NICKBAN, "Nickname protection", "Namensschutz" );
    WE_I18n_Add( WE_I18N_SETTING_STARTMAP, "Start map", "Startkarte" );
    WE_I18n_Add( WE_I18N_SETTING_STARTMAP_LIST, "Start map list", "Startkartenliste" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE, "Map vote", "Kartenabstimmung" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE_LIST, "Map vote list", "Kartenabstimmungsliste" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE_TIME, "Map vote time", "Kartenabstimmungszeit" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE_MIN_PLAYERS, "Map vote min players", "Kartenabstimmung Mindestspieler" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE_CANDIDATES, "Map vote candidates", "Kartenabstimmung Kandidaten" );
    WE_I18n_Add( WE_I18N_SETTING_MAPVOTE_STRICT, "Map vote strict", "Kartenabstimmung streng" );
    WE_I18n_Add( WE_I18N_SETTING_LANGUAGE, "Language", "Sprache" );
    WE_I18n_Add( WE_I18N_BOT_SKILL_EASY, "Easy", "Leicht" );
    WE_I18n_Add( WE_I18N_BOT_SKILL_MEDIUM, "Medium", "Mittel" );
    WE_I18n_Add( WE_I18N_BOT_SKILL_HARD, "Hard", "Schwer" );
    WE_I18n_Add( WE_I18N_BOT_UNKNOWN, "Unknown", "Unbekannt" );
    WE_I18n_Add( WE_I18N_BOT_RANDOM, "Random", "Zufällig" );
    WE_I18n_Add( WE_I18N_AWARDS_CATALOG_ISSUES, "Catalog issues: {0} (see server log).", "Katalogprobleme: {0} (siehe Serverlog)." );
    WE_I18n_Add( WE_I18N_AWARD_GRANTED_CENTER, "Award: {0} (x{1})", "Auszeichnung: {0} (x{1})" );
    WE_I18n_Add( WE_I18N_AWARD_REMOVED, "Award removed: {0} (now x{1})", "Auszeichnung entfernt: {0} (jetzt x{1})" );
    WE_I18n_Add( WE_I18N_AWARD_REMOVED_LAST, "Award removed: {0}", "Auszeichnung entfernt: {0}" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_ONCE, "once", "einmal" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_ROUND, "round", "Runde" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_SESSION, "session", "Sitzung" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_HOUR, "hour", "Stunde" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_DAY, "day", "Tag" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_WEEK, "week", "Woche" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_MONTH, "month", "Monat" );
    WE_I18n_Add( WE_I18N_AWARD_LIMIT_ALWAYS, "always", "immer" );
    WE_I18n_Add( WE_I18N_MAPVOTE_ENDED, "Voting has ended.", "Die Abstimmung ist beendet." );
    WE_I18n_Add( WE_I18N_MAPVOTE_NOT_ELIGIBLE, "You are not eligible to vote.", "Du bist nicht stimmberechtigt." );
    WE_I18n_Add( WE_I18N_MAPVOTE_IN_PROGRESS, "Map voting is in progress. Use we_vote to open the vote menu.", "Eine Kartenabstimmung läuft. Nutze we_vote, um das Abstimmungsmenü zu öffnen." );
    WE_I18n_Add( WE_I18N_MAPVOTE_ANNOUNCE_START, "Vote for the next map with we_vote (or the menu shown now). You have {0} seconds; voting again changes your choice.", "Stimme mit we_vote (oder dem jetzt angezeigten Menü) für die nächste Karte ab. Du hast {0} Sekunden; eine erneute Stimme ändert deine Wahl." );
    WE_I18n_Add( WE_I18N_MAPVOTE_NO_VOTES, "No votes were cast; the normal map rotation will choose the next map.", "Es wurden keine Stimmen abgegeben; die normale Kartenrotation wählt die nächste Karte." );
    WE_I18n_Add( WE_I18N_MAPVOTE_WINNER, "{0} won with {1} of {2} vote(s). Loading it now.", "{0} hat mit {1} von {2} Stimme(n) gewonnen. Wird jetzt geladen." );
    WE_I18n_Add( WE_I18N_MAPVOTE_TITLE, "Map vote", "Kartenabstimmung" );
    WE_I18n_Add( WE_I18N_MAPVOTE_VOTES_ONE, "{0} - {1} vote", "{0} - {1} Stimme" );
    WE_I18n_Add( WE_I18N_MAPVOTE_VOTES_MANY, "{0} - {1} votes", "{0} - {1} Stimmen" );
    WE_I18n_Add( WE_I18N_MAPVOTE_YOURS, " (yours)", " (deine)" );
    WE_I18n_Add( WE_I18N_MAPVOTE_REFRESH, "Refresh vote counts", "Stimmenzahlen aktualisieren" );
    WE_I18n_Add( WE_I18N_MAPVOTE_CHANGED, "{0} changed their vote to {1} ({2}).", "{0} hat die Stimme auf {1} geändert ({2})." );
    WE_I18n_Add( WE_I18N_MAPVOTE_VOTED, "{0} voted for {1} ({2}).", "{0} hat für {1} gestimmt ({2})." );
    WE_I18n_Add( WE_I18N_MAPVOTE_CANCELLED_STATE, "Vote cancelled because the match state changed.", "Abstimmung abgebrochen, weil sich der Matchzustand geändert hat." );
    WE_I18n_Add( WE_I18N_MAPVOTE_CANCELLED_DISABLED, "Vote cancelled because map voting was disabled.", "Abstimmung abgebrochen, weil die Kartenabstimmung deaktiviert wurde." );
    WE_I18n_Add( WE_I18N_MAPVOTE_ALREADY, "Map voting is already in progress. Use we_vote.", "Eine Kartenabstimmung läuft bereits. Nutze we_vote." );
    WE_I18n_Add( WE_I18N_MAPVOTE_DISABLED, "Map voting is disabled.", "Die Kartenabstimmung ist deaktiviert." );
    WE_I18n_Add( WE_I18N_MAPVOTE_NONE, "No map vote is running.", "Es läuft keine Kartenabstimmung." );
    WE_I18n_Add( WE_I18N_MAPVOTE_PREFIX, "[Map vote] ", "[Kartenabstimmung] " );
    WE_I18n_Add( WE_I18N_STATS_USAGE, "usage: we_stats [me|#rank|name|steamid] [mode <mode>] [scope overall|current] [page <n>] | we_stats race [map] [page <n>]", "Verwendung: we_stats [me|#rang|name|steamid] [mode <modus>] [scope overall|current] [page <n>] | we_stats race [map] [page <n>]" );
    WE_I18n_Add( WE_I18N_STATS_UNKNOWN, "unknown", "unbekannt" );
    WE_I18n_Add( WE_I18N_STATS_SERVER_TOTALS, "Server totals: {0} player games, {1} players, {2}, {3} kills, {4} deaths, {5} damage, {6} live players", "Serverwerte: {0} Spielersitzungen, {1} Spieler, {2}, {3} Kills, {4} Tode, {5} Schaden, {6} aktive Spieler" );
    WE_I18n_Add( WE_I18N_STATS_GLOBAL_TITLE, "Global statistics - {0} - {1} (live)", "Globale Statistiken - {0} - {1} (live)" );
    WE_I18n_Add( WE_I18N_STATS_NO_DATA, "No statistics recorded for this mode and scope yet.", "Für diesen Modus und Bereich wurden noch keine Statistiken erfasst." );
    WE_I18n_Add( WE_I18N_STATS_NO_PLAYERS_PAGE, "No players on page {0} (pages: {1}).", "Keine Spieler auf Seite {0} (Seiten: {1})." );
    WE_I18n_Add( WE_I18N_STATS_COL_PLAYER, "Player", "Spieler" );
    WE_I18n_Add( WE_I18N_STATS_COL_RATING, "Rating", "Rating" );
    WE_I18n_Add( WE_I18N_STATS_COL_GAMES, "Games", "Spiele" );
    WE_I18n_Add( WE_I18N_STATS_COL_WLD, "W-L-D", "S-N-U" );
    WE_I18n_Add( WE_I18N_STATS_COL_WINPCT, "Win%", "Sieg%" );
    WE_I18n_Add( WE_I18N_STATS_COL_KD, "K/D", "K/D" );
    WE_I18n_Add( WE_I18N_STATS_COL_STATUS, "Status", "Status" );
    WE_I18n_Add( WE_I18N_STATS_LIVE, "LIVE", "LIVE" );
    WE_I18n_Add( WE_I18N_STATS_PAGE_FOOTER, "Page {0}/{1} - {2} players.", "Seite {0}/{1} - {2} Spieler." );
    WE_I18n_Add( WE_I18N_STATS_NEXT, " Next: we_stats page {0}{1}", " Weiter: we_stats page {0}{1}" );
    WE_I18n_Add( WE_I18N_STATS_PAGE_SUFFIX_MODE, " mode {0}", " Modus {0}" );
    WE_I18n_Add( WE_I18N_STATS_PAGE_SUFFIX_SCOPE, " scope {0}", " Bereich {0}" );
    WE_I18n_Add( WE_I18N_STATS_OVERVIEW_NONE, "{0}: no statistics.", "{0}: keine Statistiken." );
    WE_I18n_Add( WE_I18N_STATS_OVERVIEW, "{0}: rank #{1}, rating {2} (rank value {3}, uncertainty {4}), {5} games, {6}-{7}-{8}, win {9}, {10}", "{0}: Rang #{1}, Rating {2} (Rangwert {3}, Unsicherheit {4}), {5} Spiele, {6}-{7}-{8}, Siegquote {9}, {10}" );
    WE_I18n_Add( WE_I18N_STATS_NO_PLAYER_SCOPE, "No statistics for that player in this scope.", "Keine Statistiken für diesen Spieler in diesem Bereich." );
    WE_I18n_Add( WE_I18N_STATS_TITLE, "Statistics - {0} ({1})", "Statistiken - {0} ({1})" );
    WE_I18n_Add( WE_I18N_STATS_DETAIL_SCOPE, "Detail scope: {0} - mode {1} - rank #{2}", "Detailbereich: {0} - Modus {1} - Rang #{2}" );
    WE_I18n_Add( WE_I18N_STATS_PROVISIONAL, "Includes a live, unfinished session (provisional result/rating).", "Enthält eine laufende, nicht abgeschlossene Sitzung (vorläufiges Ergebnis/Rating)." );
    WE_I18n_Add( WE_I18N_STATS_COL_STAT, "Stat", "Wert" );
    WE_I18n_Add( WE_I18N_STATS_COL_TOTAL, "Total ({0})", "Gesamt ({0})" );
    WE_I18n_Add( WE_I18N_STATS_SESSIONS, "Sessions", "Sitzungen" );
    WE_I18n_Add( WE_I18N_STATS_RECORD, "Record (W-L-D)", "Bilanz (S-N-U)" );
    WE_I18n_Add( WE_I18N_STATS_WIN_RATE, "Win rate", "Siegquote" );
    WE_I18n_Add( WE_I18N_STATS_PLAYTIME, "Playtime", "Spielzeit" );
    WE_I18n_Add( WE_I18N_STATS_ALIVE_TIME, "Alive time", "Lebenszeit" );
    WE_I18n_Add( WE_I18N_STATS_SPAWNS, "Spawns", "Spawns" );
    WE_I18n_Add( WE_I18N_STATS_SCORE, "Score", "Punkte" );
    WE_I18n_Add( WE_I18N_STATS_KILLS, "Kills", "Kills" );
    WE_I18n_Add( WE_I18N_STATS_DEATHS, "Deaths", "Tode" );
    WE_I18n_Add( WE_I18N_STATS_SUICIDES_WORLD, "Suicides / world deaths", "Selbstmorde / Welttode" );
    WE_I18n_Add( WE_I18N_STATS_TEAM_KILLS_DEATHS, "Team kills / team deaths", "Teamkills / Teamtode" );
    WE_I18n_Add( WE_I18N_STATS_DAMAGE_DEALT, "Damage dealt", "Ausgeteilter Schaden" );
    WE_I18n_Add( WE_I18N_STATS_DAMAGE_TAKEN, "Damage taken", "Erlittener Schaden" );
    WE_I18n_Add( WE_I18N_STATS_DAMAGE_PER_MIN, "Damage per minute", "Schaden pro Minute" );
    WE_I18n_Add( WE_I18N_STATS_TEAM_DAMAGE, "Team damage dealt / taken", "Team-Schaden ausgeteilt / erlitten" );
    WE_I18n_Add( WE_I18N_STATS_SELF_DAMAGE, "Self damage", "Eigenschaden" );
    WE_I18n_Add( WE_I18N_STATS_SHOTS_HITS_ACC, "Shots / hits / accuracy", "Schüsse / Treffer / Genauigkeit" );
    WE_I18n_Add( WE_I18N_STATS_DIRECT_AIR, "Direct / air hits", "Direkte / Lufttreffer" );
    WE_I18n_Add( WE_I18N_STATS_HEALTH_ARMOR, "Health / armor taken", "Erlittene Gesundheit / Rüstung" );
    WE_I18n_Add( WE_I18N_STATS_AWARDS, "Awards", "Auszeichnungen" );
    WE_I18n_Add( WE_I18N_STATS_MODE_STAT, "Mode stat", "Moduswert" );
    WE_I18n_Add( WE_I18N_STATS_TOTAL, "Total", "Gesamt" );
    WE_I18n_Add( WE_I18N_STATS_ROUND_WINS, "Round wins", "Rundensiege" );
    WE_I18n_Add( WE_I18N_STATS_BOMB_PICKUPS, "Bomb pickups", "Bombenaufnahmen" );
    WE_I18n_Add( WE_I18N_STATS_BOMB_PLANTS, "Bomb plants", "Bombenpflanzungen" );
    WE_I18n_Add( WE_I18N_STATS_BOMB_DEFUSES, "Bomb defuses", "Bombenentschärfungen" );
    WE_I18n_Add( WE_I18N_STATS_FLAG_CAPTURES, "Flag captures", "Flaggeneroberungen" );
    WE_I18n_Add( WE_I18N_STATS_FLAG_STEALS, "Flag steals", "Flaggen-Diebstähle" );
    WE_I18n_Add( WE_I18N_STATS_FLAG_RECOVERIES, "Flag recoveries", "Flaggenrückholungen" );
    WE_I18n_Add( WE_I18N_STATS_FLAG_CARRIER_KILLS, "Flag carrier kills", "Flaggenträger-Kills" );
    WE_I18n_Add( WE_I18N_STATS_RACE_FINISHES, "Race finishes", "Rennziele" );
    WE_I18n_Add( WE_I18N_STATS_COL_WEAPON, "Weapon", "Waffe" );
    WE_I18n_Add( WE_I18N_STATS_COL_SHOTS, "Shots", "Schüsse" );
    WE_I18n_Add( WE_I18N_STATS_COL_HITS, "Hits", "Treffer" );
    WE_I18n_Add( WE_I18N_STATS_COL_ACCURACY, "Accuracy", "Genauigkeit" );
    WE_I18n_Add( WE_I18N_STATS_COL_DAMAGE, "Damage", "Schaden" );
    WE_I18n_Add( WE_I18N_STATS_RACE_MAP, "Race map", "Rennkarte" );
    WE_I18n_Add( WE_I18N_STATS_PERSONAL_BEST, "Personal best", "Persönliche Bestzeit" );
    WE_I18n_Add( WE_I18N_STATS_SET, "Set", "Erzielt" );
    WE_I18n_Add( WE_I18N_STATS_DATE, "Date", "Datum" );
    WE_I18n_Add( WE_I18N_STATS_RESULT, "Result", "Ergebnis" );
    WE_I18n_Add( WE_I18N_STATS_MAP, "Map", "Karte" );
    WE_I18n_Add( WE_I18N_STATS_RACE_TITLE, "Race fastest times - {0} (live)", "Schnellste Rennzeiten - {0} (live)" );
    WE_I18n_Add( WE_I18N_STATS_NO_RACE, "No race times recorded for this map yet.", "Für diese Karte wurden noch keine Rennzeiten erfasst." );
    WE_I18n_Add( WE_I18N_STATS_COL_BEST_TIME, "Best time", "Bestzeit" );
    WE_I18n_Add( WE_I18N_STATS_RACE_NEXT, " Next: we_stats race {0} page {1}", " Weiter: we_stats race {0} page {1}" );
    WE_I18n_Add( WE_I18N_STATS_DISABLED, "Statistics feature disabled (we_feature_stats 0).", "Statistik-Funktion deaktiviert (we_feature_stats 0)." );
    WE_I18n_Add( WE_I18N_STATS_NO_OWN, "You have no statistics in this mode/scope yet.", "Du hast in diesem Modus/Bereich noch keine Statistiken." );
    WE_I18n_Add( WE_I18N_STATS_NO_STEAMID, "No statistics for that SteamID in this mode/scope.", "Keine Statistiken für diese SteamID in diesem Modus/Bereich." );
    WE_I18n_Add( WE_I18N_STATS_RANK_MISSING, "Rank #{0} does not exist (players: {1}).", "Rang #{0} existiert nicht (Spieler: {1})." );
    WE_I18n_Add( WE_I18N_STATS_RANK_HINT, "Use a rank (1-{0}) or a 17-digit SteamID.", "Nutze einen Rang (1-{0}) oder eine 17-stellige SteamID." );
    WE_I18n_Add( WE_I18N_STATS_NO_MATCH, "No matching player in this mode/scope.", "Kein passender Spieler in diesem Modus/Bereich." );
    WE_I18n_Add( WE_I18N_STATS_AMBIGUOUS, "Ambiguous player. Matches:", "Mehrdeutiger Spieler. Treffer:" );
    WE_I18n_Add( WE_I18N_STATS_RESULT_WIN, "Win", "Sieg" );
    WE_I18n_Add( WE_I18N_STATS_RESULT_LOSS, "Loss", "Niederlage" );
    WE_I18n_Add( WE_I18N_STATS_RESULT_DRAW, "Draw", "Unentschieden" );
    WE_I18n_Add( WE_I18N_STATS_OVERALL, "Overall", "Gesamt" );
    WE_I18n_Add( WE_I18N_STATS_PERIOD, "Period {0}", "Zeitraum {0}" );
    WE_I18n_Add( WE_I18N_STATS_PERIOD_RANGE, "{0} to {1} ({2}d)", "{0} bis {1} ({2}d)" );
    WE_I18n_Add( WE_I18N_STATS_AMMO, "Ammo {0}", "Munition {0}" );
    WE_I18n_Add( WE_I18N_CMD_SETTINGS_DESC, "Open your personal settings", "Persönliche Einstellungen öffnen" );
    WE_I18n_Add( WE_I18N_SETTINGS_TITLE, "Settings", "Einstellungen" );
    WE_I18n_Add( WE_I18N_SETTINGS_UPDATED, "Language saved.", "Sprache gespeichert." );
    WE_I18n_Add( WE_I18N_SETTINGS_DEFAULT_LANGUAGE, "Server default ({0})", "Serverstandard ({0})" );
    WE_I18n_Add( WE_I18N_SETTINGS_USE_DEFAULT, "Use server default", "Serverstandard verwenden" );
}

const int WE_I18N_ACTIVE_DEFAULT = -1;
int weI18nActiveLanguage = WE_I18N_ACTIVE_DEFAULT;

int WE_I18n_ParseLanguage( const String &in value )
{
    String lang = value.getToken( 0 ).tolower();
    if ( lang == "de" )
        return 1;
    if ( lang == "en" )
        return 0;
    return WE_I18N_ACTIVE_DEFAULT;
}

int WE_I18n_ServerLanguage()
{
    int language = WE_I18n_ParseLanguage( we_language.string );
    if ( language < 0 )
        return 0;
    return language;
}

int WE_I18n_Language()
{
    if ( weI18nActiveLanguage >= 0 )
        return weI18nActiveLanguage;
    return WE_I18n_ServerLanguage();
}

int WE_I18n_ClientPreference( Client @client )
{
    if ( @client == null )
        return WE_I18N_ACTIVE_DEFAULT;
    String preference = WE_Settings_GetLanguage( client );
    if ( preference == "de" )
        return 1;
    if ( preference == "en" )
        return 0;
    return WE_I18N_ACTIVE_DEFAULT;
}

int WE_I18n_ClientLanguage( Client @client )
{
    int preference = WE_I18n_ClientPreference( client );
    if ( preference >= 0 )
        return preference;
    return WE_I18n_ServerLanguage();
}

int WE_I18n_ActiveLanguage()
{
    return weI18nActiveLanguage;
}

int WE_I18n_EnterClient( Client @client )
{
    int previous = weI18nActiveLanguage;
    weI18nActiveLanguage = WE_I18n_ClientPreference( client );
    return previous;
}

void WE_I18n_RefreshClient( Client @client )
{
    weI18nActiveLanguage = WE_I18n_ClientPreference( client );
}

void WE_I18n_Leave( int previous )
{
    if ( previous == 0 || previous == 1 )
        weI18nActiveLanguage = previous;
    else
        weI18nActiveLanguage = WE_I18N_ACTIVE_DEFAULT;
}

String WE_I18n_Template( WE_I18nKey key )
{
    if ( !weI18nReady )
        WE_I18n_Init();
    int index = int( key );
    if ( index < 0 || index >= int( WE_I18N_COUNT ) )
        return "";
    if ( WE_I18n_Language() == 1 )
    {
        String de = weI18nDe[index];
        if ( de.len() > 0 )
            return de;
    }
    String en = weI18nEn[index];
    if ( en.len() > 0 )
        return en;
    return "[i18n:" + index + "]";
}

String WE_I18n_Format( const String &in text, const String &in a0,
    const String &in a1, const String &in a2, const String &in a3,
    const String &in a4, const String &in a5, const String &in a6,
    const String &in a7, const String &in a8, const String &in a9,
    const String &in a10, const String &in a11, int count )
{
    String result = "";
    uint i = 0;
    while ( i < text.len() )
    {
        String ch = text.substr( i, 1 );
        if ( ch == "{" )
        {
            uint j = i + 1;
            while ( j < text.len() && j - i <= 3 && text.substr( j, 1 ) != "}" )
                j++;
            if ( j < text.len() && text.substr( j, 1 ) == "}" )
            {
                String token = text.substr( i + 1, j - i - 1 );
                int index = -1;
                if ( token == "0" ) index = 0;
                else if ( token == "1" ) index = 1;
                else if ( token == "2" ) index = 2;
                else if ( token == "3" ) index = 3;
                else if ( token == "4" ) index = 4;
                else if ( token == "5" ) index = 5;
                else if ( token == "6" ) index = 6;
                else if ( token == "7" ) index = 7;
                else if ( token == "8" ) index = 8;
                else if ( token == "9" ) index = 9;
                else if ( token == "10" ) index = 10;
                else if ( token == "11" ) index = 11;
                if ( index >= 0 && index < count )
                {
                    if ( index == 0 ) result += a0;
                    else if ( index == 1 ) result += a1;
                    else if ( index == 2 ) result += a2;
                    else if ( index == 3 ) result += a3;
                    else if ( index == 4 ) result += a4;
                    else if ( index == 5 ) result += a5;
                    else if ( index == 6 ) result += a6;
                    else if ( index == 7 ) result += a7;
                    else if ( index == 8 ) result += a8;
                    else if ( index == 9 ) result += a9;
                    else if ( index == 10 ) result += a10;
                    else if ( index == 11 ) result += a11;
                    i = j + 1;
                    continue;
                }
            }
        }
        result += ch;
        i++;
    }
    return result;
}

String WE_T( WE_I18nKey key )
{
    return WE_I18n_Template( key );
}

String WE_T( WE_I18nKey key, const String &in a0 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, "", "", "", "", "", "", "", "", "", "", "", 1 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, "", "", "", "", "", "", "", "", "", "", 2 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, "", "", "", "", "", "", "", "", "", 3 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, "", "", "", "", "", "", "", "", 4 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, "", "", "", "", "", "", "", 5 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, "", "", "", "", "", "", 6 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, "", "", "", "", "", 7 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6, const String &in a7 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, a7, "", "", "", "", 8 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6, const String &in a7, const String &in a8 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, a7, a8, "", "", "", 9 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6, const String &in a7, const String &in a8, const String &in a9 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, "", "", 10 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6, const String &in a7, const String &in a8, const String &in a9, const String &in a10 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, "", 11 );
}

String WE_T( WE_I18nKey key, const String &in a0, const String &in a1, const String &in a2, const String &in a3, const String &in a4, const String &in a5, const String &in a6, const String &in a7, const String &in a8, const String &in a9, const String &in a10, const String &in a11 )
{
    return WE_I18n_Format( WE_I18n_Template( key ), a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, 12 );
}

// Deferred recipient-localized message: the catalog lookup happens when the
// message is resolved under a recipient's active language context.
class WE_LocalizedText
{
    WE_I18nKey key;
    String[] args;

    WE_LocalizedText( WE_I18nKey key )
    {
        this.key = key;
        this.args.resize( 0 );
    }

    WE_LocalizedText( WE_I18nKey key, const String &in a0 )
    {
        this.key = key;
        this.args.resize( 0 );
        this.args.insertLast( a0 );
    }

    WE_LocalizedText( WE_I18nKey key, const String &in a0, const String &in a1 )
    {
        this.key = key;
        this.args.resize( 0 );
        this.args.insertLast( a0 );
        this.args.insertLast( a1 );
    }

    WE_LocalizedText( WE_I18nKey key, const String &in a0, const String &in a1,
        const String &in a2 )
    {
        this.key = key;
        this.args.resize( 0 );
        this.args.insertLast( a0 );
        this.args.insertLast( a1 );
        this.args.insertLast( a2 );
    }

    void Add( const String &in value )
    {
        if ( this.args.length() < 12 )
            this.args.insertLast( value );
    }

    String ArgAt( int index )
    {
        if ( index < 0 || index >= int( this.args.length() ) )
            return "";
        return this.args[index];
    }

    String Resolve()
    {
        int index = int( this.key );
        if ( index < 0 || index >= int( WE_I18N_COUNT ) )
            return "";
        return WE_I18n_Format( WE_I18n_Template( this.key ),
            ArgAt( 0 ), ArgAt( 1 ), ArgAt( 2 ), ArgAt( 3 ),
            ArgAt( 4 ), ArgAt( 5 ), ArgAt( 6 ), ArgAt( 7 ),
            ArgAt( 8 ), ArgAt( 9 ), ArgAt( 10 ), ArgAt( 11 ),
            int( this.args.length() ) );
    }
}
