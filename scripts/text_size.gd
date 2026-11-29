extends RefCounted
# Phase 59.9: one place that decides how big text is on a phone.
# The 720-wide layout is shown about 366 points wide in Safari on an iPhone, so size 22 there is about 11 points,
# the smallest size Apple recommends. Use px() for every label and button. Text drawn inside game pieces sizes itself.
const MIN := 22
const SAME_FROM := 30

# Sizes up to 17 become MIN, sizes from SAME_FROM stay the same, and sizes in between keep their order.
static func px(size: int) -> int:
    if size >= SAME_FROM:
        return size
    return maxi(MIN, roundi(lerpf(float(MIN), float(SAME_FROM), (float(size) - 17.0) / float(SAME_FROM - 17))))

# The default for controls that do not set a size.
static func default_theme() -> Theme:
    var text_theme := Theme.new()
    text_theme.default_font_size = MIN
    return text_theme
