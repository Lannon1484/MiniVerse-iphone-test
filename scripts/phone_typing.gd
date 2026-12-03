extends Node
# Opens the phone keyboard for a text box in the web version. Every LineEdit needs attach().
#
# iPhones only open the keyboard when a tap itself picks a text box on the web page. Godot handles
# taps on its next frame, which can be too late. So a real text box from the web page sits over the
# game's one. It is invisible until it is tapped, and what is typed is copied to the game.
#
# Computers and phone apps use the game's own text box, so nothing is added there.
#
# Phase 72.1: a button inside a text box, such as CLEAR in the game search, is handled by the web page. A tap on it
# closes the keyboard, which moves the page under the finger, so the game used to get the tap in the wrong place.
# Now the page catches that tap before the game sees it, empties the box and tells the game.

const SPACE_NAME := "TypingSpace"
# Gap left above a text box when it moves to the top for typing. Boxes with a label need room for it.
const TOP_GAP := 8.0
const LABEL_GAP := 48.0
const PAGE_CODE := """
(function () {
    if (window.MiniVerseTyping) { return; }
    var canvas = document.querySelector('canvas');
    var boxes = {};
    var held = 0, heldWidth = 0, timer = 0;

    // Some phones report a shorter page while the keyboard is open, which would shrink the whole
    // game. Keep the height from before typing, unless the phone is turned.
    var real = Object.getOwnPropertyDescriptor(window, 'innerHeight');
    var canHold = !!(real && real.get && real.configurable);
    function realHeight() { return canHold ? real.get.call(window) : window.innerHeight; }
    if (canHold) {
        Object.defineProperty(window, 'innerHeight', {
            configurable: true, enumerable: real.enumerable, set: real.set,
            get: function () { return held && window.innerWidth === heldWidth ? held : realHeight(); }
        });
    }
    function hold() {
        clearTimeout(timer);
        if (!held) { held = realHeight(); heldWidth = window.innerWidth; }
    }
    function release(tries) {
        clearTimeout(timer);
        // Wait for the keyboard to close, but not for long: the browser's own bars may have changed.
        if (held && realHeight() < held * 0.85 && tries > 0) {
            timer = setTimeout(function () { release(tries - 1); }, 100);
            return;
        }
        held = 0;
        // The phone may have moved the page to show the text box.
        window.scrollTo(0, 0);
    }
    function closeAll() {
        Object.keys(boxes).forEach(function (id) {
            if (document.activeElement === boxes[id].el) { boxes[id].el.blur(); }
        });
    }
    // Touching the game closes the keyboard.
    canvas.addEventListener('touchstart', closeAll, { passive: true });

    // A tap on a button inside a text box (CLEAR) is caught here, before the game or the code above sees it, so the
    // keyboard doesn't close and nothing moves under the finger. The rest of that touch is kept from the game too.
    var caught = {};
    function onButton(touch) {
        var rect = canvas.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0) { return null; }
        var x = (touch.clientX - rect.left) / rect.width, y = (touch.clientY - rect.top) / rect.height;
        var found = null;
        Object.keys(boxes).forEach(function (id) {
            var b = boxes[id].button;
            if (!found && b && x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h) { found = boxes[id]; }
        });
        return found;
    }
    function keep(event) {
        if (event.cancelable) { event.preventDefault(); }
        event.stopPropagation();
    }
    document.addEventListener('touchstart', function (event) {
        var hit = null;
        for (var i = 0; i < event.changedTouches.length; i++) {
            var box = onButton(event.changedTouches[i]);
            if (box) { hit = box; caught[event.changedTouches[i].identifier] = true; }
        }
        if (!hit) { return; }
        keep(event);
        hit.el.value = '';
        hit.send('clear');
    }, { capture: true, passive: false });
    ['touchmove', 'touchend', 'touchcancel'].forEach(function (name) {
        document.addEventListener(name, function (event) {
            var mine = event.changedTouches.length > 0;
            for (var i = 0; i < event.changedTouches.length; i++) {
                var touchId = event.changedTouches[i].identifier;
                if (!caught[touchId]) { mine = false; }
                if (name !== 'touchmove') { delete caught[touchId]; }
            }
            if (mine) { keep(event); }
        }, { capture: true, passive: false });
    });

    window.MiniVerseTyping = {
        touch: 'ontouchstart' in window || navigator.maxTouchPoints > 0,
        add: function (id, callback, label, kind, maxLength) {
            var el = document.createElement('input');
            var box = { el: el, live: true, button: null };
            var startY = 0, lastY = 0, swiping = false;
            boxes[id] = box;
            el.type = 'text';
            el.id = 'miniverse-typing-' + id;
            el.autocomplete = 'off';
            el.spellcheck = false;
            el.setAttribute('aria-label', label);
            el.setAttribute('autocorrect', 'off');
            el.setAttribute('autocapitalize', kind === 'search' ? 'off' : kind);
            el.setAttribute('enterkeyhint', kind === 'search' ? 'search' : 'done');
            if (maxLength > 0) { el.maxLength = maxLength; }
            el.style.cssText = 'position:absolute;display:none;opacity:0;margin:0;box-sizing:border-box;' +
                'border-style:solid;border-color:transparent;background-clip:padding-box;outline:none;' +
                'box-shadow:none;-webkit-appearance:none;appearance:none;touch-action:none;' +
                '-webkit-user-select:text;user-select:text;font-family:system-ui,sans-serif;';
            function send(kindOfEvent, amount) {
                if (box.live) { callback(kindOfEvent, el.value, el.selectionEnd || 0, amount || 0); }
            }
            box.send = send;
            el.addEventListener('focus', function () {
                hold();
                el.style.opacity = '1';
                send('start');
            });
            el.addEventListener('input', function () { send('type'); });
            el.addEventListener('blur', function () {
                el.style.opacity = '0';
                send('type');
                send('end');
                release(15);
            });
            el.addEventListener('keydown', function (event) {
                if (event.key === 'Enter' && !event.isComposing) {
                    event.preventDefault();
                    el.blur();
                }
            });
            // Swiping from a text box scrolls the game's page.
            el.addEventListener('touchstart', function (event) {
                startY = lastY = event.touches[0].clientY;
                swiping = false;
            }, { passive: true });
            el.addEventListener('touchmove', function (event) {
                if (document.activeElement === el) { return; }
                var y = event.touches[0].clientY;
                if (!swiping && Math.abs(y - startY) < 8) { return; }
                swiping = true;
                if (event.cancelable) { event.preventDefault(); }
                send('swipe', (lastY - y) / canvas.clientHeight);
                lastY = y;
            }, { passive: false });
            // Added last, so the keyboard's next and previous buttons follow the game's order.
            document.body.appendChild(el);
        },
        place: function (id, json) {
            var box = boxes[id];
            if (!box) { return; }
            var el = box.el, at = JSON.parse(json), style = el.style;
            var typing = document.activeElement === el;
            // Where its button is, as shares of the game, or nothing.
            box.button = at.button && at.button.length === 4 ? { x: at.button[0], y: at.button[1], w: at.button[2], h: at.button[3] } : null;
            // Hiding a text box closes the keyboard, so never do that while someone is typing.
            if (at.w <= 0 || at.h <= 0) {
                if (!typing) { style.display = 'none'; }
                return;
            }
            var width = canvas.clientWidth, height = canvas.clientHeight;
            var unit = at.unit * height;
            style.left = (canvas.offsetLeft + at.x * width) + 'px';
            style.top = (canvas.offsetTop + at.y * height) + 'px';
            style.width = (at.w * width) + 'px';
            style.height = (at.h * height) + 'px';
            style.borderWidth = (3 * unit) + 'px';
            style.borderRadius = (14 * unit) + 'px';
            style.padding = '0 ' + (12 * unit) + 'px';
            // iPhones zoom in on text smaller than 16 px.
            style.fontSize = Math.max(16, at.size * unit) + 'px';
            style.color = style.caretColor = at.color;
            style.backgroundColor = at.back;
            style.display = 'block';
            if (!typing && el.value !== at.text) { el.value = at.text; }
        },
        clear: function (id) {
            if (boxes[id]) { boxes[id].el.value = ''; }
        },
        remove: function (id) {
            var box = boxes[id];
            if (!box) { return; }
            var typing = document.activeElement === box.el;
            box.live = false;
            delete boxes[id];
            box.el.remove();
            if (typing) { release(15); }
        }
    };
})();
"""

static var typing_now: Node = null
static var next_id := 0

var field: LineEdit
var label := ""
var kind := ""
var beside: Control
var page: Variant = null
var callback: Variant = null
var id := 0
var last_place := ""
var swipe_left := 0.0


# kind sets the phone keyboard's capital letters: "search" (none), "words" or "sentences".
# beside is a button inside the text box that must stay tappable.
static func attach(line_edit: LineEdit, box_label: String, box_kind: String, box_beside: Control = null) -> void:
    var typing = new()
    typing.field = line_edit
    typing.label = box_label
    typing.kind = box_kind
    typing.beside = box_beside
    line_edit.add_child(typing)


func _ready() -> void:
    set_process(false)
    if not OS.has_feature("web"):
        return
    JavaScriptBridge.eval(PAGE_CODE, true)
    page = JavaScriptBridge.get_interface("MiniVerseTyping")
    if page == null or not bool(page.touch):
        page = null
        return
    next_id += 1
    id = next_id
    callback = JavaScriptBridge.create_callback(_on_page_event)
    page.add(id, callback, label, kind, field.max_length)
    set_process(true)


func _exit_tree() -> void:
    if typing_now == self:
        typing_now = null
    if page != null:
        page.remove(id)
        page = null


func _process(_delta: float) -> void:
    _remove_space()
    if page != null:
        _place()
    elif not _has_space():
        set_process(false)


func _on_page_event(args: Array) -> void:
    # The page was already replaced.
    if not is_inside_tree() or field.is_queued_for_deletion():
        return
    match str(args[0]):
        "start": started()
        "type": typed(str(args[1]), int(args[2]))
        "end": ended()
        "swipe": swiped(float(args[3]))
        "clear": cleared()


# Someone tapped the text box. Move it to the top, so the keyboard doesn't cover it.
func started() -> void:
    typing_now = self
    set_process(true)
    var scroll := _scroll()
    if scroll == null:
        return
    var content := scroll.get_child(0) as Control
    # With this space, even a short page can scroll far enough.
    if not _has_space():
        var space := Control.new()
        space.name = SPACE_NAME
        space.mouse_filter = Control.MOUSE_FILTER_IGNORE
        space.custom_minimum_size.y = scroll.size.y
        content.add_child(space)
    await get_tree().process_frame
    await get_tree().process_frame
    if is_inside_tree() and typing_now == self:
        var gap := TOP_GAP if kind == "search" else LABEL_GAP
        scroll.scroll_vertical += roundi(field.global_position.y - scroll.global_position.y - gap)


func typed(text: String, caret: int) -> void:
    if field.text != text:
        var before := field.text
        # This also applies the text box's length limit.
        field.text = text
        if field.text != before:
            field.text_changed.emit(field.text)
    field.caret_column = mini(caret, field.text.length())


# The button inside the text box (CLEAR) was tapped. The page already emptied its own box.
func cleared() -> void:
    typed("", 0)


func ended() -> void:
    if typing_now == self:
        typing_now = null


# amount is a share of the screen's height. Swiping up is positive.
func swiped(amount: float) -> void:
    var scroll := _scroll()
    if scroll == null:
        return
    swipe_left += amount * field.get_window().size.y / _to_window().get_scale().y
    var step := roundi(swipe_left)
    swipe_left -= step
    scroll.scroll_vertical += step


# Where the phone's text box goes, as shares of the screen. Empty when the game's box is out of sight.
func screen_area() -> Rect2:
    if not field.is_visible_in_tree():
        return Rect2()
    var area := field.get_global_rect()
    if is_instance_valid(beside) and beside.visible:
        area.end.x = minf(area.end.x, beside.global_position.x)
    return _on_screen(area)


# Where the button inside the text box (CLEAR) is, as shares of the screen. Empty when it can't be seen or tapped.
func button_area() -> Rect2:
    if not field.is_visible_in_tree() or not is_instance_valid(beside) or not beside.is_visible_in_tree():
        return Rect2()
    if beside is BaseButton and (beside as BaseButton).disabled:
        return Rect2()
    return _on_screen(beside.get_global_rect())


# The part of a game area that can be seen in the page's scrolling part, as shares of the screen.
func _on_screen(area: Rect2) -> Rect2:
    var scroll := _scroll()
    if scroll != null:
        area = area.intersection(scroll.get_global_rect())
    if not area.has_area():
        return Rect2()
    var window := Vector2(field.get_window().size)
    var on_window: Rect2 = _to_window() * area
    return Rect2(on_window.position / window, on_window.size / window)


# Puts the phone's text box over the game's. It is only updated when something changes.
func _place() -> void:
    var area := screen_area()
    var window := Vector2(field.get_window().size)
    var style := field.get_theme_stylebox("normal") as StyleBoxFlat
    var back := Color("#17213b")
    if style != null:
        back = Color(style.bg_color, 1.0)
    var place := JSON.stringify({
        "x": area.position.x, "y": area.position.y, "w": area.size.x, "h": area.size.y,
        "unit": _to_window().get_scale().y / window.y,
        "size": field.get_theme_font_size("font_size"),
        "color": "#" + field.get_theme_color("font_color").to_html(false),
        "back": "#" + back.to_html(false),
        "text": field.text,
        "button": _shares(button_area()),
        "window": "%dx%d" % [window.x, window.y],
        # Place it again when typing stops, in case the page skipped an update while typing.
        "typing": typing_now == self,
    })
    if place != last_place:
        last_place = place
        page.place(id, place)


func _shares(area: Rect2) -> Array:
    return [area.position.x, area.position.y, area.size.x, area.size.y] if area.has_area() else []


# Removing the space can move the page. If that happened as the keyboard closed, the tap that
# closed it would miss its button. So it stays until the page can lose it without moving.
func _remove_space() -> void:
    if typing_now != null or not _has_space():
        return
    var scroll := _scroll()
    var content := scroll.get_child(0) as Control
    var space := content.get_node(SPACE_NAME) as Control
    var height_without := content.size.y - space.size.y - content.get_theme_constant("separation")
    if scroll.scroll_vertical == 0 or scroll.scroll_vertical + scroll.size.y <= height_without:
        content.remove_child(space)
        space.queue_free()


func _has_space() -> bool:
    var scroll := _scroll()
    return scroll != null and scroll.get_child(0).has_node(SPACE_NAME)


func _scroll() -> ScrollContainer:
    var node := field.get_parent()
    while node != null and not node is ScrollContainer:
        node = node.get_parent()
    return node as ScrollContainer


# From game units to the window's pixels, including the bars beside the game.
func _to_window() -> Transform2D:
    return field.get_viewport().get_final_transform()
