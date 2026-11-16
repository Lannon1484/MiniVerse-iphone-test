extends SceneTree

const Main = preload("res://scripts/main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error("QA_FAIL " + message)
        print("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _run() -> void:
    var dir := OS.get_user_data_dir().replace("\\", "/").to_lower()
    print("QA_SANDBOX_DIR=" + dir)
    if not _check(dir.contains("phase_33_10_sandbox"), "isolated user-data directory verified; refusing to write elsewhere"):
        return
    var save_path := "user://miniverse_save.json"
    var difficulty_path := "user://miniverse_difficulty.cfg"
    if not _check(not FileAccess.file_exists(save_path) and not FileAccess.file_exists(difficulty_path), "sandbox begins without existing progression files"):
        return
    var game = Main.new()
    game.coins = 120
    game.xp = 0
    game.best_stars["fast"] = 3
    game.best_scores["fast"] = 240
    game.total_games_played = 1
    game.game_play_counts["fast"] = 1
    game.discovery_rewards_claimed["fast"] = true
    game._save()
    if not _check(FileAccess.file_exists(save_path), "save file created"):
        return
    var loaded = Main.new()
    loaded._load_save()
    if not _check(loaded.coins == 120 and loaded.xp == 0, "coins and XP persist after reload"):
        return
    if not _check(int(loaded.best_stars.get("fast", 0)) == 3 and int(loaded.best_scores.get("fast", 0)) == 240, "stars and best scores persist"):
        return
    if not _check(loaded.total_games_played == 1 and bool(loaded.discovery_rewards_claimed.get("fast", false)), "round counts and discovery flags persist"):
        return
    loaded._award_achievements()
    var achievement_coins: int = loaded.coins
    var achievement_xp: int = loaded.xp
    var claimed: int = loaded.achievement_claimed.size()
    loaded._award_achievements()
    if not _check(loaded.coins == achievement_coins and loaded.xp == achievement_xp and loaded.achievement_claimed.size() == claimed, "achievement rewards are not duplicated on repeated evaluation"):
        return
    loaded._save()
    var reloaded = Main.new()
    reloaded._load_save()
    if not _check(reloaded.achievement_claimed.size() == claimed and reloaded.coins == loaded.coins and reloaded.xp == loaded.xp, "achievement claims and rewards persist after restart"):
        return
    var before: int = reloaded.coins
    reloaded.xp = reloaded._xp_for_level(3)
    reloaded._save()
    var after: int = reloaded.coins
    if not _check(reloaded.level >= 3 and after > before, "XP level-up grants level rewards"):
        return
    reloaded._save()
    if not _check(reloaded.coins == after, "level-up rewards are not duplicated by saving twice"):
        return
    Difficulty.complete("fast")
    if not _check(Difficulty.level("fast") == 2, "difficulty advances on completion"):
        return
    Difficulty.set_retry_level("fast", 5)
    Difficulty.complete("fast")
    if not _check(Difficulty.level("fast") == 2, "retry override does not advance saved difficulty"):
        return
    # Test-created Control nodes are not owned by the scene tree.
    # Explicitly free them before SceneTree shutdown to avoid CanvasItem RID leaks.
    Difficulty.clear_retry_level("fast")
    game.free()
    loaded.free()
    reloaded.free()
    await process_frame
    await process_frame
    print("QA_PASS test-owned Main instances explicitly freed")
    print("QA_RESULT=PASS progression and save-system checks")
    quit(0)
