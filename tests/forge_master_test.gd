extends SceneTree
const Difficulty = preload("res://scripts/difficulty.gd")
const Forge = preload("res://scripts/forge_master.gd")
var results: Array = []
func _initialize() -> void:
    call_deferred("_run")
func _result(id: String, score: int, extra: Dictionary) -> void:
    results.append({"id": id, "score": score, "extra": extra})
func _check(ok: bool, description: String) -> bool:
    if not ok:
        print("QA_FAIL " + description)
        push_error("QA_FAIL " + description)
        quit(2)
        return false
    print("QA_PASS " + description)
    return true
func _run() -> void:
    if not _check(OS.get_user_data_dir().replace("\\", "/").to_lower().contains("phase_34_forge_sandbox"), "isolated test sandbox"):
        return
    for level in [1, 5, 6, 10, 15, 20]:
        Difficulty.set_retry_level("forge", level)
        var holder := Control.new()
        root.add_child(holder)
        var game = Forge.new()
        holder.add_child(game)
        game.finished.connect(_result)
        game.start_game()
        await process_frame
        if not _check(game.difficulty_level == level and game.strikes_required >= 5 and game.running, "forge level %d starts" % level):
            return
        var before := results.size()
        for i in range(game.strikes_required):
            game.indicator = game.target_center
            game._strike()
        if not _check(results.size() == before + 1 and int(results[-1]["score"]) == game.strikes_required * 100 + game.challenge_bonus, "forge level %d perfect score and completion" % level):
            return
        if not _check(int(results[-1]["extra"]["challenge_bonus"]) == game.challenge_bonus and (game.challenge_bonus > 0 if level >= 6 else game.challenge_bonus == 0), "forge level %d optional challenge bonuses" % level):
            return
        if not _check(game.best_combo == game.strikes_required and game.combo == game.strikes_required and game.heat_bar.value == game.strikes_required, "forge level %d combo and progress" % level):
            return
        if not _check(float(results[-1]["extra"]["accuracy"]) == 100.0 and int(results[-1]["extra"]["best_combo"]) == game.strikes_required, "forge level %d detailed results" % level):
            return
        if not _check(game.fx_glow > 0.0 and game.fx_sparks.size() > 0 and game.fx_impact > 0.0, "forge level %d impact effects initialized" % level):
            return
        var pattern: Array = game.FORGE_PATTERNS[game.pattern_index]
        var history: Array = results[-1]["extra"]["target_history"]
        var expected_pattern := true
        for strike in range(game.strikes_required):
            if not is_equal_approx(float(history[strike]), float(pattern[strike % pattern.size()])):
                expected_pattern = false
        if not _check(history.size() == game.strikes_required and expected_pattern, "forge level %d item-specific target sequence" % level):
            return
        if not _check(str(results[-1]["extra"]["item"]) == game.item_name, "forge level %d item metadata" % level):
            return
        game._strike()
        if not _check(results.size() == before + 1, "forge level %d duplicate local strike blocked" % level):
            return
        holder.queue_free()
        await process_frame
        await process_frame
        Difficulty.clear_retry_level("forge")
    print("QA_RESULT=PASS Forge Master special challenges and advanced patterns levels 1,5,6,10,15,20")
    quit(0)
