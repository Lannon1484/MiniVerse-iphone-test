#!/usr/bin/env python3
"""Draws the Settings banner (Fantasy Arcade style): assets/lobby/settings_banner.png  960 x 260.
Run from the project folder:  python3 tools/gen_art_settings.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import *

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "lobby")

def gear(L, cx, cy, r, color, teeth=10):
    for k in range(teeth):
        a = math.radians(k * 360 / teeth); ca, sa = math.cos(a), math.sin(a)
        w = r * .2; px, py = -sa, ca
        pts = [(cx + ca * r * .8 + px * w, cy + sa * r * .8 + py * w), (cx + ca * r * 1.18 + px * w * .75, cy + sa * r * 1.18 + py * w * .75),
               (cx + ca * r * 1.18 - px * w * .75, cy + sa * r * 1.18 - py * w * .75), (cx + ca * r * .8 - px * w, cy + sa * r * .8 - py * w)]
        L.poly(pts, color, light=.25, dark=-.2)
    L.ellipse((cx - r, cy - r, cx + r, cy + r), color, light=.3, dark=-.2)
    L.ellipse((cx - r * .42, cy - r * .42, cx + r * .42, cy + r * .42), hexc("#2a1258"), light=0, dark=0)

def speaker(L, cx, cy, s):
    L.poly([(cx - s * .55, cy - s * .22), (cx - s * .2, cy - s * .22), (cx + s * .2, cy - s * .55), (cx + s * .2, cy + s * .55), (cx - s * .2, cy + s * .22), (cx - s * .55, cy + s * .22)], hexc("#c9c4dd"), light=.3, dark=-.2)
    for i, rr in enumerate((.42, .7)):
        L.shape(lambda d, k, rr=rr: d.arc([(cx + s * .15 - s * rr) * k, (cy - s * rr) * k, (cx + s * .15 + s * rr) * k, (cy + s * rr) * k], -45, 45, fill=255, width=int(s * .1 * k)), CYAN, light=.2, dark=-.1)

def sliders(L, cx, cy, w):
    for i, (dy, pos, c) in enumerate([(-34, .65, PINK), (0, .3, GOLD), (34, .8, GREEN)]):
        y = cy + dy
        L.rrect((cx - w / 2, y - 6, cx + w / 2, y + 6), 6, hexc("#2a1258"), light=0, dark=0)
        L.rrect((cx - w / 2, y - 6, cx - w / 2 + w * pos, y + 6), 6, c, light=.3, dark=-.1)
        L.ellipse((cx - w / 2 + w * pos - 13, y - 13, cx - w / 2 + w * pos + 13, y + 13), hexc("#fff3d1"), light=.2, dark=-.15)

def banner():
    W, H = 960, 260
    img = sky(W, H, hexc("#2b3aa8"), hexc("#150d3c"), stars=60, seed=21, glow=(480, 130, 340, hexc("#6fa8ff", 90)))
    L = Layer(W, H, 3)
    gear(L, 120, 150, 58, hexc("#d9a21f")); gear(L, 205, 82, 34, hexc("#5b8cff"), 8)
    speaker(L, 790, 80, 80)
    sliders(L, 800, 178, 150)
    img.alpha_composite(L.final())
    t = title_text(560, 120, "SETTINGS", 78, fill_top=hexc("#fff3a8"), fill_bottom=hexc("#ff9a3d"), stroke=9); img.alpha_composite(t, (200, 38))
    Ov(img).text((480, 170), "MAKE MINIVERSE YOURS", font=font(FONT_BOLD, 22), fill=hexc("#ffe9b0"), anchor="mm")
    S = Layer(W, H, 2)
    for x, y, r in [(330, 36, 11), (640, 44, 10), (56, 40, 8), (905, 40, 8), (480, 226, 8)]: sparkle(S, x, y, r, hexc("#fff6d8"))
    img.alpha_composite(S.final(outline=False))
    return card_frame(img, radius=26)

if __name__ == "__main__":
    banner().save(os.path.join(ROOT, "settings_banner.png")); print("banner")
