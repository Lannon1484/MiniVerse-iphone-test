#!/usr/bin/env python3
"""Draws all 17 wide game cards: assets/lobby/wide_card_<game>.png (960 x 186), one consistent Fantasy Arcade look.
Run from the project folder:  python3 tools/gen_art_cards.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")
W, H = 960, 186

def subtitle(img, text, x, y, color=hexc("#ffe9a8")):
    f = font(FONT_MED, 15); d = Ov(img)
    sp = " ".join(text.upper())
    d.text((x + 1, y + 1), sp, font=f, fill=(20, 8, 50, 200), anchor="mm"); d.text((x, y), sp, font=f, fill=color, anchor="mm")

def put_title(img, text, cx, cy, size=68, **k):
    t = title_text(560, 120, text, size, **k); img.alpha_composite(t, (int(cx - 280), int(cy - 60)))

def glow(img, cx, cy, r, color):
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(r * 0.55)))

def gems_card(title=True, frame=True):
    img = sky(W, H, hexc("#2a1670"), hexc("#150a3a"), stars=70, seed=11, glow=(700, 95, 170, hexc("#7a4cff", 120)))
    glow(img, 260, 100, 160, hexc("#ff5fb7", 40))
    cols = [PINK, CYAN, GOLD, PURPLE, GREEN]
    L = Layer(W, H, 3)
    # left and right clusters of gems, like a Gem Blocks board
    pattern_r = [(0, 0, 0), (1, 0, 1), (2, 0, 2), (0, 1, 3), (1, 1, 4), (2, 1, 0), (1, 2, 1), (2, 2, 2)]
    for gx, gy, ci in pattern_r:
        gem(L, 635 + gx * 50, 38 + gy * 50, 44, cols[ci])
    if title:
        for gx, gy, ci in [(0, 0, 3), (1, 0, 4), (0, 1, 0), (0, 2, 1), (1, 2, 2)]:
            gem(L, 62 + gx * 48, 52 + gy * 48, 42, cols[ci])
    # a loose L-piece hovering at the right edge
    for (gx, gy), ci in zip([(0, 0), (0, 1), (0, 2), (1, 2)], [GOLD, GOLD, GOLD, GOLD]):
        gem(L, 840 + gx * 46, 36 + gy * 46, 42, ci)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
    if title:
        put_title(img, "GEM BLOCKS", 400, 82, size=62)
        subtitle(img, "magical block puzzle", 400, 150)
    return card_frame(img) if frame else img

def runner_card(title=True, frame=True):
    img = sky(W, H, hexc("#3b1d7a"), hexc("#14082e"), stars=55, seed=22, glow=(520, 120, 230, hexc("#ff6ad5", 90)))
    d = Ov(img)
    # three glowing lanes in perspective, converging to the left-centre
    vx, vy = 360, 70
    for k, (y0, c) in enumerate([(-10, hexc("#ff6ad5", 120)), (96, hexc("#7cf3ff", 150)), (196, hexc("#ff6ad5", 120))]):
        d.polygon([(vx, vy), (W - 40, y0), (W - 40, y0 + 26), (vx, vy + 2)], fill=c)
    rail = Layer(W, H, 2)
    for i in range(7):
        t = i / 6.0; x = vx + (W - 40 - vx) * (t ** 1.4)
        rail.poly([(x - 5 - 10 * t, 0 + vy * (1 - t) - 4), (x + 5 + 10 * t, vy * (1 - t) - 4), (x + 12 + 40 * t, H), (x - 12 - 40 * t, H)], hexc("#ffffff", 10), light=0, dark=0)
    img.alpha_composite(rail.img.resize((W, H), Image.LANCZOS))
    L = Layer(W, H, 3)
    # runes (pink diamonds) and crystals (cyan spikes) on the lanes
    def rune(cx, cy, s):
        m = L.poly([(cx, cy - s), (cx + s * .72, cy), (cx, cy + s), (cx - s * .72, cy)], PINK)
        L.poly([(cx, cy - s * .55), (cx + s * .4, cy), (cx, cy + s * .55), (cx - s * .4, cy)], hexc("#ffd6f0"), light=0.2, dark=-0.05); L.sheen(m, 60)
    def crystal(cx, cy, s):
        L.poly([(cx - s * .5, cy + s * .55), (cx - s * .3, cy - s * .2), (cx - s * .05, cy - s), (cx + s * .22, cy - s * .15), (cx + s * .5, cy + s * .55)], CYAN)
        L.poly([(cx - s * .05, cy - s), (cx + s * .22, cy - s * .15), (cx + s * .02, cy + s * .55), (cx - s * .2, cy + s * .55)], shade(CYAN, 0.35), light=0, dark=0)
    rune(700, 50, 20); rune(770, 140, 26); rune(880, 60, 30); crystal(640, 128, 34); crystal(820, 100, 38); crystal(900, 150, 30); rune(620, 40, 15)
    # hooded runner running left-to-right
    cx, cy = 560, 110
    L.ellipse((cx - 26, cy + 38, cx + 30, cy + 52), hexc("#00000060"), light=0, dark=0)
    L.line([(cx - 8, cy + 18), (cx - 26, cy + 44)], 11, PLUM_M, light=0.2, dark=-0.1); L.line([(cx + 8, cy + 18), (cx + 30, cy + 30)], 11, PLUM_M, light=0.2, dark=-0.1)
    L.poly([(cx - 22, cy - 6), (cx + 18, cy - 20), (cx + 22, cy + 22), (cx - 14, cy + 28), (cx - 52, cy + 40)], PURPLE)
    L.ellipse((cx - 4, cy - 44, cx + 32, cy - 8), PURPLE); L.ellipse((cx + 8, cy - 32, cx + 28, cy - 14), hexc("#1a0b3a"), light=0, dark=0)
    L.ellipse((cx + 17, cy - 26, cx + 23, cy - 20), GOLD_L, light=0, dark=0)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
    if title:
        put_title(img, "RUNE RUNNER", 250, 82, size=58)
        subtitle(img, "lane runner", 250, 150)
    return card_frame(img) if frame else img

def forge_card(title=True, frame=True):
    img = sky(W, H, hexc("#4a1020"), hexc("#14060c"), stars=0, seed=33, glow=(720, 120, 200, hexc("#ff7a1a", 150)))
    rnd = random.Random(5); d = Ov(img)
    for _ in range(70):
        x, y, r = rnd.uniform(380, 940), rnd.uniform(5, 175), rnd.choice([1, 1.5, 2, 2.6]); d.ellipse([x - r, y - r, x + r, y + r], fill=(255, rnd.randint(150, 220), 60, rnd.randint(140, 240)))
    L = Layer(W, H, 3)
    # anvil
    ax, ay = 760, 128
    L.poly([(ax - 85, ay - 24), (ax + 70, ay - 24), (ax + 108, ay - 40), (ax + 108, ay - 22), (ax + 66, ay - 4), (ax + 44, ay + 4), (ax + 44, ay + 26), (ax + 70, ay + 40), (ax - 60, ay + 40), (ax - 34, ay + 26), (ax - 34, ay + 4), (ax - 66, ay - 4)], hexc("#8c97b3"))
    L.rrect((ax - 85, ay - 36, ax + 70, ay - 20), 5, hexc("#c3cbe0"))
    # glowing blade resting above the anvil
    L.poly([(ax - 70, ay - 40), (ax + 70, ay - 44), (ax + 98, ay - 40), (ax + 70, ay - 36), (ax - 70, ay - 32)], hexc("#ffd36b"), light=0.1, dark=-0.1)
    L.rrect((ax - 90, ay - 52, ax - 72, ay - 24), 4, GOLD_D); L.rrect((ax - 130, ay - 42, ax - 90, ay - 34), 4, hexc("#7a3a1a"))
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=150))
    glow(img, 760, 92, 70, hexc("#ffb43a", 130))
    if title:
        put_title(img, "FORGE MASTER", 270, 82, size=56, fill_top=hexc("#fff0a0"), fill_bottom=hexc("#ff9a3d"))
        subtitle(img, "precision timing", 270, 150)
    return card_frame(img) if frame else img

# ------------------------------------------------------------------ the other 14 cards (same look as the three above)
def sub(): return Layer(W, H, 3)
def merge_sub(L, S, angle=0, cx=0, cy=0):
    if angle: S.img = S.img.rotate(angle, center=(cx * 3, cy * 3), resample=Image.BICUBIC)
    L.img.alpha_composite(S.img)
def labels(img, items, size=34, fill=hexc("#fff7d8"), stroke=hexc("#2a1258")):
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov); f = font(FONT_BOLD, size)
    for text, x, y, sz in items:
        d.text((x, y), text, font=ImageFont.truetype(FONT_BOLD, sz or size), fill=fill, anchor="mm", stroke_width=3, stroke_fill=stroke)
    img.alpha_composite(ov)
def tile(L, cx, cy, size, color):
    h = size / 2.0
    L.rrect((cx - h, cy - h, cx + h, cy + h), size * .2, shade(color, -0.3), light=0, dark=0)
    m = L.rrect((cx - h + 3, cy - h + 2, cx + h - 3, cy + h - 5), size * .18, color, light=0.3, dark=-0.1); L.sheen(m, 60)
def orb(L, cx, cy, r, color):
    m = L.ellipse((cx - r, cy - r, cx + r, cy + r), color, light=0.3, dark=-0.25)
    L.ellipse((cx - r * .6, cy - r * .75, cx - r * .05, cy - r * .3), hexc("#ffffff", 150), light=0, dark=0)
    return m

def art_memory(img):
    L = sub()
    for cx, cy, ang, face in [(660, 94, 9, False), (790, 90, -8, True)]:
        S = sub()
        S.rrect((cx - 52, cy - 70, cx + 52, cy + 70), 14, GOLD_D, light=0, dark=0)
        S.rrect((cx - 46, cy - 64, cx + 46, cy + 64), 11, CREAM if face else hexc("#6a3fc8"), light=0.15, dark=-0.12)
        if face: S.poly(star_points(cx, cy, 30, 13), PINK)
        else:
            S.ellipse((cx - 28, cy - 28, cx + 28, cy + 28), hexc("#8a63e8")); S.poly([(cx, cy - 22), (cx + 14, cy), (cx, cy + 22), (cx - 14, cy)], GOLD)
        merge_sub(L, S, ang, cx, cy)
    sparkle(L, 735, 30, 14); sparkle(L, 880, 140, 11)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_merge(img):
    L = sub(); lab = []
    for i, (n, c) in enumerate([(2, hexc("#7ab8ff")), (4, hexc("#43e9c0")), (8, hexc("#ffb04a")), (16, hexc("#ff6fb0"))]):
        x = 600 + i * 92; y = 98 + (-10 if i % 2 else 8); tile(L, x, y, 80, c); lab.append((str(n), x, y - 2, 40 if n < 10 else 34))
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140)); labels(img, lab)
def art_stack(img):
    L = sub()
    cols = [hexc("#ff5fb7"), hexc("#ff9a3d"), hexc("#ffd15a"), hexc("#4fe08a"), hexc("#4be3ff")]
    for i, (w_, c) in enumerate(zip([190, 164, 140, 112, 86], cols)):
        y = 158 - i * 28; L.rrect((740 - w_ / 2, y - 24, 740 + w_ / 2, y), 8, c)
    S = sub(); S.rrect((540, 30, 650, 54), 8, hexc("#a566ff")); merge_sub(L, S, -8, 595, 42)
    sparkle(L, 870, 40, 12); sparkle(L, 610, 120, 9)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_whack(img):
    L = sub(); bro = hexc("#8a5a34")
    L.ellipse((600, 112, 800, 170), hexc("#5a3a22"), light=0.1, dark=-0.3)
    L.rrect((642, 40, 758, 140), 44, bro); L.ellipse((652, 30, 748, 118), bro, light=0.3, dark=-0.1)
    L.ellipse((676, 78, 724, 114), hexc("#f2d3a6")); L.ellipse((690, 74, 710, 88), hexc("#ff7aa8"), light=0, dark=0)
    for ex in (672, 726): L.ellipse((ex, 52, ex + 18, 72), WHITE, light=0, dark=0); L.ellipse((ex + 6, 57, ex + 14, 67), PLUM_D, light=0, dark=0)
    L.rrect((695, 100, 705, 114), 2, WHITE, light=0, dark=0)
    L.ellipse((592, 128, 808, 178), hexc("#6b4526"), light=0.2, dark=-0.35)
    S = sub(); S.rrect((820, 40, 836, 160), 6, hexc("#c58a4a")); S.rrect((792, 20, 872, 70), 12, hexc("#8c97b3")); S.rrect((792, 38, 872, 52), 4, GOLD)
    merge_sub(L, S, 24, 830, 100)
    sparkle(L, 600, 34, 12); sparkle(L, 560, 110, 9)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_fast(img):
    L = sub(); cx, cy = 700, 96
    for r, c in [(78, RED), (60, WHITE), (42, RED), (24, WHITE), (10, RED)]: L.ellipse((cx - r, cy - r, cx + r, cy + r), c, light=0.1, dark=-0.15)
    L.poly([(cx, cy), (cx + 70, cy - 70), (cx + 82, cy - 58)], GOLD_D); L.poly([(cx + 70, cy - 70), (cx + 96, cy - 74), (cx + 86, cy - 48)], CREAM)
    L.poly([(850, 18), (810, 100), (842, 100), (824, 172), (888, 78), (854, 78), (880, 18)], GOLD)
    orb(L, 580, 40, 16, hexc("#ff7aa8")); sparkle(L, 575, 140, 11)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_sort(img):
    L = sub()
    sets = [[PINK, CYAN, PINK], [GOLD, GREEN, GOLD, GREEN], [PURPLE, PURPLE, ORANGE]]
    for i, layers in enumerate(sets):
        x = 640 + i * 100; top = 26
        L.rrect((x - 30, top, x + 30, 168), 26, hexc("#ffffff", 40), light=0, dark=0)
        hh = 28
        for j, c in enumerate(layers[::-1]):
            y1 = 162 - j * hh; L.rrect((x - 24, y1 - hh, x + 24, y1), 6 if j else 20, c)
        L.rrect((x - 36, top - 6, x + 36, top + 6), 6, hexc("#d7c8ff"))
    sparkle(L, 600, 30, 11); sparkle(L, 900, 140, 11)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_snake(img):
    L = sub(); pts = [(880, 40), (800, 36), (730, 60), (690, 104), (650, 138), (590, 146)]
    segs = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for k in range(6): t = k / 6.0; segs.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
    for i, (x, y) in enumerate(reversed(segs)):
        r = 12 + (i / len(segs)) * 12; orb(L, x, y, r, hexc("#2fe8b0") if i % 2 else hexc("#4bf5c8"))
    hx, hy = segs[0]; orb(L, hx, hy, 26, hexc("#3cf0c0"))
    for ey in (-9, 9): L.ellipse((hx + 6, hy + ey - 6, hx + 20, hy + ey + 8), WHITE, light=0, dark=0); L.ellipse((hx + 12, hy + ey - 2, hx + 18, hy + ey + 4), PLUM_D, light=0, dark=0)
    L.poly(star_points(560, 52, 24, 10), GOLD); sparkle(L, 560, 52, 10, WHITE)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_dots(img):
    L = sub(); P = [(600, 130, PINK), (690, 44, CYAN), (780, 120, GOLD), (870, 50, GREEN)]
    glow(img, 740, 90, 170, hexc("#ff79b2", 40))
    for (x0, y0, c), (x1, y1, _) in zip(P, P[1:]): L.line([(x0, y0), (x1, y1)], 12, hexc("#ffffff", 190), light=0, dark=0)
    for x, y, c in P: orb(L, x, y, 24, c)
    sparkle(L, 640, 30, 11); sparkle(L, 900, 140, 12)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_hopper(img):
    L = sub()
    L.poly([(600, 124), (860, 124), (820, 150), (760, 176), (700, 150), (650, 150)], hexc("#7a5a8a"), light=0.1, dark=-0.35)
    L.rrect((594, 110, 866, 134), 12, hexc("#4cc46a"), light=0.25, dark=-0.15)
    S = sub(); orb(S, 740, 56, 34, hexc("#bfe6ff"))
    for ex in (-11, 11): S.ellipse((740 + ex - 6, 46, 740 + ex + 6, 62), WHITE, light=0, dark=0); S.ellipse((740 + ex - 2, 50, 740 + ex + 4, 58), PLUM_D, light=0, dark=0)
    S.line([(724, 24), (718, 8)], 6, hexc("#ff6fb0")); S.ellipse((708, -2, 726, 14), hexc("#ff6fb0"))
    merge_sub(L, S)
    L.poly(star_points(640, 40, 20, 8.4), GOLD); L.poly(star_points(870, 70, 16, 6.8), GOLD)
    L.ellipse((860, 18, 930, 44), hexc("#ffffff", 230), light=0, dark=0); L.ellipse((885, 8, 945, 38), hexc("#ffffff", 230), light=0, dark=0)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_rhythm(img):
    L = sub()
    for i, c in enumerate([PINK, CYAN, GOLD, PURPLE]):
        x = 610 + i * 84; L.rrect((x - 26, 14, x + 26, 172), 12, hexc("#ffffff", 26), light=0, dark=0)
    for x, y, c in [(610, 120, PINK), (694, 62, CYAN), (778, 100, GOLD), (862, 36, PURPLE), (694, 150, CYAN), (862, 140, PURPLE)]:
        L.rrect((x - 24, y - 14, x + 24, y + 14), 10, c)
    L.rrect((580, 160, 900, 168), 4, WHITE, light=0, dark=0)
    sparkle(L, 560, 40, 12); sparkle(L, 920, 100, 11)
    for nx, ny in [(556, 118), (916, 148)]:
        L.ellipse((nx - 15, ny - 10, nx + 13, ny + 10), hexc("#ffe9a8")); L.rrect((nx + 8, ny - 48, nx + 14, ny), 2, hexc("#ffe9a8"))
        L.poly([(nx + 14, ny - 48), (nx + 32, ny - 36), (nx + 14, ny - 28)], hexc("#ffe9a8"))
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_dodge(img):
    L = sub()
    for i in range(6): orb(L, 600 + i * 22, 130 - i * 4, 6 + i * 4, hexc("#4be3ff", 110 + i * 20))
    orb(L, 740, 96, 34, hexc("#4be3ff"))
    S = sub(); S.rrect((820, 20, 880, 80), 10, PINK); merge_sub(L, S, 14, 850, 50)
    S = sub(); S.rrect((870, 100, 920, 150), 10, GOLD); merge_sub(L, S, -12, 895, 125)
    S = sub(); S.rrect((660, 14, 706, 60), 9, ORANGE); merge_sub(L, S, 20, 683, 37)
    sparkle(L, 600, 40, 11)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_slide(img):
    L = sub(); lab = []; cols = [hexc("#ff6fb0"), hexc("#7ab8ff"), hexc("#ffb04a"), hexc("#43e9c0"), hexc("#a566ff"), hexc("#ff7a59"), hexc("#ffd15a"), hexc("#4fe08a")]
    n = 0
    for r in range(3):
        for c in range(3):
            if r == 2 and c == 2: continue
            x, y = 630 + c * 56, 34 + r * 56; tile(L, x, y, 50, cols[n]); lab.append((str(n + 1), x, y - 1, 26)); n += 1
    L.poly([(824, 90), (860, 66), (860, 82), (900, 82), (900, 98), (860, 98), (860, 114)], hexc("#fff7d8"))
    sparkle(L, 920, 40, 11)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140)); labels(img, lab)
def art_fruit(img):
    L = sub()
    orb(L, 650, 60, 30, hexc("#ff4b4b")); L.poly([(650, 32), (664, 14), (656, 34)], hexc("#4fe08a"))
    orb(L, 740, 46, 28, hexc("#ff9a3d")); orb(L, 588, 58, 22, hexc("#ff4b4b"))
    S = sub(); S.shape(lambda d, s: d.arc([830 * s, 6 * s, 930 * s, 86 * s], 25, 155, fill=255, width=int(18 * s)), hexc("#ffe14a")); merge_sub(L, S)
    for gx, gy in [(600, 120), (624, 120), (648, 120), (612, 144), (636, 144), (624, 166)]: orb(L, gx, gy, 14, hexc("#9a5cf0"))
    L.rrect((690, 112, 860, 172), 14, hexc("#b87a3c")); L.rrect((684, 104, 866, 124), 9, hexc("#d8a05a"))
    for k in range(4): L.line([(710 + k * 40, 126), (710 + k * 40, 168)], 4, hexc("#8a5a2a"), light=0, dark=0)
    sparkle(L, 900, 40, 12)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))
def art_bubble(img):
    L = sub(); cols = [PINK, CYAN, GOLD, PURPLE, GREEN]; n = 0
    for r in range(3):
        for c in range(6 - (r % 2)):
            x = 612 + c * 50 + (25 if r % 2 else 0); y = 42 + r * 46; orb(L, x, y, 23, cols[(n * 2 + r) % 5]); n += 1
    sparkle(L, 905, 150, 12); sparkle(L, 572, 140, 10)
    img.alpha_composite(L.final(outline=True, px=1.4, shadow_alpha=140))

CARDS = {  # id: (title, genre, sky top, sky bottom, glow colour, art)
    "memory": ("Memory Match", "brain trainer", "#1f5a54", "#10122e", "#34d399", art_memory),
    "merge": ("Number Merge", "puzzle", "#25317f", "#120c3a", "#60a5fa", art_merge),
    "stack": ("Perfect Stack", "timing", "#5a2b6e", "#1a0c36", "#ffa24a", art_stack),
    "whack": ("Whack-a-Mole", "reflex arcade", "#1d6a4a", "#0e1c3a", "#38d9b4", art_whack),
    "fast": ("Fast Fingers", "reflex arcade", "#7a1f4e", "#1a0a33", "#f9738f", art_fast),
    "sort": ("Color Sort", "relaxing puzzle", "#3b2a8a", "#0f1a3f", "#c084fc", art_sort),
    "snake": ("Neon Snake", "arcade", "#0b4a46", "#050c1c", "#58edc4", art_snake),
    "dots": ("Connect the Dots", "puzzle", "#6a1f66", "#101236", "#ff79b2", art_dots),
    "hopper": ("Sky Hopper", "arcade platformer", "#2a62c8", "#4b2a8a", "#9bd8ff", art_hopper),
    "rhythm": ("Rhythm Rush", "timing arcade", "#6a1a78", "#150836", "#fb86d5", art_rhythm),
    "dodge": ("Neon Dodge", "reflex survival", "#0b3a7a", "#1a0a40", "#55f0ed", art_dodge),
    "slide": ("Tile Slide", "puzzle", "#3a4fb0", "#150f46", "#a9b6ff", art_slide),
    "fruit": ("Fruit Catch", "arcade", "#7a3a22", "#1a0c36", "#ffb55f", art_fruit),
    "bubble": ("Bubble Burst", "puzzle arcade", "#5a2a96", "#140a36", "#e58dff", art_bubble),
}

def fit_size(text, maxw=470, start=66):
    size = start
    while font(FONT_BOLD, size).getlength(text) > maxw and size > 30: size -= 2
    return size

def make_card(game, title=True, frame=True):
    show_title = title
    title, genre, top, bot, glow_c, art = CARDS[game]
    seed = sum(ord(c) for c in game)
    img = sky(W, H, hexc(top), hexc(bot), stars=60, seed=seed, glow=(740, 100, 190, hexc(glow_c, 90)))
    glow(img, 250, 100, 150, hexc(glow_c, 36))
    art(img)
    if show_title:
        put_title(img, title, 262, 82, size=fit_size(title))
        subtitle(img, genre, 262, 150)
    return card_frame(img) if frame else img

CARD_FNS = {"gems": gems_card, "runner": runner_card, "forge": forge_card}

def make_tile(game):
    """Small 2:1 picture of the game (no title) for compact lists such as Recently played: assets/lobby/tile_<game>.png (420 x 186)."""
    img = CARD_FNS[game](title=False, frame=False) if game in CARD_FNS else make_card(game, title=False, frame=False)
    return card_frame(img.crop((535, 0, 955, H)), radius=24)

if __name__ == "__main__":
    for name, fn in CARD_FNS.items():
        fn().save(os.path.join(OUT, "wide_card_%s.png" % name)); print("wrote wide_card_%s.png" % name)
    for g in CARDS:
        make_card(g).save(os.path.join(OUT, "wide_card_%s.png" % g)); print("wrote wide_card_%s.png" % g)
    for g in list(CARD_FNS) + list(CARDS):
        make_tile(g).save(os.path.join(OUT, "tile_%s.png" % g))
    print("wrote 17 tiles")
