extends Control
const TextSize = preload("res://scripts/text_size.gd")

const BG := Color("#17152f")
const PANEL := Color("#30216c")
const PANEL2 := Color("#36265f")
const TEXT := Color("#f5f7ff")
const MUTED := Color("#d4c8f2")
const ACCENT := Color("#287bff")
const CYAN := Color("#43e9ff")
const SAVE_PATH := "user://miniverse_save.json"
const FantasyTheme = preload("res://ui/fantasy_theme.gd")
const Economy = preload("res://scripts/economy.gd")
const GamePreview = preload("res://scripts/game_preview.gd")
const TutorialPanel = preload("res://scripts/tutorial_panel.gd")
const TutorialRules = preload("res://scripts/tutorial_rules.gd")
const TouchFeedback = preload("res://scripts/touch_feedback.gd")
const HomeHero = preload("res://scripts/home_hero.gd")
const MemoryMatch = preload("res://scripts/memory_match.gd")
const WhackAMole = preload("res://scripts/whack_a_mole.gd")
const ColorSort = preload("res://scripts/color_sort.gd")
const NeonSnake = preload("res://scripts/neon_snake.gd")
const NeonDodge = preload("res://scripts/neon_dodge.gd")
const TileSlide = preload("res://scripts/tile_slide.gd")
const FruitCatch = preload("res://scripts/fruit_catch.gd")
const BubbleBurst = preload("res://scripts/bubble_burst.gd")
const RuneRunner = preload("res://scripts/rune_runner.gd")
const GemBlocks = preload("res://scripts/gem_blocks.gd")
const GameRegistry = preload("res://scripts/game_registry.gd")
const ForgeMaster = preload("res://scripts/forge_master.gd")
const ConnectDots = preload("res://scripts/connect_dots.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const SymbolFont = preload("res://scripts/symbol_font.gd")
const LevelData = preload("res://scripts/level_data.gd")
const LibraryRules = preload("res://scripts/library_rules.gd")
const ShopRules = preload("res://scripts/shop_rules.gd")
const MonetizationRules = preload("res://scripts/monetization_rules.gd")
const Monetization = preload("res://scripts/monetization.gd")
const ProfileRules = preload("res://scripts/profile_rules.gd")
const SettingsRules = preload("res://scripts/settings_rules.gd")
const SkyHopper = preload("res://scripts/sky_hopper.gd")
const RhythmRush = preload("res://scripts/rhythm_rush.gd")
const RhythmSongs = preload("res://scripts/rhythm_songs.gd")
const Music = preload("res://scripts/music.gd")
const PhoneTyping = preload("res://scripts/phone_typing.gd")
const ThemeLooks = preload("res://scripts/theme_looks.gd")
const ThemeScene = preload("res://scripts/theme_scene.gd")
const ThemeMarks = preload("res://scripts/theme_marks.gd")
const AvatarArt = preload("res://scripts/avatar_art.gd")
const FrameArt = preload("res://scripts/frame_art.gd")
const NameArt = preload("res://scripts/name_art.gd")
const BannerArt = preload("res://scripts/banner_art.gd")
const DecorArt = preload("res://scripts/decor_art.gd")
const BackdropArt = preload("res://scripts/backdrop_art.gd")
const EffectArt = preload("res://scripts/effect_art.gd")
const GameplaySparkles = preload("res://scripts/gameplay_sparkles.gd")
const RedrawClock = preload("res://scripts/redraw_clock.gd")
const BorderGlow = preload("res://scripts/border_glow.gd")
const SFX_TAP = preload("res://assets/sfx/tap.wav")
const SFX_START = preload("res://assets/sfx/start.wav")
const SFX_WIN = preload("res://assets/sfx/win.wav")
const SFX_COLLECT = preload("res://assets/sfx/collect.wav")
const SFX_POUR = preload("res://assets/sfx/pour.wav")
const SFX_CONNECT = preload("res://assets/sfx/connect.wav")
const SFX_OOPS = preload("res://assets/sfx/oops.wav")
const GAMES := [
    {"id":"fast","title":"Fast Fingers","genre":"REFLEX ARCADE","desc":"Tap targets before time runs out.","color":Color("#f9738f")},
    {"id":"merge","title":"Number Merge","genre":"PUZZLE","desc":"Merge matching tiles to reach bigger numbers.","color":Color("#60a5fa")},
    {"id":"stack","title":"Perfect Stack","genre":"TIMING","desc":"Balance blocks of every size without toppling.","color":Color("#fbbf24")},
    {"id":"memory","title":"Memory Match","genre":"BRAIN TRAINER","desc":"Flip cards and find all matching pairs.","color":Color("#34d399")},
    {"id":"whack","title":"Whack-a-Mole","genre":"REFLEX ARCADE","desc":"Whack moles, avoid snakes!","color":Color("#38d9b4")},
    {"id":"sort","title":"Color Sort","genre":"RELAXING PUZZLE","desc":"Pour colorful liquids into matching tubes.","color":Color("#c084fc")},
    {"id":"snake","title":"Neon Snake","genre":"ARCADE","desc":"Collect glowing stars and grow your snake.","color":Color("#58edc4")},
    {"id":"dots","title":"Connect the Dots","genre":"PUZZLE","desc":"Draw glowing paths between matching colors.","color":Color("#ff79b2")},
    {"id":"hopper","title":"Sky Hopper","genre":"ARCADE PLATFORMER","desc":"Hop between floating islands and collect stars.","color":Color("#9bd8ff")},
    {"id":"rhythm","title":"Rhythm Rush","genre":"TIMING ARCADE","desc":"Tap glowing notes on the beat line.","color":Color("#fb86d5")},
    {"id":"dodge","title":"Neon Dodge","genre":"REFLEX SURVIVAL","desc":"Drag your glowing orb to dodge falling hazards.","color":Color("#55f0ed")},
    {"id":"slide","title":"Tile Slide","genre":"PUZZLE","desc":"Slide numbered tiles into order using the empty space.","color":Color("#a9b6ff")},
    {"id":"fruit","title":"Fruit Catch","genre":"ARCADE","desc":"Catch falling fruit and dodge dangerous bombs.","color":Color("#ffb55f")},
    {"id":"bubble","title":"Bubble Burst","genre":"PUZZLE ARCADE","desc":"Launch magical bubbles and match three or more.","color":Color("#e58dff")},
    {"id":"runner","title":"Rune Runner","genre":"REFLEX ARCADE","desc":"Switch lanes, dodge hazards, and collect glowing runes.","color":Color("#78e7e9")},
    {"id":"gems","title":"Gem Blocks","genre":"PUZZLE STRATEGY","desc":"Place gem shapes and clear rows or columns.","color":Color("#d5a2ff")},
    {"id":"forge","title":"Forge Master","genre":"TIMING CRAFTING","desc":"Time hammer strikes to forge fantasy equipment.","color":Color("#f4ad48")},
    {"id":"pulse","title":"Pulse Pop","genre":"TIMING ARCADE","desc":"Pop each bubble as its glowing ring meets the edge.","color":Color("#ff7ac8")},
    {"id":"clock","title":"Stop the Clock","genre":"TIMING","desc":"Stop the sweeping hand inside the glowing arc.","color":Color("#5fe0d0")},
    {"id":"lights","title":"Lantern Lights","genre":"LOGIC PUZZLE","desc":"Flip lanterns until every light is out.","color":Color("#ffbf47")},
    {"id":"pipes","title":"Pipe Flow","genre":"LOGIC PUZZLE","desc":"Turn the pipes so water reaches every tile.","color":Color("#4fb8ff")},
    {"id":"slicer","title":"Crystal Slicer","genre":"SWIPE ARCADE","desc":"Swipe through flying crystals. Dodge the bombs.","color":Color("#c49bff")},
    {"id":"echo","title":"Echo Tiles","genre":"MEMORY","desc":"Watch the tiles glow, then play the pattern back.","color":Color("#6ee7ff")},
    {"id":"flood","title":"Paint Flood","genre":"LOGIC PUZZLE","desc":"Flood the board with one colour in few moves.","color":Color("#ff6b8a")},
    {"id":"glide","title":"Ice Glide","genre":"SLIDING PUZZLE","desc":"Slide the penguin across the ice to the fish.","color":Color("#9be3ff")},
    {"id":"mender","title":"Meteor Mender","genre":"TAP ARCADE","desc":"Tap falling meteors before they hit the ground.","color":Color("#ff9a3d")},
    {"id":"lift","title":"Lantern Lift","genre":"TIMING ARCADE","desc":"Tap to float the lantern through the cloud gates.","color":Color("#ffd166")},
    {"id":"sorter","title":"Gate Sorter","genre":"SORTING REFLEX","desc":"Send each item to the bin that matches its colour.","color":Color("#7ee08a")},
    {"id":"flash","title":"Flash Count","genre":"QUICK EYE","desc":"Count the dots before they vanish.","color":Color("#ffe58a")},
    {"id":"swap","title":"Crystal Swap","genre":"SORTING PUZZLE","desc":"Swap neighbouring crystals until the colours are in order.","color":Color("#ff79b2")},
    {"id":"mirror","title":"Mirror Maze","genre":"LIGHT PUZZLE","desc":"Turn the mirrors so the beam lights every gem.","color":Color("#9fe8ff")},
    {"id":"runes","title":"Rune Squares","genre":"LOGIC PUZZLE","desc":"Fill the square so no rune repeats in a row or column.","color":Color("#c49bff")},
    {"id":"trail","title":"Number Trail","genre":"PATH PUZZLE","desc":"Draw one path through every cell, numbers in order.","color":Color("#6ee7ff")},
    {"id":"blocks","title":"Block Fit","genre":"PACKING PUZZLE","desc":"Fit every piece onto the board with no gaps.","color":Color("#ffb35a")},
    {"id":"orbit","title":"Orbit Shot","genre":"AIM ARCADE","desc":"Fire from your orbiting ship and lead the targets.","color":Color("#9b80ff")},
    {"id":"cove","title":"Cannon Cove","genre":"AIM ARCADE","desc":"Aim the cannon and sink the ships sailing past.","color":Color("#6ee7ff")},
    {"id":"golf","title":"Meadow Golf","genre":"AIM PUZZLE","desc":"Putt past walls and sand in as few strokes as you can.","color":Color("#7ee08a")},
    {"id":"bricks","title":"Bounce Bricks","genre":"BRICK ARCADE","desc":"Slide the paddle and smash the wall of bricks.","color":Color("#ff7a8a")},
    {"id":"sprites","title":"Sling Sprites","genre":"AIM PUZZLE","desc":"Fling sprites and pop every gem in as few shots as you can.","color":Color("#ffd166")},
    {"id":"rally","title":"Ricochet Rally","genre":"AIM PUZZLE","desc":"Bounce the bolt off the walls to collect every gem.","color":Color("#b39bff")},
    {"id":"guard","title":"Star Guard","genre":"TAP ARCADE","desc":"Tap the raiders before they reach your base.","color":Color("#6ee7ff")},
    {"id":"maze","title":"Treasure Maze","genre":"PATH PUZZLE","desc":"Grab every treasure, then find the way out.","color":Color("#ffd166")},
    {"id":"herd","title":"Herd Home","genre":"PUSH PUZZLE","desc":"Push the sheep into their pens. Never pull!","color":Color("#7ee08a")},
    {"id":"lane","title":"Lane Defender","genre":"STRATEGY ARCADE","desc":"Build turrets in the lanes and stop the raiders.","color":Color("#9b80ff")},
    {"id":"bumper","title":"Bumper Bounce","genre":"PINBALL ARCADE","desc":"Launch balls into the bumpers and rack up points.","color":Color("#ff7a8a")},
    {"id":"claw","title":"Claw Grab","genre":"TIMING ARCADE","desc":"Time the drop and grab the best prizes.","color":Color("#ff9ad5")},
    {"id":"pyramid","title":"Pair Pyramid","genre":"CARD PUZZLE","desc":"Remove pairs that add up to 13 and clear the pyramid.","color":Color("#7ee08a")},
    {"id":"blend","title":"Color Blend","genre":"MIXING PUZZLE","desc":"Blend neighbouring paints until the row matches.","color":Color("#ff9ad5")},
    {"id":"bridges","title":"Number Bridges","genre":"LOGIC PUZZLE","desc":"Join the islands with exactly the right bridges.","color":Color("#6ee7ff")},
    {"id":"dice","title":"Dice Quest","genre":"DICE PUZZLE","desc":"Roll the die to the flag. Numbered squares need a match.","color":Color("#ffb35a")}
]

var current_tab := "home"
var earn_achievement_filter := "ALL"
var earn_achievement_pages := 1

var shop_category := "home"
var shop_filter := "ALL"
var profile_games_pages := 1
var profile_section := "overview"
var showcased_badge := "none"
var showcased_game := "none"
var showcase_pages := 1
var content: VBoxContainer
var lobby_scroll: ScrollContainer
# 73.2: the strip under the header that holds a pinned back button. Hidden on pages without one.
var pinned_bar: MarginContainer
var lobby_wallet_label: Label
var lobby_touch_scrolling := true
# Phase 72.3: a finger that moves this far (game pixels) is scrolling, not tapping, so the button it started on
# doesn't fire when it lifts.
const TAP_SLOP := 16.0
var touch_start := Vector2.ZERO
var touch_scrolled := false
var coins := 0
var xp := 0
var level := 1
var last_rewarded_level := 1
var level_up_notice := ""
var best_scores: Dictionary = {}
# Per-level records complement the existing all-time best and mastery.
# Keys are game IDs, values are dictionaries keyed by level number.
var level_records: Dictionary = {}
var level_rounds: Dictionary = {}
var level_wins: Dictionary = {}
# Best star rating (1-3) per game and level, e.g. {"memory": {"7": 3}}.
var level_stars: Dictionary = {}
var replay_milestones_claimed: Dictionary = {}
var replay_notice := ""
var replay_reward_note := ""
var best_stars: Dictionary = {}
var recent_games: Array[String] = []
var game_id := ""
var game_root: Control
var rng := RandomNumberGenerator.new()
var sound_enabled := true
var music_enabled := true         # Phase 75: background music in menus and games
var show_background_glow := true
var compact_menus := false
var show_header_tagline := true
var settings_section := "home"
var master_volume := 100          # 0-100, applied to the Master audio bus
var haptics_enabled := true       # short vibration on taps and wins (phones and tablets only)
var reduce_motion := false        # no confetti, sparkles or pulsing banner
var settings_notice := ""
var settings_target_game := ""
var settings_picker_pages := 1
# Legal links shown in Settings > About. Fill these in before release; while empty the button says the link is coming.
const PRIVACY_URL := ""
const TERMS_URL := ""
var equipped_background := "midnight"
var equipped_banner := "starlight"
var equipped_banner_decoration := "sparkles"
var custom_player_name := "Player"
var custom_player_motto := "Small games. Big fun."
var equipped_name_style := "classic"
var owned_name_styles: Dictionary = {}
var name_style_notice := ""
const NAME_STYLES = Economy.NAME_STYLES

var identity_edit_notice := ""
var owned_banner_decorations: Dictionary = {}
var banner_decoration_notice := ""
const BANNER_DECORATIONS = Economy.BANNER_DECORATIONS

var owned_backgrounds: Dictionary = {}
var owned_banners: Dictionary = {}
var cosmetic_unlock_message := ""
var banner_animation_enabled := true
const MENU_BACKGROUNDS = Economy.MENU_BACKGROUNDS
const PROFILE_BANNERS = Economy.PROFILE_BANNERS

var sound_player: AudioStreamPlayer
var music: Node                   # Phase 75: music.gd, kept across pages
var library_filter := "ALL"
var library_query := ""
var library_sort := "NEWEST"
var library_pages := 1
var library_detail_id := ""
var library_dynamic: VBoxContainer
var favorite_games: Dictionary = {}
var discovery_rewards_claimed: Dictionary = {}
var discovery_notice := ""
const DISCOVERY_COIN_REWARD = Economy.DISCOVERY_COIN_REWARD
var collection_milestones_claimed: Dictionary = {}
var collection_reward_notice := ""
const COLLECTION_MILESTONES = Economy.COLLECTION_MILESTONES
var seen_tutorials: Dictionary = {}
var achievement_claimed: Dictionary = {}
var total_games_played := 0
var total_wins := 0
var game_play_counts: Dictionary = {}
var game_win_counts: Dictionary = {}
var mastery_rewards_claimed: Dictionary = {}
var game_achievement_claimed: Dictionary = {}
var game_achievement_notice := ""
# Titles and badges are saved once earned, so nothing can take them away.
var earned_titles: Dictionary = {}
var earned_badges: Dictionary = {}
var game_stat_cache: Dictionary = {}
var game_goal_notice := ""
var mastery_rank_notice := ""
var new_song_notice := ""
var rhythm_song_player: AudioStreamPlayer
var title_earned_notice := ""
var achievement_update_notice := ""
var achievement_selected_game := ""
const GAME_ACHIEVEMENT_TIERS = Economy.GAME_ACHIEVEMENT_TIERS

const ACHIEVEMENT_MILESTONES = Economy.ACHIEVEMENT_MILESTONES

var mastery_selected_game := ""
var mastery_rank_filter := "ALL"
var mastery_notice := ""
const MASTERY_TIERS = Economy.MASTERY_TIERS

var achievement_new: Array[String] = []
# Cosmetic purchases are local, permanent and do not change game difficulty.
var owned_themes: Dictionary = {"classic": true}
var equipped_theme := "classic"
var shop_message := ""
# How far down the Shop page was, so it can go back there. It's only updated once the page has finished opening.
var shop_place := 0
var shop_place_ready := false
# During a frame or name style preview opened from Profile, this is how far down its page was. Otherwise, it's -1.
var profile_place := -1
# The same for Settings.
var settings_place := -1
# The theme being tried out on its preview page. Opening any other page ends the preview.
var previewing_theme := ""
var next_preview := ""
# A menu background being previewed, like a theme.
var previewing_background := ""
var next_background_preview := ""
var settings_message := ""
# Phase 59: purchases and rewarded ads. Mock providers only (see scripts/monetization.gd); a real SDK replaces `billing` later.
var billing = Monetization.new()
var purchase_ledger: Array = []
# 73.0: games bought with coins or in a pack, and games played before they were for sale. The free games are not listed.
var owned_games: Dictionary = {}
# Tests that start any game set this, so they don't have to buy it first. Never set by the game.
static var every_game_owned := false
var game_notice := ""
var page_serial := 0   # goes up whenever a new screen opens (see _store_finish)
var cosmetic_earned_notice := ""
var ad_state: Dictionary = {}
const SHOP_THEMES = Economy.SHOP_THEMES
var owned_avatars: Dictionary = {"star": true}
var equipped_avatar := "star"
var owned_avatar_frames: Dictionary = {"classic": true}
var cosmetic_rewards_claimed: Dictionary = {}
var cosmetic_reward_notice := ""
const COSMETIC_REWARD_MILESTONES = Economy.COSMETIC_REWARD_MILESTONES
var equipped_profile_badge := "rookie"
const PROFILE_BADGES = Economy.PROFILE_BADGES
var equipped_avatar_frame := "classic"
var frame_notice := ""
const AVATAR_FRAMES = Economy.AVATAR_FRAMES
const SHOP_AVATARS = Economy.SHOP_AVATARS
var owned_effects: Dictionary = {"classic": true}
var equipped_effect := "classic"
const SHOP_EFFECTS = Economy.SHOP_EFFECTS
# Daily missions are generated from the device's local calendar date.
# Only rounds finished today count toward today's missions.
var daily_feature_active := false
var daily_feature_game := ""
var daily_feature_day := ""
var daily_feature_notice := ""
# Daily featured-game bonus is awarded only once per local calendar date.
var daily_feature_reward_day := ""
# Up to 30 calendar days of featured-game participation, stored locally.
var daily_feature_history: Dictionary = {}
const DAILY_FEATURE_COINS = Economy.DAILY_FEATURE_COINS
const DAILY_FEATURE_XP = Economy.DAILY_FEATURE_XP
var mission_day := ""
var mission_progress: Dictionary = {}
var mission_claimed: Dictionary = {}
var mission_notice := ""
var challenge_ready_notice: String = ""
var daily_bonus_progress := 0
var daily_bonus_claimed := false
var daily_bonus_notice := ""
# Weekly objectives reset every Monday (device local time). Their progress is
# stored independently of the daily missions and existing player statistics.
var weekly_key := ""
var weekly_progress: Dictionary = {}
var weekly_claimed: Dictionary = {}
var weekly_games: Dictionary = {}
var weekly_notice := ""
# A daily challenge streak advances only when all three daily missions
# have been claimed. Rewards are granted once per completed day.
var challenge_streak := 0
var challenge_streak_last_day := ""
var challenge_streak_notice := ""

const MISSION_GAMES := ["fast", "merge", "stack", "memory", "whack", "sort", "snake", "dots", "hopper", "rhythm", "dodge", "slide", "fruit", "bubble", "runner", "pulse", "clock", "lights", "pipes", "slicer", "echo", "flood", "glide", "mender", "lift", "sorter", "flash", "swap", "mirror", "runes", "trail", "blocks", "orbit", "cove", "golf", "bricks", "sprites", "rally", "guard", "maze", "herd", "lane", "bumper", "claw", "pyramid", "blend", "bridges", "dice"]

# Login rewards are claimable once per local calendar day. A missed day
# resets the consecutive streak; claiming again on the same day does not.
var login_last_claim := ""
var login_streak := 0
var login_notice := ""
var login_total_claims := 0

# Titles are earned through existing stats, never purchased.
var equipped_title := "explorer"
const PROFILE_TITLES = Economy.PROFILE_TITLES

var tutorial_overlay: Control
var pause_overlay: Control


func _ready():
    RedrawClock.calm_screen()
    SymbolFont.install()
    theme = TextSize.default_theme()
    rng.randomize()
    _load_save()
    _apply_audio()
    sound_player = AudioStreamPlayer.new()
    sound_player.volume_db = -11.0
    add_child(sound_player)
    music = Music.new()
    music.name = "Music"
    music.enabled = music_enabled
    add_child(music)
    _shell()
    home()

func _input(event: InputEvent) -> void:
    # Handle finger swipes globally while browsing the lobby/library, even when
    # a child button, artwork or card captures the touch event.
    if not lobby_touch_scrolling or not is_instance_valid(lobby_scroll):
        return
    if event is InputEventScreenTouch and event.index == 0 and event.pressed:
        touch_start = event.position
        touch_scrolled = false
    # Phase 72.3: once a swipe is a scroll, the button under the finger must not fire when it lifts. The page moves
    # with the finger, so the finger is still over that button. The pretend mouse that follows the finger is moved
    # away from it once, and kept away until the finger lifts.
    if touch_scrolled and event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION:
        get_viewport().set_input_as_handled()
        return
    if event is InputEventScreenDrag:
        lobby_scroll.scroll_vertical -= int(event.relative.y)
        get_viewport().set_input_as_handled()
        if event.index == 0 and not touch_scrolled and event.position.distance_to(touch_start) > TAP_SLOP:
            touch_scrolled = true
            var away := InputEventMouseMotion.new()
            away.position = Vector2(-100000, -100000)
            away.global_position = away.position
            away.button_mask = MOUSE_BUTTON_MASK_LEFT
            get_viewport().push_input(away)

func _daily_rewards_ready() -> int:
    _mission_reset_if_needed()
    var ready: int = 0
    for mission in _mission_definitions():
        var key: String = str(mission["id"])
        if not mission_claimed.has(key) and int(mission_progress.get(key, 0)) >= int(mission["target"]):
            ready += 1
    if _login_can_claim():
        ready += 1
    var bonus: Dictionary = _daily_bonus_definition()
    if not daily_bonus_claimed and daily_bonus_progress >= int(bonus["target"]):
        ready += 1
    return ready


func _weekly_rewards_ready() -> int:
    _weekly_reset_if_needed()
    var ready: int = 0
    for challenge in _weekly_definitions():
        var key: String = str(challenge["id"])
        if not weekly_claimed.has(key) and int(weekly_progress.get(key, 0)) >= int(challenge["target"]):
            ready += 1
    return ready


func _rewards_ready_count() -> int:
    return _daily_rewards_ready() + _weekly_rewards_ready() + _game_achievements_ready() + _mastery_claimable_count()


func _claim_all_challenge_rewards() -> void:
    # The daily login reward is intentionally excluded: it uses a separate
    # calendar claim flow. The three core daily missions still trigger the
    # normal streak calculation exactly once after they are all claimed.
    _mission_reset_if_needed()
    _weekly_reset_if_needed()
    var daily_count: int = 0
    var weekly_count: int = 0
    var coins_earned: int = 0
    var xp_earned: int = 0
    for mission in _mission_definitions():
        var key: String = str(mission["id"])
        if not mission_claimed.has(key) and int(mission_progress.get(key, 0)) >= int(mission["target"]):
            mission_claimed[key] = true
            daily_count += 1
            coins_earned += int(mission["coins"])
            xp_earned += int(mission["xp"])
    var bonus: Dictionary = _daily_bonus_definition()
    if not daily_bonus_claimed and daily_bonus_progress >= int(bonus["target"]):
        daily_bonus_claimed = true
        daily_count += 1
        coins_earned += int(bonus["coins"])
        xp_earned += int(bonus["xp"])
    for challenge in _weekly_definitions():
        var key: String = str(challenge["id"])
        if not weekly_claimed.has(key) and int(weekly_progress.get(key, 0)) >= int(challenge["target"]):
            weekly_claimed[key] = true
            weekly_count += 1
            coins_earned += int(challenge["coins"])
            xp_earned += int(challenge["xp"])
    if daily_count + weekly_count == 0:
        _rewards_hub()
        return
    coins += coins_earned
    xp += xp_earned
    level = _level_from_xp(xp)
    # Preserve the established 3-mission streak rules and reward.
    _challenge_streak_reward()
    mission_notice = "Claimed %d daily and %d weekly rewards: +%d coins, +%d XP!" % [daily_count, weekly_count, coins_earned, xp_earned]
    weekly_notice = mission_notice
    daily_bonus_notice = mission_notice
    _play_sound(SFX_COLLECT)
    _save()
    _rewards_hub()


# ---------------------------------------------------------------------------------------------
# Phase 44: the Earn tab. A hub of six illustrated tiles, and card-style pages for missions, weekly
# challenges, the login calendar, achievements and events. Rules: scripts/earn_rules.gd.
# Claim / reset logic is unchanged; only the screens are new.
# ---------------------------------------------------------------------------------------------
func _earn_today_counts() -> Array:
    var done: int = 0
    for mission in _mission_definitions():
        if mission_claimed.has(str(mission["id"])):
            done += 1
    if daily_bonus_claimed:
        done += 1
    return [done, _mission_definitions().size() + 1]


func _earn_week_counts() -> Array:
    var done: int = 0
    var defs: Array[Dictionary] = _weekly_definitions()
    for challenge in defs:
        if weekly_claimed.has(str(challenge["id"])):
            done += 1
    return [done, defs.size()]


func _earn_challenge_ready() -> int:
    return maxi(0, _daily_rewards_ready() - (1 if _login_can_claim() else 0)) + _weekly_rewards_ready()


func _earn_banner() -> void:
    var banner := TextureRect.new()
    banner.texture = EARN_HEADER
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner.custom_minimum_size = Vector2(0, maxf(90.0, (get_viewport_rect().size.x - 48.0) * 260.0 / 960.0))
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(banner)


func _earn_strip(label_text: String, done: int, total: int, accent: Color) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    content.add_child(row)
    var label := Label.new()
    label.text = label_text
    label.custom_minimum_size.x = 120
    label.add_theme_font_size_override("font_size", TextSize.px(17))
    label.add_theme_color_override("font_color", Color("#ffe39c"))
    row.add_child(label)
    var bar := ProgressBar.new()
    bar.max_value = maxi(1, total)
    bar.value = done
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 16)
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    bar.add_theme_stylebox_override("fill", _earn_bar_fill(accent))
    row.add_child(bar)
    var count := Label.new()
    count.text = "%d / %d" % [done, total]
    count.add_theme_font_size_override("font_size", TextSize.px(17))
    row.add_child(count)


func _earn_bar_fill(accent: Color) -> StyleBoxFlat:
    var fill := StyleBoxFlat.new()
    fill.bg_color = accent
    fill.set_corner_radius_all(8)
    return fill


func _earn_tile_caption(key: String) -> String:
    match key:
        "login":
            var state: Dictionary = _earn_login_state()
            if _login_can_claim():
                return "Day %d is ready" % int(state["next_day"])
            return "Day %d claimed" % int(state["claimed"])
        "missions":
            var today: Array = _earn_today_counts()
            return "%d / %d done today" % [int(today[0]), int(today[1])]
        "weekly":
            var week: Array = _earn_week_counts()
            return "%d / %d this week" % [int(week[0]), int(week[1])]
        "achievements":
            var waiting: int = _game_achievements_ready()
            return "%d ready" % waiting if waiting > 0 else "%d / %d unlocked" % [_earn_achievements_unlocked(), ACHIEVEMENT_INFO.size()]
        "mastery":
            var ready: int = _mastery_claimable_count()
            return "%d ready" % ready if ready > 0 else "Rank up your games"
        _:
            return "Daily Dash and more"


func _earn_tile_badge_count(key: String) -> int:
    match key:
        "login":
            return 1 if _login_can_claim() else 0
        "missions":
            return maxi(0, _daily_rewards_ready() - (1 if _login_can_claim() else 0))
        "weekly":
            return _weekly_rewards_ready()
        "achievements":
            return _game_achievements_ready()
        "mastery":
            return _mastery_claimable_count()
    return 0


func _earn_open(key: String) -> void:
    match key:
        "login":
            _login_rewards_page()
        "missions":
            daily_missions()
        "weekly":
            weekly_challenges()
        "achievements":
            achievements()
        "mastery":
            mastery_selected_game = ""
            game_mastery_page()
        _:
            events()


func _earn_tile_grid() -> void:
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    var tile_width: float = (get_viewport_rect().size.x - 48.0 - 10.0) / 2.0
    for section in EarnRules.SECTIONS:
        var key: String = str(section)
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 2)
        grid.add_child(column)
        var tile := TextureButton.new()
        tile.texture_normal = load("res://assets/lobby/earn_%s.png" % key)
        tile.texture_hover = tile.texture_normal
        tile.texture_pressed = tile.texture_normal
        tile.ignore_texture_size = true
        tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        tile.custom_minimum_size = Vector2(0, maxf(90.0, tile_width * 250.0 / 300.0))
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.mouse_filter = Control.MOUSE_FILTER_PASS
        tile.pressed.connect(func():
            _play_sound(SFX_TAP)
            _earn_open(key)
        )
        column.add_child(tile)
        var ready_count: int = _earn_tile_badge_count(key)
        if ready_count > 0:
            var badge := Label.new()
            badge.text = str(ready_count)
            badge.name = "ReadyBadge"
            badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
            badge.anchor_left = 1.0
            badge.anchor_right = 1.0
            badge.offset_left = -44.0
            badge.offset_right = -8.0
            badge.offset_top = 8.0
            badge.offset_bottom = 40.0
            badge.add_theme_font_size_override("font_size", TextSize.px(18))
            badge.add_theme_color_override("font_color", Color.WHITE)
            var badge_style := StyleBoxFlat.new()
            badge_style.bg_color = Color("#ff3b5c")
            badge_style.border_color = Color("#ffe39c")
            badge_style.set_border_width_all(2)
            badge_style.set_corner_radius_all(16)
            badge.add_theme_stylebox_override("normal", badge_style)
            tile.add_child(badge)
        var caption := Label.new()
        caption.text = _earn_tile_caption(key)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size", TextSize.px(14))
        caption.add_theme_color_override("font_color", MUTED)
        column.add_child(caption)


func _rewards_hub() -> void:
    current_tab = "rewards"
    _mission_reset_if_needed()
    _weekly_reset_if_needed()
    _shell()
    _earn_banner()
    if level_up_notice != "":
        _fantasy_reward_card("LEVEL-UP REWARD!", level_up_notice, "ready")
        level_up_notice = ""
    var ready_total: int = _earn_challenge_ready()
    if ready_total > 0:
        _fantasy_reward_card("REWARDS READY", "%d completed challenge%s waiting to be claimed." % [ready_total, "" if ready_total == 1 else "s"], "ready")
        content.add_child(_button("CLAIM ALL CHALLENGE REWARDS (%d)" % ready_total, _claim_all_challenge_rewards, Color("#34d399"), 56))
    var today: Array = _earn_today_counts()
    var week: Array = _earn_week_counts()
    _earn_strip("TODAY", int(today[0]), int(today[1]), Color("#fbbf24"))
    _earn_strip("THIS WEEK", int(week[0]), int(week[1]), Color("#34d399"))
    if challenge_streak > 0:
        var streak_label := Label.new()
        streak_label.text = "Mission streak: %d day%s" % [challenge_streak, "" if challenge_streak == 1 else "s"]
        streak_label.add_theme_font_size_override("font_size", TextSize.px(16))
        streak_label.add_theme_color_override("font_color", MUTED)
        content.add_child(streak_label)
    _home_section_title("WAYS TO EARN")
    _earn_tile_grid()


func _earn_back_button() -> void:
    content.add_child(_menu_button("BACK TO SPOILS", _rewards_hub, PANEL2, "back"))


func _earn_login_state() -> Dictionary:
    var yesterday: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system() + "T12:00:00") - 86400.0)
    return EarnRules.login_state(login_streak, _login_can_claim(), login_last_claim == yesterday)


func _earn_achievements_unlocked() -> int:
    var earned: int = 0
    for item in ACHIEVEMENT_INFO:
        if achievement_claimed.has(str(item["id"])):
            earned += 1
    return earned


func _earn_reward_row(coins_reward: int, xp_reward: int) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    var coin_icon := TextureRect.new()
    coin_icon.texture = load("res://assets/ui/coin.png")
    coin_icon.custom_minimum_size = Vector2(26, 26)
    coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    row.add_child(coin_icon)
    var coin_label := Label.new()
    coin_label.text = "+%d" % coins_reward
    coin_label.add_theme_font_size_override("font_size", TextSize.px(18))
    coin_label.add_theme_color_override("font_color", Color("#ffe39c"))
    row.add_child(coin_label)
    var spacer := Control.new()
    spacer.custom_minimum_size.x = 10
    row.add_child(spacer)
    var xp_icon := TextureRect.new()
    xp_icon.texture = load("res://assets/ui/earn_xp.png")
    xp_icon.custom_minimum_size = Vector2(26, 26)
    xp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    xp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    row.add_child(xp_icon)
    var xp_label := Label.new()
    xp_label.text = "+%d XP" % xp_reward
    xp_label.add_theme_font_size_override("font_size", TextSize.px(18))
    xp_label.add_theme_color_override("font_color", Color("#c9b8ff"))
    row.add_child(xp_label)
    return row


# One mission / challenge / bonus: title and status, description, progress bar, reward chips and a CLAIM or PLAY button.
func _earn_task_card(title: String, detail: String, progress: int, target: int, coins_reward: int, xp_reward: int, claimed: bool, on_claim: Callable, play_game_id: String = "") -> PanelContainer:
    var state: String = EarnRules.task_state(progress, target, claimed)
    var card := PanelContainer.new()
    var style: StyleBoxFlat = FantasyTheme.panel_style()
    if state == "ready":
        style.border_color = FantasyTheme.CYAN
        style.bg_color = Color(FantasyTheme.READY, FantasyTheme.SOLID)
    elif state == "claimed":
        style.border_color = FantasyTheme.DIM
        style.bg_color = Color(FantasyTheme.DONE, FantasyTheme.SOLID)
    card.add_theme_stylebox_override("panel", style)
    content.add_child(card)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    card.add_child(col)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 8)
    col.add_child(head)
    var title_label := Label.new()
    title_label.text = title
    title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_label.add_theme_font_size_override("font_size", TextSize.px(21))
    title_label.add_theme_color_override("font_color", FantasyTheme.CYAN if state == "ready" else FantasyTheme.GOLD)
    head.add_child(title_label)
    if state == "claimed":
        var check := TextureRect.new()
        check.texture = load("res://assets/ui/earn_check.png")
        check.custom_minimum_size = Vector2(30, 30)
        check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        head.add_child(check)
    var status := Label.new()
    status.text = EarnRules.status_text(state, progress, target)
    status.add_theme_font_size_override("font_size", TextSize.px(17))
    status.add_theme_color_override("font_color", Color("#9dffc6") if state != "progress" else MUTED)
    head.add_child(status)
    var detail_label := Label.new()
    detail_label.text = detail
    detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_label.add_theme_font_size_override("font_size", TextSize.px(16))
    detail_label.add_theme_color_override("font_color", Color("#e4eaff"))
    col.add_child(detail_label)
    var bar := ProgressBar.new()
    bar.max_value = maxi(1, target)
    bar.value = mini(progress, target)
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 14)
    bar.add_theme_stylebox_override("fill", _earn_bar_fill(Color("#36e58a") if state != "progress" else Color("#fbbf24")))
    col.add_child(bar)
    col.add_child(_earn_reward_row(coins_reward, xp_reward))
    var game_name: String = _game_name(play_game_id) if play_game_id != "" else ""
    var action_text: String = EarnRules.button_text(state, game_name)
    if state == "ready":
        col.add_child(_button(action_text, on_claim, Color("#36e58a"), 52))
    elif action_text != "":
        var gid: String = play_game_id
        col.add_child(_button(action_text, func(): launch(gid), Color("#344a9b"), 48))
    return card


func _login_rewards_page() -> void:
    current_tab = "rewards"
    _mission_reset_if_needed()
    _shell()
    _earn_back_button()
    _heading("Daily Login", "Claim once a day. Come back tomorrow to keep your streak!")
    var state: Dictionary = _earn_login_state()
    _fantasy_reward_card("LOGIN STREAK", "%d consecutive day%s  •  %d total claims" % [login_streak, "" if login_streak == 1 else "s", login_total_claims])
    if login_notice != "":
        _fantasy_reward_card("LATEST LOGIN REWARD", login_notice, "ready")
    if _login_can_claim():
        content.add_child(_button("CLAIM TODAY'S REWARD", _login_claim, Color("#36e58a"), 58))
    else:
        _fantasy_reward_card("COME BACK TOMORROW", "Today's login reward has already been claimed.")
    var grid := GridContainer.new()
    grid.columns = 4
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    content.add_child(grid)
    for i in range(1, 7):
        grid.add_child(_login_day_tile(i, EarnRules.day_state(i, state)))
    content.add_child(_login_day_tile(7, EarnRules.day_state(7, state)))


func _login_day_tile(day: int, state: String) -> PanelContainer:
    var tile := PanelContainer.new()
    tile.name = "LoginDay%d" % day
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var style: StyleBoxFlat = FantasyTheme.panel_style()
    style.set_content_margin_all(6)
    if state == "next":
        style.border_color = FantasyTheme.CYAN
        style.bg_color = Color(FantasyTheme.READY, FantasyTheme.SOLID)
    elif state == "claimed":
        style.border_color = FantasyTheme.DIM
        style.bg_color = Color(FantasyTheme.DONE, FantasyTheme.SOLID)
    tile.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 2)
    tile.add_child(col)
    var day_label := Label.new()
    day_label.text = "DAY %d" % day
    day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    day_label.add_theme_font_size_override("font_size", TextSize.px(15))
    day_label.add_theme_color_override("font_color", FantasyTheme.CYAN if state == "next" else FantasyTheme.GOLD)
    col.add_child(day_label)
    var icon := TextureRect.new()
    icon.texture = load("res://assets/ui/earn_check.png") if state == "claimed" else load("res://assets/ui/coin.png")
    icon.custom_minimum_size = Vector2(0, 40 if day == 7 else 34)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = Color(1, 1, 1, 0.6) if state == "upcoming" else Color.WHITE
    col.add_child(icon)
    var amount := Label.new()
    amount.text = "%d" % int(EarnRules.LOGIN_COINS[day - 1])
    amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    amount.add_theme_font_size_override("font_size", TextSize.px(19))
    col.add_child(amount)
    var xp_label := Label.new()
    xp_label.text = "+%d XP" % int(EarnRules.LOGIN_XP[day - 1]) if day < 7 else "+%d XP  •  BIG REWARD" % int(EarnRules.LOGIN_XP[day - 1])
    xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    xp_label.add_theme_font_size_override("font_size", TextSize.px(12 if day < 7 else 14))
    xp_label.add_theme_color_override("font_color", Color("#c9b8ff"))
    col.add_child(xp_label)
    return tile


func _fantasy_nav_style(selected: bool) -> StyleBoxFlat:
    return FantasyTheme.navigation_style(selected)


func _bottom_navigation(root: VBoxContainer) -> void:
    var separator := ColorRect.new()
    separator.color = FantasyTheme.GOLD
    separator.custom_minimum_size.y = 2
    root.add_child(separator)
    var bar := HBoxContainer.new()
    bar.custom_minimum_size.y = 100
    bar.add_theme_constant_override("separation", 3)
    root.add_child(bar)
    for item in [
        {"id":"home", "label":"Home", "icon":"home"},
        {"id":"games", "label":"Games", "icon":"library"},
        {"id":"rewards", "label":"Spoils", "icon":"achievements"},
        {"id":"shop", "label":"Shop", "icon":"shop"},
        {"id":"profile", "label":"Profile", "icon":"profile"}
    ]:
        var tab_id: String = str(item["id"])
        var selected: bool = current_tab == tab_id
        var button := Button.new()
        button.text = str(item["label"])
        if tab_id == "rewards":
            var ready_count: int = _rewards_ready_count()
            if ready_count > 0:
                button.text = "Spoils %d" % mini(ready_count, 9)
        button.icon = load("res://assets/ui/menu_%s.png" % str(item["icon"]))
        button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
        button.expand_icon = true
        button.add_theme_constant_override("icon_max_width", 30)
        button.add_theme_font_size_override("font_size", TextSize.px(20))
        button.add_theme_color_override("font_color", _button_text_color(FantasyTheme.NAV_ON if selected else FantasyTheme.NAV_OFF))
        button.add_theme_color_override("font_hover_color", _button_text_color(FantasyTheme.NAV_ON))
        button.add_theme_color_override("font_pressed_color", _button_text_color(FantasyTheme.NAV_ON))
        button.add_theme_stylebox_override("normal", _fantasy_nav_style(selected))
        button.add_theme_stylebox_override("hover", _fantasy_nav_style(true))
        button.add_theme_stylebox_override("pressed", _fantasy_nav_style(true))
        button.add_theme_stylebox_override("focus", FantasyTheme.focus_style())
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size.y = 94
        button.pressed.connect(func():
            _play_sound(SFX_TAP)
            match tab_id:
                "home": home()
                "games": library()
                "rewards": _rewards_hub()
                # 74.1: always opens the Shop's front page, at the top.
                "shop": _open_shop_category("home", 0)
                "profile":
                    # During a preview, it goes back to the same place on the page it was opened from.
                    if profile_place >= 0:
                        _reopen_page(player_profile, "", profile_place)
                    else:
                        player_profile()
        )
        bar.add_child(button)


func _section_chips(options: Array[String], selected: String, callback: Callable) -> void:
    var chips := HFlowContainer.new()
    chips.add_theme_constant_override("h_separation", 6)
    chips.add_theme_constant_override("v_separation", 6)
    content.add_child(chips)
    for option in options:
        var chip := _button(option, func(): callback.call(option), _theme_color() if option == selected else PANEL2, 58)
        chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
        chip.add_theme_font_size_override("font_size", TextSize.px(21))
        chips.add_child(chip)


# Phase 30.1: user-supplied fantasy banner visual language.
const FANTASY_BRAND_BANNER = preload("res://assets/lobby/fantasy_brand_banner.png")
const HOME_HERO = preload("res://assets/lobby/home_hero.png")
const LOGO_WORDMARK = preload("res://assets/ui/logo_wordmark.png")
const LIBRARY_BANNER = preload("res://assets/lobby/library_banner.png")
const TILE_SOON = preload("res://assets/lobby/tile_soon.png")
const SHOP_BANNER = preload("res://assets/lobby/shop_banner.png")
const PROFILE_HEADER = preload("res://assets/lobby/profile_banner.png")
const EARN_HEADER = preload("res://assets/lobby/earn_banner.png")
const EarnRules = preload("res://scripts/earn_rules.gd")
const ResultsRules = preload("res://scripts/results_rules.gd")
const HudRules = preload("res://scripts/hud_rules.gd")
const SETTINGS_BANNER = preload("res://assets/lobby/settings_banner.png")

func _fantasy_section_art() -> void:
    var frame := PanelContainer.new()
    var frame_style := _style(Color("#141d4a"), 17)
    frame_style.border_width_left = 2
    frame_style.border_width_right = 2
    frame_style.border_width_top = 2
    frame_style.border_width_bottom = 3
    frame_style.border_color = Color("#f5c76a")
    frame.add_theme_stylebox_override("panel", frame_style)
    content.add_child(frame)
    var illustration := TextureRect.new()
    illustration.texture = FANTASY_BRAND_BANNER
    illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    illustration.custom_minimum_size.y = maxf(220.0, (get_viewport_rect().size.x - 42.0) * 368.0 / 491.0)
    illustration.clip_contents = true
    illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_child(illustration)


# keep_level: the game and its results keep the level chosen with Retry or the level picker. Every menu goes back
# to the player's current level, so Play never starts an old one.
func _shell(keep_level: bool = false):
    page_serial += 1
    if shop_place_ready and is_instance_valid(lobby_scroll):
        shop_place = lobby_scroll.scroll_vertical
    shop_place_ready = false
    profile_place = -1
    settings_place = -1
    previewing_background = next_background_preview
    next_background_preview = ""
    previewing_theme = next_preview
    next_preview = ""
    FantasyTheme.apply(_theme_id(), ThemeLooks.find(_theme_id()))
    # With a menu background on, cards are a little see-through, so it shows on every page.
    FantasyTheme.SOLID = FantasyTheme.see_through(_background_tint()) if _background_id() != "midnight" else (1.0 if _theme_id() == "classic" else 0.90)
    if not keep_level:
        Difficulty.clear_retry_level(game_id)
    tutorial_overlay = null
    pause_overlay = null
    lobby_touch_scrolling = true
    for c in get_children():
        if c != sound_player and c != music:
            c.queue_free()
    # Menus play the menu music. A game page or its results asks for the game's music right after this.
    _play_music("menu")
    # The theme's scene, behind the menus. It stays still in games.
    var scene: Control = ThemeScene.make(_theme_id(), not keep_level and not reduce_motion)
    scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(scene)
    # Darker, so text outside the cards stays easy to read. 0.76 is enough for the brightest part of every scene.
    _screen_tint(Color("#17103d", 0.35) if _theme_id() == "classic" else Color(FantasyTheme.NAVY, 0.76))
    # The Menu Background tints the scene, and draws over it. It stays still in games.
    if _background_id() != "midnight":
        _screen_tint(_background_tint())
        var backdrop: Control = BackdropArt.make(_background_id(), not keep_level and not reduce_motion)
        backdrop.name = "MenuBackground"
        backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        add_child(backdrop)
    # Soft lights behind the interface.
    if show_background_glow:
        for light in [[Rect2(-190, 60, 460, 460), Color(_theme_color(), 0.20)], [Rect2(440, 460, 500, 500), Color(FantasyTheme.CYAN, 0.10)]]:
            var fade := Gradient.new()
            fade.set_color(0, light[1])
            fade.set_color(1, Color(light[1], 0.0))
            var texture := GradientTexture2D.new()
            texture.gradient = fade
            texture.fill = GradientTexture2D.FILL_RADIAL
            texture.fill_from = Vector2(0.5, 0.5)
            texture.fill_to = Vector2(1.0, 0.5)
            var glow := TextureRect.new()
            glow.texture = texture
            glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            glow.position = light[0].position
            glow.size = light[0].size
            glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
            add_child(glow)
    # Keep the interface comfortably inset from the screen edges on phones.
    # This is a visual safety margin; browser safe-area behavior is also tested
    # separately on the actual iPhone.
    var outer := MarginContainer.new()
    outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outer.add_theme_constant_override("margin_left", 16)
    outer.add_theme_constant_override("margin_right", 16)
    outer.add_theme_constant_override("margin_top", 12)
    outer.add_theme_constant_override("margin_bottom", 16)
    add_child(outer)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 0)
    outer.add_child(root)
    var header := HBoxContainer.new()
    header.custom_minimum_size.y = 82
    root.add_child(header)
    var brand := VBoxContainer.new()
    brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(brand)
    # The header logo is a drawn wordmark picture (tools/gen_art_home.py).
    var logo := TextureRect.new()
    logo.texture = LOGO_WORDMARK
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
    logo.custom_minimum_size = Vector2(188, 47)
    logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    brand.add_child(logo)
    var subtitle := Label.new()
    subtitle.text = "A UNIVERSE OF QUICK FUN"
    subtitle.add_theme_font_size_override("font_size", TextSize.px(15))
    subtitle.add_theme_color_override("font_color", MUTED)
    if show_header_tagline:
        brand.add_child(subtitle)
    brand.add_child(_divider(preload("res://assets/fantasy_arcade/royal_crystal_header.png"), 16))
    var wallet_group := HBoxContainer.new()
    wallet_group.alignment = BoxContainer.ALIGNMENT_END
    wallet_group.add_theme_constant_override("separation", 12)
    header.add_child(wallet_group)
    var coin_icon := TextureRect.new()
    coin_icon.texture = preload("res://assets/ui/coin.png")
    coin_icon.custom_minimum_size = Vector2(27, 27)
    coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    wallet_group.add_child(coin_icon)
    var wallet := Label.new()
    wallet.text = "%d" % coins
    wallet.add_theme_font_size_override("font_size", TextSize.px(18))
    wallet.add_theme_color_override("font_color", Color("#fcd34d"))
    wallet_group.add_child(wallet)
    lobby_wallet_label = wallet
    # Keep Settings one tap away on Home without adding another dashboard card.
    if current_tab == "home":
        var settings_button := Button.new()
        settings_button.icon = load("res://assets/ui/menu_settings.png")
        settings_button.expand_icon = true
        settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        settings_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        settings_button.add_theme_constant_override("icon_max_width", 30)
        settings_button.tooltip_text = "Settings"
        settings_button.name = "HeaderSettings"
        settings_button.custom_minimum_size = Vector2(56, 56)
        settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        settings_button.focus_mode = Control.FOCUS_NONE
        settings_button.add_theme_font_size_override("font_size", TextSize.px(27))
        settings_button.add_theme_color_override("font_color", Color("#ffffff"))
        settings_button.add_theme_stylebox_override("normal", _lobby_button_style(Color("#344a76")))
        settings_button.add_theme_stylebox_override("hover", _lobby_button_style(Color("#49679b")))
        settings_button.add_theme_stylebox_override("pressed", _lobby_button_style(Color("#263b62")))
        settings_button.pressed.connect(func():
            _play_sound(SFX_TAP)
            settings()
        )
        wallet_group.add_child(settings_button)
    wallet_group.add_child(_header_avatar(not keep_level))
    var line := ColorRect.new()
    line.color = FantasyTheme.GOLD.darkened(0.20)
    line.custom_minimum_size.y = 2
    root.add_child(line)
    # 73.2: a strip under the header that doesn't scroll, for a back button that must always show (_pin_back).
    pinned_bar = MarginContainer.new()
    pinned_bar.name = "PinnedBar"
    pinned_bar.add_theme_constant_override("margin_top", 10)
    pinned_bar.add_theme_constant_override("margin_bottom", 4)
    pinned_bar.visible = false
    root.add_child(pinned_bar)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    # Hide the skinny scrollbar; the entire content area is swipeable.
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    # Global finger-drag handling prevents buttons and cards blocking swipes.
    scroll.scroll_deadzone = 0
    lobby_scroll = scroll
    root.add_child(scroll)
    content = VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 8 if compact_menus else 16)
    content.add_theme_constant_override("margin_left", 20)
    content.add_theme_constant_override("margin_right", 20)
    content.add_theme_constant_override("margin_top", 20)
    content.add_theme_constant_override("margin_bottom", 28)
    scroll.add_child(content)
    _bottom_navigation(root)

# Puts a back button in the strip under the header, so it shows however far down the page is scrolled.
func _pin_back(button: Button) -> void:
    if not is_instance_valid(pinned_bar):
        content.add_child(button)
        return
    pinned_bar.add_child(button)
    pinned_bar.visible = true


# Opens Profile. In games and on results it can't be tapped, so nobody leaves by accident. It also stays still there.
func _header_avatar(can_tap: bool) -> Button:
    var button := Button.new()
    button.name = "HeaderAvatar"
    button.tooltip_text = "Profile"
    button.custom_minimum_size = Vector2(88, 80)
    button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_STOP if can_tap else Control.MOUSE_FILTER_IGNORE
    for state in ["normal", "hover", "pressed", "disabled", "focus"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    button.pressed.connect(func():
        _play_sound(SFX_TAP)
        _open_profile_section("overview")
    )
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(center)
    var avatar := _framed_avatar(equipped_avatar, 56, "", "calm", can_tap)
    avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    center.add_child(avatar)
    TouchFeedback.attach(button)
    return button


func _screen_tint(color: Color) -> void:
    var tint := ColorRect.new()
    tint.color = color
    tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(tint)


# Classic uses its original picture. Other themes draw a line with their own shape in the middle.
func _divider(classic_picture: Texture2D, height: float) -> Control:
    if _theme_id() != "classic":
        return ThemeMarks.divider(str(ThemeLooks.find(_theme_id())["mark"]), FantasyTheme.GOLD, height)
    var art := TextureRect.new()
    art.texture = classic_picture
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size = Vector2(0, height)
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return art


func _style(color: Color, radius := 14) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = radius
    s.corner_radius_top_right = radius
    s.corner_radius_bottom_left = radius
    s.corner_radius_bottom_right = radius
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

# The color a button really has. Text colors are chosen to be readable on it.
func _button_fill(color: Color) -> Color:
    return color.lerp(FantasyTheme.BLUE, 0.18)

func _lobby_button_style(color: Color) -> StyleBoxFlat:
    var style := _style(_button_fill(color), FantasyTheme.RADIUS)
    style.border_width_left = 2
    style.border_width_right = 2
    style.border_width_top = 2
    style.border_width_bottom = 3
    style.border_color = FantasyTheme.GOLD.lerp(color.lightened(0.30), 0.22)
    style.shadow_color = Color("#0a0639", 0.72)
    style.shadow_size = 5
    style.shadow_offset = Vector2(0, 4)
    return style

# The same size as a normal button, but flat and without the gold border, so it does not look tappable.
func _disabled_button_style() -> StyleBoxFlat:
    var style := _lobby_button_style(FantasyTheme.OFF)
    style.bg_color = FantasyTheme.OFF
    style.border_color = FantasyTheme.OFF_LINE
    style.shadow_size = 0
    style.shadow_offset = Vector2.ZERO
    return style

func _lobby_card_style(accent: Color) -> StyleBoxFlat:
    var style := _style(Color(FantasyTheme.PANEL.lerp(_theme_color(), 0.07 if _theme_id() == "classic" else 0.0), FantasyTheme.SOLID), FantasyTheme.RADIUS)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 15
    style.content_margin_bottom = 15
    style.border_width_left = 3
    style.border_width_right = 1
    style.border_width_top = 1
    style.border_width_bottom = 2
    style.border_color = FantasyTheme.GOLD.lerp(accent, 0.12)
    style.shadow_color = Color("#030a26", 0.38)
    style.shadow_size = 3
    style.shadow_offset = Vector2(0, 3)
    return style


# Phase 3: a single card treatment shared by the full and compact game lists.
# Individual game accents remain in the illustration and genre, not the frame.
func _fantasy_game_card_style() -> StyleBoxFlat:
    var style := FantasyTheme.panel_style()
    style.set_content_margin_all(12)
    style.set_border_width_all(3)
    style.shadow_color = Color("#09051f", 0.65)
    style.shadow_size = 6
    style.shadow_offset = Vector2(0, 3)
    return style

func _fantasy_card_art_frame(art: TextureRect) -> PanelContainer:
    var frame := PanelContainer.new()
    var frame_style := StyleBoxFlat.new()
    frame_style.bg_color = FantasyTheme.NAVY
    frame_style.border_color = FantasyTheme.GOLD
    frame_style.set_border_width_all(3)
    frame_style.set_corner_radius_all(mini(FantasyTheme.RADIUS, 12))
    frame_style.shadow_color = Color("#08041c", 0.7)
    frame_style.shadow_size = 4
    frame_style.set_content_margin_all(4)
    frame.add_theme_stylebox_override("panel", frame_style)
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    frame.add_child(art)
    return frame


# Phase 4: one ornamental divider for every illustrated game card.
# Purely decorative: no input, scores, saves or game state are changed.
func _fantasy_card_ornament() -> HBoxContainer:
    # Phase 5: shared illustrated ornament used by both card sizes.
    # This is display-only and does not capture taps or change game state.
    var ornament := HBoxContainer.new()
    ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ornament.alignment = BoxContainer.ALIGNMENT_CENTER
    ornament.add_child(_divider(preload("res://assets/fantasy_arcade/gold_crystal_divider.png"), 25))
    return ornament


func _menu_accent_text(accent: Color) -> Color:
    # On dark panels, lift darker theme colors so headings stay readable.
    var contrast: float = 0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b
    return accent.lightened(0.45) if contrast < 0.55 else accent


func _button_text_color(background: Color) -> Color:
    # Choose text based on the *rendered* button background, including
    # purchased themes. Light buttons get dark text, dark buttons get white.
    var luminance: float = 0.2126 * background.r + 0.7152 * background.g + 0.0722 * background.b
    return Color("#101827") if luminance > 0.49 else Color("#ffffff")


func _button(text: String, cb: Callable, color := ACCENT, height := 56) -> Button:
    var b := Button.new()
    b.text = text
    # Let touch drags on a button reach the surrounding ScrollContainer.
    # Taps still activate the button normally.
    b.mouse_filter = Control.MOUSE_FILTER_PASS
    # Keep every interactive button comfortably tappable on phones.
    b.custom_minimum_size.y = maxi(height, 62)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size", TextSize.px(21))
    var button_color: Color = _theme_button_color(color)
    var normal_text := _button_text_color(button_color)
    b.add_theme_color_override("font_color", normal_text)
    b.add_theme_color_override("font_hover_color", _button_text_color(button_color.lightened(0.12)))
    b.add_theme_color_override("font_pressed_color", _button_text_color(button_color.darkened(0.12)))
    b.add_theme_color_override("font_focus_color", normal_text)
    b.add_theme_color_override("font_disabled_color", Color("#d6d0f2"))
    b.add_theme_stylebox_override("normal", _lobby_button_style(button_color))
    b.add_theme_stylebox_override("hover", _lobby_button_style(button_color.lightened(0.12)))
    b.add_theme_stylebox_override("pressed", _lobby_button_style(button_color.darkened(0.12)))
    b.add_theme_stylebox_override("disabled", _disabled_button_style())
    b.add_theme_stylebox_override("focus", FantasyTheme.focus_style())
    b.add_theme_constant_override("outline_size", 0)
    b.pressed.connect(func():
        _play_sound(SFX_TAP)
        _haptic(12)
        cb.call()
    )
    TouchFeedback.attach(b)
    return b

func _fantasy_shortcut(asset_name: String, cb: Callable) -> TextureButton:
    var button := TextureButton.new()
    button.texture_normal = load("res://assets/lobby/concept_shortcut_%s.png" % asset_name)
    button.texture_hover = button.texture_normal
    button.texture_pressed = button.texture_normal
    button.ignore_texture_size = true
    button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    # three tiles across the screen; the picture is 360 x 300
    var tile_width: float = (get_viewport_rect().size.x - 44.0) / 3.0
    button.custom_minimum_size = Vector2(0, maxf(98.0, tile_width * 300.0 / 360.0))
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.mouse_filter = Control.MOUSE_FILTER_PASS
    button.pressed.connect(func():
        _play_sound(SFX_TAP)
        cb.call()
    )
    return button


func _menu_button(label: String, cb: Callable, color: Color, icon_name: String, height: int = 56) -> Button:
    var button := _button(label, cb, color, height)
    button.icon = load("res://assets/ui/menu_%s.png" % icon_name)
    button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.expand_icon = true
    button.add_theme_constant_override("icon_max_width", 34)
    return button

# Phase 75: asks music.gd for a track ("" for silence). It changes at the end of the frame, with a crossfade.
func _play_music(track: String) -> void:
    if is_instance_valid(music):
        music.play(track)

func _play_sound(stream: AudioStream) -> void:
    if sound_enabled and is_instance_valid(sound_player):
        sound_player.stream = stream
        sound_player.play()

# A Menu Background's color over the scene, brighter so it is easy to see. Midnight adds no tint.
func _background_tint(background_id: String = "") -> Color:
    var color := _background_color(background_id)
    return Color.from_hsv(color.h, color.s, minf(color.v * 1.4, 1.0), 0.75)


# The background being previewed, or the one the player uses.
func _background_id() -> String:
    return previewing_background if previewing_background != "" else equipped_background


func _background_color(background_id: String = "") -> Color:
    for item in MENU_BACKGROUNDS:
        if str(item["id"]) == (background_id if background_id != "" else _background_id()):
            return Color(str(item["color"]))
    return BG


func _background_name() -> String:
    for item in MENU_BACKGROUNDS:
        if str(item["id"]) == equipped_background:
            return str(item["name"])
    return "Midnight"


# Something on a decorated banner. What the player uses also stays still when Animated Banner is off in Settings.
func _on_banner(banner_id: String, decoration_id: String, inner: Control, tall: float, worn: bool = true) -> PanelContainer:
    var box := PanelContainer.new()
    box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var can_move: bool = not reduce_motion and (banner_animation_enabled or not worn)
    box.add_child(BannerArt.make(banner_id, tall, can_move))
    box.add_child(DecorArt.make(decoration_id, can_move))
    var space := MarginContainer.new()
    space.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for side in ["left", "right", "top", "bottom"]:
        space.add_theme_constant_override("margin_" + side, 14)
    space.add_child(inner)
    box.add_child(space)
    return box


# A banner with a decoration and the player's avatar and nameplate on it. "" is the banner or decoration they use.
func _player_banner(banner_id: String = "", avatar_size: int = 116, mood: String = "calm", decoration_id: String = "") -> PanelContainer:
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 10)
    var avatar := _framed_avatar(equipped_avatar, avatar_size, "", mood)
    avatar.name = "BannerAvatar"
    row.add_child(avatar)
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(column)
    var gap := Control.new()
    gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
    gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(gap)
    var plate := _nameplate()
    plate.name = "BannerName"
    column.add_child(plate)
    return _on_banner(banner_id if banner_id != "" else equipped_banner, decoration_id if decoration_id != "" else equipped_banner_decoration, row, 206, banner_id == "" and decoration_id == "")


# A banner in a list, with nothing on it.
func _banner_sample(banner_id: String, tall: float = 180.0) -> Control:
    return BannerArt.make(banner_id, tall, not reduce_motion)


# A decoration in a list, on the player's own banner. The banner stays still, so the decoration stands out and there is
# less to draw.
func _decoration_sample(decoration_id: String, banner_id: String = "", tall: float = 180.0) -> Control:
    var sample := BannerArt.make(banner_id if banner_id != "" else equipped_banner, tall)
    var decoration := DecorArt.make(decoration_id, not reduce_motion)
    decoration.set_anchors_preset(Control.PRESET_FULL_RECT)
    sample.add_child(decoration)
    return sample


func _save_player_identity(new_name: String, new_motto: String) -> void:
    var clean_name: String = new_name.strip_edges().replace("\n", " ").replace("\r", " ")
    var clean_motto: String = new_motto.strip_edges().replace("\n", " ").replace("\r", " ")
    if clean_name.is_empty():
        identity_edit_notice = "Please enter a player name."
        _open_profile_section("identity")
        return
    custom_player_name = clean_name.substr(0, 18)
    custom_player_motto = clean_motto.substr(0, 48)
    identity_edit_notice = "Your identity has been saved!"
    _save()
    _open_profile_section("identity")


# The player's name on a nameplate. style_id "" is the one they use. Nothing moves when Reduce Motion is on.
func _nameplate(tall: float = 64.0, style_id: String = "", in_middle: bool = false) -> Control:
    return NameArt.make(style_id if style_id != "" else equipped_name_style, custom_player_name, tall, not reduce_motion, in_middle)


func _name_style_owned(item: Dictionary) -> bool:
    return _item_owned("name_style", item)


func _choose_name_style(item_id: String) -> void:
    _choose_cosmetic("name_style", item_id)


# ---- Phase 62: how goals are measured. Only different levels count, so replays and losses don't help. ----

# The saved values for one game, or {} if they are damaged.
func _level_stats_for(source: Dictionary, id: String) -> Dictionary:
    var per_game: Variant = source.get(id, {})
    return per_game if typeof(per_game) == TYPE_DICTIONARY else {}


# Best stars for each cleared level of a game: {level: stars}. 0 stars means it was cleared before stars were saved.
func _cleared_levels(id: String) -> Dictionary:
    var result: Dictionary = {}
    var wins: Dictionary = _level_stats_for(level_wins, id)
    var stars: Dictionary = _level_stats_for(level_stars, id)
    var last: int = LevelData.max_level(id)
    for source in [wins, stars]:
        for key in source:
            var n: int = int(str(key))
            if n >= 1 and n <= last and not result.has(n) and typeof(source[key]) in [TYPE_INT, TYPE_FLOAT] and int(source[key]) > 0:
                result[n] = clampi(_level_stat(level_stars, id, str(n)), 0, 3)
    return result


func _levels_cleared(id: String) -> int:
    return _game_stat(id, "levels")


func _total_levels_cleared() -> int:
    return _goal_stat("levels")


# What one game has reached: "levels", "top_level" or "three_star".
func _game_stat(id: String, stat: String) -> int:
    # Menus ask for these often, so they are only counted again after the game's records change.
    var stamp: int = hash([level_wins.get(id), level_stars.get(id)])
    var saved: Dictionary = game_stat_cache.get(id, {})
    if saved.is_empty() or int(saved["stamp"]) != stamp:
        var cleared: Dictionary = _cleared_levels(id)
        saved = {"stamp": stamp, "levels": cleared.size(), "top_level": 0, "three_star": 0}
        for n in cleared:
            saved["top_level"] = maxi(int(saved["top_level"]), int(n))
            saved["three_star"] += 1 if int(cleared[n]) == 3 else 0
        game_stat_cache[id] = saved
    return int(saved.get(stat, 0))


# What the player has reached across all games. Used by achievements, titles and badges.
func _goal_stat(stat: String) -> int:
    var value: int = 0
    match stat:
        "rounds": return total_games_played
        "wins": return total_wins
        "games_played": return _discovered_game_count()
        "player_level": return level
        "achievements": return _earn_achievements_unlocked()
        "games_won":
            for game in GAMES:
                value += 1 if int(game_win_counts.get(str(game["id"]), 0)) > 0 or _levels_cleared(str(game["id"])) > 0 else 0
        "gold_games":
            for game in GAMES:
                value += 1 if _mastery_rank(str(game["id"])) >= 3 else 0
        "top_level":
            for game in GAMES:
                value = maxi(value, _game_stat(str(game["id"]), stat))
        "levels", "three_star":
            for game in GAMES:
                value += _game_stat(str(game["id"]), stat)
    return value


func _goal_met(item: Dictionary) -> bool:
    return not item.has("stat") or _goal_stat(str(item["stat"])) >= int(item["goal"])


# 0 (Newcomer) to 4 (Diamond). A claimed rank is never lost, even if it was earned by replaying levels before 62.0.
func _mastery_rank(id: String) -> int:
    var cleared: int = _levels_cleared(id)
    var rank: int = 0
    for i in range(MASTERY_TIERS.size()):
        var needed: int = int(MASTERY_TIERS[i]["wins"])
        if cleared >= needed or bool(mastery_rewards_claimed.get("%s:%d" % [id, needed], false)):
            rank = i + 1
    return rank


# Claimed game achievements, not counting the ones that were replaced in 62.0.
func _achievement_claims() -> int:
    var count: int = 0
    for game in GAMES:
        count += _achievement_game_claimed(str(game["id"]))
    return count


# Game achievements in this game that are complete but not claimed.
func _ready_game_goals(id: String) -> Array[String]:
    var ready: Array[String] = []
    for achievement in GAME_ACHIEVEMENT_TIERS:
        if not bool(game_achievement_claimed.get(id + ":" + str(achievement["id"]), false)) and _game_achievement_progress(id, achievement) >= int(achievement["target"]):
            ready.append(str(achievement["name"]))
    return ready


# Saves every title and badge whose goal is met. Returns the names of new titles.
func _keep_titles_and_badges() -> Array[String]:
    var new_titles: Array[String] = []
    for item in PROFILE_TITLES:
        if item.has("stat") and not earned_titles.has(str(item["id"])) and _goal_met(item):
            earned_titles[str(item["id"])] = true
            new_titles.append(str(item["name"]))
    for badge in PROFILE_BADGES:
        if badge.has("stat") and not earned_badges.has(str(badge["id"])) and _goal_met(badge):
            earned_badges[str(badge["id"])] = true
    return new_titles


# Runs when a save from before 62.0 is loaded. Gives the player everything the old rules had given them, pays rewards that
# were waiting to be claimed, then uses the new rules.
func _upgrade_achievement_rules(old_data: Dictionary) -> void:
    if not FileAccess.file_exists("user://miniverse_save.pre_62.json"):
        var copy := FileAccess.open("user://miniverse_save.pre_62.json", FileAccess.WRITE)
        if copy != null:
            copy.store_string(JSON.stringify(old_data))
            copy.close()
    var coins_before: int = coins
    var old_wins: int = 0
    var all_diamond: bool = true
    for game in GAMES:
        var id: String = str(game["id"])
        var wins: int = int(game_win_counts.get(id, 0))
        old_wins += wins
        all_diamond = all_diamond and wins >= 50
        for goal in Economy.OLD_RULES["game_goals"]:
            var key: String = id + ":" + str(goal["id"])
            var reached: int = wins if str(goal["type"]) == "wins" else int(game_play_counts.get(id, 0))
            if reached >= int(goal["target"]) and not bool(game_achievement_claimed.get(key, false)):
                game_achievement_claimed[key] = true
                coins += int(goal["coins"])
        for needed in Economy.OLD_RULES["mastery"]:
            var mastery_key: String = "%s:%d" % [id, needed]
            if wins >= int(needed) and not bool(mastery_rewards_claimed.get(mastery_key, false)):
                mastery_rewards_claimed[mastery_key] = true
                coins += int(Economy.OLD_RULES["mastery"][needed])
    var old_claims: int = game_achievement_claimed.size()
    for look in Economy.OLD_RULES["looks_by_wins"]:
        if old_wins >= int(look[2]):
            _owned_items(str(look[0]))[str(look[1])] = true
    for look in Economy.OLD_RULES["looks_by_claims"]:
        if old_claims >= int(look[2]):
            _owned_items(str(look[0]))[str(look[1])] = true
    var old_achievements: int = 0
    for id in achievement_claimed:
        old_achievements += 1 if bool(achievement_claimed[id]) else 0
    for entry in [["regular", total_games_played >= 10], ["champion", total_wins >= 25], ["collector", _profile_total_stars() >= 20],
            ["hunter", old_achievements >= 10], ["veteran", total_games_played >= 100], ["master", all_diamond]]:
        if entry[1]:
            earned_titles[entry[0]] = true
    for entry in [["champion", total_wins >= 25], ["veteran", total_games_played >= 100]]:
        if entry[1]:
            earned_badges[entry[0]] = true
    # Before levels were recorded one by one, only the number cleared was saved. Levels are always cleared in order.
    var completed: Dictionary = Difficulty.completed_map()
    for game in GAMES:
        var id: String = str(game["id"])
        for n in range(1, mini(int(completed.get(id, 0)), LevelData.max_level(id)) + 1):
            if _level_stat(level_wins, id, str(n)) == 0 and _level_stat(level_stars, id, str(n)) == 0:
                _set_level_stat(level_wins, id, str(n), 1)
    _award_achievements()
    _keep_titles_and_badges()
    if total_games_played > 0:
        achievement_update_notice = "There are new goals for clearing new levels, earning stars and trying more games. You keep everything you unlocked."
        if not achievement_new.is_empty():
            achievement_update_notice += " Your progress has already earned %d of the new achievements." % achievement_new.size()
        if coins > coins_before:
            achievement_update_notice += " You got %d coins for these and any rewards you hadn't claimed." % (coins - coins_before)
    achievement_new.clear()


# ---- Phase 61: the unlock rules for all eight kinds of cosmetic. Types and prices are in scripts/economy.gd. ----

func _owned_items(kind: String) -> Dictionary:
    match kind:
        "theme": return owned_themes
        "avatar": return owned_avatars
        "effect": return owned_effects
        "frame": return owned_avatar_frames
        "name_style": return owned_name_styles
        "decoration": return owned_banner_decorations
        "banner": return owned_banners
        "background": return owned_backgrounds
        "game": return owned_games
    return {}


# Something the player already has stays theirs, even if it is unlocked in a different way now.
func _item_owned(kind: String, item: Dictionary) -> bool:
    if _owned_items(kind).has(str(item["id"])):
        return true
    match Economy.unlock_type(item):
        "free":
            return true
        "earned":
            return _item_goal_met(item)
    return false


func _item_goal_met(item: Dictionary) -> bool:
    var levels_goal: int = int(item.get("levels_cleared_required", 0))
    var claims_goal: int = int(item.get("achievement_claims_required", 0))
    return level >= int(item.get("level_required", 0)) and (levels_goal == 0 or _total_levels_cleared() >= levels_goal) and (claims_goal == 0 or _achievement_claims() >= claims_goal)


# Short text on a locked item: its price, its goal, or the pack it comes in.
func _item_lock_text(item: Dictionary) -> String:
    match Economy.unlock_type(item):
        "money":
            return "IN THE SUPPORTER PACK" if _in_bundle(item) else "PREMIUM  •  " + _item_money_price(item)
        "earned":
            if int(item.get("achievement_claims_required", 0)) > 0:
                return _achievement_cosmetic_progress(item)
            if int(item.get("levels_cleared_required", 0)) > 0:
                return _mastery_cosmetic_progress(item)
            return "LEVEL %d" % int(item["level_required"])
    return "%d coins" % int(item.get("price", 0))


func _item_money_price(item: Dictionary) -> String:
    return str(billing.store.price_text(MonetizationRules.find(str(item.get("product", "")))))


# A pack with coins or more than one look is sold on the store page, where everything in it is listed.
func _in_bundle(item: Dictionary) -> bool:
    var product: Dictionary = MonetizationRules.find(str(item.get("product", "")))
    return int(product.get("coins", 0)) > 0 or (product.get("unlocks", []) as Array).size() > 1


func _item_button_text(item: Dictionary, state: String) -> String:
    if state == "locked":
        match Economy.unlock_type(item):
            "money":
                return "SEE SUPPORTER PACK" if _in_bundle(item) else "BUY  " + _item_money_price(item)
            "earned":
                if int(item.get("level_required", 0)) == 0:
                    return "LOCKED"
    return ProfileRules.button_for(state, int(item.get("price", 0)), int(item.get("level_required", 0)), coins, level)


# The unlock part of a _pf_cosmetic_card() spec.
func _item_unlock_spec(item: Dictionary, state: String) -> Dictionary:
    var levels_goal: int = int(item.get("levels_cleared_required", 0))
    var claims_goal: int = int(item.get("achievement_claims_required", 0))
    var goal: int = maxi(levels_goal, claims_goal)
    return {"state": state, "lock_text": _item_lock_text(item), "button": _item_button_text(item, state), "goal": goal,
        "current": _total_levels_cleared() if levels_goal > 0 else _achievement_claims(), "disabled": goal > 0 and state == "locked"}


# Equips an item, or unlocks it. This is the only place where coins are spent.
func _choose_cosmetic(kind: String, id: String) -> void:
    var item: Dictionary = Economy.find_item(kind, id)
    if item.is_empty():
        return
    var item_name: String = str(item["name"])
    var price: int = int(item.get("price", 0))
    if _item_owned(kind, item):
        _equip_cosmetic(kind, id)
        _cosmetic_notice(kind, "Equipped %s!" % item_name)
    else:
        match Economy.unlock_type(item):
            "money":
                if _in_bundle(item):
                    _open_shop_category("store", 0, "Product_supporter")
                else:
                    _store_buy(str(item["product"]), kind)
                return
            "earned":
                if int(item.get("achievement_claims_required", 0)) > 0:
                    _cosmetic_notice(kind, "Claim more game achievements! " + _achievement_cosmetic_progress(item))
                elif int(item.get("levels_cleared_required", 0)) > 0:
                    _cosmetic_notice(kind, "Clear more new levels! " + _mastery_cosmetic_progress(item))
                else:
                    _cosmetic_notice(kind, "Reach level %d to unlock %s." % [int(item["level_required"]), item_name])
            "coins":
                if coins >= price:
                    coins -= price
                    _owned_items(kind)[id] = true
                    _equip_cosmetic(kind, id)
                    _cosmetic_notice(kind, "Unlocked and equipped %s for %d coins!" % [item_name, price])
                    _play_sound(SFX_COLLECT)
                else:
                    _cosmetic_notice(kind, "You need %d more coins to unlock %s." % [price - coins, item_name])
    _save()
    _show_cosmetic_page(kind)


func _equip_cosmetic(kind: String, id: String) -> void:
    match kind:
        "theme": equipped_theme = id
        "avatar": equipped_avatar = id
        "effect": equipped_effect = id
        "frame": equipped_avatar_frame = id
        "name_style": equipped_name_style = id
        "decoration": equipped_banner_decoration = id
        "banner": equipped_banner = id
        "background": equipped_background = id


func _cosmetic_notice(kind: String, text: String) -> void:
    match kind:
        "frame":
            if current_tab == "shop":
                shop_message = text
            else:
                frame_notice = text
        "name_style":
            if current_tab == "shop":
                shop_message = text
            else:
                name_style_notice = text
        "decoration":
            if current_tab == "shop":
                shop_message = text
            else:
                banner_decoration_notice = text
        "banner":
            if current_tab == "shop":
                shop_message = text
            else:
                cosmetic_unlock_message = text
        "background":
            # A preview from Settings goes back there, wherever it was opened from.
            if current_tab == "shop" and settings_place < 0:
                shop_message = text
            else:
                cosmetic_unlock_message = text
        "game":
            game_notice = text
        "avatar":
            if current_tab == "profile":
                cosmetic_unlock_message = text
            else:
                shop_message = text
        _: shop_message = text


func _show_cosmetic_page(kind: String) -> void:
    var notice := ""
    match kind:
        "frame":
            # Frames, name styles, banners and decorations are in both the Shop and Profile.
            if current_tab == "shop":
                shop()
                return
            notice = frame_notice
            frame_notice = ""
            _reopen_page(func(): _open_profile_section("frames"), notice, profile_place)
        "name_style":
            if current_tab == "shop":
                shop()
                return
            notice = name_style_notice
            name_style_notice = ""
            _reopen_page(func(): _open_profile_section("name_styles"), notice, profile_place)
        "decoration":
            if current_tab == "shop":
                shop()
                return
            notice = banner_decoration_notice
            banner_decoration_notice = ""
            _reopen_page(func(): _open_profile_section("decorations"), notice, profile_place)
        "banner":
            if current_tab == "shop":
                shop()
                return
            notice = cosmetic_unlock_message
            cosmetic_unlock_message = ""
            _reopen_page(func(): _open_profile_section("banners"), notice, profile_place)
        "background":
            if current_tab == "shop" and settings_place < 0:
                shop()
                return
            notice = cosmetic_unlock_message
            cosmetic_unlock_message = ""
            _reopen_page(func(): _settings_page("backgrounds"), notice, settings_place)
        "avatar":
            # 74.2: avatars are in both the Shop and Profile.
            if current_tab != "profile":
                shop()
                return
            notice = cosmetic_unlock_message
            cosmetic_unlock_message = ""
            _reopen_page(func(): _open_profile_section("avatars"), notice, profile_place)
        "game":
            notice = game_notice
            game_notice = ""
            if current_tab == "games" and library_detail_id != "":
                var id: String = library_detail_id
                _reopen_page(func(): library_game_page(id), notice)
            else:
                _toast(notice)
        _: shop()


# Shows the page the player is on again, after something on it changes, without moving them. After a preview, place is
# how far down to go instead.
func _reopen_page(open: Callable, notice: String = "", place: int = -1) -> void:
    if place < 0:
        place = lobby_scroll.scroll_vertical if is_instance_valid(lobby_scroll) else 0
    open.call()
    _scroll_back(place)
    _toast(notice)


# A message that stays in view wherever the page is scrolled to. It never blocks taps, and goes away by itself.
func _toast(text: String) -> void:
    if text == "":
        return
    var toast := PanelContainer.new()
    toast.name = "Toast"
    var style := _fantasy_game_card_style()
    style.bg_color = FantasyTheme.PANEL
    style.border_color = FantasyTheme.CYAN
    toast.add_theme_stylebox_override("panel", style)
    toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
    # Just below the top of the page.
    toast.offset_left = 24
    toast.offset_right = -24
    toast.offset_top = 106
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", TextSize.px(22))
    label.add_theme_color_override("font_color", Color("#e4eaff"))
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast.add_child(label)
    add_child(toast)
    # Longer messages stay for longer.
    var tween := toast.create_tween()
    tween.tween_interval(3.0 + text.length() * 0.04)
    tween.tween_callback(toast.queue_free)


# Adds everything bought with real money. Safe to call at any time.
func _grant_purchased_looks() -> void:
    for look in MonetizationRules.purchased_looks(purchase_ledger):
        _owned_items(str(look["kind"]))[str(look["id"])] = true


# A one-time product the player has bought, or one that would only sell looks they already have.
func _product_owned(product: Dictionary) -> bool:
    if str(product["kind"]) == "consumable":
        return false
    if str(product["kind"]) == "subscription":
        return MonetizationRules.subscription_active(purchase_ledger, str(product["id"]), int(Time.get_unix_time_from_system()))
    if MonetizationRules.has_purchase(purchase_ledger, str(product["id"])):
        return true
    var looks: Array = product.get("unlocks", [])
    if looks.is_empty() or int(product["coins"]) > 0:
        return false
    for look in looks:
        if not _owned_items(str(look["kind"])).has(str(look["id"])):
            return false
    return true


func _achievement_cosmetic_progress(item: Dictionary) -> String:
    var goal: int = int(item.get("achievement_claims_required", 0))
    return "%d / %d ACHIEVEMENTS CLAIMED" % [mini(_achievement_claims(), goal), goal]


func _mastery_cosmetic_progress(item: Dictionary) -> String:
    var goal: int = int(item.get("levels_cleared_required", 0))
    return "%d / %d LEVELS CLEARED" % [mini(_total_levels_cleared(), goal), goal]


func _banner_decoration_owned(item: Dictionary) -> bool:
    return _item_owned("decoration", item)


func _choose_banner_decoration(decoration_id: String) -> void:
    _choose_cosmetic("decoration", decoration_id)


func _banner_color() -> Color:
    for item in PROFILE_BANNERS:
        if str(item["id"]) == equipped_banner:
            return Color(str(item["color"]))
    return Color("#3450a2")


# Dark enough for text to be easy to read on it.
func _banner_card_color() -> Color:
    return _banner_color().darkened(0.52)


func _banner_name() -> String:
    for item in PROFILE_BANNERS:
        if str(item["id"]) == equipped_banner:
            return str(item["name"])
    return "Starlight"


func _equip_background(id: String) -> void:
    _choose_cosmetic("background", id)


func _equip_banner(id: String) -> void:
    _choose_cosmetic("banner", id)


func _cosmetic_owned(kind: String, item: Dictionary) -> bool:
    return _item_owned(kind, item)


func _theme_id() -> String:
    return previewing_theme if previewing_theme != "" else equipped_theme


func _theme_color() -> Color:
    for item in SHOP_THEMES:
        if str(item["id"]) == _theme_id():
            return Color(str(item["color"]))
    return ACCENT

func _theme_button_color(base: Color) -> Color:
    # Recolor standard navigation and secondary buttons while keeping
    # gameplay-specific bright colors (green play, gold daily, etc.) intact.
    if base == Color("#344a9b") or base == PANEL2 or base == Color("#344a76"):
        return base.lerp(_theme_color(), 0.48) if FantasyTheme.BUTTON.a == 0.0 else FantasyTheme.BUTTON
    if base == ACCENT:
        return _theme_color()
    return base


func _shop_purchase(theme_id: String) -> void:
    _choose_cosmetic("theme", theme_id)


func _avatar_purchase(avatar_id: String) -> void:
    _choose_cosmetic("avatar", avatar_id)


# mood is "calm", "happy" or "sad". Nothing moves when Reduce Motion is on.
func _framed_avatar(avatar_id: String, dimension: int = 64, frame_id: String = "", mood: String = "calm", can_move: bool = true) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # HBoxContainer otherwise stretches the frame to match taller name/rank text.
    # Keep the avatar square and center it vertically beside player details.
    panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    # Frames are drawn to scale, so they look the same at every size.
    var square_size: float = roundf(dimension * FrameArt.SCALE)
    panel.custom_minimum_size = Vector2(square_size, square_size)
    panel.pivot_offset = panel.custom_minimum_size * 0.5
    var avatar_picture: Control = AvatarArt.make(avatar_id, dimension, can_move and not reduce_motion, mood)
    avatar_picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    avatar_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    panel.add_child(avatar_picture)
    panel.add_child(FrameArt.make(frame_id if frame_id != "" else equipped_avatar_frame, can_move and not reduce_motion))
    return panel


# A frame in a list. The avatar stays still, so the frame stands out and there is less to draw.
func _frame_sample(frame_id: String, dimension: int) -> PanelContainer:
    var sample := _framed_avatar(equipped_avatar, dimension, frame_id)
    sample.get_child(0).moving = false
    return sample


# ---------------------------------------------------------------------------------------------
# Phase 46: every Profile sub-page in the Fantasy Arcade layout. Shared pieces: _pf_cosmetic_card (a grid card
# with preview, status, progress and one button) and _pf_row (a compact list row). Logic functions
# (_choose_*, _equip_*) are unchanged. Rules: scripts/profile_rules.gd.
# ---------------------------------------------------------------------------------------------
func _pf_state_style(state: String, margin: int = 10) -> StyleBoxFlat:
    var style: StyleBoxFlat = _fantasy_game_card_style()
    style.set_content_margin_all(margin)
    if state == "equipped":
        style.border_color = FantasyTheme.CYAN
    elif state == "locked":
        style.border_color = FantasyTheme.DIM
    return style


func _pf_text(text: String, size: int, color: Color, center: bool = false) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", TextSize.px(size))
    label.add_theme_color_override("font_color", color)
    if center:
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    return label


func _pf_chip(text: String, state: String) -> Label:
    var chip := Label.new()
    chip.text = " " + text + " "
    chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    chip.add_theme_font_size_override("font_size", TextSize.px(13))
    chip.add_theme_color_override("font_color", Color("#0b1026"))
    var style := StyleBoxFlat.new()
    style.bg_color = FantasyTheme.CYAN if state == "equipped" else (Color("#36e58a") if state == "owned" else Color("#a99bd0"))
    style.set_corner_radius_all(10)
    style.content_margin_top = 2
    style.content_margin_bottom = 2
    chip.add_theme_stylebox_override("normal", style)
    return chip


func _pf_progress(current: int, goal: int, accent: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.max_value = maxi(1, goal)
    bar.value = mini(current, goal)
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 14)
    bar.add_theme_stylebox_override("fill", _earn_bar_fill(accent))
    return bar


# spec: id, title, desc, state ("equipped"/"owned"/"locked"), button, on_press, and optionally preview (Control),
# wide (preview fills the card), lock_text, goal + current (progress bar while locked), color, disabled.
func _pf_cosmetic_card(spec: Dictionary) -> PanelContainer:
    var state: String = str(spec["state"])
    var card := PanelContainer.new()
    card.name = "Cosmetic_%s" % str(spec["id"])
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", _pf_state_style(state))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    card.add_child(col)
    if spec.has("preview"):
        var preview: Control = spec["preview"]
        if state == "locked" and not spec.has("preview_kind"):
            preview.modulate = Color(1, 1, 1, 0.65)
        if bool(spec.get("wide", false)):
            col.add_child(preview)
        else:
            var holder := CenterContainer.new()
            col.add_child(holder)
            holder.add_child(preview)
    col.add_child(_pf_text(str(spec["title"]), 18, FantasyTheme.CYAN if state == "equipped" else FantasyTheme.GOLD, true))
    col.add_child(_pf_text(str(spec["desc"]), 13, MUTED, true))
    if state == "locked" and str(spec.get("lock_text", "")) != "":
        col.add_child(_pf_text(str(spec["lock_text"]), 14, Color("#ffe39c"), true))
    if state == "locked" and int(spec.get("goal", 0)) > 0:
        col.add_child(_pf_progress(int(spec.get("current", 0)), int(spec["goal"]), Color("#fbbf24")))
    var cb: Callable = spec["on_press"]
    var accent: Color = spec.get("color", Color("#344a76"))
    var button := _button(str(spec["button"]), cb, accent if state != "equipped" else PANEL2, 48)
    button.add_theme_font_size_override("font_size", TextSize.px(15))
    button.disabled = bool(spec.get("disabled", false)) or state == "equipped"
    if spec.has("preview_kind") and state != "equipped":
        col.add_child(_preview_button(str(spec["preview_kind"]), str(spec["id"]), str(spec.get("preview_from", "profile"))))
    col.add_child(button)
    return card


# A compact list row. Returns the text column so the caller can add a progress bar or button below.
func _pf_row(icon_text: String, icon_color: Color, title: String, desc: String, state: String, chip_text: String, card_name: String = "") -> VBoxContainer:
    var card := PanelContainer.new()
    if card_name != "":
        card.name = card_name
    card.add_theme_stylebox_override("panel", _pf_state_style(state, 12))
    content.add_child(card)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    card.add_child(row)
    var icon := _pf_text(icon_text, 30, icon_color, true)
    icon.custom_minimum_size.x = 44
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(icon)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 3)
    row.add_child(col)
    col.add_child(_pf_text(title, 19, FantasyTheme.CYAN if state == "equipped" else FantasyTheme.GOLD))
    if desc != "":
        col.add_child(_pf_text(desc, 14, Color("#e4eaff")))
    row.add_child(_pf_chip(chip_text, state))
    return col


func _pf_grid() -> GridContainer:
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    return grid


func _pf_symbol(symbol: String, color: Color, size: int = 44) -> Label:
    var label := _pf_text(symbol if symbol != "" else "—", size, color, true)
    label.custom_minimum_size = Vector2(0, 64)
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return label


func _pf_view_home() -> void:
    content.add_child(_menu_button("VIEW ON HOME", home, PANEL2, "home"))


func _profile_name_styles_page() -> void:
    _heading("Name Styles", "Every nameplate looks different, and premium ones move. They're shown on Home, in Profile and after every game.")
    var current: PanelContainer = _fantasy_reward_card("CURRENT NAMEPLATE", str(Economy.find_item("name_style", equipped_name_style)["name"]), "ready")
    current.get_child(0).add_child(_nameplate(90, "", true))
    if name_style_notice != "":
        _fantasy_reward_card("NAME STYLE UPDATE", name_style_notice, "ready")
    # Full width, so long names are easy to read.
    var grid := _pf_grid()
    grid.columns = 1
    for item in NAME_STYLES:
        var id: String = str(item["id"])
        var state: String = ProfileRules.cosmetic_state(_name_style_owned(item), equipped_name_style == id)
        var color: Color = Color(str(item["color"]))
        var chosen: String = id
        var press_cb: Callable = func(): _choose_name_style(chosen)
        grid.add_child(_pf_cosmetic_card({"id": id, "title": str(item["name"]), "desc": str(item["description"]),
            "preview": _nameplate(90, id, true), "wide": true, "preview_kind": "name_style",
            "on_press": press_cb, "color": color}.merged(_item_unlock_spec(item, state))))
    _pf_view_home()


func _profile_identity_page() -> void:
    _heading("Player Identity", "Make your avatar card feel like yours.")
    var preview := PanelContainer.new()
    preview.name = "IdentityPreview"
    preview.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(preview)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    preview.add_child(row)
    row.add_child(_framed_avatar(equipped_avatar, 96))
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(col)
    col.add_child(_nameplate())
    col.add_child(_pf_text(custom_player_motto, 15, Color("#e4eaff")))
    col.add_child(_pf_text(_title_display_name(equipped_title).to_upper(), 14, FantasyTheme.GOLD))
    if identity_edit_notice != "":
        _fantasy_reward_card("UPDATE", identity_edit_notice, "ready")
    var form := PanelContainer.new()
    form.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(form)
    var fields := VBoxContainer.new()
    fields.add_theme_constant_override("separation", 6)
    form.add_child(fields)
    fields.add_child(_pf_text("PLAYER NAME (MAX 18)", 15, FantasyTheme.GOLD))
    var name_input := LineEdit.new()
    name_input.name = "NameInput"
    name_input.text = custom_player_name
    name_input.max_length = 18
    name_input.custom_minimum_size.y = 88
    fields.add_child(name_input)
    PhoneTyping.attach(name_input, "Player name", "words")
    fields.add_child(_pf_text("PROFILE MOTTO (MAX 48)", 15, FantasyTheme.GOLD))
    var motto_input := LineEdit.new()
    motto_input.name = "MottoInput"
    motto_input.text = custom_player_motto
    motto_input.max_length = 48
    motto_input.custom_minimum_size.y = 88
    fields.add_child(motto_input)
    PhoneTyping.attach(motto_input, "Profile motto", "sentences")
    content.add_child(_button("SAVE NAME & MOTTO", func(): _save_player_identity(name_input.text, motto_input.text), _theme_color(), 56))
    _pf_view_home()


func _profile_decorations_page() -> void:
    _heading("Banner Decorations", "They go around the edges of any banner, and premium ones move. Here they are on yours.")
    _fantasy_reward_card("YOUR CURRENT LOOK", str(Economy.find_item("decoration", equipped_banner_decoration)["name"]), "ready")
    if banner_decoration_notice != "":
        _fantasy_reward_card("DECORATION UPDATE", banner_decoration_notice, "ready")
    var grid := _pf_grid()
    grid.columns = 1
    for item in BANNER_DECORATIONS:
        var id: String = str(item["id"])
        var owned: bool = _banner_decoration_owned(item)
        var state: String = ProfileRules.cosmetic_state(owned, equipped_banner_decoration == id)
        var chosen: String = id
        var press_cb: Callable = func(): _choose_banner_decoration(chosen)
        grid.add_child(_pf_cosmetic_card({"id": id, "title": str(item["name"]), "desc": str(item["description"]),
            "preview": _decoration_sample(id), "wide": true, "preview_kind": "decoration",
            "on_press": press_cb, "color": Color(str(item["color"]))}.merged(_item_unlock_spec(item, state))))
    _pf_view_home()


func _profile_banners_page() -> void:
    _heading("Profile Banners", "Every banner is a different scene, and premium ones move. Yours is shown on Home, in Profile and after every game.")
    if cosmetic_unlock_message != "":
        _fantasy_reward_card("CUSTOMIZATION", cosmetic_unlock_message, "ready")
        cosmetic_unlock_message = ""
    _fantasy_reward_card("CURRENTLY EQUIPPED", _banner_name(), "ready")
    var grid := _pf_grid()
    grid.columns = 1
    for item in PROFILE_BANNERS:
        var id: String = str(item["id"])
        var owned: bool = _cosmetic_owned("banner", item)
        var state: String = ProfileRules.cosmetic_state(owned, equipped_banner == id)
        var chosen: String = id
        var press_cb: Callable = func(): _equip_banner(chosen)
        grid.add_child(_pf_cosmetic_card({"id": id, "title": str(item["name"]), "desc": str(item["description"]),
            "preview": _banner_sample(id), "wide": true, "preview_kind": "banner",
            "on_press": press_cb, "color": Color(str(item["color"]))}.merged(_item_unlock_spec(item, state))))
    _pf_view_home()


# 74.2: avatars in Profile > Customize, as well as in the Shop.
func _profile_avatars_page() -> void:
    _heading("Avatars", "Every avatar reacts when a level ends, and premium avatars move. Yours is shown on Home, in Profile and after every game.")
    if cosmetic_unlock_message != "":
        _fantasy_reward_card("CUSTOMIZATION", cosmetic_unlock_message, "ready")
        cosmetic_unlock_message = ""
    var wearing := PanelContainer.new()
    wearing.name = "AvatarWearing"
    wearing.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(wearing)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    wearing.add_child(row)
    row.add_child(_framed_avatar(equipped_avatar, 96))
    var words := VBoxContainer.new()
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(words)
    # Plain labels, like the Frames page: wrapping labels in this row shrink to one letter wide.
    for line in [["EQUIPPED", 14, MUTED], [str(Economy.find_item("avatar", equipped_avatar).get("name", "Star")), 24, FantasyTheme.GOLD]]:
        var label := Label.new()
        label.text = str(line[0])
        label.add_theme_font_size_override("font_size", TextSize.px(int(line[1])))
        label.add_theme_color_override("font_color", line[2])
        words.add_child(label)
    words.add_child(_earn_reward_row_coins(coins))
    var grid := _pf_grid()
    for item in SHOP_AVATARS:
        var id: String = str(item["id"])
        var state: String = ProfileRules.cosmetic_state(_item_owned("avatar", item), equipped_avatar == id)
        var chosen: String = id
        var press_cb: Callable = func(): _avatar_purchase(chosen)
        var spec: Dictionary = {"id": id, "title": str(item["name"]), "desc": str(item["description"]),
            "preview": _framed_avatar(id, 110), "preview_kind": "avatar", "on_press": press_cb, "color": Color(str(item["color"]))}.merged(_item_unlock_spec(item, state))
        grid.add_child(_pf_cosmetic_card(spec))


func _profile_badges_page() -> void:
    _heading("Profile Badges", "Earn badges through gameplay and equip one to display.")
    var earned: int = 0
    for badge in PROFILE_BADGES:
        if _badge_unlocked(str(badge["id"])):
            earned += 1
    _earn_strip("EARNED", earned, PROFILE_BADGES.size(), Color("#fbbf24"))
    var grid := _pf_grid()
    for badge in PROFILE_BADGES:
        var id: String = str(badge["id"])
        var unlocked: bool = _badge_unlocked(id)
        var state: String = ProfileRules.cosmetic_state(unlocked, equipped_profile_badge == id)
        var color: Color = Color(str(badge["color"]))
        var chosen: String = id
        var press_cb: Callable = func(): _equip_profile_badge(chosen)
        grid.add_child(_pf_cosmetic_card({"id": id, "title": str(badge["name"]), "desc": str(badge["requirement"]), "state": state,
            "preview": _pf_symbol(str(badge["symbol"]), color),
            "button": ProfileRules.button_for(state, 0, 0, 0, 0) if unlocked else "LOCKED", "disabled": not unlocked,
            "goal": int(badge.get("goal", 0)), "current": 0 if unlocked else _goal_stat(str(badge["stat"])),
            "on_press": press_cb, "color": color.darkened(0.2)}))


func _profile_titles_page() -> void:
    _heading("Player Titles", "Earn titles through gameplay, then choose one to display.")
    for item in PROFILE_TITLES:
        var id: String = str(item["id"])
        var unlocked: bool = _title_unlocked(id)
        var state: String = ProfileRules.cosmetic_state(unlocked, equipped_title == id)
        var col: VBoxContainer = _pf_row("♛" if unlocked else "◆", FantasyTheme.GOLD if unlocked else MUTED, str(item["name"]), str(item["requirement"]), state, "EQUIPPED" if state == "equipped" else ("UNLOCKED" if unlocked else "LOCKED"), "Title_%s" % id)
        if not unlocked:
            _goal_progress(col, _goal_stat(str(item["stat"])), int(item["goal"]))
        if state == "owned":
            var chosen: String = id
            col.add_child(_button("EQUIP", func(): _equip_profile_title(chosen), Color("#344a9b"), 48))


func _profile_showcase_page() -> void:
    _heading("Featured Showcase", "Show an earned badge and a favorite game on your profile.")
    var summary := PanelContainer.new()
    summary.name = "ShowcaseSummary"
    summary.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(summary)
    var summary_col := VBoxContainer.new()
    summary_col.add_theme_constant_override("separation", 4)
    summary.add_child(summary_col)
    summary_col.add_child(_showcase_label())
    summary_col.add_child(_showcase_game_label())
    _home_section_title("FEATURED BADGE")
    var grid := _pf_grid()
    for badge in PROFILE_BADGES:
        var id: String = str(badge["id"])
        var unlocked: bool = _badge_unlocked(id)
        var state: String = ProfileRules.cosmetic_state(unlocked, showcased_badge == id)
        var color: Color = Color(str(badge["color"]))
        var chosen: String = id
        var press_cb: Callable = func(): _choose_showcase_badge(chosen)
        var text: String = "FEATURED" if state == "equipped" else ("FEATURE" if unlocked else "LOCKED")
        grid.add_child(_pf_cosmetic_card({"id": "badge_" + id, "title": str(badge["name"]), "desc": str(badge["requirement"]), "state": state,
            "preview": _pf_symbol(str(badge["symbol"]), color, 38), "button": text, "disabled": not unlocked,
            "on_press": press_cb, "color": color.darkened(0.2)}))
    if showcased_badge != "none":
        content.add_child(_button("CLEAR FEATURED BADGE", func(): _choose_showcase_badge("none"), PANEL2, 48))
    _home_section_title("FEATURED GAME")
    if showcased_game != "none":
        content.add_child(_button("CLEAR FEATURED GAME", func(): _choose_showcase_game("none"), PANEL2, 48))
    var shown: int = ProfileRules.games_visible(GAMES.size(), showcase_pages)
    for i in range(shown):
        content.add_child(_pf_showcase_game_row(GAMES[i]))
    if shown < GAMES.size():
        content.add_child(_button("SHOW MORE  (%d MORE)" % (GAMES.size() - shown), func():
            showcase_pages += 1
            _reopen_page(player_profile)
        , PANEL2, 52))
    _pf_view_home()


func _pf_showcase_game_row(g: Dictionary) -> PanelContainer:
    var id: String = str(g.id)
    var selected: bool = showcased_game == id
    var card := PanelContainer.new()
    card.name = "ShowGame_%s" % id
    card.add_theme_stylebox_override("panel", _pf_state_style("equipped" if selected else "owned", 8))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    card.add_child(row)
    var pic := TextureRect.new()
    pic.texture = load("res://assets/lobby/tile_%s.png" % id)
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    pic.custom_minimum_size = Vector2(120, 54)
    pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(pic)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(col)
    col.add_child(_pf_text(str(g.title), 17, FantasyTheme.CYAN if selected else FantasyTheme.GOLD))
    col.add_child(_pf_text("%d plays  •  Best %d" % [int(game_play_counts.get(id, 0)), int(best_scores.get(id, 0))], 13, MUTED))
    var chosen: String = id
    var button := _button("FEATURED" if selected else "FEATURE", func(): _choose_showcase_game(chosen), PANEL2 if selected else _theme_color(), 44)
    button.custom_minimum_size = Vector2(120, 48)
    button.size_flags_horizontal = Control.SIZE_SHRINK_END
    button.add_theme_font_size_override("font_size", TextSize.px(14))
    button.disabled = selected
    row.add_child(button)
    return card


func _profile_collection_page() -> void:
    var owned_badges: int = 0
    for badge in PROFILE_BADGES:
        if _badge_unlocked(str(badge["id"])):
            owned_badges += 1
    var categories: Array[Dictionary] = [
        {"name":"Themes", "icon":"✹", "owned":owned_themes.size(), "total":SHOP_THEMES.size(), "equipped":equipped_theme},
        {"name":"Avatars", "icon":"♥", "owned":owned_avatars.size(), "total":SHOP_AVATARS.size(), "equipped":equipped_avatar},
        {"name":"Avatar Frames", "icon":"◆", "owned":owned_avatar_frames.size(), "total":AVATAR_FRAMES.size(), "equipped":equipped_avatar_frame},
        {"name":"Profile Badges", "icon":"★", "owned":owned_badges, "total":PROFILE_BADGES.size(), "equipped":equipped_profile_badge},
        {"name":"Victory Effects", "icon":"✦", "owned":owned_effects.size(), "total":SHOP_EFFECTS.size(), "equipped":equipped_effect}
    ]
    var total_owned: int = 0
    var total_available: int = 0
    for category in categories:
        total_owned += int(category["owned"])
        total_available += int(category["total"])
    _heading("Cosmetic Collection", "Your complete MiniVerse customization progress.")
    _fantasy_reward_card("COLLECTION OVERVIEW", "%d / %d cosmetics unlocked (%d%%)" % [total_owned, total_available, ProfileRules.percent(total_owned, total_available)], "ready")
    content.add_child(_pf_progress(total_owned, total_available, Color("#fbbf24")))
    for category in categories:
        var owned_count: int = int(category["owned"])
        var available_count: int = int(category["total"])
        var col: VBoxContainer = _pf_row(str(category["icon"]), FantasyTheme.GOLD, str(category["name"]), "Equipped: %s" % str(category["equipped"]).capitalize().replace("_", " "), "owned" if owned_count >= available_count else "locked", "%d / %d" % [owned_count, available_count])
        col.add_child(_pf_progress(owned_count, available_count, Color("#36e58a")))
    _home_section_title("COLLECTION REWARDS")
    var ready_rewards: int = 0
    var ready_coins: int = 0
    for milestone in COSMETIC_REWARD_MILESTONES:
        var threshold: int = int(milestone["count"])
        var reward: int = int(milestone["coins"])
        var claimed: bool = bool(cosmetic_rewards_claimed.get(str(threshold), false))
        var reward_state: String = ProfileRules.reward_state(total_owned, threshold, claimed)
        var row_state: String = "owned" if reward_state == "claimed" else ("equipped" if reward_state == "ready" else "locked")
        var col: VBoxContainer = _pf_row("✦" if reward_state != "claimed" else "★", FantasyTheme.GOLD, "%d cosmetics" % threshold, "%d / %d unlocked  •  %d coin reward" % [mini(total_owned, threshold), threshold, reward], row_state, reward_state.to_upper(), "Reward_%d" % threshold)
        if reward_state == "locked":
            col.add_child(_pf_progress(total_owned, threshold, Color("#fbbf24")))
        if reward_state == "ready":
            ready_rewards += 1
            ready_coins += reward
    if ready_rewards > 0:
        var claim_button: Button = _button("CLAIM ALL %d REWARDS (+%d COINS)" % [ready_rewards, ready_coins], func(): pass, Color("#36e58a"), 58)
        claim_button.pressed.connect(func(): _claim_all_cosmetic_rewards(claim_button))
        content.add_child(claim_button)
    if cosmetic_reward_notice != "":
        _fantasy_reward_card("LATEST COLLECTION REWARD", cosmetic_reward_notice, "ready")
    _fantasy_reward_card("KEEP COLLECTING", "Some looks cost coins, some are earned by playing, and premium looks are sold for real money. You can get every reward above without paying.")


func _profile_milestones_page() -> void:
    var collected_count: int = _discovered_game_count()
    var claimed_count: int = 0
    for collection_milestone in COLLECTION_MILESTONES:
        if bool(collection_milestones_claimed.get(str(collection_milestone["count"]), false)):
            claimed_count += 1
    _heading("Player Milestones", "Ranks, rewards and goals across MiniVerse.")
    _fantasy_reward_card("GAME COLLECTION", "%d / %d games discovered\n%d / %d milestone rewards claimed" % [collected_count, GAMES.size(), claimed_count, COLLECTION_MILESTONES.size()])
    _home_section_title("PLAYER RANKS")
    var current_rank: int = ProfileRules.rank_index(level, PLAYER_RANK_LEVELS)
    for i in range(PLAYER_RANK_LEVELS.size()):
        var required_level: int = int(PLAYER_RANK_LEVELS[i])
        var state: String = "equipped" if i == current_rank else ("owned" if level >= required_level else "locked")
        var chip: String = "CURRENT" if state == "equipped" else ("REACHED" if state == "owned" else "LEVEL %d" % required_level)
        _pf_row(str(i + 1), FantasyTheme.GOLD if state != "locked" else MUTED, str(PLAYER_RANK_NAMES[i]), "Reach player level %d." % required_level, state, chip, "Rank_%d" % i)
    _home_section_title("EXCLUSIVE THEMES")
    for cosmetic in SHOP_THEMES:
        var unlock_level: int = int(cosmetic.get("level_required", 0))
        if unlock_level > 0:
            var is_unlocked: bool = owned_themes.has(str(cosmetic["id"]))
            _pf_row("✹", FantasyTheme.GOLD if is_unlocked else MUTED, str(cosmetic["name"]), "Level %d milestone. %s" % [unlock_level, "Available in Shop > Themes." if is_unlocked else "Keep leveling to earn this theme."], "owned" if is_unlocked else "locked", "UNLOCKED" if is_unlocked else "LEVEL %d" % unlock_level)
        elif Economy.unlock_type(cosmetic) == "earned":
            var has_theme: bool = owned_themes.has(str(cosmetic["id"]))
            _pf_row("✹", FantasyTheme.GOLD if has_theme else MUTED, str(cosmetic["name"]), "Available in Shop > Themes." if has_theme else _item_lock_text(cosmetic).capitalize(), "owned" if has_theme else "locked", "UNLOCKED" if has_theme else "LOCKED")
    _home_section_title("TITLES TO EARN")
    for title_item in PROFILE_TITLES:
        if title_item.has("stat"):
            _profile_milestone(str(title_item["name"]), str(title_item["requirement"]), _title_unlocked(str(title_item["id"])))


# Phase 45: Avatar Frames page - a big preview of your avatar in the equipped frame, then a 2-column grid of frame cards.
func _profile_frames_page() -> void:
    _heading("Avatar Frames", "Every frame looks different, and premium frames move. Frames never affect gameplay.")
    var equipped_name: String = "Classic"
    for frame in AVATAR_FRAMES:
        if str(frame["id"]) == equipped_avatar_frame:
            equipped_name = str(frame["name"])
    var ids: Array = []
    for frame in AVATAR_FRAMES:
        ids.append(str(frame["id"]))
    var preview := PanelContainer.new()
    preview.name = "FramePreview"
    preview.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(preview)
    var preview_row := HBoxContainer.new()
    preview_row.add_theme_constant_override("separation", 16)
    preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
    preview.add_child(preview_row)
    preview_row.add_child(_framed_avatar(equipped_avatar, 96))
    var preview_text := VBoxContainer.new()
    preview_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    preview_row.add_child(preview_text)
    var now_label := Label.new()
    now_label.text = "WEARING"
    now_label.add_theme_font_size_override("font_size", TextSize.px(14))
    now_label.add_theme_color_override("font_color", MUTED)
    preview_text.add_child(now_label)
    var name_label := Label.new()
    name_label.text = equipped_name
    name_label.add_theme_font_size_override("font_size", TextSize.px(24))
    name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    preview_text.add_child(name_label)
    var count_label := Label.new()
    count_label.text = "%d / %d unlocked" % [ProfileRules.owned_count(owned_avatar_frames, ids), AVATAR_FRAMES.size()]
    count_label.add_theme_font_size_override("font_size", TextSize.px(16))
    preview_text.add_child(count_label)
    preview_text.add_child(_earn_reward_row_coins(coins))
    if frame_notice != "":
        _fantasy_reward_card("FRAME UPDATE", frame_notice, "ready")
        frame_notice = ""
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    for frame in AVATAR_FRAMES:
        grid.add_child(_profile_frame_card(frame))


func _earn_reward_row_coins(amount: int) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    var icon := TextureRect.new()
    icon.texture = load("res://assets/ui/coin.png")
    icon.custom_minimum_size = Vector2(24, 24)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    row.add_child(icon)
    var label := Label.new()
    label.text = str(amount)
    label.add_theme_font_size_override("font_size", TextSize.px(18))
    label.add_theme_color_override("font_color", Color("#ffe39c"))
    row.add_child(label)
    return row


func _profile_frame_card(frame: Dictionary) -> PanelContainer:
    var frame_id: String = str(frame["id"])
    var state: String = ProfileRules.cosmetic_state(_item_owned("frame", frame), equipped_avatar_frame == frame_id)
    var unlock: Dictionary = _item_unlock_spec(frame, state)
    var card := PanelContainer.new()
    card.name = "FrameCard_%s" % frame_id
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var style: StyleBoxFlat = _fantasy_game_card_style()
    style.set_content_margin_all(10)
    if state == "equipped":
        style.border_color = FantasyTheme.CYAN
    card.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 6)
    card.add_child(col)
    var holder := CenterContainer.new()
    col.add_child(holder)
    holder.add_child(_frame_sample(frame_id, 144))
    var name_label := Label.new()
    name_label.text = str(frame["name"])
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.add_theme_font_size_override("font_size", TextSize.px(18))
    name_label.add_theme_color_override("font_color", FantasyTheme.CYAN if state == "equipped" else FantasyTheme.GOLD)
    col.add_child(name_label)
    var desc := Label.new()
    desc.text = str(frame["description"])
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.add_theme_font_size_override("font_size", TextSize.px(13))
    desc.add_theme_color_override("font_color", MUTED)
    # Cards in a row are the same height, so this lines their buttons up.
    desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    col.add_child(desc)
    if state == "locked" and Economy.unlock_type(frame) == "coins":
        var price_row := _earn_reward_row_coins(int(frame["price"]))
        price_row.alignment = BoxContainer.ALIGNMENT_CENTER
        col.add_child(price_row)
    elif state == "locked":
        col.add_child(_pf_text(str(unlock["lock_text"]), 14, Color("#ffe39c"), true))
        if int(unlock["goal"]) > 0:
            col.add_child(_pf_progress(int(unlock["current"]), int(unlock["goal"]), Color("#fbbf24")))
    var chosen: String = frame_id
    var button := _button(str(unlock["button"]), func(): _frame_select(chosen), Color(str(frame["color"])) if state != "equipped" else PANEL2, 48)
    button.add_theme_font_size_override("font_size", TextSize.px(15))
    button.disabled = state == "equipped" or bool(unlock["disabled"])
    if state != "equipped":
        col.add_child(_preview_button("frame", frame_id, "profile"))
    col.add_child(button)
    return card


func _frame_select(frame_id: String) -> void:
    _choose_cosmetic("frame", frame_id)


func _effect_purchase(effect_id: String) -> void:
    _choose_cosmetic("effect", effect_id)


# See shop() for place and target. A different category opens at the top unless place says otherwise.
func _open_shop_category(category: String, place: int = -1, target: String = "") -> void:
    if category != shop_category:
        shop_filter = "ALL"
        shop_message = ""
        place = maxi(place, 0)
    shop_category = category
    shop(place, target)


func _open_profile_section(section: String) -> void:
    profile_section = section
    if section != "showcase":
        showcase_pages = 1
    player_profile()


# Phase 17: shared decorative header for Shop, Profile and Settings.
# Pure presentation: no gameplay, purchases, settings or save changes.
func _fantasy_section_ribbon(caption: String) -> void:
    var panel := PanelContainer.new()
    var frame: StyleBoxFlat = FantasyTheme.hud_style()
    frame.bg_color = Color("#30215d")
    frame.border_color = FantasyTheme.GOLD
    frame.set_border_width_all(2)
    frame.set_corner_radius_all(16)
    panel.add_theme_stylebox_override("panel", frame)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(panel)
    var line := HBoxContainer.new()
    line.alignment = BoxContainer.ALIGNMENT_CENTER
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(line)
    var star_left := Label.new()
    star_left.text = "✦"
    star_left.add_theme_color_override("font_color", FantasyTheme.CYAN)
    line.add_child(star_left)
    var label := Label.new()
    label.text = "  " + caption + "  "
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    label.add_theme_font_size_override("font_size", TextSize.px(18))
    line.add_child(label)
    var star_right := Label.new()
    star_right.text = "✦"
    star_right.add_theme_color_override("font_color", FantasyTheme.CYAN)
    line.add_child(star_right)


# ---------------------------------------------------------------------------------------------
# Phase 41: the Treasure Market. Banner, wallet, four illustrated category tiles, then per category
# tabs + an ALL/OWNED/AVAILABLE filter + a 2-column grid of item cards. Rules: scripts/shop_rules.gd.
# ---------------------------------------------------------------------------------------------
func _shop_items(category: String) -> Array:
    match category:
        "themes":
            return SHOP_THEMES
        "avatars":
            return SHOP_AVATARS
        "frames":
            return AVATAR_FRAMES
        "name_styles":
            return NAME_STYLES
        "banners":
            return PROFILE_BANNERS
        "decorations":
            return BANNER_DECORATIONS
        "effects":
            return SHOP_EFFECTS
        "backgrounds":
            return MENU_BACKGROUNDS
    return []


func _shop_owned(category: String) -> Dictionary:
    match category:
        "themes":
            return owned_themes
        "avatars":
            return owned_avatars
        "frames":
            return owned_avatar_frames
        "name_styles", "banners", "decorations", "backgrounds":
            # The free ones aren't saved as owned.
            var owned := {}
            for item in _shop_items(category):
                if _item_owned(category.trim_suffix("s"), item):
                    owned[str(item["id"])] = true
            return owned
        "effects":
            return owned_effects
    return {}


func _shop_equipped_id(category: String) -> String:
    match category:
        "themes":
            return equipped_theme
        "avatars":
            return equipped_avatar
        "frames":
            return equipped_avatar_frame
        "name_styles":
            return equipped_name_style
        "banners":
            return equipped_banner
        "decorations":
            return equipped_banner_decoration
        "effects":
            return equipped_effect
        "backgrounds":
            return equipped_background
    return ""


func _shop_buy(category: String, id: String) -> void:
    match category:
        "themes":
            _shop_purchase(id)
        "avatars":
            _avatar_purchase(id)
        "frames":
            _frame_select(id)
        "name_styles":
            _choose_name_style(id)
        "banners":
            _equip_banner(id)
        "decorations":
            _choose_banner_decoration(id)
        "effects":
            _effect_purchase(id)
        "backgrounds":
            _equip_background(id)


# A menu background in a small box: its color over a dark base, then its scenery. The theme's scene is left out, so
# the background is easy to see.
func _background_sample(background_id: String, tall: float = 200.0) -> Control:
    var box := Control.new()
    box.custom_minimum_size = Vector2(0, tall)
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.clip_contents = true
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for color in [Color("#120d33"), _background_tint(background_id) if background_id != "midnight" else Color(0, 0, 0, 0)]:
        var tint := ColorRect.new()
        tint.color = color
        tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(tint)
    var backdrop: Control = BackdropArt.make(background_id, not reduce_motion)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.add_child(backdrop)
    return box


# An effect playing again and again in a dark box. With Reduce Motion on, it shows one moment.
func _effect_sample(effect_id: String, tall: float = 190.0) -> Control:
    var box := Panel.new()
    var style := _style(Color("#120b2e"), 12)
    box.add_theme_stylebox_override("panel", style)
    box.custom_minimum_size = Vector2(0, tall)
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var effect: Control = EffectArt.make(effect_id, true, not reduce_motion)
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.add_child(effect)
    return box


# A small picture of a theme: its scene, with one of its cards and buttons.
func _theme_thumb(id: String) -> Control:
    var look: Dictionary = ThemeLooks.find(id)
    var scene: Control = ThemeScene.make(id, not reduce_motion)
    scene.name = "ThemeThumb_" + id
    var classic: bool = id == "classic"
    var radius: int = int(look["radius"])
    var card := Panel.new()
    var card_style := _style(Color(str(look["panel"])), mini(radius, 12))
    card_style.set_border_width_all(2)
    card_style.border_color = Color(str(look["trim"]))
    card.add_theme_stylebox_override("panel", card_style)
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    card.offset_left = 8
    card.offset_right = -8
    card.offset_top = -32
    card.offset_bottom = -6
    scene.add_child(card)
    var button := Panel.new()
    button.add_theme_stylebox_override("panel", _style(Color("#a78bfa") if classic else Color(str(Economy.find_item("theme", id)["color"])), mini(radius, 7)))
    button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.set_anchors_preset(Control.PRESET_FULL_RECT)
    button.anchor_left = 0.58
    button.offset_top = 6
    button.offset_right = -8
    button.offset_bottom = -6
    card.add_child(button)
    return scene


# A full-size preview. The whole page uses the theme, whether or not the player owns it. Nothing is saved.
# "from" is the shop page to go back to, and "scroll" is how far down it was.
func theme_preview_page(id: String, from: String = "themes", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("theme", id)
    if item.is_empty():
        return
    current_tab = "shop"
    next_preview = id
    _shell()
    shop_place = scroll
    _home_section_title("THEME PREVIEW")
    _home_hero()
    _card(str(item["name"]), str(item["description"]))
    _preview_action("themes", item)
    _preview_back(from, scroll)
    var sample: PanelContainer = _fantasy_reward_card("SAMPLE REWARD", "Cards, buttons, dividers and the menu bar all change to match.", "ready")
    sample.get_child(0).add_child(_pf_progress(7, 10, _theme_color()))
    var samples := HBoxContainer.new()
    samples.add_theme_constant_override("separation", 8)
    content.add_child(samples)
    for pair in [["▶ PLAY", FantasyTheme.BLUE], ["SELECTED", _theme_color()], ["BUTTON", PANEL2]]:
        # These only show the colors, so they can't be tapped.
        var example := _button(str(pair[0]), func(): pass, pair[1])
        example.mouse_filter = Control.MOUSE_FILTER_IGNORE
        example.focus_mode = Control.FOCUS_NONE
        samples.add_child(example)


# A big picture of an avatar in the player's own frame, with its moods. Nothing is saved.
func avatar_preview_page(id: String, from: String = "avatars", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("avatar", id)
    if item.is_empty():
        return
    # 74.2: opened from Profile too, so it goes back to the page it came from.
    _open_preview(from, scroll)
    _home_section_title("AVATAR PREVIEW")
    var stage := CenterContainer.new()
    content.add_child(stage)
    var big := _framed_avatar(id, 270)
    big.name = "PreviewAvatarBig"
    stage.add_child(big)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("avatars", item)
    _preview_back(from, scroll)
    _home_section_title("HOW IT REACTS")
    var moods := HBoxContainer.new()
    moods.alignment = BoxContainer.ALIGNMENT_CENTER
    moods.add_theme_constant_override("separation", 30)
    content.add_child(moods)
    for pair in [["happy", "You win"], ["sad", "Try again"]]:
        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation", 4)
        moods.add_child(column)
        var shown := _framed_avatar(id, 130, "", pair[0])
        shown.name = "PreviewMood_" + pair[0]
        shown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        column.add_child(shown)
        column.add_child(_pf_text(pair[1], 22, Color("#e4eaff"), true))


# Starts a preview page that can be opened from the Shop, Profile or Settings, and remembers how far down that page was.
func _open_preview(from: String, scroll: int) -> void:
    if from != "settings":
        current_tab = "profile" if from == "profile" else "shop"
    _shell()
    if from == "settings":
        settings_place = scroll
    elif from == "profile":
        profile_place = scroll
    else:
        shop_place = scroll


# The player's own name on a big nameplate, and beside their avatar. Nothing is saved. "from" is a shop page, or "profile".
func name_preview_page(id: String, from: String = "name_styles", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("name_style", id)
    if item.is_empty():
        return
    _open_preview(from, scroll)
    _home_section_title("NAME STYLE PREVIEW")
    var big := _nameplate(130, id, true)
    big.name = "PreviewNameBig"
    content.add_child(big)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("name_styles", item)
    _preview_back(from, scroll)
    _home_section_title("WITH YOUR AVATAR")
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _lobby_card_style(FantasyTheme.GOLD))
    content.add_child(panel)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    panel.add_child(row)
    row.add_child(_framed_avatar(equipped_avatar, 112))
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(words)
    words.add_child(_nameplate(64, id))
    words.add_child(_pf_text("%s  •  LEVEL %d" % [_player_rank_name(level).to_upper(), level], 22, Color("#ffe29e")))


# A banner with the player's avatar and nameplate on it, then the whole picture. Nothing is saved. "from" is a shop page,
# or "profile".
func banner_preview_page(id: String, from: String = "banners", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("banner", id)
    if item.is_empty():
        return
    _open_preview(from, scroll)
    _home_section_title("BANNER PREVIEW")
    var big := _player_banner(id, 124)
    big.name = "PreviewBannerBig"
    content.add_child(big)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("banners", item)
    _preview_back(from, scroll)
    _home_section_title("THE WHOLE PICTURE")
    content.add_child(_banner_sample(id, 206))


# A decoration on the player's own banner, then on two others. Nothing is saved. "from" is a shop page, or "profile".
func decoration_preview_page(id: String, from: String = "decorations", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("decoration", id)
    if item.is_empty():
        return
    _open_preview(from, scroll)
    _home_section_title("DECORATION PREVIEW")
    var big := _player_banner("", 124, "calm", id)
    big.name = "PreviewDecorBig"
    content.add_child(big)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("decorations", item)
    _preview_back(from, scroll)
    _home_section_title("ON OTHER BANNERS")
    for banner_id in ["balloons", "starlight", "aurora"].filter(func(other): return other != equipped_banner).slice(0, 2):
        content.add_child(_decoration_sample(id, banner_id, 206))


# The whole page uses the background, as if it were equipped. Nothing is saved. "from" is a shop page, or "settings".
func background_preview_page(id: String, from: String = "backgrounds", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("background", id)
    if item.is_empty():
        return
    next_background_preview = id
    _open_preview(from, scroll)
    _home_section_title("BACKGROUND PREVIEW")
    var tip := _pf_text("This whole page shows it, behind the menus.", 22, Color("#e4eaff"), true)
    tip.name = "PreviewBackgroundNote"
    content.add_child(tip)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("backgrounds", item)
    _preview_back(from, scroll)
    _home_section_title("HOW YOUR MENUS LOOK")
    _fantasy_reward_card("SAMPLE REWARD", "Cards and buttons stay easy to read over every background.", "ready")
    content.add_child(_player_banner())


# An effect playing over a sample win, with the player's avatar. Nothing is saved. "from" is a shop page.
func effect_preview_page(id: String, from: String = "effects", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("effect", id)
    if item.is_empty():
        return
    _open_preview(from, scroll)
    _home_section_title("EFFECT PREVIEW")
    var stage := Panel.new()
    stage.name = "PreviewEffectBig"
    stage.add_theme_stylebox_override("panel", _lobby_card_style(FantasyTheme.GOLD))
    stage.custom_minimum_size = Vector2(0, 470)
    stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(stage)
    var middle := VBoxContainer.new()
    middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    middle.alignment = BoxContainer.ALIGNMENT_CENTER
    middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stage.add_child(middle)
    var cheer := _framed_avatar(equipped_avatar, 150, "", "happy")
    cheer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    middle.add_child(cheer)
    middle.add_child(_pf_text("✦  VICTORY!  ✦", 30, Color("#ffe69b"), true))
    var effect: Control = EffectArt.make(id, true, not reduce_motion)
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    effect.clip_contents = true
    stage.add_child(effect)
    _card(str(item["name"]), str(item["description"]) + " It plays after every win.")
    _preview_action("effects", item)
    _preview_back(from, scroll)


# A big picture of a frame around the player's own avatar. Nothing is saved. "from" is a shop page, or "profile".
func frame_preview_page(id: String, from: String = "frames", scroll: int = 0) -> void:
    var item: Dictionary = Economy.find_item("frame", id)
    if item.is_empty():
        return
    _open_preview(from, scroll)
    _home_section_title("FRAME PREVIEW")
    var stage := CenterContainer.new()
    content.add_child(stage)
    var big := _framed_avatar(equipped_avatar, 240, id)
    big.name = "PreviewFrameBig"
    stage.add_child(big)
    _card(str(item["name"]), str(item["description"]))
    _preview_action("frames", item)
    _preview_back(from, scroll)
    _home_section_title("AROUND OTHER AVATARS")
    var others := HBoxContainer.new()
    others.alignment = BoxContainer.ALIGNMENT_CENTER
    others.add_theme_constant_override("separation", 16)
    content.add_child(others)
    for avatar_id in ["star", "fox", "cat", "frog"].filter(func(other): return other != equipped_avatar).slice(0, 3):
        others.add_child(_framed_avatar(avatar_id, 130, id))


# The Buy or Equip button on a preview page, with what it costs or how to earn it.
func _preview_action(category: String, item: Dictionary) -> void:
    var id: String = str(item["id"])
    var state: String = ShopRules.item_state(item, _shop_owned(category).has(id), _shop_equipped_id(category) == id, coins, level)
    var special: bool = state == "premium" or (state == "locked" and int(item.get("level_required", 0)) == 0)
    if state != "owned" and state != "equipped":
        _store_note(_item_lock_text(item) if Economy.unlock_type(item) != "coins" else "%d coins. You have %d." % [int(item["price"]), coins])
    var action := _button(_item_button_text(item, "locked") if special else ShopRules.button_text(item, state), func(): _shop_buy(category, id), _theme_color(), 72)
    action.name = "PreviewAction"
    action.disabled = state == "equipped" or state == "locked"
    content.add_child(action)


func _preview_back(from: String, scroll: int) -> void:
    var back := _menu_button("BACK", func():
        if from == "settings":
            _reopen_page(func(): _settings_page("backgrounds"), "", scroll)
        elif from == "profile":
            _reopen_page(player_profile, "", scroll)
        else:
            _open_shop_category(from, scroll)
    , PANEL2, "back", 72)
    back.name = "PreviewBack"
    # From the Shop, it stays at the top of the screen (73.2). From Profile and Settings, it stays in the page.
    if from == "settings" or from == "profile":
        content.add_child(back)
    else:
        _pin_back(back)


# Goes to a place on the page that just opened, or to the item called "target" if there is one. The page only gets
# its full height after a few frames, so it stays hidden until then. Otherwise its top would flash first.
func _scroll_back(place: int, target: String = "") -> void:
    if place <= 0 and target == "":
        return
    var page: int = page_serial
    var scroll: ScrollContainer = lobby_scroll
    scroll.modulate.a = 0.0
    var last_height := -1.0
    for i in range(10):
        await get_tree().process_frame
        if page != page_serial or not is_instance_valid(scroll):
            return
        var item: Control = content.find_child(target, true, false) if target != "" else null
        if item != null:
            place = int(item.global_position.y - content.global_position.y)
        scroll.scroll_vertical = place
        var height: float = content.size.y
        var furthest: int = maxi(int(height - scroll.size.y), 0)
        if i >= 2 and height == last_height and scroll.scroll_vertical >= mini(place, furthest):
            break
        last_height = height
    scroll.modulate.a = 1.0


# kind: "theme", "avatar", "frame", "name_style", "banner", "decoration", "effect" or "background"
func _preview_button(kind: String, id: String, from: String) -> Button:
    var button := _button("PREVIEW", func():
        match kind:
            "avatar": avatar_preview_page(id, from, lobby_scroll.scroll_vertical)
            "frame": frame_preview_page(id, from, lobby_scroll.scroll_vertical)
            "name_style": name_preview_page(id, from, lobby_scroll.scroll_vertical)
            "banner": banner_preview_page(id, from, lobby_scroll.scroll_vertical)
            "decoration": decoration_preview_page(id, from, lobby_scroll.scroll_vertical)
            "effect": effect_preview_page(id, from, lobby_scroll.scroll_vertical)
            "background": background_preview_page(id, from, lobby_scroll.scroll_vertical)
            _: theme_preview_page(id, from, lobby_scroll.scroll_vertical)
    , Color("#344a76"), 62)
    button.name = {"avatar": "PreviewAvatar_", "frame": "PreviewFrame_", "name_style": "PreviewName_", "banner": "PreviewBanner_", "decoration": "PreviewDecor_", "effect": "PreviewEffect_", "background": "PreviewBackground_"}.get(kind, "Preview_") + id
    return button


# place: how far down to open the page. -1 stays in the same place. target: the name of an item to open it at.
func shop(place: int = -1, target: String = "") -> void:
    current_tab = "shop"
    _shell()
    if place >= 0:
        shop_place = place
    _toast(shop_message)
    shop_message = ""
    _shop_page()
    var page: int = page_serial
    await _scroll_back(shop_place, target)
    if page == page_serial:
        shop_place_ready = true


func _shop_page() -> void:
    var banner := TextureRect.new()
    banner.texture = SHOP_BANNER
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner.custom_minimum_size = Vector2(0, maxf(90.0, (get_viewport_rect().size.x - 48.0) * 260.0 / 960.0))
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(banner)
    _shop_wallet()
    if STORE_PAGES.has(shop_category):
        _store_page()
        return
    if not ShopRules.CATEGORIES.has(shop_category):
        _shop_landing()
        return
    _shop_category_page()


func _shop_wallet() -> void:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(panel)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    panel.add_child(row)
    var coin_icon := TextureRect.new()
    coin_icon.texture = preload("res://assets/ui/coin.png")
    coin_icon.custom_minimum_size = Vector2(38, 38)
    coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(coin_icon)
    var coin_label := Label.new()
    coin_label.text = "%d COINS" % coins
    coin_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    coin_label.add_theme_font_size_override("font_size", TextSize.px(24))
    coin_label.add_theme_color_override("font_color", Color("#ffe39c"))
    row.add_child(coin_label)
    var owned_total: int = 0
    var item_total: int = 0
    for category in ShopRules.CATEGORIES:
        owned_total += ShopRules.owned_count(_shop_items(category), _shop_owned(category))
        item_total += _shop_items(category).size()
    var owned_label := Label.new()
    owned_label.text = "OWNED %d / %d" % [owned_total, item_total]
    owned_label.add_theme_font_size_override("font_size", TextSize.px(17))
    owned_label.add_theme_color_override("font_color", Color("#a8e6d0"))
    row.add_child(owned_label)


func _shop_landing() -> void:
    _home_section_title("CHOOSE A CATEGORY")
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    var tiles: Array = [
        ["themes", "THEMES"], ["avatars", "AVATARS"], ["effects", "EFFECTS"], ["frames", "FRAMES"],
        ["name_styles", "NAMES"], ["banners", "BANNERS"],
    ]
    for entry in tiles:
        var key: String = str(entry[0])
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 3)
        grid.add_child(column)
        var tile := TextureButton.new()
        tile.texture_normal = load("res://assets/lobby/%s%s.png" % ["prof_" if key in ["name_styles", "banners"] else "shop_cat_", key])
        tile.texture_hover = tile.texture_normal
        tile.texture_pressed = tile.texture_normal
        tile.ignore_texture_size = true
        tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        var tile_width: float = (get_viewport_rect().size.x - 48.0 - 20.0) / 3.0
        tile.custom_minimum_size = Vector2(0, maxf(110.0, tile_width * 300.0 / 360.0))
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.mouse_filter = Control.MOUSE_FILTER_PASS
        tile.pressed.connect(func():
            _play_sound(SFX_TAP)
            _open_shop_category(key)
        )
        column.add_child(tile)
        var caption := Label.new()
        caption.text = "%d / %d OWNED" % [ShopRules.owned_count(_shop_items(key), _shop_owned(key)), _shop_items(key).size()]
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.add_theme_font_size_override("font_size", TextSize.px(15))
        caption.add_theme_color_override("font_color", MUTED)
        column.add_child(caption)
    # Buttons instead of tiles, so the page stays short. The Store tiles follow (74.0).
    var more := HBoxContainer.new()
    more.add_theme_constant_override("separation", 10)
    content.add_child(more)
    var decor := _button("BANNER DECOR\n%d / %d OWNED" % [_shop_owned("decorations").size(), BANNER_DECORATIONS.size()], func(): _open_shop_category("decorations"), Color("#7a3f9c"), 76)
    decor.name = "ShopDecorations"
    more.add_child(decor)
    var backgrounds := _button("BACKGROUNDS\n%d / %d OWNED" % [_shop_owned("backgrounds").size(), MENU_BACKGROUNDS.size()], func(): _open_shop_category("backgrounds"), Color("#2f5f9c"), 76)
    backgrounds.name = "ShopBackgrounds"
    more.add_child(backgrounds)
    _store_tiles()
    var note := Label.new()
    note.text = "Badges, titles and more are in Profile > Customize.\nCosmetics never affect gameplay."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size", TextSize.px(16))
    note.add_theme_color_override("font_color", MUTED)
    content.add_child(note)


# ---- Phase 59: Coin Store (mock providers: no real money, no real ads) ----

# 74.0: the Store is four pages, each with a tile on the Shop's front page. "store" is the Premium Looks page.
const STORE_PAGES := {"store_games": "GAME PACKS", "store": "PREMIUM", "store_coins": "COINS", "store_pass": "AD SKIPS"}
const STORE_TILES := {"store_games": "games", "store": "looks", "store_coins": "coins", "store_pass": "pass"}


func _store_tiles() -> void:
    _home_section_title("STORE")
    var grid := GridContainer.new()
    grid.name = "StoreTiles"
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    var now: int = int(Time.get_unix_time_from_system())
    var today: String = Time.get_date_string_from_system()
    for key in STORE_PAGES:
        var page: String = str(key)
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 3)
        grid.add_child(column)
        var tile := TextureButton.new()
        tile.name = "StoreTile_" + page
        tile.texture_normal = load("res://assets/lobby/shop_cat_store_%s.png" % STORE_TILES[page])
        tile.texture_hover = tile.texture_normal
        tile.texture_pressed = tile.texture_normal
        tile.ignore_texture_size = true
        tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        var tile_width: float = (get_viewport_rect().size.x - 48.0 - 10.0) / 2.0
        tile.custom_minimum_size = Vector2(0, maxf(140.0, tile_width * 300.0 / 360.0))
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.mouse_filter = Control.MOUSE_FILTER_PASS
        tile.pressed.connect(func():
            _play_sound(SFX_TAP)
            _open_shop_category(page)
        )
        column.add_child(tile)
        var caption := Label.new()
        match page:
            "store_games":
                caption.text = "%d / %d GAMES OWNED" % [_owned_game_count(), GAMES.size()]
            "store":
                var looks: Array = _premium_looks()
                caption.text = "%d / %d OWNED" % [looks.filter(func(product): return _product_owned(product)).size(), looks.size()]
            "store_coins":
                caption.text = "PACKS AND FREE COINS"
            _:
                caption.text = "ACTIVE: %d SKIPS LEFT TODAY" % MonetizationRules.skips_left(ad_state, purchase_ledger, today, now) if _pass_active() else "%s A MONTH" % str(MonetizationRules.find(Economy.AD_SKIP_PASS)["mock_price"])
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.add_theme_font_size_override("font_size", TextSize.px(15))
        caption.add_theme_color_override("font_color", MUTED)
        column.add_child(caption)


# The products that sell looks for real money, Supporter Pack included.
func _premium_looks() -> Array:
    return MonetizationRules.PRODUCTS.filter(func(product): return int(product["coins"]) == 0 and str(product["kind"]) == "non_consumable" and not product.get("unlocks", []).is_empty() and str(product["unlocks"][0]["kind"]) != "game")


func _pass_active() -> bool:
    return MonetizationRules.subscription_active(purchase_ledger, Economy.AD_SKIP_PASS, int(Time.get_unix_time_from_system()))


func _skips_left() -> int:
    return MonetizationRules.skips_left(ad_state, purchase_ledger, Time.get_date_string_from_system(), int(Time.get_unix_time_from_system()))


func _store_page() -> void:
    # Tabs between the four Store pages, like the Shop's category pages.
    var tabs := GridContainer.new()
    tabs.name = "StoreTabs"
    tabs.columns = 4
    tabs.add_theme_constant_override("h_separation", 6)
    content.add_child(tabs)
    for key in STORE_PAGES:
        var page: String = str(key)
        var tab := _button(str(STORE_PAGES[page]), func(): _open_shop_category(page), _theme_color() if shop_category == page else Color("#344a76"), 50)
        tab.name = "StoreTab_" + page
        tab.custom_minimum_size = Vector2(0, 52)
        tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tab.add_theme_font_size_override("font_size", TextSize.px(14))
        tabs.add_child(tab)
    _card("TEST MODE", billing.store.name() + ". Nothing here costs real money yet.")
    match shop_category:
        "store_games":
            _home_section_title("GAME PACKS")
            _store_note("Each pack unlocks 4 games for good. Any game can also be unlocked on its own for %d coins on its page in Games." % Economy.GAME_PRICE)
            for pack in Economy.game_packs():
                _store_product_card(pack)
        "store_coins":
            _home_section_title("COIN PACKS")
            var still_to_buy: int = _coin_items_cost()
            _store_note("The coin looks you don't own cost %d coins in total. You have %d." % [still_to_buy, coins] if still_to_buy > 0 else "You own every look that is sold for coins.")
            for product in MonetizationRules.PRODUCTS:
                if str(product["kind"]) == "consumable":
                    _store_product_card(product)
            _home_section_title("FREE COINS")
            var left: int = MonetizationRules.ads_left(ad_state, Time.get_date_string_from_system())
            var ad_button := _button("WATCH AN AD: +%d COINS" % MonetizationRules.FREE_COINS_AD, func(): _store_watch_ad(), Color("#344a9b"), 54)
            ad_button.name = "FreeCoinsAd"
            content.add_child(ad_button)
            if _skips_left() > 0:
                var skip := _button("SKIP THE AD: +%d COINS  (%d SKIPS LEFT)" % [MonetizationRules.FREE_COINS_AD, _skips_left()], func(): _store_skip_ad(), Color("#2f7d4f"), 54)
                skip.name = "FreeCoinsSkip"
                content.add_child(skip)
            _store_note("Optional. %d bonus ads left today. %s" % [left, billing.ads.name()])
            if not _pass_active():
                _store_note("With the Ad Skip Pass, you get these coins without watching. See AD SKIPS.")
        "store_pass":
            _home_section_title("AD SKIP PASS")
            var status: String = "Not active. Every ad in MiniVerse is optional: watch one for free coins, or for bonus coins after a round."
            if _pass_active():
                var ends: int = MonetizationRules.subscription_ends(purchase_ledger, Economy.AD_SKIP_PASS)
                status = "ACTIVE. %d of %d skips left today.\nRenews on %s." % [_skips_left(), Economy.AD_SKIPS_PER_DAY, Time.get_date_string_from_unix_time(ends)]
            _card("YOUR PASS", status)
            _store_product_card(MonetizationRules.find(Economy.AD_SKIP_PASS))
            _store_note("Where an ad would give you coins, SKIP THE AD gives them straight away. You get %d skips a day, and unused skips don't carry over. A skip counts as one of the day's %d bonus ads." % [Economy.AD_SKIPS_PER_DAY, MonetizationRules.AD_DAILY_CAP])
            _store_note("Cancel any time in your app store account settings.")
        _:
            var looks: Array = _premium_looks()
            for group in [["theme", "PREMIUM THEMES", "Every premium theme has a moving scene. "], ["avatar", "PREMIUM AVATARS", "Every premium avatar moves. "], ["frame", "PREMIUM FRAMES", "Every premium frame moves. "], ["name_style", "PREMIUM NAME STYLES", "Every premium name style moves. Golden is in the Supporter Pack. "], ["banner", "PREMIUM BANNERS", "Every premium banner moves. The Supporter banner is in the Supporter Pack. "], ["decoration", "PREMIUM DECORATIONS", "Every premium banner decoration moves, and they fit every banner. "], ["effect", "PREMIUM VICTORY EFFECTS", "The biggest shows, after every win. "], ["background", "PREMIUM BACKGROUNDS", "Every premium menu background moves. "], ["", "MORE PREMIUM LOOKS", ""]]:
                var members: Array = looks.filter(func(product):
                    var kind: String = str(product["unlocks"][0]["kind"])
                    return str(product["id"]) != "supporter" and (kind == group[0] or (group[0] == "" and not kind in ["theme", "avatar", "frame", "name_style", "banner", "decoration", "effect", "background"])))
                if members.is_empty():
                    continue
                _home_section_title(group[1])
                _store_note(group[2] + "These are one-time purchases for real money. Coins can't buy them.")
                for product in members:
                    _store_product_card(product)
            _home_section_title("SUPPORTER PACK")
            _store_product_card(MonetizationRules.find("supporter"))
    var restore := _button("RESTORE PURCHASES", func(): _restore_purchases(), Color("#344a76"), 52)
    restore.name = "RestorePurchases"
    content.add_child(restore)
    _store_note("Purchases never make a game easier or harder.")
    _pin_back(_menu_button("BACK TO SHOP", func(): _open_shop_category("home"), PANEL2, "back"))


func _store_note(text: String) -> void:
    var note := Label.new()
    note.text = text
    note.add_theme_font_size_override("font_size", TextSize.px(15))
    note.add_theme_color_override("font_color", MUTED)
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(note)


# origin: where the purchase starts ("store", or "game" on a game's page).
func _store_product_card(product: Dictionary, origin: String = "store") -> void:
    var id: String = str(product["id"])
    var owned: bool = _product_owned(product)
    var row := PanelContainer.new()
    row.name = "Product_" + id
    row.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(row)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)
    row.add_child(box)
    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    box.add_child(header)
    var games: Array = product.get("unlocks", []).filter(func(look): return str(look["kind"]) == "game")
    if not games.is_empty():
        var tiles := GridContainer.new()
        tiles.columns = 2
        tiles.add_theme_constant_override("h_separation", 8)
        tiles.add_theme_constant_override("v_separation", 8)
        tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
        box.add_child(tiles)
        box.move_child(tiles, 0)
        for look in games:
            var tile := TextureRect.new()
            tile.texture = load("res://assets/lobby/tile_%s.png" % str(look["id"]))
            tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            tile.custom_minimum_size = Vector2(0, 130)
            tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
            if _game_owned(str(look["id"])):
                tile.modulate = Color(1, 1, 1, 0.45)
            tiles.add_child(tile)
    for look in product.get("unlocks", []):
        if str(look["kind"]) == "game":
            continue
        if str(look["kind"]) in ["name_style", "banner", "decoration", "effect", "background"]:
            # These are too wide to go beside the words.
            var sample: Control
            match str(look["kind"]):
                "name_style": sample = _nameplate(90, str(look["id"]), true)
                "banner": sample = _banner_sample(str(look["id"]))
                "effect": sample = _effect_sample(str(look["id"]), 220)
                "background": sample = _background_sample(str(look["id"]), 220)
                _: sample = _decoration_sample(str(look["id"]))
            box.add_child(sample)
            box.move_child(sample, 0)
        elif int(product["coins"]) == 0:
            header.add_child(_store_look_preview(str(look["kind"]), Economy.find_item(str(look["kind"]), str(look["id"]))))
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    header.add_child(words)
    var title := Label.new()
    title.text = str(product["name"]).to_upper()
    if str(product["kind"]) == "consumable":
        title.text += ": %d COINS" % int(product["coins"])
    title.add_theme_font_size_override("font_size", TextSize.px(21))
    title.add_theme_color_override("font_color", Color("#ffe39c"))
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.add_child(title)
    var blurb := Label.new()
    blurb.text = str(product["blurb"])
    var have: int = games.filter(func(look): return _game_owned(str(look["id"]))).size()
    if have > 0 and have < games.size():
        blurb.text += " You already own %d of them." % have
    blurb.add_theme_font_size_override("font_size", TextSize.px(16))
    blurb.add_theme_color_override("font_color", MUTED)
    blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.add_child(blurb)
    var price_label: String = "BUY  " + str(billing.store.price_text(product))
    var owned_label: String = "OWNED"
    if str(product["kind"]) == "subscription":
        price_label = "SUBSCRIBE  %s / %s" % [str(billing.store.price_text(product)), str(product.get("period", "MONTH"))]
        owned_label = "ACTIVE"
    var buy := _button(owned_label if owned else price_label, func(): _store_buy(id, origin), Color("#2f7d4f") if not owned else Color("#344a76"), 54)
    buy.name = "Buy_" + id
    buy.disabled = owned
    for look in product.get("unlocks", []):
        if str(look["kind"]) in ["theme", "avatar", "frame", "name_style", "banner", "decoration", "effect", "background"]:
            box.add_child(_preview_button(str(look["kind"]), str(look["id"]), "store"))
    box.add_child(buy)


func _store_look_preview(kind: String, item: Dictionary) -> Control:
    var preview: Control
    if kind == "theme":
        preview = _theme_thumb(str(item["id"]))
    elif kind == "avatar":
        preview = AvatarArt.make(str(item["id"]), 130, not reduce_motion)
    elif kind == "frame":
        preview = _frame_sample(str(item["id"]), 100)
    else:
        var swatch := Panel.new()
        var style := _style(Color(str(item["color"])), 14)
        style.set_border_width_all(2)
        style.border_color = Color(str(item["color"])).lightened(0.4)
        swatch.add_theme_stylebox_override("panel", style)
        preview = swatch
    preview.custom_minimum_size = Vector2(200, 130) if kind == "theme" else (Vector2(130, 130) if kind == "avatar" else (Vector2(132, 132) if kind == "frame" else Vector2(96, 96)))
    preview.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return preview


# What every coin item the player doesn't own yet would cost, so nobody buys more coins than they can use.
func _coin_items_cost() -> int:
    var total: int = 0
    for kind in Economy.CATALOGS:
        for item in Economy.CATALOGS[kind]:
            if Economy.unlock_type(item) == "coins" and not _item_owned(str(kind), item):
                total += int(item["price"])
    return total


# origin: the kind of cosmetic whose page the purchase started from, or "store".
func _store_buy(product_id: String, origin: String = "store") -> void:
    var product: Dictionary = MonetizationRules.find(product_id)
    if product.is_empty() or _product_owned(product):
        _cosmetic_notice(origin, "You already own that.")
        _show_cosmetic_page(origin)
        return
    var page: int = page_serial
    billing.store.purchase(product_id, func(result: Dictionary): _store_finish(product_id, result, origin, page))


# A real store can answer much later, so always save what was bought first. Then show the page again only if the
# player is still there: never close a game or pull them off another page.
func _store_finish(product_id: String, result: Dictionary, origin: String = "store", page: int = -1) -> void:
    var message := ""
    if not bool(result.get("ok", false)):
        match str(result.get("error", "")):
            "cancelled":
                message = "Purchase cancelled. You were not charged."
            "pending":
                message = "Your purchase is pending. It will be added when it is approved."
            _:
                message = "Something went wrong. You were not charged."
    elif MonetizationRules.record(purchase_ledger, product_id, str(result.get("transaction_id", "")), int(Time.get_unix_time_from_system())):
        var product: Dictionary = MonetizationRules.find(product_id)
        coins += int(product["coins"])
        _grant_purchased_looks()
        _save()
        message = "Thank you!"
        if str(product["kind"]) == "subscription":
            message += " Your Ad Skip Pass is active: %d ad skips a day." % Economy.AD_SKIPS_PER_DAY
        if int(product["coins"]) > 0:
            message += " +%d coins added." % int(product["coins"])
        var names: Array = []
        var game_names: Array = []
        for look in product.get("unlocks", []):
            if str(look["kind"]) == "game":
                game_names.append(_game_name(str(look["id"])))
            else:
                names.append(str(Economy.find_item(str(look["kind"]), str(look["id"]))["name"]))
        if not game_names.is_empty():
            message += " Unlocked %s, %s, %s and %s. They're ready to play in Games." % game_names if game_names.size() == 4 else " Unlocked: %s." % ", ".join(game_names)
        if not names.is_empty():
            message += " Unlocked: %s. Equip %s whenever you like." % [" and ".join(names), "it" if names.size() == 1 else "them"]
    else:
        message = "That purchase was already counted."
    _cosmetic_notice(origin, message)
    if page == page_serial:
        _show_cosmetic_page(origin)


func _restore_purchases(origin: String = "shop") -> void:
    var page: int = page_serial
    billing.store.restore(func(result: Dictionary): _restore_finish(result, origin, page))


func _restore_finish(result: Dictionary, origin: String, page: int) -> void:
    var message := ""
    if not bool(result.get("ok", false)):
        message = "Could not reach the store. Please try again later."
    else:
        var now: int = int(Time.get_unix_time_from_system())
        var plan: Array = MonetizationRules.restore_plan(result.get("products", []), purchase_ledger, now)
        var names: Array = []
        for id in plan:
            # A restore brings the item back but never pays its coins a second time. A subscription can be restored again later.
            var tx: String = "restore-" + str(id) if str(MonetizationRules.find(str(id))["kind"]) != "subscription" else "restore-%s-%d" % [id, now]
            if MonetizationRules.record(purchase_ledger, str(id), tx, now):
                names.append(str(MonetizationRules.find(str(id))["name"]))
        if names.is_empty():
            message = "Nothing to restore. Your purchases are up to date."
        else:
            _grant_purchased_looks()
            _save()
            message = "Restored: " + ", ".join(names) + "."
    shop_message = message
    settings_message = message
    if page != page_serial:
        return
    if origin == "settings":
        settings()
    elif current_tab == "shop":
        shop()


# Runs one rewarded ad. done(outcome): "rewarded", "closed", "no_fill", "error", "cap" or "cooldown".
func _run_ad(placement: String, done: Callable) -> void:
    var today: String = Time.get_date_string_from_system()
    var now: int = int(Time.get_unix_time_from_system())
    var status: String = MonetizationRules.check_ad(ad_state, today, now)
    if status != "ok":
        done.call(status)
        return
    billing.ads.show_rewarded(placement, func(result: Dictionary):
        if not bool(result.get("ok", false)):
            done.call("no_fill" if str(result.get("error", "")) == "no_fill" else "error")
        elif not bool(result.get("completed", false)):
            done.call("closed")
        else:
            ad_state = MonetizationRules.record_ad(ad_state, today, now)
            done.call("rewarded")
    )


func _ad_outcome_text(outcome: String) -> String:
    match outcome:
        "cap", "cooldown":
            return MonetizationRules.ad_status_text(outcome)
        "closed":
            return "The ad was closed early, so no bonus this time."
        "no_fill":
            return "No ad is available right now. Try again later."
    return "The ad could not be shown. Try again later."


func _store_watch_ad() -> void:
    _run_ad("free_coins", func(outcome: String):
        if outcome == "rewarded":
            coins += MonetizationRules.FREE_COINS_AD
            _save()
            shop_message = "Thanks for watching! +%d coins added." % MonetizationRules.FREE_COINS_AD
        else:
            shop_message = _ad_outcome_text(outcome)
        if current_tab == "shop":
            shop()
    )


# 74.0: with the Ad Skip Pass, the free coins without watching. A skip counts as one of the day's ads.
func _store_skip_ad() -> void:
    var today: String = Time.get_date_string_from_system()
    match MonetizationRules.check_skip(ad_state, purchase_ledger, today, int(Time.get_unix_time_from_system())):
        "ok":
            ad_state = MonetizationRules.record_skip(ad_state, today)
            coins += MonetizationRules.FREE_COINS_AD
            _save()
            shop_message = "Ad skipped! +%d coins added." % MonetizationRules.FREE_COINS_AD
        "cap":
            shop_message = MonetizationRules.ad_status_text("cap")
        _:
            shop_message = "No ad skips left today."
    if current_tab == "shop":
        shop()


# Optional bonus on the results screen: the same coins again, once per result.
func _result_ad_button(reward: int) -> void:
    var bonus: int = MonetizationRules.bonus_for(reward)
    if bonus <= 0:
        return
    var ad_button := _button("WATCH AN AD: +%d BONUS COINS" % bonus, func(): pass, Color("#344a9b"), 52)
    ad_button.name = "ResultAdButton"
    # A real ad answers later, when the player may have left this screen and the button is gone.
    # Hold it weakly, pay first, and only then update the button if it still exists.
    var button_ref: WeakRef = weakref(ad_button)
    # 74.0: with the Ad Skip Pass, a second button pays the bonus without the ad. Either one uses up the bonus.
    var skip_button: Button = null
    var skip_ref: WeakRef = null
    if _skips_left() > 0:
        skip_button = _button("SKIP THE AD: +%d BONUS COINS  (%d LEFT)" % [bonus, _skips_left()], func(): pass, Color("#2f7d4f"), 52)
        skip_button.name = "ResultSkipButton"
        skip_ref = weakref(skip_button)
        skip_button.pressed.connect(func():
            var today: String = Time.get_date_string_from_system()
            var shown: Button = skip_ref.get_ref() as Button
            var status: String = MonetizationRules.check_skip(ad_state, purchase_ledger, today, int(Time.get_unix_time_from_system()))
            if status == "ok":
                ad_state = MonetizationRules.record_skip(ad_state, today)
                coins += bonus
                _save()
                if is_instance_valid(lobby_wallet_label):
                    lobby_wallet_label.text = "%d" % coins
            if shown != null:
                shown.text = "+%d BONUS COINS ADDED" % bonus if status == "ok" else (MonetizationRules.ad_status_text("cap") if status == "cap" else "No ad skips left today.")
                shown.disabled = true
            var other: Button = button_ref.get_ref() as Button
            if other != null and status == "ok":
                other.disabled = true
                other.visible = false
        )
    ad_button.pressed.connect(func():
        var pressed_button: Button = button_ref.get_ref() as Button
        if pressed_button != null:
            pressed_button.disabled = true
        var skip_shown: Button = skip_ref.get_ref() as Button if skip_ref != null else null
        if skip_shown != null:
            skip_shown.disabled = true
            skip_shown.visible = false
        _run_ad("result_bonus", func(outcome: String):
            if outcome == "rewarded":
                coins += bonus
                _save()
                if is_instance_valid(lobby_wallet_label):
                    lobby_wallet_label.text = "%d" % coins
            var shown_button: Button = button_ref.get_ref() as Button
            if shown_button == null:
                return
            if outcome == "rewarded":
                shown_button.text = "+%d BONUS COINS ADDED" % bonus
            else:
                shown_button.text = _ad_outcome_text(outcome)
                shown_button.disabled = outcome == "cap"
        )
    )
    content.add_child(ad_button)
    if skip_button != null:
        content.add_child(skip_button)


func _shop_category_page() -> void:
    # tabs
    var tabs := GridContainer.new()
    tabs.name = "ShopTabs"
    tabs.columns = 4
    tabs.add_theme_constant_override("h_separation", 6)
    tabs.add_theme_constant_override("v_separation", 6)
    content.add_child(tabs)
    for category in ShopRules.CATEGORIES:
        var key: String = str(category)
        # The tabs stay under the player's finger.
        var tab := _button(ShopRules.label(key), func(): _open_shop_category(key, lobby_scroll.scroll_vertical), _theme_color() if shop_category == key else Color("#344a76"), 50)
        tab.custom_minimum_size = Vector2(0, 52)
        tab.add_theme_font_size_override("font_size", TextSize.px(17))
        tabs.add_child(tab)
    # filters
    var filters := HBoxContainer.new()
    filters.add_theme_constant_override("separation", 6)
    content.add_child(filters)
    for filter_name in ShopRules.FILTERS:
        var chosen: String = str(filter_name)
        var chip := _button(chosen, func():
            shop_filter = chosen
            shop()
        , Color("#fbbf24") if shop_filter == chosen else Color("#344a76"), 44)
        chip.custom_minimum_size = Vector2(0, 46)
        chip.add_theme_font_size_override("font_size", TextSize.px(15))
        filters.add_child(chip)
    var items: Array = ShopRules.filter_items(_shop_items(shop_category), shop_filter, _shop_owned(shop_category))
    if items.is_empty():
        var hint: String = "You own everything here. Nice collection!" if shop_filter == "AVAILABLE" else "Nothing owned in this category yet."
        _card("NOTHING TO SHOW", hint)   # _card() adds itself to the page
    elif shop_category in ["themes", "avatars", "frames", "name_styles", "banners", "decorations", "effects", "backgrounds"]:
        var what: String = ShopRules.label(shop_category)
        var premium_note: String = {"themes": "Every premium theme has a moving scene.", "avatars": "Every avatar reacts when a level ends. Premium avatars also move.", "frames": "Every premium frame moves.", "name_styles": "Every premium nameplate moves. Yours is shown on Home, in Profile and after every game.", "banners": "Every premium banner moves. Yours is shown on Home, in Profile and after every game.", "decorations": "Every premium decoration moves. They go around the edges of any banner. Here they are on yours.", "effects": "Your effect plays over the screen after every win. The premium ones are the biggest shows.", "backgrounds": "Your background is behind every menu, over your theme's scene. Premium ones move."}[shop_category]
        for group in [["money", "PREMIUM " + what, premium_note], ["coins", "COIN " + what, ""], ["earned", what + " TO EARN", ""], ["free", "ORIGINAL", ""]]:
            var members: Array = items.filter(func(item): return Economy.unlock_type(item) == group[0])
            if not members.is_empty():
                _home_section_title(group[1])
                if group[2] != "":
                    _store_note(group[2])
                _shop_grid(members)
    else:
        _shop_grid(items)
    _pin_back(_menu_button("BACK TO SHOP", func(): _open_shop_category("home"), PANEL2, "back"))


func _shop_grid(items: Array) -> void:
    var grid := GridContainer.new()
    # Nameplates are full width, so long names are easy to read. Banners are wide pictures.
    grid.columns = 1 if shop_category in ["name_styles", "banners", "decorations"] else 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    for item in items:
        grid.add_child(_shop_item_card(shop_category, item))


func _shop_item_card(category: String, item: Dictionary) -> PanelContainer:
    var id: String = str(item["id"])
    var owned: bool = _shop_owned(category).has(id)
    var equipped: bool = _shop_equipped_id(category) == id
    var state: String = ShopRules.item_state(item, owned, equipped, coins, level)
    var accent := Color(str(item["color"]))
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var style := _fantasy_game_card_style()
    style.set_content_margin_all(8)
    if equipped:
        style.set_border_width_all(4)
        style.bg_color = style.bg_color.lerp(accent, 0.2)
    card.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 5)
    card.add_child(col)

    var box := PanelContainer.new()
    var box_style := StyleBoxFlat.new()
    box_style.bg_color = FantasyTheme.NAVY.lerp(accent, 0.28)
    box_style.border_color = accent.lightened(0.2)
    box_style.set_border_width_all(2)
    box_style.set_corner_radius_all(12)
    box_style.set_content_margin_all(4)
    box.add_theme_stylebox_override("panel", box_style)
    box.custom_minimum_size = Vector2(0, 118)
    col.add_child(box)
    var picture: Control
    if category == "themes":
        picture = _theme_thumb(id)
        box.custom_minimum_size.y = 170
    elif category == "avatars":
        picture = AvatarArt.make(id, 190, not reduce_motion)
        box.custom_minimum_size.y = 200
    elif category == "frames":
        picture = Control.new()
        var middle := CenterContainer.new()
        middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
        middle.add_child(_frame_sample(id, 144))
        picture.add_child(middle)
        box.custom_minimum_size.y = 206
    elif category == "name_styles":
        picture = _nameplate(90, id, true)
    elif category == "banners":
        picture = _banner_sample(id)
    elif category == "decorations":
        picture = _decoration_sample(id)
    elif category == "backgrounds":
        picture = _background_sample(id, 240)
        box.custom_minimum_size.y = 250
    else:
        picture = EffectArt.make(id, true, not reduce_motion)
        box.custom_minimum_size.y = 220
    picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(picture)
    # A long nameplate needs all the room, and its button already says it's equipped.
    # On a decoration, it would cover the corner.
    if equipped and not category in ["name_styles", "decorations"]:
        var ribbon := Label.new()
        ribbon.text = " EQUIPPED "
        ribbon.position = Vector2(6, 4)
        ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ribbon.add_theme_font_size_override("font_size", TextSize.px(13))
        ribbon.add_theme_color_override("font_color", Color("#161029"))
        var ribbon_style := StyleBoxFlat.new()
        ribbon_style.bg_color = FantasyTheme.GOLD
        ribbon_style.set_corner_radius_all(8)
        ribbon.add_theme_stylebox_override("normal", ribbon_style)
        picture.add_child(ribbon)

    var name_label := Label.new()
    name_label.text = str(item["name"])
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.add_theme_font_size_override("font_size", TextSize.px(19))
    name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    col.add_child(name_label)
    var detail := Label.new()
    detail.text = str(item.get("description", ""))
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_theme_font_size_override("font_size", TextSize.px(14))
    detail.add_theme_color_override("font_color", Color("#e4eaff"))
    detail.visible = detail.text != ""
    col.add_child(detail)

    var price_row := HBoxContainer.new()
    price_row.add_theme_constant_override("separation", 6)
    col.add_child(price_row)
    if state == "buy" or state == "poor":
        var coin_icon := TextureRect.new()
        coin_icon.texture = preload("res://assets/ui/coin.png")
        coin_icon.custom_minimum_size = Vector2(24, 24)
        coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        price_row.add_child(coin_icon)
    var price_label := Label.new()
    var special: bool = state == "premium" or (state == "locked" and int(item.get("level_required", 0)) == 0)
    price_label.text = _item_lock_text(item) if special else ShopRules.price_text(item, state)
    price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    price_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    price_label.add_theme_font_size_override("font_size", TextSize.px(17))
    price_label.add_theme_color_override("font_color", Color("#ff9a9a") if state == "poor" else (Color("#a8e6d0") if state == "owned" or state == "equipped" else Color("#ffe29e")))
    price_row.add_child(price_label)

    var action := _button(_item_button_text(item, "locked") if special else ShopRules.button_text(item, state), func(): _shop_buy(category, id), accent, 56)
    action.add_theme_font_size_override("font_size", TextSize.px(16))
    action.disabled = state == "equipped" or state == "locked"
    # Cards in a row are the same height, so this lines their buttons up.
    price_row.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
    var buttons: BoxContainer = col
    if category in ["name_styles", "banners", "decorations"]:
        # There's room for both buttons on one line.
        buttons = HBoxContainer.new()
        buttons.add_theme_constant_override("separation", 10)
        col.add_child(buttons)
        action.custom_minimum_size.y = 62
    if category in ["themes", "avatars", "frames", "name_styles", "banners", "decorations", "effects", "backgrounds"] and not equipped:
        buttons.add_child(_preview_button(category.trim_suffix("s"), id, category))
    buttons.add_child(action)
    return card


func _fantasy_feature_art(asset_name: String, _caption: String) -> void:
    # Full-width illustrated banners with their captions already in the artwork.
    # Keep aspect ratio and avoid STRETCH_KEEP_ASPECT_COVERED double cropping.
    var picture := TextureRect.new()
    picture.texture = load("res://assets/lobby/%s.png" % asset_name)
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    picture.custom_minimum_size.y = maxf(84.0, (get_viewport_rect().size.x - 40.0) * 0.169)
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(picture)


func _heading(title: String, subtitle := ""):
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 4)
    content.add_child(box)
    var t := Label.new()
    t.text = title
    t.add_theme_font_size_override("font_size", TextSize.px(30))
    t.add_theme_color_override("font_color", FantasyTheme.TITLE)
    t.add_theme_color_override("font_shadow_color", Color("#09062b"))
    t.add_theme_constant_override("shadow_offset_x", 1)
    t.add_theme_constant_override("shadow_offset_y", 2)
    box.add_child(t)
    if subtitle != "":
        var s := Label.new()
        s.text = subtitle
        s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        s.add_theme_font_size_override("font_size", TextSize.px(19))
        s.add_theme_color_override("font_color", MUTED)
        box.add_child(s)

func _card(title: String, body: String) -> PanelContainer:
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", _lobby_card_style(_theme_color()))
    content.add_child(p)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 9)
    p.add_child(v)
    var t := Label.new()
    t.text = title
    t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    t.add_theme_font_size_override("font_size", TextSize.px(22))
    t.add_theme_color_override("font_color", _menu_accent_text(_theme_color()))
    v.add_child(t)
    var d := Label.new()
    d.text = body
    d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    d.add_theme_font_size_override("font_size", TextSize.px(19))
    d.add_theme_color_override("font_color", Color("#e4eaff"))
    v.add_child(d)
    return p


# Phase 16: shared reward/achievement presentation. Read-only visual styling.
func _fantasy_reward_card(title: String, body: String, status: String = "normal") -> PanelContainer:
    var panel: PanelContainer = _card(title, body)
    var style: StyleBoxFlat = FantasyTheme.panel_style()
    if status == "ready":
        style.border_color = FantasyTheme.CYAN
        style.bg_color = Color(FantasyTheme.READY, FantasyTheme.SOLID)
    elif status == "claimed":
        style.border_color = FantasyTheme.DIM
        style.bg_color = Color(FantasyTheme.DONE, FantasyTheme.SOLID)
    panel.add_theme_stylebox_override("panel", style)
    var inner: VBoxContainer = panel.get_child(0) as VBoxContainer
    if inner != null and inner.get_child_count() > 0:
        var title_label: Label = inner.get_child(0) as Label
        if title_label != null:
            title_label.add_theme_color_override("font_color", FantasyTheme.CYAN if status == "ready" else FantasyTheme.GOLD)
    return panel


func _stat_rate(wins: int, played: int) -> String:
    if played <= 0:
        return "0%"
    return "%d%%" % int(round(100.0 * float(wins) / float(played)))


func _profile_favorite() -> String:
    var favorite_id := ""
    var favorite_plays := 0
    for g in GAMES:
        var id: String = str(g["id"])
        var played: int = int(game_play_counts.get(id, 0))
        if played > favorite_plays:
            favorite_plays = played
            favorite_id = id
    return _game_name(favorite_id) if favorite_id != "" else "Not yet discovered"


# Mastery is calculated from existing wins, so old saves retain their progress.
const MASTERY_TARGETS := [0, 3, 10, 25, 50]
const MASTERY_NAMES := ["Newcomer", "Bronze", "Silver", "Gold", "Diamond"]




func _profile_progress(label_text: String, current: int, target: int, accent: Color) -> void:
    var wrapper := VBoxContainer.new()
    wrapper.add_theme_constant_override("separation", 4)
    content.add_child(wrapper)
    var caption := Label.new()
    caption.text = "%s  (%d / %d)" % [label_text, mini(current, target), target]
    caption.add_theme_color_override("font_color", TEXT)
    caption.add_theme_font_size_override("font_size", TextSize.px(18))
    wrapper.add_child(caption)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = float(maxi(target, 1))
    bar.value = float(mini(current, target))
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 14)
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#17213b")
    track.set_corner_radius_all(7)
    bar.add_theme_stylebox_override("background", track)
    var fill := StyleBoxFlat.new()
    fill.bg_color = accent
    fill.set_corner_radius_all(7)
    bar.add_theme_stylebox_override("fill", fill)
    wrapper.add_child(bar)


func _profile_milestone(title_text: String, description: String, achieved: bool) -> void:
    _pf_row("★" if achieved else "◆", Color("#36e58a") if achieved else MUTED, title_text, description, "owned" if achieved else "locked", "DONE" if achieved else "IN PROGRESS")


func _profile_total_stars() -> int:
    var stars := 0
    for game in GAMES:
        stars += int(best_stars.get(str(game["id"]), 0))
    return stars


func _profile_achievement_count() -> int:
    return _earn_achievements_unlocked()


func _profile_master_count() -> int:
    return _goal_stat("gold_games")


func _title_unlocked(title_id: String) -> bool:
    if earned_titles.has(title_id):
        return true
    for item in PROFILE_TITLES:
        if str(item["id"]) == title_id:
            return _goal_met(item)
    return false


func _title_display_name(title_id: String) -> String:
    for item in PROFILE_TITLES:
        if str(item["id"]) == title_id:
            return str(item["name"])
    return "MiniVerse Explorer"


func _equip_profile_title(title_id: String) -> void:
    if not _title_unlocked(title_id):
        return
    equipped_title = title_id
    _save()
    _reopen_page(player_profile, "Now displaying: %s" % _title_display_name(title_id))


# Overall player ranks are derived from the existing level and XP.
# No migration or additional saved data is required.
const PLAYER_RANK_LEVELS := [1, 5, 10, 20, 35, 50]
const PLAYER_RANK_NAMES := ["Rookie", "Explorer", "Challenger", "Champion", "Arcade Master", "Arcade Legend"]

func _player_rank_index(player_level: int) -> int:
    var rank_index: int = 0
    for i in range(PLAYER_RANK_LEVELS.size()):
        if player_level >= int(PLAYER_RANK_LEVELS[i]):
            rank_index = i
    return rank_index


func _player_rank_name(player_level: int) -> String:
    return str(PLAYER_RANK_NAMES[_player_rank_index(player_level)])


func _player_rank_progress() -> String:
    var rank_index: int = _player_rank_index(level)
    if rank_index >= PLAYER_RANK_LEVELS.size() - 1:
        return "Highest rank achieved!"
    var next_level: int = int(PLAYER_RANK_LEVELS[rank_index + 1])
    return "Next: %s at level %d (%d levels away)" % [str(PLAYER_RANK_NAMES[rank_index + 1]), next_level, next_level - level]


func _profile_progress_panel() -> void:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _lobby_card_style(_theme_color()))
    content.add_child(panel)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 10)
    panel.add_child(stack)

    var title_label := Label.new()
    title_label.text = "LEVEL PROGRESSION"
    title_label.add_theme_font_size_override("font_size", TextSize.px(23))
    title_label.add_theme_color_override("font_color", _menu_accent_text(_theme_color()))
    stack.add_child(title_label)

    var current_xp: int = _level_xp_progress()
    var progress_label := Label.new()
    progress_label.text = "LEVEL %d  |  %d / %d XP to level %d" % [level, current_xp, _xp_to_next_level(level), level + 1]
    progress_label.add_theme_font_size_override("font_size", TextSize.px(19))
    progress_label.add_theme_color_override("font_color", Color("#e4eaff"))
    progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(progress_label)

    var xp_bar := ProgressBar.new()
    xp_bar.custom_minimum_size = Vector2(0, 24)
    xp_bar.min_value = 0
    xp_bar.max_value = _xp_to_next_level(level)
    xp_bar.value = current_xp
    xp_bar.show_percentage = false
    stack.add_child(xp_bar)

    var rank_index: int = _player_rank_index(level)
    var rank_label := Label.new()
    rank_label.text = "CURRENT RANK: " + _player_rank_name(level).to_upper()
    rank_label.add_theme_font_size_override("font_size", TextSize.px(20))
    rank_label.add_theme_color_override("font_color", Color("#ffe29e"))
    rank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(rank_label)

    if rank_index < PLAYER_RANK_LEVELS.size() - 1:
        var next_rank_level: int = int(PLAYER_RANK_LEVELS[rank_index + 1])
        var rank_bar := ProgressBar.new()
        rank_bar.custom_minimum_size = Vector2(0, 20)
        rank_bar.min_value = int(PLAYER_RANK_LEVELS[rank_index])
        rank_bar.max_value = next_rank_level
        rank_bar.value = level
        rank_bar.show_percentage = false
        stack.add_child(rank_bar)
        var next_rank_label := Label.new()
        next_rank_label.text = "NEXT RANK: %s AT LEVEL %d" % [str(PLAYER_RANK_NAMES[rank_index + 1]).to_upper(), next_rank_level]
        next_rank_label.add_theme_font_size_override("font_size", TextSize.px(18))
        next_rank_label.add_theme_color_override("font_color", Color("#e4eaff"))
        next_rank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        stack.add_child(next_rank_label)
    else:
        var top_label := Label.new()
        top_label.text = "You've reached the highest player rank!"
        top_label.add_theme_font_size_override("font_size", TextSize.px(18))
        stack.add_child(top_label)

    var upcoming_level: int = 0
    var upcoming_theme: String = ""
    for cosmetic in SHOP_THEMES:
        var required_level: int = int(cosmetic.get("level_required", 0))
        if required_level > level and (upcoming_level == 0 or required_level < upcoming_level):
            upcoming_level = required_level
            upcoming_theme = str(cosmetic["name"])
    var reward_label := Label.new()
    if upcoming_level > 0:
        reward_label.text = "NEXT EXCLUSIVE THEME: %s (LEVEL %d)" % [upcoming_theme.to_upper(), upcoming_level]
    else:
        reward_label.text = "ALL EXCLUSIVE LEVEL THEMES UNLOCKED!"
    reward_label.add_theme_font_size_override("font_size", TextSize.px(18))
    reward_label.add_theme_color_override("font_color", _menu_accent_text(_theme_color()))
    reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(reward_label)


func _badge_unlocked(badge_id: String) -> bool:
    if earned_badges.has(badge_id):
        return true
    for badge in PROFILE_BADGES:
        if str(badge["id"]) == badge_id:
            return _goal_met(badge)
    return false


func _badge_data(badge_id: String) -> Dictionary:
    for badge in PROFILE_BADGES:
        if str(badge["id"]) == badge_id:
            return badge
    return PROFILE_BADGES[0]


func _showcase_game_label() -> Label:
    var display := Label.new()
    display.add_theme_font_size_override("font_size", TextSize.px(16))
    display.add_theme_color_override("font_color", Color("#e4eaff"))
    display.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if showcased_game == "none":
        display.text = "FEATURED GAME  •  None selected"
    else:
        var title: String = showcased_game
        for g in GAMES:
            if str(g.id) == showcased_game:
                title = str(g.title)
                break
        display.text = "FAVORITE GAME  •  %s  |  BEST %d  |  %d ★" % [title, int(best_scores.get(showcased_game, 0)), int(best_stars.get(showcased_game, 0))]
    return display


func _choose_showcase_game(selected_id: String) -> void:
    if selected_id != "none":
        var found: bool = false
        for g in GAMES:
            if str(g.id) == selected_id:
                found = true
                break
        if not found:
            return
    showcased_game = selected_id
    _save()
    _reopen_page(func(): _open_profile_section("showcase"), "Featured game updated!")


func _showcase_label() -> Label:
    var display := Label.new()
    if showcased_badge == "none" or not _badge_unlocked(showcased_badge):
        display.text = "SHOWCASE  •  No featured badge"
        display.add_theme_color_override("font_color", Color("#d4ddf7"))
    else:
        var badge: Dictionary = _badge_data(showcased_badge)
        display.text = "SHOWCASE  •  %s  %s" % [str(badge["symbol"]), str(badge["name"])]
        display.add_theme_color_override("font_color", Color(str(badge["color"])))
    display.add_theme_font_size_override("font_size", TextSize.px(16))
    display.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return display


func _choose_showcase_badge(badge_id: String) -> void:
    var notice := "That badge is still locked."
    if badge_id == "none" or _badge_unlocked(badge_id):
        showcased_badge = badge_id
        notice = "Showcase updated!"
        _save()
    _reopen_page(func(): _open_profile_section("showcase"), notice)


func _badge_label() -> Label:
    var badge: Dictionary = _badge_data(equipped_profile_badge)
    var label_node := Label.new()
    label_node.text = "%s  %s" % [str(badge["symbol"]), str(badge["name"])]
    label_node.add_theme_font_size_override("font_size", TextSize.px(20))
    label_node.add_theme_color_override("font_color", Color(str(badge["color"])))
    label_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label_node


func _equip_profile_badge(badge_id: String) -> void:
    if not _badge_unlocked(badge_id):
        return
    equipped_profile_badge = badge_id
    _save()
    _reopen_page(player_profile, "Now displaying: %s" % str(_badge_data(badge_id)["name"]))


func _profile_badge_collection() -> void:
    _profile_badges_page()


func _cosmetic_owned_count() -> int:
    var count: int = owned_themes.size() + owned_avatars.size() + owned_avatar_frames.size() + owned_effects.size()
    for badge in PROFILE_BADGES:
        if _badge_unlocked(str(badge["id"])):
            count += 1
    return count


func _claim_all_cosmetic_rewards(button: Button) -> void:
    var owned_count: int = _cosmetic_owned_count()
    var earned: int = 0
    var claimed_count: int = 0
    for milestone in COSMETIC_REWARD_MILESTONES:
        var threshold: int = int(milestone["count"])
        var milestone_key: String = str(threshold)
        if owned_count >= threshold and not bool(cosmetic_rewards_claimed.get(milestone_key, false)):
            cosmetic_rewards_claimed[milestone_key] = true
            earned += int(milestone["coins"])
            claimed_count += 1
    if claimed_count == 0:
        return
    coins += earned
    cosmetic_reward_notice = "Claimed %d collection rewards! +%d coins." % [claimed_count, earned]
    _save()
    # Keep the current scroll position: do not rebuild the Profile screen.
    button.text = "CLAIMED! +%d COINS" % earned
    button.release_focus()
    button.focus_mode = Control.FOCUS_NONE
    button.disabled = true


func _cosmetic_collection_section() -> void:
    _profile_collection_page()


func _progression_milestone_highlights() -> void:
    var completed: Array[String] = []
    var upcoming: Array[Dictionary] = []
    var discovered: int = _discovered_game_count()
    for target in COLLECTION_MILESTONES.map(func(milestone): return int(milestone["count"])):
        if discovered >= target:
            completed.append("Explorer: %d games discovered" % target)
        else:
            upcoming.append({"label":"Discover %d games" % target, "current":discovered, "target":target, "remaining":target - discovered, "group":"exploration"})
    var claimed: int = _achievement_claims()
    for target in ACHIEVEMENT_MILESTONES:
        if claimed >= int(target):
            completed.append("Achievement collector: %d rewards claimed" % target)
        else:
            upcoming.append({"label":"Claim %d game achievements" % target, "current":claimed, "target":int(target), "remaining":int(target) - claimed, "group":"achievements"})
    var levels_done: int = _total_levels_cleared()
    for target in Economy.LEVEL_MILESTONES:
        if levels_done >= target:
            completed.append("%d different levels cleared" % target)
        else:
            upcoming.append({"label":"Clear %d different levels" % target, "current":levels_done, "target":target, "remaining":target - levels_done, "group":"mastery"})
    var diamond_games: int = 0
    for game in GAMES:
        var game_id: String = str(game["id"])
        var rank: int = _mastery_rank(game_id)
        if rank >= MASTERY_TIERS.size():
            diamond_games += 1
        else:
            var next_target: int = int(MASTERY_TIERS[rank]["wins"])
            var cleared: int = _levels_cleared(game_id)
            upcoming.append({"label":"%s: %s mastery" % [str(game["title"]), str(MASTERY_TIERS[rank]["name"])], "current":cleared, "target":next_target, "remaining":next_target - cleared, "group":"mastery"})
    if diamond_games > 0:
        completed.append("Diamond master in %d game(s)" % diamond_games)
    upcoming.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var a_ratio: float = float(a["remaining"]) / float(maxi(1, int(a["target"])))
        var b_ratio: float = float(b["remaining"]) / float(maxi(1, int(b["target"])))
        if is_equal_approx(a_ratio, b_ratio):
            return int(a["remaining"]) < int(b["remaining"])
        return a_ratio < b_ratio
    )
    _heading("MILESTONE HIGHLIGHTS", "Your latest accomplishments and closest goals.")
    if completed.is_empty():
        _card("COMPLETED MILESTONES", "Your first milestone is waiting. Keep playing!")
    else:
        var recent: Array[String] = []
        for i in range(maxi(0, completed.size() - 3), completed.size()):
            recent.append("✓ " + completed[i])
        _card("COMPLETED HIGHLIGHTS  •  %d TOTAL" % completed.size(), "\n".join(recent))
    if upcoming.is_empty():
        _card("UPCOMING MILESTONES", "All tracked milestones completed. Amazing work!")
    else:
        var shown: int = mini(3, upcoming.size())
        for i in range(shown):
            var goal: Dictionary = upcoming[i]
            _card(str(goal["label"]).to_upper(), "%d / %d  •  %d remaining" % [int(goal["current"]), int(goal["target"]), int(goal["remaining"])])
            _profile_progress("Milestone progress", int(goal["current"]), int(goal["target"]), Color("#66cfd5"))
    content.add_child(_button("VIEW GAME MASTERY", game_mastery_page, PANEL2, 48))
    content.add_child(_button("VIEW GAME ACHIEVEMENTS", func(): _select_achievement_game(""), PANEL2, 48))





func progression_overview() -> void:
    current_tab = "profile"
    _shell()
    _heading("Progression Overview", "Your MiniVerse journey at a glance.")
    _card("PLAYER LEVEL", "Level %d  •  %s  •  %d total XP" % [level, _player_rank_name(level), xp])
    _profile_progress("Next level", _level_xp_progress(), _xp_to_next_level(level), Color("#9a85ff"))
    var discovered: int = _discovered_game_count()
    var total_plays: int = 0
    for game in GAMES:
        total_plays += int(game_play_counts.get(str(game["id"]), 0))
    _card("GAME EXPLORATION", "%d / %d games discovered  •  %d rounds played" % [discovered, GAMES.size(), total_plays])
    _profile_progress("Games discovered", discovered, GAMES.size(), Color("#38c6df"))
    content.add_child(_button("VIEW GAME COLLECTION", game_collection_page, PANEL2, 50))
    var mastery_count: int = 0
    var diamond_count: int = 0
    for game in GAMES:
        var rank: int = _mastery_rank(str(game["id"]))
        if rank >= 1:
            mastery_count += 1
        if rank >= 4:
            diamond_count += 1
    _card("GAME MASTERY", "%d levels cleared  •  %d Bronze+ games  •  %d Diamond games  •  %d rewards ready" % [_total_levels_cleared(), mastery_count, diamond_count, _mastery_claimable_count()])
    _profile_progress("Games with Bronze mastery", mastery_count, GAMES.size(), Color("#d29a65"))
    _profile_progress("Games with Diamond mastery", diamond_count, GAMES.size(), Color("#5dcdec"))
    content.add_child(_button("VIEW GAME MASTERY", game_mastery_page, PANEL2, 50))
    var achieved: int = 0
    for game in GAMES:
        var game_id: String = str(game["id"])
        for achievement in GAME_ACHIEVEMENT_TIERS:
            if _game_achievement_progress(game_id, achievement) >= int(achievement["target"]):
                achieved += 1
    var achievement_total: int = GAMES.size() * GAME_ACHIEVEMENT_TIERS.size()
    _card("GAME ACHIEVEMENTS", "%d / %d completed  •  %d claimed  •  %d rewards ready" % [achieved, achievement_total, _achievement_claims(), _game_achievements_ready()])
    _profile_progress("Challenges completed", achieved, achievement_total, Color("#f0c36b"))
    _profile_progress("Rewards claimed", _achievement_claims(), achievement_total, Color("#7ce2aa"))
    content.add_child(_button("VIEW GAME ACHIEVEMENTS", func(): _select_achievement_game(""), PANEL2, 50))
    _progression_milestone_highlights()
    _card("PLAYER MILESTONES", "Track your player level, badges and other long-term goals.")
    content.add_child(_button("VIEW PLAYER MILESTONES", func(): _open_profile_section("milestones"), PANEL2, 50))
    content.add_child(_button("BACK TO PROFILE PROGRESS", func(): _open_profile_section("progress"), PANEL2, 52))


func player_profile() -> void:
    current_tab = "profile"
    _shell()
    _profile_header_art()
    if showcased_badge != "none" and _badge_unlocked(showcased_badge):
        content.add_child(_showcase_label())
    if showcased_game != "none":
        content.add_child(_showcase_game_label())

    if level_up_notice != "":
        _card("LEVEL-UP REWARD!", level_up_notice)
        level_up_notice = ""
    var avatar_panel := PanelContainer.new()
    avatar_panel.add_theme_stylebox_override("panel", _lobby_card_style(FantasyTheme.GOLD))
    content.add_child(avatar_panel)
    var profile_details := VBoxContainer.new()
    profile_details.add_theme_constant_override("separation", 7)
    avatar_panel.add_child(profile_details)
    var profile_banner := _player_banner("", 124)
    profile_banner.name = "ProfileBanner"
    profile_details.add_child(profile_banner)
    var profile_title := Label.new()
    if not _title_unlocked(equipped_title):
        equipped_title = "explorer"
    profile_title.text = _title_display_name(equipped_title).to_upper()
    profile_title.add_theme_color_override("font_color", _menu_accent_text(_theme_color()))
    profile_title.add_theme_font_size_override("font_size", TextSize.px(19))
    var profile_motto := Label.new()
    profile_motto.text = custom_player_motto
    profile_motto.add_theme_font_size_override("font_size", TextSize.px(16))
    profile_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    profile_motto.add_theme_color_override("font_color", Color("#e4eaff"))
    profile_details.add_child(profile_motto)
    profile_details.add_child(profile_title)
    profile_details.add_child(_badge_label())
    var profile_level := Label.new()
    profile_level.text = "Level %d  |  %d total XP" % [level, xp]
    profile_level.add_theme_color_override("font_color", TEXT)
    profile_details.add_child(profile_level)
    var rank_label := Label.new()
    rank_label.text = "RANK: " + _player_rank_name(level).to_upper()
    rank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rank_label.add_theme_font_size_override("font_size", TextSize.px(21))
    rank_label.add_theme_color_override("font_color", Color("#ffe29e"))
    profile_details.add_child(rank_label)
    var xp_bar := ProgressBar.new()
    xp_bar.min_value = 0.0
    xp_bar.max_value = float(maxi(_xp_to_next_level(level), 1))
    xp_bar.value = float(_level_xp_progress())
    xp_bar.show_percentage = false
    xp_bar.custom_minimum_size = Vector2(0, 12)
    var xp_track := StyleBoxFlat.new()
    xp_track.bg_color = Color("#17213b")
    xp_track.set_corner_radius_all(6)
    xp_bar.add_theme_stylebox_override("background", xp_track)
    var xp_fill := StyleBoxFlat.new()
    xp_fill.bg_color = Color("#fbbf24")
    xp_fill.set_corner_radius_all(6)
    xp_bar.add_theme_stylebox_override("fill", xp_fill)
    profile_details.add_child(xp_bar)
    var profile_wallet := Label.new()
    profile_wallet.text = "%d coins available" % coins
    profile_wallet.add_theme_color_override("font_color", MUTED)
    profile_details.add_child(profile_wallet)
    var total_stars: int = _profile_total_stars()
    var unlocked_achievements: int = _profile_achievement_count()
    _profile_tabs()
    if profile_section == "customize":
        _profile_customize_grid()
    if profile_section == "progress":
        _heading("Player Progress", "Your ranks, milestones, and game collection.")
        content.add_child(_button("PROGRESSION OVERVIEW", progression_overview, _theme_color(), 56))
        content.add_child(_button("VIEW PLAYER MILESTONES", func(): _open_profile_section("milestones"), _theme_color(), 56))
        content.add_child(_button("VIEW GAME COLLECTION", func(): game_collection_page(), PANEL2, 56))
    if ProfileRules.back_target(profile_section) == "customize":
        content.add_child(_button("BACK TO CUSTOMIZATION", func(): _open_profile_section("customize"), PANEL2, 52))
    if ProfileRules.back_target(profile_section) == "progress":
        content.add_child(_button("BACK TO PLAYER PROGRESS", func(): _open_profile_section("progress"), PANEL2, 52))
    if profile_section == "overview":
        _profile_stat_grid()
        _profile_progress_panel()
        _card("COLLECTION & REWARDS", "Achievements: %d / %d\nBest stars earned: %d / %d\nThemes owned: %d / %d\nAvatars owned: %d / %d\nVictory effects owned: %d / %d\nDaily login claims: %d" % [unlocked_achievements, ACHIEVEMENT_INFO.size(), total_stars, GAMES.size() * 3, owned_themes.size(), SHOP_THEMES.size(), owned_avatars.size(), SHOP_AVATARS.size(), owned_effects.size(), SHOP_EFFECTS.size(), login_total_claims])
    if profile_section == "name_styles":
        _profile_name_styles_page()
    if profile_section == "identity":
        _profile_identity_page()
    if profile_section == "decorations":
        _profile_decorations_page()
    if profile_section == "showcase":
        _profile_showcase_page()
    if profile_section == "banners":
        _profile_banners_page()
    if profile_section == "frames":
        _profile_frames_page()
    if profile_section == "avatars":
        _profile_avatars_page()
    if profile_section == "badges":
        _profile_badge_collection()
    if profile_section == "collection":
        _cosmetic_collection_section()
    if profile_section == "titles":
        _profile_titles_page()
    if profile_section == "milestones":
        _profile_milestones_page()
    if profile_section == "games":
        _profile_games_list()


# ---------------------------------------------------------------------------------------------
# Phase 42: Profile hub redesign: hero banner, four tabs, a stat grid, a 3-column customization grid
# and a compact, paged game-mastery list (built for 50 games). Rules: scripts/profile_rules.gd.
# ---------------------------------------------------------------------------------------------
func _profile_header_art() -> void:
    var banner := TextureRect.new()
    banner.texture = PROFILE_HEADER
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner.custom_minimum_size = Vector2(0, maxf(90.0, (get_viewport_rect().size.x - 48.0) * 260.0 / 960.0))
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(banner)


func _profile_tabs() -> void:
    var active: String = ProfileRules.tab_for(profile_section)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    content.add_child(row)
    for tab in ProfileRules.TABS:
        var key: String = str(tab)
        var tab_button := _button(ProfileRules.tab_label(key), func():
            profile_games_pages = 1
            _open_profile_section(key)
        , _theme_color() if key == active else PANEL2, 52)
        tab_button.custom_minimum_size = Vector2(0, 54)
        tab_button.add_theme_font_size_override("font_size", TextSize.px(17))
        row.add_child(tab_button)


func _profile_tile_caption(key: String) -> String:
    match key:
        "frames":
            return "%d / %d unlocked" % [owned_avatar_frames.size(), AVATAR_FRAMES.size()]
        "badges":
            var earned: int = 0
            for badge in PROFILE_BADGES:
                if _badge_unlocked(str(badge["id"])):
                    earned += 1
            return "%d / %d earned" % [earned, PROFILE_BADGES.size()]
        "titles":
            var unlocked: int = 0
            for title_item in PROFILE_TITLES:
                if _title_unlocked(str(title_item["id"])):
                    unlocked += 1
            return "%d / %d unlocked" % [unlocked, PROFILE_TITLES.size()]
        "showcase":
            return "Pick a badge"
        "name_styles":
            return "Your nameplate"
        "identity":
            return "Name & motto"
        "decorations":
            return "%d / %d unlocked" % [_shop_owned("decorations").size(), BANNER_DECORATIONS.size()]
        "banners":
            return "%d / %d unlocked" % [_shop_owned("banners").size(), PROFILE_BANNERS.size()]
        "avatars":
            return "%d / %d unlocked" % [SHOP_AVATARS.filter(func(item): return _item_owned("avatar", item)).size(), SHOP_AVATARS.size()]
    return "Rewards & progress"


func _profile_customize_grid() -> void:
    _heading("My Customization", "Tap a category to manage your collection.")
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    content.add_child(grid)
    var tile_width: float = (get_viewport_rect().size.x - 48.0 - 16.0) / 3.0
    for section in ProfileRules.CUSTOMIZE_SECTIONS:
        var key: String = str(section)
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 2)
        grid.add_child(column)
        var tile := TextureButton.new()
        tile.texture_normal = load("res://assets/lobby/prof_%s.png" % key)
        tile.texture_hover = tile.texture_normal
        tile.texture_pressed = tile.texture_normal
        tile.ignore_texture_size = true
        tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        tile.custom_minimum_size = Vector2(0, maxf(80.0, tile_width * 250.0 / 300.0))
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.mouse_filter = Control.MOUSE_FILTER_PASS
        tile.pressed.connect(func():
            _play_sound(SFX_TAP)
            _open_profile_section(key)
        )
        column.add_child(tile)
        var caption := Label.new()
        caption.text = _profile_tile_caption(key)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size", TextSize.px(13))
        caption.add_theme_color_override("font_color", MUTED)
        column.add_child(caption)


func _profile_stat_grid() -> void:
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    content.add_child(grid)
    var stats: Array = [
        ["ROUNDS", str(total_games_played)],
        ["WINS", str(total_wins)],
        ["WIN RATE", _stat_rate(total_wins, total_games_played)],
        ["STARS", "%d / %d" % [_profile_total_stars(), GAMES.size() * 3]],
        ["ACHIEVEMENTS", "%d / %d" % [_profile_achievement_count(), ACHIEVEMENT_INFO.size()]],
        ["FAVORITE", _profile_favorite()],
    ]
    for entry in stats:
        var panel := PanelContainer.new()
        panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var style := _fantasy_game_card_style()
        style.set_content_margin_all(8)
        panel.add_theme_stylebox_override("panel", style)
        grid.add_child(panel)
        var box := VBoxContainer.new()
        box.add_theme_constant_override("separation", 2)
        panel.add_child(box)
        var value := Label.new()
        value.text = str(entry[1])
        value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        value.add_theme_font_size_override("font_size", TextSize.px(21))
        value.add_theme_color_override("font_color", FantasyTheme.GOLD)
        box.add_child(value)
        var caption := Label.new()
        caption.text = str(entry[0])
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.add_theme_font_size_override("font_size", TextSize.px(12))
        caption.add_theme_color_override("font_color", MUTED)
        box.add_child(caption)


func _profile_games_list() -> void:
    _heading("Game Mastery", "Win rounds to climb five mastery ranks in each game. Tap a game for details.")
    var ctx: Dictionary = _library_context()
    var ordered: Array = LibraryRules.browse(GAMES, "ALL", "", "MOST PLAYED", ctx)
    var shown: int = ProfileRules.games_visible(ordered.size(), profile_games_pages)
    for i in range(shown):
        content.add_child(_profile_game_row(ordered[i], ctx))
    if shown < ordered.size():
        content.add_child(_button("SHOW MORE  (%d MORE)" % (ordered.size() - shown), func():
            profile_games_pages += 1
            var keep_scroll: int = lobby_scroll.scroll_vertical if is_instance_valid(lobby_scroll) else 0
            player_profile()
            if is_instance_valid(lobby_scroll):
                lobby_scroll.set_deferred("scroll_vertical", keep_scroll)
        , _theme_color(), 56))


func _profile_game_row(g: Dictionary, _ctx: Dictionary) -> PanelContainer:
    var id: String = str(g.id)
    var wins: int = int(game_win_counts.get(id, 0))
    var played: int = int(game_play_counts.get(id, 0))
    var stars: int = clampi(int(best_stars.get(id, 0)), 0, 3)
    var cleared: int = _levels_cleared(id)
    var card := PanelContainer.new()
    var style := _fantasy_game_card_style()
    style.set_content_margin_all(8)
    card.add_theme_stylebox_override("panel", style)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    card.add_child(row)
    var tile := TextureButton.new()
    tile.texture_normal = load("res://assets/lobby/tile_%s.png" % id)
    tile.texture_hover = tile.texture_normal
    tile.texture_pressed = tile.texture_normal
    tile.ignore_texture_size = true
    tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    tile.custom_minimum_size = Vector2(150, 68)
    tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    tile.mouse_filter = Control.MOUSE_FILTER_PASS
    tile.pressed.connect(func():
        _play_sound(SFX_TAP)
        library_game_page(id)
    )
    row.add_child(tile)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 3)
    row.add_child(col)
    var name_label := Label.new()
    name_label.text = str(g.title)
    name_label.add_theme_font_size_override("font_size", TextSize.px(19))
    name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    col.add_child(name_label)
    var tier: int = _mastery_rank(id)
    var next_rank: int = int(MASTERY_TARGETS[mini(tier + 1, MASTERY_TARGETS.size() - 1)])
    var top_rank: bool = tier == MASTERY_TARGETS.size() - 1
    var rank_label := Label.new()
    rank_label.text = "%s  •  CLEARED %d" % [str(MASTERY_NAMES[tier]).to_upper(), cleared]
    rank_label.add_theme_font_size_override("font_size", TextSize.px(14))
    rank_label.add_theme_color_override("font_color", Color("#a8e6d0"))
    col.add_child(rank_label)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = float(next_rank)
    bar.value = float(next_rank if top_rank else mini(cleared, next_rank))
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 9)
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#17213b")
    track.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("background", track)
    var fill := StyleBoxFlat.new()
    fill.bg_color = g.color
    fill.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("fill", fill)
    col.add_child(bar)
    var detail := Label.new()
    detail.text = "Played %d  •  Win rate %s  •  Best %s%s" % [played, _stat_rate(wins, played), "★".repeat(stars), "☆".repeat(3 - stars)]
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_theme_font_size_override("font_size", TextSize.px(13))
    detail.add_theme_color_override("font_color", MUTED)
    col.add_child(detail)
    return card


func _home_shortcut(label_text: String, action: Callable, accent: Color) -> Button:
    var button := _button(label_text, action, accent, 58)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", TextSize.px(19))
    return button


func _home_shortcut_row(left_label: String, left_action: Callable, right_label: String, right_action: Callable) -> void:
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 9)
    content.add_child(actions)
    actions.add_child(_home_shortcut(left_label, left_action, Color("#344a9b")))
    actions.add_child(_home_shortcut(right_label, right_action, Color("#344a9b")))


func favorite_games_page() -> void:
    current_tab = "games"
    _shell()
    _heading("Favorite Games", "Your saved games in one place.")
    content.add_child(_button("BROWSE ALL GAMES", library, _theme_color(), 54))
    var count: int = 0
    for game in GAMES:
        if bool(favorite_games.get(str(game.id), false)):
            content.add_child(_game_card(game))
            count += 1
    if count == 0:
        _card("NO FAVORITES YET", "Open the Game Library and tap Add to Favorites on a game you love.")
    content.add_child(_button("BACK TO HOME", home, Color("#344a9b"), 54))


func home():
    Difficulty.clear_retry_level(game_id)
    current_tab = "home"
    _shell()
    # Phase 39: the Home screen was redesigned: hero scene, one big play button, illustrated shortcuts,
    # a daily challenge card with the featured game, the player card, and a compact recent-games row.
    _home_hero()
    if achievement_update_notice != "":
        _fantasy_reward_card("ACHIEVEMENTS UPDATED", achievement_update_notice, "ready")
        content.add_child(_button("SEE ACHIEVEMENTS", achievements, Color("#34d399"), 52))
    content.add_child(_menu_button("PLAY A RANDOM GAME", _random_game, Color("#36e58a"), "play", 60))
    var fantasy_actions := HBoxContainer.new()
    fantasy_actions.add_theme_constant_override("separation", 6)
    content.add_child(fantasy_actions)
    fantasy_actions.add_child(_fantasy_shortcut("games", library))
    fantasy_actions.add_child(_fantasy_shortcut("earn", _rewards_hub))
    fantasy_actions.add_child(_fantasy_shortcut("shop", shop))
    _home_daily_card()
    _home_player_card()
    _home_section_title("RECENTLY PLAYED")
    _home_recent_row()
    _home_section_title("QUICK ACCESS")
    _home_shortcut_row("FAVORITES (%d)" % _favorite_game_count(), favorite_games_page, "MY PROFILE", player_profile)

func _home_section_title(text: String) -> void:
    var label := Label.new()
    label.text = "✦  " + text + "  ✦"
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", TextSize.px(21))
    label.add_theme_color_override("font_color", FantasyTheme.TITLE)
    label.add_theme_color_override("font_shadow_color", Color("#09062b"))
    label.add_theme_constant_override("shadow_offset_y", 2)
    content.add_child(label)
    content.add_child(_fantasy_card_ornament())

# The big illustrated welcome scene with the MiniVerse logo (assets/lobby/home_hero.png, 960 x 540).
func _home_hero() -> void:
    var hero := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = FantasyTheme.NAVY
    style.set_border_width_all(3)
    style.border_color = FantasyTheme.GOLD
    style.set_corner_radius_all(mini(FantasyTheme.RADIUS + 2, 20))
    style.set_content_margin_all(4)
    style.shadow_color = Color("#08041c", 0.7)
    style.shadow_size = 6
    style.shadow_offset = Vector2(0, 4)
    hero.add_theme_stylebox_override("panel", style)
    content.add_child(hero)
    if _theme_id() != "classic":
        hero.add_child(_theme_hero())
        return
    var art := TextureRect.new()
    art.texture = HOME_HERO
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.custom_minimum_size.y = (get_viewport_rect().size.x - 48.0) * 540.0 / 960.0
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hero.add_child(art)

# The theme's scene with the MiniVerse logo, the same size as Classic's picture.
func _theme_hero() -> Control:
    var scene: Control = ThemeScene.make(_theme_id(), not reduce_motion)
    scene.name = "ThemeHero"
    scene.custom_minimum_size.y = (get_viewport_rect().size.x - 48.0) * 540.0 / 960.0
    var logo := TextureRect.new()
    logo.texture = LOGO_WORDMARK
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    logo.set_anchors_preset(Control.PRESET_TOP_WIDE)
    logo.offset_top = 14
    logo.offset_bottom = 104
    scene.add_child(logo)
    return scene

# Today's featured game: its card picture, today's objective, the bonus, and the play button.
func _home_daily_card() -> void:
    var feature: Dictionary = _daily_feature()
    var feature_id: String = str(feature["id"])
    var claimed: bool = daily_feature_reward_day == str(feature["date"])
    var condition: String = "Clear a level" if int(feature["mode"]) == 1 else "Finish one round"
    var panel := PanelContainer.new()
    var style: StyleBoxFlat = FantasyTheme.panel_style()
    style.set_content_margin_all(12)
    style.set_border_width_all(3)
    panel.add_theme_stylebox_override("panel", style)
    content.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var title := Label.new()
    title.text = "✦  DAILY CHALLENGE  ✦"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(22))
    title.add_theme_color_override("font_color", FantasyTheme.GOLD)
    box.add_child(title)
    var art := TextureRect.new()
    art.texture = load("res://assets/lobby/wide_card_%s.png" % feature_id)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size.y = 92
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(_fantasy_card_art_frame(art))
    var objective := Label.new()
    objective.text = "Today's objective: %s." % condition
    objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    objective.add_theme_font_size_override("font_size", TextSize.px(17))
    objective.add_theme_color_override("font_color", Color("#e4eaff"))
    box.add_child(objective)
    var bonus := Label.new()
    bonus.text = "BONUS CLAIMED TODAY  •  NEW GAME TOMORROW" if claimed else "FIRST WIN: +%d COINS  +%d XP" % [DAILY_FEATURE_COINS, DAILY_FEATURE_XP]
    bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bonus.add_theme_font_size_override("font_size", TextSize.px(15))
    bonus.add_theme_color_override("font_color", Color("#9fb0e8") if claimed else Color("#ffd86b"))
    box.add_child(bonus)
    box.add_child(_menu_button("PLAY DAILY CHALLENGE", _daily_challenge, Color("#fbbf24"), "daily", 58))

# The player's banner, with their avatar and nameplate on it, then their rank and level progress. The card matches it.
func _home_player_card() -> void:
    var identity := PanelContainer.new()
    var identity_style := _style(_banner_card_color(), 18)
    identity_style.border_width_left = 3
    identity_style.border_width_right = 3
    identity_style.border_width_top = 3
    identity_style.border_width_bottom = 3
    identity_style.border_color = FantasyTheme.GOLD
    identity_style.content_margin_left = 16
    identity_style.content_margin_right = 16
    identity_style.content_margin_top = 16
    identity_style.content_margin_bottom = 16
    identity.add_theme_stylebox_override("panel", identity_style)
    content.add_child(identity)
    if banner_animation_enabled and not reduce_motion:
        # Animate only the border color; no movement or flashing of the avatar. It steps on the shared redraw clock.
        var glow: Node = BorderGlow.new()
        glow.name = "BannerGlow"
        glow.style = identity_style
        glow.card = identity
        glow.dark = FantasyTheme.GOLD.darkened(0.22)
        glow.light = FantasyTheme.GOLD.lightened(0.15)
        identity.add_child(glow)
    var identity_stack := VBoxContainer.new()
    identity_stack.add_theme_constant_override("separation", 10)
    identity.add_child(identity_stack)
    var home_banner := _player_banner()
    home_banner.name = "HomeBanner"
    identity_stack.add_child(home_banner)
    # Compact showcase: badge and favorite game share one subtle row.
    # Full records remain available in Profile > Customize > Showcase.
    var showcase_parts: Array[String] = []
    if showcased_badge != "none" and _badge_unlocked(showcased_badge):
        var featured_badge: Dictionary = _badge_data(showcased_badge)
        showcase_parts.append(str(featured_badge["symbol"]) + " " + str(featured_badge["name"]))
    if showcased_game != "none":
        var featured_title: String = showcased_game
        for featured_game in GAMES:
            if str(featured_game.id) == showcased_game:
                featured_title = str(featured_game.title)
                break
        showcase_parts.append("★ " + featured_title + " · Best " + str(int(best_scores.get(showcased_game, 0))))
    if not showcase_parts.is_empty():
        var showcase_strip := PanelContainer.new()
        showcase_strip.add_theme_stylebox_override("panel", _style(_banner_card_color().darkened(0.25), 10))
        identity_stack.add_child(showcase_strip)
        var showcase_text := Label.new()
        showcase_text.text = "  •  ".join(showcase_parts)
        showcase_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        showcase_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        showcase_text.add_theme_font_size_override("font_size", TextSize.px(14))
        showcase_text.add_theme_color_override("font_color", Color("#f2f5ff"))
        showcase_strip.add_child(showcase_text)
    var identity_text := VBoxContainer.new()
    identity_stack.add_child(identity_text)
    var player_rank := Label.new()
    player_rank.text = "%s  •  LEVEL %d" % [_player_rank_name(level).to_upper(), level]
    player_rank.add_theme_font_size_override("font_size", TextSize.px(20))
    player_rank.add_theme_color_override("font_color", Color("#ffe29e"))
    identity_text.add_child(player_rank)
    var identity_motto := Label.new()
    identity_motto.text = custom_player_motto
    identity_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    identity_motto.add_theme_font_size_override("font_size", TextSize.px(15))
    identity_motto.add_theme_color_override("font_color", Color("#e4eaff"))
    identity_text.add_child(identity_motto)
    identity_text.add_child(_badge_label())
    var progress := ProgressBar.new()
    progress.min_value = 0
    progress.max_value = _xp_to_next_level(level)
    progress.value = _level_xp_progress()
    progress.custom_minimum_size.y = 14
    progress.show_percentage = false
    identity_text.add_child(progress)
    # Keep banner customization discoverable without competing with the avatar.
    var banner_actions := HBoxContainer.new()
    banner_actions.add_theme_constant_override("separation", 6)
    identity_stack.add_child(banner_actions)
    var change_banner := _button("Edit banner", func(): _open_profile_section("banners"), _banner_color(), 62)
    banner_actions.add_child(change_banner)
    var decorate_banner := _button("Decor", func(): _open_profile_section("decorations"), _banner_color(), 62)
    banner_actions.add_child(decorate_banner)

# Up to three recently played games as small picture tiles (assets/lobby/tile_<game>.png); tap one to play it.
func _home_recent_row() -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    var shown: int = 0
    for recent_id in recent_games:
        var recent_game: Dictionary = _game_data(recent_id)
        if not recent_game.is_empty() and shown < 3:
            row.add_child(_home_recent_tile(recent_game))
            shown += 1
    if shown == 0:
        row.free()
        _card("READY TO PLAY?", "Choose a game from the library to begin. Your recent games will appear here.")
    else:
        content.add_child(row)

func _home_recent_tile(g: Dictionary) -> VBoxContainer:
    var id: String = str(g.id)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 3)
    var tile := TextureButton.new()
    tile.texture_normal = load("res://assets/lobby/tile_%s.png" % id)
    tile.texture_hover = tile.texture_normal
    tile.texture_pressed = tile.texture_normal
    tile.ignore_texture_size = true
    tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    var tile_width: float = (get_viewport_rect().size.x - 48.0) / 3.0
    tile.custom_minimum_size = Vector2(0, maxf(60.0, tile_width * 186.0 / 420.0))
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.mouse_filter = Control.MOUSE_FILTER_PASS
    tile.pressed.connect(func():
        _play_sound(SFX_TAP)
        launch(id)
    )
    column.add_child(tile)
    var name_label := Label.new()
    name_label.text = str(g.title)
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.add_theme_font_size_override("font_size", TextSize.px(15))
    name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    column.add_child(name_label)
    var level_label := Label.new()
    level_label.text = "LEVEL %d" % Difficulty.level(id)
    level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    level_label.add_theme_font_size_override("font_size", TextSize.px(13))
    level_label.add_theme_color_override("font_color", MUTED)
    column.add_child(level_label)
    return column

# ---- 73.0: games for sale ----
func _game_owned(id: String) -> bool:
    return every_game_owned or Economy.FREE_GAMES.has(id) or owned_games.has(id)


# The games the player hasn't got yet, as {id: true}.
func _locked_games() -> Dictionary:
    var locked: Dictionary = {}
    for g in GAMES:
        if not _game_owned(str(g.id)):
            locked[str(g.id)] = true
    return locked


func _owned_game_count() -> int:
    return GAMES.filter(func(g): return _game_owned(str(g.id))).size()


# Games played before they went on sale stay the player's, so no levels or stars are lost.
func _keep_played_games() -> void:
    var played: Array = []
    for id in game_play_counts.keys():
        if int(game_play_counts[id]) > 0:
            played.append(str(id))
    played.append_array(best_scores.keys())
    played.append_array(level_records.keys())
    var done: Dictionary = Difficulty.completed_map()
    for id in done.keys():
        if int(done[id]) > 0:
            played.append(str(id))
    for id in played:
        if not Economy.FREE_GAMES.has(str(id)) and not _game_data(str(id)).is_empty():
            owned_games[str(id)] = true


# The day's pick when the player owns it, otherwise one of the games they own.
func _owned_mission_game(n: int) -> String:
    var pick: String = str(MISSION_GAMES[posmod(n, MISSION_GAMES.size())])
    if _game_owned(pick):
        return pick
    var owned: Array = MISSION_GAMES.filter(func(id): return _game_owned(str(id)))
    if owned.is_empty():
        return str(Economy.FREE_GAMES[0])
    return str(owned[posmod(n, owned.size())])


func _buy_game_with_coins(id: String) -> void:
    if _game_owned(id):
        launch(id)
        return
    var game_name: String = _game_name(id)
    if coins < Economy.GAME_PRICE:
        _toast("You need %d more coins to unlock %s." % [Economy.GAME_PRICE - coins, game_name])
        return
    coins -= Economy.GAME_PRICE
    owned_games[id] = true
    _play_sound(SFX_COLLECT)
    _save()
    _reopen_page(func(): library_game_page(id), "Unlocked %s for %d coins! Tap PLAY to start." % [game_name, Economy.GAME_PRICE])


# A small padlock for the top-right corner of a locked game's picture.
func _lock_badge() -> TextureRect:
    var lock := TextureRect.new()
    lock.name = "LockBadge"
    lock.texture = preload("res://assets/ui/earn_lock.png")
    lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    # Top right, clear of the NEW label in the top left.
    lock.anchor_left = 1.0
    lock.anchor_right = 1.0
    lock.offset_left = -46.0
    lock.offset_right = -6.0
    lock.offset_top = 6.0
    lock.offset_bottom = 46.0
    lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return lock


func _toggle_game_favorite(id: String) -> void:
    if bool(favorite_games.get(id, false)):
        favorite_games.erase(id)
    else:
        favorite_games[id] = true
    _save()
    if library_detail_id != "":
        library_game_page(library_detail_id)
    elif current_tab == "games":
        library(lobby_scroll.scroll_vertical if is_instance_valid(lobby_scroll) else -1)
    else:
        home()


func _favorite_game_count() -> int:
    var count: int = 0
    for game in GAMES:
        if bool(favorite_games.get(str(game.id), false)):
            count += 1
    return count


# Compact fantasy cards make browsing practical on narrow phone screens.
# The full-width illustrated banner remains the visual focus.
func _compact_game_card(g: Dictionary) -> PanelContainer:
    var game_id: String = str(g.id)
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation", 5)
    card.add_child(body)

    var art := TextureRect.new()
    art.texture = load("res://assets/lobby/wide_card_%s.png" % game_id)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size = Vector2(0, 88)
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.add_child(_fantasy_card_art_frame(art))
    body.add_child(_fantasy_card_ornament())

    var info := HBoxContainer.new()
    info.add_theme_constant_override("separation", 8)
    body.add_child(info)
    var text_col := VBoxContainer.new()
    text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text_col.add_theme_constant_override("separation", 3)
    info.add_child(text_col)
    var title_label := Label.new()
    title_label.text = str(g.title)
    title_label.add_theme_font_size_override("font_size", TextSize.px(21))
    title_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    text_col.add_child(title_label)
    var sub := Label.new()
    var current_level: int = Difficulty.level(game_id)
    var current_best: int = int(_level_stat(level_records, game_id, str(current_level)))
    sub.text = "%s  •  LV %d BEST %d  •  ALL-TIME %d" % [str(g.genre), current_level, current_best, int(best_scores.get(game_id, 0))]
    sub.add_theme_font_size_override("font_size", TextSize.px(14))
    sub.add_theme_color_override("font_color", Color("#ffe29e"))
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text_col.add_child(sub)
    var star_label := Label.new()
    var earned: int = clampi(int(best_stars.get(game_id, 0)), 0, 3)
    star_label.text = "★".repeat(earned) + "☆".repeat(3 - earned)
    star_label.add_theme_font_size_override("font_size", TextSize.px(21))
    star_label.add_theme_color_override("font_color", Color("#ffd66f"))
    info.add_child(star_label)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 8)
    body.add_child(actions)
    var favorite_on: bool = bool(favorite_games.get(game_id, false))
    var favorite_button := _button("♥ SAVED" if favorite_on else "♡ FAVORITE",
        func(): _toggle_game_favorite(game_id), FantasyTheme.PURPLE, 46)
    favorite_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    favorite_button.add_theme_font_size_override("font_size", TextSize.px(15))
    actions.add_child(favorite_button)
    var play_button := _button("▶ PLAY", func(): launch(game_id), FantasyTheme.BLUE, 48)
    play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    play_button.add_theme_font_size_override("font_size", TextSize.px(18))
    actions.add_child(play_button)
    return card


# on_page: the card is on the game's own page, where a locked game can be bought.
func _game_card(g: Dictionary, on_page: bool = false) -> PanelContainer:
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 7)
    card.add_child(column)

    # Full illustration in a wide, framed card image. The art is precomposed
    # into a panoramic canvas so COVERED never zooms into a tiny detail.
    var art := TextureRect.new()
    art.texture = load("res://assets/lobby/wide_card_%s.png" % str(g.id))
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size = Vector2(0, 105)
    art.size_flags_stretch_ratio = 1.0
    art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    art.clip_contents = true
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(_fantasy_card_art_frame(art))
    column.add_child(_fantasy_card_ornament())

    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 14)
    column.add_child(top)
    var preview := GamePreview.new()
    preview.game_id = g.id
    preview.accent = g.color
    preview.custom_minimum_size = Vector2(72, 78)
    preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    top.add_child(preview)

    var details := VBoxContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_theme_constant_override("separation", 5)
    top.add_child(details)
    var name := Label.new()
    name.text = str(g.title)
    name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name.add_theme_font_size_override("font_size", TextSize.px(21))
    name.add_theme_color_override("font_color", FantasyTheme.GOLD)
    details.add_child(name)
    var genre := Label.new()
    genre.text = str(g.genre)
    genre.add_theme_font_size_override("font_size", TextSize.px(17))
    genre.add_theme_color_override("font_color", _menu_accent_text(g.color))
    details.add_child(genre)
    var level_info := Label.new()
    level_info.text = "LEVEL %d  |  BEST %d" % [Difficulty.level(str(g.id)), int(best_scores.get(g.id, 0))]
    level_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    level_info.add_theme_font_size_override("font_size", TextSize.px(17))
    level_info.add_theme_color_override("font_color", Color("#ffe29e"))
    details.add_child(level_info)
    var mastery_label := Label.new()
    mastery_label.text = "MASTERY: %s  •  CLEARED %d" % [_mastery_tier_name(str(g.id)).to_upper(), _levels_cleared(str(g.id))]
    mastery_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    mastery_label.add_theme_font_size_override("font_size", TextSize.px(15))
    mastery_label.add_theme_color_override("font_color", Color("#a8e6d0"))
    details.add_child(mastery_label)
    var stars := HBoxContainer.new()
    stars.add_theme_constant_override("separation", 5)
    details.add_child(stars)
    for star_index in range(3):
        var star_icon := TextureRect.new()
        star_icon.texture = preload("res://assets/ui/star_filled.png") if star_index < int(best_stars.get(str(g.id), 0)) else preload("res://assets/ui/star_empty.png")
        star_icon.custom_minimum_size = Vector2(22, 22)
        star_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        star_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        stars.add_child(star_icon)

    var description := Label.new()
    description.text = str(g.desc)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_font_size_override("font_size", TextSize.px(17))
    description.add_theme_color_override("font_color", Color("#e4eaff"))
    column.add_child(description)
    var favorite_id: String = str(g.id)
    var is_favorite: bool = bool(favorite_games.get(favorite_id, false))
    var favorite_label: String = "REMOVE FROM FAVORITES" if is_favorite else "ADD TO FAVORITES"
    var favorite_button := _button(favorite_label, func(): _toggle_game_favorite(favorite_id), FantasyTheme.PURPLE, 52)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 7)
    column.add_child(actions)
    favorite_button.text = "♥ FAVORITE" if not is_favorite else "♥ UNFAVORITE"
    favorite_button.add_theme_font_size_override("font_size", TextSize.px(16))
    favorite_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(favorite_button)
    var play: Button
    if not _game_owned(favorite_id) and on_page:
        play = _button("UNLOCK: %d COINS" % Economy.GAME_PRICE, func(): _buy_game_with_coins(favorite_id), Color("#2f7d4f"), 60)
        play.name = "BuyWithCoins"
    else:
        play = _button("▶ PLAY", func(): launch(str(g.id)), FantasyTheme.BLUE, 60)
    if not _game_owned(favorite_id):
        if not on_page:
            play.text = "UNLOCK"
            play.name = "Unlock_" + favorite_id
        level_info.text = "LOCKED"
    play.add_theme_font_size_override("font_size", TextSize.px(19))
    play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(play)
    return card


# A single primary category per game makes browsing predictable.
# Existing game genre labels remain unchanged.
const GAME_CATEGORIES := {
    "fast": "REFLEX",
    "merge": "PUZZLE",
    "stack": "REFLEX",
    "memory": "PUZZLE",
    "whack": "ARCADE",
    "sort": "STRATEGY",
    "snake": "ARCADE",
    "dots": "STRATEGY",
    "hopper": "ARCADE",
    "rhythm": "REFLEX",
    "dodge": "REFLEX",
    "slide": "PUZZLE",
    "fruit": "ARCADE",
    "bubble": "PUZZLE",
    "runner": "REFLEX",
    "gems": "STRATEGY",
    "forge": "REFLEX",
    "pulse": "REFLEX",
    "clock": "REFLEX",
    "lights": "PUZZLE",
    "pipes": "PUZZLE",
    "slicer": "REFLEX",
    "echo": "PUZZLE",
    "flood": "PUZZLE",
    "glide": "PUZZLE",
    "mender": "REFLEX",
    "lift": "REFLEX",
    "sorter": "REFLEX",
    "flash": "REFLEX",
    "swap": "PUZZLE",
    "mirror": "PUZZLE",
    "runes": "PUZZLE",
    "trail": "PUZZLE",
    "blocks": "PUZZLE",
    "orbit": "REFLEX",
    "cove": "REFLEX",
    "golf": "PUZZLE",
    "bricks": "REFLEX",
    "sprites": "PUZZLE",
    "rally": "PUZZLE",
    "guard": "REFLEX",
    "maze": "PUZZLE",
    "herd": "PUZZLE",
    "lane": "REFLEX",
    "bumper": "REFLEX",
    "claw": "REFLEX",
    "pyramid": "PUZZLE",
    "blend": "PUZZLE",
    "bridges": "PUZZLE",
    "dice": "PUZZLE"
}

const CATEGORY_DESCRIPTIONS := {
    "NEW": "Explore the latest MiniVerse releases.",
    "ALL": "Browse the complete MiniVerse collection.",
    "FAVORITES": "The games you've saved for quick access.",
    "ARCADE": "Action, movement, and classic arcade fun.",
    "PUZZLE": "Think, match, and solve at your own pace.",
    "REFLEX": "Test your timing and quick reactions.",
    "STRATEGY": "Plan your moves and solve each challenge."
}


func _category_game_count(category: String) -> int:
    return LibraryRules.browse(GAMES, category, "", "NEWEST", _library_context()).size()


func _matches_filter(g: Dictionary, category: String) -> bool:
    return LibraryRules.matches_filter(g, category, GAME_CATEGORIES, LibraryRules.new_ids(GAMES), favorite_games)


func _discovered_game_count() -> int:
    var count: int = 0
    for game in GAMES:
        if int(game_play_counts.get(str(game.id), 0)) > 0:
            count += 1
    return count


func _claim_all_collection_milestones() -> void:
    var discovered: int = _discovered_game_count()
    var total_coins: int = 0
    var claimed_count: int = 0
    for milestone in COLLECTION_MILESTONES:
        var required_count: int = int(milestone["count"])
        var milestone_key: String = str(required_count)
        if discovered >= required_count and not bool(collection_milestones_claimed.get(milestone_key, false)):
            collection_milestones_claimed[milestone_key] = true
            total_coins += int(milestone["coins"])
            claimed_count += 1
    if claimed_count == 0:
        return
    coins += total_coins
    collection_reward_notice = "%d collection milestone(s) claimed! +%d coins." % [claimed_count, total_coins]
    _save()
    # Refresh the collection page after a single Claim All action.
    game_collection_page()


func _collection_milestone_cards() -> void:
    var discovered: int = _discovered_game_count()
    _heading("Collection Milestones", "Discover new games to unlock one-time coin rewards.")
    if collection_reward_notice != "":
        _card("COLLECTION REWARDS CLAIMED!", collection_reward_notice)
        collection_reward_notice = ""
    var ready_count: int = 0
    var ready_coins: int = 0
    for milestone in COLLECTION_MILESTONES:
        var required_count: int = int(milestone["count"])
        var claimed: bool = bool(collection_milestones_claimed.get(str(required_count), false))
        var ready: bool = discovered >= required_count
        if ready and not claimed:
            ready_count += 1
            ready_coins += int(milestone["coins"])
        var state: String = "CLAIMED" if claimed else ("READY TO CLAIM" if ready else "IN PROGRESS")
        _card(str(milestone["title"]).to_upper() + "  -  " + state,
            "Discover %d / %d games. Reward: %d coins." % [mini(discovered, required_count), required_count, int(milestone["coins"])])
    if ready_count > 0:
        content.add_child(_button("CLAIM ALL %d REWARDS  (+%d COINS)" % [ready_count, ready_coins],
            _claim_all_collection_milestones, _theme_color(), 60))
    else:
        _card("COLLECTION REWARDS", "All available milestone rewards have been claimed. Discover more games to unlock the rest.")


func _mastery_tier_name(game_id: String) -> String:
    return str(MASTERY_NAMES[_mastery_rank(game_id)])


func _mastery_claimable_count() -> int:
    var count: int = 0
    for game in GAMES:
        count += _mastery_game_ready(str(game["id"]))
    return count


func _claim_all_mastery_rewards() -> void:
    var total: int = 0
    var count: int = 0
    for game in GAMES:
        var game_id: String = str(game["id"])
        var cleared: int = _levels_cleared(game_id)
        for tier in MASTERY_TIERS:
            var key: String = game_id + ":" + str(tier["wins"])
            if cleared >= int(tier["wins"]) and not bool(mastery_rewards_claimed.get(key, false)):
                mastery_rewards_claimed[key] = true
                total += int(tier["coins"])
                count += 1
    if count > 0:
        coins += total
        mastery_notice = "Claimed %d mastery rewards: +%d coins!" % [count, total]
    else:
        mastery_notice = "No new mastery rewards are ready yet."
    _save()
    game_mastery_page()


func _game_achievement_progress(game_id: String, achievement: Dictionary) -> int:
    var reached: int = _game_stat(game_id, str(achievement["type"]))
    # A win from before levels were recorded still counts as the first one.
    if str(achievement["type"]) == "levels" and reached == 0 and int(game_win_counts.get(game_id, 0)) > 0:
        return 1
    return reached


func _game_achievements_ready() -> int:
    var ready: int = 0
    for game in GAMES:
        ready += _ready_game_goals(str(game["id"])).size()
    return ready


func _claim_all_game_achievements() -> void:
    var count: int = 0
    var earned: int = 0
    var claimed_before: int = _achievement_claims()
    for game in GAMES:
        var game_id: String = str(game["id"])
        for achievement in GAME_ACHIEVEMENT_TIERS:
            var claim_key: String = game_id + ":" + str(achievement["id"])
            if _game_achievement_progress(game_id, achievement) >= int(achievement["target"]) and not bool(game_achievement_claimed.get(claim_key, false)):
                game_achievement_claimed[claim_key] = true
                count += 1
                earned += int(achievement["coins"])
    if count > 0:
        coins += earned
        game_achievement_notice = "Claimed %d achievements and earned %d coins!" % [count, earned]
        if ACHIEVEMENT_MILESTONES.any(func(goal): return claimed_before < goal and _achievement_claims() >= goal):
            game_achievement_notice += " A new showcase cosmetic is unlocked!"
    else:
        game_achievement_notice = "No unclaimed achievements yet."
    _save()
    game_achievements_page()


func _achievement_game_name(game_id: String) -> String:
    for game in GAMES:
        if str(game["id"]) == game_id:
            return str(game["title"])
    return "Game"


func _achievement_game_claimed(game_id: String) -> int:
    var count: int = 0
    for achievement in GAME_ACHIEVEMENT_TIERS:
        if bool(game_achievement_claimed.get(game_id + ":" + str(achievement["id"]), false)):
            count += 1
    return count


func _select_achievement_game(game_id: String) -> void:
    achievement_selected_game = game_id
    game_achievements_page()


func game_achievements_page() -> void:
    current_tab = "rewards"
    achievement_update_notice = ""
    _shell()
    _earn_back_button()
    _heading("Game Achievements", "Every game has the same four goals. Replays only help if you earn more stars.")
    _achievement_tabs(true)
    var total: int = GAMES.size() * GAME_ACHIEVEMENT_TIERS.size()
    var ready: int = _game_achievements_ready()
    _earn_strip("CLAIMED", _achievement_claims(), total, Color("#fbbf24"))
    if game_achievement_notice != "":
        _fantasy_reward_card("LATEST REWARD", game_achievement_notice, "ready")
        game_achievement_notice = ""
    if ready > 0:
        content.add_child(_button("CLAIM ALL ACHIEVEMENT REWARDS (%d)" % ready, _claim_all_game_achievements, Color("#fbbf24"), 56))
    if achievement_selected_game == "":
        # Games with a reward to claim come first.
        var waiting: Array = []
        var others: Array = []
        for game in GAMES:
            var game_ready: int = _ready_game_goals(str(game["id"])).size()
            (waiting if game_ready > 0 else others).append([game, game_ready])
        for entry in waiting + others:
            var game_id: String = str(entry[0]["id"])
            var suffix: String = "  •  %d READY" % int(entry[1]) if int(entry[1]) > 0 else ""
            content.add_child(_button("%s  •  %d/%d%s" % [str(entry[0]["title"]), _achievement_game_claimed(game_id), GAME_ACHIEVEMENT_TIERS.size(), suffix], func(): _select_achievement_game(game_id), _theme_color() if int(entry[1]) > 0 else PANEL2, 50))
        _fantasy_reward_card("LOOKS TO EARN", "Claim %s game achievements to unlock a new look each time. The last one needs all %d." % [", ".join(ACHIEVEMENT_MILESTONES.map(func(goal): return str(goal))), total])
        content.add_child(_button("VIEW ACHIEVEMENT BANNERS", func(): _open_profile_section("banners"), PANEL2, 48))
        content.add_child(_button("VIEW ACHIEVEMENT DECORATIONS", func(): _open_profile_section("decorations"), PANEL2, 48))
        content.add_child(_button("VIEW ACHIEVEMENT FRAMES", func(): _open_profile_section("frames"), PANEL2, 48))
        _earn_back_button()
        return

    content.add_child(_button("BACK TO ALL GAMES", func(): _select_achievement_game(""), PANEL2, 52))
    _heading(_achievement_game_name(achievement_selected_game), "%d of %d achievements claimed" % [_achievement_game_claimed(achievement_selected_game), GAME_ACHIEVEMENT_TIERS.size()])
    for achievement in GAME_ACHIEVEMENT_TIERS:
        var progress: int = _game_achievement_progress(achievement_selected_game, achievement)
        var target: int = int(achievement["target"])
        var claimed: bool = bool(game_achievement_claimed.get(achievement_selected_game + ":" + str(achievement["id"]), false))
        var state: String = "owned" if claimed else ("equipped" if progress >= target else "locked")
        var chip: String = "CLAIMED" if claimed else ("READY" if progress >= target else "+%d COINS" % int(achievement["coins"]))
        var col: VBoxContainer = _pf_row("★" if claimed or progress >= target else "◆", FantasyTheme.GOLD if claimed or progress >= target else MUTED, str(achievement["name"]), str(achievement["desc"]), state, chip)
        if not claimed:
            _goal_progress(col, progress, target)
    content.add_child(_button("BACK TO ALL GAMES", func(): _select_achievement_game(""), PANEL2, 52))


func _select_mastery_game(game_id: String) -> void:
    mastery_selected_game = game_id
    game_mastery_page()


func _set_mastery_rank_filter(rank: String) -> void:
    mastery_rank_filter = rank
    game_mastery_page()


func _mastery_game_ready(game_id: String) -> int:
    var ready: int = 0
    var cleared: int = _levels_cleared(game_id)
    for tier in MASTERY_TIERS:
        if cleared >= int(tier["wins"]) and not bool(mastery_rewards_claimed.get(game_id + ":" + str(tier["wins"]), false)):
            ready += 1
    return ready


func game_mastery_page() -> void:
    current_tab = "rewards"
    _shell()
    _earn_back_button()
    _heading("Game Mastery", "Clear different levels in a game to raise its rank. Replays don't count.")
    var ready: int = _mastery_claimable_count()
    _card("MASTERY OVERVIEW", "%d rewards ready  •  %d different levels cleared" % [ready, _total_levels_cleared()])
    if mastery_notice != "":
        _card("MASTERY UPDATE", mastery_notice)
    if ready > 0:
        content.add_child(_button("CLAIM ALL MASTERY REWARDS (%d)" % ready, _claim_all_mastery_rewards, Color("#fbbf24"), 56))
    if mastery_selected_game == "":
        content.add_child(_button("GAME ACHIEVEMENTS (%d READY)" % _game_achievements_ready(), func(): _select_achievement_game(""), PANEL2, 48))
        _card("LOOKS TO EARN", "%d levels cleared  •  New looks at %s" % [_total_levels_cleared(), ", ".join(Economy.LEVEL_MILESTONES.map(func(goal): return str(goal)))])
        content.add_child(_button("VIEW MASTERY BANNERS", func(): _open_profile_section("banners"), PANEL2, 48))
        content.add_child(_button("VIEW MASTERY DECORATIONS", func(): _open_profile_section("decorations"), PANEL2, 48))
        _heading("Filter by Rank", "Find games at a particular mastery level.")
        var chips := HFlowContainer.new()
        chips.add_theme_constant_override("h_separation", 8)
        chips.add_theme_constant_override("v_separation", 8)
        content.add_child(chips)
        for rank in ["ALL", "NEWCOMER", "BRONZE", "SILVER", "GOLD", "DIAMOND"]:
            var selected_rank: String = rank
            var chip := _button(rank, func(): _set_mastery_rank_filter(selected_rank), _theme_color() if mastery_rank_filter == selected_rank else PANEL2, 44)
            chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
            chip.add_theme_font_size_override("font_size", TextSize.px(16))
            chips.add_child(chip)
        var shown: int = 0
        for game in GAMES:
            var game_id: String = str(game["id"])
            var rank_name: String = _mastery_tier_name(game_id)
            if mastery_rank_filter != "ALL" and rank_name.to_upper() != mastery_rank_filter:
                continue
            shown += 1
            var cleared: int = _levels_cleared(game_id)
            var game_ready: int = _mastery_game_ready(game_id)
            var suffix: String = "  •  %d READY" % game_ready if game_ready > 0 else ""
            content.add_child(_button("%s  •  %s  •  CLEARED %d%s" % [str(game["title"]), rank_name, cleared, suffix], func(): _select_mastery_game(game_id), _theme_color() if game_ready > 0 else PANEL2, 52))
        if shown == 0:
            _card("NO MATCHING GAMES", "Try another mastery rank filter.")
        _earn_back_button()
        return

    var game_id: String = mastery_selected_game
    var game_data: Dictionary = _game_data(game_id)
    if game_data.is_empty():
        mastery_selected_game = ""
        game_mastery_page()
        return
    content.add_child(_button("BACK TO ALL GAMES", func(): _select_mastery_game(""), PANEL2, 52))
    var cleared: int = _levels_cleared(game_id)
    _heading(str(game_data["title"]), "%d levels cleared  •  Current rank: %s" % [cleared, _mastery_tier_name(game_id)])
    for tier in MASTERY_TIERS:
        var goal: int = int(tier["wins"])
        var claimed: bool = bool(mastery_rewards_claimed.get(game_id + ":" + str(goal), false))
        var state: String = "owned" if claimed else ("equipped" if cleared >= goal else "locked")
        var chip: String = "CLAIMED" if claimed else ("READY" if cleared >= goal else "+%d COINS" % int(tier["coins"]))
        var col: VBoxContainer = _pf_row("★" if state != "locked" else "◆", FantasyTheme.GOLD if state != "locked" else MUTED, str(tier["name"]), "Clear %d different levels" % goal, state, chip)
        if not claimed:
            _goal_progress(col, cleared, goal)
    content.add_child(_button("BACK TO ALL GAMES", func(): _select_mastery_game(""), PANEL2, 52))


func game_collection_page() -> void:
    current_tab = "games"
    _shell()
    _heading("Game Collection", "Discovery progress and one-time milestone rewards.")
    var discovered: int = _discovered_game_count()
    _card("DISCOVERED  %d / %d" % [discovered, GAMES.size()], "Finish a round in each new game to earn %d bonus coins. Games you played before this feature count toward discovery." % DISCOVERY_COIN_REWARD)
    _collection_milestone_cards()
    content.add_child(_button("BACK TO GAME LIBRARY", library, _theme_color(), 56))


func _level_stat(source: Dictionary, id: String, level_key: String) -> int:
    var value: Variant = _level_stats_for(source, id).get(level_key, 0)
    return int(value) if typeof(value) in [TYPE_INT, TYPE_FLOAT] else 0


func _set_level_stat(source: Dictionary, id: String, level_key: String, value: int) -> void:
    var per_game: Dictionary = _level_stats_for(source, id)
    per_game[level_key] = value
    source[id] = per_game


func _increase_level_stat(source: Dictionary, id: String, level_key: String) -> void:
    _set_level_stat(source, id, level_key, _level_stat(source, id, level_key) + 1)


# Presentation-only milestone feedback; rewards are still granted and saved
# by _finished(), so animations can never duplicate a payout.
func _milestone_celebration(message: String) -> void:
    var panel: PanelContainer = _card("✦  MILESTONE UNLOCKED!  ✦", message)
    var panel_style := _lobby_card_style(Color("#ffcf66"))
    panel.add_theme_stylebox_override("panel", panel_style)
    panel.modulate.a = 0.0
    panel.scale = Vector2(0.97, 0.97)
    panel.pivot_offset = Vector2(140, 35)
    var tween: Tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(panel, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
    tween.tween_property(panel, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _replay_progress_widget(id: String, rounds: int) -> void:
    var next_target: int = 0
    var previous_target: int = 0
    for milestone in Economy.REPLAY_MILESTONES:
        if rounds < milestone:
            next_target = milestone
            break
        previous_target = milestone
    if next_target == 0:
        _card("✦ REPLAY MASTERED", "All four replay milestones unlocked for %s!" % _game_name(id))
        return
    var progress: int = maxi(0, rounds - previous_target)
    var needed: int = next_target - previous_target
    _profile_progress("%s • NEXT BONUS: +%d COINS" % [_game_name(id), int(Economy.REPLAY_MILESTONES[next_target])], progress, needed, Color("#f6c765"))
    var hint := Label.new()
    hint.text = "%d more completed round%s to unlock" % [next_target - rounds, "" if next_target - rounds == 1 else "s"]
    hint.add_theme_color_override("font_color", Color("#d9c5ff"))
    hint.add_theme_font_size_override("font_size", TextSize.px(15))
    content.add_child(hint)


func level_records_page() -> void:
    current_tab = "games"
    _shell()
    _heading("Level Records", "Your best score and clears on every level you have played.")
    _card("REPLAY REWARDS", "Replays of cleared levels pay fewer coins and less XP. Each game also gives one-time coin bonuses at 5, 15, 30 and 60 rounds.")
    for g in GAMES:
        var id: String = str(g["id"])
        var rounds: int = int(game_play_counts.get(id, 0))
        var next_goal: int = 0
        for threshold in Economy.REPLAY_MILESTONES:
            if rounds < threshold:
                next_goal = threshold
                break
        var progress: String = "%d / %d rounds until next bonus" % [rounds, next_goal] if next_goal > 0 else "All replay milestones reached!"
        var details: Array[String] = []
        var per_game: Dictionary = level_rounds.get(id, {})
        var level_keys: Array = per_game.keys()
        level_keys.sort_custom(func(a, b): return int(a) < int(b))
        for level_key in level_keys:
            var attempts: int = int(per_game[level_key])
            var clears: int = _level_stat(level_wins, id, str(level_key))
            var best: int = _level_stat(level_records, id, str(level_key))
            details.append("Level %s: best %d • %d clears / %d attempts" % [str(level_key), best, clears, attempts])
        _card(str(g["title"]), progress + ("\n" + "\n".join(details) if not details.is_empty() else "\nNo recorded levels yet."))
        _replay_progress_widget(id, rounds)
    content.add_child(_button("BACK TO GAME LIBRARY", library, _theme_color(), 52))


# ---------------------------------------------------------------------------------------------
# Phase 40: the Game Library, built to browse 50 games (search, category row, sort, 2-column grid,
# "show more", a detail page per game). The rules live in scripts/library_rules.gd.
# ---------------------------------------------------------------------------------------------
func _library_context() -> Dictionary:
    return {
        "categories": GAME_CATEGORIES,
        "favorites": favorite_games,
        "play_counts": game_play_counts,
        "completed": Difficulty.completed_map(),
        "locked": _locked_games(),
    }


func library(restore_scroll: int = -1):
    current_tab = "games"
    library_detail_id = ""
    _shell()
    var banner := TextureRect.new()
    banner.texture = LIBRARY_BANNER
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner.custom_minimum_size = Vector2(0, maxf(90.0, (get_viewport_rect().size.x - 48.0) * 260.0 / 960.0))
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(banner)
    _library_summary()

    var search := LineEdit.new()
    search.placeholder_text = "Search %d games..." % GAMES.size()
    search.text = library_query
    search.custom_minimum_size = Vector2(0, 88)
    search.add_theme_font_size_override("font_size", TextSize.px(21))
    var search_style := StyleBoxFlat.new()
    search_style.bg_color = FantasyTheme.NAVY
    search_style.border_color = FantasyTheme.GOLD
    search_style.set_border_width_all(2)
    search_style.set_corner_radius_all(14)
    search_style.content_margin_left = 16
    search_style.content_margin_right = 138   # room for CLEAR
    search.add_theme_stylebox_override("normal", search_style)
    search.add_theme_stylebox_override("focus", search_style)
    var clear := _button("CLEAR", func():
        search.text = ""
        search.text_changed.emit("")
    , Color("#344a76"), 62)
    clear.name = "ClearSearch"
    clear.mouse_filter = Control.MOUSE_FILTER_STOP
    clear.visible = library_query != ""
    clear.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
    clear.offset_left = -132
    clear.offset_right = -6
    clear.offset_top = 6
    clear.offset_bottom = -6
    search.add_child(clear)
    search.text_changed.connect(func(value: String):
        clear.visible = value != ""
        library_query = value
        library_pages = 1
        _library_refresh()
    )
    content.add_child(search)
    PhoneTyping.attach(search, "Search games", "search", clear)

    library_dynamic = VBoxContainer.new()
    library_dynamic.add_theme_constant_override("separation", 10)
    content.add_child(library_dynamic)
    _library_refresh()
    _library_collection_section()
    if restore_scroll >= 0 and is_instance_valid(lobby_scroll):
        lobby_scroll.set_deferred("scroll_vertical", restore_scroll)


func _library_summary() -> void:
    var done: Dictionary = Difficulty.completed_map()
    var cleared: int = 0
    var total_levels: int = 0
    for game in GAMES:
        cleared += int(done.get(str(game.id), 0))
        total_levels += LevelData.max_level(str(game.id))
    var discovered: int = _discovered_game_count()
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)
    panel.add_child(box)
    var line := Label.new()
    line.text = "%d OF %d GAMES OWNED  •  %d DISCOVERED  •  %d LEVELS CLEARED" % [_owned_game_count(), GAMES.size(), discovered, cleared]
    line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    line.add_theme_font_size_override("font_size", TextSize.px(16))
    line.add_theme_color_override("font_color", Color("#ffe29e"))
    box.add_child(line)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = float(maxi(total_levels, 1))
    bar.value = float(mini(cleared, total_levels))
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 12)
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#17213b")
    track.set_corner_radius_all(6)
    bar.add_theme_stylebox_override("background", track)
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("#fbbf24")
    fill.set_corner_radius_all(6)
    bar.add_theme_stylebox_override("fill", fill)
    box.add_child(bar)


# Rebuilds only the part under the search box, so typing keeps its keyboard focus.
func _library_refresh() -> void:
    if not is_instance_valid(library_dynamic):
        return
    var keep_scroll: int = lobby_scroll.scroll_vertical if is_instance_valid(lobby_scroll) else 0
    for child in library_dynamic.get_children():
        library_dynamic.remove_child(child)
        child.queue_free()
    var ctx: Dictionary = _library_context()
    var filters: Array = LibraryRules.filters(GAMES, GAME_CATEGORIES)
    if not filters.has(library_filter):
        library_filter = "ALL"

    # one scrolling row of category chips (stays one row however many categories there are)
    var chip_scroll := ScrollContainer.new()
    chip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    chip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    chip_scroll.custom_minimum_size = Vector2(0, 56)
    library_dynamic.add_child(chip_scroll)
    var chips := HBoxContainer.new()
    chips.add_theme_constant_override("separation", 6)
    chip_scroll.add_child(chips)
    for filter_name in filters:
        var chosen: String = str(filter_name)
        var amount: int = LibraryRules.browse(GAMES, chosen, "", "NEWEST", ctx).size()
        var chip := _button("%s (%d)" % [chosen, amount], func():
            library_filter = chosen
            library_pages = 1
            _library_refresh()
        , _theme_color() if library_filter == chosen else Color("#344a76"), 48)
        chip.custom_minimum_size = Vector2(0, 50)
        chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
        chip.add_theme_font_size_override("font_size", TextSize.px(16))
        chips.add_child(chip)

    var results: Array = LibraryRules.browse(GAMES, library_filter, library_query, library_sort, ctx)
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    library_dynamic.add_child(bar)
    var count_label := Label.new()
    count_label.text = "%d GAME%s" % [results.size(), "" if results.size() == 1 else "S"]
    count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    count_label.add_theme_font_size_override("font_size", TextSize.px(20))
    count_label.add_theme_color_override("font_color", FantasyTheme.TITLE)
    bar.add_child(count_label)
    var sort_button := _button("SORT: %s" % library_sort, func():
        library_sort = LibraryRules.next_sort(library_sort)
        library_pages = 1
        _library_refresh()
    , Color("#344a76"), 48)
    sort_button.custom_minimum_size = Vector2(0, 50)
    sort_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    sort_button.add_theme_font_size_override("font_size", TextSize.px(16))
    bar.add_child(sort_button)

    if results.is_empty():
        var hint: String = "You have no favorites yet. Open a game and tap the heart." if library_filter == "FAVORITES" and library_query == "" else "No games match your search. Try another word or category."
        var empty_card: PanelContainer = _card("NO MATCHES", hint)   # _card() already added it to the page
        content.remove_child(empty_card)
        library_dynamic.add_child(empty_card)
    else:
        var grid := GridContainer.new()
        grid.columns = 2
        grid.add_theme_constant_override("h_separation", 10)
        grid.add_theme_constant_override("v_separation", 10)
        library_dynamic.add_child(grid)
        var shown: int = LibraryRules.visible_count(results.size(), library_pages)
        for i in range(shown):
            grid.add_child(_library_tile(results[i], ctx))
        var hidden: int = LibraryRules.hidden_count(results.size(), library_pages)
        if hidden > 0:
            library_dynamic.add_child(_button("SHOW MORE  (%d MORE)" % hidden, func():
                library_pages += 1
                _library_refresh()
            , _theme_color(), 56))
        elif library_filter == "ALL" and library_query.strip_edges() == "" and LibraryRules.coming_soon(GAMES.size()) > 0:
            library_dynamic.add_child(_library_soon_card())
    if is_instance_valid(lobby_scroll):
        lobby_scroll.set_deferred("scroll_vertical", keep_scroll)


func _library_tile(g: Dictionary, ctx: Dictionary) -> PanelContainer:
    var id: String = str(g.id)
    var completed: int = int((ctx["completed"] as Dictionary).get(id, 0))
    var max_level: int = LevelData.max_level(id)
    var current_level: int = clampi(completed + 1, 1, max_level)
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var style := _fantasy_game_card_style()
    style.set_content_margin_all(8)
    card.add_theme_stylebox_override("panel", style)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 4)
    card.add_child(col)

    var tile := TextureButton.new()
    tile.texture_normal = load("res://assets/lobby/tile_%s.png" % id)
    tile.texture_hover = tile.texture_normal
    tile.texture_pressed = tile.texture_normal
    tile.ignore_texture_size = true
    tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    var tile_width: float = (get_viewport_rect().size.x - 48.0 - 10.0) / 2.0 - 16.0
    tile.custom_minimum_size = Vector2(0, maxf(60.0, tile_width * 186.0 / 420.0))
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.mouse_filter = Control.MOUSE_FILTER_PASS
    tile.pressed.connect(func():
        _play_sound(SFX_TAP)
        library_game_page(id)
    )
    col.add_child(tile)
    if LibraryRules.new_ids(GAMES).has(id):
        var badge := Label.new()
        badge.text = " NEW "
        badge.position = Vector2(8, 6)
        badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        badge.add_theme_font_size_override("font_size", TextSize.px(13))
        badge.add_theme_color_override("font_color", Color("#ffffff"))
        var badge_style := StyleBoxFlat.new()
        badge_style.bg_color = Color("#ff4f9a")
        badge_style.border_color = Color("#ffe39c")
        badge_style.set_border_width_all(2)
        badge_style.set_corner_radius_all(8)
        badge.add_theme_stylebox_override("normal", badge_style)
        tile.add_child(badge)

    var name_label := Label.new()
    name_label.text = str(g.title)
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.add_theme_font_size_override("font_size", TextSize.px(19))
    name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    col.add_child(name_label)
    var genre := Label.new()
    genre.text = str(g.genre)
    genre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    genre.add_theme_font_size_override("font_size", TextSize.px(13))
    genre.add_theme_color_override("font_color", _menu_accent_text(g.color))
    col.add_child(genre)
    var earned: int = clampi(int(best_stars.get(id, 0)), 0, 3)
    var level_label := Label.new()
    level_label.text = "LEVEL %d / %d   %s%s" % [current_level, max_level, "★".repeat(earned), "☆".repeat(3 - earned)]
    if not _game_owned(id):
        level_label.text = "LOCKED  •  %d COINS" % Economy.GAME_PRICE
        tile.add_child(_lock_badge())
    level_label.add_theme_font_size_override("font_size", TextSize.px(14))
    level_label.add_theme_color_override("font_color", Color("#ffe29e"))
    col.add_child(level_label)
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = float(maxi(max_level, 1))
    bar.value = float(mini(completed, max_level))
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 9)
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#17213b")
    track.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("background", track)
    var fill := StyleBoxFlat.new()
    fill.bg_color = g.color
    fill.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("fill", fill)
    col.add_child(bar)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 6)
    col.add_child(actions)
    var is_favorite: bool = bool(favorite_games.get(id, false))
    var heart := _button("♥" if is_favorite else "♡", func(): _toggle_game_favorite(id), FantasyTheme.PURPLE, 56)
    heart.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    heart.custom_minimum_size = Vector2(60, 56)
    heart.add_theme_font_size_override("font_size", TextSize.px(24))
    actions.add_child(heart)
    var play := _button("▶ PLAY", func(): launch(id), FantasyTheme.BLUE, 56)
    if not _game_owned(id):
        play.text = "UNLOCK"
        play.name = "Unlock_" + id
    play.custom_minimum_size = Vector2(0, 56)
    play.add_theme_font_size_override("font_size", TextSize.px(18))
    actions.add_child(play)
    return card


func _library_soon_card() -> PanelContainer:
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    card.add_child(row)
    var pic := TextureRect.new()
    pic.texture = TILE_SOON
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    pic.custom_minimum_size = Vector2(150, 67)
    pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(pic)
    var text := Label.new()
    text.text = "%d MORE GAMES ARE COMING TO MINIVERSE!\nNew adventures arrive in updates." % LibraryRules.coming_soon(GAMES.size())
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.add_theme_font_size_override("font_size", TextSize.px(16))
    text.add_theme_color_override("font_color", Color("#e4eaff"))
    row.add_child(text)
    return card


# One game's page: the full illustrated card, then the player's progress in it.
func library_game_page(id: String) -> void:
    var g: Dictionary = _game_data(id)
    if g.is_empty():
        library()
        return
    current_tab = "games"
    library_detail_id = id
    _shell()
    content.add_child(_menu_button("BACK TO LIBRARY", library, PANEL2, "back"))
    content.add_child(_game_card(g, true))
    if not _game_owned(id):
        _locked_game_section(id)
        return
    var completed: int = int(Difficulty.completed_map().get(id, 0))
    var max_level: int = LevelData.max_level(id)
    var progress: String = "Levels cleared: %d / %d\nCurrent level: %d" % [mini(completed, max_level), max_level, Difficulty.level(id)]
    progress += "\nRounds played: %d" % int(game_play_counts.get(id, 0))
    var choose := _button("CHOOSE LEVEL", func(): level_picker_page(id), ACCENT, 64)
    choose.name = "ChooseLevelButton"
    content.add_child(choose)
    _card("YOUR PROGRESS", progress)
    content.add_child(_button("LEVEL RECORDS", level_records_page, _theme_color(), 52))


# How to get a game that is for sale: on its own for coins, or in its pack with 3 others.
func _locked_game_section(id: String) -> void:
    var pack: Dictionary = Economy.game_pack(id)
    var others: Array = []
    for unlock in pack.get("unlocks", []):
        if str(unlock["id"]) != id:
            others.append(_game_name(str(unlock["id"])))
    var text: String = "Unlock %s for %d coins. You have %d." % [_game_name(id), Economy.GAME_PRICE, coins]
    if others.size() == 3:
        text += "\nOr get the %s: %s, %s and %s come with it." % [str(pack["name"]), others[0], others[1], others[2]]
    _card("THIS GAME IS LOCKED", text)
    if not pack.is_empty():
        _home_section_title("GET IT IN A PACK")
        _store_product_card(pack, "game")


# Phase 60: every level with its stars. Cleared levels and the current one can be played; later ones are locked.
func level_picker_page(id: String) -> void:
    var g: Dictionary = _game_data(id)
    if g.is_empty() or not _game_owned(id):
        library_game_page(id)
        return
    current_tab = "games"
    _shell()
    var current: int = Difficulty.level(id)
    var max_level: int = LevelData.max_level(id)
    var total_stars := 0
    for n in range(1, max_level + 1):
        total_stars += clampi(_level_stat(level_stars, id, str(n)), 0, 3)
    content.add_child(_menu_button("BACK TO %s" % str(g.title).to_upper(), func(): library_game_page(id), PANEL2, "back"))
    _heading(str(g.title), "★ %d / %d stars  •  Level %d of %d\nReplay any unlocked level to earn more stars." % [total_stars, max_level * 3, current, max_level])
    var grid := GridContainer.new()
    grid.name = "LevelGrid"
    grid.columns = 5
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 12)
    content.add_child(grid)
    var current_button: Button
    for n in range(1, max_level + 1):
        var button := _level_button(id, n, current)
        grid.add_child(button)
        if n == current:
            current_button = button
    _show_level_button(current_button)


func _level_button(id: String, n: int, current: int) -> Button:
    var stars: int = clampi(_level_stat(level_stars, id, str(n)), 0, 3)
    var color: Color = FantasyTheme.OFF if n > current else (Color("#36e58a") if n == current else PANEL2)
    var button := _button(str(n), func(): _play_level(id, n), color, 100)
    button.name = "Level_%d" % n
    button.custom_minimum_size = Vector2(0, 124)
    button.add_theme_font_size_override("font_size", TextSize.px(26))
    if n > current:
        button.disabled = true
        button.add_theme_stylebox_override("disabled", _lobby_button_style(color))
        button.add_theme_color_override("font_disabled_color", Color("#b9b0e0"))
        button.icon = preload("res://assets/ui/earn_lock.png")
        button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
        button.add_theme_constant_override("icon_max_width", 24)
        button.add_theme_constant_override("h_separation", 0)
    elif n == current and stars == 0:
        button.text += "\nPLAY"
    else:
        button.text += "\n" + "★".repeat(stars) + "☆".repeat(3 - stars)
        if n == current:
            button.text += "\nPLAY"
    return button


# Scrolls to the current level once the page has its real size.
func _show_level_button(button: Button) -> void:
    for i in range(2):
        await get_tree().process_frame
    if is_instance_valid(button) and button.is_inside_tree() and lobby_scroll.is_ancestor_of(button):
        lobby_scroll.ensure_control_visible(button)


func _library_collection_section() -> void:
    _heading("YOUR COLLECTION", "Rewards, mastery and achievements")
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    var entries: Array = [
        ["LEVEL RECORDS", level_records_page, _theme_color()],
        ["COLLECTION  %d/%d" % [_discovered_game_count(), GAMES.size()], game_collection_page, _theme_color()],
        ["MASTERY  (%d)" % _mastery_claimable_count(), game_mastery_page, Color("#344a76")],
        ["ACHIEVEMENTS  (%d)" % _game_achievements_ready(), func(): _select_achievement_game(""), Color("#344a76")],
    ]
    for entry in entries:
        var b := _button(str(entry[0]), entry[1], entry[2], 56)
        b.add_theme_font_size_override("font_size", TextSize.px(16))
        grid.add_child(b)


func _earn_soon_card(title: String, body: String) -> PanelContainer:
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    card.add_child(row)
    var pic := TextureRect.new()
    pic.texture = TILE_SOON
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    pic.custom_minimum_size = Vector2(130, 58)
    pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(pic)
    var text := Label.new()
    text.text = "%s\n%s" % [title, body]
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.add_theme_font_size_override("font_size", TextSize.px(16))
    text.add_theme_color_override("font_color", Color("#e4eaff"))
    row.add_child(text)
    content.add_child(card)
    return card


func events():
    current_tab = "rewards"
    _shell()
    _earn_back_button()
    _heading("Events", "Daily Dash is live. More events arrive in updates.")
    var feature: Dictionary = _daily_feature()
    var featured_id: String = str(feature["id"])
    var dash := PanelContainer.new()
    dash.add_theme_stylebox_override("panel", _fantasy_game_card_style())
    content.add_child(dash)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    dash.add_child(col)
    var dash_title := Label.new()
    dash_title.text = "DAILY DASH"
    dash_title.add_theme_font_size_override("font_size", TextSize.px(22))
    dash_title.add_theme_color_override("font_color", FantasyTheme.GOLD)
    col.add_child(dash_title)
    var art := TextureRect.new()
    art.texture = load("res://assets/lobby/tile_%s.png" % featured_id)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size = Vector2(0, maxf(80.0, (get_viewport_rect().size.x - 80.0) * 186.0 / 420.0))
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(art)
    var info := Label.new()
    info.text = _daily_feature_description()
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_font_size_override("font_size", TextSize.px(17))
    info.add_theme_color_override("font_color", Color("#e4eaff"))
    col.add_child(info)
    content.add_child(_button("PLAY TODAY'S FEATURED GAME", _daily_challenge, Color("#fbbf24"), 56))
    content.add_child(_menu_button("DAILY GAME HISTORY", daily_game_history, PANEL2, "events"))
    _home_section_title("COMING SOON")
    _earn_soon_card("MINIVERSE CUP", "Weekly score competitions between mini-games, once online play is added.")
    _earn_soon_card("MINIVERSE FESTIVAL", "Seasonal themes, cosmetic rewards and special games.")
    _earn_back_button()

const ACHIEVEMENT_INFO = Economy.ACHIEVEMENT_INFO

func _achievement_unlocked(id: String) -> bool:
    for item in ACHIEVEMENT_INFO:
        if str(item["id"]) == id:
            return _goal_met(item)
    return false


func _award_achievements() -> void:
    achievement_new.clear()
    for item in ACHIEVEMENT_INFO:
        var id: String = str(item["id"])
        if not achievement_claimed.has(id) and _achievement_unlocked(id):
            achievement_claimed[id] = true
            coins += int(item["coins"])
            xp += int(item["xp"])
            achievement_new.append(str(item["title"]))
    level = _level_from_xp(xp)

func _earn_set_achievement_filter(filter: String) -> void:
    earn_achievement_filter = filter
    earn_achievement_pages = 1
    achievements()


func _earn_achievement_row(item: Dictionary, unlocked: bool) -> PanelContainer:
    var panel := PanelContainer.new()
    var style: StyleBoxFlat = FantasyTheme.panel_style()
    if unlocked:
        style.border_color = FantasyTheme.CYAN
        style.bg_color = Color(FantasyTheme.READY, FantasyTheme.SOLID)
    else:
        style.border_color = FantasyTheme.DIM
        style.bg_color = Color(FantasyTheme.DONE, FantasyTheme.SOLID)
    panel.add_theme_stylebox_override("panel", style)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    panel.add_child(row)
    var icon := TextureRect.new()
    icon.texture = preload("res://assets/ui/achievement_badge.png") if unlocked else load("res://assets/ui/earn_lock.png")
    icon.custom_minimum_size = Vector2(52, 52)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = Color.WHITE if unlocked else Color(1, 1, 1, 0.8)
    row.add_child(icon)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 3)
    row.add_child(col)
    var title := Label.new()
    title.text = str(item["title"])
    title.add_theme_font_size_override("font_size", TextSize.px(20))
    title.add_theme_color_override("font_color", FantasyTheme.CYAN if unlocked else FantasyTheme.GOLD)
    col.add_child(title)
    var desc := Label.new()
    desc.text = str(item["desc"])
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.add_theme_font_size_override("font_size", TextSize.px(15))
    desc.add_theme_color_override("font_color", Color("#e4eaff"))
    col.add_child(desc)
    if not unlocked:
        _goal_progress(col, _goal_stat(str(item["stat"])), int(item["goal"]))
    col.add_child(_earn_reward_row(int(item["coins"]), int(item["xp"])))
    return panel


# "7 / 10" and a progress bar.
func _goal_progress(column: VBoxContainer, current: int, goal: int) -> void:
    column.add_child(_pf_text("%d / %d" % [mini(current, goal), goal], 15, Color("#ffe39c")))
    var bar := _pf_progress(current, goal, Color("#fbbf24"))
    bar.name = "AchievementProgress%d" % column.get_instance_id()
    column.add_child(bar)


# Switches between the MiniVerse achievements and each game's achievements.
func _achievement_tabs(games_selected: bool) -> void:
    var tabs := HBoxContainer.new()
    tabs.add_theme_constant_override("separation", 8)
    content.add_child(tabs)
    var ready: int = _game_achievements_ready()
    var main_tab := _button("MINIVERSE", achievements, Color("#344a76") if games_selected else Color("#fbbf24"), 52)
    main_tab.name = "AchievementTabMain"
    tabs.add_child(main_tab)
    var games_tab := _button("BY GAME (%d READY)" % ready if ready > 0 else "BY GAME", func(): _select_achievement_game(""), Color("#fbbf24") if games_selected else Color("#344a76"), 52)
    games_tab.name = "AchievementTabGames"
    tabs.add_child(games_tab)
    for tab in [main_tab, games_tab]:
        tab.add_theme_font_size_override("font_size", TextSize.px(16))


func achievements() -> void:
    current_tab = "rewards"
    achievement_update_notice = ""
    _shell()
    _earn_back_button()
    _heading("Achievements", "Clear new levels, earn stars and try more games. These rewards are added for you.")
    _achievement_tabs(false)
    var total: int = ACHIEVEMENT_INFO.size()
    var earned: int = _earn_achievements_unlocked()
    _fantasy_reward_card("YOUR PROGRESS", "%d levels cleared  •  %d with 3 stars  •  Won in %d / %d games" % [_total_levels_cleared(), _goal_stat("three_star"), _goal_stat("games_won"), GAMES.size()])
    _earn_strip("UNLOCKED", earned, total, Color("#fbbf24"))
    var filters := HBoxContainer.new()
    filters.add_theme_constant_override("separation", 6)
    content.add_child(filters)
    for filter_name in EarnRules.ACHIEVEMENT_FILTERS:
        var chosen: String = str(filter_name)
        var chip := _button(EarnRules.filter_label(chosen, earned, total), func(): _earn_set_achievement_filter(chosen), Color("#fbbf24") if earn_achievement_filter == chosen else Color("#344a76"), 44)
        chip.custom_minimum_size = Vector2(0, 46)
        chip.add_theme_font_size_override("font_size", TextSize.px(14))
        filters.add_child(chip)
    var shown_items: Array[Dictionary] = []
    for item in ACHIEVEMENT_INFO:
        if EarnRules.filter_matches(achievement_claimed.has(str(item["id"])), earn_achievement_filter):
            shown_items.append(item)
    if shown_items.is_empty():
        _fantasy_reward_card("NOTHING HERE YET", "Play a few rounds and your achievements will show up here.")
    var shown_count: int = EarnRules.visible_count(shown_items.size(), earn_achievement_pages)
    for i in range(shown_count):
        content.add_child(_earn_achievement_row(shown_items[i], achievement_claimed.has(str(shown_items[i]["id"]))))
    if shown_count < shown_items.size():
        content.add_child(_button("SHOW MORE  (%d MORE)" % (shown_items.size() - shown_count), func():
            earn_achievement_pages += 1
            achievements()
        , PANEL2, 52))
    elif earn_achievement_filter != "LOCKED":
        var earlier: Array[String] = []
        for retired_id in Economy.RETIRED_ACHIEVEMENTS:
            if bool(achievement_claimed.get(retired_id, false)):
                earlier.append(str(Economy.RETIRED_ACHIEVEMENTS[retired_id]))
        if not earlier.is_empty():
            _fantasy_reward_card("EARLIER ACHIEVEMENTS", "You earned these before the goals changed: " + ", ".join(earlier) + ".")
    _earn_back_button()


# ---------------------------------------------------------------------------------------------
# Phase 43: Settings, in four tabs: General (sound, volume, haptics, reduce motion, how-to-play),
# Look (menu background and layout), Data (resets) and About (version, legal, credits).
# Rules: scripts/settings_rules.gd.
# ---------------------------------------------------------------------------------------------
func _apply_audio() -> void:
    AudioServer.set_bus_volume_db(0, SettingsRules.volume_db(master_volume))
    AudioServer.set_bus_mute(0, master_volume <= 0)


func _haptic(milliseconds: int) -> void:
    if haptics_enabled and OS.has_feature("mobile"):
        Input.vibrate_handheld(milliseconds)


func _settings_page(section: String) -> void:
    settings_section = section
    settings_picker_pages = 1
    settings()


func _settings_toggle(option: String) -> void:
    match option:
        "banner_animation":
            banner_animation_enabled = not banner_animation_enabled
        "glow":
            show_background_glow = not show_background_glow
        "compact":
            compact_menus = not compact_menus
        "tagline":
            show_header_tagline = not show_header_tagline
        "sound":
            sound_enabled = not sound_enabled
        "music":
            music_enabled = not music_enabled
            music.set_enabled(music_enabled)
        "haptics":
            haptics_enabled = not haptics_enabled
        "reduce_motion":
            reduce_motion = not reduce_motion
    _save()
    settings()


func _toggle_sound() -> void:
    _settings_toggle("sound")


func _settings_change_volume(delta: int) -> void:
    master_volume = SettingsRules.step_volume(master_volume, delta)
    _apply_audio()
    _save()
    settings()


func settings():
    _shell()
    var banner := TextureRect.new()
    banner.texture = SETTINGS_BANNER
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner.custom_minimum_size = Vector2(0, maxf(90.0, (get_viewport_rect().size.x - 48.0) * 260.0 / 960.0))
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(banner)
    if settings_notice != "":
        var note := PanelContainer.new()
        var note_style := _fantasy_game_card_style()
        note_style.border_color = FantasyTheme.CYAN
        note.add_theme_stylebox_override("panel", note_style)
        var note_label := Label.new()
        note_label.text = settings_notice
        note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        note_label.add_theme_font_size_override("font_size", TextSize.px(19))
        note_label.add_theme_color_override("font_color", Color("#e4eaff"))
        note.add_child(note_label)
        content.add_child(note)
        settings_notice = ""
    var back: String = SettingsRules.back_target(settings_section)
    if back != "":
        content.add_child(_menu_button("BACK TO SETTINGS", func(): _settings_page(back), PANEL2, "back"))
        match settings_section:
            "backgrounds":
                _settings_backgrounds_page()
            "tutorials":
                _heading("How to Play", "Choose a game to review its instructions.")
                var tutorial_caption := func(_id: String) -> String:
                    return "HOW TO PLAY"
                var tutorial_pick := func(id: String):
                    _replay_tutorial(id)
                _settings_game_picker(tutorial_caption, tutorial_pick)
            "reset_one":
                _heading("Reset One Game", "Choose the game whose levels you want to start again.")
                var reset_caption := func(id: String) -> String:
                    return "LEVEL %d" % Difficulty.level(id)
                var reset_pick := func(id: String):
                    settings_target_game = id
                    _settings_page("confirm_reset_one")
                _settings_game_picker(reset_caption, reset_pick)
            "confirm_reset_one":
                _settings_confirm_reset_one()
        return
    _settings_tabs()
    match SettingsRules.tab_for(settings_section):
        "general":
            _settings_general_tab()
        "look":
            _settings_look_tab()
        "data":
            _settings_data_tab()
        "about":
            _settings_about_tab()


func _settings_tabs() -> void:
    var active: String = SettingsRules.tab_for(settings_section)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    content.add_child(row)
    for tab in SettingsRules.TABS:
        var key: String = str(tab)
        var tab_button := _button(SettingsRules.tab_label(key), func(): _settings_page(key), _theme_color() if key == active else PANEL2, 52)
        tab_button.custom_minimum_size = Vector2(0, 54)
        tab_button.add_theme_font_size_override("font_size", TextSize.px(17))
        row.add_child(tab_button)


func _settings_row_panel() -> HBoxContainer:
    var panel := PanelContainer.new()
    var style := _fantasy_game_card_style()
    style.set_content_margin_all(10)
    panel.add_theme_stylebox_override("panel", style)
    content.add_child(panel)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    panel.add_child(row)
    return row


func _settings_row_text(row: HBoxContainer, title: String, description: String) -> void:
    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    text.add_theme_constant_override("separation", 2)
    row.add_child(text)
    var title_label := Label.new()
    title_label.text = title
    title_label.add_theme_font_size_override("font_size", TextSize.px(19))
    title_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    text.add_child(title_label)
    if description != "":
        var detail := Label.new()
        detail.text = description
        detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        detail.add_theme_font_size_override("font_size", TextSize.px(14))
        detail.add_theme_color_override("font_color", Color("#e4eaff"))
        text.add_child(detail)


func _settings_toggle_row(title: String, description: String, value: bool, option: String) -> void:
    var row: HBoxContainer = _settings_row_panel()
    _settings_row_text(row, title, description)
    var switch_button := _button("ON" if value else "OFF", func(): _settings_toggle(option), Color("#36e58a") if value else Color("#4a4f78"), 56)
    switch_button.custom_minimum_size = Vector2(96, 56)
    switch_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    switch_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    switch_button.add_theme_font_size_override("font_size", TextSize.px(18))
    row.add_child(switch_button)


func _settings_action_row(title: String, description: String, button_text: String, action: Callable, color: Color) -> void:
    var row: HBoxContainer = _settings_row_panel()
    _settings_row_text(row, title, description)
    var action_button := _button(button_text, action, color, 56)
    action_button.custom_minimum_size = Vector2(150, 56)
    action_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    action_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    action_button.add_theme_font_size_override("font_size", TextSize.px(16))
    row.add_child(action_button)


func _settings_general_tab() -> void:
    _home_section_title("SOUND & FEEL")
    _settings_toggle_row("SOUND EFFECTS", "Game and menu sounds.", sound_enabled, "sound")
    _settings_toggle_row("MUSIC", "Background music in menus and games.", music_enabled, "music")
    var volume_row: HBoxContainer = _settings_row_panel()
    _settings_row_text(volume_row, "VOLUME", "Overall loudness.")
    var minus := _button("-", func(): _settings_change_volume(-SettingsRules.VOLUME_STEP), Color("#344a76"), 56)
    minus.custom_minimum_size = Vector2(60, 56)
    minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    volume_row.add_child(minus)
    var volume_label := Label.new()
    volume_label.text = "%d%%" % master_volume
    volume_label.custom_minimum_size = Vector2(64, 0)
    volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    volume_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    volume_label.add_theme_font_size_override("font_size", TextSize.px(19))
    volume_label.add_theme_color_override("font_color", Color("#ffe29e"))
    volume_row.add_child(volume_label)
    var plus := _button("+", func(): _settings_change_volume(SettingsRules.VOLUME_STEP), Color("#344a76"), 56)
    plus.custom_minimum_size = Vector2(60, 56)
    plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    volume_row.add_child(plus)
    _settings_toggle_row("HAPTICS", "A short vibration on taps and wins (phones and tablets).", haptics_enabled, "haptics")
    _settings_toggle_row("REDUCE MOTION", "No victory effects or sparkles. Theme scenes, backgrounds, avatars and banners stay still.", reduce_motion, "reduce_motion")
    _home_section_title("HELP")
    _settings_action_row("HOW TO PLAY", "Review the instructions for any game.", "OPEN", func(): _settings_page("tutorials"), Color("#344a9b"))


func _settings_look_tab() -> void:
    _home_section_title("MENU LOOK")
    _settings_action_row("MENU BACKGROUND", "Now: %s" % _background_name(), "CHANGE", func(): _settings_page("backgrounds"), _theme_color())
    _settings_toggle_row("BACKGROUND GLOW", "Soft corner lighting behind menus.", show_background_glow, "glow")
    _settings_toggle_row("COMPACT MENUS", "Smaller gaps, so more fits on screen.", compact_menus, "compact")
    _settings_toggle_row("ANIMATED BANNER", "Moving banners and decorations move. The edge of your Home card glows softly.", banner_animation_enabled, "banner_animation")
    _settings_toggle_row("HEADER TAGLINE", "The slogan under the logo.", show_header_tagline, "tagline")
    _home_section_title("YOUR STYLE")
    var shortcuts := HBoxContainer.new()
    shortcuts.add_theme_constant_override("separation", 8)
    content.add_child(shortcuts)
    var shop_button := _button("COSMETIC SHOP", func(): _open_shop_category("home"), Color("#344a9b"), 56)
    shop_button.add_theme_font_size_override("font_size", TextSize.px(17))
    shortcuts.add_child(shop_button)
    var profile_button := _button("MY PROFILE", func(): _open_profile_section("customize"), Color("#344a9b"), 56)
    profile_button.add_theme_font_size_override("font_size", TextSize.px(17))
    shortcuts.add_child(profile_button)


func _settings_backgrounds_page() -> void:
    _heading("Menu Backgrounds", "Each one tints your theme's scene and adds its own scenery behind your menus. Premium ones move.")
    if cosmetic_unlock_message != "":
        _card("CUSTOMIZATION", cosmetic_unlock_message)
    var grid := _pf_grid()
    for item in MENU_BACKGROUNDS:
        var id: String = str(item["id"])
        var state: String = ProfileRules.cosmetic_state(_cosmetic_owned("background", item), equipped_background == id)
        var chosen: String = id
        var press_cb: Callable = func(): _equip_background(chosen)
        grid.add_child(_pf_cosmetic_card({"id": id, "title": str(item["name"]), "desc": str(item["description"]),
            "preview": _background_sample(id), "wide": true, "preview_kind": "background", "preview_from": "settings",
            "on_press": press_cb, "color": Color(str(item["color"])).lightened(0.24)}.merged(_item_unlock_spec(item, state))))


func _settings_data_tab() -> void:
    _home_section_title("YOUR SAVE")
    _card("SAVED ON THIS DEVICE", "Progress saves automatically after every round. Resetting levels keeps your coins, XP and cosmetics.")
    _settings_action_row("RESET ONE GAME", "Start one game's levels again.", "CHOOSE", func(): _settings_page("reset_one"), Color("#344a9b"))
    _settings_action_row("RESET ALL LEVELS", "Every game returns to Level 1.", "RESET", _confirm_reset_levels, Color("#f9738f"))
    _home_section_title("DANGER ZONE")
    _settings_action_row("ERASE EVERYTHING", "Deletes all progress on this device. This cannot be undone.", "ERASE", _confirm_reset_progress, Color("#f9738f"))


func _settings_about_tab() -> void:
    var logo := TextureRect.new()
    logo.texture = LOGO_WORDMARK
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.custom_minimum_size = Vector2(0, 80)
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(logo)
    var version: String = str(ProjectSettings.get_setting("application/config/version", "dev"))
    var about := Label.new()
    about.text = "Version %s\n%d games, made by NLan Mobile Studios" % [version, GAMES.size()]
    about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    about.add_theme_font_size_override("font_size", TextSize.px(18))
    about.add_theme_color_override("font_color", Color("#ffe29e"))
    content.add_child(about)
    _home_section_title("PURCHASES")
    _settings_action_row("RESTORE PURCHASES", settings_message if settings_message != "" else "Bring back one-time purchases on a new phone. Never charges you.", "RESTORE", func(): _restore_purchases("settings"), Color("#344a9b"))
    _home_section_title("LEGAL")
    _settings_action_row("PRIVACY POLICY", "How your data is handled.", "OPEN", func(): _open_legal(PRIVACY_URL, "Privacy Policy"), Color("#344a9b"))
    _settings_action_row("TERMS OF SERVICE", "The rules for using MiniVerse.", "OPEN", func(): _open_legal(TERMS_URL, "Terms of Service"), Color("#344a9b"))
    _card("CREDITS", "MiniVerse is made by NLan Mobile Studios. Built with the Godot Engine.")


func _open_legal(url: String, document: String) -> void:
    if url == "":
        settings_notice = "The %s link will be added before release." % document
        settings()
    else:
        OS.shell_open(url)


# A paged 2-column list of every game, for pickers that must still work with 50 games.
func _settings_game_picker(caption_for: Callable, pick: Callable) -> void:
    var ordered: Array = LibraryRules.browse(GAMES, "ALL", "", "A-Z", _library_context())
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    content.add_child(grid)
    var shown: int = LibraryRules.visible_count(ordered.size(), settings_picker_pages)
    var tile_width: float = (get_viewport_rect().size.x - 48.0 - 10.0) / 2.0 - 16.0
    for i in range(shown):
        var g: Dictionary = ordered[i]
        var id: String = str(g.id)
        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var style := _fantasy_game_card_style()
        style.set_content_margin_all(8)
        card.add_theme_stylebox_override("panel", style)
        grid.add_child(card)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 3)
        card.add_child(col)
        var tile := TextureButton.new()
        tile.texture_normal = load("res://assets/lobby/tile_%s.png" % id)
        tile.texture_hover = tile.texture_normal
        tile.texture_pressed = tile.texture_normal
        tile.ignore_texture_size = true
        tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        tile.custom_minimum_size = Vector2(0, maxf(60.0, tile_width * 186.0 / 420.0))
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.mouse_filter = Control.MOUSE_FILTER_PASS
        tile.pressed.connect(func():
            _play_sound(SFX_TAP)
            pick.call(id)
        )
        col.add_child(tile)
        var name_label := Label.new()
        name_label.text = str(g.title)
        name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        name_label.add_theme_font_size_override("font_size", TextSize.px(17))
        name_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
        col.add_child(name_label)
        var caption := Label.new()
        caption.text = str(caption_for.call(id))
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.add_theme_font_size_override("font_size", TextSize.px(13))
        caption.add_theme_color_override("font_color", MUTED)
        col.add_child(caption)
    if shown < ordered.size():
        content.add_child(_button("SHOW MORE  (%d MORE)" % (ordered.size() - shown), func():
            settings_picker_pages += 1
            settings()
        , _theme_color(), 56))


func _settings_confirm_reset_one() -> void:
    var g: Dictionary = _game_data(settings_target_game)
    if g.is_empty():
        _settings_page("reset_one")
        return
    _heading("Reset %s?" % str(g.title), "Its levels return to Level 1 and its stars are cleared. Coins, XP and your other games stay as they are.")
    var id: String = settings_target_game
    content.add_child(_button("YES, RESET %s" % str(g.title).to_upper(), func(): _reset_game_level(id), Color("#f9738f")))
    content.add_child(_button("CANCEL", func(): _settings_page("reset_one"), PANEL2))


func _replay_tutorial(id: String) -> void:
    seen_tutorials.erase(id)
    _save()
    launch(id)


func _tutorial_menu() -> void:
    _settings_page("tutorials")


func _reset_level_menu() -> void:
    _settings_page("reset_one")


func _reset_game_level(id: String) -> void:
    Difficulty.reset_game(id)
    best_stars.erase(id)
    _save()
    settings_notice = "%s was reset to Level 1." % _game_name(id)
    settings_section = "data"
    settings()


func _confirm_reset_levels() -> void:
    _shell()
    _heading("Reset All Levels?", "Every game returns to Level 1, and each game's best star rating is cleared. Coins, XP, cosmetics, high scores, achievements, titles and badges stay. Levels you already cleared still count towards your goals.")
    content.add_child(_button("YES, RESET ALL LEVELS", _reset_all_levels, Color("#f9738f")))
    content.add_child(_button("CANCEL", settings, PANEL2))


func _reset_all_levels() -> void:
    Difficulty.reset_all()
    best_stars.clear()
    _save()
    settings_notice = "All game levels were reset to Level 1."
    settings_section = "data"
    settings()


func _confirm_reset_progress() -> void:
    _shell()
    _heading("Erase Everything?", "This clears coins, XP, scores, stars, game levels, cosmetics, favorites and rewards on this device. Games and looks bought with real money stay, but games bought with coins, and coins from packs, are erased. It cannot be undone.")
    content.add_child(_button("YES, ERASE EVERYTHING", reset_progress, Color("#f9738f")))
    content.add_child(_button("CANCEL", settings, PANEL2))


func reset_progress():
    coins = 0
    xp = 0
    level = 1
    last_rewarded_level = 1
    level_up_notice = ""
    best_scores = {}
    best_stars = {}
    # Per-level records were previously left behind by a reset.
    level_records = {}
    level_rounds = {}
    level_wins = {}
    level_stars = {}
    recent_games.clear()
    seen_tutorials.clear()
    achievement_claimed.clear()
    game_play_counts.clear()
    game_win_counts.clear()
    total_games_played = 0
    total_wins = 0
    achievement_new.clear()
    owned_themes = {"classic": true}
    equipped_theme = "classic"
    owned_avatars = {"star": true}
    equipped_avatar = "star"
    owned_effects = {"classic": true}
    equipped_effect = "classic"
    login_last_claim = ""
    login_streak = 0
    login_total_claims = 0
    login_notice = ""
    equipped_title = "explorer"
    mission_day = ""
    mission_progress = {}
    mission_claimed = {}
    mission_notice = ""
    shop_message = ""
    # Phase 43: a full erase also clears everything else that is progress (it used to leave these behind).
    favorite_games = {}
    replay_milestones_claimed = {}
    discovery_rewards_claimed = {}
    collection_milestones_claimed = {}
    mastery_rewards_claimed = {}
    game_achievement_claimed = {}
    earned_titles = {}
    earned_badges = {}
    game_goal_notice = ""
    mastery_rank_notice = ""
    new_song_notice = ""
    title_earned_notice = ""
    achievement_update_notice = ""
    cosmetic_rewards_claimed = {}
    owned_avatar_frames = {"classic": true}
    equipped_avatar_frame = "classic"
    equipped_profile_badge = "rookie"
    owned_backgrounds = {}
    owned_banners = {}
    owned_name_styles = {}
    owned_banner_decorations = {}
    equipped_background = "midnight"
    equipped_banner = "starlight"
    equipped_banner_decoration = "sparkles"
    equipped_name_style = "classic"
    showcased_badge = "none"
    showcased_game = "none"
    custom_player_name = "Player"
    custom_player_motto = "Small games. Big fun."
    daily_feature_reward_day = ""
    daily_feature_history = {}
    daily_bonus_progress = 0
    daily_bonus_claimed = false
    weekly_progress = {}
    weekly_claimed = {}
    weekly_games = {}
    challenge_streak = 0
    challenge_streak_last_day = ""
    cosmetic_earned_notice = ""
    replay_reward_note = ""
    # Games bought with coins are erased with the coins. Games and looks bought with real money are never erased.
    owned_games = {}
    game_notice = ""
    # Looks bought with real money are never erased.
    _grant_purchased_looks()
    Difficulty.reset_all()
    _save()
    # A deliberate full reset must not leave recoverable copies of the erased progress.
    var sv_reset_dir := DirAccess.open("user://")
    if sv_reset_dir != null:
        for sv_old in ["miniverse_save.json.bak", "miniverse_save.pre_v2.json", "miniverse_save.json.tmp"]:
            if sv_reset_dir.file_exists(sv_old):
                sv_reset_dir.remove(sv_old)
    settings_notice = "Everything was erased. Welcome back to the start!"
    settings_section = "data"
    settings()

func _random_game():
    var choices: Array = GAMES.filter(func(g): return _game_owned(str(g.id)))
    launch(str(choices[rng.randi_range(0, choices.size()-1)].id))

func launch(id: String):
    # 73.0: a game that is for sale opens its page, where it can be bought.
    if not _game_owned(id):
        library_game_page(id)
        return
    if game_id != id:
        Difficulty.clear_retry_level(game_id)
    _play_sound(SFX_START)
    game_id = id
    recent_games.erase(id)
    recent_games.push_front(id)
    while recent_games.size() > 3:
        recent_games.pop_back()
    _save()
    match id:
        "fast": _play_fast()
        "merge": _play_merge()
        "stack": _play_stack()
        "memory": _play_memory()
        "whack": _play_whack()
        "sort": _play_sort()
        "snake": _play_snake()
        "dots": _play_dots()
        "hopper": _play_hopper()
        "rhythm": _play_rhythm()
        "dodge": _play_dodge()
        "slide": _play_slide()
        "fruit": _play_fruit()
        "bubble": _play_bubble()
        "runner": _play_runner()
        "gems": _play_gems()
        "forge": _play_forge()
        _:
            if GameRegistry.has(id):
                _play_registry(id)
    if not bool(seen_tutorials.get(id, false)):
        _show_tutorial(id)

func _show_tutorial(id: String) -> void:
    _close_tutorial_overlay()
    # Freeze gameplay until the player closes the tutorial.
    if is_instance_valid(game_root):
        game_root.process_mode = Node.PROCESS_MODE_DISABLED
    var panel = TutorialPanel.new()
    panel.z_index = 100
    tutorial_overlay = panel
    add_child(panel)
    var art_path := "res://assets/lobby/wide_card_%s.png" % id
    panel.setup({
        "id": id,
        "name": _game_name(id),
        "art": load(art_path) if ResourceLoader.exists(art_path) else null,
        "reduce_motion": reduce_motion,
        "card_style": _lobby_card_style(Color("#ffcf67")),
        "make_button": func(text: String, callback: Callable) -> Button: return _button(text, callback, ACCENT, 56),
    })
    panel.finished.connect(func(_completed: bool): _dismiss_tutorial(id))

func _close_tutorial_overlay() -> void:
    if is_instance_valid(tutorial_overlay):
        tutorial_overlay.queue_free()
    tutorial_overlay = null

func _dismiss_tutorial(id: String) -> void:
    seen_tutorials[id] = true
    _save()
    if is_instance_valid(game_root):
        game_root.process_mode = Node.PROCESS_MODE_INHERIT
    _close_tutorial_overlay()

func _gameplay_sound(kind: String) -> void:
    match kind:
        "collect": _play_sound(SFX_COLLECT)
        "pour": _play_sound(SFX_POUR)
        "connect": _play_sound(SFX_CONNECT)
        "oops": _play_sound(SFX_OOPS)

# Extra height for bigger text (Phase 59.9), so these games keep the play area they were balanced for.
const TEXT_ROOM := {"fast": 31, "stack": 32, "rhythm": 18, "dodge": 13, "fruit": 13, "runner": 23}

func _mount_game(g: Control):
    if g.has_signal("gameplay_sound"):
        g.connect("gameplay_sound", _gameplay_sound)
    _shell(true)
    _play_music(Music.track_for_game(game_id, GAME_CATEGORIES))
    lobby_touch_scrolling = false
    game_root = g
    # Shared fantasy gameplay identity for all 17 mini-games.
    # This sits above the gameplay control, so it cannot obscure touch targets.
    _game_hud(g)
    # ScrollContainer content must have a real minimum height; otherwise nested
    # game controls can collapse to almost zero height on mobile-sized viewports.
    g.custom_minimum_size = Vector2(0, 820 + int(TEXT_ROOM.get(game_id, 0)))
    content.add_child(g)
    # Each game inherits its own banner's colors and fantasy border.
    # This decorative layer is behind the gameplay UI and ignores touches.
    var game_backdrop := TextureRect.new()
    game_backdrop.texture = load("res://assets/lobby/gameplay_backdrop_%s.png" % game_id)
    game_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    game_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
    game_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    game_backdrop.show_behind_parent = true
    g.add_child(game_backdrop)
    # Phase 8: one consistent decorative gameplay frame for all 17 games.
    # It ignores pointer events and never changes the game scene hierarchy.
    var fantasy_frame := preload("res://ui/fantasy_game_frame.gd").new()
    fantasy_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    g.add_child(fantasy_frame)
    g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    g.size_flags_vertical = Control.SIZE_EXPAND_FILL
    call_deferred("_attach_gameplay_sparkles", g)

# ---------------------------------------------------------------------------------------------
# Phase 48: the in-game HUD. One compact bar above every game: a back button, the game's picture, its name with
# level and best score, a pause button, and live stat pills (score, goal, moves, time...). Read-only: it reads
# values from the game and never changes scoring, saves or input. Rules: scripts/hud_rules.gd.
# ---------------------------------------------------------------------------------------------
func _game_hud(g: Control) -> void:
    var bar := PanelContainer.new()
    bar.name = "GameHud"
    var bar_style: StyleBoxFlat = _lobby_card_style(Color("#ffdc7b"))
    bar_style.set_content_margin_all(8)
    bar.add_theme_stylebox_override("panel", bar_style)
    content.add_child(bar)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    bar.add_child(column)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    column.add_child(row)
    var back := _button("‹", home, PANEL2, 56)
    back.name = "HudBack"
    back.custom_minimum_size = Vector2(60, 60)
    back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    back.add_theme_font_size_override("font_size", TextSize.px(30))
    row.add_child(back)
    var tile_path: String = "res://assets/lobby/tile_%s.png" % game_id
    if ResourceLoader.exists(tile_path):
        var pic := TextureRect.new()
        pic.texture = load(tile_path)
        pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        pic.custom_minimum_size = Vector2(84, 38)
        pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.add_child(pic)
    var names := VBoxContainer.new()
    names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    names.add_theme_constant_override("separation", 0)
    row.add_child(names)
    var title := _pf_text(_game_name(game_id).to_upper(), 18, FantasyTheme.TITLE)
    title.name = "HudTitle"
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    title.clip_text = true
    names.add_child(title)
    var line := _pf_text(HudRules.level_line(Difficulty.level(game_id), int(best_scores.get(game_id, 0))), 13, Color("#c8bee8"))
    line.name = "HudLevelLine"
    line.autowrap_mode = TextServer.AUTOWRAP_OFF
    names.add_child(line)
    var pause := _button("II", _pause_game, PANEL2, 56)
    pause.name = "HudPause"
    pause.custom_minimum_size = Vector2(60, 60)
    pause.size_flags_horizontal = Control.SIZE_SHRINK_END
    pause.add_theme_font_size_override("font_size", TextSize.px(22))
    row.add_child(pause)
    var stats := preload("res://ui/game_hud_bar.gd").new()
    stats.setup(g, game_id)
    if stats.get_child_count() > 0:
        column.add_child(stats)
    else:
        stats.free()


func _pause_game() -> void:
    if is_instance_valid(pause_overlay) or not is_instance_valid(game_root):
        return
    game_root.process_mode = Node.PROCESS_MODE_DISABLED
    var layer := Control.new()
    layer.name = "PauseOverlay"
    pause_overlay = layer
    layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.z_index = 90
    add_child(layer)
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.04, 0.13, 0.82)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(480, 0)
    panel.add_theme_stylebox_override("panel", _lobby_card_style(Color("#ffcf67")))
    center.add_child(panel)
    var margins := MarginContainer.new()
    for side in ["left", "right", "top", "bottom"]:
        margins.add_theme_constant_override("margin_" + side, 20)
    panel.add_child(margins)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation", 12)
    margins.add_child(body)
    body.add_child(_pf_text("✦  PAUSED  ✦", 28, FantasyTheme.TITLE, true))
    body.add_child(_pf_text("%s  •  LEVEL %d" % [_game_name(game_id), Difficulty.level(game_id)], 24, Color("#c8bee8"), true))
    for action in HudRules.pause_actions():
        match action:
            "resume":
                var resume := _button("RESUME", _resume_game, ACCENT, 60)
                resume.name = "PauseResume"
                resume.add_theme_font_size_override("font_size", TextSize.px(28))
                body.add_child(resume)
            "help":
                var help := _button("HOW TO PLAY", _pause_help, PANEL2, 54)
                help.name = "PauseHelp"
                help.add_theme_font_size_override("font_size", TextSize.px(28))
                body.add_child(help)
            "restart":
                var restart := _button("RESTART LEVEL", _pause_restart, PANEL2, 54)
                restart.name = "PauseRestart"
                restart.add_theme_font_size_override("font_size", TextSize.px(28))
                body.add_child(restart)
            "quit":
                var quit_button := _button("QUIT TO LOBBY", home, PANEL2, 54)
                quit_button.name = "PauseQuit"
                quit_button.add_theme_font_size_override("font_size", TextSize.px(28))
                body.add_child(quit_button)


func _close_pause() -> void:
    if is_instance_valid(pause_overlay):
        pause_overlay.queue_free()
    pause_overlay = null


func _resume_game() -> void:
    _close_pause()
    if is_instance_valid(game_root):
        game_root.process_mode = Node.PROCESS_MODE_INHERIT


func _pause_help() -> void:
    _close_pause()
    _show_tutorial(game_id)


func _pause_restart() -> void:
    _close_pause()
    _retry_level(game_id, Difficulty.level(game_id))


func _attach_gameplay_sparkles(g: Control) -> void:
    if reduce_motion or not is_instance_valid(g) or not g.is_inside_tree():
        return
    var effect: Control = GameplaySparkles.new()
    effect.set("tracked_game", g)
    effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    g.add_child(effect)
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# Bind completion to the game instance, not only its game ID. A single
# instance may emit its finished signal more than once during shutdown or
# overlapping callbacks; each instance must settle at most one result.
func _connect_game_finished(g) -> void:
    g.finished.connect(_on_game_finished.bind(g))

func _on_game_finished(id: String, score: int, extra: Dictionary, game_instance: Control) -> void:
    if not is_instance_valid(game_instance):
        return
    if game_instance.get_meta("miniverse_result_settled", false):
        return
    game_instance.set_meta("miniverse_result_settled", true)
    _finished(id, score, extra)

func _play_fast():
    var g := FastFingers.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_merge():
    var g := NumberMerge.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_stack():
    var g := PerfectStack.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_memory():
    var g := MemoryMatch.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_whack():
    var g := WhackAMole.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_sort():
    var g := ColorSort.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_snake():
    var g := NeonSnake.new()
    _connect_game_finished(g)
    _mount_game(g)
    # Snake needs a wider touch arena than the standard game cards.
    content.add_theme_constant_override("margin_left", 2)
    content.add_theme_constant_override("margin_right", 2)
    g.start_game()

func _play_dots():
    var g := ConnectDots.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_hopper():
    var g := SkyHopper.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_forge():
    var g := ForgeMaster.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

# Games from the shared framework (scripts/game_registry.gd) all start the same way.
func _play_registry(id: String) -> void:
    var g = GameRegistry.create(id)
    if g == null:
        return
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_gems():
    var g := GemBlocks.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_runner():
    var g := RuneRunner.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_bubble():
    var g := BubbleBurst.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_fruit():
    var g := FruitCatch.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_slide():
    var g := TileSlide.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_dodge():
    var g := NeonDodge.new()
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _play_rhythm():
    var g := RhythmRush.new()
    g.sound_enabled = sound_enabled
    _connect_game_finished(g)
    _mount_game(g)
    g.start_game()

func _login_can_claim() -> bool:
    return login_last_claim != Time.get_date_string_from_system()


func _login_claim() -> void:
    if not _login_can_claim():
        return
    var today: String = Time.get_date_string_from_system()
    var yesterday: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today + "T12:00:00") - 86400.0)
    if login_last_claim == yesterday:
        login_streak += 1
    else:
        login_streak = 1
    login_streak = mini(login_streak, 7)
    var day_index: int = login_streak - 1
    var coins_earned: int = int(Economy.LOGIN_COINS[day_index])
    var xp_earned: int = int(Economy.LOGIN_XP[day_index])
    coins += coins_earned
    xp += xp_earned
    level = _level_from_xp(xp)
    login_last_claim = today
    login_total_claims += 1
    login_notice = "Day %d reward claimed: +%d coins and +%d XP!" % [login_streak, coins_earned, xp_earned]
    _play_sound(SFX_COLLECT)
    _save()
    _login_rewards_page()


func _weekly_period_key() -> String:
    return _monday_of(Time.get_date_string_from_system())


# The Monday that starts the week of a calendar date ("YYYY-MM-DD"). Only the date is used, never the clock:
# mixing the local weekday with the UTC date used to change the key (and wipe progress) every day outside UTC.
static func _monday_of(date_text: String) -> String:
    var noon: int = int(Time.get_unix_time_from_datetime_string(date_text + "T12:00:00"))
    # Godot: Sunday=0, Monday=1, ..., Saturday=6.
    var weekday: int = int(Time.get_date_dict_from_unix_time(noon)["weekday"])
    return Time.get_date_string_from_unix_time(noon - ((weekday + 6) % 7) * 86400)


# Saves from before Phase 59.2 can hold a key one day off: Tuesday (west of UTC) or Sunday (east of UTC).
# Both belong to the week of the nearest Monday, so that week's progress is kept.
static func _same_week_key(saved_key: String, period: String) -> bool:
    if saved_key == period:
        return true
    if saved_key.length() != 10:
        return false
    var saved_noon: int = int(Time.get_unix_time_from_datetime_string(saved_key + "T12:00:00"))
    var period_noon: int = int(Time.get_unix_time_from_datetime_string(period + "T12:00:00"))
    return absi(saved_noon - period_noon) <= 86400


func _weekly_reset_if_needed() -> void:
    var period: String = _weekly_period_key()
    if _same_week_key(weekly_key, period):
        weekly_key = period
    else:
        weekly_key = period
        weekly_progress = {}
        weekly_claimed = {}
        weekly_games = {}
        weekly_notice = ""


func _weekly_bonus_definition() -> Dictionary:
    # A predictable rotation tied to the Monday start date; no server needed.
    var monday_unix: float = Time.get_unix_time_from_datetime_string(weekly_key + "T12:00:00")
    var rotation: int = posmod(int(monday_unix / 86400.0 / 7.0), 3)
    if rotation == 0:
        return {"id":"bonus_rounds", "title":"Bonus: Round Runner", "detail":"Finish 10 additional rounds this week.", "target":10, "coins":Economy.WEEKLY_COINS["bonus_rounds"], "xp":140}
    if rotation == 1:
        return {"id":"bonus_wins", "title":"Bonus: Winning Spirit", "detail":"Win 5 rounds this week.", "target":5, "coins":Economy.WEEKLY_COINS["bonus_wins"], "xp":160}
    return {"id":"bonus_variety", "title":"Bonus: Game Sampler", "detail":"Try 3 different mini-games this week.", "target":3, "coins":Economy.WEEKLY_COINS["bonus_variety"], "xp":150}


func _weekly_definitions() -> Array[Dictionary]:
    var challenges: Array[Dictionary] = [
        {"id":"rounds", "title":"Arcade Explorer", "detail":"Finish 15 mini-game rounds this week.", "target":15, "coins":Economy.WEEKLY_COINS["rounds"], "xp":200},
        {"id":"wins", "title":"Victory Marathon", "detail":"Successfully clear 8 levels this week.", "target":8, "coins":Economy.WEEKLY_COINS["wins"], "xp":250},
        {"id":"variety", "title":"World Tour", "detail":"Finish a round in 5 different mini-games.", "target":5, "coins":Economy.WEEKLY_COINS["variety"], "xp":300}
    ]
    challenges.append(_weekly_bonus_definition())
    return challenges


func _weekly_record(id: String, passed: bool) -> void:
    _weekly_reset_if_needed()
    if not weekly_claimed.has("rounds"):
        weekly_progress["rounds"] = mini(int(weekly_progress.get("rounds", 0)) + 1, 15)
    if passed and not weekly_claimed.has("wins"):
        weekly_progress["wins"] = mini(int(weekly_progress.get("wins", 0)) + 1, 8)
    if not weekly_claimed.has("variety"):
        weekly_games[id] = true
        weekly_progress["variety"] = mini(weekly_games.size(), 5)
    var bonus: Dictionary = _weekly_bonus_definition()
    var bonus_id: String = str(bonus["id"])
    if not weekly_claimed.has(bonus_id):
        if bonus_id == "bonus_rounds" or (bonus_id == "bonus_wins" and passed):
            weekly_progress[bonus_id] = mini(int(weekly_progress.get(bonus_id, 0)) + 1, int(bonus["target"]))
        elif bonus_id == "bonus_variety":
            weekly_progress[bonus_id] = mini(weekly_games.size(), int(bonus["target"]))


func _weekly_claim(key: String) -> void:
    _weekly_reset_if_needed()
    for challenge in _weekly_definitions():
        if str(challenge["id"]) != key or weekly_claimed.has(key):
            continue
        if int(weekly_progress.get(key, 0)) < int(challenge["target"]):
            return
        weekly_claimed[key] = true
        coins += int(challenge["coins"])
        xp += int(challenge["xp"])
        level = _level_from_xp(xp)
        weekly_notice = "Claimed %s: +%d coins and +%d XP!" % [str(challenge["title"]), int(challenge["coins"]), int(challenge["xp"])]
        _play_sound(SFX_COLLECT)
        _save()
        weekly_challenges()
        return


func weekly_challenges() -> void:
    _weekly_reset_if_needed()
    current_tab = "rewards"
    _shell()
    _earn_back_button()
    _heading("Weekly Challenges", "Three core goals plus one rotating bonus. Resets every Monday.")
    var weekly_ready: int = _weekly_rewards_ready()
    if weekly_ready > 0:
        _fantasy_reward_card("READY TO CLAIM", "%d weekly reward%s available below." % [weekly_ready, "" if weekly_ready == 1 else "s"], "ready")
        content.add_child(_button("CLAIM ALL READY CHALLENGES (%d)" % _earn_challenge_ready(), _claim_all_challenge_rewards, Color("#34d399"), 54))
    var week: Array = _earn_week_counts()
    _earn_strip("CLAIMED", int(week[0]), int(week[1]), Color("#34d399"))
    if weekly_notice != "":
        _fantasy_reward_card("REWARD CLAIMED", weekly_notice, "ready")
    for challenge in _weekly_definitions():
        var key: String = str(challenge["id"])
        var claim_cb := func(): _weekly_claim(key)
        _earn_task_card(str(challenge["title"]), str(challenge["detail"]), int(weekly_progress.get(key, 0)), int(challenge["target"]), int(challenge["coins"]), int(challenge["xp"]), weekly_claimed.has(key), claim_cb)
    var note := Label.new()
    note.text = "Week started Monday %s (device local time)." % weekly_key
    note.add_theme_font_size_override("font_size", TextSize.px(14))
    note.add_theme_color_override("font_color", MUTED)
    content.add_child(note)
    _earn_back_button()


func _mission_today() -> String:
    return Time.get_date_string_from_system()


func _mission_reset_if_needed() -> void:
    var today := _mission_today()
    if mission_day != today:
        mission_day = today
        mission_progress = {}
        mission_claimed = {}
        mission_notice = ""
        daily_bonus_progress = 0
        daily_bonus_claimed = false
        daily_bonus_notice = ""


func _mission_definitions() -> Array[Dictionary]:
    # Three deterministic missions per calendar day; no internet required.
    var day_info: Dictionary = Time.get_datetime_dict_from_datetime_string(mission_day, false)
    var day_number: int = int(day_info.get("year", 2026)) * 372 + int(day_info.get("month", 1)) * 31 + int(day_info.get("day", 1))
    var focus_game: String = _owned_mission_game(day_number)
    var other_game: String = _owned_mission_game(day_number + 4)
    return [
        {"id":"play_three", "title":"Daily Warm-Up", "detail":"Finish any 3 mini-game rounds.", "target":3, "coins":Economy.MISSION_COINS["play_three"], "xp":45},
        {"id":"focus", "title":"Spotlight: %s" % _game_name(focus_game), "detail":"Finish 2 rounds of %s." % _game_name(focus_game), "target":2, "coins":Economy.MISSION_COINS["focus"], "xp":70, "game":focus_game},
        {"id":"win", "title":"Victory Quest: %s" % _game_name(other_game), "detail":"Successfully clear 1 level of %s." % _game_name(other_game), "target":1, "coins":Economy.MISSION_COINS["win"], "xp":90, "game":other_game}
    ]


func _daily_bonus_definition() -> Dictionary:
    var day_info: Dictionary = Time.get_datetime_dict_from_datetime_string(mission_day, false)
    var day_number: int = int(day_info.get("year", 2026)) * 372 + int(day_info.get("month", 1)) * 31 + int(day_info.get("day", 1))
    match day_number % 3:
        0:
            return {"title":"Bonus: Play More", "detail":"Finish 5 rounds in any mini-games.", "target":5, "type":"plays", "coins":Economy.DAILY_BONUS_COINS["plays"], "xp":65}
        1:
            return {"title":"Bonus: Winning Day", "detail":"Win 2 rounds in any mini-games.", "target":2, "type":"wins", "coins":Economy.DAILY_BONUS_COINS["wins"], "xp":80}
        _:
            return {"title":"Bonus: Game Explorer", "detail":"Finish 3 rounds in the featured bonus game.", "target":3, "type":"focus", "game":_owned_mission_game(day_number + 7), "coins":Economy.DAILY_BONUS_COINS["focus"], "xp":70}


func _daily_bonus_record(id: String, passed: bool) -> void:
    _mission_reset_if_needed()
    if daily_bonus_claimed:
        return
    var bonus: Dictionary = _daily_bonus_definition()
    var bonus_type: String = str(bonus["type"])
    if bonus_type == "wins" and not passed:
        return
    if bonus_type == "focus" and id != str(bonus["game"]):
        return
    daily_bonus_progress = mini(daily_bonus_progress + 1, int(bonus["target"]))


func _daily_bonus_claim() -> void:
    _mission_reset_if_needed()
    var bonus: Dictionary = _daily_bonus_definition()
    if daily_bonus_claimed or daily_bonus_progress < int(bonus["target"]):
        return
    daily_bonus_claimed = true
    coins += int(bonus["coins"])
    xp += int(bonus["xp"])
    level = _level_from_xp(xp)
    daily_bonus_notice = "Bonus claimed: +%d coins and +%d XP!" % [int(bonus["coins"]), int(bonus["xp"])]
    _play_sound(SFX_COLLECT)
    _save()
    daily_missions()


func _mission_record(id: String, passed: bool) -> void:
    _mission_reset_if_needed()
    for mission in _mission_definitions():
        var key: String = str(mission["id"])
        if mission_claimed.has(key):
            continue
        if key == "focus" and id != str(mission["game"]):
            continue
        if key == "win" and (not passed or id != str(mission["game"])):
            continue
        mission_progress[key] = mini(int(mission_progress.get(key, 0)) + 1, int(mission["target"]))


func _challenge_streak_reward() -> void:
    if challenge_streak_last_day == mission_day:
        return
    for mission in _mission_definitions():
        if not mission_claimed.has(str(mission["id"])):
            return
    var today: String = mission_day
    var yesterday: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today + "T12:00:00") - 86400.0)
    challenge_streak = challenge_streak + 1 if challenge_streak_last_day == yesterday else 1
    challenge_streak_last_day = today
    var coins_earned: int = mini(Economy.STREAK_COINS_PER_DAY * challenge_streak, Economy.STREAK_COINS_MAX)
    var xp_earned: int = mini(30 * challenge_streak, 210)
    coins += coins_earned
    xp += xp_earned
    level = _level_from_xp(xp)
    challenge_streak_notice = "Day %d streak complete! +%d coins and +%d XP." % [challenge_streak, coins_earned, xp_earned]
    _play_sound(SFX_COLLECT)


func _mission_claim(key: String) -> void:
    _mission_reset_if_needed()
    for mission in _mission_definitions():
        if str(mission["id"]) != key or mission_claimed.has(key):
            continue
        if int(mission_progress.get(key, 0)) < int(mission["target"]):
            return
        mission_claimed[key] = true
        coins += int(mission["coins"])
        xp += int(mission["xp"])
        level = _level_from_xp(xp)
        mission_notice = "Claimed %s: +%d coins and +%d XP!" % [str(mission["title"]), int(mission["coins"]), int(mission["xp"])]
        _challenge_streak_reward()
        _play_sound(SFX_COLLECT)
        _save()
        daily_missions()
        return


func daily_missions() -> void:
    _mission_reset_if_needed()
    current_tab = "rewards"
    _shell()
    _earn_back_button()
    _heading("Daily Missions", "Fresh challenges every day. Claim all three missions to build your streak!")
    var challenge_ready: int = _earn_challenge_ready()
    if challenge_ready > 0:
        _fantasy_reward_card("REWARDS WAITING", "%d reward%s ready to claim." % [challenge_ready, "" if challenge_ready == 1 else "s"], "ready")
        content.add_child(_button("CLAIM ALL READY CHALLENGES (%d)" % challenge_ready, _claim_all_challenge_rewards, Color("#34d399"), 54))
    var today: Array = _earn_today_counts()
    _earn_strip("CLAIMED", int(today[0]), int(today[1]), Color("#fbbf24"))
    var streak_display: int = challenge_streak
    var yesterday: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(mission_day + "T12:00:00") - 86400.0)
    if challenge_streak_last_day != mission_day and challenge_streak_last_day != yesterday:
        streak_display = 0
    var next_streak: int = streak_display + (0 if challenge_streak_last_day == mission_day else 1)
    var next_coins: int = mini(25 * next_streak, 175)
    var next_xp: int = mini(30 * next_streak, 210)
    var streak_line: String = "Today's streak bonus already claimed!" if challenge_streak_last_day == mission_day else "Claim all 3 missions: +%d coins and +%d XP" % [next_coins, next_xp]
    _fantasy_reward_card("DAILY STREAK: %d DAY%s" % [streak_display, "" if streak_display == 1 else "S"], streak_line)
    if challenge_streak_notice != "":
        _fantasy_reward_card("STREAK REWARD", challenge_streak_notice, "ready")
    if mission_notice != "":
        _fantasy_reward_card("REWARD CLAIMED", mission_notice, "ready")
    for mission in _mission_definitions():
        var key: String = str(mission["id"])
        var claim_cb := func(): _mission_claim(key)
        var play_id: String = str(mission["game"]) if mission.has("game") else ""
        _earn_task_card(str(mission["title"]), str(mission["detail"]), int(mission_progress.get(key, 0)), int(mission["target"]), int(mission["coins"]), int(mission["xp"]), mission_claimed.has(key), claim_cb, play_id)
    _home_section_title("DAILY BONUS")
    var bonus: Dictionary = _daily_bonus_definition()
    var bonus_detail: String = str(bonus["detail"])
    var bonus_play: String = ""
    if str(bonus["type"]) == "focus":
        bonus_detail = "Finish 3 rounds of %s." % _game_name(str(bonus["game"]))
        bonus_play = str(bonus["game"])
    if daily_bonus_notice != "":
        _fantasy_reward_card("BONUS REWARD", daily_bonus_notice, "ready")
    var bonus_cb := func(): _daily_bonus_claim()
    _earn_task_card(str(bonus["title"]), bonus_detail + "\nThis does not affect your three-mission streak.", daily_bonus_progress, int(bonus["target"]), int(bonus["coins"]), int(bonus["xp"]), daily_bonus_claimed, bonus_cb, bonus_play)
    _earn_back_button()


func _record_daily_feature_history(id: String, score: int, completed: bool, day: String) -> void:
    var entry: Dictionary = daily_feature_history.get(day, {})
    if entry.is_empty():
        entry = {"game": id, "attempts": 0, "best": 0, "completed": false}
    entry["attempts"] = int(entry.get("attempts", 0)) + 1
    entry["best"] = maxi(int(entry.get("best", 0)), score)
    entry["completed"] = bool(entry.get("completed", false)) or completed
    daily_feature_history[day] = entry
    var dates: Array = daily_feature_history.keys()
    dates.sort()
    while dates.size() > 30:
        daily_feature_history.erase(str(dates.pop_front()))


func daily_game_history() -> void:
    _shell()
    _heading("Daily Game History", "Your last 30 featured-game days, saved on this device.")
    var dates: Array = daily_feature_history.keys()
    dates.sort()
    dates.reverse()
    var completed_days: int = 0
    var total_attempts: int = 0
    for date in dates:
        var entry: Dictionary = daily_feature_history[date]
        total_attempts += int(entry.get("attempts", 0))
        if bool(entry.get("completed", false)):
            completed_days += 1
    _card("YOUR DAILY DASH RECORD", "Days participated: %d\nChallenges completed: %d\nTotal featured-game attempts: %d" % [dates.size(), completed_days, total_attempts])
    if dates.is_empty():
        _card("NO DAILY GAMES YET", "Play today's featured game from the lobby to start your history.")
    else:
        for date in dates:
            var entry: Dictionary = daily_feature_history[date]
            var status: String = "COMPLETED" if bool(entry.get("completed", false)) else "IN PROGRESS"
            _card(str(date) + "  -  " + status, "%s\nAttempts: %d  |  Best score: %d" % [_game_name(str(entry.get("game", ""))), int(entry.get("attempts", 0)), int(entry.get("best", 0))])
    content.add_child(_button("BACK TO LOBBY", home, Color("#344a9b"), 54))


func _daily_feature() -> Dictionary:
    # Stable per local calendar day, including across restarts.
    # Rotates through every game before repeating the same game.
    var date_string: String = Time.get_date_string_from_system()
    var day_number: int = int(Time.get_unix_time_from_datetime_string(date_string + "T12:00:00") / 86400.0)
    var index: int = posmod(day_number, MISSION_GAMES.size())
    var featured_id: String = _owned_mission_game(index)
    var mode: int = posmod(int(day_number / MISSION_GAMES.size()), 2)
    return {"date": date_string, "id": featured_id, "mode": mode}


func _daily_feature_description() -> String:
    var feature: Dictionary = _daily_feature()
    var condition: String = "Clear a level" if int(feature["mode"]) == 1 else "Finish one round"
    var claimed: bool = daily_feature_reward_day == str(feature["date"])
    var status: String = "BONUS CLAIMED TODAY" if claimed else "First completion: +%d coins and +%d XP" % [DAILY_FEATURE_COINS, DAILY_FEATURE_XP]
    return "%s\nToday's objective: %s.\n%s\nNew featured game tomorrow." % [_game_name(str(feature["id"])), condition, status]


func _daily_challenge():
    var feature: Dictionary = _daily_feature()
    daily_feature_active = true
    daily_feature_game = str(feature["id"])
    daily_feature_day = str(feature["date"])
    daily_feature_notice = ""
    launch(daily_feature_game)

# The first five levels use explicit achievable score goals. Later goals
# increase gradually. Puzzle completion is its own success condition.
func _level_goal(id: String, played_level: int) -> int:
    # Data-driven games define their own goal for every level.
    var data_goal: int = LevelData.goal_score(id, played_level)
    if data_goal > 0:
        return data_goal
    # Hand-balanced introductory goals for the three reflex/timing games.
    var first_five := {
        "fast": [30, 50, 75, 105, 135],
        "stack": [2, 3, 4, 5, 6],
        "whack": [35, 50, 65, 85, 105],
        "merge": [16, 32, 48, 72, 96],
        "rhythm": [350, 650, 950, 1300, 1650],
        "dodge": [12, 16, 20, 25, 30],
        "fruit": [50, 80, 110, 140, 170],
        "bubble": [90, 120, 150, 180, 210],
        "runner": [60, 75, 90, 105, 120],
        "gems": [100, 150, 200, 250, 300],
        "forge": [275, 300, 325, 350, 375]
    }
    if first_five.has(id) and played_level <= 5:
        return int(first_five[id][played_level - 1])
    if id == "forge":
        var strikes: int = 5 if played_level <= 5 else (6 if played_level <= 10 else (7 if played_level <= 15 else 8))
        return mini(strikes * 100, 375 + maxi(0, played_level - 5) * 20)
    # Number Merge's own board ends the round at 96 + 24 per level after 5.
    # The shared win condition must use that same number, not a 10% curve.
    if id == "merge":
        return 96 + maxi(0, played_level - 5) * 24
    # Neon Dodge lasts at most 35 seconds, so a goal above 30 seconds
    # would eventually make levels unwinnable.
    if id == "dodge":
        return mini(30, int(round(30.0 * (1.0 + 0.10 * float(maxi(0, played_level - 5))))))
    # Perfect Stack ends after 30 successful placements.
    if id == "stack":
        return mini(30, int(round(6.0 * (1.0 + 0.10 * float(maxi(0, played_level - 5))))))
    # Level 6 must continue from level 5, not reset to a smaller goal.
    # Every game with an introductory goal table needs a matching base.
    var base_goals := {"fast": 135, "merge": 96, "stack": 6, "whack": 105, "snake": 3, "hopper": 3, "rhythm": 1650, "dodge": 30, "fruit": 170, "bubble": 210, "runner": 120, "gems": 300, "forge": 375}
    var base: int = int(base_goals.get(id, 1))
    var step: int = maxi(0, played_level - (5 if first_five.has(id) else 1))
    return maxi(1, int(round(float(base) * (1.0 + 0.10 * float(step)))))

func _finished(id: String, score: int, extra: Dictionary = {}):
    var previous_best: int = int(best_scores.get(id, 0))
    var played_level: int = Difficulty.level(id)
    var record_key: String = str(played_level)
    var previous_level_best: int = int(_level_stat(level_records, id, record_key))
    # Levels cleared before per-level stars existed count as already cleared (no repeat bonus).
    var already_cleared: bool = _level_stat(level_wins, id, record_key) > 0 or _level_stat(level_stars, id, record_key) > 0
    var goals_before: Array[String] = _ready_game_goals(id)
    var rank_before: int = _mastery_rank(id)
    _increase_level_stat(level_rounds, id, record_key)
    var goal: int = _level_goal(id, played_level)
    var puzzle_completion: bool = id in ["memory", "sort", "dots", "slide"] or GameRegistry.is_puzzle(id)
    # Puzzle games signal completion directly. Respect an explicit result
    # flag if one is supplied instead of treating every callback as a win.
    var puzzle_passed: bool = bool(extra.get("completed", extra.get("won", true)))
    var passed: bool = (puzzle_completion and puzzle_passed) or (not puzzle_completion and score >= goal)
    var stars_earned: int = 0
    if passed:
        # Clear-to-complete puzzles and target-triggered games end as soon
        # as their goal is reached. A 160% requirement is unfair for them.
        if puzzle_completion or id in ["merge", "bubble", "gems"]:
            stars_earned = 3
        # Neon Dodge has a fixed 35-second round. Surviving the full round
        # earns three stars; reaching the level target earns two.
        elif id == "dodge":
            stars_earned = 3 if score >= 35 else 2
        # Perfect Stack has a maximum height of 30. Completing the full
        # tower earns three stars even on later levels.
        elif id == "stack":
            stars_earned = 3 if score >= 30 or score >= int(ceil(float(goal) * 1.6)) else 2
        else:
            stars_earned = 3 if score >= int(ceil(float(goal) * 1.6)) else 2
        # Data-driven levels define their own star thresholds (moves taken).
        var star_input: Dictionary = extra.duplicate()
        star_input["score"] = score
        var data_stars: int = LevelData.stars_from_result(id, played_level, star_input)
        if data_stars > 0:
            stars_earned = data_stars
        Difficulty.complete(id)
    var record: bool = score > previous_best
    if score > previous_level_best:
        _set_level_stat(level_records, id, record_key, score)
    if passed:
        _increase_level_stat(level_wins, id, record_key)
    replay_notice = ""
    var plays: int = int(game_play_counts.get(id, 0)) + 1
    for milestone in Economy.REPLAY_MILESTONES:
        var milestone_key: String = id + ":" + str(milestone)
        if plays >= milestone and not bool(replay_milestones_claimed.get(milestone_key, false)):
            replay_milestones_claimed[milestone_key] = true
            var bonus: int = int(Economy.REPLAY_MILESTONES[milestone])
            coins += bonus
            replay_notice = "REPLAY MILESTONE! %d rounds of %s • +%d coins" % [milestone, _game_name(id), bonus]
    if passed:
        if stars_earned > _level_stat(level_stars, id, record_key):
            _set_level_stat(level_stars, id, record_key, stars_earned)
        var first_clear_bonus: int = LevelData.first_clear_coins(id, played_level)
        if first_clear_bonus > 0 and not already_cleared:
            coins += first_clear_bonus
            var first_clear_text: String = "FIRST CLEAR! Level %d • +%d coins" % [played_level, first_clear_bonus]
            replay_notice = first_clear_text if replay_notice == "" else replay_notice + "\n" + first_clear_text
    if stars_earned > int(best_stars.get(id, 0)):
        best_stars[id] = stars_earned
    if record:
        best_scores[id] = score
    var reward: int = Economy.round_coins(score, passed, already_cleared)
    var earned_xp: int = Economy.round_xp(score, passed, already_cleared)
    replay_reward_note = "This level was cleared before, so it pays fewer coins and less XP. Clear new levels to earn more." if already_cleared else ""
    coins += reward
    xp += earned_xp
    total_games_played += 1
    game_play_counts[id] = int(game_play_counts.get(id, 0)) + 1
    discovery_notice = ""
    if not bool(discovery_rewards_claimed.get(id, false)):
        discovery_rewards_claimed[id] = true
        coins += DISCOVERY_COIN_REWARD
        discovery_notice = "NEW GAME DISCOVERED! +%d bonus coins for your first completed round of %s." % [DISCOVERY_COIN_REWARD, _game_name(id)]
    if passed:
        total_wins += 1
        game_win_counts[id] = int(game_win_counts.get(id, 0)) + 1
    _award_achievements()
    var new_goals: Array[String] = _ready_game_goals(id).filter(func(goal): return not goals_before.has(goal))
    game_goal_notice = "" if new_goals.is_empty() else "%s: %s. Claim it in Spoils > Achievements." % [_game_name(id), ", ".join(new_goals)]
    mastery_rank_notice = "%s reached %s mastery! Claim your reward in Spoils > Mastery." % [_game_name(id), _mastery_tier_name(id)] if _mastery_rank(id) > rank_before else ""
    title_earned_notice = ", ".join(_keep_titles_and_badges())
    var next_song: Dictionary = RhythmSongs.starting_at(played_level + 1) if id == "rhythm" and passed and not already_cleared else {}
    new_song_notice = "" if next_song.is_empty() else "%s plays from level %d." % [str(next_song["name"]), played_level + 1]
    achievement_update_notice = ""
    var ready_before: int = _daily_rewards_ready() + _weekly_rewards_ready() - (1 if _login_can_claim() else 0)
    _mission_record(id, passed)
    _daily_bonus_record(id, passed)
    _weekly_record(id, passed)
    var ready_after: int = _daily_rewards_ready() + _weekly_rewards_ready() - (1 if _login_can_claim() else 0)
    if ready_after > ready_before:
        var newly_ready: int = ready_after - ready_before
        challenge_ready_notice = "%d new challenge reward%s ready! Collect them in Spoils." % [newly_ready, "" if newly_ready == 1 else "s"]
    else:
        challenge_ready_notice = ""
    if daily_feature_active:
        var feature: Dictionary = _daily_feature()
        if id == daily_feature_game and daily_feature_day == str(feature["date"]):
            var completed: bool = int(feature["mode"]) == 0 or passed
            _record_daily_feature_history(id, score, completed, daily_feature_day)
            if completed:
                if daily_feature_reward_day != str(feature["date"]):
                    daily_feature_reward_day = str(feature["date"])
                    coins += DAILY_FEATURE_COINS
                    xp += DAILY_FEATURE_XP
                    daily_feature_notice = "DAILY BONUS EARNED! +%d coins and +%d XP. Come back tomorrow for another bonus!" % [DAILY_FEATURE_COINS, DAILY_FEATURE_XP]
                else:
                    daily_feature_notice = "FEATURED OBJECTIVE COMPLETE! Today's bonus has already been collected."
            else:
                daily_feature_notice = "Today's featured objective: clear the level to complete it."
        daily_feature_active = false
        daily_feature_game = ""
        daily_feature_day = ""
    _save()
    _play_sound(SFX_WIN if passed else SFX_OOPS)
    _results(id, score, reward, record, earned_xp, stars_earned, played_level, goal, passed)

# The full version of the level's song. It only plays after a win, and never over itself.
func _play_completed_rhythm_song(played_level: int) -> void:
    if not sound_enabled:
        return
    if is_instance_valid(rhythm_song_player):
        rhythm_song_player.stop()
        rhythm_song_player.queue_free()
    rhythm_song_player = AudioStreamPlayer.new()
    rhythm_song_player.stream = RhythmSongs.full_song(RhythmSongs.for_level(played_level))
    rhythm_song_player.volume_db = -7.0
    content.add_child(rhythm_song_player)
    rhythm_song_player.play()

func _results(id: String, score: int, reward: int, record: bool, earned_xp: int, stars_earned: int, played_level: int, goal: int, passed: bool):
    _results_page(id, score, reward, record, earned_xp, stars_earned, played_level, goal, passed)


# Phase 47: the results screen. A hero card (art, headline, stars, score, goal meter, rewards), then the action
# buttons right away (no scrolling past notices), then everything you earned as compact cards. Rules: results_rules.gd.
func _results_page(id: String, score: int, reward: int, record: bool, earned_xp: int, stars_earned: int, played_level: int, goal: int, passed: bool) -> void:
    _shell(true)
    _play_music(Music.track_for_game(id, GAME_CATEGORIES))
    var hero := PanelContainer.new()
    hero.name = "ResultHero"
    var hero_style: StyleBoxFlat = _lobby_card_style(FantasyTheme.GOLD if passed else Color("#9da7ed"))
    hero_style.set_border_width_all(3)
    hero_style.border_color = FantasyTheme.GOLD if passed else Color("#9da7ed")
    hero.add_theme_stylebox_override("panel", hero_style)
    content.add_child(hero)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    hero.add_child(column)
    var art_path: String = "res://assets/lobby/wide_card_%s.png" % id
    if not ResourceLoader.exists(art_path):
        art_path = "res://assets/lobby/tile_%s.png" % id
    if ResourceLoader.exists(art_path):
        var art := TextureRect.new()
        art.texture = load(art_path)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art.custom_minimum_size.y = 104
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(art)
    var headline := Label.new()
    headline.name = "ResultHeadline"
    headline.text = "✦  %s  ✦" % ResultsRules.headline(passed)
    headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    headline.add_theme_font_size_override("font_size", TextSize.px(30))
    headline.add_theme_color_override("font_color", Color("#ffe69b") if passed else Color("#c5d8ff"))
    headline.add_theme_color_override("font_shadow_color", Color("#09062b"))
    headline.add_theme_constant_override("shadow_offset_y", 2)
    column.add_child(headline)
    column.add_child(_pf_text(_game_name(id) + "  •  " + ResultsRules.subtitle(played_level, passed), 17, Color("#e4eaff"), true))
    if record:
        var best_row := HBoxContainer.new()
        best_row.alignment = BoxContainer.ALIGNMENT_CENTER
        var best_chip: Label = _pf_chip("NEW PERSONAL BEST!", "equipped")
        best_chip.name = "BestChip"
        best_chip.add_theme_font_size_override("font_size", TextSize.px(16))
        best_row.add_child(best_chip)
        column.add_child(best_row)
    var stars_row := HBoxContainer.new()
    stars_row.name = "ResultStars"
    stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
    stars_row.add_theme_constant_override("separation", 10)
    # The player's avatar reacts on their banner, with their nameplate. The stars are below it, so they don't cover the picture.
    var result_banner := _player_banner("", 116, "happy" if passed else "sad")
    result_banner.name = "ResultBanner"
    column.add_child(result_banner)
    var result_avatar: Control = result_banner.find_child("BannerAvatar", true, false)
    result_avatar.name = "ResultAvatar"
    result_banner.find_child("BannerName", true, false).name = "ResultName"
    column.add_child(stars_row)
    if passed and not reduce_motion:
        var cheer := create_tween().bind_node(result_avatar)
        for turn in [-0.10, 0.10, -0.06, 0.0]:
            cheer.tween_property(result_avatar, "rotation", turn, 0.16).set_trans(Tween.TRANS_SINE)
    for star_index in range(3):
        var earned_star: bool = ResultsRules.star_earned(star_index, stars_earned)
        var star_icon := TextureRect.new()
        star_icon.name = "ResultStar_%d" % star_index
        star_icon.texture = preload("res://assets/ui/star_filled.png") if earned_star else preload("res://assets/ui/star_empty.png")
        star_icon.custom_minimum_size = Vector2(60, 60)
        star_icon.pivot_offset = Vector2(30, 30)
        star_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        star_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        stars_row.add_child(star_icon)
        if earned_star and not reduce_motion:
            star_icon.scale = Vector2(0.2, 0.2)
            star_icon.modulate.a = 0.0
            var pop := create_tween()
            pop.set_parallel(true)
            pop.tween_property(star_icon, "scale", Vector2.ONE, 0.35).set_delay(0.15 + 0.2 * star_index).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
            pop.tween_property(star_icon, "modulate:a", 1.0, 0.2).set_delay(0.15 + 0.2 * star_index)
    column.add_child(_pf_text(ResultsRules.score_line(id, score, goal), 22, Color("#f7f0ff"), true))
    if ResultsRules.has_goal_meter(id):
        var goal_meter := ProgressBar.new()
        goal_meter.name = "GoalMeter"
        goal_meter.custom_minimum_size = Vector2(0, 22)
        goal_meter.max_value = 100.0
        goal_meter.value = ResultsRules.meter_value(score, goal)
        goal_meter.show_percentage = false
        var meter_background := StyleBoxFlat.new()
        meter_background.bg_color = Color("#1b173b")
        meter_background.set_corner_radius_all(10)
        goal_meter.add_theme_stylebox_override("background", meter_background)
        goal_meter.add_theme_stylebox_override("fill", _earn_bar_fill(FantasyTheme.CYAN if passed else FantasyTheme.GOLD))
        column.add_child(goal_meter)
        column.add_child(_pf_text("%d%% of level goal" % ResultsRules.goal_percent(score, goal), 14, Color("#b9c7ec"), true))
    var reward_row: HBoxContainer = _earn_reward_row(reward, earned_xp)
    reward_row.name = "ResultRewards"
    reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_child(reward_row)
    var level_key: String = str(played_level)
    column.add_child(_pf_text("Level %d record: best %d  •  %d attempts  •  %d clears" % [played_level, int(_level_stat(level_records, id, level_key)), int(_level_stat(level_rounds, id, level_key)), int(_level_stat(level_wins, id, level_key))], 13, MUTED, true))
    column.add_child(_pf_text(_result_tip(id, passed, stars_earned), 15, Color("#b9c7ec"), true))
    if not reduce_motion:
        hero.modulate.a = 0.0
        var reveal := create_tween()
        reveal.tween_property(hero, "modulate:a", 1.0, 0.3)
    # ---- actions first ----
    for action in ResultsRules.actions(passed, id):
        match action:
            "next":
                var last_level: bool = played_level >= LevelData.max_level(id)
                var next_button := _button("CHOOSE A LEVEL" if last_level else "NEXT LEVEL", func(): _next_level(id, played_level), ACCENT, 60)
                next_button.name = "NextButton"
                next_button.icon = preload("res://assets/ui/next_level.png")
                next_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
                next_button.expand_icon = true
                content.add_child(next_button)
            "song":
                content.add_child(_button("PLAY SONG AGAIN", func(): _play_completed_rhythm_song(played_level), PANEL2, 52))
            "retry":
                var retry_button := _button("↻ RETRY LEVEL %d" % played_level, func(): _retry_level(id, played_level), PANEL2, 56)
                retry_button.name = "RetryButton"
                var replay_row := HBoxContainer.new()
                replay_row.add_theme_constant_override("separation", 8)
                replay_row.add_child(retry_button)
                retry_button.size_flags_stretch_ratio = 1.6
                var levels_button := _button("LEVELS", func(): level_picker_page(id), PANEL2, 56)
                levels_button.name = "LevelsButton"
                replay_row.add_child(levels_button)
                content.add_child(replay_row)
            "home":
                var home_button := _menu_button("BACK TO MINIVERSE", home, PANEL2, "home")
                home_button.name = "HomeButton"
                content.add_child(home_button)
    _result_ad_button(reward)
    # ---- what you earned ----
    _result_notices(id, passed)
    if passed:
        _haptic(60)
    if passed and not reduce_motion:
        # It plays once over the whole screen, then removes itself.
        var celebration: Control = EffectArt.make(equipped_effect)
        celebration.name = "VictoryEffect"
        celebration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        add_child(celebration)
    if id == "rhythm" and passed:
        _play_completed_rhythm_song(played_level)


# Every one-time notice from the round as a compact card; each is shown once and cleared.
func _result_notices(id: String, passed: bool) -> void:
    if level_up_notice != "":
        _fantasy_reward_card("NEW PLAYER LEVEL!", level_up_notice, "ready")
        level_up_notice = ""
    if not achievement_new.is_empty():
        _fantasy_reward_card("NEW ACHIEVEMENT!", " • ".join(achievement_new) + "\nBonus coins and XP added to your wallet.", "ready")
    if new_song_notice != "":
        _fantasy_reward_card("NEW SONG UNLOCKED!", new_song_notice, "ready")
        new_song_notice = ""
    if title_earned_notice != "":
        _fantasy_reward_card("NEW TITLE!", title_earned_notice + "\nChoose it in Profile > Customize > Titles.", "ready")
        title_earned_notice = ""
    if mastery_rank_notice != "":
        _fantasy_reward_card("NEW MASTERY RANK!", mastery_rank_notice, "ready")
        mastery_rank_notice = ""
    if game_goal_notice != "":
        _fantasy_reward_card("GAME ACHIEVEMENT READY!", game_goal_notice, "ready")
        var goals_button := _button("VIEW ACHIEVEMENTS", func(): _select_achievement_game(id), Color("#34d399"), 52)
        goals_button.name = "GameAchievementsButton"
        content.add_child(goals_button)
        game_goal_notice = ""
    if replay_notice != "":
        _milestone_celebration(replay_notice)
    if replay_reward_note != "":
        _fantasy_reward_card("REPLAY", replay_reward_note)
        replay_reward_note = ""
    if cosmetic_earned_notice != "":
        _fantasy_reward_card("NEW LOOK UNLOCKED!", cosmetic_earned_notice, "ready")
        cosmetic_earned_notice = ""
    if discovery_notice != "":
        _fantasy_reward_card("FIRST PLAY BONUS!", discovery_notice, "ready")
        discovery_notice = ""
    if daily_feature_notice != "":
        _fantasy_reward_card("DAILY DASH", daily_feature_notice, "ready")
        daily_feature_notice = ""
    for mission in _mission_definitions():
        var mission_id: String = str(mission["id"])
        if not mission_claimed.has(mission_id) and int(mission_progress.get(mission_id, 0)) >= int(mission["target"]):
            _fantasy_reward_card("DAILY MISSION COMPLETE!", "%s. Claim your bonus in Daily Missions." % str(mission["title"]), "ready")
    if challenge_ready_notice != "":
        _fantasy_reward_card("CHALLENGE REWARD READY!", challenge_ready_notice, "ready")
        var collect_button := _button("COLLECT REWARDS", _rewards_hub, Color("#34d399"), 52)
        collect_button.name = "CollectButton"
        content.add_child(collect_button)
        challenge_ready_notice = ""
    _replay_progress_widget(id, int(game_play_counts.get(id, 0)))


func _result_tip(id: String, passed: bool, stars_earned: int) -> String:
    if passed:
        return "Outstanding! Three stars earned." if stars_earned == 3 else "Level cleared! Replay to aim for three stars."
    var hints := {
        "fast": "Tip: Keep your combo going by tapping targets quickly.",
        "stack": "Tip: Watch the edges and time each drop carefully.",
        "whack": "Tip: Avoid the snakes and focus on safe moles.",
        "merge": "Tip: Build bigger merges to reach the score target.",
        "snake": "Tip: Plan your turns before you reach the wall.",
        "hopper": "Tip: Aim for the center of each platform.",
        "rhythm": "Tip: Tap when notes enter the glowing catch zone.",
        "dodge": "Tip: Keep moving to avoid falling hazards.",
        "bubble": "Tip: Match three touching bubbles of one color; plan each shot."
    }
    return str(hints.get(id, "Try again — every attempt helps you improve."))

# Goes on from the level just played. After the last one, the player chooses what to play.
func _next_level(id: String, played_level: int) -> void:
    if played_level >= LevelData.max_level(id):
        level_picker_page(id)
    else:
        _play_level(id, played_level + 1)


# Plays any unlocked level. Only a win on the current level counts as progress (see Difficulty.complete).
func _play_level(id: String, chosen: int) -> void:
    Difficulty.clear_retry_level(id)
    var current: int = Difficulty.level(id)
    if chosen < 1 or chosen > current:
        return
    if chosen == current:
        launch(id)
    else:
        _retry_level(id, chosen)


func _retry_level(id: String, played_level: int) -> void:
    Difficulty.set_retry_level(id, played_level)
    launch(id)

func _game_data(id: String) -> Dictionary:
    for g in GAMES:
        if g.id == id:
            return g
    return {}

func _game_name(id: String) -> String:
    var data := _game_data(id)
    if not data.is_empty():
        return str(data.title)
    return "Mini-game"

func _grant_milestone_cosmetics(show_notice: bool = false) -> void:
    var newly_unlocked: Array[String] = []
    for item in SHOP_THEMES:
        var required: int = int(item.get("level_required", 0))
        var cosmetic_id: String = str(item["id"])
        if required > 0 and level >= required and not owned_themes.has(cosmetic_id):
            owned_themes[cosmetic_id] = true
            newly_unlocked.append(str(item["name"]))
    # Looks earned by clearing levels or claiming achievements. Other kinds are checked when they are shown.
    for kind in ["theme", "avatar", "effect", "frame", "name_style", "banner", "decoration", "background"]:
        for item in Economy.CATALOGS[kind]:
            if not _owned_items(kind).has(str(item["id"])) and Economy.unlock_type(item) == "earned" and _item_goal_met(item):
                _owned_items(kind)[str(item["id"])] = true
                cosmetic_earned_notice += ("" if cosmetic_earned_notice == "" else "\n") + "%s is yours. Find it in %s." % [str(item["name"]) + {"name_style": " name style", "banner": " banner", "decoration": " decoration", "effect": " victory effect", "background": " menu background"}.get(kind, ""), {"decoration": "Shop > Decor", "effect": "Shop > Effects", "background": "Shop > Backgrounds", "frame": "Shop > Frames", "name_style": "Shop > Names", "banner": "Shop > Banners"}.get(kind, "the Shop")]
    if show_notice and not newly_unlocked.is_empty():
        var names: String = ", ".join(newly_unlocked)
        level_up_notice += "\nExclusive theme unlocked: " + names + "! Find it in Shop > Themes."


# Increasing XP requirements keep early levels approachable without letting
# one unusually high score skip most of the early progression.
func _xp_for_level(player_level: int) -> int:
    var completed: int = maxi(0, player_level - 1)
    return 200 * completed + 50 * completed * (completed - 1) / 2

func _xp_to_next_level(player_level: int) -> int:
    return 200 + 50 * maxi(0, player_level - 1)

func _level_from_xp(total_xp: int) -> int:
    var result: int = 1
    while total_xp >= _xp_for_level(result + 1):
        result += 1
    return result

func _level_xp_progress() -> int:
    return maxi(0, xp - _xp_for_level(level))


func _apply_level_rewards() -> void:
    # This runs before each save, after gameplay or claimed XP changes.
    # Existing players are baselined at their saved level when first loading
    # this feature, so old progress is never rewarded twice.
    var actual_level: int = maxi(1, _level_from_xp(xp))
    level = actual_level
    if actual_level <= last_rewarded_level:
        return
    var total_bonus: int = 0
    var gained: int = actual_level - last_rewarded_level
    for earned_level in range(last_rewarded_level + 1, actual_level + 1):
        total_bonus += Economy.level_up_coins(earned_level)
    coins += total_bonus
    last_rewarded_level = actual_level
    level_up_notice = "LEVEL UP! Reached level %d (+%d levels). Bonus: +%d coins!" % [actual_level, gained, total_bonus]
    _grant_milestone_cosmetics(true)


const SAVE_VERSION := 2
# 2 = the 62.0 rules. Saves without it are upgraded by _upgrade_achievement_rules().
const ACHIEVEMENT_RULES := 2

# Crash-safe save: write a temp file, verify it parses, keep the previous save as a
# backup, then swap it into place. A failed or interrupted write never destroys progress.
func _write_save_safely(sv_text: String) -> void:
    var sv_tmp := "miniverse_save.json.tmp"
    var sv_main := "miniverse_save.json"
    var sv_bak := "miniverse_save.json.bak"
    var sv_file := FileAccess.open("user://" + sv_tmp, FileAccess.WRITE)
    if sv_file == null:
        push_warning("MiniVerse: could not open temporary save file; progress not saved this time.")
        return
    sv_file.store_string(sv_text)
    sv_file.close()
    var sv_check := FileAccess.open("user://" + sv_tmp, FileAccess.READ)
    if sv_check == null:
        return
    var sv_parsed = JSON.parse_string(sv_check.get_as_text())
    sv_check.close()
    var sv_dir := DirAccess.open("user://")
    if typeof(sv_parsed) != TYPE_DICTIONARY or sv_dir == null:
        push_warning("MiniVerse: temporary save failed verification; keeping the previous save.")
        if sv_dir != null:
            sv_dir.remove(sv_tmp)
        return
    if sv_dir.file_exists(sv_main):
        if sv_dir.file_exists(sv_bak):
            sv_dir.remove(sv_bak)
        sv_dir.copy("user://" + sv_main, "user://" + sv_bak)
        sv_dir.remove(sv_main)
    if sv_dir.rename(sv_tmp, sv_main) != OK:
        # Last resort: restore from the verified temp file contents.
        var sv_direct := FileAccess.open("user://" + sv_main, FileAccess.WRITE)
        if sv_direct != null:
            sv_direct.store_string(sv_text)
            sv_direct.close()

func _read_save_dictionary(sv_path: String):
    if not FileAccess.file_exists(sv_path):
        return null
    var sv_file := FileAccess.open(sv_path, FileAccess.READ)
    if sv_file == null:
        return null
    var sv_data = JSON.parse_string(sv_file.get_as_text())
    sv_file.close()
    if typeof(sv_data) == TYPE_DICTIONARY:
        return sv_data
    return null

func _save():
    _apply_level_rewards()
    _keep_titles_and_badges()
    _grant_milestone_cosmetics()
    _write_save_safely(JSON.stringify({"save_version":SAVE_VERSION,"achievement_rules":ACHIEVEMENT_RULES,"earned_titles":earned_titles,"earned_badges":earned_badges,"coins":coins,"xp":xp,"level":level,"xp_curve_version":2,"last_rewarded_level":last_rewarded_level,"best_scores":best_scores,"best_stars":best_stars,"level_records":level_records,"level_rounds":level_rounds,"level_wins":level_wins,"level_stars":level_stars,"replay_milestones_claimed":replay_milestones_claimed,"recent_games":recent_games,"favorite_games":favorite_games,"discovery_rewards_claimed":discovery_rewards_claimed,"collection_milestones_claimed":collection_milestones_claimed,"seen_tutorials":seen_tutorials,"sound_enabled":sound_enabled,"music_enabled":music_enabled,"master_volume":master_volume,"haptics_enabled":haptics_enabled,"reduce_motion":reduce_motion,"show_background_glow":show_background_glow,"compact_menus":compact_menus,"show_header_tagline":show_header_tagline,"equipped_background":equipped_background,"equipped_banner":equipped_banner,"equipped_banner_decoration":equipped_banner_decoration,"custom_player_name":custom_player_name,"custom_player_motto":custom_player_motto,"equipped_name_style":equipped_name_style,"showcased_badge":showcased_badge,"showcased_game":showcased_game,"owned_name_styles":owned_name_styles,"owned_banner_decorations":owned_banner_decorations,"banner_animation_enabled":banner_animation_enabled,"owned_backgrounds":owned_backgrounds,"owned_banners":owned_banners,"achievement_claimed":achievement_claimed,"total_games_played":total_games_played,"total_wins":total_wins,"game_play_counts":game_play_counts,"game_win_counts":game_win_counts,"mastery_rewards_claimed":mastery_rewards_claimed,"game_achievement_claimed":game_achievement_claimed,"owned_themes":owned_themes,"equipped_theme":equipped_theme,"owned_avatars":owned_avatars,"equipped_avatar":equipped_avatar,"owned_avatar_frames":owned_avatar_frames,"equipped_avatar_frame":equipped_avatar_frame,"equipped_profile_badge":equipped_profile_badge,"cosmetic_rewards_claimed":cosmetic_rewards_claimed,"owned_effects":owned_effects,"equipped_effect":equipped_effect,"mission_day":mission_day,"mission_progress":mission_progress,"mission_claimed":mission_claimed,"daily_bonus_progress":daily_bonus_progress,"daily_bonus_claimed":daily_bonus_claimed,"login_last_claim":login_last_claim,"login_streak":login_streak,"login_total_claims":login_total_claims,"equipped_title":equipped_title,"weekly_key":weekly_key,"weekly_progress":weekly_progress,"weekly_claimed":weekly_claimed,"weekly_games":weekly_games,"challenge_streak":challenge_streak,"challenge_streak_last_day":challenge_streak_last_day,"daily_feature_reward_day":daily_feature_reward_day,"daily_feature_history":daily_feature_history,"purchase_ledger":purchase_ledger,"owned_games":owned_games,"ad_state":ad_state}))

func _load_save():
    var data = _read_save_dictionary(SAVE_PATH)
    if data == null:
        # Missing or unreadable main save: recover from the automatic backup if one exists.
        data = _read_save_dictionary(SAVE_PATH + ".bak")
        if data != null:
            push_warning("MiniVerse: main save unreadable; restored from backup.")
    elif not data.has("save_version"):
        # First load of a pre-v2 save: keep an untouched copy of the original file.
        var sv_dir := DirAccess.open("user://")
        if sv_dir != null and not sv_dir.file_exists("miniverse_save.pre_v2.json"):
            sv_dir.copy("user://miniverse_save.json", "user://miniverse_save.pre_v2.json")
    if typeof(data) == TYPE_DICTIONARY:
        level_records = data.get("level_records", {})
        level_rounds = data.get("level_rounds", {})
        level_wins = data.get("level_wins", {})
        level_stars = data.get("level_stars", {})
        if typeof(level_stars) != TYPE_DICTIONARY:
            level_stars = {}
        replay_milestones_claimed = data.get("replay_milestones_claimed", {})
        if typeof(level_records) != TYPE_DICTIONARY:
            level_records = {}
        if typeof(level_rounds) != TYPE_DICTIONARY:
            level_rounds = {}
        if typeof(level_wins) != TYPE_DICTIONARY:
            level_wins = {}
        if typeof(replay_milestones_claimed) != TYPE_DICTIONARY:
            replay_milestones_claimed = {}
        daily_feature_reward_day = str(data.get("daily_feature_reward_day", ""))
        daily_feature_history = data.get("daily_feature_history", {})
        if typeof(daily_feature_history) != TYPE_DICTIONARY:
            daily_feature_history = {}
        purchase_ledger = MonetizationRules.clean_ledger(data.get("purchase_ledger", []))
        ad_state = MonetizationRules.clean_ad_state(data.get("ad_state", {}))
        login_last_claim = str(data.get("login_last_claim", ""))
        login_streak = int(data.get("login_streak", 0))
        login_total_claims = int(data.get("login_total_claims", 0))
        equipped_title = str(data.get("equipped_title", "explorer"))
        weekly_key = str(data.get("weekly_key", ""))
        weekly_progress = data.get("weekly_progress", {})
        weekly_claimed = data.get("weekly_claimed", {})
        weekly_games = data.get("weekly_games", {})
        challenge_streak = int(data.get("challenge_streak", 0))
        challenge_streak_last_day = str(data.get("challenge_streak_last_day", ""))
        _weekly_reset_if_needed()
        mission_day = str(data.get("mission_day", ""))
        mission_progress = data.get("mission_progress", {})
        mission_claimed = data.get("mission_claimed", {})
        daily_bonus_progress = int(data.get("daily_bonus_progress", 0))
        daily_bonus_claimed = bool(data.get("daily_bonus_claimed", false))
        _mission_reset_if_needed()
        sound_enabled = bool(data.get("sound_enabled", true))
        music_enabled = bool(data.get("music_enabled", true))
        master_volume = clampi(int(data.get("master_volume", 100)), 0, 100)
        haptics_enabled = bool(data.get("haptics_enabled", true))
        reduce_motion = bool(data.get("reduce_motion", false))
        show_background_glow = bool(data.get("show_background_glow", true))
        compact_menus = bool(data.get("compact_menus", false))
        show_header_tagline = bool(data.get("show_header_tagline", true))
        equipped_background = str(data.get("equipped_background", "midnight"))
        equipped_banner = str(data.get("equipped_banner", "starlight"))
        equipped_banner_decoration = str(data.get("equipped_banner_decoration", "sparkles"))
        custom_player_name = str(data.get("custom_player_name", "Player")).strip_edges().substr(0, 18)
        if custom_player_name.is_empty():
            custom_player_name = "Player"
        custom_player_motto = str(data.get("custom_player_motto", "Small games. Big fun."))
        equipped_name_style = str(data.get("equipped_name_style", "classic"))
        showcased_badge = str(data.get("showcased_badge", "none"))
        showcased_game = str(data.get("showcased_game", "none"))
        if showcased_game != "none":
            var valid_showcase_game: bool = false
            for g in GAMES:
                if str(g.id) == showcased_game:
                    valid_showcase_game = true
                    break
            if not valid_showcase_game:
                showcased_game = "none"
        if not (["none"] + PROFILE_BADGES.map(func(badge): return str(badge["id"]))).has(showcased_badge):
            showcased_badge = "none"
        owned_name_styles = data.get("owned_name_styles", {})
        if typeof(owned_name_styles) != TYPE_DICTIONARY:
            owned_name_styles = {}
        if Economy.find_item("name_style", equipped_name_style).is_empty():
            equipped_name_style = "classic".strip_edges().substr(0, 48)
        owned_banner_decorations = data.get("owned_banner_decorations", {})
        if typeof(owned_banner_decorations) != TYPE_DICTIONARY:
            owned_banner_decorations = {}
        if Economy.find_item("decoration", equipped_banner_decoration).is_empty():
            equipped_banner_decoration = "sparkles"
        banner_animation_enabled = bool(data.get("banner_animation_enabled", true))
        owned_backgrounds = data.get("owned_backgrounds", {})
        owned_banners = data.get("owned_banners", {})
        if typeof(owned_backgrounds) != TYPE_DICTIONARY:
            owned_backgrounds = {}
        if typeof(owned_banners) != TYPE_DICTIONARY:
            owned_banners = {}
        if Economy.find_item("background", equipped_background).is_empty():
            equipped_background = "midnight"
        if Economy.find_item("banner", equipped_banner).is_empty():
            equipped_banner = "starlight"
        coins = int(data.get("coins",0))
        xp = int(data.get("xp",0))
        level = int(data.get("level",1))
        if int(data.get("xp_curve_version", 1)) < 2:
            var old_level: int = maxi(1, level)
            var old_progress: int = clampi(xp - 100 * (old_level - 1), 0, 99)
            xp = _xp_for_level(old_level) + int(round(float(old_progress) * float(_xp_to_next_level(old_level)) / 100.0))
        last_rewarded_level = int(data.get("last_rewarded_level", level))
        last_rewarded_level = maxi(1, last_rewarded_level)
        favorite_games = data.get("favorite_games", {})
        if typeof(favorite_games) != TYPE_DICTIONARY:
            favorite_games = {}
        best_scores = data.get("best_scores",{})
        best_stars = data.get("best_stars",{})
        seen_tutorials = data.get("seen_tutorials",{})
        achievement_claimed = data.get("achievement_claimed", {})
        total_games_played = int(data.get("total_games_played", 0))
        total_wins = int(data.get("total_wins", 0))
        game_play_counts = data.get("game_play_counts", {})
        game_win_counts = data.get("game_win_counts", {})
        mastery_rewards_claimed = data.get("mastery_rewards_claimed", {})
        game_achievement_claimed = data.get("game_achievement_claimed", {})
        if typeof(game_achievement_claimed) != TYPE_DICTIONARY:
            game_achievement_claimed = {}
        if typeof(mastery_rewards_claimed) != TYPE_DICTIONARY:
            mastery_rewards_claimed = {}
        # Existing players already tried these games before this feature
        # existed; don't award retroactive first-play bonuses.
        collection_milestones_claimed = data.get("collection_milestones_claimed", {})
        if typeof(collection_milestones_claimed) != TYPE_DICTIONARY:
            collection_milestones_claimed = {}
        discovery_rewards_claimed = data.get("discovery_rewards_claimed", {})
        if typeof(discovery_rewards_claimed) != TYPE_DICTIONARY:
            discovery_rewards_claimed = {}
        for played_id in game_play_counts.keys():
            if int(game_play_counts[played_id]) > 0:
                discovery_rewards_claimed[str(played_id)] = true
        owned_games = {}
        var saved_games = data.get("owned_games", {})
        if typeof(saved_games) == TYPE_DICTIONARY:
            for saved_id in saved_games.keys():
                if not _game_data(str(saved_id)).is_empty():
                    owned_games[str(saved_id)] = true
        _keep_played_games()
        owned_themes = data.get("owned_themes", {"classic": true})
        owned_themes["classic"] = true
        owned_avatars = data.get("owned_avatars", {"star": true})
        owned_avatars["star"] = true
        owned_effects = data.get("owned_effects", {"classic": true})
        owned_effects["classic"] = true
        owned_avatar_frames = data.get("owned_avatar_frames", {"classic": true})
        if typeof(owned_avatar_frames) != TYPE_DICTIONARY:
            owned_avatar_frames = {"classic": true}
        owned_avatar_frames["classic"] = true
        earned_titles = data.get("earned_titles", {}) if typeof(data.get("earned_titles", {})) == TYPE_DICTIONARY else {}
        earned_badges = data.get("earned_badges", {}) if typeof(data.get("earned_badges", {})) == TYPE_DICTIONARY else {}
        # After every owned_* list has loaded, and before the equipped items are checked.
        if int(data.get("achievement_rules", 1)) < ACHIEVEMENT_RULES:
            _upgrade_achievement_rules(data)
        # Earned banners weren't saved before 68.0, and earned decorations weren't saved before 69.0. These were already
        # theirs, so they aren't announced.
        for banner_id in Economy.EARLIER_EARNED_BANNERS:
            if _item_goal_met(Economy.find_item("banner", banner_id)):
                owned_banners[banner_id] = true
        for background_id in Economy.EARLIER_EARNED_BACKGROUNDS:
            if _item_goal_met(Economy.find_item("background", background_id)):
                owned_backgrounds[background_id] = true
        for decoration_id in Economy.EARLIER_EARNED_DECORATIONS:
            if _item_goal_met(Economy.find_item("decoration", decoration_id)):
                owned_banner_decorations[decoration_id] = true
        _grant_milestone_cosmetics()
        _grant_purchased_looks()
        equipped_effect = str(data.get("equipped_effect", "classic"))
        if not owned_effects.has(equipped_effect):
            equipped_effect = "classic"
        equipped_avatar = str(data.get("equipped_avatar", "star"))
        cosmetic_rewards_claimed = data.get("cosmetic_rewards_claimed", {})
        if typeof(cosmetic_rewards_claimed) != TYPE_DICTIONARY:
            cosmetic_rewards_claimed = {}
        equipped_profile_badge = str(data.get("equipped_profile_badge", "rookie"))
        if not _badge_unlocked(equipped_profile_badge):
            equipped_profile_badge = "rookie"
        equipped_avatar_frame = str(data.get("equipped_avatar_frame", "classic"))
        if not owned_avatar_frames.has(equipped_avatar_frame):
            equipped_avatar_frame = "classic"
        if not owned_avatars.has(equipped_avatar):
            equipped_avatar = "star"
        equipped_theme = str(data.get("equipped_theme", "classic"))
        if not owned_themes.has(equipped_theme):
            equipped_theme = "classic"
        recent_games.clear()
        for saved_id in data.get("recent_games", []):
            if _game_data(str(saved_id)).size() > 0 and recent_games.size() < 3:
                recent_games.append(str(saved_id))
