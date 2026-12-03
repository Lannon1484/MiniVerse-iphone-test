extends RefCounted
# Phase 61: every reward amount, price and cosmetic unlock in one place. Change numbers here, then run RUN_TESTS.bat.
# Each cosmetic has exactly one unlock type:
#   real money - "product": a one-time product in PRODUCTS, whose "unlocks" lists the item. Never sold for coins.
#   earned     - "level_required", "levels_cleared_required" (different levels cleared, in any game) or
#                "achievement_claims_required" (claimed game achievements). Never sold.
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
    {"count": 10, "title": "MiniVerse Traveler", "coins": 40}
]
# Counts themes, avatars, frames, effects and badges. Every step can be reached without paying.
const COSMETIC_REWARD_MILESTONES := [
    {"count": 4, "coins": 10},
    {"count": 8, "coins": 20},
    {"count": 12, "coins": 30},
    {"count": 16, "coins": 45}
]
# Four goals in every game. "type" is "levels" (different levels cleared), "top_level" (highest level cleared) or
# "three_star" (levels with 3 stars). Casual bots won level 15 at least 45% of the time in the 14 games most likely to be too
# hard, but never won level 20 in Whack-a-Mole. Test the hard games again before raising it.
const GAME_ACHIEVEMENT_TIERS = [
    {"id":"first_win","name":"Off the Mark","type":"levels","target":1,"coins":3,"desc":"Clear your first level"},
    {"id":"level_10","name":"Double Digits","type":"top_level","target":10,"coins":5,"desc":"Clear level 10"},
    {"id":"level_15","name":"Skilled Player","type":"top_level","target":15,"coins":8,"desc":"Clear level 15"},
    {"id":"stars_10","name":"Star Seeker","type":"three_star","target":10,"coins":6,"desc":"Get 3 stars on 10 different levels"}
]
# "wins" is the number of different levels cleared in that game. It is part of the saved claim keys, so don't rename or change it.
const MASTERY_TIERS = [
    {"wins":3,"name":"Bronze","coins":5},
    {"wins":10,"name":"Silver","coins":10},
    {"wins":25,"name":"Gold","coins":15},
    {"wins":50,"name":"Diamond","coins":25}
]
# "stat" is measured by _goal_stat() in main.gd. Only the beginner goals count rounds or repeated wins.
const ACHIEVEMENT_INFO := [
    {"id":"first_play", "title":"First Steps", "desc":"Play your first mini-game.", "stat":"rounds", "goal":1, "coins":5, "xp":30},
    {"id":"first_win", "title":"First Victory", "desc":"Win your first round.", "stat":"wins", "goal":1, "coins":8, "xp":50},
    {"id":"five_plays", "title":"Getting Started", "desc":"Play 5 rounds.", "stat":"rounds", "goal":5, "coins":10, "xp":60},
    {"id":"five_wins", "title":"Rising Star", "desc":"Win 5 rounds.", "stat":"wins", "goal":5, "coins":10, "xp":100},
    {"id":"twenty_plays", "title":"Arcade Regular", "desc":"Play 20 rounds.", "stat":"rounds", "goal":20, "coins":10, "xp":150},
    {"id":"twenty_wins", "title":"On a Roll", "desc":"Win 20 rounds.", "stat":"wins", "goal":20, "coins":15, "xp":250},
    {"id":"explorer", "title":"World Explorer", "desc":"Try 10 different mini-games.", "stat":"games_played", "goal":10, "coins":15, "xp":180},
    {"id":"levels_10", "title":"Climbing Up", "desc":"Clear 10 different levels.", "stat":"levels", "goal":10, "coins":5, "xp":30},
    {"id":"levels_50", "title":"Level Hopper", "desc":"Clear 50 different levels.", "stat":"levels", "goal":50, "coins":8, "xp":60},
    {"id":"levels_150", "title":"Unstoppable", "desc":"Clear 150 different levels.", "stat":"levels", "goal":150, "coins":12, "xp":90},
    {"id":"levels_500", "title":"Powerhouse", "desc":"Clear 500 different levels.", "stat":"levels", "goal":500, "coins":20, "xp":130},
    {"id":"levels_1000", "title":"Thousand Club", "desc":"Clear 1,000 different levels.", "stat":"levels", "goal":1000, "coins":30, "xp":180},
    {"id":"stars_10", "title":"Bright Spark", "desc":"Get 3 stars on 10 different levels.", "stat":"three_star", "goal":10, "coins":4, "xp":35},
    {"id":"stars_50", "title":"Star Student", "desc":"Get 3 stars on 50 different levels.", "stat":"three_star", "goal":50, "coins":10, "xp":75},
    {"id":"stars_250", "title":"Constellation", "desc":"Get 3 stars on 250 different levels.", "stat":"three_star", "goal":250, "coins":20, "xp":130},
    {"id":"games_10", "title":"All-Rounder", "desc":"Win in 10 different games.", "stat":"games_won", "goal":10, "coins":5, "xp":30},
    {"id":"games_25", "title":"Multi-Talented", "desc":"Win in 25 different games.", "stat":"games_won", "goal":25, "coins":10, "xp":50},
    {"id":"games_50", "title":"Grand Slam", "desc":"Win in all 50 games.", "stat":"games_won", "goal":50, "coins":15, "xp":80},
    {"id":"level_10", "title":"Warming Up", "desc":"Clear level 10 in any game.", "stat":"top_level", "goal":10, "coins":3, "xp":25},
    {"id":"level_25", "title":"Halfway There", "desc":"Clear level 25 in any game.", "stat":"top_level", "goal":25, "coins":6, "xp":45},
    {"id":"level_50", "title":"Peak Performer", "desc":"Clear level 50 in any game.", "stat":"top_level", "goal":50, "coins":12, "xp":65}
]
# Can't be earned any more. Players who earned them still see them.
const RETIRED_ACHIEVEMENTS := {
    "score_500":"High Scorer", "game_fast":"Quick Reflexes", "game_merge":"Merge Master", "game_stack":"Tower Builder", "game_memory":"Memory Keeper",
    "game_whack":"Mole Hunter", "game_sort":"Color Expert", "game_snake":"Snake Charmer", "game_dots":"Pathfinder", "game_hopper":"Sky Explorer", "game_rhythm":"Rhythm Star"
}
# Titles and badges use the same goals. Once earned, they are saved and never lost. No "stat" means everyone has it.
const PROFILE_TITLES := [
    {"id":"explorer", "name":"MiniVerse Explorer", "requirement":"Available from the beginning."},
    {"id":"regular", "name":"Arcade Fan", "requirement":"Clear 10 different levels.", "stat":"levels", "goal":10},
    {"id":"champion", "name":"Victory Champion", "requirement":"Clear 25 different levels.", "stat":"levels", "goal":25},
    {"id":"collector", "name":"Star Collector", "requirement":"Get 3 stars on 20 different levels.", "stat":"three_star", "goal":20},
    {"id":"hunter", "name":"Goal Getter", "requirement":"Earn 10 MiniVerse achievements.", "stat":"achievements", "goal":10},
    {"id":"veteran", "name":"Arcade Veteran", "requirement":"Clear 100 different levels.", "stat":"levels", "goal":100},
    {"id":"summit", "name":"Summit Seeker", "requirement":"Clear level 50 in any game.", "stat":"top_level", "goal":50},
    {"id":"tourist", "name":"Grand Tourist", "requirement":"Win in all 50 games.", "stat":"games_won", "goal":50},
    {"id":"perfectionist", "name":"Perfectionist", "requirement":"Get 3 stars on 250 different levels.", "stat":"three_star", "goal":250},
    {"id":"level_legend", "name":"Level Legend", "requirement":"Clear 1,000 different levels.", "stat":"levels", "goal":1000},
    {"id":"master", "name":"Master of MiniVerse", "requirement":"Reach Gold mastery in all 50 games.", "stat":"gold_games", "goal":50}
]
const PROFILE_BADGES := [
    {"id":"rookie","name":"Welcome","symbol":"★","color":"#a78bfa","requirement":"Available from the start"},
    {"id":"explorer","name":"Scout","symbol":"✦","color":"#38bdf8","requirement":"Play 3 different games","stat":"games_played","goal":3},
    {"id":"collector","name":"Collector","symbol":"◆","color":"#facc15","requirement":"Play 5 different games","stat":"games_played","goal":5},
    {"id":"champion","name":"Victor","symbol":"✹","color":"#fb923c","requirement":"Clear 25 different levels","stat":"levels","goal":25},
    {"id":"veteran","name":"Veteran","symbol":"✿","color":"#34d399","requirement":"Clear 100 different levels","stat":"levels","goal":100},
    {"id":"legend","name":"Living Legend","symbol":"✧","color":"#fb7185","requirement":"Reach player level 50","stat":"player_level","goal":50}
]
# Claimed game achievements and different levels cleared that unlock a cosmetic. The last achievement goal is all of them:
# 50 games x 4.
const ACHIEVEMENT_MILESTONES := [10, 25, 50, 75, 100, 200]
const LEVEL_MILESTONES := [15, 30, 40, 60, 80, 100, 120, 150]

# The 61.1 rules, used once to give players everything they had earned. Frozen: never change these, even if the numbers
# above change.
const OLD_RULES := {
    "game_goals": [
        {"id":"first_steps","type":"plays","target":1,"coins":2}, {"id":"regular","type":"plays","target":10,"coins":6},
        {"id":"first_win","type":"wins","target":1,"coins":4}, {"id":"dedicated","type":"wins","target":15,"coins":10}
    ],
    "mastery": {3: 5, 10: 10, 25: 15, 50: 25},
    "looks_by_wins": [
        ["avatar", "slime", 30], ["effect", "ocean", 60], ["decoration", "master_flame", 40], ["decoration", "master_gem", 150],
        ["banner", "bronze_master", 15], ["banner", "diamond_master", 80], ["banner", "champion", 120]
    ],
    "looks_by_claims": [
        ["frame", "royal", 50], ["decoration", "achievement_star", 25], ["decoration", "achievement_crown", 200],
        ["banner", "achievement_hunter", 10], ["banner", "achievement_legend", 75]
    ]
}

# ---- rewarded ads ----
const AD_DAILY_CAP := 5
const AD_COOLDOWN_S := 30
const FREE_COINS_AD := 10
# 74.0: the Ad Skip Pass, a subscription. While it's active, a skip pays an ad's coins without watching it. A skip
# still counts as one of the day's AD_DAILY_CAP ads, so the pass saves time but pays no extra coins.
const AD_SKIP_PASS := "ad_skip_pass"
const AD_SKIPS_PER_DAY := 5
const PASS_DAYS := 30
const AD_BONUS_MIN := 5
const AD_BONUS_MAX := 40

# ---- games for sale (73.0) ----
# These 10 come with the app. Every other game is bought on its own for coins, or 4 at a time in a pack (see PRODUCTS).
const FREE_GAMES := ["fast", "merge", "stack", "memory", "whack", "sort", "snake", "dots", "hopper", "rhythm"]
const GAME_PRICE := 500


# The pack that sells a game, or {} for a free game.
static func game_pack(game_id: String) -> Dictionary:
    for product in PRODUCTS:
        for unlock in product.get("unlocks", []):
            if str(unlock["kind"]) == "game" and str(unlock["id"]) == game_id:
                return product
    return {}


static func game_packs() -> Array:
    return PRODUCTS.filter(func(product): return not product.get("unlocks", []).is_empty() and str(product["unlocks"][0]["kind"]) == "game")


# ---- real money ----
# Product ids are saved in players' purchases and registered with the app stores: never rename or delete one that has been sold.
# "mock_price" is for the test store only. A real store supplies its own local price.
const PRODUCTS := [
    {"id": "coins_small", "name": "Pocket of Coins", "kind": "consumable", "coins": 500, "mock_price": "$0.99", "blurb": "Enough for one or two new looks."},
    {"id": "coins_medium", "name": "Bag of Coins", "kind": "consumable", "coins": 1700, "mock_price": "$2.99", "blurb": "About 13% more coins per dollar than the Pocket."},
    {"id": "coins_large", "name": "Chest of Coins", "kind": "consumable", "coins": 3600, "mock_price": "$5.99", "blurb": "Best value: about 19% more coins per dollar than the Pocket."},
    {"id": "supporter", "name": "Supporter Pack", "kind": "non_consumable", "coins": 1500, "mock_price": "$4.99", "blurb": "1,500 coins, plus the Golden name style and Supporter banner, which are only in this pack. Restoring brings back the looks, not the coins.", "unlocks": [{"kind": "name_style", "id": "gold"}, {"kind": "banner", "id": "supporter"}]},
    {"id": "look_dragonfire_theme", "name": "Dragonfire Peak Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$3.99", "blurb": "A dragon flies past an erupting volcano. Embers rise behind every menu.", "unlocks": [{"kind": "theme", "id": "dragonfire"}]},
    {"id": "look_cosmic_theme", "name": "Cosmic Voyage Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Shooting stars cross a sky of planets and glowing clouds.", "unlocks": [{"kind": "theme", "id": "cosmic"}]},
    {"id": "look_neon_city_theme", "name": "Neon City Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Flying cars and falling rain above a bright city.", "unlocks": [{"kind": "theme", "id": "neon_city"}]},
    {"id": "look_firefly_theme", "name": "Firefly Forest Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Fireflies drift between tall trees and glowing mushrooms.", "unlocks": [{"kind": "theme", "id": "firefly"}]},
    {"id": "look_coral_theme", "name": "Coral Kingdom Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Fish swim and bubbles rise around an undersea castle.", "unlocks": [{"kind": "theme", "id": "coral"}]},
    {"id": "look_sakura_theme", "name": "Sakura Dreams Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Cherry blossom petals fall past a moonlit pagoda.", "unlocks": [{"kind": "theme", "id": "sakura"}]},
    {"id": "look_rose_theme", "name": "Rose Sparkle Theme", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Hearts float through a moonlit rose garden.", "unlocks": [{"kind": "theme", "id": "rose"}]},
    {"id": "look_dragon_avatar", "name": "Baby Dragon Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$3.99", "blurb": "Flaps its wings and puffs out fire.", "unlocks": [{"kind": "avatar", "id": "dragon"}]},
    {"id": "look_unicorn_avatar", "name": "Rainbow Unicorn Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "A rippling rainbow mane and a glowing golden horn.", "unlocks": [{"kind": "avatar", "id": "unicorn"}]},
    {"id": "look_astronaut_avatar", "name": "Space Hamster Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Its helmet glints as a planet drifts by.", "unlocks": [{"kind": "avatar", "id": "astronaut"}]},
    {"id": "look_ninja_avatar", "name": "Red Panda Ninja Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Its headband flutters as petals fall.", "unlocks": [{"kind": "avatar", "id": "ninja"}]},
    {"id": "look_ghost_avatar", "name": "Lantern Ghost Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "Floats along with a flickering lantern.", "unlocks": [{"kind": "avatar", "id": "ghost"}]},
    {"id": "look_pirate_avatar", "name": "Captain Parrot Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "A parrot captain on the rolling sea.", "unlocks": [{"kind": "avatar", "id": "pirate"}]},
    {"id": "look_robot_avatar", "name": "Pocket Robot Avatar", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Flashing lights and a heart that pulses.", "unlocks": [{"kind": "avatar", "id": "robot"}]},
    {"id": "look_hearts_effect", "name": "Heart Burst Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A big heart beats as hearts float away after every win.", "unlocks": [{"kind": "effect", "id": "hearts"}]},
    {"id": "look_fireworks_effect", "name": "Fireworks Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Rockets rise and burst into colorful sparks after every win.", "unlocks": [{"kind": "effect", "id": "fireworks"}]},
    {"id": "look_dragon_effect", "name": "Dragon Flight Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "A dragon flies past, breathing fire and dropping gold.", "unlocks": [{"kind": "effect", "id": "dragon"}]},
    {"id": "look_butterflies_effect", "name": "Butterfly Flight Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A cloud of butterflies flutters up after every win.", "unlocks": [{"kind": "effect", "id": "butterflies"}]},
    {"id": "look_rockets_effect", "name": "Rocket Launch Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Three rockets blast off in a trail of smoke.", "unlocks": [{"kind": "effect", "id": "rockets"}]},
    {"id": "look_unicorn_effect", "name": "Rainbow Unicorn Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A unicorn gallops by on a rainbow.", "unlocks": [{"kind": "effect", "id": "unicorn"}]},
    {"id": "look_cosmic_effect", "name": "Cosmic Portal Effect", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A galaxy swirls open, and stars and planets stream out.", "unlocks": [{"kind": "effect", "id": "cosmic"}]},
    {"id": "look_dragon_frame", "name": "Dragon Guardian Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "A dragon curls around your avatar and breathes fire.", "unlocks": [{"kind": "frame", "id": "dragon"}]},
    {"id": "look_legend_frame", "name": "Legendary Rose Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Petals drift past blooming roses.", "unlocks": [{"kind": "frame", "id": "legend"}]},
    {"id": "look_butterfly_frame", "name": "Butterfly Garden Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Butterflies flutter over the flowers.", "unlocks": [{"kind": "frame", "id": "butterfly"}]},
    {"id": "look_storm_frame", "name": "Thunderstorm Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Rain falls and lightning glows softly.", "unlocks": [{"kind": "frame", "id": "storm"}]},
    {"id": "look_arcade_frame", "name": "Arcade Lights Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Colorful bulbs light up in turn.", "unlocks": [{"kind": "frame", "id": "arcade"}]},
    {"id": "look_koi_frame", "name": "Koi Pond Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Koi swim past the lilies.", "unlocks": [{"kind": "frame", "id": "koi"}]},
    {"id": "look_orbit_frame", "name": "Starry Orbit Frame", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Planets and a comet circle your avatar.", "unlocks": [{"kind": "frame", "id": "orbit"}]},
    {"id": "look_dragon_name", "name": "Dragon's Roar Name Style", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A dragon guards your name and breathes fire.", "unlocks": [{"kind": "name_style", "id": "dragon"}]},
    {"id": "look_inferno_name", "name": "Inferno Name Style", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Your name burns above the embers.", "unlocks": [{"kind": "name_style", "id": "inferno"}]},
    {"id": "look_rainbow_name", "name": "Rainbow Wave Name Style", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Rainbow letters ripple and flow.", "unlocks": [{"kind": "name_style", "id": "rainbow"}]},
    {"id": "look_neon_name", "name": "Neon Sign Name Style", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "A glowing sign with lights that take turns.", "unlocks": [{"kind": "name_style", "id": "neon"}]},
    {"id": "look_garden_name", "name": "Enchanted Garden Name Style", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Fireflies glow and a butterfly flutters.", "unlocks": [{"kind": "name_style", "id": "garden"}]},
    {"id": "look_dragon_banner", "name": "Dragon's Hoard Banner", "kind": "non_consumable", "coins": 0, "mock_price": "$2.99", "blurb": "A dragon guards its gold and breathes fire.", "unlocks": [{"kind": "banner", "id": "dragon"}]},
    {"id": "look_whale_banner", "name": "Whale Song Banner", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A whale swims past glowing jellyfish.", "unlocks": [{"kind": "banner", "id": "whale"}]},
    {"id": "look_rocket_banner", "name": "Rocket Voyage Banner", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A rocket flies past planets and rushing stars.", "unlocks": [{"kind": "banner", "id": "rocket"}]},
    {"id": "look_carnival_banner", "name": "Carnival Night Banner", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A Ferris wheel turns under colorful lights.", "unlocks": [{"kind": "banner", "id": "carnival"}]},
    {"id": "look_racer_banner", "name": "Neon Racer Banner", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A sports car races into a neon sunset.", "unlocks": [{"kind": "banner", "id": "racer"}]},
    {"id": "look_diamonds_decoration", "name": "Diamonds Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Giant crystals glitter in every corner of your banner.", "unlocks": [{"kind": "decoration", "id": "diamonds"}]},
    {"id": "look_dragon_decoration", "name": "Dragon Guard Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "A dragon climbs your banner and breathes fire.", "unlocks": [{"kind": "decoration", "id": "dragon"}]},
    {"id": "look_kitten_decoration", "name": "Playful Kitten Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "A kitten blinks and watches its yarn.", "unlocks": [{"kind": "decoration", "id": "kitten"}]},
    {"id": "look_lights_decoration", "name": "Fairy Lights Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Colorful lights take turns glowing.", "unlocks": [{"kind": "decoration", "id": "lights"}]},
    {"id": "look_butterflies_decoration", "name": "Butterflies Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Butterflies flutter over the flowers.", "unlocks": [{"kind": "decoration", "id": "butterflies"}]},
    {"id": "look_blossom_decoration", "name": "Cherry Blossom Decoration", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Petals drift down from a blooming branch.", "unlocks": [{"kind": "decoration", "id": "blossom"}]},
    {"id": "look_warp_background", "name": "Warp Speed Background", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Stars rush past behind your menus, as if you're flying through space.", "unlocks": [{"kind": "background", "id": "warp"}]},
    {"id": "look_rain_background", "name": "Neon Rain Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Bright rain falls and ripples behind your menus.", "unlocks": [{"kind": "background", "id": "rain"}]},
    {"id": "look_fireflies_background", "name": "Firefly Night Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Fireflies drift and glow behind your menus.", "unlocks": [{"kind": "background", "id": "fireflies"}]},
    {"id": "look_snow_background", "name": "Snow Globe Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Snow falls gently behind your menus.", "unlocks": [{"kind": "background", "id": "snow"}]},
    {"id": "look_jellyfish_background", "name": "Jellyfish Drift Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Glowing jellyfish float up behind your menus.", "unlocks": [{"kind": "background", "id": "jellyfish"}]},
    {"id": "look_lava_background", "name": "Lava Background", "kind": "non_consumable", "coins": 0, "mock_price": "$0.99", "blurb": "Embers rise from glowing cracks behind your menus.", "unlocks": [{"kind": "background", "id": "lava"}]},
    # 74.0: a monthly subscription. A real store reports when it renews or ends; the test store lasts PASS_DAYS.
    {"id": "ad_skip_pass", "name": "Ad Skip Pass", "kind": "subscription", "coins": 0, "mock_price": "$4.99", "period": "MONTH", "blurb": "5 ad skips every day: get an ad's coins straight away, without watching it. Renews every month until you cancel."},
    # 73.0: the games for sale, 4 to a pack. Each game is in exactly one pack.
    {"id": "games_reflex", "name": "Reflex Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Neon Dodge, Fruit Catch, Rune Runner and Crystal Slicer.", "unlocks": [{"kind": "game", "id": "dodge"}, {"kind": "game", "id": "fruit"}, {"kind": "game", "id": "runner"}, {"kind": "game", "id": "slicer"}]},
    {"id": "games_timing", "name": "Timing Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Forge Master, Pulse Pop, Stop the Clock and Lantern Lift.", "unlocks": [{"kind": "game", "id": "forge"}, {"kind": "game", "id": "pulse"}, {"kind": "game", "id": "clock"}, {"kind": "game", "id": "lift"}]},
    {"id": "games_logic", "name": "Logic Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Lantern Lights, Pipe Flow, Paint Flood and Rune Squares.", "unlocks": [{"kind": "game", "id": "lights"}, {"kind": "game", "id": "pipes"}, {"kind": "game", "id": "flood"}, {"kind": "game", "id": "runes"}]},
    {"id": "games_puzzle", "name": "Puzzle Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Tile Slide, Bubble Burst, Gem Blocks and Crystal Swap.", "unlocks": [{"kind": "game", "id": "slide"}, {"kind": "game", "id": "bubble"}, {"kind": "game", "id": "gems"}, {"kind": "game", "id": "swap"}]},
    {"id": "games_quick", "name": "Quick Eye Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Echo Tiles, Flash Count, Gate Sorter and Meteor Mender.", "unlocks": [{"kind": "game", "id": "echo"}, {"kind": "game", "id": "flash"}, {"kind": "game", "id": "sorter"}, {"kind": "game", "id": "mender"}]},
    {"id": "games_path", "name": "Path Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Number Trail, Treasure Maze, Herd Home and Ice Glide.", "unlocks": [{"kind": "game", "id": "trail"}, {"kind": "game", "id": "maze"}, {"kind": "game", "id": "herd"}, {"kind": "game", "id": "glide"}]},
    {"id": "games_aim", "name": "Aim Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Orbit Shot, Cannon Cove, Sling Sprites and Ricochet Rally.", "unlocks": [{"kind": "game", "id": "orbit"}, {"kind": "game", "id": "cove"}, {"kind": "game", "id": "sprites"}, {"kind": "game", "id": "rally"}]},
    {"id": "games_arcade", "name": "Arcade Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Bounce Bricks, Bumper Bounce, Claw Grab and Star Guard.", "unlocks": [{"kind": "game", "id": "bricks"}, {"kind": "game", "id": "bumper"}, {"kind": "game", "id": "claw"}, {"kind": "game", "id": "guard"}]},
    {"id": "games_brain", "name": "Brain Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Mirror Maze, Block Fit, Number Bridges and Pair Pyramid.", "unlocks": [{"kind": "game", "id": "mirror"}, {"kind": "game", "id": "blocks"}, {"kind": "game", "id": "bridges"}, {"kind": "game", "id": "pyramid"}]},
    {"id": "games_wildcard", "name": "Wildcard Games Pack", "kind": "non_consumable", "coins": 0, "mock_price": "$1.99", "blurb": "Meadow Golf, Lane Defender, Color Blend and Dice Quest.", "unlocks": [{"kind": "game", "id": "golf"}, {"kind": "game", "id": "lane"}, {"kind": "game", "id": "blend"}, {"kind": "game", "id": "dice"}]}
]

# ---- cosmetics ----
# "color" is for selected tabs and main buttons. The rest of each theme's look is in theme_looks.gd.
const SHOP_THEMES := [
    {"id":"classic", "name":"Classic Portal", "price":0, "color":"#a78bfa", "description":"The original MiniVerse look."},
    {"id":"sunset", "name":"Sunset Glow", "price":300, "color":"#ffb04a", "description":"Palm trees and a huge setting sun."},
    {"id":"ocean", "name":"Ocean Breeze", "price":500, "color":"#7fe3f5", "description":"A lighthouse and a little boat at sea."},
    {"id":"autumn", "name":"Autumn Grove", "price":600, "color":"#ffa347", "description":"Red and gold trees on misty hills."},
    {"id":"emerald", "name":"Emerald Magic", "price":700, "color":"#d8a8ff", "description":"A hidden castle and giant green crystals."},
    {"id":"frost", "name":"Frostfall", "price":900, "color":"#8dffb0", "description":"Northern lights over a snowy cabin."},
    {"id":"candy", "name":"Candy Carnival", "price":1200, "color":"#9df5e6", "description":"Lollipops, sprinkles and a rainbow."},
    {"id":"challenger", "name":"Challenger Flame", "price":0, "level_required":10, "color":"#a8d8ff", "description":"Level 10 reward. A torchlit arena."},
    {"id":"champion", "name":"Champion Gold", "price":0, "level_required":20, "color":"#facc15", "description":"Level 20 reward. A golden trophy in a royal temple."},
    {"id":"master", "name":"Arcade Master Neon", "price":0, "level_required":35, "color":"#ffd86b", "description":"Level 35 reward. A glowing retro horizon."},
    {"id":"legend", "name":"Arcade Legend", "price":0, "level_required":50, "color":"#8ff2e2", "description":"Level 50 reward. Moving lights and stars around floating castles."},
    {"id":"meadow", "name":"Moonlit Meadow", "price":0, "levels_cleared_required":100, "color":"#ffe9a0", "description":"A windmill and flowers under a full moon."},
    {"id":"cavern", "name":"Crystal Cavern", "price":0, "achievement_claims_required":100, "color":"#86ffcb", "description":"Glowing crystals around a hidden pool."},
    {"id":"dragonfire", "name":"Dragonfire Peak", "price":0, "product":"look_dragonfire_theme", "color":"#ff9350", "description":"Moving scene: a dragon flies past an erupting volcano."},
    {"id":"cosmic", "name":"Cosmic Voyage", "price":0, "product":"look_cosmic_theme", "color":"#84f2d4", "description":"Moving scene: shooting stars cross a sky of planets."},
    {"id":"neon_city", "name":"Neon City", "price":0, "product":"look_neon_city_theme", "color":"#ffe45c", "description":"Moving scene: flying cars and rain above a bright city."},
    {"id":"firefly", "name":"Firefly Forest", "price":0, "product":"look_firefly_theme", "color":"#ffd45e", "description":"Moving scene: fireflies among glowing mushrooms."},
    {"id":"coral", "name":"Coral Kingdom", "price":0, "product":"look_coral_theme", "color":"#ff9c8f", "description":"Moving scene: fish swim around an undersea castle."},
    {"id":"sakura", "name":"Sakura Dreams", "price":0, "product":"look_sakura_theme", "color":"#ff9fc4", "description":"Moving scene: petals fall past a moonlit pagoda."},
    {"id":"rose", "name":"Rose Sparkle", "price":0, "product":"look_rose_theme", "color":"#ff93ad", "description":"Moving scene: hearts float through a rose garden."}
]
# Drawn by avatar_art.gd. Every avatar reacts when a level ends. Every premium avatar also moves.
const SHOP_AVATARS := [
    {"id":"star","name":"Star Sprite","price":0,"color":"#facc15","description":"Your first MiniVerse friend."},
    {"id":"frog","name":"Lily Frog","price":250,"color":"#8ee07a","description":"Never goes out without a flower."},
    {"id":"fox","name":"Forest Fox","price":350,"color":"#fb923c","description":"Clever, cozy and ready for autumn."},
    {"id":"cat","name":"Moon Cat","price":500,"color":"#a78bfa","description":"Up all night, watching the stars."},
    {"id":"panda","name":"Bamboo Panda","price":650,"color":"#a3d977","description":"Always has a snack nearby."},
    {"id":"owl","name":"Professor Owl","price":800,"color":"#e0a56a","description":"A monocle, a bow tie and good advice."},
    {"id":"axolotl","name":"Bubbly Axolotl","price":1000,"color":"#ff9dbd","description":"A happy swimmer with feathery gills."},
    {"id":"slime","name":"Happy Slime","price":0,"levels_cleared_required":30,"color":"#34d399","description":"Squishy, with a sprout on top."},
    {"id":"knight","name":"Arena Knight","price":0,"level_required":10,"color":"#b9c6e4","description":"Level 10 reward. Shining armor and a red plume."},
    {"id":"wizard","name":"Mouse Wizard","price":0,"level_required":25,"color":"#a99bff","description":"Level 25 reward. Small mouse, big magic."},
    {"id":"golem","name":"Crystal Golem","price":0,"achievement_claims_required":75,"color":"#7de3f5","description":"Solid stone with glowing crystals."},
    {"id":"lion","name":"Royal Lion","price":0,"levels_cleared_required":150,"color":"#ffc45c","description":"A golden crown for a true champion."},
    {"id":"phoenix","name":"Blazing Phoenix","price":0,"level_required":50,"color":"#ff9a5c","description":"Level 50 reward. Moves: its feathers burn and flicker."},
    {"id":"dragon","name":"Baby Dragon","price":0,"product":"look_dragon_avatar","color":"#b08cff","description":"Moves: flaps its wings and puffs out fire."},
    {"id":"unicorn","name":"Rainbow Unicorn","price":0,"product":"look_unicorn_avatar","color":"#ffa3d6","description":"Moves: a rippling rainbow mane and a glowing horn."},
    {"id":"astronaut","name":"Space Hamster","price":0,"product":"look_astronaut_avatar","color":"#a5b4ff","description":"Moves: its helmet glints as a planet drifts by."},
    {"id":"ninja","name":"Red Panda Ninja","price":0,"product":"look_ninja_avatar","color":"#ff8a8f","description":"Moves: its headband flutters as petals fall."},
    {"id":"ghost","name":"Lantern Ghost","price":0,"product":"look_ghost_avatar","color":"#c9b8ff","description":"Moves: floats along with a flickering lantern."},
    {"id":"pirate","name":"Captain Parrot","price":0,"product":"look_pirate_avatar","color":"#7fd0f0","description":"Moves: sails over rolling waves."},
    {"id":"robot","name":"Pocket Robot","price":0,"product":"look_robot_avatar","color":"#67e8f9","description":"Moves: flashing lights and a pulsing heart."}
]
# Drawn by effect_art.gd. They play after every win. The premium ones are the biggest shows.
const SHOP_EFFECTS := [
    {"id":"classic", "name":"Classic Confetti", "price":0, "color":"#a78bfa", "description":"The original rainbow confetti."},
    {"id":"balloons", "name":"Balloon Party", "price":250, "color":"#ff9fbf", "description":"Colorful balloons float up."},
    {"id":"leaves", "name":"Autumn Leaves", "price":350, "color":"#ffa347", "description":"Red and gold leaves swirl down."},
    {"id":"starlight", "name":"Starlight Shower", "price":450, "color":"#facc15", "description":"Glowing golden stars rain down."},
    {"id":"snow", "name":"Snowfall", "price":600, "color":"#bfe9ff", "description":"Soft snowflakes drift down."},
    {"id":"gems", "name":"Gem Rain", "price":800, "color":"#5fe0ff", "description":"Bright gems fall and bounce."},
    {"id":"coins", "name":"Coin Fountain", "price":1000, "color":"#ffd84a", "description":"Spinning gold pieces burst up and rain down."},
    {"id":"poppers", "name":"Party Poppers", "price":0, "level_required":15, "color":"#ff8fcb", "description":"Level 15 reward. Two poppers shoot confetti and streamers."},
    {"id":"comets", "name":"Shooting Stars", "price":0, "level_required":30, "color":"#a8d8ff", "description":"Level 30 reward. Stars streak across the sky."},
    {"id":"ocean", "name":"Ocean Bubbles", "price":0, "levels_cleared_required":60, "color":"#22d3ee", "description":"Bubbles rise, wobble and pop."},
    {"id":"trophies", "name":"Trophy Rain", "price":0, "achievement_claims_required":50, "color":"#ffcf4a", "description":"Golden trophies and medals fall."},
    {"id":"rainbow", "name":"Rainbow Bridge", "price":0, "levels_cleared_required":120, "color":"#ffb3d9", "description":"A rainbow grows across the screen and stars fall from it."},
    {"id":"supernova", "name":"Supernova", "price":0, "achievement_claims_required":200, "color":"#c9a8ff", "description":"A star bursts with rings of light and a shower of stars."},
    {"id":"hearts", "name":"Heart Burst", "price":0, "product":"look_hearts_effect", "color":"#fb7185", "description":"A big heart beats as hearts float away."},
    {"id":"fireworks", "name":"Fireworks", "price":0, "product":"look_fireworks_effect", "color":"#ff9a5c", "description":"Rockets rise and burst into colorful sparks."},
    {"id":"dragon", "name":"Dragon Flight", "price":0, "product":"look_dragon_effect", "color":"#b08cff", "description":"A dragon flies past, breathing fire and dropping gold."},
    {"id":"butterflies", "name":"Butterfly Flight", "price":0, "product":"look_butterflies_effect", "color":"#ff9fe0", "description":"A cloud of butterflies flutters up."},
    {"id":"rockets", "name":"Rocket Launch", "price":0, "product":"look_rockets_effect", "color":"#ff8a8f", "description":"Three rockets blast off in a trail of smoke."},
    {"id":"unicorn", "name":"Rainbow Unicorn", "price":0, "product":"look_unicorn_effect", "color":"#ffa3d6", "description":"A unicorn gallops by on a rainbow."},
    {"id":"cosmic", "name":"Cosmic Portal", "price":0, "product":"look_cosmic_effect", "color":"#9f8cff", "description":"A galaxy swirls open, and stars and planets stream out."}
]
# Drawn by frame_art.gd. Every premium frame moves.
const AVATAR_FRAMES := [
    {"id":"classic", "name":"Classic", "price":0, "color":"#a78bfa", "description":"Your original purple frame."},
    {"id":"bronze", "name":"Bronze Explorer", "price":250, "color":"#d49a65", "description":"Riveted bronze with a compass on top."},
    {"id":"vine", "name":"Garden Vine", "price":350, "color":"#8ed66b", "description":"A leafy vine and bright flowers."},
    {"id":"ocean", "name":"Ocean Glow", "price":450, "color":"#22d3ee", "description":"Waves, pearls and a pink shell."},
    {"id":"candy", "name":"Candy Cane", "price":600, "color":"#ff8296", "description":"Minty stripes, swirly sweets and a bow."},
    {"id":"gears", "name":"Clockwork", "price":800, "color":"#e0b25c", "description":"Brass rails and six shiny gears."},
    {"id":"frost", "name":"Frosty Peaks", "price":1000, "color":"#9fdcff", "description":"Snow, icicles and sharp ice crystals."},
    {"id":"arena", "name":"Arena Shield", "price":0, "level_required":15, "color":"#a9bbdb", "description":"Level 15 reward. Steel, banners and crossed swords."},
    {"id":"moon", "name":"Moonlit Night", "price":0, "level_required":30, "color":"#9d93f5", "description":"Level 30 reward. A crescent moon above the clouds."},
    {"id":"laurel", "name":"Victory Laurel", "price":0, "levels_cleared_required":60, "color":"#6fcf97", "description":"Golden leaves and a winner's ribbon."},
    {"id":"gem", "name":"Gemstone Vault", "price":0, "levels_cleared_required":120, "color":"#9fb0ff", "description":"Big, bright jewels in every corner."},
    {"id":"royal", "name":"Royal Gold", "price":0, "achievement_claims_required":50, "color":"#facc15", "description":"A golden crown for achievement hunters."},
    {"id":"eternal", "name":"Eternal Star", "price":0, "achievement_claims_required":200, "color":"#ffd1f0", "description":"Moves: lights race around a rainbow. The hardest frame to earn."},
    {"id":"dragon", "name":"Dragon Guardian", "price":0, "product":"look_dragon_frame", "color":"#b08cff", "description":"Moves: a dragon curls around you and breathes fire."},
    {"id":"legend", "name":"Legendary Rose", "price":0, "product":"look_legend_frame", "color":"#fb7185", "description":"Moves: petals drift past blooming roses."},
    {"id":"butterfly", "name":"Butterfly Garden", "price":0, "product":"look_butterfly_frame", "color":"#7fdcb8", "description":"Moves: butterflies flutter over the flowers."},
    {"id":"storm", "name":"Thunderstorm", "price":0, "product":"look_storm_frame", "color":"#8fa8e8", "description":"Moves: rain falls and lightning glows."},
    {"id":"arcade", "name":"Arcade Lights", "price":0, "product":"look_arcade_frame", "color":"#ff8bdc", "description":"Moves: colorful bulbs light up in turn."},
    {"id":"koi", "name":"Koi Pond", "price":0, "product":"look_koi_frame", "color":"#5fd3d0", "description":"Moves: koi swim past lilies."},
    {"id":"orbit", "name":"Starry Orbit", "price":0, "product":"look_orbit_frame", "color":"#a99bff", "description":"Moves: planets and a comet circle your avatar."}
]
# Drawn by name_art.gd. Every premium name style moves.
const NAME_STYLES = [
    {"id":"classic", "name":"Classic", "price":0, "color":"#a3b5ff", "description":"A clean blue nameplate."},
    {"id":"sky", "name":"Sky Blue", "price":0, "color":"#8ad8ff", "description":"Sunshine and fluffy clouds."},
    {"id":"rose", "name":"Rose", "price":0, "color":"#ffb5d1", "description":"Soft pink with happy hearts."},
    {"id":"mint", "name":"Mint", "price":250, "color":"#a3f7c5", "description":"Cool green with a fresh sprig."},
    {"id":"bubblegum", "name":"Bubblegum", "price":350, "color":"#ff9de2", "description":"Chunky letters, sticky drips and bubbles."},
    {"id":"woodland", "name":"Woodland Sign", "price":450, "color":"#d9a05c", "description":"A wooden sign with mushrooms and leaves."},
    {"id":"pixel", "name":"Pixel Quest", "price":600, "color":"#7ee87a", "description":"A blocky heart, a gold coin and bright green letters."},
    {"id":"comic", "name":"Comic Hero", "price":800, "color":"#ffd84a", "description":"Slanted letters and a big, bold burst."},
    {"id":"frozen", "name":"Frozen", "price":1000, "color":"#a6e6ff", "description":"Snow on top, icicles below."},
    {"id":"royal", "name":"Royal", "price":0, "level_required":5, "color":"#d5b5ff", "description":"Level 5 reward. A golden crown on royal purple."},
    {"id":"legend", "name":"Legend", "price":0, "level_required":10, "color":"#ffca92", "description":"Level 10 reward. A winged shield with a bright gem."},
    {"id":"explorer", "name":"Explorer's Map", "price":0, "levels_cleared_required":30, "color":"#e2c182", "description":"A compass, and a trail to the treasure."},
    {"id":"medal", "name":"Star Medal", "price":0, "achievement_claims_required":25, "color":"#8fb8f5", "description":"A shining medal for achievement hunters."},
    {"id":"victory", "name":"Victory Banner", "price":0, "levels_cleared_required":100, "color":"#ff8f9f", "description":"A golden trophy on a grand red banner."},
    {"id":"celestial", "name":"Celestial", "price":0, "level_required":50, "color":"#b9a8ff", "description":"Level 50 reward. Moves: colors flow under a glowing moon."},
    {"id":"gold", "name":"Golden", "price":0, "product":"supporter", "color":"#ffe08a", "description":"Moves: a bright shine sweeps across golden letters."},
    {"id":"dragon", "name":"Dragon's Roar", "price":0, "product":"look_dragon_name", "color":"#b08cff", "description":"Moves: a dragon guards your name and breathes fire."},
    {"id":"inferno", "name":"Inferno", "price":0, "product":"look_inferno_name", "color":"#ff9a5c", "description":"Moves: your name burns above the embers."},
    {"id":"rainbow", "name":"Rainbow Wave", "price":0, "product":"look_rainbow_name", "color":"#ffb3d9", "description":"Moves: rainbow letters ripple and flow."},
    {"id":"neon", "name":"Neon Sign", "price":0, "product":"look_neon_name", "color":"#ff8be6", "description":"Moves: a glowing sign with lights that take turns."},
    {"id":"garden", "name":"Enchanted Garden", "price":0, "product":"look_garden_name", "color":"#8fe0a0", "description":"Moves: fireflies glow and a butterfly flutters."}
]
# Drawn by decor_art.gd. Every premium decoration moves.
const BANNER_DECORATIONS = [
    {"id":"none", "name":"None", "price":0, "color":"#8f9bd0", "description":"Just your banner, with nothing on it."},
    {"id":"sparkles", "name":"Sparkles", "price":0, "color":"#ffe05a", "description":"Bright sparkles around the edges."},
    {"id":"hearts", "name":"Hearts", "price":0, "color":"#ff8fb0", "description":"Pink hearts on a ribbon."},
    {"id":"garland", "name":"Flower Garland", "price":250, "color":"#8fd87a", "description":"Roses, daisies and fresh green leaves."},
    {"id":"crown", "name":"Royal Crown", "price":350, "color":"#ffcf4a", "description":"A jeweled crown on red velvet, with pearls."},
    {"id":"shells", "name":"Seashells", "price":450, "color":"#ffb59c", "description":"Starfish, shells and pearls on soft sand."},
    {"id":"candy", "name":"Sweet Treats", "price":600, "color":"#ff9fd0", "description":"Dripping icing, sprinkles and lollipops."},
    {"id":"cobweb", "name":"Friendly Spider", "price":800, "color":"#b093f0", "description":"Cobwebs, pumpkins and a smiling spider."},
    {"id":"icicles", "name":"Icicles", "price":1000, "color":"#a6e6ff", "description":"Deep snow, snowflakes and icy points."},
    {"id":"stars", "name":"Champion Stars", "price":0, "level_required":5, "color":"#ffd84a", "description":"Level 5 reward. Golden stars with red bows."},
    {"id":"laurel", "name":"Victory Laurel", "price":0, "level_required":10, "color":"#e8c04a", "description":"Level 10 reward. Golden leaves and emeralds."},
    {"id":"master_flame", "name":"Master Flame", "price":0, "levels_cleared_required":40, "color":"#ff9a4a", "description":"Fire along the bottom and iron torches above."},
    {"id":"master_gem", "name":"Master Gem", "price":0, "levels_cleared_required":150, "color":"#7fd8f5", "description":"Four huge gems on golden chains."},
    {"id":"achievement_star", "name":"Achievement Star", "price":0, "achievement_claims_required":25, "color":"#8fb8f5", "description":"A golden medal with blue and red ribbons."},
    {"id":"achievement_crown", "name":"Achievement Crown", "price":0, "achievement_claims_required":200, "color":"#ffe27a", "description":"Moves: stars circle a glowing crown."},
    {"id":"diamonds", "name":"Diamonds", "price":0, "product":"look_diamonds_decoration", "color":"#9fd0ff", "description":"Moves: giant crystals glitter in every corner."},
    {"id":"dragon", "name":"Dragon Guard", "price":0, "product":"look_dragon_decoration", "color":"#b08cff", "description":"Moves: a dragon climbs your banner and breathes fire."},
    {"id":"kitten", "name":"Playful Kitten", "price":0, "product":"look_kitten_decoration", "color":"#ffb87a", "description":"Moves: a kitten blinks and watches its yarn."},
    {"id":"lights", "name":"Fairy Lights", "price":0, "product":"look_lights_decoration", "color":"#8fe0a0", "description":"Moves: colorful lights take turns glowing."},
    {"id":"butterflies", "name":"Butterflies", "price":0, "product":"look_butterflies_decoration", "color":"#e3a0f0", "description":"Moves: butterflies flutter over the flowers."},
    {"id":"blossom", "name":"Cherry Blossom", "price":0, "product":"look_blossom_decoration", "color":"#ffb5d3", "description":"Moves: petals drift down from a blooming branch."}
]
# Drawn by backdrop_art.gd, over the theme's scene. "color" tints the scene first. Every premium background moves.
const MENU_BACKGROUNDS = [
    {"id":"midnight", "name":"Midnight", "price":0, "color":"#0b1026", "description":"Just your theme's own colors."},
    {"id":"nebula", "name":"Nebula", "price":0, "color":"#241239", "description":"Violet and pink clouds of stardust."},
    {"id":"ocean", "name":"Deep Ocean", "price":0, "color":"#082a36", "description":"Light shines down through rising bubbles."},
    {"id":"forest", "name":"Enchanted Forest", "price":0, "color":"#112b25", "description":"Leaves and dim fireflies in the shadows."},
    {"id":"sunset", "name":"Sunset Arcade", "price":0, "color":"#38202e", "description":"A warm glow, with birds on the way home."},
    {"id":"starfield", "name":"Starfield", "price":250, "color":"#141a3a", "description":"Thousands of stars, near and far."},
    {"id":"galaxy", "name":"Galaxy", "price":300, "color":"#27174b", "description":"A spiral galaxy among the stars."},
    {"id":"candy", "name":"Candy Clouds", "price":450, "color":"#33203f", "description":"Pastel clouds and sprinkles."},
    {"id":"neon", "name":"Neon Grid", "price":600, "color":"#261048", "description":"A glowing grid runs to a city skyline."},
    {"id":"petals", "name":"Cherry Petals", "price":800, "color":"#33182c", "description":"Blossoming branches and scattered petals."},
    {"id":"runes", "name":"Ancient Runes", "price":1000, "color":"#0f2836", "description":"Glowing circles of old runes."},
    {"id":"ice", "name":"Frost", "price":0, "level_required":5, "color":"#133c53", "description":"Level 5 reward. Snowflakes grow in the corners."},
    {"id":"gold", "name":"Golden Hour", "price":0, "level_required":10, "color":"#443719", "description":"Level 10 reward. Golden rays and glowing dust."},
    {"id":"constellations", "name":"Constellations", "price":0, "achievement_claims_required":10, "color":"#121a40", "description":"Stars joined into shapes."},
    {"id":"rings", "name":"Planet Rings", "price":0, "levels_cleared_required":40, "color":"#2a1a28", "description":"A giant ringed planet and its moons."},
    {"id":"aurora", "name":"Northern Lights", "price":0, "levels_cleared_required":80, "color":"#0d2a33", "description":"Ribbons of green and violet light."},
    {"id":"wormhole", "name":"Wormhole", "price":0, "achievement_claims_required":100, "color":"#1e1040", "description":"Moves: rings of light pull you into a wormhole."},
    {"id":"lava", "name":"Lava", "price":0, "product":"look_lava_background", "color":"#442019", "description":"Moves: embers rise from glowing cracks."},
    {"id":"warp", "name":"Warp Speed", "price":0, "product":"look_warp_background", "color":"#101238", "description":"Moves: stars rush past as you fly through space."},
    {"id":"rain", "name":"Neon Rain", "price":0, "product":"look_rain_background", "color":"#1a1440", "description":"Moves: bright rain falls and ripples."},
    {"id":"fireflies", "name":"Firefly Night", "price":0, "product":"look_fireflies_background", "color":"#10261e", "description":"Moves: fireflies drift and glow."},
    {"id":"snow", "name":"Snow Globe", "price":0, "product":"look_snow_background", "color":"#1c2a44", "description":"Moves: snow falls gently."},
    {"id":"jellyfish", "name":"Jellyfish Drift", "price":0, "product":"look_jellyfish_background", "color":"#0c2236", "description":"Moves: glowing jellyfish float up through the deep."}
]
# Drawn by banner_art.gd. "color" is for the cards behind it. Every premium banner moves.
const PROFILE_BANNERS = [
    {"id":"starlight", "name":"Starlight", "price":0, "color":"#3450a2", "description":"A crescent moon above the clouds."},
    {"id":"aurora", "name":"Aurora", "price":0, "color":"#286f73", "description":"Northern lights over snowy mountains."},
    {"id":"royal", "name":"Royal Purple", "price":0, "color":"#6d3e9b", "description":"A jeweled crown between velvet curtains."},
    {"id":"ember", "name":"Ember", "price":0, "color":"#a14c42", "description":"A desert sunset with blooming cacti."},
    {"id":"prism", "name":"Prism", "price":250, "color":"#5c448f", "description":"Light goes in, and a rainbow comes out."},
    {"id":"balloons", "name":"Balloon Skies", "price":350, "color":"#2c6ca8", "description":"Hot-air balloons float over green hills."},
    {"id":"sunflower", "name":"Sunflower Farm", "price":450, "color":"#46762e", "description":"A red barn in a field of sunflowers."},
    {"id":"cove", "name":"Pirate Cove", "price":600, "color":"#1c6d92", "description":"A pirate ship, a palm tree and treasure."},
    {"id":"railway", "name":"Mountain Railway", "price":800, "color":"#5d5f9e", "description":"A steam train crosses an autumn bridge."},
    {"id":"manor", "name":"Moonlit Manor", "price":1000, "color":"#59327f", "description":"Bats, pumpkins and a spooky old house."},
    {"id":"explorer", "name":"Explorer", "price":0, "level_required":5, "color":"#29745c", "description":"Level 5 reward. A campfire under the mountains."},
    {"id":"legend", "name":"Legend", "price":0, "level_required":10, "color":"#873d73", "description":"Level 10 reward. A sword waits in a stone."},
    {"id":"bronze_master", "name":"Bronze Master", "price":0, "levels_cleared_required":15, "color":"#77503d", "description":"A bronze shield with a wreath and swords."},
    {"id":"diamond_master", "name":"Diamond Master", "price":0, "levels_cleared_required":80, "color":"#236e91", "description":"A giant diamond among blue crystals."},
    {"id":"champion", "name":"Grand Champion", "price":0, "levels_cleared_required":120, "color":"#8d6333", "description":"A golden trophy, confetti and a cheering crowd."},
    {"id":"achievement_hunter", "name":"Achievement Hunter", "price":0, "achievement_claims_required":10, "color":"#5b3581", "description":"Arrows on target in a forest clearing."},
    {"id":"achievement_legend", "name":"Achievement Legend", "price":0, "achievement_claims_required":75, "color":"#805329", "description":"A winged star in a golden hall."},
    {"id":"sky_kingdom", "name":"Sky Kingdom", "price":0, "levels_cleared_required":150, "color":"#3a5fb0", "description":"Moves: a castle floats among clouds and a rainbow."},
    {"id":"supporter", "name":"Supporter", "price":0, "product":"supporter", "color":"#a03d6b", "description":"Moves: heart lanterns rise. A thank-you from NLan Mobile Studios."},
    {"id":"dragon", "name":"Dragon's Hoard", "price":0, "product":"look_dragon_banner", "color":"#63359f", "description":"Moves: a dragon guards its gold and breathes fire."},
    {"id":"whale", "name":"Whale Song", "price":0, "product":"look_whale_banner", "color":"#1c62a0", "description":"Moves: a whale swims past glowing jellyfish."},
    {"id":"rocket", "name":"Rocket Voyage", "price":0, "product":"look_rocket_banner", "color":"#54398f", "description":"Moves: a rocket flies past planets and rushing stars."},
    {"id":"carnival", "name":"Carnival Night", "price":0, "product":"look_carnival_banner", "color":"#7a3f8a", "description":"Moves: a Ferris wheel turns under colorful lights."},
    {"id":"racer", "name":"Neon Racer", "price":0, "product":"look_racer_banner", "color":"#86267f", "description":"Moves: a sports car races into a neon sunset."}
]
# The banners that could be earned before 68.0, when earned banners weren't saved.
const EARLIER_EARNED_BANNERS := ["explorer", "legend", "bronze_master", "diamond_master", "champion", "achievement_hunter", "achievement_legend"]
# The same for banner decorations before 69.0.
const EARLIER_EARNED_DECORATIONS := ["stars", "laurel", "master_flame", "master_gem", "achievement_star", "achievement_crown"]
# The same for menu backgrounds before 71.0.
const EARLIER_EARNED_BACKGROUNDS := ["ice", "gold"]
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
    for goal in ["level_required", "levels_cleared_required", "achievement_claims_required"]:
        if int(item.get(goal, 0)) > 0:
            return "earned"
    return "coins" if int(item.get("price", 0)) > 0 else "free"
