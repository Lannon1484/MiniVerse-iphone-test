#!/usr/bin/env python3
"""Draws assets/lobby/gameplay_backdrop_<game>.png (560 x 850) for 16 games (Forge Master keeps its own).
Dark, low-contrast scenes so boards and HUD stay readable. No border baked in: ui/fantasy_game_frame.gd draws the gold frame.
Run from the project folder:  python3 tools/gen_art_backdrops.py [game ...]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")
W, H = 560, 850

def blur_add(img, draw_fn, radius):
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); draw_fn(ImageDraw.Draw(g, "RGBA")); img.alpha_composite(g.filter(ImageFilter.GaussianBlur(radius)))

def bokeh(img, n, colors, rmin, rmax, alpha, seed, y0=0, y1=H, blur=2.0):
    rnd = random.Random(seed)
    def f(d):
        for _ in range(n):
            r = rnd.uniform(rmin, rmax); x, y = rnd.uniform(0, W), rnd.uniform(y0, y1); c = rnd.choice(colors)
            d.ellipse([x - r, y - r, x + r, y + r], fill=c[:3] + (rnd.randint(alpha // 2, alpha),))
    blur_add(img, f, blur)

def hills(img, base_y, amp, color, seed, freq=1.0, soft=0):
    rnd = random.Random(seed); ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    pts = [(x, base_y - amp * (0.55 * math.sin(x / 90.0 * freq + ph[0]) + 0.3 * math.sin(x / 41.0 * freq + ph[1]) + 0.15 * math.sin(x / 19.0 * freq + ph[2]))) for x in range(-4, W + 8, 4)]
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(g).polygon(pts + [(W + 8, H + 4), (-4, H + 4)], fill=color)
    if soft: g = g.filter(ImageFilter.GaussianBlur(soft))
    img.alpha_composite(g)

def clouds(img, y, color, seed, n=5, scale=1.0):
    rnd = random.Random(seed)
    def f(d):
        for _ in range(n):
            cx = rnd.uniform(0, W); cy = y + rnd.uniform(-40, 40); s = rnd.uniform(60, 120) * scale
            for k in range(5): d.ellipse([cx + k * s * .35 - s * .5, cy - s * .22 - (k % 2) * s * .1, cx + k * s * .35 + s * .5, cy + s * .3], fill=color)
    blur_add(img, f, 5)

def crystals(img, y, colors, seed, n=10, hmin=60, hmax=190, x0=0, x1=W):
    rnd = random.Random(seed); L = Layer(W, H, 2)
    for _ in range(n):
        cx = rnd.uniform(x0, x1); hh = rnd.uniform(hmin, hmax); ww = hh * rnd.uniform(.22, .38); c = rnd.choice(colors); lean = rnd.uniform(-.25, .25) * hh
        L.poly([(cx - ww, y), (cx - ww * .6, y - hh * .72), (cx + lean, y - hh), (cx + ww * .7, y - hh * .68), (cx + ww, y)], c, light=0.18, dark=-0.35)
        L.poly([(cx + lean, y - hh), (cx + ww * .7, y - hh * .68), (cx + ww, y), (cx + ww * .1, y)], shade(c, -0.2), light=0, dark=-0.15)
    img.alpha_composite(L.img.resize((W, H), Image.LANCZOS))

def beams(img, ox, oy, angles, color, spread=0.07, length=1200):
    def f(d):
        for a in angles:
            r = math.radians(a); d.polygon([(ox, oy), (ox + length * math.cos(r - spread), oy + length * math.sin(r - spread)), (ox + length * math.cos(r + spread), oy + length * math.sin(r + spread))], fill=color)
    blur_add(img, f, 6)

def glow(img, cx, cy, r, color): blur_add(img, lambda d: d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color), r * 0.5)

def vignette(img, strength=150):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).ellipse([-W * .25, -H * .1, W * 1.25, H * 1.1], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(120)); inv = ImageChops.invert(m).point(lambda v: v * strength // 255)
    v = Image.new("RGBA", (W, H), (6, 2, 20, 255)); v.putalpha(inv); img.alpha_composite(v)

def sprinkle(img, n, seed, cols=((255, 240, 200),), rmax=1.8):
    rnd = random.Random(seed); d = Ov(img)
    for _ in range(n):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(.6, rmax); c = rnd.choice(cols); d.ellipse([x - r, y - r, x + r, y + r], fill=c + (rnd.randint(90, 220),))

def dim(img, a=70):
    v = Image.new("RGBA", (W, H), (8, 4, 24, a)); img.alpha_composite(v)

# ---------------------------------------------------------------- themes
def memory():
    im = sky(W, H, hexc("#241a6e"), hexc("#0f0a33"), 90, 1, glow=(430, 130, 190, hexc("#9a7bff", 90)))
    glow(im, 430, 130, 46, hexc("#fff4c8", 210)); im.alpha_composite(Image.new("RGBA", (W, H), (0, 0, 0, 0)))
    d = Ov(im)
    for (cx, cy, r) in [(110, 250, 70), (460, 520, 90), (90, 640, 55)]:
        for k, rr in enumerate((r, r * .78, r * .5)): d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=(190, 160, 255, 70 - k * 15), width=2)
        for i in range(12): a = math.radians(i * 30); d.line([cx + r * math.cos(a), cy + r * math.sin(a), cx + (r + 9) * math.cos(a), cy + (r + 9) * math.sin(a)], fill=(190, 160, 255, 80), width=2)
    hills(im, 780, 60, hexc("#150c3d"), 2); hills(im, 830, 40, hexc("#0e0829"), 3)
    bokeh(im, 18, [hexc("#ffd86b"), hexc("#ff9ad9")], 3, 9, 150, 4, 700, 850); return im

def fast():
    im = vgrad(W, H, hexc("#0c4a6e"), hexc("#08142e")).convert("RGBA")
    d = Ov(im)
    for k, r in enumerate((300, 230, 160, 90)): d.ellipse([430 - r, 150 - r, 430 + r, 150 + r], outline=(120, 240, 255, 60 + k * 14), width=3)
    beams(im, 430, 150, [60, 100, 140, 20], hexc("#7cf3ff", 26), 0.05)
    rnd = random.Random(7)
    for _ in range(26): x, y = rnd.uniform(0, W), rnd.uniform(0, H); l = rnd.uniform(40, 120); d.line([x, y, x - l, y + l * .15], fill=(150, 240, 255, rnd.randint(30, 90)), width=2)
    hills(im, 800, 40, hexc("#07203d"), 4); return im

def whack():
    im = vgrad(W, H, hexc("#2c6bd6"), hexc("#7ed67a")).convert("RGBA"); glow(im, 120, 110, 80, hexc("#fff3a0", 200)); clouds(im, 150, hexc("#ffffff", 130), 5, 4)
    hills(im, 420, 70, hexc("#4fae5a"), 6, 0.8); hills(im, 520, 60, hexc("#3f9a4b"), 7, 1.1); hills(im, 640, 50, hexc("#2f823d"), 8, 1.4); hills(im, 760, 40, hexc("#235f33"), 9, 1.8)
    d = Ov(im)
    for x in (90, 280, 470): d.ellipse([x - 55, 700, x + 55, 740], fill=(50, 28, 20, 160))
    dim(im, 55); return im

def merge():
    im = sky(W, H, hexc("#3a1a78"), hexc("#150a3a"), 40, 9, glow=(280, 420, 280, hexc("#7a4cff", 60))); d = Ov(im)
    f = font(FONT_BOLD, 54); rnd = random.Random(3)
    for i in range(5):
        for j in range(8):
            x, y = 20 + i * 108, 40 + j * 104; d.rounded_rectangle([x, y, x + 92, y + 92], 16, fill=(255, 255, 255, 9), outline=(200, 170, 255, 28), width=2)
            if rnd.random() < .25: d.text((x + 46, y + 46), str(rnd.choice([2, 4, 8, 16, 32])), font=f, fill=(255, 220, 140, 26), anchor="mm")
    return im

def stack():
    im = vgrad(W, H, hexc("#1e1b6e"), hexc("#ff7a59")).convert("RGBA"); glow(im, 280, 560, 200, hexc("#ffd36b", 160)); d = Ov(im); d.ellipse([220, 500, 340, 620], fill=(255, 226, 150, 235))
    clouds(im, 380, hexc("#ff9ad9", 70), 11, 3)
    L = Layer(W, H, 2)
    for x, w_, h_ in [(30, 70, 220), (120, 50, 150), (390, 60, 260), (470, 70, 180)]: L.rrect((x, 800 - h_, x + w_, 860), 4, hexc("#1b0f45"), light=0, dark=0)
    im.alpha_composite(L.img.resize((W, H), Image.LANCZOS)); hills(im, 800, 30, hexc("#120a33"), 12); dim(im, 45); return im

def sort():
    im = vgrad(W, H, hexc("#0e5a6b"), hexc("#0b1a3d")).convert("RGBA"); d = Ov(im)
    for y in (210, 430, 650): d.rectangle([0, y, W, y + 10], fill=(120, 70, 30, 150)); d.rectangle([0, y + 10, W, y + 16], fill=(0, 0, 0, 70))
    bokeh(im, 22, [hexc("#7cf3ff"), hexc("#a6ff9a"), hexc("#ff9ad9")], 10, 34, 70, 13, 0, 850, 6)
    bokeh(im, 40, [hexc("#ffffff")], 2, 7, 120, 14, 0, 850, 1); dim(im, 50); return im

def snake():
    im = vgrad(W, H, hexc("#06231f"), hexc("#02080d")).convert("RGBA"); d = Ov(im)
    for x in range(0, W + 1, 40): d.line([x, 0, x, H], fill=(60, 255, 170, 22), width=1)
    for y in range(0, H + 1, 40): d.line([0, y, W, y], fill=(60, 255, 170, 22), width=1)
    glow(im, 120, 700, 160, hexc("#25e08a", 40)); glow(im, 470, 160, 150, hexc("#2ad4ff", 36)); sprinkle(im, 30, 15, ((120, 255, 200),), 2.2); return im

def dots():
    im = sky(W, H, hexc("#13235c"), hexc("#070b24"), 150, 16, glow=(300, 300, 240, hexc("#4c7bff", 50)))
    rnd = random.Random(17); pts = [(rnd.uniform(30, W - 30), rnd.uniform(40, H - 40)) for _ in range(26)]; d = Ov(im)
    for i, p in enumerate(pts):
        q = pts[(i * 7 + 3) % len(pts)]
        if math.dist(p, q) < 230: d.line([p, q], fill=(160, 200, 255, 38), width=1)
    for p in pts: d.ellipse([p[0] - 3, p[1] - 3, p[0] + 3, p[1] + 3], fill=(220, 235, 255, 150)); d.ellipse([p[0] - 8, p[1] - 8, p[0] + 8, p[1] + 8], outline=(160, 200, 255, 35))
    return im

def hopper():
    im = vgrad(W, H, hexc("#3b6fe0"), hexc("#b58cff")).convert("RGBA"); glow(im, 440, 120, 90, hexc("#fff3c0", 180)); clouds(im, 220, hexc("#ffffff", 120), 18, 4); clouds(im, 520, hexc("#ffffff", 90), 19, 4, 1.2)
    L = Layer(W, H, 2)
    for x, y, w_ in [(60, 330, 150), (360, 560, 170), (150, 700, 130)]:
        L.poly([(x, y), (x + w_, y), (x + w_ * .8, y + 36), (x + w_ * .5, y + 90), (x + w_ * .2, y + 36)], hexc("#5a3a8a"), light=0.1, dark=-0.3); L.rrect((x - 6, y - 12, x + w_ + 6, y + 6), 6, hexc("#4cc46a"), light=0.2, dark=-0.2)
    im.alpha_composite(L.img.resize((W, H), Image.LANCZOS)); dim(im, 60); return im

def rhythm():
    im = vgrad(W, H, hexc("#4a0f6e"), hexc("#12062a")).convert("RGBA")
    beams(im, 140, -20, [75, 95], hexc("#ff6ad5", 40), 0.09); beams(im, 420, -20, [105, 85], hexc("#7cf3ff", 40), 0.09); beams(im, 280, -20, [90], hexc("#ffd86b", 28), 0.06)
    d = Ov(im); rnd = random.Random(21)
    for i in range(14):
        h_ = rnd.randint(40, 190); x = 8 + i * 39; d.rounded_rectangle([x, H - h_, x + 28, H + 6], 5, fill=(255, 106, 213, 52))
    sprinkle(im, 28, 22, ((255, 200, 240),), 2.4); return im

def dodge():
    im = sky(W, H, hexc("#0a1a52"), hexc("#26085a"), 100, 23, glow=(120, 640, 200, hexc("#ff5fb7", 60))); d = Ov(im)
    glow(im, 470, 200, 90, hexc("#4be3ff", 80)); d.ellipse([410, 140, 530, 260], fill=(40, 90, 160, 200)); d.ellipse([410, 140, 530, 260], outline=(120, 230, 255, 120), width=2)
    rnd = random.Random(24)
    for _ in range(22): x, y = rnd.uniform(0, W), rnd.uniform(0, H); l = rnd.uniform(60, 180); d.line([x, y, x + l * .12, y + l], fill=(120, 240, 255, rnd.randint(25, 80)), width=2)
    return im

def slide():
    im = vgrad(W, H, hexc("#1c4fa8"), hexc("#1a0f4d")).convert("RGBA"); L = Layer(W, H, 2); rnd = random.Random(27)
    for _ in range(36):
        cx, cy, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(50, 120); a = rnd.uniform(0, 6.28)
        pts = [(cx + r * math.cos(a + k * 2.1), cy + r * math.sin(a + k * 2.1)) for k in range(3)]
        L.poly(pts, rnd.choice([hexc("#5a8cff"), hexc("#8a6cff"), hexc("#4fd0ff")]), light=0.1, dark=-0.2)
    big = L.img.resize((W, H), Image.LANCZOS); big.putalpha(big.getchannel("A").point(lambda v: v * 34 // 255)); im.alpha_composite(big); sprinkle(im, 40, 28, ((200, 235, 255),), 2.0); dim(im, 30); return im

def fruit():
    im = vgrad(W, H, hexc("#1a1470"), hexc("#2d8a5a")).convert("RGBA"); glow(im, 280, 760, 240, hexc("#ffd86b", 60))
    L = Layer(W, H, 2); rnd = random.Random(30)
    for x in (40, 200, 360, 510):
        L.rrect((x - 9, 600, x + 9, 850), 3, hexc("#3a2418"), light=0, dark=0)
        for _ in range(6): L.ellipse((x - 70 + rnd.uniform(-20, 20), 520 + rnd.uniform(-60, 40), x + 70 + rnd.uniform(-20, 20), 640 + rnd.uniform(-20, 40)), hexc("#1f6b3f"), light=0.15, dark=-0.3)
    im.alpha_composite(L.img.resize((W, H), Image.LANCZOS)); bokeh(im, 40, [hexc("#ffe58a")], 1.5, 4, 220, 31, 300, 850, 1.2); dim(im, 45); return im

def bubble():
    im = vgrad(W, H, hexc("#1560b8"), hexc("#07143a")).convert("RGBA"); beams(im, 200, -40, [80, 100, 120], hexc("#a8f0ff", 22), 0.06)
    d = Ov(im); rnd = random.Random(33)
    for _ in range(24):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(8, 46); d.ellipse([x - r, y - r, x + r, y + r], outline=(190, 240, 255, rnd.randint(40, 90)), width=2); d.ellipse([x - r * .55, y - r * .6, x - r * .2, y - r * .3], fill=(255, 255, 255, 70))
    hills(im, 810, 30, hexc("#082252"), 34); dim(im, 35); return im

def runner():
    im = sky(W, H, hexc("#3b1d7a"), hexc("#12072b"), 80, 36, glow=(280, 240, 220, hexc("#ff6ad5", 90))); d = Ov(im)
    glow(im, 280, 240, 70, hexc("#ffe3f6", 160)); d.ellipse([235, 195, 325, 285], fill=(255, 226, 246, 235))
    vx, vy = 280, 300
    for x in (-380, -160, 60, 280, 500, 720, 940):
        d.line([vx, vy, x, H], fill=(255, 106, 213, 40), width=2)
    for k in range(1, 9):
        y = vy + (H - vy) * (k / 8.0) ** 2; d.line([0, y, W, y], fill=(120, 240, 255, 26), width=1)
    crystals(im, 860, [hexc("#4be3ff"), hexc("#8a6cff")], 37, 5, 80, 200, 0, 90); crystals(im, 860, [hexc("#4be3ff"), hexc("#8a6cff")], 38, 5, 80, 200, 470, 560); dim(im, 40); return im

def gems():
    im = vgrad(W, H, hexc("#2a1060"), hexc("#0c0522")).convert("RGBA")
    glow(im, 90, 790, 190, hexc("#ff5fb7", 80)); glow(im, 480, 760, 200, hexc("#4be3ff", 80)); glow(im, 280, 70, 170, hexc("#a566ff", 70))
    crystals(im, 870, [hexc("#ff5fb7"), hexc("#a566ff"), hexc("#ff9ad9")], 40, 9, 120, 300, 0, 220); crystals(im, 870, [hexc("#4be3ff"), hexc("#4fe08a"), hexc("#7cf3ff")], 41, 8, 90, 260, 360, 560)
    crystals(im, 0, [hexc("#a566ff")], 42, 5, 40, 120, 40, 520)
    sprinkle(im, 60, 43, ((255, 240, 220), (200, 240, 255)), 2.2); dim(im, 30); return im

THEMES = {"memory": memory, "fast": fast, "whack": whack, "merge": merge, "stack": stack, "sort": sort, "snake": snake, "dots": dots,
          "hopper": hopper, "rhythm": rhythm, "dodge": dodge, "slide": slide, "fruit": fruit, "bubble": bubble, "runner": runner, "gems": gems}

if __name__ == "__main__":
    names = sys.argv[1:] or list(THEMES)
    for n in names:
        im = THEMES[n](); vignette(im); im.convert("RGB").save(os.path.join(OUT, "gameplay_backdrop_%s.png" % n), optimize=True); print("wrote", n)
