extends SceneTree

const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

func _check(condition: bool, message: String) -> bool:
    if not condition:
        print("QA_FAIL " + message)
        push_error("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var dir := OS.get_user_data_dir().replace("\\", "/").to_lower()
    print("QA_SANDBOX_DIR=" + dir)
    if not _check(dir.contains("phase_33_11_sandbox"), "isolated save directory"):
        return
    if not _check(not FileAccess.file_exists("user://miniverse_save.json") and not FileAccess.file_exists("user://miniverse_difficulty.cfg"), "clean sandbox"):
        return
    var game = Probe.new()
    game.sound_enabled = false
    var count := 0
    for item in game.GAMES:
        var id: String = str(item["id"])
        var puzzle: bool = id in ["memory", "sort", "dots", "slide"]
        var goal: int = game._level_goal(id, 1)
        var score: int = maxi(goal, 1)
        var previous_coins: int = game.coins
        var previous_xp: int = game.xp
        var previous_plays: int = game.total_games_played
        var previous_wins: int = game.total_wins
        game._finished(id, score, {"completed": true} if puzzle else {})
        if not _check(game.observed_results.size() == count + 1 and bool(game.observed_results[-1]["passed"]), "%s result handler reports a win" % id):
            return
        if not _check(game.coins > previous_coins and game.xp > previous_xp, "%s coins and XP awarded" % id):
            return
        if not _check(game.total_games_played == previous_plays + 1 and game.total_wins == previous_wins + 1, "%s round and win counted once" % id):
            return
        if not _check(int(game.best_stars.get(id, 0)) >= 2 and int(game.best_scores.get(id, 0)) == score, "%s stars and best score recorded" % id):
            return
        if not _check(Difficulty.level(id) == 2, "%s difficulty advances" % id):
            return
        count += 1
    var persisted_coins: int = game.coins
    var persisted_xp: int = game.xp
    var persisted_rounds: int = game.total_games_played
    game._save()
    var restored = Probe.new()
    restored._load_save()
    if not _check(restored.coins == persisted_coins and restored.xp == persisted_xp and restored.total_games_played == persisted_rounds, "all gameplay rewards survive reload"):
        return
    var before: int = restored.coins
    restored._save()
    if not _check(restored.coins == before, "repeated save does not reissue rewards"):
        return
    # Replays are legitimate new rounds and should earn base rewards again.
    var old_plays: int = restored.total_games_played
    var old_coins: int = restored.coins
    restored._finished("fast", restored._level_goal("fast", 2), {})
    if not _check(restored.total_games_played == old_plays + 1 and restored.coins > old_coins, "intentional replay earns a new round reward"):
        return
    if not _check(bool(restored.discovery_rewards_claimed.get("fast", false)), "discovery flag remains claimed on replay"):
        return
    # This harness directly calls _finished; it does not simulate a duplicate signal
    # from a single live minigame instance. That requires a separate event-level test.
    print("QA_SCOPE duplicate finished-signal delivery from one round NOT tested")
    game.free()
    restored.free()
    await process_frame
    await process_frame
    print("QA_RESULT=PASS reward integration checks; duplicate-event delivery remains unverified")
    quit(0)
