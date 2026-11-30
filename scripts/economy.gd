extends RefCounted
# Phase 61: every reward amount, price and cosmetic unlock in one place. Change numbers here, then run RUN_TESTS.bat.
# Each cosmetic has exactly one unlock type:
#   real money - "product": a one-time product in PRODUCTS, whose "unlocks" lists the item. Never sold for coins.
#   earned     - "level_required", "mastery_wins_required" (total wins) or "achievement_claims_required". Never sold.
#   coins      - "price".
#   free       - none of these.
# Anything a player already owns stays theirs, even if its type changes here.

# ---- coins and XP for one round ----
# A first clear pays by score. An unfinished level and a replay of a cleared level pay a fixed amount, so old levels can't be
# used to collect coins.
const CLEAR_COINS_BASE := 2
const CLEAR_COINS_RATE := 0.2
const CLEAR_COINS_MAX := 8
const UNFINISHED_COINS := 1
const REPLAY_COINS := 1
const UNFINISHED_XP_SHARE := 0.5
const REPLAY_XP_SHARE := 0.2
# The level files hold the original first-clear amounts (about 74 coins each). This share of them is paid, rounded up.
const FIRST_CLEAR_SHARE := 0.05


static func round_coins(score: int, passed: bool, replay: bool) -> int:
    if replay:
        return REPLAY_COINS
    if not passed:
        return UNFINISHED_COINS
    return mini(CLEAR_COINS_BASE + int(sqrt(float(maxi(score, 0))) * CLEAR_COINS_RATE), CLEAR_COINS_MAX)


static func round_xp(score: int, passed: bool, replay: bool) -> int:
    var full: int = clampi(10 + int(sqrt(float(maxi(score, 0))) * 2.5), 10, 110)
    if replay:
        return int(full * REPLAY_XP_SHARE)
    return full if passed else int(full * UNFINISHED_XP_SHARE)


static func first_clear_coins(level_file_coins: int) -> int:
    return ceili(maxi(0, level_file_coins) * FIRST_CLEAR_SHARE)


# ---- player levels ----
static func level_up_coins(new_level: int) -> int:
    return 5 + new_level


# ---- daily and weekly ----
const LOGIN_COINS := [3, 4, 5, 6, 8, 10, 25]
const LOGIN_XP := [20, 25, 35, 45, 55, 70, 125]
const MISSION_COINS := {"play_three": 5, "focus": 8, "win": 12}
const DAILY_BONUS_COINS := {"plays": 8, "wins": 10, "focus": 9}
const STREAK_COINS_PER_DAY := 2
const STREAK_COINS_MAX := 10
const DAILY_FEATURE_COINS := 8
const DAILY_FEATURE_XP := 15
const WEEKLY_COINS := {"rounds": 20, "wins": 25, "variety": 30, "bonus_rounds": 12, "bonus_wins": 15, "bonus_variety": 14}

# ---- one-time rewards ----
const DISCOVERY_COIN_REWARD := 5
# Rounds played in one game: coins.
const REPLAY_MILESTONES := {5: 2, 15: 4, 30: 7, 60: 12}
const COLLECTION_MILESTONES := [
    {"count": 3, "title": "Curious Explorer", "coins": 10},
    {"count": 5, "title": "Game Collector", "coins": 15},
    {"count": 8, "title": "Arcade Adventurer", "coins": 25},
    {"count": 10, "title": "MiniVerse Completionist", "coins": 40}
]
# Counts themes, avatars, frames, effects and badges. Every step can be reached without paying.
const COSMETIC_REWARD_MILESTONES := [
    {"count": 4, "coins": 10},
    {"count": 8, "coins": 20},
    {"count": 12, "coins": 30},
    {"count": 16, "coins": 45}
]
const GAME_ACHIEVEMENT_TIERS = [
    {"id":"first_steps","name":"First Steps","type":"plays","target":1,"coins":2,"desc":"Play this game once"},
    {"id":"regular","name":"Regular","type":"plays","target":10,"coins":6,"desc":"Play this game 10 times"},
    {"id":"first_win","name":"First Victory","type":"wins","target":1,"coins":4,"desc":"Win a round in this game"},
    {"id":"dedicated","name":"Dedicated","type":"wins","target":15,"coins":10,"desc":"Win 15 rounds in this game"}
]
const MASTERY_TIERS = [
    {"wins":3,"name":"Bronze","coins":5},
    {"wins":10,"name":"Silver","coins":10},
    {"wins":25,"name":"Gold","coins":15},
    {"wins":50,"name":"Diamond","coins":25}
]
const ACHIEVEMENT_INFO := [
    {"id":"first_play", "title":"First Steps", "desc":"Play your first mini-game.", "coins":5, "xp":30},
    {"id":"first_win", "title":"First Victory", "desc":"Complete your first level successfully.", "coins":8, "xp":50},
    {"id":"five_plays", "title":"Getting Started", "desc":"Play five rounds across MiniVerse.", "coins":10, "xp":60},
    {"id":"twenty_plays", "title":"Arcade Regular", "desc":"Play twenty rounds.", "coins":20, "xp":150},
    {"id":"five_wins", "title":"Rising Star", "desc":"Win five rounds.", "coins":15, "xp":100},
    {"id":"twenty_wins", "title":"Champion", "desc":"Win twenty rounds.", "coins":35, "xp":250},
    {"id":"explorer", "title":"World Explorer", "desc":"Try 10 different mini-games.", "coins":25, "xp":180},
    {"id":"score_500", "title":"High Scorer", "desc":"Score 500 or more in a single round.", "coins":15, "xp":125},
    {"id":"game_fast", "title":"Quick Reflexes", "desc":"Win 3 Fast Fingers rounds.", "coins":10, "xp":90},
    {"id":"game_merge", "title":"Merge Master", "desc":"Win 3 Number Merge rounds.", "coins":10, "xp":90},
    {"id":"game_stack", "title":"Tower Builder", "desc":"Win 3 Perfect Stack rounds.", "coins":10, "xp":90},
    {"id":"game_memory", "title":"Memory Keeper", "desc":"Complete 3 Memory Match boards.", "coins":10, "xp":90},
    {"id":"game_whack", "title":"Mole Hunter", "desc":"Win 3 Whack-a-Mole rounds.", "coins":10, "xp":90},
    {"id":"game_sort", "title":"Color Expert", "desc":"Complete 3 Color Sort puzzles.", "coins":10, "xp":90},
    {"id":"game_snake", "title":"Snake Charmer", "desc":"Win 3 Neon Snake rounds.", "coins":10, "xp":90},
    {"id":"game_dots", "title":"Pathfinder", "desc":"Complete 3 Connect the Dots puzzles.", "coins":10, "xp":90},
    {"id":"game_hopper", "title":"Sky Explorer", "desc":"Win 3 Sky Hopper rounds.", "coins":10, "xp":90},
    {"id":"game_rhythm", "title":"Rhythm Star", "desc":"Win 3 Rhythm Rush songs.", "coins":10, "xp":90}
]
# Claimed game achievements and total wins that unlock a cosmetic. The last achievement goal is all of them: 50 games x 4.
const ACHIEVEMENT_MILESTONES := [10, 25, 50, 75, 200]
const WIN_MILESTONES := [15, 30, 40, 60, 80, 120, 150]

# ---- rewarded ads ----
const AD_DAILY_CAP := 5
const AD_COOLDOWN_S := 30
const FREE_COINS_AD := 10
const AD_BONUS_MIN := 5
const AD_BONUS_MAX := 40

# ---- real money ----
# Product ids are saved in players' purchases and registered with the app stores: never rename or delete one that has been sold.
# "mock_price" is for the test store only. A real store supplies its own local price.
const PRODUCTS := [
    {"id": "coins_small", "name": "Pocket of Coins", "kind": "consumable", "coins": 500, "mock_price": "$0.99", "blurb": "Enough for one or two new looks."},
    {"id": "coins_medium", "name": "Bag of Coins", "kind": "consumable", "coins": 1700, "mock_price": "$2.99", "blurb": "About 13% more coins per dollar than the Pocket."},
    {"id": "coins_large", "name": "Chest of Coins", "kind": "consumable", "coins": 3600, "mock_price": "$5.99", "blurb": "Best value: about 19% more coins per dollar than the Pocket."},
    {"id": "supporter", "name": "Supporter Pack", "kind": "non_consumable", "coins": 1500, "mock_price": "$4.99", "blurb": "1,500 coins, plus the Golden name style and Supporter banner, which are only in this pack. Restoring brings back the looks, not the coins.", "unlocks": [{"kind": "name_style", "id": "gold"}, {"kind": "banner", "id": "supporter"}]},
    {"id": "look_rose_theme", "name": "Rose Sparkle Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Bright pink highlights for every menu.", "unlocks": [{"kind": "theme", "id": "rose"}]},
    {"id": "look_robot_avatar", "name": "Pocket Robot Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A friendly robot for your profile.", "unlocks": [{"kind": "avatar", "id": "robot"}]},
    {"id": "look_hearts_effect", "name": "Heart Burst Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Pink hearts when you win.", "unlocks": [{"kind": "effect", "id": "hearts"}]},
    {"id": "look_legend_frame", "name": "Legendary Rose Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A bold rose border for your avatar.", "unlocks": [{"kind": "frame", "id": "legend"}]},
    {"id": "look_diamonds_decoration", "name": "Diamonds Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Sharp crystals on your banner.", "unlocks": [{"kind": "decoration", "id": "diamonds"}]},
    {"id": "look_lava_background", "name": "Lava Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "A glowing red background for the menus.", "unlocks": [{"kind": "background", "id": "lava"}]}
]

# ---- cosmetics ----
const SHOP_THEMES := [
    {"id":"classic", "name":"Classic Portal", "price":0, "color":"#a78bfa", "description":"The original MiniVerse purple."},
    {"id":"sunset", "name":"Sunset Glow", "price":300, "color":"#fb923c", "description":"Warm orange highlights."},
    {"id":"ocean", "name":"Ocean Breeze", "price":500, "color":"#22d3ee", "description":"Cool turquoise highlights."},
    {"id":"emerald", "name":"Emerald Magic", "price":700, "color":"#34d399", "description":"Fresh green highlights."},
    {"id":"rose", "name":"Rose Sparkle", "price":0, "product":"look_rose_theme", "color":"#fb7185", "description":"Bright pink highlights."},
    {"id":"challenger", "name":"Challenger Flame", "price":0, "level_required":10, "color":"#f97316", "description":"Exclusive level 10 reward. Fiery orange accents."},
    {"id":"champion", "name":"Champion Gold", "price":0, "level_required":20, "color":"#facc15", "description":"Exclusive level 20 reward. Golden highlights."},
    {"id":"master", "name":"Arcade Master Neon", "price":0, "level_required":35, "color":"#38bdf8", "description":"Exclusive level 35 reward. Brilliant neon blue."},
    {"id":"legend", "name":"Arcade Legend", "price":0, "level_required":50, "color":"#e879f9", "description":"Exclusive level 50 reward. Legendary violet glow."}
]
const SHOP_AVATARS := [
    {"id":"star","name":"Star Sprite","price":0,"color":"#facc15"},
    {"id":"fox","name":"Forest Fox","price":350,"color":"#fb923c"},
    {"id":"cat","name":"Moon Cat","price":500,"color":"#a78bfa"},
    {"id":"slime","name":"Happy Slime","price":0,"mastery_wins_required":30,"color":"#34d399"},
    {"id":"robot","name":"Pocket Robot","price":0,"product":"look_robot_avatar","color":"#67e8f9"}
]
const SHOP_EFFECTS := [
    {"id":"classic","name":"Classic Confetti","price":0,"description":"The original rainbow celebration.","color":"#a78bfa"},
    {"id":"starlight","name":"Starlight Shower","price":450,"description":"Glowing golden stars after a victory.","color":"#facc15"},
    {"id":"ocean","name":"Ocean Bubbles","price":0,"mastery_wins_required":60,"description":"Floating aqua circles after a victory.","color":"#22d3ee"},
    {"id":"hearts","name":"Heart Burst","price":0,"product":"look_hearts_effect","description":"Pink heart-shaped victory particles.","color":"#fb7185"}
]
const AVATAR_FRAMES := [
    {"id":"classic", "name":"Classic", "price":0, "color":"#a78bfa", "description":"Your original purple outline."},
    {"id":"bronze", "name":"Bronze Explorer", "price":250, "color":"#d49a65", "description":"A warm bronze border."},
    {"id":"ocean", "name":"Ocean Glow", "price":450, "color":"#22d3ee", "description":"Bright aqua highlights."},
    {"id":"royal", "name":"Royal Gold", "price":0, "achievement_claims_required":50, "color":"#facc15", "description":"A golden frame for achievement hunters."},
    {"id":"legend", "name":"Legendary Rose", "price":0, "product":"look_legend_frame", "color":"#fb7185", "description":"A bold rose-colored frame."}
]
const NAME_STYLES = [
    {"id":"classic","name":"Classic","color":"#ffffff","symbol":"","description":"Simple white name"},
    {"id":"sky","name":"Sky Blue","color":"#8ad8ff","symbol":"✦","description":"Bright blue name with a star"},
    {"id":"rose","name":"Rose","color":"#ffb5d1","symbol":"♥","description":"Soft pink name with a heart"},
    {"id":"mint","name":"Mint","color":"#a3f7c5","symbol":"❖","description":"Fresh green name with a flourish","price":250},
    {"id":"gold","name":"Golden","color":"#ffe08a","symbol":"★","description":"A shining golden nameplate","product":"supporter"},
    {"id":"royal","name":"Royal","color":"#d5b5ff","symbol":"♛","description":"Regal violet nameplate","level_required":5},
    {"id":"legend","name":"Legend","color":"#ffca92","symbol":"◆","description":"Exclusive level-ten nameplate","level_required":10}
]
const BANNER_DECORATIONS = [
    {"id":"none","name":"None","symbol":"","description":"A clean, minimal banner"},
    {"id":"sparkles","name":"Sparkles","symbol":"✦","description":"Classic shimmering stars"},
    {"id":"hearts","name":"Hearts","symbol":"♥","description":"A cheerful heart accent"},
    {"id":"crown","name":"Royal Crown","symbol":"♛","description":"A regal banner accent","price":350},
    {"id":"diamonds","name":"Diamonds","symbol":"◆","description":"Sharp crystal decorations","product":"look_diamonds_decoration"},
    {"id":"stars","name":"Champion Stars","symbol":"★","description":"Earned at player level 5","level_required":5},
    {"id":"laurel","name":"Victory Laurel","symbol":"❖","description":"Earned at player level 10","level_required":10},
    {"id":"master_flame","name":"Master Flame","symbol":"✹","description":"Earn 40 total wins across MiniVerse","mastery_wins_required":40},
    {"id":"master_gem","name":"Master Gem","symbol":"✧","description":"Earn 150 total wins across MiniVerse","mastery_wins_required":150},
    {"id":"achievement_star","name":"Achievement Star","symbol":"✪","description":"Claim 25 game achievements","achievement_claims_required":25},
    {"id":"achievement_crown","name":"Achievement Crown","symbol":"♕","description":"Claim all 200 game achievements","achievement_claims_required":200}
]
const MENU_BACKGROUNDS = [
    {"id":"midnight","name":"Midnight","color":"#0b1026","description":"Classic deep-space navy"},
    {"id":"nebula","name":"Nebula","color":"#241239","description":"Violet cosmic haze"},
    {"id":"ocean","name":"Deep Ocean","color":"#082a36","description":"Calm underwater blue"},
    {"id":"forest","name":"Enchanted Forest","color":"#112b25","description":"Rich emerald shadows"},
    {"id":"sunset","name":"Sunset Arcade","color":"#38202e","description":"Warm pink twilight"},
    {"id":"galaxy","name":"Galaxy","color":"#27174b","description":"Deep starry violet","price":300},
    {"id":"lava","name":"Lava","color":"#442019","description":"Glowing volcanic red","product":"look_lava_background"},
    {"id":"ice","name":"Frost","color":"#133c53","description":"Earn at player level 5","level_required":5},
    {"id":"gold","name":"Golden Hour","color":"#443719","description":"Earn at player level 10","level_required":10}
]
const PROFILE_BANNERS = [
    {"id":"starlight","name":"Starlight","color":"#3450a2","description":"A bright blue welcome"},
    {"id":"aurora","name":"Aurora","color":"#286f73","description":"Cool northern lights"},
    {"id":"royal","name":"Royal Purple","color":"#6d3e9b","description":"A bold purple banner"},
    {"id":"ember","name":"Ember","color":"#a14c42","description":"Warm sunset energy"},
    {"id":"prism","name":"Prism","color":"#5c448f","description":"A vivid violet banner","price":250},
    {"id":"champion","name":"Champion","color":"#8d6333","description":"Earn 120 total wins across MiniVerse","mastery_wins_required":120},
    {"id":"supporter","name":"Supporter","color":"#a03d6b","description":"A thank-you from NLan Mobile Studios","product":"supporter"},
    {"id":"explorer","name":"Explorer","color":"#29745c","description":"Earn at player level 5","level_required":5},
    {"id":"legend","name":"Legend","color":"#873d73","description":"Earn at player level 10","level_required":10},
    {"id":"bronze_master","name":"Bronze Master","color":"#77503d","description":"Earn 15 total wins across MiniVerse","mastery_wins_required":15},
    {"id":"diamond_master","name":"Diamond Master","color":"#236e91","description":"Earn 80 total wins across MiniVerse","mastery_wins_required":80},
    {"id":"achievement_hunter","name":"Achievement Hunter","color":"#5b3581","description":"Claim 10 game achievements","achievement_claims_required":10},
    {"id":"achievement_legend","name":"Achievement Legend","color":"#805329","description":"Claim 75 game achievements","achievement_claims_required":75}
]
const CATALOGS := {
    "theme": SHOP_THEMES, "avatar": SHOP_AVATARS, "effect": SHOP_EFFECTS, "frame": AVATAR_FRAMES,
    "name_style": NAME_STYLES, "decoration": BANNER_DECORATIONS, "background": MENU_BACKGROUNDS, "banner": PROFILE_BANNERS
}


# {} when there is no such item.
static func find_item(kind: String, id: String) -> Dictionary:
    for item in CATALOGS.get(kind, []):
        if str(item["id"]) == id:
            return item
    return {}


# "money", "earned", "coins" or "free". Anything with a product or a goal is never sold for coins, even if it also has a price.
static func unlock_type(item: Dictionary) -> String:
    if str(item.get("product", "")) != "":
        return "money"
    for goal in ["level_required", "mastery_wins_required", "achievement_claims_required"]:
        if int(item.get(goal, 0)) > 0:
            return "earned"
    return "coins" if int(item.get("price", 0)) > 0 else "free"
