extends SceneTree
# Phase 60: the level picker. Replays must never change progress, and Play must always open the current level.
# Uses the real screens and buttons. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var failures := 0
var main

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(120.0).timeout.connect(_watchdog)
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

func _find(button_name: String) -> Button:
    return main.find_child(button_name, true, false) as Button

func _press(button_name: String) -> bool:
    var button := _find(button_name)
    if button == null or button.disabled:
        return false
    button.pressed.emit()
    await _frames(6)
    return true

func _press_play() -> void:
    for node in main.content.find_children("*", "Button", true, false):
        if (node as Button).text == "▶ PLAY":
            (node as Button).pressed.emit()
            break
    await _frames(6)

func _playing() -> int:
    if not is_instance_valid(main.game_root) or not main.game_root.is_inside_tree():
        return -1
    return int(main.game_root.difficulty_level)

func _end_round(id: String, win: bool) -> void:
    main.game_root.running = false
    main.game_root.finished.emit(id, 100000 if win else 0, {"completed": win, "moves": 1})
    await _frames(6)

# Saves progress as if the player had reached this level.
func _reach(id: String, level: int) -> void:
    Difficulty.reset_game(id)
    for i in range(level - 1):
        Difficulty.complete(id)

func _open_picker(id: String) -> bool:
    main.library_game_page(id)
    await _frames(5)
    return await _press("ChooseLevelButton")

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_60_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = Main.new()
    main.sound_enabled = false
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(6)
    main.sound_enabled = false
    for game in main.GAMES:
        main.seen_tutorials[game.id] = true
    await _picker_screen()
    await _replay_flow()
    await _play_after_replay()
    await _last_level()
    await _every_game()
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 60 checks")
        quit(0)

func _picker_screen() -> void:
    _reach("lights", 20)
    main.level_stars["lights"] = {"1": 3, "2": 1, "3": 2}
    var opened: bool = await _open_picker("lights")
    _check(opened and _find("Level_50") != null and _find("Level_51") == null, "the game page opens a picker with all 50 levels")
    if not opened:
        return
    _check(_find("Level_1").text.contains("★★★") and _find("Level_2").text.contains("★☆☆") and _find("Level_3").text.contains("★★☆"), "each cleared level shows its own stars")
    _check(_find("Level_4").text.contains("☆☆☆") and not _find("Level_4").disabled, "a cleared level without saved stars can still be played")
    _check(not _find("Level_20").disabled and _find("Level_20").text.contains("PLAY"), "the current level is open and marked")
    _check(_find("Level_21").disabled and _find("Level_50").disabled, "later levels are locked")
    var view: Rect2 = main.lobby_scroll.get_global_rect()
    var narrow: Array = []
    for level in range(1, 51):
        var rect := _find("Level_%d" % level).get_global_rect()
        if rect.size.x < 88.0 or rect.size.y < 88.0 or rect.position.x < view.position.x - 1.0 or rect.end.x > view.end.x + 1.0:
            narrow.append(level)
    _check(narrow.is_empty(), "every level button is at least 88 px (44 points on a phone) and on screen: %s" % [narrow])
    _check(absf(_find("Level_1").size.y - _find("Level_50").size.y) < 1.0 and absf(_find("Level_1").size.y - _find("Level_20").size.y) < 1.0, "open, current and locked buttons are the same height (%.0f, %.0f, %.0f)" % [_find("Level_1").size.y, _find("Level_20").size.y, _find("Level_50").size.y])
    _check(view.encloses(_find("Level_20").get_global_rect()), "the picker opens at the current level")
    main._play_level("lights", 21)
    await _frames(5)
    _check(_playing() != 21 and Difficulty.level("lights") == 20, "a locked level cannot be started")

func _replay_flow() -> void:
    for id in ["lights", "fast"]:
        _reach(id, 20)
        var ok: bool = await _open_picker(id) and await _press("Level_3")
        _check(ok and _playing() == 3, "%s: choosing level 3 plays level 3" % id)
        if not ok:
            continue
        await _end_round(id, true)
        _check(Difficulty.level(id) == 20 and int(Difficulty.completed_map()[id]) == 19, "%s: winning a replay keeps progress at level 20" % id)
        await _press("NextButton")
        _check(_playing() == 4, "%s: Next Level after replaying level 3 plays level 4" % id)
        await _end_round(id, false)
        await _press("RetryButton")
        _check(_playing() == 4, "%s: Retry after losing a replay stays on level 4" % id)
        await _press("HudPause")
        await _press("PauseRestart")
        _check(_playing() == 4, "%s: Pause > Restart stays on level 4" % id)
        await _end_round(id, true)
        _check(int(Difficulty.completed_map()[id]) == 19, "%s: Retry and Restart on a replay keep progress" % id)
        await _open_picker(id)
        await _press("Level_19")
        await _end_round(id, true)
        await _press("NextButton")
        _check(_playing() == 20, "%s: Next Level after replaying level 19 plays the current level" % id)
        await _end_round(id, true)
        _check(Difficulty.level(id) == 21, "%s: winning the current level unlocks level 21" % id)
        await _open_picker(id)
        await _press("Level_21")
        await _end_round(id, true)
        _check(Difficulty.level(id) == 22, "%s: winning the current level from the picker unlocks the next one" % id)

func _play_after_replay() -> void:
    var id := "lights"
    for leave in ["quit", "loss"]:
        _reach(id, 20)
        Difficulty.set_retry_level(id, 3)
        main.launch(id)
        await _frames(6)
        if leave == "loss":
            await _end_round(id, false)
        main.library()
        await _frames(4)
        main.library_game_page(id)
        await _frames(4)
        var shown := ""
        for node in main.content.find_children("*", "Label", true, false):
            shown += (node as Label).text + "|"
        _check(shown.contains("Current level: 20"), "after a replay (%s), the game page shows the current level" % leave)
        await _press_play()
        _check(_playing() == 20, "after a replay (%s), Play opens the current level, not %d" % [leave, _playing()])
    # The results screen leads back to the picker.
    await _end_round(id, false)
    _check(await _press("LevelsButton") and _find("Level_20") != null, "Levels on the results screen opens the picker")

func _last_level() -> void:
    var id := "lights"
    _reach(id, 50)
    var ok: bool = await _open_picker(id) and await _press("Level_50")
    if not ok:
        main.home()
        main.launch(id)
        await _frames(6)
    await _end_round(id, true)
    var next := _find("NextButton")
    _check(next != null and next.text == "CHOOSE A LEVEL", "after level 50, Next Level becomes Choose a Level")
    await _press("NextButton")
    _check(_find("Level_50") != null and int(Difficulty.completed_map()[id]) == 49, "it opens the picker and progress stays valid")

func _every_game() -> void:
    var wrong: Array = []
    for game in main.GAMES:
        var id: String = str(game.id)
        _reach(id, 12)
        if not await _open_picker(id) or _find("Level_%d" % LevelData.max_level(id)) == null:
            wrong.append(id)
            continue
        await _press("Level_7")
        if Difficulty.level(id) != 7 or not is_instance_valid(main.game_root) or main.game_id != id:
            wrong.append(id)
        main.library()
        await _frames(2)
        if Difficulty.level(id) != 12:
            wrong.append(id + " progress")
    _check(wrong.is_empty(), "all %d games: the picker starts the chosen level, then returns to the current one: %s" % [main.GAMES.size(), wrong.slice(0, 5)])
