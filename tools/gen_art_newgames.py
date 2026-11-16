#!/usr/bin/env python3
"""Phase 49 (and later batches): wide card, tile and gameplay backdrop for the games built on the shared framework.
Writes assets/lobby/wide_card_<id>.png (960x186), tile_<id>.png (420x186), gameplay_backdrop_<id>.png (560x850).
Run from the project folder:  python3 tools/gen_art_newgames.py [id ...]
To add a game: add an entry to CARDS (title, genre, colours, art function) and a function to BACKDROPS."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art_cards as gc
import gen_art_backdrops as gb
from art_kit import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")
sub, orb, merge_sub = gc.sub, gc.orb, gc.merge_sub

def done(L, img): img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))

# ----------------------------------------------------------------- card art (drawn in the right-hand 420 px)
def art_pulse(img):
    d = Ov(img)
    for cx, cy, r, ring, col in [(650, 110, 34, 74, "#ffd24a"), (770, 76, 28, 48, "#ffffff"), (850, 128, 40, 58, "#8df5ff")]:
        d.ellipse([cx - ring, cy - ring, cx + ring, cy + ring], outline=hexc(col, 235), width=5)
        d.ellipse([cx - ring - 10, cy - ring - 10, cx + ring + 10, cy + ring + 10], outline=hexc(col, 70), width=3)
    L = sub()
    orb(L, 650, 110, 34, PINK); orb(L, 770, 76, 28, CYAN); orb(L, 850, 128, 40, hexc("#ffd166"))
    sparkle(L, 600, 30, 12); sparkle(L, 905, 52, 11); sparkle(L, 720, 160, 9)
    done(L, img)

def art_clock(img):
    cx, cy, R = 745, 93, 68
    d = Ov(img)
    d.ellipse([cx - R - 8, cy - R - 8, cx + R + 8, cy + R + 8], fill=hexc("#c9962e"))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=hexc("#1a1245"))
    d.arc([cx - R * .8, cy - R * .8, cx + R * .8, cy + R * .8], -140, -60, fill=hexc("#35d6ff"), width=16)
    d.arc([cx - R * .8, cy - R * .8, cx + R * .8, cy + R * .8], -112, -88, fill=hexc("#ffd24a"), width=16)
    for i in range(12):
        a = math.radians(i * 30); r0, r1 = R * (.9 if i % 3 else .84), R * .97
        d.line([cx + r0 * math.cos(a), cy + r0 * math.sin(a), cx + r1 * math.cos(a), cy + r1 * math.sin(a)], fill=(255, 255, 255, 160), width=3)
    L = sub()
    L.line([(cx, cy), (cx + 46, cy + 30)], 8, WHITE, light=0, dark=0)
    orb(L, cx + 46, cy + 30, 11, PINK); orb(L, cx, cy, 13, GOLD)
    sparkle(L, 600, 36, 12); sparkle(L, 905, 150, 11)
    done(L, img)

def art_lights(img):
    L = sub()
    for k, (cx, lit) in enumerate([(630, True), (745, False), (860, True)]):
        top = 18 + (k % 2) * 16
        L.line([(cx, 0), (cx, top + 20)], 4, hexc("#8a6cff"), light=0, dark=0)
        L.rrect((cx - 22, top + 14, cx + 22, top + 30), 6, GOLD_D)
        body = hexc("#ffcf4d") if lit else hexc("#4a3a8a")
        m = L.ellipse((cx - 38, top + 24, cx + 38, top + 118), body, light=0.3, dark=-0.25)
        if lit: L.ellipse((cx - 20, top + 48, cx + 20, top + 96), hexc("#fff6c0"), light=0, dark=0)
        L.sheen(m, 70)
        L.rrect((cx - 20, top + 112, cx + 20, top + 126), 6, GOLD_D)
    sparkle(L, 575, 120, 11); sparkle(L, 915, 60, 12)
    img.alpha_composite(Image.new("RGBA", img.size, (0, 0, 0, 0)))
    for cx, lit in [(630, True), (860, True)]:
        gc.glow(img, cx, 70, 70, hexc("#ffb43a", 70))
    done(L, img)

def art_pipes(img):
    L = sub()
    pat = [[(0, 1, 1, 0), (1, 0, 1, 0), (1, 1, 0, 0)], [(0, 0, 1, 1), (1, 1, 1, 1), (0, 1, 0, 1)]]  # (N,E,S,W) per tile
    for ry, row in enumerate(pat):
        for rx, (n, e, s, w) in enumerate(row):
            cx, cy, h = 622 + rx * 96, 50 + ry * 88, 38
            L.rrect((cx - h, cy - h, cx + h, cy + h), 14, hexc("#2c2166"), light=0.1, dark=-0.2)
            for on, dx, dy in [(n, 0, -1), (e, 1, 0), (s, 0, 1), (w, -1, 0)]:
                if on: L.line([(cx, cy), (cx + dx * h, cy + dy * h)], 18, hexc("#5fd8ff"), light=0.25, dark=-0.15)
            L.ellipse((cx - 11, cy - 11, cx + 11, cy + 11), hexc("#5fd8ff"), light=0.3, dark=-0.15)
    orb(L, 622, 50, 12, GOLD)
    sparkle(L, 580, 160, 11); sparkle(L, 925, 28, 12)
    done(L, img)

# ---------------------------------------------------------------- Phase 50 (batch B) card art
def art_slicer(img):
    d = Ov(img)
    d.line([560, 150, 700, 90, 860, 30], fill=(255, 255, 255, 220), width=7)
    d.line([560, 150, 700, 90, 860, 30], fill=(160, 235, 255, 90), width=15)
    L = sub()
    for cx, cy, col, r in [(640, 60, "#c49bff", 40), (760, 130, "#ff79b2", 36), (870, 80, "#ffd24a", 34)]:
        L.poly([(cx, cy - r), (cx + r * .7, cy), (cx, cy + r), (cx - r * .7, cy)], hexc(col), light=0.3, dark=-0.2)
        L.poly([(cx, cy - r * .7), (cx + r * .2, cy), (cx, cy + r * .5), (cx - r * .2, cy)], hexc("#ffffff", 150), light=0, dark=0)
    sparkle(L, 600, 160, 11); sparkle(L, 905, 150, 10)
    done(L, img)

def art_echo(img):
    L = sub()
    cols = ["#ff79b2", "#6ee7ff", "#ffd166", "#9bf08a"]
    for k in range(4):
        x, y = 640 + (k % 2) * 112, 22 + (k // 2) * 82
        lit = k in (1, 2)
        L.rrect((x, y, x + 100, y + 72), 16, hexc(cols[k]) if lit else shade(hexc(cols[k]), 0.45), light=0.25 if lit else 0.05, dark=-0.2)
    sparkle(L, 610, 30, 12); sparkle(L, 905, 160, 11)
    done(L, img)

def art_flood(img):
    L = sub()
    pal = ["#ff6b8a", "#4fb8ff", "#ffd166", "#7ee08a"]
    pat = [[0, 0, 1, 2, 3], [0, 1, 1, 2, 2], [3, 1, 0, 0, 2], [3, 3, 2, 0, 1]]
    for ry, row in enumerate(pat):
        for rx, c in enumerate(row):
            x, y = 600 + rx * 62, 24 + ry * 34
            L.rrect((x, y, x + 58, y + 30), 8, hexc(pal[c]), light=0.2, dark=-0.15)
    orb(L, 614, 38, 9, WHITE)
    sparkle(L, 925, 30, 12); sparkle(L, 585, 170, 9)
    done(L, img)

def art_glide(img):
    L = sub()
    for k in range(3):
        for j in range(2):
            x, y = 600 + k * 100, 22 + j * 72
            L.rrect((x, y, x + 94, y + 66), 12, hexc("#cdeeff" if (k + j) % 2 == 0 else "#a8dcf5"), light=0.2, dark=-0.1)
    L.ellipse((715, 96, 775, 150), hexc("#3b4a63"), light=0.3, dark=-0.2)
    L.ellipse((616, 28, 678, 84), hexc("#1c2438"), light=0.3, dark=-0.2)
    L.ellipse((632, 46, 662, 80), hexc("#f4f7ff"), light=0.1, dark=-0.1)
    L.poly([(900, 60), (860, 80), (900, 100)], hexc("#ff9a3d"), light=0.3, dark=-0.2)
    orb(L, 898, 80, 12, hexc("#ff9a3d"))
    sparkle(L, 575, 150, 11); sparkle(L, 930, 150, 10)
    done(L, img)

# ---------------------------------------------------------------- Phase 51 (batch C) card art
def art_mender(img):
    d = Ov(img)
    for x0, y0 in [(640, 20), (790, 10), (880, 60)]:
        d.line([x0 + 40, y0 - 10, x0 + 8, y0 + 60], fill=(255, 190, 90, 110), width=14)
    L = sub()
    for cx, cy, r in [(660, 80, 36), (790, 60, 30), (865, 120, 38)]:
        orb(L, cx, cy, r, hexc("#b07a52"))
        orb(L, cx - r * .3, cy - r * .2, r * .25, hexc("#7a4f3a")); orb(L, cx + r * .3, cy + r * .3, r * .18, hexc("#7a4f3a"))
    L.rrect((600, 152, 940, 168), 6, hexc("#3a2a66"))
    sparkle(L, 905, 30, 12); sparkle(L, 600, 110, 10)
    done(L, img)

def art_lift(img):
    L = sub()
    for cx, top in [(650, 20), (810, 40)]:
        L.rrect((cx - 30, -10, cx + 30, top + 20), 10, hexc("#dfe6ff"), light=0.2, dark=-0.1)
        L.rrect((cx - 30, top + 100, cx + 30, 190), 10, hexc("#dfe6ff"), light=0.2, dark=-0.1)
    orb(L, 730, 95, 24, hexc("#ffcf4d")); orb(L, 730, 95, 12, hexc("#fff6c0"))
    sparkle(L, 905, 40, 12); sparkle(L, 590, 150, 10)
    img.alpha_composite(Image.new("RGBA", img.size, (0, 0, 0, 0)))
    gc.glow(img, 730, 95, 60, hexc("#ffb43a", 80))
    done(L, img)

def art_sorter(img):
    L = sub()
    L.rrect((690, 0, 790, 140), 8, hexc("#2c2166"))
    for cy, col in [(30, "#ff6b8a"), (80, "#4fb8ff")]:
        orb(L, 740, cy, 18, hexc(col))
    for bx, col in [(630, "#ff6b8a"), (760, "#4fb8ff"), (880, "#7ee08a")]:
        L.rrect((bx - 4, 142, bx + 62, 172), 8, hexc(col), light=0.2, dark=-0.15)
    sparkle(L, 600, 40, 11); sparkle(L, 915, 60, 12)
    done(L, img)

def art_flash(img):
    L = sub()
    for cx, cy in [(640, 50), (720, 110), (800, 45), (870, 100), (760, 150), (690, 40)]:
        orb(L, cx, cy, 18, hexc("#ffd166"))
    sparkle(L, 600, 140, 12); sparkle(L, 910, 40, 12); sparkle(L, 830, 160, 9)
    done(L, img)

# ---------------------------------------------------------------- Phase 52 (batch D) card art
def art_swap(img):
    L = sub()
    cols = ["#ff6b8a", "#4fb8ff", "#ffd166"]
    pat = [[0, 1, 0], [2, 0, 1], [1, 2, 2]]
    for ry, row in enumerate(pat):
        for rx, c in enumerate(row):
            cx, cy, r = 640 + rx * 82, 34 + ry * 56, 24
            L.poly([(cx, cy - r), (cx + r * .8, cy), (cx, cy + r), (cx - r * .8, cy)], hexc(cols[c]), light=0.3, dark=-0.2)
    sparkle(L, 910, 40, 12); sparkle(L, 600, 150, 10)
    done(L, img)

def art_mirror(img):
    d = Ov(img)
    d.line([590, 100, 700, 100, 700, 40, 830, 40, 830, 130], fill=(255, 242, 168, 230), width=7)
    d.line([590, 100, 700, 100, 700, 40, 830, 40, 830, 130], fill=(255, 230, 100, 70), width=16)
    L = sub()
    for cx, cy, sl in [(700, 100, 0), (700, 40, 1), (830, 40, 0)]:
        a, b = ((cx - 24, cy + 24), (cx + 24, cy - 24)) if sl == 0 else ((cx - 24, cy - 24), (cx + 24, cy + 24))
        L.line([a, b], 10, hexc("#9fe8ff"), light=0.3, dark=-0.1)
    orb(L, 830, 135, 18, GOLD)
    orb(L, 590, 100, 12, hexc("#ff9a3d"))
    sparkle(L, 915, 40, 12); sparkle(L, 640, 160, 10)
    done(L, img)

def art_runes(img):
    L = sub()
    cols = ["#ff6b8a", "#4fb8ff", "#ffd166", "#7ee08a"]
    pat = [[0, 1, 2, 3], [2, 3, 0, 1], [1, 0, 3, 2]]
    for ry, row in enumerate(pat):
        for rx, c in enumerate(row):
            x, y = 610 + rx * 82, 20 + ry * 50
            L.rrect((x, y, x + 74, y + 44), 10, hexc(cols[c]), light=0.2, dark=-0.15)
    sparkle(L, 940, 150, 11); sparkle(L, 590, 160, 9)
    done(L, img)

def art_trail(img):
    d = Ov(img)
    pts = [(620, 40), (720, 40), (720, 100), (640, 100), (640, 150), (800, 150), (800, 60), (900, 60)]
    d.line(pts, fill=(110, 231, 255, 235), width=14, joint="curve")
    L = sub()
    for (x, y), c in zip([pts[0], pts[3], pts[-1]], ["#ffd166", "#ffd166", "#ffd166"]):
        orb(L, x, y, 17, hexc(c))
    sparkle(L, 905, 150, 12); sparkle(L, 590, 90, 10)
    done(L, img)

# ---------------------------------------------------------------- Phase 53 (batch E) card art
def art_blocks(img):
    L = sub()
    pieces = [([(0, 0), (1, 0), (2, 0), (2, 1)], "#ff6b8a", 610, 50), ([(0, 0), (0, 1), (1, 1), (1, 2)], "#4fb8ff", 722, 36),
              ([(0, 0), (1, 0), (0, 1), (1, 1)], "#ffd166", 812, 20), ([(0, 0), (1, 0), (2, 0), (1, 1)], "#7ee08a", 802, 92)]
    for cells, col, ox, oy in pieces:
        for cx, cy in cells:
            x, y = ox + cx * 30, oy + cy * 30
            L.rrect((x, y, x + 28, y + 28), 6, hexc(col), light=0.28, dark=-0.18)
    sparkle(L, 585, 150, 11); sparkle(L, 930, 40, 12)
    done(L, img)

def art_orbit(img):
    d = Ov(img)
    cx, cy = 760, 93
    for r in (46, 70, 90):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(255, 255, 255, 70), width=3)
    d.line([cx + 46, cy, 940, cy - 40], fill=(125, 249, 255, 230), width=6)
    L = sub()
    orb(L, cx, cy, 24, hexc("#9b80ff"))
    orb(L, cx + 70, cy, 13, PINK); orb(L, cx - 49, cy - 50, 13, hexc("#ffd166")); orb(L, cx - 30, cy + 64, 12, PINK)
    L.poly([(cx + 60, cy - 36), (cx + 42, cy - 28), (cx + 50, cy - 46)], WHITE, light=0.1, dark=-0.1)
    sparkle(L, 600, 36, 12); sparkle(L, 925, 150, 11)
    done(L, img)

def art_cove(img):
    d = Ov(img)
    for wy in (150, 164):
        for x0 in range(600, 940, 60): d.line([x0, wy, x0 + 36, wy], fill=(160, 220, 255, 90), width=3)
    prev = None
    for i in range(0, 16):
        t = i / 15.0
        x = 640 + t * 240; y = 150 - 4 * 90 * t * (1 - t) * 1.0
        if prev: d.line([prev, (x, y)], fill=(255, 255, 255, 190), width=5)
        prev = (x, y)
    L = sub()
    L.ellipse((596, 116, 644, 164), hexc("#4a3c70"), light=0.25, dark=-0.2)
    L.line([(620, 140), (664, 106)], 16, hexc("#1a1330"), light=0.2, dark=-0.1)
    L.poly([(800, 138), (900, 138), (886, 164), (814, 164)], hexc("#8a5a35"), light=0.25, dark=-0.2)
    L.line([(850, 138), (850, 88)], 5, hexc("#e8dcc0"), light=0, dark=0)
    L.poly([(850, 88), (884, 112), (850, 126)], WHITE, light=0.1, dark=-0.1)
    orb(L, 830, 98, 9, hexc("#2b2b2b"))
    sparkle(L, 940, 40, 12); sparkle(L, 585, 60, 10)
    done(L, img)

def art_golf(img):
    L = sub()
    L.rrect((592, 24, 928, 160), 26, hexc("#3f9e57"), light=0.18, dark=-0.18)
    L.rrect((690, 60, 730, 138), 8, hexc("#8a5a35"), light=0.2, dark=-0.2)
    L.ellipse((600, 110, 680, 160), hexc("#e6cf8a"), light=0.2, dark=-0.1)
    L.ellipse((852, 56, 892, 86), hexc("#12091f"), light=0, dark=0)
    L.line([(872, 70), (872, 26)], 4, hexc("#f5f0e6"), light=0, dark=0)
    L.poly([(872, 26), (906, 38), (872, 50)], hexc("#ff5a6e"), light=0.2, dark=-0.1)
    orb(L, 636, 66, 14, WHITE)
    sparkle(L, 940, 150, 11); sparkle(L, 596, 28, 10)
    done(L, img)

def art_bricks(img):
    d = Ov(img)
    for i in range(7):
        d.ellipse([748 + i * 5 - 2, 118 + i * 4 - 2, 748 + i * 5 + 2, 118 + i * 4 + 2], fill=(255, 255, 255, 150))
    L = sub()
    cols = ["#ff6b8a", "#ffb54d", "#ffe066"]
    for r in range(3):
        for i in range(5):
            if r == 1 and i == 2: continue
            x, y = 606 + i * 62, 30 + r * 26
            L.rrect((x, y, x + 56, y + 22), 5, hexc(cols[r]), light=0.28, dark=-0.18)
    orb(L, 780, 100, 10, WHITE)
    L.rrect((716, 146, 846, 160), 7, hexc("#6ee7ff"), light=0.3, dark=-0.2)
    sparkle(L, 930, 130, 11); sparkle(L, 590, 120, 10)
    done(L, img)

def art_sprites(img):
    d = Ov(img)
    prev = None
    for i in range(0, 19):
        t = i / 18.0
        x = 650 + t * 220; y = 118 - 4 * 70 * t * (1 - t)
        if prev and i % 2 == 0: d.line([prev, (x, y)], fill=(255, 255, 255, 190), width=5)
        prev = (x, y)
    L = sub()
    L.line([(626, 162), (626, 134)], 9, hexc("#6b4423"), light=0.2, dark=-0.15)
    L.line([(626, 138), (610, 112)], 8, hexc("#6b4423"), light=0.2, dark=-0.15)
    L.line([(626, 138), (644, 112)], 8, hexc("#6b4423"), light=0.2, dark=-0.15)
    orb(L, 627, 106, 15, hexc("#ffd166"))
    orb(L, 622, 102, 3, hexc("#2b2b2b")); orb(L, 633, 102, 3, hexc("#2b2b2b"))
    L.rrect((774, 112, 806, 164), 6, hexc("#8b8f9c"), light=0.25, dark=-0.2)
    for gx, gy in ((835, 60), (905, 98)):
        L.poly([(gx, gy - 18), (gx + 18, gy), (gx, gy + 18), (gx - 18, gy)], hexc("#ff5aa5"), light=0.25, dark=-0.15)
    sparkle(L, 940, 36, 12); sparkle(L, 592, 40, 10)
    done(L, img)

def art_rally(img):
    d = Ov(img)
    pts = [(640, 148), (720, 28), (800, 148), (880, 28), (930, 100)]
    d.line(pts, fill=(255, 255, 255, 200), width=5)
    L = sub()
    L.rrect((770, 66, 842, 84), 5, hexc("#7c5cc4"), light=0.25, dark=-0.2)
    for gx, gy in ((680, 88), (840, 148), (904, 58)):
        L.poly([(gx, gy - 16), (gx + 16, gy), (gx, gy + 16), (gx - 16, gy)], hexc("#ffd166"), light=0.25, dark=-0.15)
    orb(L, 640, 148, 15, hexc("#9b80ff"))
    orb(L, 640, 148, 8, WHITE)
    sparkle(L, 600, 40, 11); sparkle(L, 940, 150, 10)
    done(L, img)

def art_guard(img):
    d = Ov(img)
    d.line([770, 158, 770, 96], fill=(125, 249, 255, 230), width=6)
    d.line([592, 150, 936, 150], fill=(110, 231, 255, 200), width=4)
    d.ellipse([744, 70, 796, 122], outline=(255, 255, 255, 190), width=4)
    L = sub()
    for cx, cy, col in ((640, 52, "#ff6b8a"), (860, 46, "#ffb54d"), (916, 112, "#9b80ff"), (700, 118, "#ff6b8a")):
        L.poly([(cx, cy + 20), (cx - 22, cy - 14), (cx, cy - 6), (cx + 22, cy - 14)], hexc(col), light=0.25, dark=-0.2)
        orb(L, cx, cy - 2, 6, hexc("#fff4cf"))
    orb(L, 770, 96, 16, hexc("#ff6b8a"))
    orb(L, 830, 120, 14, hexc("#7ee08a"))
    L.rrect((822, 118, 838, 122), 2, hexc("#e9ffe9"), light=0, dark=0)
    L.rrect((828, 112, 832, 128), 2, hexc("#e9ffe9"), light=0, dark=0)
    sparkle(L, 600, 100, 10); sparkle(L, 936, 36, 12)
    done(L, img)

def art_maze(img):
    d = Ov(img)
    for x in range(600, 940, 56):
        d.line([x, 26, x, 166], fill=(201, 184, 255, 70), width=3)
    for y in range(26, 170, 28):
        d.line([600, y, 936, y], fill=(201, 184, 255, 50), width=3)
    for seg in ([(600, 54), (712, 54)], [(712, 54), (712, 110)], [(768, 82), (768, 166)], [(824, 26), (824, 110)], [(824, 110), (880, 110)], [(880, 54), (936, 54)]):
        d.line([seg[0], seg[1]], fill=(201, 184, 255, 230), width=7)
    d.line([(626, 150), (626, 96), (740, 96), (740, 40), (850, 40), (850, 150), (906, 150)], fill=(255, 255, 255, 140), width=4)
    L = sub()
    orb(L, 626, 150, 15, hexc("#6ee7ff")); orb(L, 621, 147, 3, hexc("#1a1040")); orb(L, 631, 147, 3, hexc("#1a1040"))
    for gx, gy in ((740, 96), (850, 40)):
        L.poly([(gx, gy - 17), (gx + 17, gy), (gx, gy + 17), (gx - 17, gy)], hexc("#ffd166"), light=0.3, dark=-0.15)
    L.line([(906, 168), (906, 122)], 5, hexc("#f4f0ff"), light=0.1, dark=-0.1)
    L.poly([(906, 122), (936, 134), (906, 146)], hexc("#7ee08a"), light=0.2, dark=-0.15)
    sparkle(L, 600, 30, 10); sparkle(L, 940, 90, 10)
    done(L, img)

def art_herd(img):
    d = Ov(img)
    for gx in range(600, 940, 56):
        for gy in range(30, 170, 28):
            if ((gx - 600) // 56 + (gy - 30) // 28) % 2 == 0: d.rectangle([gx, gy, gx + 55, gy + 27], fill=(255, 255, 255, 18))
    d.rectangle([836, 62, 928, 150], outline=(201, 140, 74, 240), width=7)
    d.line([(700, 106), (780, 106)], fill=(255, 255, 255, 150), width=4)
    L = sub()
    for cx, cy in ((690, 100), (780, 106), (870, 106)):
        orb(L, cx, cy, 24, hexc("#fff7ea"))
        orb(L, cx - 10, cy - 9, 9, hexc("#fffdf6")); orb(L, cx + 10, cy - 9, 9, hexc("#fffdf6"))
        orb(L, cx, cy + 9, 10, hexc("#3b2b2b"))
    orb(L, 626, 130, 20, hexc("#6ee7ff"))
    L.rrect((606, 106, 646, 116), 4, hexc("#c9824a"), light=0.2, dark=-0.15)
    orb(L, 620, 132, 3, hexc("#1a1040")); orb(L, 632, 132, 3, hexc("#1a1040"))
    sparkle(L, 940, 40, 12); sparkle(L, 640, 40, 10)
    done(L, img)

def art_lane(img):
    d = Ov(img)
    for i, y in enumerate((30, 78, 126)):
        d.rectangle([590, y, 940, y + 42], fill=(60, 90, 140, 90 if i % 2 == 0 else 60))
    d.rectangle([590, 30, 600, 168], fill=(110, 231, 255, 230))
    L = sub()
    for cx, cy in ((640, 51), (640, 99)):
        orb(L, cx, cy, 17, hexc("#9b80ff")); orb(L, cx, cy, 9, hexc("#e5dcff"))
        L.rrect((cx + 6, cy - 4, cx + 30, cy + 4), 3, hexc("#e5dcff"), light=0.2, dark=-0.1)
    orb(L, 700, 147, 17, hexc("#9b80ff")); orb(L, 700, 147, 9, hexc("#e5dcff"))
    for cx, cy, col in ((860, 51, "#ff6b8a"), (900, 99, "#ffb54d"), (800, 147, "#c06bff")):
        orb(L, cx, cy, 17, hexc(col)); orb(L, cx - 5, cy - 3, 3, hexc("#fff4cf")); orb(L, cx + 5, cy - 3, 3, hexc("#fff4cf"))
    sparkle(L, 760, 40, 10); sparkle(L, 936, 160, 10)
    done(L, img)

def art_bumper(img):
    d = Ov(img)
    prev = None
    for i in range(0, 15):
        t = i / 14.0
        x = 660 + t * 150 + 40 * __import__("math").sin(t * 6); y = 168 - t * 120
        if prev and i % 2 == 0: d.line([prev, (x, y)], fill=(255, 255, 255, 170), width=4)
        prev = (x, y)
    L = sub()
    for cx, cy, r, col in ((720, 70, 30, "#ff6b8a"), (850, 54, 24, "#9b80ff"), (880, 128, 28, "#ffb54d"), (780, 140, 20, "#ff6b8a")):
        orb(L, cx, cy, r, hexc(col)); orb(L, cx, cy, int(r * 0.55), hexc("#ffffff", 150))
    orb(L, 640, 150, 9, hexc("#ffffff"))
    sparkle(L, 940, 30, 12); sparkle(L, 604, 60, 10)
    done(L, img)

def art_claw(img):
    d = Ov(img)
    d.rectangle([590, 26, 940, 36], fill=(201, 184, 255, 230))
    d.line([(780, 36), (780, 100)], fill=(232, 236, 255, 230), width=4)
    d.rectangle([590, 150, 940, 170], fill=(90, 58, 122, 200))
    L = sub()
    L.line([(780, 100), (756, 128)], 8, hexc("#ffd166"), light=0.2, dark=-0.15)
    L.line([(780, 100), (804, 128)], 8, hexc("#ffd166"), light=0.2, dark=-0.15)
    orb(L, 780, 100, 11, hexc("#ffd166"))
    for cx, col in ((640, "#ff6b8a"), (700, "#ffb54d"), (780, "#7ee08a"), (870, "#9b80ff"), (920, "#ff6b8a")):
        orb(L, cx, 144, 20, hexc(col))
    sparkle(L, 600, 70, 10); sparkle(L, 936, 70, 12)
    done(L, img)

def art_pyramid(img):
    L = sub()
    k = 0
    for r in range(4):
        for c in range(r + 1):
            x0 = 760 - r * 34 + c * 68; y0 = 24 + r * 38
            L.rrect((x0, y0, x0 + 56, y0 + 40), 5, hexc("#f6f1e4"), light=0.1, dark=-0.1)
            k += 1
    orb(L, 636, 100, 13, hexc("#ffd166")); orb(L, 900, 150, 13, hexc("#ff6b8a"))
    sparkle(L, 600, 40, 10); sparkle(L, 940, 40, 12)
    done(L, img)

def art_blend(img):
    L = sub()
    for i, col in enumerate(("#ff4d5a", "#ffd84a", "#4a8dff", "#ff9a3d", "#4dd16a", "#a64dff")):
        x0 = 600 + i * 56
        L.rrect((x0, 44, x0 + 48, 92), 6, hexc(col), light=0.2, dark=-0.15)
    for i, col in enumerate(("#ff9a3d", "#4dd16a", "#a64dff")):
        x0 = 656 + i * 112
        L.rrect((x0, 112, x0 + 56, 164), 6, hexc(col), light=0.2, dark=-0.15)
    sparkle(L, 940, 30, 12); sparkle(L, 604, 150, 10)
    done(L, img)

def art_bridges(img):
    d = Ov(img)
    for a, b in (((640, 60), (780, 60)), ((780, 60), (780, 140)), ((780, 140), (900, 140)), ((900, 140), (900, 60))):
        d.line([a, b], fill=(232, 220, 192, 240), width=7)
    d.line([(640, 70), (780, 70)], fill=(232, 220, 192, 240), width=5)
    L = sub()
    for (cx, cy), col in (((640, 60), "#4dd16a"), ((780, 60), "#4dd16a"), ((780, 140), "#4a8dff"), ((900, 140), "#4dd16a"), ((900, 60), "#4a8dff")):
        orb(L, cx, cy, 22, hexc(col))
    sparkle(L, 600, 150, 10); sparkle(L, 940, 110, 10)
    done(L, img)

def art_dice(img):
    L = sub()
    L.rrect((640, 70, 730, 160), 12, hexc("#f6f1e4"), light=0.1, dark=-0.15)
    for dx, dy in ((20, 20), (45, 45), (70, 70)):
        orb(L, 640 + dx, 70 + dy, 7, hexc("#b3203a"))
    L.rrect((780, 100, 840, 160), 8, hexc("#ffd166"), light=0.2, dark=-0.15)
    L.rrect((860, 40, 920, 100), 8, hexc("#ffd166"), light=0.2, dark=-0.15)
    L.line([(930, 160), (930, 112)], 5, hexc("#f4f0ff"), light=0.1, dark=-0.1)
    L.poly([(930, 112), (960, 124), (930, 136)], hexc("#7ee08a"), light=0.2, dark=-0.15)
    sparkle(L, 760, 50, 10); sparkle(L, 604, 40, 12)
    done(L, img)

CARDS = {
    "pulse": ("Pulse Pop", "timing arcade", "#7a1f6e", "#170836", "#ff7ac8", art_pulse),
    "clock": ("Stop the Clock", "timing", "#0f5a66", "#0b1238", "#5fe0d0", art_clock),
    "lights": ("Lantern Lights", "logic puzzle", "#6a3a14", "#1a0c36", "#ffbf47", art_lights),
    "pipes": ("Pipe Flow", "logic puzzle", "#12508a", "#0a0f3a", "#4fb8ff", art_pipes),
    "slicer": ("Crystal Slicer", "swipe arcade", "#4a2a8a", "#14083a", "#c49bff", art_slicer),
    "echo": ("Echo Tiles", "memory", "#0f5a76", "#0a1038", "#6ee7ff", art_echo),
    "flood": ("Paint Flood", "logic puzzle", "#8a2a4a", "#1a0838", "#ff6b8a", art_flood),
    "glide": ("Ice Glide", "sliding puzzle", "#1f6a9a", "#0a1442", "#9be3ff", art_glide),
    "mender": ("Meteor Mender", "tap arcade", "#7a3a1a", "#140a30", "#ff9a3d", art_mender),
    "lift": ("Lantern Lift", "timing arcade", "#5a3a8a", "#10083a", "#ffd166", art_lift),
    "sorter": ("Gate Sorter", "sorting reflex", "#1f6a4a", "#08122e", "#7ee08a", art_sorter),
    "flash": ("Flash Count", "quick eye", "#6a5a14", "#140a36", "#ffe58a", art_flash),
    "swap": ("Crystal Swap", "sorting puzzle", "#8a2a5a", "#160838", "#ff79b2", art_swap),
    "mirror": ("Mirror Maze", "light puzzle", "#1f5a8a", "#08103a", "#9fe8ff", art_mirror),
    "runes": ("Rune Squares", "logic puzzle", "#4a2a8a", "#12083a", "#c49bff", art_runes),
    "trail": ("Number Trail", "path puzzle", "#0f5a6a", "#0a1038", "#6ee7ff", art_trail),
    "blocks": ("Block Fit", "packing puzzle", "#8a3a1a", "#160a34", "#ffb35a", art_blocks),
    "orbit": ("Orbit Shot", "aim arcade", "#3a2a8a", "#0c0636", "#9b80ff", art_orbit),
    "cove": ("Cannon Cove", "aim arcade", "#1f5a8a", "#08123a", "#6ee7ff", art_cove),
    "golf": ("Meadow Golf", "aim puzzle", "#1f6a3a", "#08142a", "#7ee08a", art_golf),
    "bricks": ("Bounce Bricks", "brick arcade", "#8a2a3a", "#140a30", "#ff7a8a", art_bricks),
    "sprites": ("Sling Sprites", "aim puzzle", "#8a6a14", "#14123a", "#ffd166", art_sprites),
    "rally": ("Ricochet Rally", "aim puzzle", "#4a2a8a", "#0e0836", "#b39bff", art_rally),
    "guard": ("Star Guard", "tap arcade", "#1f5a8a", "#080c30", "#6ee7ff", art_guard),
    "maze": ("Treasure Maze", "path puzzle", "#6a4a14", "#140a38", "#ffd166", art_maze),
    "herd": ("Herd Home", "push puzzle", "#2a6a2a", "#08142e", "#7ee08a", art_herd),
    "lane": ("Lane Defender", "strategy arcade", "#4a2a8a", "#0c0a38", "#9b80ff", art_lane),
    "pyramid": ("Pair Pyramid", "card puzzle", "#1f6a4a", "#08142a", "#7ee08a", art_pyramid),
    "blend": ("Color Blend", "mixing puzzle", "#8a2a6a", "#140838", "#ff9ad5", art_blend),
    "bridges": ("Number Bridges", "logic puzzle", "#1f5a8a", "#08103a", "#6ee7ff", art_bridges),
    "dice": ("Dice Quest", "dice puzzle", "#8a3a1a", "#160a34", "#ffb35a", art_dice),
    "claw": ("Claw Grab", "timing arcade", "#8a2a6a", "#160838", "#ff9ad5", art_claw),
    "bumper": ("Bumper Bounce", "pinball arcade", "#8a2a4a", "#14083a", "#ff7a8a", art_bumper),
}
gc.CARDS.update(CARDS)

# ----------------------------------------------------------------- gameplay backdrops (dark and quiet: boards must stay readable)
W, H = gb.W, gb.H
def bd_pulse():
    im = vgrad(W, H, hexc("#4a1060"), hexc("#12062e")).convert("RGBA")
    gb.glow(im, 120, 120, 200, hexc("#ff5fb7", 70)); gb.glow(im, 470, 700, 220, hexc("#4be3ff", 60))
    d = Ov(im); rnd = random.Random(61)
    for _ in range(26):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(20, 120)
        for k in range(3): d.ellipse([x - r - k * 14, y - r - k * 14, x + r + k * 14, y + r + k * 14], outline=(255, 200, 240, max(8, 46 - k * 14)), width=2)
    gb.bokeh(im, 40, [hexc("#ff9ad9"), hexc("#8df5ff"), hexc("#ffe58a")], 2, 7, 150, 62)
    gb.dim(im, 30); return im

def bd_clock():
    im = vgrad(W, H, hexc("#0b3a52"), hexc("#07102e")).convert("RGBA")
    gb.glow(im, 280, 300, 260, hexc("#35d6ff", 50))
    d = Ov(im)
    for R, a in [(250, 40), (200, 28), (150, 22)]: d.ellipse([280 - R, 330 - R, 280 + R, 330 + R], outline=(150, 235, 255, a), width=3)
    for i in range(60):
        ang = math.radians(i * 6); r0 = 238 if i % 5 else 226
        d.line([280 + r0 * math.cos(ang), 330 + r0 * math.sin(ang), 280 + 250 * math.cos(ang), 330 + 250 * math.sin(ang)], fill=(150, 235, 255, 60), width=2)
    for cx, cy, r in [(60, 760, 70), (500, 790, 90), (470, 70, 50)]:
        for k in range(10):
            ang = math.radians(k * 36); d.polygon([(cx + (r + 12) * math.cos(ang - .12), cy + (r + 12) * math.sin(ang - .12)), (cx + (r + 12) * math.cos(ang + .12), cy + (r + 12) * math.sin(ang + .12)), (cx + r * math.cos(ang), cy + r * math.sin(ang))], fill=(120, 210, 230, 40))
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(120, 210, 230, 50), width=4)
    gb.sprinkle(im, 50, 63, ((200, 245, 255),), 2.0); gb.dim(im, 35); return im

def bd_lights():
    im = vgrad(W, H, hexc("#1c1450"), hexc("#0a0620")).convert("RGBA")
    gb.glow(im, 280, 760, 280, hexc("#ff9a3d", 55))
    d = Ov(im); rnd = random.Random(64)
    for k in range(5):
        x0 = rnd.uniform(40, 520); d.line([x0, 0, x0 + rnd.uniform(-20, 20), rnd.uniform(60, 170)], fill=(200, 170, 255, 50), width=2)
    gb.bokeh(im, 46, [hexc("#ffcf5a"), hexc("#ff9a3d"), hexc("#ffe9a8")], 3, 12, 170, 65, 0, H, 2.5)
    gb.hills(im, 800, 40, hexc("#0a0526"), 66); gb.sprinkle(im, 50, 67, ((255, 240, 200),), 2.0); gb.dim(im, 35); return im

def bd_pipes():
    im = vgrad(W, H, hexc("#0c3f7a"), hexc("#06102e")).convert("RGBA")
    gb.glow(im, 80, 140, 200, hexc("#4fe0ff", 50)); gb.glow(im, 480, 720, 220, hexc("#4fa8ff", 55))
    d = Ov(im); rnd = random.Random(68)
    for _ in range(14):
        x, y = rnd.randrange(0, W, 40), rnd.randrange(0, H, 40); L = rnd.choice([80, 160, 240])
        if rnd.random() < .5: d.line([x, y, x + L, y], fill=(120, 215, 255, 36), width=14)
        else: d.line([x, y, x, y + L], fill=(120, 215, 255, 36), width=14)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(120, 215, 255, 46))
    gb.bokeh(im, 30, [hexc("#bfefff")], 2, 9, 120, 69, 0, H, 1.2)
    gb.dim(im, 35); return im

def bd_slicer():
    im = vgrad(W, H, hexc("#3a1470"), hexc("#0e0630")).convert("RGBA")
    gb.glow(im, 140, 160, 220, hexc("#c49bff", 60)); gb.glow(im, 450, 680, 240, hexc("#ff79b2", 45))
    d = Ov(im); rnd = random.Random(71)
    for _ in range(16):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(20, 60)
        d.polygon([(x, y - r), (x + r * .7, y), (x, y + r), (x - r * .7, y)], outline=(220, 190, 255, 40))
    gb.bokeh(im, 36, [hexc("#d9b8ff"), hexc("#ff9ad9"), hexc("#8df5ff")], 2, 8, 140, 72)
    gb.dim(im, 32); return im

def bd_echo():
    im = vgrad(W, H, hexc("#0a3a5c"), hexc("#070f30")).convert("RGBA")
    gb.glow(im, 280, 420, 280, hexc("#6ee7ff", 40))
    d = Ov(im)
    for i in range(6):
        d.rounded_rectangle([40 + (i % 2) * 280, 60 + (i // 2) * 250, 240 + (i % 2) * 280, 240 + (i // 2) * 250], 28, outline=(150, 235, 255, 26), width=3)
    gb.bokeh(im, 30, [hexc("#8df5ff"), hexc("#c9b8ff")], 2, 8, 120, 73)
    gb.sprinkle(im, 45, 74, ((200, 245, 255),), 2.0); gb.dim(im, 34); return im

def bd_flood():
    im = vgrad(W, H, hexc("#5a1a50"), hexc("#14062c")).convert("RGBA")
    gb.glow(im, 100, 700, 240, hexc("#ff6b8a", 55)); gb.glow(im, 470, 140, 220, hexc("#4fb8ff", 50))
    d = Ov(im); rnd = random.Random(75)
    for _ in range(14):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(30, 110)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 190, 220, 14))
    gb.bokeh(im, 34, [hexc("#ffb3c8"), hexc("#9fd8ff"), hexc("#ffe58a")], 2, 8, 130, 76)
    gb.dim(im, 32); return im

def bd_glide():
    im = vgrad(W, H, hexc("#14507e"), hexc("#081238")).convert("RGBA")
    gb.glow(im, 280, 80, 260, hexc("#bfefff", 50))
    d = Ov(im); rnd = random.Random(77)
    for _ in range(12):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        d.line([x, y, x + rnd.uniform(60, 160), y + rnd.uniform(-20, 20)], fill=(210, 240, 255, 30), width=3)
    gb.hills(im, 780, 50, hexc("#0a2a52"), 78)
    gb.sprinkle(im, 70, 79, ((235, 250, 255),), 2.2); gb.dim(im, 34); return im

def bd_mender():
    im = vgrad(W, H, hexc("#3a1a3a"), hexc("#0c0620")).convert("RGBA")
    gb.glow(im, 400, 100, 240, hexc("#ff9a3d", 50))
    d = Ov(im); rnd = random.Random(81)
    for _ in range(14):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H - 150)
        d.line([x, y, x - 30, y + 90], fill=(255, 190, 120, 38), width=3)
    gb.hills(im, 810, 40, hexc("#1a0f33"), 82); gb.sprinkle(im, 60, 83, ((255, 235, 200),), 2.0); gb.dim(im, 34); return im

def bd_lift():
    im = vgrad(W, H, hexc("#3a2a7a"), hexc("#0c0830")).convert("RGBA")
    gb.glow(im, 280, 600, 280, hexc("#ffb43a", 50))
    d = Ov(im); rnd = random.Random(84)
    for _ in range(8):
        x, y = rnd.uniform(0, W), rnd.uniform(40, H - 100); r = rnd.uniform(40, 90)
        for k in range(3): d.ellipse([x - r + k * 30, y - r * .4, x + r + k * 30, y + r * .4], fill=(200, 190, 255, 16))
    gb.bokeh(im, 30, [hexc("#ffcf5a"), hexc("#ffe9a8")], 2, 8, 130, 85)
    gb.dim(im, 34); return im

def bd_sorter():
    im = vgrad(W, H, hexc("#14504a"), hexc("#07122c")).convert("RGBA")
    gb.glow(im, 280, 400, 260, hexc("#7ee08a", 35))
    d = Ov(im)
    for x in range(0, W, 70): d.line([x, 0, x, H], fill=(140, 230, 190, 16), width=2)
    for y in range(0, H, 70): d.line([0, y, W, y], fill=(140, 230, 190, 16), width=2)
    gb.bokeh(im, 26, [hexc("#9bf0b4"), hexc("#bff7e6")], 2, 8, 110, 86)
    gb.dim(im, 34); return im

def bd_flash():
    im = vgrad(W, H, hexc("#4a3a10"), hexc("#10082a")).convert("RGBA")
    gb.glow(im, 280, 420, 280, hexc("#ffe58a", 40))
    gb.bokeh(im, 44, [hexc("#ffe58a"), hexc("#ffb43a"), hexc("#fff6c0")], 2, 11, 150, 87)
    gb.sprinkle(im, 60, 88, ((255, 245, 210),), 2.2); gb.dim(im, 34); return im

def bd_swap():
    im = vgrad(W, H, hexc("#5a1a50"), hexc("#12062c")).convert("RGBA")
    gb.glow(im, 120, 140, 220, hexc("#ff79b2", 55)); gb.glow(im, 460, 700, 220, hexc("#4fb8ff", 45))
    d = Ov(im); rnd = random.Random(91)
    for _ in range(14):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(24, 70)
        d.polygon([(x, y - r), (x + r * .8, y), (x, y + r), (x - r * .8, y)], outline=(255, 190, 225, 36))
    gb.bokeh(im, 34, [hexc("#ffb3d8"), hexc("#9fd8ff")], 2, 8, 130, 92); gb.dim(im, 32); return im

def bd_mirror():
    im = vgrad(W, H, hexc("#0c3a6a"), hexc("#060f2e")).convert("RGBA")
    gb.glow(im, 60, 300, 220, hexc("#ffe58a", 45)); gb.glow(im, 480, 600, 200, hexc("#6ee7ff", 40))
    d = Ov(im); rnd = random.Random(93)
    for _ in range(10):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H); L = rnd.uniform(60, 180)
        d.line([x, y, x + L, y - L], fill=(180, 235, 255, 30), width=4)
    gb.sprinkle(im, 60, 94, ((220, 245, 255),), 2.0); gb.dim(im, 34); return im

def bd_runes():
    im = vgrad(W, H, hexc("#2a1a6a"), hexc("#0c0630")).convert("RGBA")
    gb.glow(im, 280, 420, 260, hexc("#c49bff", 40))
    d = Ov(im); rnd = random.Random(95)
    for _ in range(18):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(18, 40)
        d.ellipse([x - r, y - r, x + r, y + r], outline=(210, 190, 255, 34), width=2)
        d.line([x - r * .5, y, x + r * .5, y], fill=(210, 190, 255, 30), width=2)
    gb.bokeh(im, 30, [hexc("#d9b8ff"), hexc("#8df5ff")], 2, 8, 120, 96); gb.dim(im, 34); return im

def bd_trail():
    im = vgrad(W, H, hexc("#0a4a5a"), hexc("#070f2e")).convert("RGBA")
    gb.glow(im, 280, 200, 260, hexc("#6ee7ff", 40))
    d = Ov(im); rnd = random.Random(97)
    for _ in range(6):
        x, y = rnd.randrange(0, W, 40), rnd.randrange(0, H, 40)
        pts = [(x, y)]
        for k in range(6):
            x += rnd.choice([-80, 0, 80]); y += rnd.choice([-80, 0, 80]); pts.append((x, y))
        d.line(pts, fill=(150, 235, 255, 30), width=6)
    gb.bokeh(im, 28, [hexc("#9bf0ff")], 2, 8, 110, 98); gb.sprinkle(im, 50, 99, ((220, 250, 255),), 2.0); gb.dim(im, 34); return im

def bd_blocks():
    im = vgrad(W, H, hexc("#5a2a14"), hexc("#12062c")).convert("RGBA")
    gb.glow(im, 120, 160, 220, hexc("#ffb35a", 45)); gb.glow(im, 470, 700, 220, hexc("#ff6b8a", 35))
    d = Ov(im); rnd = random.Random(101)
    for _ in range(16):
        x, y, s = rnd.randrange(0, W, 40), rnd.randrange(0, H, 40), rnd.choice([40, 80])
        d.rectangle([x, y, x + s, y + 40], outline=(255, 210, 160, 28), width=3)
    gb.bokeh(im, 28, [hexc("#ffd9a8"), hexc("#ffb3c8")], 2, 8, 120, 102); gb.dim(im, 34); return im

def bd_orbit():
    im = vgrad(W, H, hexc("#241a6a"), hexc("#07052a")).convert("RGBA")
    gb.glow(im, 280, 420, 300, hexc("#9b80ff", 45))
    d = Ov(im)
    for r in (110, 190, 270, 350):
        d.ellipse([280 - r, 420 - r, 280 + r, 420 + r], outline=(200, 190, 255, 24), width=2)
    gb.bokeh(im, 36, [hexc("#d9ccff"), hexc("#8df5ff")], 2, 8, 130, 104)
    gb.sprinkle(im, 80, 105, ((235, 235, 255),), 2.0); gb.dim(im, 34); return im

def bd_cove():
    im = vgrad(W, H, hexc("#0c3a7a"), hexc("#061a3e")).convert("RGBA")
    gb.glow(im, 440, 120, 240, hexc("#ffe9a8", 40)); gb.glow(im, 280, 760, 280, hexc("#4fb8ff", 40))
    d = Ov(im); rnd = random.Random(107)
    for _ in range(16):
        x, y = rnd.uniform(0, W), rnd.uniform(H * 0.4, H)
        d.line([x, y, x + rnd.uniform(40, 120), y], fill=(190, 235, 255, 34), width=3)
    gb.bokeh(im, 22, [hexc("#bfefff")], 2, 8, 100, 108); gb.dim(im, 34); return im

def bd_golf():
    im = vgrad(W, H, hexc("#14502e"), hexc("#06142a")).convert("RGBA")
    gb.glow(im, 280, 380, 280, hexc("#7ee08a", 35))
    d = Ov(im); rnd = random.Random(111)
    for i in range(0, H, 90):
        d.rectangle([0, i, W, i + 45], fill=(120, 230, 150, 10))
    gb.bokeh(im, 24, [hexc("#b8f5c4"), hexc("#fff3c4")], 2, 8, 100, 112); gb.dim(im, 34); return im

def bd_bricks():
    im = vgrad(W, H, hexc("#3a1a5a"), hexc("#0a0626")).convert("RGBA")
    gb.glow(im, 280, 200, 260, hexc("#ff7a8a", 40)); gb.glow(im, 300, 760, 240, hexc("#6ee7ff", 30))
    d = Ov(im)
    for row in range(0, 12):
        off = 0 if row % 2 == 0 else 40
        for x in range(-40 + off, W, 80):
            d.rectangle([x, 60 + row * 36, x + 76, 60 + row * 36 + 32], outline=(255, 190, 210, 22), width=2)
    gb.bokeh(im, 22, [hexc("#ffc2d1"), hexc("#bfefff")], 2, 8, 100, 121); gb.dim(im, 34); return im

def bd_sprites():
    im = vgrad(W, H, hexc("#2a78b8"), hexc("#0a2a5a")).convert("RGBA")
    gb.glow(im, 440, 140, 260, hexc("#fff3c4", 45)); gb.glow(im, 160, 820, 260, hexc("#7ee08a", 30))
    d = Ov(im); rnd = random.Random(122)
    for _ in range(7):
        x, y = rnd.uniform(0, W), rnd.uniform(60, H * 0.6); r = rnd.uniform(24, 46)
        for dx in (-r, 0, r):
            d.ellipse([x + dx - r, y - r * 0.6, x + dx + r, y + r * 0.6], fill=(255, 255, 255, 20))
    gb.bokeh(im, 20, [hexc("#ffffff"), hexc("#ffe9a8")], 2, 8, 90, 123); gb.dim(im, 34); return im

def bd_rally():
    im = vgrad(W, H, hexc("#2a1a6a"), hexc("#080530")).convert("RGBA")
    gb.glow(im, 290, 400, 300, hexc("#b39bff", 42))
    d = Ov(im)
    for i in range(-H, W + H, 90):
        d.line([i, 0, i + H, H], fill=(200, 190, 255, 16), width=2)
        d.line([i + H, 0, i, H], fill=(200, 190, 255, 16), width=2)
    gb.bokeh(im, 26, [hexc("#e0d6ff"), hexc("#ffe9a8")], 2, 8, 110, 124); gb.dim(im, 34); return im

def bd_guard():
    im = vgrad(W, H, hexc("#0c2a6a"), hexc("#04051e")).convert("RGBA")
    gb.glow(im, 280, 860, 320, hexc("#6ee7ff", 45)); gb.glow(im, 160, 200, 220, hexc("#9b80ff", 30))
    d = Ov(im); rnd = random.Random(125)
    for x in range(0, W, 70):
        h = rnd.randint(40, 120)
        d.rectangle([x, H - h, x + 56, H], fill=(20, 40, 90, 70))
    gb.bokeh(im, 28, [hexc("#d9ccff"), hexc("#8df5ff")], 2, 8, 120, 125)
    gb.sprinkle(im, 90, 126, ((235, 235, 255),), 2.0); gb.dim(im, 34); return im

def bd_maze():
    im = vgrad(W, H, hexc("#3a2a1a"), hexc("#0c0a24")).convert("RGBA")
    gb.glow(im, 280, 420, 320, hexc("#ffd166", 40))
    d = Ov(im); rnd = random.Random(127)
    for _ in range(40):
        x = rnd.randrange(0, W, 70); y = rnd.randrange(0, H, 70)
        d.line([x, y, x + 70, y] if rnd.random() < 0.5 else [x, y, x, y + 70], fill=(255, 220, 160, 22), width=4)
    gb.bokeh(im, 22, [hexc("#ffe9a8"), hexc("#ffffff")], 2, 8, 100, 127); gb.dim(im, 34); return im

def bd_herd():
    im = vgrad(W, H, hexc("#2a6a3a"), hexc("#07182a")).convert("RGBA")
    gb.glow(im, 300, 300, 320, hexc("#b8f5a0", 40))
    d = Ov(im); rnd = random.Random(128)
    for x in range(0, W, 60):
        d.line([x, 0, x + 120, H], fill=(190, 255, 190, 12), width=3)
    gb.bokeh(im, 22, [hexc("#d8ffd0"), hexc("#ffffff")], 2, 8, 100, 128); gb.dim(im, 34); return im

def bd_lane():
    im = vgrad(W, H, hexc("#1a2a5a"), hexc("#060824")).convert("RGBA")
    gb.glow(im, 160, 520, 320, hexc("#9b80ff", 40))
    d = Ov(im)
    for y in range(120, H, 150):
        d.rectangle([0, y, W, y + 60], fill=(120, 150, 230, 14))
    gb.bokeh(im, 24, [hexc("#d9ccff"), hexc("#8df5ff")], 2, 8, 110, 129)
    gb.sprinkle(im, 80, 129, ((235, 235, 255),), 2.0); gb.dim(im, 34); return im

def bd_bumper():
    im = vgrad(W, H, hexc("#4a1a5a"), hexc("#0a0524")).convert("RGBA")
    gb.glow(im, 300, 300, 320, hexc("#ff7a8a", 40)); gb.glow(im, 120, 700, 240, hexc("#6ee7ff", 30))
    d = Ov(im); rnd = random.Random(130)
    for _ in range(10):
        x = rnd.randint(40, W - 40); y = rnd.randint(60, H - 60); r = rnd.randint(26, 60)
        d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 190, 220, 28), width=4)
    gb.bokeh(im, 26, [hexc("#ffd0e0"), hexc("#ffe9a8")], 2, 8, 110, 130); gb.dim(im, 34); return im

def bd_claw():
    im = vgrad(W, H, hexc("#5a1a6a"), hexc("#0a0524")).convert("RGBA")
    gb.glow(im, 280, 300, 320, hexc("#ff9ad5", 40)); gb.glow(im, 160, 760, 240, hexc("#ffd166", 28))
    d = Ov(im)
    for y in range(80, H, 130):
        d.rectangle([0, y, W, y + 8], fill=(255, 190, 235, 24))
    gb.bokeh(im, 26, [hexc("#ffd0e8"), hexc("#ffe9a8")], 2, 8, 110, 131); gb.dim(im, 34); return im

def bd_pyramid():
    im = vgrad(W, H, hexc("#1a5a3a"), hexc("#06101e")).convert("RGBA")
    gb.glow(im, 280, 420, 320, hexc("#b8f5a0", 36))
    d = Ov(im)
    for r in range(8):
        for c in range(r + 1):
            x0 = W // 2 - r * 40 + c * 80 - 24; y0 = 120 + r * 70
            d.rounded_rectangle([x0, y0, x0 + 48, y0 + 60], radius=6, outline=(255, 255, 255, 18), width=2)
    gb.bokeh(im, 20, [hexc("#d8ffd0"), hexc("#ffffff")], 2, 8, 100, 132); gb.dim(im, 34); return im

def bd_blend():
    im = vgrad(W, H, hexc("#4a1a5a"), hexc("#0a0524")).convert("RGBA")
    gb.glow(im, 160, 300, 260, hexc("#ff4d5a", 36)); gb.glow(im, 420, 520, 260, hexc("#4a8dff", 36)); gb.glow(im, 300, 760, 260, hexc("#ffd84a", 30))
    gb.bokeh(im, 26, [hexc("#ffd0e8"), hexc("#d0e8ff")], 2, 8, 110, 133); gb.dim(im, 34); return im

def bd_bridges():
    im = vgrad(W, H, hexc("#12407a"), hexc("#050a24")).convert("RGBA")
    gb.glow(im, 280, 500, 320, hexc("#6ee7ff", 40))
    d = Ov(im)
    for y in range(160, H, 160):
        d.line([0, y, W, y], fill=(200, 230, 255, 16), width=4)
    for x in range(100, W, 160):
        d.line([x, 0, x, H], fill=(200, 230, 255, 16), width=4)
    gb.bokeh(im, 22, [hexc("#c8f0ff"), hexc("#ffffff")], 2, 8, 100, 134); gb.dim(im, 34); return im

def bd_dice():
    im = vgrad(W, H, hexc("#4a2a14"), hexc("#0c0a24")).convert("RGBA")
    gb.glow(im, 280, 420, 320, hexc("#ffb35a", 40))
    d = Ov(im); rnd = random.Random(135)
    for _ in range(12):
        x = rnd.randint(30, W - 90); y = rnd.randint(30, H - 90); s_ = rnd.randint(36, 70)
        d.rounded_rectangle([x, y, x + s_, y + s_], radius=8, outline=(255, 220, 170, 26), width=3)
    gb.bokeh(im, 22, [hexc("#ffe9a8"), hexc("#ffffff")], 2, 8, 100, 135); gb.dim(im, 34); return im

BACKDROPS = {"pulse": bd_pulse, "clock": bd_clock, "lights": bd_lights, "pipes": bd_pipes, "slicer": bd_slicer, "echo": bd_echo, "flood": bd_flood, "glide": bd_glide, "mender": bd_mender, "lift": bd_lift, "sorter": bd_sorter, "flash": bd_flash, "swap": bd_swap, "mirror": bd_mirror, "runes": bd_runes, "trail": bd_trail, "blocks": bd_blocks, "orbit": bd_orbit, "cove": bd_cove, "golf": bd_golf, "bricks": bd_bricks, "sprites": bd_sprites, "rally": bd_rally, "guard": bd_guard, "maze": bd_maze, "herd": bd_herd, "lane": bd_lane, "bumper": bd_bumper, "claw": bd_claw, "pyramid": bd_pyramid, "blend": bd_blend, "bridges": bd_bridges, "dice": bd_dice}

if __name__ == "__main__":
    names = sys.argv[1:] or list(CARDS)
    for g in names:
        gc.make_card(g).save(os.path.join(OUT, "wide_card_%s.png" % g))
        gc.make_tile(g).save(os.path.join(OUT, "tile_%s.png" % g))
        im = BACKDROPS[g](); gb.vignette(im); im.convert("RGB").save(os.path.join(OUT, "gameplay_backdrop_%s.png" % g), optimize=True)
        print("wrote art for", g)
