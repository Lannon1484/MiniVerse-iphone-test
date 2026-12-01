extends SceneTree
# Phase 46: the redesigned Profile sub-pages - name styles, identity, decorations, banners, badges, titles, showcase, collection, milestones.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/profile_rules.gd")


func _initialize() -> void:
    # If a script error stops the test half-way, Godot would otherwise wait forever. Fail loudly after 3 minutes instead.
    create_timer(180.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish in 3 minutes (look for SCRIPT ERROR above)")
    push_error("QA_FAIL watchdog timeout")
    quit(3)

func _check(ok: bool, message: String) -> bool:
    if not ok:
        print("QA_FAIL " + message)
        push_error("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _collect(node: Node, out: Array, type_name: String) -> void:
    if node.is_class(type_name):
        out.append(node)
    for child in node.get_children():
        _collect(child, out, type_name)

func _texts(node: Node) -> Array:
    var labels: Array = []
    var buttons: Array = []
    _collect(node, labels, "Label")
    _collect(node, buttons, "Button")
    var texts: Array = []
    for l in labels:
        texts.append(str((l as Label).text))
    for b in buttons:
        texts.append(str((b as Button).text))
    return texts

func _button(node: Node, text: String) -> Button:
    var buttons: Array = []
    _collect(node, buttons, "Button")
    for b in buttons:
        if (b as Button).text == text:
            return b
    return null

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _has(main: Node, needle: String) -> bool:
    for t in _texts(main):
        if str(t).contains(needle):
            return true
    return false

func _starting(main: Node, prefix: String) -> Button:
    var buttons: Array = []
    _collect(main, buttons, "Button")
    for b in buttons:
        if (b as Button).text.begins_with(prefix):
            return b
    return null

func _cb(main: Node, card_name: String) -> Button:
    var card: Node = main.find_child(card_name, true, false)
    if card == null:
        return null
    var buttons: Array = []
    _collect(card, buttons, "Button")
    # Some cards have a Preview button first.
    return buttons[-1] if buttons.size() > 0 else null

func _open(main, section: String) -> void:
    main.profile_section = section
    main.player_profile()
    await _frames(3)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_46_profile_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    if not _check(Rules.button_for("equipped", 0, 0, 0, 1) == "EQUIPPED" and Rules.button_for("owned", 0, 0, 0, 1) == "EQUIP" and Rules.button_for("locked", 0, 5, 999, 1) == "REACH LEVEL 5" and Rules.button_for("locked", 120, 0, 130, 1) == "UNLOCK  120" and Rules.button_for("locked", 200, 0, 130, 1) == "NEED 70 MORE" and Rules.button_for("locked", 0, 5, 0, 5) == "UNLOCK  0", "cosmetic button wording"):
        return
    var ranks := [1, 5, 10, 20, 35, 50]
    if not _check(Rules.rank_index(1, ranks) == 0 and Rules.rank_index(5, ranks) == 1 and Rules.rank_index(9, ranks) == 1 and Rules.rank_index(50, ranks) == 5 and Rules.rank_index(99, ranks) == 5, "rank index follows the player level"):
        return
    if not _check(Rules.percent(5, 20) == 25 and Rules.percent(0, 0) == 0 and Rules.percent(20, 20) == 100, "percent never divides by zero"):
        return
    if not _check(Rules.reward_state(3, 4, false) == "locked" and Rules.reward_state(4, 4, false) == "ready" and Rules.reward_state(9, 4, true) == "claimed", "collection reward states"):
        return

    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)

    # ---- name styles ----
    main.level = 1
    main.coins = 260
    main.equipped_name_style = "classic"
    await _open(main, "name_styles")
    if not _check(_has(main, "CURRENT NAMEPLATE") and main.find_child("Cosmetic_mint", true, false) != null, "name styles page shows the nameplate and style cards"):
        return
    if not _check(_cb(main, "Cosmetic_classic").text == "EQUIPPED" and _cb(main, "Cosmetic_classic").disabled and _cb(main, "Cosmetic_mint").text == "UNLOCK  250" and _cb(main, "Cosmetic_gold").text == "SEE SUPPORTER PACK" and _cb(main, "Cosmetic_royal").text == "REACH LEVEL 5", "name style buttons: equipped, unlock, supporter pack, reach level"):
        return
    _cb(main, "Cosmetic_mint").pressed.emit()
    await _frames(3)
    if not _check(main.coins == 10 and main.equipped_name_style == "mint" and main.owned_name_styles.has("mint"), "unlocking Mint costs 250 and equips it"):
        return
    _cb(main, "Cosmetic_rose").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_name_style == "rose" and main.coins == 10, "equipping an owned style is free"):
        return
    _cb(main, "Cosmetic_royal").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_name_style == "rose" and _has(main, "Reach level 5"), "a level-locked style explains what is needed"):
        return

    # ---- identity ----
    await _open(main, "identity")
    var name_input: LineEdit = main.find_child("NameInput", true, false)
    var motto_input: LineEdit = main.find_child("MottoInput", true, false)
    if not _check(main.find_child("IdentityPreview", true, false) != null and name_input != null and motto_input != null, "identity page has a live preview and two fields"):
        return
    name_input.text = "Zed"
    motto_input.text = "Hello world"
    _starting(main, "SAVE NAME").pressed.emit()
    await _frames(3)
    if not _check(main.custom_player_name == "Zed" and main.custom_player_motto == "Hello world" and _has(main, "Your identity has been saved"), "saving changes the name and motto"):
        return
    (main.find_child("NameInput", true, false) as LineEdit).text = "   "
    _starting(main, "SAVE NAME").pressed.emit()
    await _frames(3)
    if not _check(main.custom_player_name == "Zed" and _has(main, "Please enter a player name"), "an empty name is refused"):
        return

    # ---- achievement milestones follow the number of games ----
    var every: int = main.GAMES.size() * main.GAME_ACHIEVEMENT_TIERS.size()
    var asc := true
    for i in range(1, main.ACHIEVEMENT_MILESTONES.size()):
        asc = asc and int(main.ACHIEVEMENT_MILESTONES[i]) > int(main.ACHIEVEMENT_MILESTONES[i - 1])
    var crown_goal := 0
    var all_goals: Array = []
    for list in [main.BANNER_DECORATIONS, main.PROFILE_BANNERS, main.AVATAR_FRAMES]:
        for item in list:
            if int(item.get("achievement_claims_required", 0)) > 0:
                all_goals.append(int(item["achievement_claims_required"]))
                crown_goal = maxi(crown_goal, int(item["achievement_claims_required"]))
    var goals_listed := true
    for g in all_goals:
        goals_listed = goals_listed and main.ACHIEVEMENT_MILESTONES.has(g)
    if not _check(asc and int(main.ACHIEVEMENT_MILESTONES[main.ACHIEVEMENT_MILESTONES.size() - 1]) == every and crown_goal == every and goals_listed, "the achievement milestones rise, the last one is every achievement (%d), and every cosmetic uses one" % every):
        return

    # ---- decorations ----
    main.coins = 0
    main.game_achievement_claimed = {}
    await _open(main, "decorations")
    var dec_ids := ["none", "sparkles", "hearts", "crown", "diamonds", "stars", "laurel", "master_flame", "master_gem", "achievement_star", "achievement_crown", "garland", "shells", "candy", "cobweb", "icicles", "dragon", "kitten", "lights", "butterflies", "blossom"]
    var missing := 0
    for id in dec_ids:
        if main.find_child("Cosmetic_" + id, true, false) == null:
            missing += 1
    if not _check(missing == 0 and _has(main, "YOUR CURRENT LOOK"), "all 21 decoration cards exist"):
        return
    var flame: Button = _cb(main, "Cosmetic_master_flame")
    var bars: Array = []
    _collect(main.find_child("Cosmetic_master_flame", true, false), bars, "ProgressBar")
    if not _check(flame.text == "LOCKED" and flame.disabled and bars.size() == 1 and _cb(main, "Cosmetic_crown").text == "NEED 350 MORE", "mastery decorations are locked with a progress bar; paid ones show what is missing"):
        return
    _cb(main, "Cosmetic_hearts").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_banner_decoration == "hearts", "a free decoration equips"):
        return

    # ---- banners ----
    main.equipped_banner = "starlight"
    main.coins = 0
    await _open(main, "banners")
    if not _check(_has(main, "CURRENTLY EQUIPPED") and main.find_child("Cosmetic_prism", true, false) != null and main.find_child("Cosmetic_achievement_legend", true, false) != null, "banner page lists all banners with previews"):
        return
    if not _check(_cb(main, "Cosmetic_starlight").disabled and _cb(main, "Cosmetic_prism").text == "NEED 250 MORE" and _cb(main, "Cosmetic_bronze_master").text == "LOCKED", "banner buttons"):
        return
    _cb(main, "Cosmetic_aurora").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_banner == "aurora", "a free banner equips"):
        return
    _cb(main, "Cosmetic_prism").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_banner == "aurora" and _has(main, "You need 250 more coins"), "an unaffordable banner explains why"):
        return

    # ---- badges ----
    for n in range(1, 26):
        main._set_level_stat(main.level_wins, "dice", str(n), 1)
    main.equipped_profile_badge = "rookie"
    await _open(main, "badges")
    if not _check(_has(main, "EARNED") and _cb(main, "Cosmetic_rookie").text == "EQUIPPED" and _cb(main, "Cosmetic_legend").text == "LOCKED" and _cb(main, "Cosmetic_legend").disabled and _cb(main, "Cosmetic_champion").text == "EQUIP", "badges: equipped, locked and equippable"):
        return
    _cb(main, "Cosmetic_champion").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_profile_badge == "champion" and _has(main, "Now displaying"), "equipping a badge works"):
        return

    # ---- titles ----
    main.level_wins = {}
    main.earned_titles = {}
    main.equipped_title = "explorer"
    await _open(main, "titles")
    if not _check(main.find_child("Title_explorer", true, false) != null and _cb(main, "Title_regular") == null, "titles: a locked title has no button"):
        return
    for n in range(1, 11):
        main._set_level_stat(main.level_wins, "dice", str(n), 1)
    await _open(main, "titles")
    if not _check(_cb(main, "Title_regular") != null and _cb(main, "Title_regular").text == "EQUIP", "a title unlocks after clearing 10 levels"):
        return
    _cb(main, "Title_regular").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_title == "regular", "equipping a title works"):
        return

    # ---- showcase ----
    main.showcased_badge = "none"
    main.showcased_game = "none"
    await _open(main, "showcase")
    var first_game: String = str(main.GAMES[0]["id"])
    var eleventh_game: String = str(main.GAMES[10]["id"])
    if not _check(main.find_child("ShowcaseSummary", true, false) != null and main.find_child("ShowGame_" + first_game, true, false) != null and main.find_child("ShowGame_" + eleventh_game, true, false) == null, "showcase lists 10 games first"):
        return
    if not _check(_starting(main, "SHOW MORE") != null, "showcase has SHOW MORE"):
        return
    _starting(main, "SHOW MORE").pressed.emit()
    await _frames(3)
    if not _check(main.find_child("ShowGame_" + eleventh_game, true, false) != null, "SHOW MORE reveals more games"):
        return
    _cb(main, "ShowGame_" + first_game).pressed.emit()
    await _frames(3)
    if not _check(main.showcased_game == first_game and _cb(main, "ShowGame_" + first_game).disabled and _starting(main, "CLEAR FEATURED GAME") != null, "featuring a game marks it and offers CLEAR"):
        return
    _cb(main, "Cosmetic_badge_rookie").pressed.emit()
    await _frames(3)
    if not _check(main.showcased_badge == "rookie" and _cb(main, "Cosmetic_badge_rookie").text == "FEATURED" and _cb(main, "Cosmetic_badge_legend").text == "LOCKED", "featuring a badge"):
        return
    _starting(main, "CLEAR FEATURED BADGE").pressed.emit()
    await _frames(3)
    if not _check(main.showcased_badge == "none", "clearing the featured badge"):
        return

    # ---- collection ----
    main.cosmetic_rewards_claimed = {}
    main.coins = 0
    await _open(main, "collection")
    if not _check(_has(main, "COLLECTION OVERVIEW") and _has(main, "COLLECTION REWARDS") and main.find_child("Reward_4", true, false) != null and main.find_child("Reward_16", true, false) != null, "collection shows the overview and four reward rows"):
        return
    var claim: Button = _starting(main, "CLAIM ALL")
    if not _check(claim != null, "a ready collection reward offers CLAIM ALL"):
        return
    claim.pressed.emit()
    await _frames(2)
    if not _check(main.coins >= 10 and main.cosmetic_rewards_claimed.has("4"), "claiming pays the collection reward"):
        return

    # ---- milestones ----
    main.level = 1
    await _open(main, "milestones")
    if not _check(_has(main, "PLAYER RANKS") and _has(main, "TITLES TO EARN") and _has(main, "EXCLUSIVE THEMES") and main.find_child("Rank_0", true, false) != null and main.find_child("Rank_5", true, false) != null, "milestones page has ranks, themes and titles to earn"):
        return
    var rank0: Node = main.find_child("Rank_0", true, false)
    var rank_texts := _texts(rank0)
    if not _check(rank_texts.any(func(t): return str(t).contains("CURRENT")), "the current rank is marked"):
        return
    if not _check(_has(main, "Victory Champion") and _has(main, "IN PROGRESS"), "titles to earn show their state"):
        return

    # ---- every page still opens and has a back button ----
    for key in Rules.CUSTOMIZE_SECTIONS:
        await _open(main, key)
        if not _check(main.current_tab == "profile" and _starting(main, "BACK TO CUSTOMIZATION") != null, "page opens with a back button: " + key):
            return
    print("QA_ALL_PASS profile_pages")
    quit(0)
