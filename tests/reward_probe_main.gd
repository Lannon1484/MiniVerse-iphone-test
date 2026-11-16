extends "res://scripts/main.gd"

var observed_results: Array[Dictionary] = []

func _results(id: String, score: int, reward: int, record: bool, earned_xp: int, stars_earned: int, played_level: int, goal: int, passed: bool):
    observed_results.append({"id": id, "score": score, "reward": reward, "record": record, "xp": earned_xp, "stars": stars_earned, "level": played_level, "goal": goal, "passed": passed})

func _play_sound(_stream: AudioStream) -> void:
    pass
