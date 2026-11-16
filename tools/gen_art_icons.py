#!/usr/bin/env python3
"""Draws the menu / tab-bar icons into assets/ui/ (same file names as before, so no code change is needed).
Run from the project folder:  python3 tools/gen_art_icons.py
Style: chunky cream + gold shapes with a dark-plum outline, readable at 30 px on any button colour."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui")
N = 64   # drawn on a 64-unit grid

def L(n=N, ss=8): return Layer(n, n, ss)

def home():
    l = L()
    l.rrect((14, 29, 50, 54), 3, CREAM)
    l.rrect((27, 38, 39, 54), 2.5, BLUE)
    l.rrect((18, 33, 25, 40), 1.5, CYAN)
    l.rrect((41, 12, 47, 27), 1.5, PINK)
    l.poly([(6, 31), (32, 8), (58, 31), (52, 33), (32, 15), (12, 33)], GOLD)
    sparkle(l, 32, 24, 3.2)
    return l.final(outline=True, px=1.7)

def gamepad():
    l = L()
    m = l.rrect((6, 20, 58, 46), 12, PURPLE)
    l.ellipse((5, 24, 21, 52), PURPLE); l.ellipse((43, 24, 59, 52), PURPLE)
    l.rrect((18, 28, 24, 41), 1.5, CREAM); l.rrect((14, 32, 28, 37), 1.5, CREAM)
    l.ellipse((38, 26, 46, 34), PINK); l.ellipse((46, 33, 54, 41), CYAN)
    l.sheen(m, 60)
    return l.final(px=1.7)

def trophy():
    l = L()
    l.line([(17, 15), (9, 15), (9, 25), (21, 33)], 4.2, GOLD_D); l.line([(47, 15), (55, 15), (55, 25), (43, 33)], 4.2, GOLD_D)
    m = l.poly([(16, 8), (48, 8), (46, 28), (38, 38), (26, 38), (18, 28)], GOLD)
    l.rrect((28, 36, 36, 46), 2, GOLD_D)
    l.rrect((19, 46, 45, 55), 3, PURPLE)
    l.poly(star_points(32, 22, 8, 3.6), CREAM, light=0.1, dark=-0.1)
    l.sheen(m, 80)
    return l.final(px=1.7)

def shop():
    l = L()
    m = l.shape(lambda d, s: d.ellipse([10 * s, 24 * s, 54 * s, 58 * s], fill=255), CREAM)
    l.poly([(23, 12), (41, 12), (37, 27), (27, 27)], CREAM)
    l.rrect((22, 22, 42, 29), 3.2, PINK)
    l.ellipse((22, 31, 42, 51), GOLD); l.ellipse((26, 35, 38, 47), GOLD_L, light=0.1, dark=-0.1)
    l.poly(star_points(32, 41, 4.4, 1.9), GOLD_D, light=0, dark=0)
    l.sheen(m, 70)
    return l.final(px=1.7)

def profile():
    l = L()
    l.shape(lambda d, s: d.pieslice([10 * s, 36 * s, 54 * s, 80 * s], 180, 360, fill=255), BLUE)
    m = l.ellipse((19, 16, 45, 42), CREAM)
    l.poly([(20, 17), (24, 6), (29, 13), (32, 4), (35, 13), (40, 6), (44, 17)], GOLD)
    l.ellipse((26, 26, 29.6, 29.6), PLUM, light=0, dark=0); l.ellipse((35, 26, 38.6, 29.6), PLUM, light=0, dark=0)
    l.shape(lambda d, s: d.arc([27 * s, 29 * s, 37 * s, 37 * s], 20, 160, fill=255, width=int(1.6 * s)), PLUM, light=0, dark=0)
    l.sheen(m, 60)
    return l.final(px=1.7)

def gear():
    l = L()
    import math
    def f(d, s):
        cx = cy = 32 * s
        for i in range(8):
            a = math.radians(i * 45); x, y = cx + 22 * s * math.cos(a), cy + 22 * s * math.sin(a)
            d.rounded_rectangle([x - 5.5 * s, y - 5.5 * s, x + 5.5 * s, y + 5.5 * s], 2 * s, fill=255)
        d.ellipse([cx - 19 * s, cy - 19 * s, cx + 19 * s, cy + 19 * s], fill=255)
    m = l.shape(f, CREAM)
    l.ellipse((22, 22, 42, 42), BLUE); l.ellipse((27, 27, 37, 37), PLUM_M, light=0, dark=0)
    l.sheen(m, 70)
    return l.final(px=1.7)

def daily():
    l = L()
    m = l.rrect((9, 12, 55, 56), 6, CREAM)
    l.rrect((9, 12, 55, 27), 6, PINK); l.rrect((9, 22, 55, 27), 0.1, PINK)
    l.rrect((18, 6, 24, 18), 2.5, GOLD); l.rrect((40, 6, 46, 18), 2.5, GOLD)
    l.poly(star_points(32, 41, 11, 4.6), GOLD)
    l.sheen(m, 60)
    return l.final(px=1.7)

def events():
    l = L()
    l.rrect((12, 6, 17, 58), 2.5, GOLD_D)
    m = l.poly([(17, 9), (54, 9), (46, 22), (54, 35), (17, 35)], PINK)
    l.poly(star_points(34, 22, 8.4, 3.5), CREAM, light=0.1, dark=-0.05)
    l.ellipse((9, 3, 21, 14), GOLD)
    l.sheen(m, 60)
    return l.final(px=1.7)

def missions():
    l = L()
    m = l.rrect((14, 8, 50, 56), 5, CREAM)
    l.rrect((9, 6, 55, 15), 4.5, GOLD); l.rrect((9, 49, 55, 58), 4.5, GOLD)
    for i, y in enumerate((23, 33, 43)):
        l.line([(19, y), (22, y + 3.5), (28, y - 3)], 2.6, GREEN, light=0.1, dark=-0.1)
        l.rrect((32, y - 1.6, 45, y + 1.6), 1.4, PLUM_M, light=0, dark=0)
    l.sheen(m, 50)
    return l.final(px=1.7)

def play():
    l = L()
    m = l.poly([(17, 7), (17, 57), (55, 32)], CREAM)
    l.poly([(23, 20), (23, 44), (43, 32)], GOLD)
    l.sheen(m, 70)
    return l.final(px=1.8)

def back():
    l = L()
    m = l.poly([(8, 32), (28, 10), (28, 23), (56, 23), (56, 41), (28, 41), (28, 54)], CREAM)
    l.sheen(m, 70)
    return l.final(px=1.7)

def nxt():
    l = Layer(96, 96, 6)
    m = l.poly([(88, 48), (56, 14), (56, 33), (10, 33), (10, 63), (56, 63), (56, 82)], GOLD)
    l.sheen(m, 80)
    return l.final(px=2.4)

def achievement():
    l = Layer(96, 96, 6)
    l.poly([(28, 52), (20, 90), (34, 82), (42, 92), (46, 56)], RED); l.poly([(68, 52), (76, 90), (62, 82), (54, 92), (50, 56)], BLUE)
    m = l.ellipse((14, 6, 82, 74), GOLD)
    l.ellipse((22, 14, 74, 66), GOLD_L, light=0.05, dark=-0.12)
    l.poly(star_points(48, 41, 20, 8.5), PINK, light=0.15, dark=-0.1)
    l.sheen(m, 80)
    return l.final(px=2.4)

ICONS = {"home": home, "library": gamepad, "achievements": trophy, "shop": shop, "profile": profile, "settings": gear,
         "daily": daily, "events": events, "missions": missions, "play": play, "back": back}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in ICONS.items():
        fn().save(os.path.join(OUT, "menu_%s.png" % name))
    nxt().save(os.path.join(OUT, "next_level.png"))
    achievement().save(os.path.join(OUT, "achievement_badge.png"))
    print("wrote", len(ICONS) + 2, "icons to", os.path.normpath(OUT))

# ---- Gem Blocks cell textures (assets/ui/gem_0..4.png, same colour order as COLORS in scripts/gem_blocks.gd) ----
def gem_textures():
    cols = [hexc("#ff55cc"), hexc("#43e9ff"), hexc("#ffd15a"), hexc("#a25be4"), hexc("#42d77d")]
    for i, c in enumerate(cols):
        l = Layer(96, 96, 4); gem(l, 48, 48, 88, c)
        l.final(outline=False).save(os.path.join(OUT, "gem_%d.png" % i))
if __name__ == "__main__":
    gem_textures(); print("wrote 5 gem textures")
