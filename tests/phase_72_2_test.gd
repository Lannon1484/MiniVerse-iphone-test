extends SceneTree
# Phase 72.2: the Earn tab and the Home button are now called Spoils. The page itself still says Rewards.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const SETTLE := 8
var failures := 0
var main


func _initialize() -> void:
    create_timer(60.0).timeout.connect(_watchdog)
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

# The tab along the bottom that opens the rewards page.
func _tab() -> Button:
    for node in main.find_children("*", "Button", true, false):
        if node.is_queued_for_deletion() or main.content.is_ancestor_of(node):
            continue
        var text: String = (node as Button).text
        if text == "Spoils" or text.begins_with("Spoils ") or text == "Earn" or text.begins_with("Earn "):
            return node
    return null

func _all_text() -> String:
    var out := ""
    for node in main.find_children("*", "Label", true, false) + main.find_children("*", "Button", true, false):
        if not node.is_queued_for_deletion():
            out += str(node.text) + "|"
    return out

func _fits(button: Button) -> bool:
    var font: Font = button.get_theme_font("font")
    var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
    return wide <= button.size.x - 4.0

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_72_2_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false
    main.home()
    await _frames(SETTLE)

    var tab := _tab()
    _check(tab != null and tab.text.begins_with("Spoils"), "the tab along the bottom is called Spoils (%s)" % (tab.text if tab != null else "missing"))
    if tab != null:
        _check(_fits(tab), "its name fits on the tab (%s, %d wide)" % [tab.text, int(tab.size.x)])
        tab.pressed.emit()
        await _frames(SETTLE)
        _check(main.current_tab == "rewards", "it still opens the rewards page")
    _check(_all_text().contains("WAYS TO EARN") and not _all_text().contains("BACK TO EARN"), "the rewards page itself is unchanged")

    # With rewards waiting, the tab shows how many, and that still fits.
    var shown: Array = []
    main.home()
    await _frames(2)
    var count_tab := _tab()
    for ready in [1, 9]:
        if count_tab == null:
            break
        count_tab.text = "Spoils %d" % ready
        await _frames(1)
        if not _fits(count_tab):
            shown.append(count_tab.text)
    _check(shown.is_empty(), "\"Spoils 9\", the longest it gets, still fits on the tab: %s" % [shown])

    # Pages inside it go back to Spoils.
    main._earn_back_button()
    await _frames(2)
    _check(_all_text().contains("BACK TO SPOILS"), "pages inside it have a BACK TO SPOILS button")

    # Messages say where to go.
    var code := FileAccess.get_file_as_string("res://scripts/main.gd")
    _check(code.contains("Claim it in Spoils > Achievements.") and code.contains("Claim your reward in Spoils > Mastery.") and code.contains("Collect them in Spoils."), "messages about rewards point to Spoils")
    _check(not code.contains("in Earn.") and not code.contains("Earn >") and not code.contains("\"label\":\"Earn\""), "nothing still sends players to Earn")

    # The Home button is a picture that now says SPOILS.
    var picture: Texture2D = load("res://assets/lobby/concept_shortcut_earn.png")
    _check(picture != null and picture.get_width() == 360 and picture.get_height() == 300, "the Home button's picture is there, the same size as the others")
    main.home()
    await _frames(SETTLE)
    var tiles: Array = main.content.find_children("*", "TextureButton", true, false).filter(func(b): return b.texture_normal == picture)
    _check(tiles.size() == 1, "Home shows the Spoils button")
    if tiles.size() == 1:
        tiles[0].pressed.emit()
        await _frames(SETTLE)
        _check(main.current_tab == "rewards", "the Spoils button on Home opens the rewards page")

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
