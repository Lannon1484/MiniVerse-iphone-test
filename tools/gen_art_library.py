#!/usr/bin/env python3
"""Draws the Game Library artwork (Fantasy Arcade style), all in code:
  assets/lobby/library_banner.png   960 x 260   'GAME LIBRARY' header scene (a shelf of glowing game gems)
  assets/lobby/tile_soon.png        420 x 186   'coming soon' teaser tile (same size as the game tiles)
Run from the project folder:  python3 tools/gen_art_library.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")

def glow(img, cx, cy, rx, ry, color, blur=0.5):
    g = Image.new("RGBA", img.size, (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(max(rx, ry) * blur)))

def banner():
    W, H = 960, 260
    img = sky(W, H, hexc("#3a1d86"), hexc("#14093a"), stars=70, seed=11, glow=(480, 150, 330, hexc("#a566ff", 120)))
    # soft purple hills
    L = Layer(W, H, 2)
    L.poly([(0, 220), (140, 170), (300, 210), (480, 160), (660, 205), (820, 165), (960, 200), (960, 260), (0, 260)], hexc("#2a1565"), light=.1, dark=-.2)
    img.alpha_composite(L.final(outline=False))
    # shelf of game cards (tilted gems) on both sides, title in the middle
    cols = [PINK, CYAN, GOLD, GREEN, PURPLE, ORANGE, BLUE, RED]
    rnd = random.Random(4)
    for side, xs in (("l", [60, 150, 240, 330]), ("r", [900, 810, 720, 630])):
        for k, x in enumerate(xs):
            c = cols[(k * 3 + (0 if side == "l" else 4)) % len(cols)]
            y = 150 + (k % 2) * 22 - (3 - k) * 4
            lay = Layer(120, 120, 4); gem(lay, 60, 60, 74, c)
            im = lay.final(); im = im.rotate(rnd.uniform(-14, 14), resample=Image.BICUBIC, expand=False)
            img.alpha_composite(im, (x - 60, y - 30))
    # shelf board
    S = Layer(W, H, 3)
    S.rrect((20, 212, 940, 236), 10, hexc("#8a5a2b"), light=.3, dark=-.25)
    S.rrect((20, 236, 940, 246), 6, hexc("#5a3a1b"), light=.1, dark=-.3)
    img.alpha_composite(S.final())
    t = title_text(640, 120, "GAME LIBRARY", 76, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=9); img.alpha_composite(t, (160, 35))
    o = Ov(img); o.text((480, 168), "COLLECT THEM ALL", font=font(FONT_BOLD, 22), fill=hexc("#ffe9b0"), anchor="mm")
    L = Layer(W, H, 2)
    for x, y, r in [(110, 40, 11), (860, 52, 13), (60, 120, 8), (905, 150, 9), (480, 22, 9)]: sparkle(L, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(L.final(outline=False))
    return card_frame(img, radius=26)

def soon():
    W, H = 420, 186
    img = sky(W, H, hexc("#2b1f5c"), hexc("#150d33"), stars=26, seed=7, glow=(210, 95, 120, hexc("#8a6bff", 90)))
    L = Layer(W, H, 4)
    # padlock
    L.shape(lambda d, k: (d.ellipse([172 * k, 38 * k, 248 * k, 114 * k], fill=255), d.ellipse([186 * k, 52 * k, 234 * k, 100 * k], fill=0)), hexc("#c9c4dd"), light=.3, dark=-.2)
    L.rrect((160, 80, 260, 140), 14, hexc("#8d7bd8"), light=.3, dark=-.25)
    L.ellipse((199, 98, 221, 120), hexc("#2a1258"), light=0, dark=0); L.rrect((205, 110, 215, 130), 4, hexc("#2a1258"), light=0, dark=0)
    for x, y, r in [(70, 50, 9), (350, 40, 11), (330, 140, 7), (90, 140, 7)]: sparkle(L, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(L.final())
    o = Ov(img); o.text((210, 162), "COMING SOON", font=font(FONT_BOLD, 22), fill=hexc("#ffe39c"), anchor="mm")
    return card_frame(img, radius=24)

if __name__ == "__main__":
    banner().save(os.path.join(ROOT, "library_banner.png")); print("banner")
    soon().save(os.path.join(ROOT, "tile_soon.png")); print("soon")
