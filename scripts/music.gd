extends Node
# Phase 75: background music. One light electronic loop for the menus, and one for each game type (the Library's
# categories). Two players crossfade, so changing tracks never cuts off. The tracks are made by tools/gen_music.py.
# Rhythm Rush plays its own songs, so it has no background music (track "").

const TRACKS := {
    "menu": "res://assets/music/menu.wav",
    "arcade": "res://assets/music/arcade.wav",
    "puzzle": "res://assets/music/puzzle.wav",
    "reflex": "res://assets/music/reflex.wav",
    "strategy": "res://assets/music/strategy.wav",
}
const NO_MUSIC_GAMES := ["rhythm"]
const VOLUME_DB := -13.0     # under the sound effects (-11 dB), so taps and wins stay clear
const SILENT_DB := -45.0
const FADE_IN := 0.9
const FADE_OUT := 0.6

# Headless test runs often quit before the audio engine lets go of a playing track, which reports a leak, so the
# tracks stay silent there (everything else still runs). tests/phase_75_test.gd turns this on to hear them.
static var play_when_headless := false

var enabled := true
var wanted := ""      # what the current page asks for ("" = silence)
var current := ""     # what is playing (or fading in)
var players: Array[AudioStreamPlayer] = []
var front := 0
var fade: Tween
var _pending := false


# The track for a game: its Library category, or "" for games with their own music.
static func track_for_game(game_id: String, categories: Dictionary) -> String:
    if NO_MUSIC_GAMES.has(game_id):
        return ""
    var category := str(categories.get(game_id, "")).to_lower()
    return category if TRACKS.has(category) else "arcade"


func _ready() -> void:
    for i in range(2):
        var player := AudioStreamPlayer.new()
        player.name = "MusicPlayer%d" % i
        player.volume_db = SILENT_DB
        add_child(player)
        players.append(player)


# Browsers keep sound off until the first tap, and a track started before then can stay stuck at its starting
# (silent) volume. So on the web, the first tap starts the track again, with a fresh fade-in.
var waiting_for_first_tap := OS.has_feature("web")

func _input(event: InputEvent) -> void:
    if not waiting_for_first_tap:
        return
    if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
        waiting_for_first_tap = false
        get_tree().create_timer(0.25).timeout.connect(restart)


# Starts the current track again from the beginning, fading in.
func restart() -> void:
    if current == "":
        return
    current = ""
    _apply()


# Stops and lets go of the music, so nothing is still playing when the game closes.
func _exit_tree() -> void:
    if is_instance_valid(fade):
        fade.kill()
    for player in players:
        player.stop()
        player.stream = null
    current = ""


# Asks for a track. Pages often change several times in one frame (a page, then the game on it), so the change
# happens once, at the end of the frame, with only the last request.
func play(track: String) -> void:
    wanted = track
    if not _pending:
        _pending = true
        call_deferred("_apply")


func set_enabled(on: bool) -> void:
    enabled = on
    _apply()


# The track that can be heard now ("" if none).
func playing_track() -> String:
    if current == "" or players.is_empty() or not players[front].playing:
        return ""
    return current


func _apply() -> void:
    _pending = false
    var target := wanted if enabled and TRACKS.has(wanted) else ""
    if target == current or players.is_empty():
        return
    current = target
    if is_instance_valid(fade):
        fade.kill()
    fade = create_tween().set_parallel(true)
    if target != "":
        front = 1 - front
        var player: AudioStreamPlayer = players[front]
        player.stream = load(str(TRACKS[target]))
        player.volume_db = SILENT_DB
        if play_when_headless or DisplayServer.get_name() != "headless":
            player.play()
        fade.tween_property(player, "volume_db", VOLUME_DB, FADE_IN)
    for player in _others():
        if player.playing:
            fade.tween_property(player, "volume_db", SILENT_DB, FADE_OUT)
    fade.chain().tween_callback(_stop_others)


# The players that should be quiet: all of them when there is no track.
func _others() -> Array[AudioStreamPlayer]:
    var out: Array[AudioStreamPlayer] = []
    for i in range(players.size()):
        if current == "" or i != front:
            out.append(players[i])
    return out


func _stop_others() -> void:
    for player in _others():
        player.stop()
