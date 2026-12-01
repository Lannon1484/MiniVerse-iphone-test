extends SceneTree
# Phase 45: the redesigned Avatar Frames page - rules, preview, frame cards, equip, unlock, not enough coins.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/profile_rules.gd")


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

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_45_frames_sandbox"), "isolated user-data directory"):
        return
    if not _check(Rules.cosmetic_state(true, true) == "equipped" and Rules.cosmetic_state(true, false) == "owned" and Rules.cosmetic_state(false, false) == "locked", "cosmetic state: equipped, owned, locked"):
        return
    if not _check(Rules.coins_missing(100, 350) == 250 and Rules.coins_missing(400, 350) == 0, "coins missing never goes below zero"):
        return
    if not _check(Rules.action_text("equipped", 0, 0) == "EQUIPPED" and Rules.action_text("owned", 120, 0) == "EQUIP" and Rules.action_text("locked", 120, 500) == "UNLOCK  120" and Rules.action_text("locked", 350, 100) == "NEED 250 MORE", "button wording"):
        return
    if not _check(Rules.owned_count({"classic": true, "ocean": true}, ["classic", "bronze", "ocean"]) == 2, "owned count"):
        return

    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    main.coins = 260
    main.profile_section = "frames"
    main.player_profile()
    await _frames(3)
    if not _check(main.find_child("FramePreview", true, false) != null and _has(main, "WEARING") and _has(main, "1 / 20 unlocked"), "the preview shows the worn frame and the unlocked count"):
        return
    for id in ["classic", "bronze", "ocean", "royal", "legend"]:
        if not _check(main.find_child("FrameCard_" + id, true, false) != null, "a card exists for frame " + id):
            return
    if not _check(_button(main, "EQUIPPED") != null and _button(main, "EQUIPPED").disabled, "the worn frame shows a disabled EQUIPPED button"):
        return
    if not _check(_button(main, "UNLOCK  250") != null and _button(main, "NEED 190 MORE") != null and _button(main, "LOCKED") != null and _button(main, "LOCKED").disabled and _has(main, "0 / 50 ACHIEVEMENTS CLAIMED") and _button(main, "BUY  TEST $1.99") != null, "locked frames show UNLOCK, how many coins are missing, what to earn or the real price"):
        return
    # too poor: pressing tells you, buys nothing
    _button(main, "NEED 190 MORE").pressed.emit()
    await _frames(3)
    if not _check(main.coins == 260 and not main.owned_avatar_frames.has("ocean") and _has(main, "You need 190 more coins"), "a frame you cannot afford is not bought and the page explains"):
        return
    # buy bronze
    _button(main, "UNLOCK  250").pressed.emit()
    await _frames(3)
    if not _check(main.coins == 10 and main.owned_avatar_frames.has("bronze") and main.equipped_avatar_frame == "bronze", "unlocking bronze costs 250 coins and equips it"):
        return
    if not _check(_has(main, "Bronze Explorer") and _has(main, "2 / 20 unlocked") and _has(main, "Unlocked and equipped"), "the page updates after buying"):
        return
    # switch back for free
    _button(main, "EQUIP").pressed.emit()
    await _frames(3)
    if not _check(main.equipped_avatar_frame == "classic" and main.coins == 10, "equipping an owned frame is free"):
        return
    if not _check(_button(main, "BACK TO CUSTOMIZATION") != null, "the page has a back button"):
        return
    print("QA_ALL_PASS frames_screen")
    quit(0)
