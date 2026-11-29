extends Control
## Shared fantasy playfield background. Purely visual; never captures input.
const SKY_TEXTURE: Texture2D = preload("res://assets/fantasy_arcade/sky_kingdom.png")
var accent: Color = Color("#a78bfa")

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    resized.connect(queue_redraw)

func _draw() -> void:
    if size.x <= 1.0 or size.y <= 1.0:
        return
    # Crop the picture to fit instead of stretching it.
    var art: Vector2 = SKY_TEXTURE.get_size()
    var shown: Vector2 = size / maxf(size.x / art.x, size.y / art.y)
    draw_texture_rect_region(SKY_TEXTURE, Rect2(Vector2.ZERO, size), Rect2((art - shown) * 0.5, shown))
    # A translucent dark edge keeps targets and text legible without hiding the scenery.
    var edge := Color("#231943")
    edge.a = 0.24
    draw_rect(Rect2(Vector2.ZERO, size), edge, false, 5.0)
    var gold := Color("#ffd15a")
    gold.a = 0.80
    draw_line(Vector2(10, 10), Vector2(size.x - 10, 10), gold, 2.0)
    draw_line(Vector2(10, size.y - 10), Vector2(size.x - 10, size.y - 10), gold, 2.0)
