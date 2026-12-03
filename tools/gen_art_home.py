#!/usr/bin/env python3
"""Draws the Home screen artwork (Fantasy Arcade style), all in code:
  assets/lobby/home_hero.png            960 x 540   the MiniVerse portal scene with the logo
  assets/lobby/concept_shortcut_games|earn|shop.png   360 x 300   big illustrated shortcut tiles (the "earn" one says SPOILS)
  assets/lobby/fantasy_menu_backdrop.png 600 x 1067  the soft night-sky background behind every menu
  assets/ui/logo_wordmark.png            400 x 100   the header logo
Run from the project folder:  python3 tools/gen_art_home.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import art_kit
from art_kit import *
import gen_art_icons as ICONS

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def hires(fn, size):
    """run one of the tab-bar icon drawers at a larger final size (they are drawn 8x supersampled, so this is sharp)"""
    orig = art_kit.Layer.final
    def final(self, outline=True, **k):
        im = self.outlined(**k) if outline else self.img
        return im.resize((size, size), Image.LANCZOS)
    art_kit.Layer.final = final
    try: return fn()
    finally: art_kit.Layer.final = orig

def glow(img, cx, cy, rx, ry, color, blur=0.5):
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(max(rx, ry) * blur)))

def clouds(img, y, color, seed, n=5, scale=1.0):
    rnd = random.Random(seed); g = Image.new("RGBA", img.size, (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    for _ in range(n):
        cx = rnd.uniform(0, img.width); cy = y + rnd.uniform(-25, 25); s = rnd.uniform(70, 130) * scale
        for k in range(5): d.ellipse([cx + k * s * .33 - s * .5, cy - s * .2 - (k % 2) * s * .12, cx + k * s * .33 + s * .5, cy + s * .3], fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(7)))

def sparkles(img, n, seed, rmin=3, rmax=9, region=None):
    rnd = random.Random(seed); L = Layer(img.width, img.height, 2)
    x0, y0, x1, y1 = region or (0, 0, img.width, img.height)
    for _ in range(n): sparkle(L, rnd.uniform(x0, x1), rnd.uniform(y0, y1), rnd.uniform(rmin, rmax), hexc("#fff6d8", rnd.randint(150, 255)))
    img.alpha_composite(L.img.resize(img.size, Image.LANCZOS))

def island(L, cx, cy, w, h=70, seed=1):
    rnd = random.Random(seed)
    L.poly([(cx - w / 2, cy), (cx + w / 2, cy), (cx + w * .36, cy + h * .5), (cx + w * .14, cy + h), (cx - w * .06, cy + h * .62), (cx - w * .3, cy + h * .5)], hexc("#6a4a96"), light=0.1, dark=-0.4)
    L.rrect((cx - w / 2 - 6, cy - 16, cx + w / 2 + 6, cy + 8), 10, hexc("#4cc46a"), light=0.28, dark=-0.2)
    for k in range(6):
        fx = cx - w * .4 + k * w * .16 + rnd.uniform(-5, 5); L.ellipse((fx - 4, cy - 12, fx + 4, cy - 4), rnd.choice([PINK, GOLD, CYAN]), light=0, dark=0)

def tower(L, x, y, w, h, roof, body=hexc("#e8dcff")):
    L.rrect((x - w / 2, y - h, x + w / 2, y), 3, body, light=0.2, dark=-0.25)
    L.poly([(x - w * .68, y - h + 2), (x + w * .68, y - h + 2), (x, y - h - w * 1.15)], roof, light=0.2, dark=-0.25)
    L.rrect((x - w * .13, y - h * .6, x + w * .13, y - h * .3), 2, hexc("#5a3a9a"), light=0, dark=0)

def castle(L, x, y, s=1.0):
    tower(L, x - 34 * s, y, 22 * s, 58 * s, hexc("#ff6fb0")); tower(L, x + 34 * s, y, 22 * s, 66 * s, hexc("#7a5cff"))
    L.rrect((x - 30 * s, y - 40 * s, x + 30 * s, y), 3, hexc("#f4eaff"), light=0.2, dark=-0.2)
    tower(L, x, y - 30 * s, 26 * s, 62 * s, hexc("#ffcf4d"))
    L.rrect((x - 9 * s, y - 24 * s, x + 9 * s, y), 8 * s, hexc("#4a2a8f"), light=0, dark=0)

def crystal_cluster(L, cx, cy, s=1.0, cols=(CYAN, PINK, PURPLE)):
    for i, (dx, hh, c) in enumerate([(-22, 54, cols[0]), (0, 78, cols[1]), (22, 48, cols[2])]):
        L.poly([(cx + dx * s - 12 * s, cy), (cx + dx * s - 8 * s, cy - hh * .7 * s), (cx + dx * s, cy - hh * s), (cx + dx * s + 9 * s, cy - hh * .65 * s), (cx + dx * s + 13 * s, cy)], c, light=0.25, dark=-0.3)

def portal(img, cx, cy, rx=150, ry=190):
    glow(img, cx, cy, rx * 1.7, ry * 1.2, hexc("#7cf3ff", 70)); glow(img, cx, cy, rx * 1.1, ry * 0.9, hexc("#c58bff", 110))
    # swirling void
    void = Image.new("RGBA", img.size, (0, 0, 0, 0)); d = ImageDraw.Draw(void)
    steps = 90
    for i in range(steps):
        t = i / (steps - 1.0); a, b = rx * (0.78 - 0.74 * t), ry * (0.80 - 0.76 * t)
        col = (int(60 + 195 * t ** 1.5), int(40 + 215 * t ** 1.3), int(150 + 105 * t), 255)
        d.ellipse([cx - a, cy - b, cx + a, cy + b], fill=col)
    for k in range(5):
        a0 = k * 72 + 20
        d.arc([cx - rx * .7, cy - ry * .72, cx + rx * .7, cy + ry * .72], a0, a0 + 70, fill=(255, 255, 255, 120), width=5)
        d.arc([cx - rx * .45, cy - ry * .47, cx + rx * .45, cy + ry * .47], a0 + 40, a0 + 110, fill=(255, 220, 255, 140), width=4)
    img.alpha_composite(void)
    # stone ring with gold trim and runes
    ring = Layer(img.width, img.height, 2)
    def f(dr, s):
        dr.ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=255)
        dr.ellipse([(cx - rx * .79) * s, (cy - ry * .81) * s, (cx + rx * .79) * s, (cy + ry * .81) * s], fill=0)
    ring.shape(f, hexc("#8d83c9"), light=0.3, dark=-0.35)
    def g(dr, s):
        dr.ellipse([(cx - rx * .8) * s, (cy - ry * .82) * s, (cx + rx * .8) * s, (cy + ry * .82) * s], fill=255)
        dr.ellipse([(cx - rx * .76) * s, (cy - ry * .78) * s, (cx + rx * .76) * s, (cy + ry * .78) * s], fill=0)
    ring.shape(g, GOLD, light=0.25, dark=-0.15)
    for i in range(12):
        a = math.radians(i * 30 + 15); x = cx + rx * .895 * math.cos(a); y = cy + ry * .905 * math.sin(a)
        ring.poly([(x, y - 10), (x + 6, y), (x, y + 10), (x - 6, y)], CYAN if i % 2 else PINK, light=0.2, dark=-0.1)
    img.alpha_composite(ring.outlined(px=1.2, shadow_alpha=120).resize(img.size, Image.LANCZOS))

def hero():
    W, H = 960, 540
    img = vgrad(W, H, hexc("#241a78"), hexc("#d86ac0")).convert("RGBA")
    # distant sky glow and stars
    glow(img, 480, 470, 520, 160, hexc("#ffc2e8", 130))
    rnd = random.Random(8); o = Ov(img)
    for _ in range(90):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, 330), rnd.choice([0.8, 1.2, 1.8, 2.4]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(110, 230)))
    clouds(img, 410, hexc("#ffffff", 70), 3, 6, 1.3)
    # floating islands with castles and crystals
    far = Layer(W, H, 2); island(far, 130, 330, 190, 80, 1); castle(far, 130, 316, 0.9); island(far, 830, 300, 210, 90, 2); castle(far, 836, 286, 1.0); crystal_cluster(far, 770, 292, 0.8)
    img.alpha_composite(far.final(outline=True, px=1.6, shadow_alpha=100))
    mid = Layer(W, H, 2); island(mid, 270, 450, 150, 60, 3); crystal_cluster(mid, 262, 434, 0.9, (PINK, CYAN, GOLD)); island(mid, 700, 470, 140, 56, 4); crystal_cluster(mid, 706, 454, 0.8, (PURPLE, PINK, CYAN))
    img.alpha_composite(mid.final(outline=True, px=1.6, shadow_alpha=100))
    portal(img, 480, 356, 136, 160)
    # steps and ground
    gr = Layer(W, H, 2)
    gr.ellipse((250, 470, 710, 560), hexc("#3aa85a"), light=0.25, dark=-0.35)
    gr.rrect((372, 486, 588, 506), 6, hexc("#b6a8e6")); gr.rrect((340, 504, 620, 528), 8, hexc("#a094d8")); gr.rrect((310, 524, 650, 552), 10, hexc("#8c80c8"))
    for fx, fy, c in [(280, 500, PINK), (310, 512, GOLD), (660, 506, CYAN), (690, 494, PINK), (334, 494, CYAN)]: gr.ellipse((fx - 6, fy - 6, fx + 6, fy + 6), c, light=0.2, dark=-0.1)
    img.alpha_composite(gr.final(outline=True, px=1.4, shadow_alpha=110))
    sparkles(img, 26, 5, 4, 11)
    # logo
    t = title_text(720, 150, "MiniVerse", 118, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=11)
    img.alpha_composite(t, (120, 18))
    f = font(FONT_BOLD, 26); o = Ov(img)
    o.text((482, 188), "S M A L L   G A M E S .   B I G   F U N .", font=f, fill=(20, 8, 50, 230), anchor="mm"); o.text((480, 186), "S M A L L   G A M E S .   B I G   F U N .", font=f, fill=hexc("#ffe9a8"), anchor="mm")
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, W - 1, H - 1], 26, fill=255)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0)); out.paste(img, (0, 0), m); return out

def shortcut(kind, top, bottom, label, seed=None):
    W, H = 360, 300
    base = vgrad(W, H, hexc(top), hexc(bottom)).convert("RGBA")
    glow(base, 180, 120, 150, 110, hexc("#ffffff", 70))
    # The stars come from the seed. SPOILS keeps the stars it had when it said EARN.
    rnd = random.Random(len(label) if seed is None else seed); o = Ov(base)
    for _ in range(26): x, y, r = rnd.uniform(0, W), rnd.uniform(0, H * .7), rnd.choice([1, 1.5, 2]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(110, 220)))
    icon = hires({"games": ICONS.gamepad, "earn": ICONS.trophy, "shop": ICONS.shop}[kind], 190)
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0)); sh.paste(icon, (85, 22), icon); base.alpha_composite(sh)
    t = title_text(340, 90, label, 54, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ffb43a"), stroke=8); base.alpha_composite(t, (10, 206))
    return card_frame(base, radius=34)

def backdrop():
    W, H = 600, 1067
    img = vgrad(W, H, hexc("#1c1366"), hexc("#07041e")).convert("RGBA")
    glow(img, 120, 160, 260, 200, hexc("#7a4cff", 70)); glow(img, 500, 520, 300, 240, hexc("#ff5fb7", 36)); glow(img, 260, 920, 360, 220, hexc("#4be3ff", 34))
    rnd = random.Random(21); o = Ov(img)
    for _ in range(170):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.choice([0.7, 1.0, 1.4, 2.0]); o.ellipse([x - r, y - r, x + r, y + r], fill=(255, 246, 225, rnd.randint(70, 210)))
    L = Layer(W, H, 2)
    for cx, cy, w in [(90, 300, 150), (500, 640, 190), (60, 860, 170)]:
        island(L, cx, cy, w, 60, int(cx)); 
    big = L.img.resize((W, H), Image.LANCZOS); big.putalpha(big.getchannel("A").point(lambda v: v * 70 // 255)); img.alpha_composite(big)
    sp = Layer(W, H, 2)
    for _ in range(14): sparkle(sp, rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(4, 9), hexc("#fff6d8", 150))
    img.alpha_composite(sp.img.resize((W, H), Image.LANCZOS))
    return img.convert("RGB")

def wordmark():
    img = Image.new("RGBA", (400, 100), (0, 0, 0, 0))
    t = title_text(400, 100, "MiniVerse", 66, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=8); img.alpha_composite(t)
    L = Layer(400, 100, 3); sparkle(L, 376, 22, 11, WHITE); img.alpha_composite(L.final(outline=False)); return img

if __name__ == "__main__":
    hero().save(os.path.join(ROOT, "lobby", "home_hero.png")); print("hero")
    for kind, top, bot, label, seed in [("games", "#6a3fd8", "#2a1470", "GAMES", None), ("earn", "#e08a1f", "#7a2a60", "SPOILS", 4), ("shop", "#1fa0b8", "#2a1a78", "SHOP", None)]:
        shortcut(kind, top, bot, label, seed).save(os.path.join(ROOT, "lobby", "concept_shortcut_%s.png" % kind))
    print("shortcuts")
    backdrop().save(os.path.join(ROOT, "lobby", "fantasy_menu_backdrop.png"), optimize=True); print("backdrop")
    wordmark().save(os.path.join(ROOT, "ui", "logo_wordmark.png")); print("wordmark")
