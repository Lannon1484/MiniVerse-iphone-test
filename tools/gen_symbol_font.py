#!/usr/bin/env python3
"""Phase 59.4: draws assets/fonts/miniverse_symbols.ttf, the symbols that Godot's built-in font does not have.
Run from the project folder:  python3 tools/gen_symbol_font.py   (standard library only, same file every time)
Every shape is drawn here from scratch, so no other font is copied. To add a symbol, add it to GLYPHS below
and to SYMBOLS in tests/phase_59_4_test.gd. Units: 1000 per em, y points up, symbols are centred on (CX, CY)."""
import math, os, struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fonts", "miniverse_symbols.ttf")
EM, ADVANCE, ASCENT, DESCENT = 1000, 900, 1000, -250
CX, CY = 450, 360

# ---------------------------------------------------------------- shapes: lists of (x, y) around (0, 0)
def circle(r, x=0, y=0, n=40):
    return [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)]

def star(points, outer, inner, x=0, y=0):
    out = []
    for i in range(points * 2):
        r, a = (outer if i % 2 == 0 else inner), math.pi / 2 + math.pi * i / points
        out.append((x + r * math.cos(a), y + r * math.sin(a)))
    return out

def diamond(r, x=0, y=0):
    return [(x, y + r), (x + r, y), (x, y - r), (x - r, y)]

def heart(size, n=56):
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n
        out.append((size / 17 * 16 * math.sin(t) ** 3,
                    size / 17 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 2.5)))
    return out

def scale(shape, k, dx=0, dy=0):
    return [(x * k + dx, y * k + dy) for x, y in shape]

def turn(shape, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [(x * c - y * s, x * s + y * c) for x, y in shape]

def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]

def restart():
    # An open ring, then an arrowhead on its end pointing clockwise.
    outer, inner, start, end = 330, 235, 50, 350
    angles = [math.radians(start + (end - start) * i / 48) for i in range(49)]
    ring = [(outer * math.cos(a), outer * math.sin(a)) for a in angles]
    ring += [(inner * math.cos(a), inner * math.sin(a)) for a in reversed(angles)]
    mid, a = (outer + inner) / 2, math.radians(start)
    x, y = mid * math.cos(a), mid * math.sin(a)
    out, along = (math.cos(a), math.sin(a)), (math.sin(a), -math.cos(a))
    head = [(x + out[0] * 165, y + out[1] * 165), (x - out[0] * 165, y - out[1] * 165),
            (x + along[0] * 250, y + along[1] * 250)]
    return [ring, head]

def moon():
    # The outside of a circle, then back along a second circle shifted to the right.
    r, r2, shift = 350, 290, 170
    px = (r * r - r2 * r2 + shift * shift) / (2 * shift)
    py = math.sqrt(r * r - px * px)
    a, b = math.atan2(py, px), math.atan2(py, px - shift)
    big = [a + (2 * math.pi - 2 * a) * i / 40 for i in range(41)]
    small = [b + (2 * math.pi - 2 * b) * i / 40 for i in range(41)]
    out = [(r * math.cos(t), r * math.sin(t)) for t in big]
    out += [(shift + r2 * math.cos(t), r2 * math.sin(t)) for t in reversed(small[1:-1])]
    return [[(x + 70, y) for x, y in out]]

CROWN = [(-270, -190), (-350, 170), (-170, 0), (0, 290), (170, 0), (350, 170), (270, -190)]
CROWN_HOLE = [(-222, -135), (-268, 62), (-158, -70), (0, 178), (158, -70), (268, 62), (222, -135)]
CROWN_EXTRAS = [rect(-270, -320, 270, -235), circle(50, -350, 200, 20), circle(50, 0, 320, 20), circle(50, 350, 200, 20)]

def hammers():
    solids = []
    for side in (1, -1):
        handle = rect(-38, -400, 38, 300)
        head = [(-190, 170), (190, 170), (190, 350), (-120, 350), (-190, 280)]
        for part in (handle, head):
            solids.append([(x * side, y) for x, y in turn(part, 42)])
    return solids

TICK = [(-350, -20), (-250, 80), (-110, -70), (240, 320), (350, 225), (-105, -290)]
ARROW_UP = [(0, 360), (290, 50), (75, 50), (75, -350), (-75, -350), (-75, 50), (-290, 50)]
PLAY = [(-270, 340), (340, 0), (-270, -340)]

# code point: (name, solid shapes, holes)
GLYPHS = {
    0x2191: ("up arrow", [ARROW_UP], []),
    0x21BB: ("restart", restart(), []),
    0x25B6: ("play", [PLAY], []),
    0x25C0: ("back", [scale(turn(PLAY, 180), 1)], []),
    0x25C6: ("diamond", [diamond(360)], []),
    0x2605: ("star", [star(5, 390, 165, 0, -30)], []),
    0x2606: ("empty star", [star(5, 390, 165, 0, -30)], [star(5, 265, 112, 0, -30)]),
    0x263E: ("moon", moon(), []),
    0x2655: ("empty crown", [CROWN] + CROWN_EXTRAS, [CROWN_HOLE]),
    0x265B: ("crown", [CROWN] + CROWN_EXTRAS, []),
    0x2661: ("empty heart", [heart(370)], [scale(heart(370), 0.74)]),
    0x2665: ("heart", [heart(370)], []),
    0x2692: ("hammers", hammers(), []),
    0x2713: ("tick", [TICK], []),
    0x2726: ("sparkle", [star(4, 400, 120)], []),
    0x2727: ("empty sparkle", [star(4, 400, 135)], [star(4, 235, 80)]),
    0x2728: ("sparkles", [star(4, 300, 85, -80, -60), star(4, 160, 46, 235, 220), star(4, 120, 36, 250, -250)], []),
    0x272A: ("star in a circle", [circle(370)], [star(5, 270, 112, 0, -15)]),
    0x2739: ("burst", [star(12, 390, 225)], []),
    0x273F: ("flower", [circle(150, 235 * math.cos(math.pi / 2 + 2 * math.pi * i / 5),
                               235 * math.sin(math.pi / 2 + 2 * math.pi * i / 5)) for i in range(5)] + [circle(62)], []),
    0x2756: ("four diamonds", [diamond(170, 0, 205), diamond(170, 205, 0), diamond(170, 0, -205), diamond(170, -205, 0)], []),
}

# ---------------------------------------------------------------- TrueType file
def wind(shape, clockwise):
    """Solid shapes run clockwise and holes run the other way, so overlapping solids stay filled."""
    pts = []
    for x, y in shape:
        p = (int(round(x + CX)), int(round(y + CY)))
        if not pts or pts[-1] != p:
            pts.append(p)
    if pts[0] == pts[-1]:
        pts.pop()
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    return pts if (area < 0) == clockwise else pts[::-1]

def glyph_data(contours):
    xs = [x for c in contours for x, _ in c]
    ys = [y for c in contours for _, y in c]
    box = (min(xs), min(ys), max(xs), max(ys))
    data = struct.pack(">5h", len(contours), *box)
    end = -1
    for c in contours:
        end += len(c)
        data += struct.pack(">H", end)
    data += struct.pack(">H", 0) + b"\x01" * len(xs)      # no instructions; every point is on the outline
    for values in (xs, ys):
        last = 0
        for v in values:
            data += struct.pack(">h", v - last)
            last = v
    return data + b"\0" * (-len(data) % 4), box, len(xs)

def checksum(data):
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(">%dI" % (len(data) // 4), data)) & 0xFFFFFFFF

def build():
    codes = sorted(GLYPHS)
    box_outline = [wind(rect(-300, -350, 300, 350), True), wind(rect(-240, -290, 240, 290), False)]
    outlines = [box_outline]                                # glyph 0: the "missing character" box
    for code in codes:
        _, solids, holes = GLYPHS[code]
        outlines.append([wind(s, True) for s in solids] + [wind(h, False) for h in holes])
    glyf, loca, hmtx, boxes, most_points = b"", [0], b"", [], 0
    for contours in outlines:
        data, box, points = glyph_data(contours)
        assert 0 <= box[0] and box[2] <= ADVANCE and DESCENT <= box[1] and box[3] <= ASCENT, box
        glyf += data
        loca.append(len(glyf))
        hmtx += struct.pack(">Hh", ADVANCE, box[0])
        boxes.append(box)
        most_points = max(most_points, points)
    count = len(outlines)
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)

    segments = [(c, c, (i + 1 - c) & 0xFFFF) for i, c in enumerate(codes)] + [(0xFFFF, 0xFFFF, 1)]
    n = len(segments)
    power = int(math.log2(n))
    sub = struct.pack(">4H", n * 2, 2 * 2 ** power, power, n * 2 - 2 * 2 ** power)
    sub += b"".join(struct.pack(">H", s[1]) for s in segments) + struct.pack(">H", 0)
    sub += b"".join(struct.pack(">H", s[0]) for s in segments)
    sub += b"".join(struct.pack(">H", s[2]) for s in segments) + b"\0\0" * n
    cmap = struct.pack(">4HI", 0, 1, 3, 1, 12) + struct.pack(">3H", 4, len(sub) + 6, 0) + sub

    names, text = b"", b""
    entries = [(1, "MiniVerse Symbols"), (2, "Regular"), (3, "MiniVerse Symbols 1.0"), (4, "MiniVerse Symbols"),
               (5, "Version 1.0"), (6, "MiniVerseSymbols-Regular")]
    for name_id, value in entries:
        raw = value.encode("utf-16-be")
        names += struct.pack(">6H", 3, 1, 0x409, name_id, len(raw), len(text))
        text += raw
    name = struct.pack(">3H", 0, len(entries), 6 + len(names)) + names + text

    # Fixed dates keep the file the same every time.
    head = struct.pack(">IIIIHHQQ4hHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, EM, 3600000000, 3600000000,
                       x0, y0, x1, y1, 0, 8, 2, 1, 0)
    hhea = struct.pack(">I3hH3h8hH", 0x10000, ASCENT, DESCENT, 0, ADVANCE, x0,
                       min(ADVANCE - b[2] for b in boxes), x1, 1, 0, 0, 0, 0, 0, 0, 0, count)
    maxp = struct.pack(">I14H", 0x10000, count, most_points, max(len(o) for o in outlines),
                       0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0)
    os2 = struct.pack(">HhHHH", 4, ADVANCE, 400, 5, 0) + struct.pack(">10h", 650, 600, 0, 75, 650, 600, 0, 350, 50, 260)
    os2 += struct.pack(">h", 0) + b"\0" * 10 + struct.pack(">4I", 0, 0, 0, 0) + b"MINI"
    os2 += struct.pack(">3H3h2H", 0x40, codes[0], codes[-1], ASCENT, DESCENT, 0, ASCENT, -DESCENT)
    os2 += struct.pack(">2I2h3H", 1, 0, 500, 700, 0, 32, 0)
    post = struct.pack(">IIhhIIIII", 0x30000, 0, -100, 50, 0, 0, 0, 0, 0)
    assert (len(head), len(hhea), len(maxp), len(os2), len(post)) == (54, 36, 32, 96, 32)

    tables = {b"OS/2": os2, b"cmap": cmap, b"glyf": glyf, b"head": head, b"hhea": hhea, b"hmtx": hmtx,
              b"loca": struct.pack(">%dI" % len(loca), *loca), b"maxp": maxp, b"name": name, b"post": post}
    power = int(math.log2(len(tables)))
    header = struct.pack(">I4H", 0x10000, len(tables), 16 * 2 ** power, power, 16 * len(tables) - 16 * 2 ** power)
    directory, body, offset, head_at = b"", b"", 12 + 16 * len(tables), 0
    for tag in sorted(tables):
        data = tables[tag]
        if tag == b"head":
            head_at = offset + len(body)
        directory += tag + struct.pack(">3I", checksum(data), offset + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    font = bytearray(header + directory + body)
    struct.pack_into(">I", font, head_at + 8, (0xB1B0AFBA - checksum(bytes(font))) & 0xFFFFFFFF)
    return bytes(font)

if __name__ == "__main__":
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    data = build()
    with open(OUT, "wb") as f:
        f.write(data)
    print("wrote %s: %d symbols, %d bytes" % (os.path.basename(OUT), len(GLYPHS), len(data)))
