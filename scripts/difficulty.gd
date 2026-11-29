extends RefCounted
# Device-local progression; each completed round unlocks one difficulty step.
const SAVE := "user://miniverse_difficulty.cfg"
const LevelData = preload("res://scripts/level_data.gd")
static var retry_levels: Dictionary = {}
static func set_retry_level(game_id: String, retry_level: int) -> void:
    retry_levels[game_id] = retry_level
static func clear_retry_level(game_id: String) -> void:
    retry_levels.erase(game_id)
static func level(game_id: String) -> int:
    if retry_levels.has(game_id):
        return int(retry_levels[game_id])
    var cfg := ConfigFile.new()
    if cfg.load(SAVE) != OK:
        return 1
    return clampi(int(cfg.get_value("completed", game_id, 0)) + 1, 1, LevelData.max_level(game_id))
# Levels cleared per game, read once (the Library asks for every game at the same time).
static func completed_map() -> Dictionary:
    var result: Dictionary = {}
    var cfg := ConfigFile.new()
    if cfg.load(SAVE) != OK or not cfg.has_section("completed"):
        return result
    for key in cfg.get_section_keys("completed"):
        result[str(key)] = int(cfg.get_value("completed", key, 0))
    return result


static func complete(game_id: String) -> void:
    var cfg := ConfigFile.new()
    cfg.load(SAVE)
    var count: int = int(cfg.get_value("completed", game_id, 0))
    # Retry and Restart set the level to play. Only a win on the player's current level counts as progress;
    # replaying any other level changes nothing.
    if retry_levels.has(game_id):
        var played: int = int(retry_levels[game_id])
        retry_levels.erase(game_id)
        if played != count + 1:
            return
    cfg.set_value("completed", game_id, mini(count + 1, LevelData.max_level(game_id) - 1))
    cfg.save(SAVE)


static func reset_game(game_id: String) -> void:
    retry_levels.erase(game_id)
    var cfg := ConfigFile.new()
    cfg.load(SAVE)
    cfg.set_value("completed", game_id, 0)
    cfg.save(SAVE)

static func reset_all() -> void:
    retry_levels.clear()
    var cfg := ConfigFile.new()
    cfg.load(SAVE)
    if cfg.has_section("completed"):
        cfg.erase_section("completed")
    cfg.save(SAVE)
