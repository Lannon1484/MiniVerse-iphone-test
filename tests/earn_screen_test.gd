extends SceneTree
# Phase 44: the redesigned Earn tab - rules, hub tiles, missions, weekly, login calendar, achievements and events.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/earn_rules.gd")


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

func _any_button_starting(main: Node, prefix: String) -> Button:
    var buttons: Array = []
    _collect(main, buttons, "Button")
    for b in buttons:
        if (b as Button).text.begins_with(prefix):
            return b
    return null

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_44_earn_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    if not _check(Rules.task_state(1, 3, false) == "progress" and Rules.task_state(3, 3, false) == "ready" and Rules.task_state(5, 3, false) == "ready" and Rules.task_state(3, 3, true) == "claimed", "a task is progress, ready or claimed"):
        return
    if not _check(Rules.button_text("ready", "") == "CLAIM" and Rules.button_text("ready", "Sky Hopper") == "CLAIM" and Rules.button_text("progress", "Sky Hopper") == "PLAY Sky Hopper" and Rules.button_text("progress", "") == "" and Rules.button_text("claimed", "Sky Hopper") == "", "button wording: CLAIM, PLAY <game> or nothing"):
        return
    if not _check(Rules.status_text("claimed", 3, 3) == "CLAIMED" and Rules.status_text("ready", 3, 3) == "READY!" and Rules.status_text("progress", 1, 3) == "1 / 3", "status text"):
        return
    var fresh: Dictionary = Rules.login_state(0, true, false)
    var streak3: Dictionary = Rules.login_state(3, true, true)
    var broken: Dictionary = Rules.login_state(3, true, false)
    var capped: Dictionary = Rules.login_state(7, true, true)
    var done3: Dictionary = Rules.login_state(3, false, true)
    if not _check(int(fresh["next_day"]) == 1 and int(fresh["claimed"]) == 0, "first login: day 1 is next"):
        return
    if not _check(int(streak3["next_day"]) == 4 and int(streak3["claimed"]) == 3, "a continuing streak: day 4 is next, 3 days done"):
        return
    if not _check(int(broken["next_day"]) == 1 and int(broken["claimed"]) == 0, "a broken streak starts again at day 1"):
        return
    if not _check(int(capped["next_day"]) == 7 and int(capped["claimed"]) == 6, "day 7 repeats once the streak is full"):
        return
    if not _check(int(done3["next_day"]) == 0 and int(done3["claimed"]) == 3, "after claiming today nothing is next"):
        return
    if not _check(Rules.day_state(4, streak3) == "next" and Rules.day_state(2, streak3) == "claimed" and Rules.day_state(6, streak3) == "upcoming" and Rules.day_state(3, done3) == "claimed" and Rules.day_state(4, done3) == "upcoming", "calendar days are claimed, next or upcoming"):
        return
    if not _check(Rules.filter_matches(true, "ALL") and Rules.filter_matches(false, "ALL") and Rules.filter_matches(true, "UNLOCKED") and not Rules.filter_matches(false, "UNLOCKED") and Rules.filter_matches(false, "LOCKED") and not Rules.filter_matches(true, "LOCKED"), "achievement filters"):
        return
    if not _check(Rules.visible_count(50, 1) == 10 and Rules.visible_count(50, 2) == 20 and Rules.visible_count(18, 2) == 18 and Rules.visible_count(4, 1) == 4 and Rules.visible_count(0, 1) == 0, "achievement paging shows 10 more each time"):
        return
    if not _check(Rules.filter_label("ALL", 5, 18) == "ALL (18)" and Rules.filter_label("UNLOCKED", 5, 18) == "UNLOCKED (5)" and Rules.filter_label("LOCKED", 5, 18) == "LOCKED (13)", "filter chip labels carry counts"):
        return

    # ---- art ----
    for name in ["lobby/earn_banner", "lobby/earn_login", "lobby/earn_missions", "lobby/earn_weekly", "lobby/earn_achievements", "lobby/earn_mastery", "lobby/earn_events", "ui/earn_check", "ui/earn_lock", "ui/earn_xp"]:
        if not _check(ResourceLoader.exists("res://assets/%s.png" % name), "art exists: " + name):
            return

    # ---- hub ----
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    main._rewards_hub()
    await _frames(3)
    if not _check(_has(main, "WAYS TO EARN") and _has(main, "TODAY") and _has(main, "THIS WEEK"), "the hub shows the progress strips and WAYS TO EARN"):
        return
    var tiles: Array = []
    _collect(main, tiles, "TextureButton")
    var earn_tiles: int = 0
    for t in tiles:
        if (t as TextureButton).texture_normal != null and str((t as TextureButton).texture_normal.resource_path).contains("earn_"):
            earn_tiles += 1
    if not _check(earn_tiles == 6, "the hub has six illustrated tiles (found %d)" % earn_tiles):
        return
    if not _check(_has(main, "Day 1 is ready") and _has(main, "0 / 4 done today") and _has(main, "0 / 4 this week") and _has(main, "0 / 21 unlocked"), "tile captions show the real progress"):
        return
    var badge: Node = main.find_child("ReadyBadge", true, false)
    if not _check(badge != null and (badge as Label).text == "1", "the login tile has a red ready badge"):
        return
    if not _check(_button(main, "CLAIM ALL CHALLENGE REWARDS (1)") == null, "no claim-all button while nothing is ready"):
        return

    # ---- login calendar ----
    main._login_rewards_page()
    await _frames(3)
    if not _check(_has(main, "BACK TO SPOILS") and _has(main, "LOGIN STREAK") and _button(main, "CLAIM TODAY'S REWARD") != null, "login page: streak, claim button and a back button"):
        return
    var days_found: int = 0
    for d in range(1, 8):
        if main.find_child("LoginDay%d" % d, true, false) != null:
            days_found += 1
    if not _check(days_found == 7, "the calendar shows seven days"):
        return
    var coins_before: int = main.coins
    _button(main, "CLAIM TODAY'S REWARD").pressed.emit()
    await _frames(3)
    if not _check(main.coins == coins_before + 3 and main.login_streak == 1, "claiming day 1 gives 3 coins and starts the streak"):
        return
    if not _check(_has(main, "COME BACK TOMORROW") and _button(main, "CLAIM TODAY'S REWARD") == null and _has(main, "Day 1 reward claimed"), "after claiming the login page says to come back"):
        return
    main._rewards_hub()
    await _frames(3)
    if not _check(_has(main, "Day 1 claimed") and main.find_child("ReadyBadge", true, false) == null, "the hub updates after the login claim"):
        return

    # ---- missions ----
    main.daily_missions()
    await _frames(3)
    if not _check(_has(main, "Daily Warm-Up") and _has(main, "DAILY BONUS") and _has(main, "DAILY STREAK") and _has(main, "BACK TO SPOILS"), "missions page shows missions, the bonus, the streak and a back button"):
        return
    if not _check(_any_button_starting(main, "PLAY ") != null, "an unfinished spotlight mission has a PLAY button"):
        return
    if not _check(_button(main, "CLAIM") == null, "nothing to claim yet"):
        return
    main.mission_progress["play_three"] = 3
    main.daily_missions()
    await _frames(3)
    if not _check(_button(main, "CLAIM") != null and _has(main, "READY!"), "a finished mission shows READY! and CLAIM"):
        return
    coins_before = main.coins
    _button(main, "CLAIM").pressed.emit()
    await _frames(3)
    if not _check(main.coins == coins_before + 5 and main.mission_claimed.has("play_three"), "claiming the warm-up pays 5 coins"):
        return
    if not _check(_has(main, "CLAIMED") and _button(main, "CLAIM") == null and _has(main, "REWARD CLAIMED"), "the claimed mission is marked and the notice shows"):
        return
    # back button returns to the hub
    _button(main, "BACK TO SPOILS").pressed.emit()
    await _frames(3)
    if not _check(_has(main, "WAYS TO EARN") and _has(main, "1 / 4 done today"), "BACK TO SPOILS returns to the hub with updated counts"):
        return

    # ---- weekly + claim all ----
    main.weekly_challenges()
    await _frames(3)
    if not _check(_has(main, "Arcade Explorer") and _has(main, "Victory Marathon") and _has(main, "World Tour") and _has(main, "BACK TO SPOILS") and _has(main, "Week started Monday"), "weekly page shows the challenges"):
        return
    main._weekly_reset_if_needed()
    main.weekly_progress["rounds"] = 15
    main.mission_progress["focus"] = 2
    main._rewards_hub()
    await _frames(3)
    var claim_all: Button = _any_button_starting(main, "CLAIM ALL CHALLENGE REWARDS")
    if not _check(claim_all != null and claim_all.text == "CLAIM ALL CHALLENGE REWARDS (2)", "the hub offers claim-all for the 2 ready rewards"):
        return
    if not _check(main.find_child("ReadyBadge", true, false) != null, "ready tiles show badges"):
        return
    coins_before = main.coins
    claim_all.pressed.emit()
    await _frames(3)
    if not _check(main.weekly_claimed.has("rounds") and main.mission_claimed.has("focus") and main.coins > coins_before, "claim-all pays the weekly and daily rewards"):
        return
    if not _check(_any_button_starting(main, "CLAIM ALL") == null, "claim-all disappears afterwards"):
        return

    # ---- achievements ----
    main.earn_achievement_filter = "ALL"
    main.earn_achievement_pages = 1
    main.achievements()
    await _frames(3)
    if not _check(_has(main, "ALL (21)") and _has(main, "UNLOCKED (0)") and _has(main, "LOCKED (21)") and _has(main, "BACK TO SPOILS"), "achievements page shows the three filters with counts"):
        return
    if not _check(_has(main, "First Steps") and _has(main, "Arcade Regular") and not _has(main, "Peak Performer"), "the first page lists 10 achievements"):
        return
    _any_button_starting(main, "SHOW MORE").pressed.emit()
    await _frames(3)
    _any_button_starting(main, "SHOW MORE").pressed.emit()
    await _frames(3)
    if not _check(_has(main, "Constellation") and _has(main, "Peak Performer") and _any_button_starting(main, "SHOW MORE") == null, "SHOW MORE lists the rest and then goes away"):
        return
    main.achievement_claimed["first_play"] = true
    main.achievements()
    await _frames(3)
    _button(main, "UNLOCKED (1)").pressed.emit()
    await _frames(3)
    if not _check(_has(main, "First Steps") and not _has(main, "First Victory"), "the UNLOCKED filter lists only unlocked badges"):
        return
    _button(main, "LOCKED (20)").pressed.emit()
    await _frames(3)
    if not _check(_has(main, "First Victory") and not _has(main, "First Steps"), "the LOCKED filter lists only locked badges"):
        return
    main.achievement_claimed.erase("first_play")
    main.earn_achievement_filter = "ALL"

    # ---- events ----
    main.events()
    await _frames(3)
    if not _check(_has(main, "DAILY DASH") and _any_button_starting(main, "PLAY TODAY") != null and _has(main, "COMING SOON") and _has(main, "MINIVERSE CUP") and _has(main, "MINIVERSE FESTIVAL") and _has(main, "BACK TO SPOILS") and _has(main, "DAILY GAME HISTORY"), "events page shows Daily Dash, coming-soon cards and a back button"):
        return

    print("QA_ALL_PASS earn_screen")
    quit(0)
