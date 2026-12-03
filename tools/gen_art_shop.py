#!/usr/bin/env python3
"""Draws the Shop artwork (Fantasy Arcade style), all in code:
  assets/lobby/shop_banner.png                    960 x 260   'TREASURE MARKET' header
  assets/lobby/shop_cat_<themes|avatars|effects|frames>.png   360 x 300   category tiles
  assets/lobby/shop_cat_store_<games|looks|coins|pass>.png       360 x 300   Store tiles (74.0)
  assets/lobby/shop_effect_<id>.png               128 x 128   victory-effect icons
Run from the project folder:  python3 tools/gen_art_shop.py
Only the Store tiles:          python3 tools/gen_art_shop.py store"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def glow(img, cx, cy, rx, ry, color, blur=0.5):
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(max(rx, ry) * blur)))

def coin(L, cx, cy, r):
    L.ellipse((cx - r, cy - r, cx + r, cy + r), GOLD_D, light=.1, dark=-.1)
    m = L.ellipse((cx - r * .8, cy - r * .8, cx + r * .8, cy + r * .8), GOLD, light=.4, dark=-.1)
    L.poly(star_points(cx, cy, r * .45, r * .2), hexc("#fff0a0"), light=0, dark=-.1)

def chest(L, cx, cy, w):
    h = w * .62
    L.rrect((cx - w / 2, cy - h * .2, cx + w / 2, cy + h / 2), w * .06, hexc("#9a5a2b"), light=.25, dark=-.3)
    L.rrect((cx - w / 2 - 2, cy - h * .62, cx + w / 2 + 2, cy - h * .1), w * .22, hexc("#b8702f"), light=.3, dark=-.25)
    for dx in (-w * .32, w * .32):
        L.rrect((cx + dx - w * .045, cy - h * .62, cx + dx + w * .045, cy + h / 2), 3, GOLD, light=.3, dark=-.2)
    L.rrect((cx - w * .08, cy - h * .22, cx + w * .08, cy + h * .12), 5, GOLD_L, light=.2, dark=-.2)
    L.ellipse((cx - w * .03, cy - h * .12, cx + w * .03, cy - h * .04), PLUM_D, light=0, dark=0)

def banner():
    W, H = 960, 260
    img = sky(W, H, hexc("#1f6f86"), hexc("#16103f"), stars=60, seed=5, glow=(480, 140, 340, hexc("#ffd36a", 90)))
    L = Layer(W, H, 3)
    L.poly([(0, 230), (160, 190), (330, 225), (520, 180), (700, 222), (860, 190), (960, 215), (960, 260), (0, 260)], hexc("#1c2c6b"), light=.1, dark=-.2)
    chest(L, 130, 190, 120); chest(L, 830, 190, 120)
    for cx, cy in [(60, 222), (90, 232), (200, 226), (760, 226), (870, 232), (905, 222)]: coin(L, cx, cy, 15)
    for i, (cx, cy, c) in enumerate([(230, 160, PINK), (270, 205, CYAN), (700, 160, GREEN), (730, 205, PURPLE)]):
        gem(L, cx, cy, 44, c)
    img.alpha_composite(L.final())
    t = title_text(700, 120, "TREASURE MARKET", 66, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=9); img.alpha_composite(t, (130, 40))
    Ov(img).text((480, 175), "UNLOCK SPARKLING STYLE", font=font(FONT_BOLD, 22), fill=hexc("#ffe9b0"), anchor="mm")
    S = Layer(W, H, 2)
    for x, y, r in [(100, 50, 12), (880, 60, 12), (330, 30, 8), (640, 28, 9), (60, 130, 7), (910, 140, 7)]: sparkle(S, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(S.final(outline=False))
    return card_frame(img, radius=26)

def category(kind, top, bottom, label, label_size=50):
    W, H = 360, 300
    base = vgrad(W, H, hexc(top), hexc(bottom)).convert("RGBA")
    glow(base, 180, 115, 150, 105, hexc("#ffffff", 70))
    rnd = random.Random(len(label)); o = Ov(base)
    for _ in range(24): x, y, r = rnd.uniform(0, W), rnd.uniform(0, H * .7), rnd.choice([1, 1.5, 2]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(110, 220)))
    L = Layer(W, H, 4); cx, cy = 180, 112
    if kind == "themes":      # paint palette
        L.shape(lambda d, s: d.ellipse([(cx - 80) * s, (cy - 62) * s, (cx + 80) * s, (cy + 62) * s], fill=255), hexc("#e8b878"), light=.3, dark=-.2)
        L.ellipse((cx + 28, cy + 8, cx + 62, cy + 40), hexc("#2a1258"), light=0, dark=0)
        for dx, dy, c in [(-52, -18, PINK), (-22, -42, CYAN), (16, -42, GOLD), (50, -16, GREEN), (-48, 22, PURPLE)]: L.ellipse((cx + dx - 17, cy + dy - 17, cx + dx + 17, cy + dy + 17), c)
    elif kind == "avatars":   # friendly sprite circle
        L.ellipse((cx - 70, cy - 70, cx + 70, cy + 70), hexc("#ffd36a"), light=.3, dark=-.15)
        L.ellipse((cx - 55, cy - 55, cx + 55, cy + 55), hexc("#fff0b8"), light=.2, dark=-.05)
        L.ellipse((cx - 30, cy - 18, cx - 14, cy + 4), PLUM_D, light=0, dark=0); L.ellipse((cx + 14, cy - 18, cx + 30, cy + 4), PLUM_D, light=0, dark=0)
        L.shape(lambda d, s: d.arc([(cx - 28) * s, (cy - 6) * s, (cx + 28) * s, (cy + 38) * s], 15, 165, fill=255, width=7 * s), PLUM_D, light=0, dark=0)
        L.ellipse((cx - 50, cy + 6, cx - 32, cy + 22), hexc("#ff9ec0", 200), light=0, dark=0); L.ellipse((cx + 32, cy + 6, cx + 50, cy + 22), hexc("#ff9ec0", 200), light=0, dark=0)
    elif kind == "effects":   # confetti burst
        for k in range(10):
            a = math.radians(k * 36 + 10); r = 60 + (k % 3) * 14
            x, y = cx + r * math.cos(a), cy + r * math.sin(a) * .85
            col = [PINK, CYAN, GOLD, GREEN, PURPLE][k % 5]
            if k % 2 == 0: L.poly(star_points(x, y, 15, 6), col)
            else: L.ellipse((x - 9, y - 9, x + 9, y + 9), col)
        L.poly(star_points(cx, cy, 36, 15), GOLD_L)
    elif kind == "store_games":   # four game tiles
        for i, (dx, dy, c) in enumerate([(-38, -34, PINK), (38, -34, CYAN), (-38, 40, GREEN), (38, 40, GOLD)]):
            L.rrect((cx + dx - 32, cy + dy - 30, cx + dx + 32, cy + dy + 30), 12, c, light=.3, dark=-.2)
            L.poly(star_points(cx + dx, cy + dy, 13, 5.5), hexc("#fff6d8"), light=0, dark=-.1)
    elif kind == "store_looks":   # crown over a gem
        L.poly([(cx - 70, cy - 30), (cx - 40, cy + 8), (cx, cy - 56), (cx + 40, cy + 8), (cx + 70, cy - 30), (cx + 58, cy + 30), (cx - 58, cy + 30)], GOLD, light=.35, dark=-.2)
        L.rrect((cx - 60, cy + 22, cx + 60, cy + 42), 6, GOLD_D, light=.2, dark=-.2)
        for x, y, c in [(cx - 70, cy - 34, PINK), (cx, cy - 60, CYAN), (cx + 70, cy - 34, GREEN)]: L.ellipse((x - 11, y - 11, x + 11, y + 11), c)
        gem(L, cx, cy + 6, 34, PURPLE)
    elif kind == "store_coins":   # chest and a pile of coins
        chest(L, cx - 20, cy + 6, 140)
        for x, y, r in [(cx + 70, cy + 44, 24), (cx + 46, cy + 52, 20), (cx + 92, cy + 50, 18), (cx + 70, cy + 18, 20)]: coin(L, x, y, r)
    elif kind == "store_pass":    # a golden ticket with a skip arrow
        L.rrect((cx - 92, cy - 52, cx + 92, cy + 52), 18, GOLD, light=.35, dark=-.2)
        L.rrect((cx - 78, cy - 40, cx + 78, cy + 40), 12, hexc("#4a2a8f"), light=.1, dark=-.1)
        for x0 in (-46, 0):
            L.poly([(cx + x0 - 10, cy - 28), (cx + x0 + 34, cy), (cx + x0 - 10, cy + 28)], hexc("#7fe8ff"), light=.25, dark=-.15)
        L.rrect((cx + 38, cy - 28, cx + 50, cy + 28), 3, hexc("#7fe8ff"), light=.25, dark=-.15)
    else:                     # ornate frame
        L.ellipse((cx - 76, cy - 76, cx + 76, cy + 76), GOLD, light=.35, dark=-.2)
        L.ellipse((cx - 56, cy - 56, cx + 56, cy + 56), hexc("#2a1258"), light=0, dark=0)
        L.ellipse((cx - 46, cy - 46, cx + 46, cy + 46), hexc("#4a2a8f"), light=.1, dark=-.1)
        for a in (-90, 30, 150):
            x, y = cx + 76 * math.cos(math.radians(a)), cy + 76 * math.sin(math.radians(a)); gem(L, x, y, 30, [PINK, CYAN, GREEN][(a + 90) // 120])
    for x, y, r in [(46, 60, 9), (318, 80, 11), (300, 190, 7), (52, 180, 8)]: sparkle(L, x, y, r, hexc("#fff6d8"))
    base.alpha_composite(L.final())
    t = title_text(340, 90, label, label_size, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ffb43a"), stroke=8); base.alpha_composite(t, (10, 206))
    return card_frame(base, radius=34)

def effect_icon(kind):
    L = Layer(128, 128, 4); cx = cy = 64
    if kind == "classic":
        for k in range(9):
            a = math.radians(k * 40); r = 34 + (k % 2) * 10; x, y = cx + r * math.cos(a), cy + r * math.sin(a)
            L.rrect((x - 8, y - 4, x + 8, y + 4), 2, [PINK, CYAN, GOLD, GREEN, PURPLE][k % 5])
        L.poly(star_points(cx, cy, 20, 8), GOLD_L)
    elif kind == "starlight":
        L.poly(star_points(cx, cy, 44, 18), GOLD, light=.12)
        for x, y, r in [(24, 28, 12), (104, 36, 10), (96, 100, 12), (26, 98, 9)]: L.poly(star_points(x, y, r, r * .42), GOLD_L)
    elif kind == "ocean":
        for x, y, r, c in [(44, 74, 28, CYAN), (86, 50, 20, hexc("#7fe8ff")), (88, 96, 14, hexc("#4be3ff")), (30, 36, 11, hexc("#9ff0ff"))]:
            L.ellipse((x - r, y - r, x + r, y + r), c); sparkle(L, x - r * .35, y - r * .35, r * .35, WHITE)
    else:
        for x, y, s, c in [(64, 70, 52, PINK), (28, 34, 26, hexc("#ff8fc9")), (100, 32, 22, hexc("#ff7ab0"))]:
            L.ellipse((x - s * .55, y - s * .5, x, y + s * .05), c); L.ellipse((x, y - s * .5, x + s * .55, y + s * .05), c)
            L.poly([(x - s * .55, y - s * .18), (x + s * .55, y - s * .18), (x, y + s * .5)], c)
    return L.final()

STORE_TILES = [("store_games", "#2f8f5a", "#173a6e", "GAME PACKS", 42), ("store_looks", "#b8508f", "#3a1a78", "PREMIUM", 50),
               ("store_coins", "#c98a1f", "#6a2a3a", "COINS", 50), ("store_pass", "#2a7fd0", "#2a1470", "AD SKIPS", 46)]

def store_tiles(out):
    for kind, top, bot, label, size in STORE_TILES:
        category(kind, top, bot, label, size).save(os.path.join(out, "shop_cat_%s.png" % kind))
    print("store tiles")

if __name__ == "__main__":
    out = os.path.join(ROOT, "lobby")
    if sys.argv[1:] == ["store"]:
        store_tiles(out); sys.exit()
    banner().save(os.path.join(out, "shop_banner.png")); print("banner")
    for kind, top, bot, label in [("themes", "#d94f9a", "#4a1670", "THEMES"), ("avatars", "#e08a1f", "#7a2a60", "AVATARS"), ("effects", "#1fa0b8", "#2a1a78", "EFFECTS"), ("frames", "#6a3fd8", "#2a1470", "FRAMES")]:
        category(kind, top, bot, label).save(os.path.join(out, "shop_cat_%s.png" % kind))
    print("categories")
    store_tiles(out)
    for e in ("classic", "starlight", "ocean", "hearts"): effect_icon(e).save(os.path.join(out, "shop_effect_%s.png" % e))
    print("effect icons")
