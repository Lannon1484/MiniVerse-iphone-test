extends SceneTree
# Phase 74.2: avatars are in Profile > Customize, as well as in the Shop. Equipping, buying and previewing one there
# keeps the player in Profile.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Economy = preload("res://scripts/economy.gd")
var failures := 0
var main


func _initialize() -> void:
    create_timer(90.0).timeout.connect(_watchdog)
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

func _card_button(id: String) -> Button:
    var card: Node = main.content.find_child("Cosmetic_" + id, true, false)
    if card == null:
        return null
    var buttons: Array = card.find_children("*", "Button", true, false).filter(func(b): return not str(b.name).begins_with("Preview"))
    return buttons.back() if not buttons.is_empty() else null

func _texts() -> String:
    var out := ""
    for node in main.find_children("*", "Label", true, false) + main.find_children("*", "Button", true, false):
        if not node.is_queued_for_deletion():
            out += str(node.text) + "|"
    return out

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_74_2_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false
    main.billing.store.mode = "ok"

    # The Customize menu has an Avatars tile.
    main._open_profile_section("customize")
    await _frames(3)
    var tile: TextureButton = null
    for node in main.content.find_children("*", "TextureButton", true, false):
        if (node as TextureButton).texture_normal != null and (node as TextureButton).texture_normal.resource_path.ends_with("prof_avatars.png"):
            tile = node
    _check(tile != null and tile.size.x >= 150.0, "Profile > Customize has an Avatars tile")
    _check(_texts().contains("1 / %d unlocked" % main.SHOP_AVATARS.size()), "its caption says how many avatars are unlocked")
    if tile != null:
        tile.pressed.emit()
        await _frames(3)
    _check(main.current_tab == "profile" and main.profile_section == "avatars", "it opens the Avatars page in Profile")
    var missing: Array = main.SHOP_AVATARS.filter(func(item): return main.content.find_child("Cosmetic_" + str(item["id"]), true, false) == null).map(func(item): return item["id"])
    _check(missing.is_empty(), "the page lists every avatar: %s" % [missing])
    _check(main.content.find_child("AvatarWearing", true, false) != null and _texts().contains("BACK TO CUSTOMIZATION"), "it shows the equipped avatar and a back button")
    # Every line in the EQUIPPED box is on one line, not squeezed a letter at a time.
    var squeezed: Array = []
    for label in main.content.find_child("AvatarWearing", true, false).find_children("*", "Label", true, false):
        if label.get_line_count() > 1 or (label.text.length() > 3 and label.size.x < 40.0):
            squeezed.append(label.text)
    _check(squeezed.is_empty(), "the EQUIPPED box's words fit on their lines: %s" % [squeezed])

    # Buying one with coins, then equipping another, stays in Profile.
    var coin_avatar: Dictionary = {}
    for item in main.SHOP_AVATARS:
        if Economy.unlock_type(item) == "coins" and coin_avatar.is_empty():
            coin_avatar = item
    var coin_id: String = str(coin_avatar["id"])
    main.coins = int(coin_avatar["price"]) + 5
    _card_button(coin_id).pressed.emit()
    await _frames(3)
    _check(main.owned_avatars.has(coin_id) and main.equipped_avatar == coin_id and main.coins == 5, "buying a coin avatar here unlocks and equips it (%s)" % coin_id)
    _check(main.current_tab == "profile" and main.profile_section == "avatars", "and stays on the Avatars page")
    _card_button("star").pressed.emit()
    await _frames(3)
    _check(main.equipped_avatar == "star" and main.profile_section == "avatars", "equipping another stays on the page too")

    # A premium avatar can be bought here (test store) and stays in Profile.
    var premium: Dictionary = {}
    for item in main.SHOP_AVATARS:
        if Economy.unlock_type(item) == "money" and premium.is_empty():
            premium = item
    _card_button(str(premium["id"])).pressed.emit()
    await _frames(3)
    _check(main.owned_avatars.has(str(premium["id"])) and main.current_tab == "profile" and main.profile_section == "avatars", "a premium avatar can be bought here, and the page stays open")

    # Previewing from Profile, and Back, return to Profile.
    var preview: Button = main.content.find_child("PreviewAvatar_" + coin_id, true, false)
    _check(preview != null, "each avatar has a PREVIEW button")
    if preview != null:
        preview.pressed.emit()
        await _frames(3)
        _check(main.current_tab == "profile" and main.content.find_child("PreviewAvatarBig", true, false) != null, "the preview opens, still in Profile")
        main.content.find_child("PreviewBack", true, false).pressed.emit()
        await _frames(3)
        _check(main.current_tab == "profile" and main.profile_section == "avatars", "Back returns to the Avatars page")

    # The Shop's avatars still work as before.
    main._open_shop_category("avatars")
    await _frames(3)
    var shop_preview: Button = main.content.find_child("PreviewAvatar_" + coin_id, true, false)
    if shop_preview != null:
        shop_preview.pressed.emit()
        await _frames(3)
        _check(main.current_tab == "shop", "a preview from the Shop stays in the Shop")
        main.pinned_bar.find_child("PreviewBack", true, false).pressed.emit()
        await _frames(3)
        _check(main.current_tab == "shop" and main.shop_category == "avatars", "and Back returns to the Shop's avatars")

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
