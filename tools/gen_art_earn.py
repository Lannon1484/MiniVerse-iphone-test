#!/usr/bin/env python3
"""Draws the Earn / rewards artwork (Fantasy Arcade style), all in code:
  assets/lobby/earn_banner.png            960 x 260   'REWARDS' header
  assets/lobby/earn_<key>.png             300 x 250   hub tiles: login, missions, weekly, achievements, mastery, events
  assets/ui/earn_check.png / earn_lock.png / earn_xp.png   48 x 48 small icons
Run from the project folder:  python3 tools/gen_art_earn.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *
from gen_art_shop import chest, coin, glow
from gen_art_profile import crown

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def trophy(L, cx, cy, s):
    L.shape(lambda d, k: d.arc([(cx - s * .62) * k, (cy - s * .45) * k, (cx - s * .2) * k, (cy + s * .05) * k], 90, 270, fill=255, width=int(s * .09 * k)), GOLD_D, light=.1, dark=0)
    L.shape(lambda d, k: d.arc([(cx + s * .2) * k, (cy - s * .45) * k, (cx + s * .62) * k, (cy + s * .05) * k], 270, 90, fill=255, width=int(s * .09 * k)), GOLD_D, light=.1, dark=0)
    L.poly([(cx - s * .42, cy - s * .55), (cx + s * .42, cy - s * .55), (cx + s * .32, cy + s * .1), (cx + s * .12, cy + s * .3), (cx - s * .12, cy + s * .3), (cx - s * .32, cy + s * .1)], GOLD, light=.4, dark=-.15)
    L.rrect((cx - s * .08, cy + s * .28, cx + s * .08, cy + s * .5), 3, GOLD_D, light=.2, dark=-.1)
    L.rrect((cx - s * .3, cy + s * .48, cx + s * .3, cy + s * .62), 5, GOLD_D, light=.3, dark=-.2)
    L.poly(star_points(cx, cy - s * .2, s * .17, s * .07), hexc("#fff0a0"))

def banner():
    W, H = 960, 260
    img = sky(W, H, hexc("#8a3a9a"), hexc("#1a0d44"), stars=60, seed=31, glow=(480, 130, 340, hexc("#ffcf4d", 100)))
    L = Layer(W, H, 3)
    L.poly([(0, 232), (170, 196), (340, 228), (520, 190), (700, 226), (860, 196), (960, 220), (960, 260), (0, 260)], hexc("#2a1565"), light=.1, dark=-.2)
    chest(L, 120, 192, 110); trophy(L, 850, 160, 120)
    for cx, cy in [(60, 226), (190, 228), (770, 230), (930, 230)]: coin(L, cx, cy, 15)
    for cx, cy, c in [(236, 170, PINK), (270, 208, CYAN), (690, 172, GREEN), (722, 210, PURPLE)]: gem(L, cx, cy, 42, c)
    img.alpha_composite(L.final())
    t = title_text(600, 120, "REWARDS", 82, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=9); img.alpha_composite(t, (180, 38))
    Ov(img).text((480, 172), "MAGICAL REWARDS AWAIT", font=font(FONT_BOLD, 22), fill=hexc("#ffe9b0"), anchor="mm")
    S = Layer(W, H, 2)
    for x, y, r in [(330, 36, 11), (640, 44, 11), (56, 60, 8), (905, 56, 8), (480, 230, 8)]: sparkle(S, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(S.final(outline=False))
    return card_frame(img, radius=26)

TILES = {"login": ("DAILY LOGIN", "#d98a1f", "#6a2a60", 33), "missions": ("MISSIONS", "#2f8f5f", "#1a2a6a", 40),
         "weekly": ("WEEKLY", "#3f6ad8", "#241470", 40), "achievements": ("ACHIEVEMENTS", "#d9a21f", "#6a2a60", 30),
         "mastery": ("MASTERY", "#8a3fd8", "#2a1470", 40), "events": ("EVENTS", "#d94f9a", "#4a1670", 40)}

def tile(key):
    label, top, bot, size = TILES[key]; W, H = 300, 250
    base = vgrad(W, H, hexc(top), hexc(bot)).convert("RGBA"); glow(base, 150, 95, 120, 85, hexc("#ffffff", 70))
    rnd = random.Random(len(label) * 11); o = Ov(base)
    for _ in range(18): x, y, r = rnd.uniform(0, W), rnd.uniform(0, H * .65), rnd.choice([1, 1.5, 2]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(110, 220)))
    L = Layer(W, H, 4); cx, cy = 150, 92
    if key == "login":
        L.rrect((cx - 66, cy - 54, cx + 66, cy + 58), 12, hexc("#f4efff"), light=.2, dark=-.15)
        L.rrect((cx - 66, cy - 54, cx + 66, cy - 22), 12, hexc("#ff5b5b"), light=.25, dark=-.2)
        for dx in (-34, 34): L.rrect((cx + dx - 6, cy - 66, cx + dx + 6, cy - 36), 5, hexc("#8a7bd8"), light=.3, dark=-.2)
        coin(L, cx, cy + 18, 26)
    elif key == "missions":
        L.rrect((cx - 56, cy - 56, cx + 56, cy + 62), 12, hexc("#f4e6c0"), light=.25, dark=-.15); L.rrect((cx - 28, cy - 68, cx + 28, cy - 44), 8, hexc("#8a7bd8"), light=.3, dark=-.2)
        for i, yy in enumerate((cy - 22, cy + 8, cy + 38)):
            L.ellipse((cx - 42, yy - 10, cx - 22, yy + 10), GREEN); L.rrect((cx - 12, yy - 5, cx + 42, yy + 5), 3, hexc("#a8884a"), light=0, dark=0)
    elif key == "weekly":
        L.rrect((cx - 76, cy - 40, cx + 76, cy + 44), 14, hexc("#f4efff"), light=.2, dark=-.15)
        for i in range(7):
            x = cx - 60 + i * 20; L.ellipse((x - 8, cy - 4, x + 8, cy + 12), GOLD if i < 4 else hexc("#c9c4dd"))
        L.poly(star_points(cx, cy - 62, 22, 9), GOLD, light=.35)
    elif key == "achievements":
        trophy(L, cx, cy + 4, 120)
    elif key == "mastery":
        crown(L, cx, cy - 18, 96)
        for dx in (-50, 0, 50): L.poly(star_points(cx + dx, cy + 46, 22, 9), GOLD, light=.3)
    else:
        for k in range(10):
            a = math.radians(k * 36); r1, r2 = 24, 62 + (k % 2) * 14
            L.line([(cx + r1 * math.cos(a), cy + r1 * math.sin(a)), (cx + r2 * math.cos(a), cy + r2 * math.sin(a))], 7, [PINK, CYAN, GOLD, GREEN, PURPLE][k % 5], light=.2, dark=-.1)
        L.poly(star_points(cx, cy, 30, 13), GOLD_L)
    for x, y, r in [(36, 54, 8), (268, 70, 10), (254, 160, 7)]: sparkle(L, x, y, r, hexc("#fff6d8"))
    base.alpha_composite(L.final())
    t = title_text(290, 70, label, size, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ffb43a"), stroke=7); base.alpha_composite(t, (5, 172))
    return card_frame(base, radius=30)

def icon_check():
    L = Layer(48, 48, 6); L.ellipse((4, 4, 44, 44), GREEN, light=.3, dark=-.15)
    L.line([(14, 25), (21, 32), (34, 17)], 6, WHITE, light=0, dark=0); return L.final()

def icon_lock():
    L = Layer(48, 48, 6)
    L.shape(lambda d, k: (d.ellipse([12 * k, 4 * k, 36 * k, 28 * k], fill=255), d.ellipse([17 * k, 9 * k, 31 * k, 23 * k], fill=0)), hexc("#c9c4dd"), light=.3, dark=-.2)
    L.rrect((9, 21, 39, 44), 6, hexc("#8d7bd8"), light=.3, dark=-.25); L.ellipse((21, 28, 27, 34), PLUM_D, light=0, dark=0); return L.final()

def icon_xp():
    L = Layer(48, 48, 6); L.ellipse((3, 3, 45, 45), hexc("#7a4cff"), light=.3, dark=-.2); L.poly(star_points(24, 21, 15, 6), hexc("#fff0a0"))
    im = L.final(); Ov(im).text((24, 38), "XP", font=font(FONT_BOLD, 11), fill=WHITE, anchor="mm"); return im

if __name__ == "__main__":
    banner().save(os.path.join(ROOT, "lobby", "earn_banner.png")); print("banner")
    for k in TILES: tile(k).save(os.path.join(ROOT, "lobby", "earn_%s.png" % k))
    print("tiles")
    icon_check().save(os.path.join(ROOT, "ui", "earn_check.png")); icon_lock().save(os.path.join(ROOT, "ui", "earn_lock.png")); icon_xp().save(os.path.join(ROOT, "ui", "earn_xp.png")); print("icons")
