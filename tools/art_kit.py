"""Tiny supersampled drawing kit for the Fantasy Arcade art pass (Pillow only).
Everything is drawn at SS x the final size and shrunk with LANCZOS, so edges are smooth.
Shapes are filled with a vertical gradient and can get a dark outline + soft shadow (readable on any background)."""
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

def hexc(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)
CREAM, GOLD, GOLD_D, GOLD_L = hexc("#fff3d1"), hexc("#ffcf4d"), hexc("#d98a1f"), hexc("#fff0a0")
PLUM, PLUM_D, PLUM_M = hexc("#2a1258"), hexc("#160a33"), hexc("#4a2a8f")
PINK, CYAN, GREEN, PURPLE, ORANGE, RED, BLUE = hexc("#ff5fb7"), hexc("#4be3ff"), hexc("#4fe08a"), hexc("#a566ff"), hexc("#ff9a3d"), hexc("#ff5b5b"), hexc("#5b8cff")
WHITE = (255, 255, 255, 255)
FONT_BOLD = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
FONT_MED = "/usr/share/fonts/truetype/google-fonts/Poppins-Medium.ttf"

def shade(c, f):
    """f>0 lightens toward white, f<0 darkens toward black"""
    if f >= 0: return tuple(int(v + (255 - v) * f) for v in c[:3]) + (c[3],)
    return tuple(int(v * (1 + f)) for v in c[:3]) + (c[3],)

def vgrad(w, h, top, bottom):
    g = Image.new("RGBA", (1, h))
    for y in range(h):
        t = y / max(1, h - 1); g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(4)))
    return g.resize((w, h))

class Layer:
    """A transparent canvas. Draw shapes with .fill(mask_fn, color) (gradient from shade(color,.25) to shade(color,-.2))."""
    def __init__(self, w, h, ss=4):
        self.w, self.h, self.ss = w, h, ss
        self.img = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    def s(self, v): return v * self.ss
    def mask(self, fn):
        m = Image.new("L", self.img.size, 0); d = ImageDraw.Draw(m); fn(d, self.ss); return m
    def paint(self, m, top, bottom=None):
        bottom = bottom or top
        bbox = m.getbbox()
        if not bbox: return
        g = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        band = vgrad(bbox[2] - bbox[0], bbox[3] - bbox[1], top, bottom)
        g.paste(band, (bbox[0], bbox[1]))
        g.putalpha(ImageChops.multiply(g.getchannel("A"), m))
        self.img.alpha_composite(g)
    def shape(self, fn, color, light=0.28, dark=-0.22):
        m = self.mask(fn); self.paint(m, shade(color, light), shade(color, dark)); return m
    def poly(self, pts, color, **k): return self.shape(lambda d, s: d.polygon([(x * s, y * s) for x, y in pts], fill=255), color, **k)
    def rrect(self, box, r, color, **k): return self.shape(lambda d, s: d.rounded_rectangle([v * s for v in box], r * s, fill=255), color, **k)
    def ellipse(self, box, color, **k): return self.shape(lambda d, s: d.ellipse([v * s for v in box], fill=255), color, **k)
    def line(self, pts, width, color, **k):
        def f(d, s):
            d.line([(x * s, y * s) for x, y in pts], fill=255, width=int(width * s), joint="curve")
            for x, y in (pts[0], pts[-1]): d.ellipse([(x - width / 2) * s, (y - width / 2) * s, (x + width / 2) * s, (y + width / 2) * s], fill=255)
        return self.shape(f, color, **k)
    def sheen(self, m, alpha=70):
        """soft white highlight over the upper-left of a shape"""
        bbox = m.getbbox()
        if not bbox: return
        hl = Image.new("L", self.img.size, 0); d = ImageDraw.Draw(hl)
        w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
        d.ellipse([bbox[0] - w * .2, bbox[1] - h * .55, bbox[0] + w * .85, bbox[1] + h * .35], fill=alpha)
        hl = ImageChops.multiply(hl, m); g = Image.new("RGBA", self.img.size, (255, 255, 255, 0)); g.putalpha(hl); self.img.alpha_composite(g)
    def outlined(self, px=1.6, color=PLUM, shadow=(0, 2.0), shadow_alpha=110, blur=1.5):
        """returns a new image with dark outline + soft drop shadow around everything drawn so far"""
        a = self.img.getchannel("A"); k = int(px * self.ss) * 2 + 1
        ol = a.filter(ImageFilter.MaxFilter(k if k % 2 else k + 1))
        out = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        sh = Image.new("RGBA", self.img.size, (0, 0, 0, 0)); sh.putalpha(ol.point(lambda v: v * shadow_alpha // 255))
        sh = sh.filter(ImageFilter.GaussianBlur(blur * self.ss)); out.alpha_composite(sh, (int(shadow[0] * self.ss), int(shadow[1] * self.ss)))
        o = Image.new("RGBA", self.img.size, color); o.putalpha(ol); out.alpha_composite(o); out.alpha_composite(self.img)
        return out
    def final(self, outline=True, **k):
        im = self.outlined(**k) if outline else self.img
        return im.resize((self.w, self.h), Image.LANCZOS)

def star_points(cx, cy, r_out, r_in, n=5, rot=-90):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in; a = math.radians(rot + i * 180.0 / n); pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts

def sparkle(layer, cx, cy, r, color=WHITE):
    pts = []
    for i in range(8):
        rr = r if i % 2 == 0 else r * 0.22; a = math.radians(-90 + i * 45); pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    layer.poly(pts, color, light=0, dark=0)

class Ov:
    """ImageDraw for RGBA images that BLENDS translucent shapes (plain ImageDraw on RGBA replaces the pixels instead)."""
    def __init__(self, im): self.im = im
    def __getattr__(self, name):
        def call(*a, **k):
            layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0)); getattr(ImageDraw.Draw(layer), name)(*a, **k); self.im.alpha_composite(layer)
        return call

def font(path, size): return ImageFont.truetype(path, int(size))

def title_text(w, h, text, size, ss=3, fill_top=GOLD_L, fill_bottom=GOLD_D, outline=PLUM_D, rim=PLUM, stroke=7):
    """Big fantasy title: gradient fill, dark outline, soft shadow. Returns an RGBA image of w x h (text centred)."""
    f = font(FONT_BOLD, size * ss)
    W, H = w * ss, h * ss
    m = Image.new("L", (W, H), 0); d = ImageDraw.Draw(m)
    d.text((W / 2, H / 2), text, font=f, fill=255, anchor="mm")
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    st = m.filter(ImageFilter.MaxFilter(stroke * ss // 2 * 2 + 1))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0)); sh.putalpha(st.point(lambda v: v * 150 // 255)); sh = sh.filter(ImageFilter.GaussianBlur(3 * ss))
    out.alpha_composite(sh, (0, 3 * ss))
    o = Image.new("RGBA", (W, H), outline); o.putalpha(st); out.alpha_composite(o)
    st2 = m.filter(ImageFilter.MaxFilter(max(3, (stroke - 4) * ss // 2 * 2 + 1)))
    r = Image.new("RGBA", (W, H), GOLD_D); r.putalpha(st2); out.alpha_composite(r)
    bb = m.getbbox()
    if bb:
        band = vgrad(W, bb[3] - bb[1], fill_top, fill_bottom); g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); g.paste(band, (0, bb[1])); g.putalpha(ImageChops.multiply(g.getchannel("A"), m)); out.alpha_composite(g)
    return out.resize((w, h), Image.LANCZOS)

def gem(layer, cx, cy, size, color, outline=True):
    """Faceted square gem (like the Gem Blocks cells). Drawn straight onto a Layer."""
    h = size / 2.0; r = size * 0.22
    layer.rrect((cx - h, cy - h, cx + h, cy + h), r, shade(color, -0.35), light=0, dark=0)
    i = size * 0.10
    box = (cx - h + i, cy - h + i, cx + h - i, cy + h - i)
    layer.rrect(box, r * 0.7, color, light=0.35, dark=-0.12)
    q = size * 0.30
    layer.poly([(cx - h + i * 1.4, cy - h + i * 1.4), (cx + h - i * 1.4, cy - h + i * 1.4), (cx + q, cy - q), (cx - q, cy - q)], shade(color, 0.45), light=0.1, dark=0)
    layer.poly([(cx - h + i * 1.4, cy - h + i * 1.4), (cx - q, cy - q), (cx - q, cy + q), (cx - h + i * 1.4, cy + h - i * 1.4)], shade(color, 0.18), light=0.05, dark=0)
    layer.poly([(cx + h - i * 1.4, cy - h + i * 1.4), (cx + q, cy - q), (cx + q, cy + q), (cx + h - i * 1.4, cy + h - i * 1.4)], shade(color, -0.25), light=0, dark=-0.05)
    layer.rrect((cx - q, cy - q, cx + q, cy + q), r * 0.35, color, light=0.2, dark=-0.1)
    sparkle(layer, cx - h * 0.42, cy - h * 0.42, size * 0.13)

def card_frame(img, ss_scale=1, radius=26):
    """gold double border with rounded corners; clips the image to the rounded rectangle"""
    w, h = img.size
    m = Image.new("L", (w * 3, h * 3), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, w * 3 - 1, h * 3 - 1], radius * 3, fill=255)
    m = m.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0)); out.paste(img.convert("RGBA"), (0, 0), m)
    big = Image.new("RGBA", (w * 3, h * 3), (0, 0, 0, 0)); bd = ImageDraw.Draw(big)
    bd.rounded_rectangle([0, 0, w * 3 - 1, h * 3 - 1], radius * 3, outline=GOLD_D, width=18)
    bd.rounded_rectangle([9, 9, w * 3 - 10, h * 3 - 10], radius * 3 - 9, outline=GOLD_L, width=12)
    bd.rounded_rectangle([21, 21, w * 3 - 22, h * 3 - 22], radius * 3 - 21, outline=hexc("#2a1258", 170), width=9)
    out.alpha_composite(big.resize((w, h), Image.LANCZOS)); return out

def sky(w, h, top, bottom, stars=60, seed=1, glow=None):
    """night-sky gradient with stars and an optional soft glow (cx, cy, radius, color)"""
    rnd = random.Random(seed)
    im = vgrad(w, h, top, bottom).convert("RGBA")
    if glow:
        gx, gy, gr, gc = glow; g = Image.new("RGBA", (w, h), (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse([gx - gr, gy - gr, gx + gr, gy + gr], fill=gc)
        im.alpha_composite(g.filter(ImageFilter.GaussianBlur(gr * 0.5)))
    d = Ov(im)
    for _ in range(stars):
        x, y, r = rnd.uniform(0, w), rnd.uniform(0, h), rnd.choice([0.8, 1.0, 1.4, 2.0]); a = rnd.randint(110, 230)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 245, 220, a))
    return im
