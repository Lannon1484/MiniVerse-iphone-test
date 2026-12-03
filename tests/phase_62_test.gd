extends SceneTree
# Phase 62: achievements reward new levels, stars and variety. Losing and replaying don't unlock them, and players keep
# everything they unlocked under the old rules.
# Uses the real result, save, load and screen code. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Economy = preload("res://scripts/economy.gd")
const LevelData = preload("res://scripts/level_data.gd")
const SAVE := "user://miniverse_save.json"
var failures := 0
var main

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(150.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish (look for SCRIPT ERROR above)")
    quit(3)

func _check(ok: bool, message: String) -> void:
    if ok:
        print("QA_PASS " + message)
    else:
        failures += 1
        print("QA_FAIL " + message)

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _open_main():
    var m = Main.new()
    root.add_child(m)
    m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(5)
    m.sound_enabled = false
    m.reduce_motion = true
    return m

func _fresh() -> void:
    main.reset_progress()
    for game in main.GAMES:
        main.seen_tutorials[str(game.id)] = true
    await _frames(1)

func _text(node: Node = null) -> String:
    var from: Node = main.content if node == null else node
    var out := ""
    for label in from.find_children("*", "Label", true, false):
        out += (label as Label).text + "|"
    for button in from.find_children("*", "Button", true, false):
        out += (button as Button).text + "|"
    return out

func _press(starts_with: String) -> bool:
    for node in main.content.find_children("*", "Button", true, false):
        if (node as Button).text.begins_with(starts_with):
            (node as Button).pressed.emit()
            return true
    return false

func _lose(id: String) -> void:
    main._finished(id, 0, {"completed": false})
    await _frames(1)

func _win(id: String) -> void:
    main._finished(id, maxi(500, main._level_goal(id, Difficulty.level(id)) * 2), {"completed": true})
    await _frames(1)

# Marks levels as cleared, the way finished rounds are recorded.
func _clear_levels(m, id: String, count: int, stars: int = 2) -> void:
    for n in range(1, count + 1):
        m._set_level_stat(m.level_wins, id, str(n), 1)
        m._set_level_stat(m.level_stars, id, str(n), stars)
    m.game_win_counts[id] = maxi(int(m.game_win_counts.get(id, 0)), count)

func _goal_looks_owned() -> Array:
    var out: Array = []
    for kind in Economy.CATALOGS:
        for item in Economy.CATALOGS[kind]:
            if Economy.unlock_type(item) == "earned" and int(item.get("level_required", 0)) == 0 and main._item_owned(kind, item):
                out.append("%s %s" % [kind, item["id"]])
    return out

func _titles() -> Array:
    return main.PROFILE_TITLES.filter(func(t): return main._title_unlocked(str(t["id"]))).map(func(t): return str(t["id"]))

func _badges() -> Array:
    return main.PROFILE_BADGES.filter(func(b): return main._badge_unlocked(str(b["id"]))).map(func(b): return str(b["id"]))

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_62_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = await _open_main()
    await _losing()
    await _replaying()
    await _main_list()
    await _game_goals()
    await _announcements()
    await _pages()
    await _titles_stay()
    _names_and_payouts()
    await _old_save()
    await _old_save_without_level_records()
    await _speed()
    main.queue_free()
    await _frames(5)
    print("QA_RESULT=" + ("PASS" if failures == 0 else "FAIL"))
    quit(0 if failures == 0 else 1)

func _losing() -> void:
    await _fresh()
    await _lose("fast")
    var filled := 0
    for i in range(3):
        var star: TextureRect = main.find_child("ResultStar_%d" % i, true, false)
        if str(star.texture.resource_path).contains("star_filled"):
            filled += 1
    _check(filled == 0 and int(main.best_stars.get("fast", 0)) == 0, "a lost round gives no stars (shown %d, saved %d)" % [filled, int(main.best_stars.get("fast", 0))])
    for game in main.GAMES:
        await _lose(str(game.id))
    for i in range(60):
        await _lose("lights")
    main._claim_all_game_achievements()
    await _frames(1)
    _check(main.total_wins == 0 and main._game_achievements_ready() == 0 and _goal_looks_owned().is_empty(), "losing every game unlocks no game achievements or looks: %s" % [_goal_looks_owned()])
    _check(_titles() == ["explorer"], "losing earns no titles: %s" % [_titles()])
    _check(not _badges().has("veteran") and not _badges().has("champion"), "losing earns no win badges: %s" % [_badges()])
    await _win("dice")
    _check(int(main.best_stars.get("dice", 0)) >= 1, "a win still saves its stars")

func _replaying() -> void:
    await _fresh()
    for i in range(60):
        main._play_level("lights", 1)
        await _win("lights")
    main._claim_all_game_achievements()
    main._claim_all_mastery_rewards()
    await _frames(1)
    _check(main.level_wins["lights"].size() == 1 and _goal_looks_owned().is_empty(), "60 wins on one level unlock no looks: %s" % [_goal_looks_owned()])
    _check(main._mastery_tier_name("lights") == "Newcomer", "replaying one level doesn't raise mastery: %s" % main._mastery_tier_name("lights"))
    _check(_titles() == ["explorer"], "replaying one level earns no titles: %s" % [_titles()])
    await _fresh()
    _clear_levels(main, "lights", 10)
    _clear_levels(main, "dice", 5)
    _check(main._total_levels_cleared() == 15 and main._item_owned("banner", Economy.find_item("banner", "bronze_master")), "15 different levels unlock the first look")
    _check(main._mastery_tier_name("lights") == "Silver", "10 different levels reach Silver: %s" % main._mastery_tier_name("lights"))
    # Records the game should not count.
    main.level_wins["lights"]["51"] = 1
    main.level_wins["lights"]["0"] = 1
    main.level_wins["not_a_game"] = {"1": 1}
    main.level_stars["lights"]["12"] = 0
    _check(main._total_levels_cleared() == 15, "only real, cleared levels count: %d" % main._total_levels_cleared())

func _main_list() -> void:
    await _fresh()
    var single: Array = []
    for item in main.ACHIEVEMENT_INFO:
        for game in main.GAMES:
            if str(item["id"]).contains(str(game.id)) and str(item["id"]).begins_with("game_") or str(item["desc"]).contains(str(game.title)):
                single.append(item["id"])
    _check(single.is_empty() and not main.ACHIEVEMENT_INFO.any(func(a): return a["id"] == "score_500"), "no main achievement needs one particular game or a fixed score: %s" % [single])
    # 40 games that used to be left out.
    var old_ten := ["fast", "merge", "stack", "memory", "whack", "sort", "snake", "dots", "hopper", "rhythm"]
    for game in main.GAMES:
        if not old_ten.has(str(game.id)):
            _clear_levels(main, str(game.id), 50, 3)
            main.game_play_counts[str(game.id)] = 50
    main.total_wins = 2000
    main.total_games_played = 2000
    main._award_achievements()
    var missing: Array = main.ACHIEVEMENT_INFO.filter(func(a): return not main.achievement_claimed.has(a["id"])).map(func(a): return str(a["desc"]))
    _check(missing == ["Win in all 50 games."], "any 40 games can earn everything except winning in all 50: %s" % [missing])
    # Beginner wins in ten games must not finish the list.
    await _fresh()
    for id in old_ten:
        for i in range(3):
            await _win(id)
    var earned: int = main.ACHIEVEMENT_INFO.filter(func(a): return main.achievement_claimed.has(a["id"])).size()
    _check(earned >= 6 and earned <= main.ACHIEVEMENT_INFO.size() * 2 / 3, "30 wins earn a good start, not the whole list (%d / %d)" % [earned, main.ACHIEVEMENT_INFO.size()])
    # Every goal unlocks exactly at its target.
    var wrong: Array = []
    for item in main.ACHIEVEMENT_INFO:
        if not item.has("stat"):
            wrong.append(str(item["id"]) + " has no goal")
            continue
        await _fresh()
        _set_stat(str(item["stat"]), int(item["goal"]) - 1)
        var before: bool = main._achievement_unlocked(str(item["id"]))
        await _fresh()
        _set_stat(str(item["stat"]), int(item["goal"]))
        if before or not main._achievement_unlocked(str(item["id"])):
            wrong.append(item["id"])
        if int(item["goal"]) > 1 and not str(item["desc"]).replace(",", "").contains(str(item["goal"])):
            wrong.append(str(item["id"]) + " text")
    _check(wrong.is_empty(), "each main achievement unlocks at the number in its text: %s" % [wrong])

func _set_stat(stat: String, value: int) -> void:
    match stat:
        "rounds": main.total_games_played = value
        "wins": main.total_wins = value
        "games_played":
            for i in range(value): main.game_play_counts[str(main.GAMES[i].id)] = 1
        "games_won":
            for i in range(value): _clear_levels(main, str(main.GAMES[i].id), 1)
        "top_level": _clear_levels(main, "dice", value)
        "levels", "three_star":
            var left := value
            for game in main.GAMES:
                _clear_levels(main, str(game.id), mini(left, 50), 3)
                left -= mini(left, 50)
                if left <= 0:
                    break

func _game_goals() -> void:
    await _fresh()
    var id := "golf"
    _check(main.GAME_ACHIEVEMENT_TIERS.size() == 4 and not main.GAME_ACHIEVEMENT_TIERS.any(func(t): return str(t["type"]) == "plays"), "each game has four goals, and none is only for playing")
    main.game_play_counts[id] = 500
    main.game_win_counts[id] = 0
    _check(main._game_achievements_ready() == 0, "playing a game many times completes none of its goals")
    _clear_levels(main, id, 1, 1)
    _check(main._game_achievements_ready() == 1, "clearing the first level completes one")
    _clear_levels(main, id, 10, 2)
    _check(main._game_achievements_ready() == 2, "clearing level 10 completes the second")
    _clear_levels(main, id, 10, 3)
    _check(main._game_achievements_ready() == 3, "3 stars on 10 levels completes the third")
    _clear_levels(main, id, 50, 3)
    _check(main._game_achievements_ready() == 4, "the last goal completes too")
    var hardest := 0
    for tier in main.GAME_ACHIEVEMENT_TIERS:
        hardest = maxi(hardest, int(tier["target"]))
    _check(hardest <= 15, "no game's four goals go past level 15, which casual bots can win in every game (%d)" % hardest)
    var coins: int = main.coins
    main._claim_all_game_achievements()
    var paid: int = main.coins - coins
    main._claim_all_game_achievements()
    _check(paid == 22 and main.coins == coins + paid, "a game's four goals pay 22 coins, once (%d)" % paid)

func _announcements() -> void:
    await _fresh()
    await _win("lights")
    var text := _text()
    _check(text.contains("GAME ACHIEVEMENT READY!") and text.contains(str(main.GAME_ACHIEVEMENT_TIERS[0]["name"])), "the results screen says when a game achievement is ready")
    _check(main.find_child("GameAchievementsButton", true, false) != null, "and has a button to claim it")
    var nav := ""
    for node in main.find_children("*", "Button", true, false):
        if (node as Button).text.begins_with("Spoils"):
            nav = (node as Button).text
    _check(main._earn_tile_badge_count("achievements") == 1 and main._rewards_ready_count() >= 2 and nav.begins_with("Spoils "), "ready game achievements are counted on the Spoils tab and tile (%s)" % nav)
    if main.find_child("GameAchievementsButton", true, false) != null:
        main.find_child("GameAchievementsButton", true, false).pressed.emit()
        await _frames(2)
    _check(_text().contains("CLAIM ALL") and _text().contains("Lantern Lights"), "the button opens that game's achievements")
    await _win("lights")
    await _win("lights")
    _check(_text().contains("NEW MASTERY RANK!") and _text().contains("Spoils > Mastery"), "a new mastery rank is announced, with where to claim it")
    main._play_level("lights", 1)
    await _win("lights")
    _check(not _text().contains("NEW MASTERY RANK!") and not _text().contains("GAME ACHIEVEMENT READY!"), "a replay doesn't announce them again")
    await _fresh()
    _clear_levels(main, "dice", 9)
    main.level_wins["lights"] = {}
    Difficulty.reset_game("lights")
    await _win("lights")
    _check(_text().contains("NEW TITLE!") and _text().contains("Profile > Customize"), "a new title is announced, with where to find it")

func _pages() -> void:
    await _fresh()
    _clear_levels(main, "dice", 7, 3)
    main.earn_achievement_filter = "ALL"
    main.earn_achievement_pages = 5
    main.achievements()
    await _frames(3)
    var bars: int = main.content.find_children("AchievementProgress*", "ProgressBar", true, false).size()
    _check(bars == main.ACHIEVEMENT_INFO.size() and _text().contains("7 / 10"), "every unfinished main achievement shows its progress (%d bars)" % bars)
    _check(main.current_tab == "rewards" and main.find_child("AchievementTabGames", true, false) != null, "both lists are together in Spoils")
    if main.find_child("AchievementTabGames", true, false) != null:
        main.achievement_selected_game = ""
        main.find_child("AchievementTabGames", true, false).pressed.emit()
        await _frames(3)
    var text := _text()
    var listed := true
    for goal in main.ACHIEVEMENT_MILESTONES:
        listed = listed and text.contains(str(goal))
    _check(main.current_tab == "rewards" and text.contains("BACK TO SPOILS") and main.find_child("AchievementTabMain", true, false) != null and listed, "the game list is in Spoils and lists every look's goal, including 50")
    main._select_achievement_game("dice")
    await _frames(3)
    _check(_text().contains("7 / 10") and main.content.find_children("AchievementProgress*", "ProgressBar", true, false).size() >= 3, "a game's goals show their progress")
    main._earn_open("mastery")
    await _frames(3)
    _check(_text().contains("Game Mastery") and main.current_tab == "rewards" and _text().contains("BACK TO SPOILS"), "the Mastery tile opens mastery")
    main._open_profile_section("titles")
    await _frames(3)
    _check(_text().contains("7 / 10"), "locked titles show their progress")
    main._open_profile_section("games")
    await _frames(3)
    var clash: Array = []
    for name in ["APPRENTICE", "SPECIALIST", "EXPERT  ", "MASTER  "]:
        if _text().contains(name):
            clash.append(name)
    _check(clash.is_empty() and main.MASTERY_NAMES == ["Newcomer", "Bronze", "Silver", "Gold", "Diamond"], "mastery ranks have one set of names everywhere: %s" % [clash])
    var bad: Array = []
    for page in ["achievements", "games", "one game", "mastery", "one mastery", "titles", "badges", "milestones", "overview"]:
        match page:
            "achievements": main.achievements()
            "games":
                main.achievement_selected_game = ""
                main.game_achievements_page()
            "one game": main._select_achievement_game("dice")
            "mastery":
                main.mastery_selected_game = ""
                main.game_mastery_page()
            "one mastery": main._select_mastery_game("dice")
            "overview": main.progression_overview()
            _: main._open_profile_section(page)
        await _frames(4)
        if main.content.get_combined_minimum_size().x > main.lobby_scroll.size.x + 1.0:
            bad.append(page + " is too wide")
        for node in main.content.find_children("*", "Label", true, false):
            if (node as Label).get_theme_font_size("font_size") < 22:
                bad.append(page + " small text: " + (node as Label).text)
        if _text().contains("total wins") or _text().contains("combined wins"):
            bad.append(page + " still talks about total wins")
    _check(bad.is_empty(), "the pages fit and their text is big enough: %s" % [bad.slice(0, 4)])
    main._confirm_reset_levels()
    await _frames(2)
    _check(_text().contains("star") and _text().contains("titles"), "Reset All Levels says what happens to stars and titles")

func _titles_stay() -> void:
    await _fresh()
    _clear_levels(main, "dice", 25, 3)
    main._save()
    var before := _titles()
    var badges := _badges()
    main._reset_all_levels()
    main.level_wins = {}
    main.level_stars = {}
    main._save()
    _check(before.has("collector") and before.has("champion") and _titles() == before and _badges() == badges, "earned titles and badges are never lost: %s -> %s" % [before, _titles()])
    main.equipped_title = "collector"
    main._save()
    var again = await _open_main()
    _check(again._title_unlocked("collector") and again.equipped_title == "collector" and again._badge_unlocked("champion"), "they are still there after reopening the game")
    again.queue_free()
    await _frames(2)
    await _fresh()
    _check(_titles() == ["explorer"] and not _badges().has("champion"), "Erase Everything clears them")

func _names_and_payouts() -> void:
    var seen := {}
    var twice: Array = []
    var lists: Array = [main.ACHIEVEMENT_INFO.map(func(x): return x["title"]), main.GAME_ACHIEVEMENT_TIERS.map(func(x): return x["name"]), main.PROFILE_TITLES.map(func(x): return x["name"]),
        main.PROFILE_BADGES.map(func(x): return x["name"]), main.COLLECTION_MILESTONES.map(func(x): return x["title"]), main.MASTERY_TIERS.map(func(x): return x["name"]), main.PLAYER_RANK_NAMES]
    for list in lists:
        for name in list:
            if seen.has(name):
                twice.append(name)
            seen[name] = true
    for kind in Economy.CATALOGS:
        for item in Economy.CATALOGS[kind]:
            if (item.has("levels_cleared_required") or item.has("achievement_claims_required")) and seen.has(item["name"]):
                twice.append(str(item["name"]) + " (look)")
    _check(twice.is_empty(), "every achievement, title, badge, rank and milestone has its own name: %s" % [twice])
    var coins := 0
    var xp := 0
    for item in main.ACHIEVEMENT_INFO:
        coins += int(item["coins"])
        xp += int(item["xp"])
    var per_game := 0
    for tier in main.GAME_ACHIEVEMENT_TIERS + main.MASTERY_TIERS:
        per_game += int(tier["coins"])
    _check(coins == 233 and xp == 1845 and per_game == 77, "total rewards are the same as in 61.1: %d coins, %d XP and %d per game" % [coins, xp, per_game])
    var payable := true
    for kind in Economy.CATALOGS:
        for item in Economy.CATALOGS[kind]:
            if item.has("levels_cleared_required") and item.has("product"):
                payable = false
    _check(payable, "no achievement look needs a purchase")

# A 61.1 save made mostly by losing and replaying. Nothing in it may be lost.
func _old_save() -> void:
    await _fresh()
    main.coins = 1000
    main.xp = main._xp_for_level(8)
    main.level = 8
    main.last_rewarded_level = 8
    main.total_games_played = 400
    main.total_wins = 160
    for game in main.GAMES:
        var id := str(game.id)
        main.game_play_counts[id] = 5
        main.best_stars[id] = 1
        main.discovery_rewards_claimed[id] = true
        main.game_achievement_claimed[id + ":first_steps"] = true
    main.game_win_counts = {"lights": 160}
    main.level_wins = {"lights": {"1": 160}}
    main.level_stars = {"lights": {"1": 3}}
    main.mastery_rewards_claimed = {"lights:3": true, "lights:10": true}
    for id in ["first_play", "first_win", "five_plays", "twenty_plays", "five_wins", "twenty_wins", "explorer", "score_500", "game_fast"]:
        main.achievement_claimed[id] = true
    main.equipped_title = "collector"
    main.equipped_profile_badge = "veteran"
    main.showcased_badge = "champion"
    main.equipped_avatar_frame = "royal"
    main.owned_avatar_frames["royal"] = true
    main.equipped_banner = "champion"
    main.equipped_banner_decoration = "master_gem"
    main._save()
    _make_old_save()
    var old_text := FileAccess.get_file_as_string(SAVE)
    var m = await _open_main()
    var old_main = main
    main = m
    var looks := _goal_looks_owned()
    var lost: Array = ["banner champion", "banner bronze_master", "banner diamond_master", "banner achievement_hunter", "decoration master_flame", "decoration master_gem", "decoration achievement_star", "avatar slime", "effect ocean", "frame royal"].filter(func(x): return not looks.has(x))
    _check(lost.is_empty(), "an old save keeps every look it unlocked: lost %s" % [lost])
    _check(m.equipped_title == "collector" and m.equipped_profile_badge == "veteran" and m.showcased_badge == "champion" and m.equipped_avatar_frame == "royal" and m.equipped_banner == "champion" and m.equipped_banner_decoration == "master_gem", "everything it had equipped is still equipped")
    var kept_titles := _titles()
    _check(kept_titles.has("regular") and kept_titles.has("champion") and kept_titles.has("collector") and kept_titles.has("veteran") and not kept_titles.has("master"), "it keeps its titles: %s" % [kept_titles])
    _check(_badges().has("champion") and _badges().has("veteran") and _badges().has("collector"), "it keeps its badges: %s" % [_badges()])
    _check(m._mastery_tier_name("lights") == "Diamond", "it keeps its mastery rank: %s" % m._mastery_tier_name("lights"))
    _check(int(m.best_stars["fast"]) == 1 and m.achievement_claimed.has("score_500") and m.achievement_claimed.has("game_fast"), "it keeps its old stars and achievements")
    # Waiting old rewards: lights Gold 15 + Diamond 25, First Victory 4 and Dedicated 10. New: nothing else is reached.
    _check(m.coins >= 1054 and m.coins <= 1054 + 60, "rewards that were waiting to be claimed are paid: %d coins" % m.coins)
    m.home()
    await _frames(2)
    _check(_text().contains("ACHIEVEMENTS UPDATED"), "the Home screen explains the change")
    m.earn_achievement_pages = 5
    m.achievements()
    await _frames(2)
    _check(_text().contains("EARLIER ACHIEVEMENTS") and _text().contains("High Scorer") and _text().contains("Quick Reflexes") and not _text().contains("Merge Master"), "retired achievements it earned are still listed")
    m.home()
    await _frames(2)
    _check(not _text().contains("ACHIEVEMENTS UPDATED"), "the message goes away once achievements have been opened")
    _check(FileAccess.file_exists("user://miniverse_save.pre_62.json") and JSON.parse_string(FileAccess.get_file_as_string("user://miniverse_save.pre_62.json")) == JSON.parse_string(old_text), "an untouched copy of the old save is kept")
    var coins_after: int = m.coins
    m._save()
    var again = await _open_main()
    main = again
    _check(again.coins == coins_after and _goal_looks_owned() == looks and _titles() == kept_titles and again._mastery_tier_name("lights") == "Diamond" and again.achievement_update_notice == "", "opening the game again changes nothing and pays nothing more (%d -> %d)" % [coins_after, again.coins])
    var mastery_before: int = again.coins
    again._claim_all_mastery_rewards()
    _check(again.coins == mastery_before, "mastery rewards can't be claimed twice")
    m.queue_free()
    old_main.queue_free()
    await _frames(3)

# Saves from before levels were recorded one by one only have the level reached.
func _old_save_without_level_records() -> void:
    await _fresh()
    var cfg := ConfigFile.new()
    cfg.set_value("completed", "dice", 12)
    cfg.save(Difficulty.SAVE)
    main.game_win_counts = {"dice": 12}
    main.total_wins = 12
    main.total_games_played = 12
    main._save()
    _make_old_save()
    var m = await _open_main()
    _check(m._levels_cleared("dice") == 12 and m._mastery_tier_name("dice") == "Silver", "levels cleared before they were recorded still count: %d, %s" % [m._levels_cleared("dice"), m._mastery_tier_name("dice")])
    m.queue_free()
    # Damaged values must not stop the game from opening.
    await _fresh()
    main._save()
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
    data["earned_titles"] = "broken"
    data["earned_badges"] = 7
    data["level_wins"] = {"dice": "broken", "lights": {"x": "y", "2": 1}}
    data["level_stars"] = {"dice": []}
    var file := FileAccess.open(SAVE, FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    var damaged = await _open_main()
    damaged.achievements()
    await _frames(2)
    _check(damaged._total_levels_cleared() == 1 and damaged.earned_titles.is_empty(), "damaged values are ignored (%d level)" % damaged._total_levels_cleared())
    damaged._finished("dice", 500, {"completed": true})
    await _frames(1)
    _check(damaged._levels_cleared("dice") == 1, "and the game can still be played")
    damaged.queue_free()
    await _frames(3)

func _make_old_save() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
    for key in ["achievement_rules", "earned_titles", "earned_badges"]:
        data.erase(key)
    var file := FileAccess.open(SAVE, FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    if FileAccess.file_exists("user://miniverse_save.pre_62.json"):
        DirAccess.open("user://").remove("miniverse_save.pre_62.json")

# The slowest save: every level cleared.
func _speed() -> void:
    await _fresh()
    for game in main.GAMES:
        _clear_levels(main, str(game.id), 50, 3)
    var start := Time.get_ticks_usec()
    main._save()
    main._award_achievements()
    main.achievements()
    var ms: float = (Time.get_ticks_usec() - start) / 1000.0
    print("INFO save, check and draw achievements with all 2,500 levels cleared: %.0f ms" % ms)
    _check(ms < 600.0, "achievements stay quick with every level cleared")
    await _frames(2)
