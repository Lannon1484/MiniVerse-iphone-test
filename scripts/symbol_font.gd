extends RefCounted
# Phase 59.4: adds the game's own symbols (stars, hearts, arrows...) to Godot's built-in font.
# Desktop builds can borrow missing symbols from system fonts, but web builds cannot and show boxes instead.
# The font is drawn by tools/gen_symbol_font.py. Call install() before a screen creates any text.
const SYMBOLS := preload("res://assets/fonts/miniverse_symbols.ttf")

static func install() -> void:
    var font: Font = ThemeDB.fallback_font
    if font.fallbacks.has(SYMBOLS):
        return
    var fonts: Array[Font] = font.fallbacks.duplicate()
    fonts.append(SYMBOLS)
    font.fallbacks = fonts
