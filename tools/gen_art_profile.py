#!/usr/bin/env python3
"""Draws the Profile artwork (Fantasy Arcade style), all in code:
  assets/lobby/profile_banner.png        960 x 260   'HERO HALL' header
  assets/lobby/prof_<key>.png            300 x 250   customization tiles (showcase, name_styles, identity, decorations,
                                                     banners, avatars, frames, badges, titles, collection)
Run from the project folder:  python3 tools/gen_art_profile.py
One tile only:                 python3 tools/gen_art_profile.py avatars"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *
from gen_art_shop import chest, coin, glow

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")

def shield(L, cx, cy, w, color):
    h = w * 1.15
    pts = [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h * .1), (cx, cy + h / 2), (cx - w / 2, cy + h * .1)]
    L.poly(pts, shade(color, -.3), light=0, dark=0)
    k = .84
    L.poly([(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in pts], color, light=.3, dark=-.15)
    L.poly(star_points(cx, cy - h * .02, w * .27, w * .11), GOLD_L)

def crown(L, cx, cy, w):
    h = w * .6
    L.poly([(cx - w / 2, cy + h / 2), (cx - w / 2, cy - h * .25), (cx - w * .25, cy + h * .05), (cx, cy - h / 2), (cx + w * .25, cy + h * .05), (cx + w / 2, cy - h * .25), (cx + w / 2, cy + h / 2)], GOLD, light=.35, dark=-.15)
    L.rrect((cx - w / 2, cy + h * .3, cx + w / 2, cy + h * .55), 4, GOLD_D, light=.2, dark=-.1)
    for dx, c in [(-w * .3, PINK), (0, CYAN), (w * .3, GREEN)]: L.ellipse((cx + dx - w * .06, cy + h * .33, cx + dx + w * .06, cy + h * .5), c, light=.3, dark=-.1)

def banner():
    W, H = 960, 260
    img = sky(W, H, hexc("#5b2aa8"), hexc("#190d44"), stars=60, seed=9, glow=(480, 130, 340, hexc("#ff9ad0", 90)))
    L = Layer(W, H, 3)
    for cx, col in [(110, PINK), (850, CYAN)]:
        L.rrect((cx - 3, 18, cx + 3, 230), 3, hexc("#8a5a2b"), light=.3, dark=-.2)
        L.poly([(cx - 50, 30), (cx + 50, 30), (cx + 50, 150), (cx, 124), (cx - 50, 150)], col, light=.25, dark=-.25)
        L.poly(star_points(cx, 76, 20, 8), GOLD_L)
    shield(L, 215, 190, 80, hexc("#5b8cff")); shield(L, 745, 190, 80, hexc("#ff5fb7"))
    crown(L, 215, 120, 62); crown(L, 745, 120, 62)
    img.alpha_composite(L.final())
    t = title_text(640, 120, "HERO HALL", 78, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=9); img.alpha_composite(t, (160, 38))
    Ov(img).text((480, 170), "YOUR ADVENTURE, YOUR LEGACY", font=font(FONT_BOLD, 21), fill=hexc("#ffe9b0"), anchor="mm")
    S = Layer(W, H, 2)
    for x, y, r in [(300, 36, 11), (660, 40, 11), (56, 150, 8), (905, 150, 8), (480, 228, 8)]: sparkle(S, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(S.final(outline=False))
    return card_frame(img, radius=26)

TILES = {  # key: (label, top, bottom)
    "showcase": ("SHOWCASE", "#e08a1f", "#7a2a60"), "name_styles": ("NAME STYLE", "#d94f9a", "#4a1670"),
    "identity": ("IDENTITY", "#1fa0b8", "#2a1a78"), "decorations": ("DECOR", "#6a3fd8", "#2a1470"),
    "banners": ("BANNERS", "#2f8f5f", "#1a2a6a"), "avatars": ("AVATARS", "#2f9fd0", "#3a1a78"), "frames": ("FRAMES", "#c04a4a", "#4a1a60"),
    "badges": ("BADGES", "#d9a21f", "#6a2a60"), "titles": ("TITLES", "#3f6ad8", "#241470"),
    "collection": ("COLLECTION", "#1f9a8a", "#2a1a78")}

def tile(key):
    label, top, bot = TILES[key]; W, H = 300, 250
    base = vgrad(W, H, hexc(top), hexc(bot)).convert("RGBA"); glow(base, 150, 95, 120, 85, hexc("#ffffff", 70))
    rnd = random.Random(len(label) * 7); o = Ov(base)
    for _ in range(18): x, y, r = rnd.uniform(0, W), rnd.uniform(0, H * .65), rnd.choice([1, 1.5, 2]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(110, 220)))
    L = Layer(W, H, 4); cx, cy = 150, 92
    if key == "showcase":
        for dx in (-50, 0, 50): L.poly([(cx + dx * .3, cy - 70), (cx + dx * .3 + 12, cy - 70), (cx + dx * 1.6 + 20, cy + 40), (cx + dx * 1.6 - 20, cy + 40)], hexc("#fff3b0", 70), light=0, dark=0)
        L.rrect((cx - 42, cy + 22, cx + 42, cy + 56), 8, hexc("#8d7bd8"), light=.3, dark=-.2)
        L.poly(star_points(cx, cy - 8, 40, 17), GOLD, light=.35)
    elif key == "name_styles":
        L.rrect((cx - 82, cy - 32, cx + 82, cy + 32), 14, GOLD, light=.35, dark=-.2); L.rrect((cx - 72, cy - 23, cx + 72, cy + 23), 9, hexc("#2a1258"), light=.1, dark=-.1)
        L.poly(star_points(cx - 52, cy, 14, 6), GOLD_L)
    elif key == "identity":
        L.rrect((cx - 70, cy - 48, cx + 70, cy + 48), 12, hexc("#f4efff"), light=.2, dark=-.15)
        L.ellipse((cx - 56, cy - 28, cx - 18, cy + 10), hexc("#ff9a3d")); L.rrect((cx - 8, cy - 24, cx + 54, cy - 12), 4, hexc("#8a7bd8")); L.rrect((cx - 8, cy - 2, cx + 40, cy + 8), 4, hexc("#b8aef0")); L.rrect((cx - 56, cy + 22, cx + 54, cy + 32), 4, hexc("#b8aef0"))
    elif key == "decorations":
        crown(L, cx, cy + 4, 96)
        for x, y, c in [(cx - 78, cy - 36, PINK), (cx + 78, cy - 30, CYAN)]: L.poly(star_points(x, y, 16, 6), c)
    elif key == "banners":
        L.rrect((cx - 52, cy - 62, cx - 46, cy + 70), 3, hexc("#8a5a2b"), light=.3, dark=-.2)
        L.poly([(cx - 46, cy - 58), (cx + 70, cy - 58), (cx + 48, cy - 22), (cx + 70, cy + 14), (cx - 46, cy + 14)], PINK, light=.25, dark=-.25); L.poly(star_points(cx + 6, cy - 22, 17, 7), GOLD_L)
    elif key == "avatars":   # a friendly face, like the Shop's Avatars tile (74.2)
        L.ellipse((cx - 60, cy - 60, cx + 60, cy + 60), hexc("#ffd36a"), light=.3, dark=-.15)
        L.ellipse((cx - 47, cy - 47, cx + 47, cy + 47), hexc("#fff0b8"), light=.2, dark=-.05)
        L.ellipse((cx - 26, cy - 16, cx - 12, cy + 4), PLUM_D, light=0, dark=0); L.ellipse((cx + 12, cy - 16, cx + 26, cy + 4), PLUM_D, light=0, dark=0)
        L.shape(lambda d, s: d.arc([(cx - 24) * s, (cy - 4) * s, (cx + 24) * s, (cy + 32) * s], 15, 165, fill=255, width=6 * s), PLUM_D, light=0, dark=0)
        L.ellipse((cx - 43, cy + 5, cx - 27, cy + 19), hexc("#ff9ec0", 200), light=0, dark=0); L.ellipse((cx + 27, cy + 5, cx + 43, cy + 19), hexc("#ff9ec0", 200), light=0, dark=0)
    elif key == "frames":
        L.ellipse((cx - 62, cy - 62, cx + 62, cy + 62), GOLD, light=.35, dark=-.2); L.ellipse((cx - 44, cy - 44, cx + 44, cy + 44), hexc("#2a1258"), light=0, dark=0); L.ellipse((cx - 36, cy - 36, cx + 36, cy + 36), hexc("#4a2a8f"), light=.1, dark=-.1)
        for a, c in ((-90, PINK), (30, CYAN), (150, GREEN)): gem(L, cx + 62 * math.cos(math.radians(a)), cy + 62 * math.sin(math.radians(a)), 26, c)
    elif key == "badges":
        L.poly([(cx - 34, cy - 70), (cx - 10, cy - 70), (cx + 6, cy), (cx - 22, cy)], hexc("#ff5b5b"), light=.2, dark=-.2); L.poly([(cx + 34, cy - 70), (cx + 10, cy - 70), (cx - 6, cy), (cx + 22, cy)], hexc("#5b8cff"), light=.2, dark=-.2)
        L.ellipse((cx - 50, cy - 20, cx + 50, cy + 80), GOLD_D, light=.1, dark=-.1); L.ellipse((cx - 40, cy - 10, cx + 40, cy + 70), GOLD, light=.4, dark=-.1); L.poly(star_points(cx, cy + 30, 28, 11), hexc("#fff0a0"))
    elif key == "titles":
        L.rrect((cx - 70, cy - 50, cx + 70, cy + 54), 8, hexc("#f4e6c0"), light=.25, dark=-.15)
        L.rrect((cx - 80, cy - 58, cx + 80, cy - 40), 9, hexc("#c9a35a"), light=.3, dark=-.2); L.rrect((cx - 80, cy + 44, cx + 80, cy + 62), 9, hexc("#c9a35a"), light=.3, dark=-.2)
        for yy, w in ((cy - 22, 100), (cy, 80), (cy + 22, 100)): L.rrect((cx - w / 2, yy - 4, cx + w / 2, yy + 4), 3, hexc("#a8884a"), light=0, dark=0)
    else:
        chest(L, cx, cy + 22, 130); gem(L, cx - 58, cy - 40, 30, PINK); gem(L, cx + 60, cy - 36, 30, CYAN); coin(L, cx + 10, cy - 58, 14)
    for x, y, r in [(36, 54, 8), (268, 70, 10), (254, 160, 7)]: sparkle(L, x, y, r, hexc("#fff6d8"))
    base.alpha_composite(L.final())
    if key == "name_styles": Ov(base).text((cx + 12, cy), "Aa", font=font(FONT_BOLD, 34), fill=hexc("#fff3d1"), anchor="mm")
    size = 40 if len(label) <= 8 else 33
    t = title_text(290, 70, label, size, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ffb43a"), stroke=7); base.alpha_composite(t, (5, 172))
    return card_frame(base, radius=30)

if __name__ == "__main__":
    if sys.argv[1:] and sys.argv[1] in TILES:
        tile(sys.argv[1]).save(os.path.join(ROOT, "prof_%s.png" % sys.argv[1])); sys.exit()
    banner().save(os.path.join(ROOT, "profile_banner.png")); print("banner")
    for k in TILES: tile(k).save(os.path.join(ROOT, "prof_%s.png" % k))
    print("tiles")
