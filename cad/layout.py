#!/usr/bin/env python3
"""Draws the reader's wiring diagrams from the same numbers as the CAD model.

OpenSCAD echoes the layout (export_layout() in wiring.scad); this script turns it into
  layout.svg            the open reader seen from the back: parts, wires, channels
  perfboard.svg         the perfboard, component side and solder side, every pad and wire
  stack.svg             the layers from the front face to the lid, to scale
and checks the underside wiring: no wire may run over a pad of another net or where there is no
hole (a notch, beyond a board's edge), and no two wires may share a stretch of the grid. Crossings are counted and listed
(enamelled wire may cross).

Usage: python3 layout.py [path/to/openscad] [output dir]
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from html import escape

HERE = os.path.dirname(os.path.abspath(__file__))
OPENSCAD = (sys.argv[1] if len(sys.argv) > 1 else None) or shutil.which("openscad") \
    or "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD"
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "..", "docs", "img")

FONT = "font-family='Helvetica, Arial, sans-serif'"
BOARD_COLORS = {  # perfboard pieces in perfboard.svg: fill, edge and label
    "A": ("#e3c79c", "#8a6a3a"), "B": ("#c6dcb2", "#55743a"), "C": ("#d6cfe6", "#5e5480"),
}
CSS_COLORS = {  # SVG knows these names, but a few are too pale on white
    "white": "#bbbbbb", "lightgray": "#999999", "silver": "#8a8a8a", "gold": "#d4a800",
    "yellowgreen": "#7aa81e", "pink": "#e58fb0",
}


def col(c):
    return CSS_COLORS.get(c, c)


def load():
    with tempfile.TemporaryDirectory() as tmp:
        scad = os.path.join(tmp, "x.scad")
        with open(scad, "w") as f:
            f.write(f"include <{HERE}/wiring.scad>\nexport_layout();\ncube(1);\n")
        r = subprocess.run([OPENSCAD, "-o", os.path.join(tmp, "x.stl"), scad], capture_output=True, text=True)
    m = re.search(r"ECHO: LAYOUT = (\[.*\])", r.stderr + r.stdout)
    if not m:
        sys.exit("layout.py: no LAYOUT echo from OpenSCAD:\n" + r.stderr)
    return {row[0]: row[1:] for row in json.loads(m.group(1))}


# ---------------------------------------------------------------- checks
def holes(L):
    """Every (col, row) with a hole: the holes of all perfboard pieces, minus the notched ones."""
    notched = {tuple(n) for n in L["perf"][3]}
    out = set()
    for _, _, h in L["pieces"][0]:
        if h:
            out |= {(c, r) for c in range(h[0], h[1] + 1) for r in range(h[2], h[3] + 1)}
    return out - notched


def cells(path):
    """Grid cells a Manhattan path runs through, with the direction of travel."""
    out = []
    for (c0, r0), (c1, r1) in zip(path, path[1:]):
        if c0 != c1 and r0 != r1:
            raise ValueError(f"diagonal step {path}")
        dc = (c1 > c0) - (c1 < c0)
        dr = (r1 > r0) - (r1 < r0)
        n = max(abs(c1 - c0), abs(r1 - r0))
        for k in range(n + 1):
            out.append(((c0 + k * dc, r0 + k * dr), "h" if dc else "v"))
    return out


def pad_map(L):
    """(col, row) → (label, net) of every pad something is soldered to."""
    pads = {}
    for c, r, label, kind in L["pins"][0]:
        if not kind.endswith("x"):
            pads[(c, r)] = (label, label if kind != "sd" else "SD " + label)
    for c, r, label, pin in L["landings"][0]:
        pads[(c, r)] = (label, pin)
    row, c0, c1 = L["rail"]
    for c in range(c0, c1 + 1):
        pads.setdefault((c, row), ("GND rail", "GND"))
    return pads


def check_underside(L):
    pads = pad_map(L)
    hs = holes(L)
    problems, crossings = [], []
    for cell, (label, _) in sorted(pads.items()):
        if cell not in hs:
            problems.append(f"pad {label} at {cell} has no hole under it")
    used = {}
    for label, _, path, net in L["under"][0]:
        cs = cells(path)
        ends = {tuple(path[0]), tuple(path[-1])}
        for cell, d in cs:
            if cell not in hs:
                problems.append(f"{label}: runs where there is no hole, at {cell}")
            if cell in pads and cell not in ends and pads[cell][1] != net:
                problems.append(f"{label}: runs over pad {pads[cell][0]} at {cell}")
        for cell, d in {(c, d) for c, d in cs if c not in ends}:
            other = used.get((cell, d))
            if other and other[1] != net:
                problems.append(f"{label} and {other[0]} share {cell}")
        for cell, d in cs:
            o = used.get((cell, "h" if d == "v" else "v"))
            if o and o[1] != net and cell not in ends:
                crossings.append(f"{label} × {o[0]} at {cell}")
        for cell, d in cs:
            used[(cell, d)] = (label, net)
    return problems, crossings


# ---------------------------------------------------------------- drawing helpers
class Svg:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.items = [f"<rect width='{w}' height='{h}' fill='#ffffff'/>"]

    def add(self, s):
        self.items.append(s)

    def rect(self, x, y, w, h, fill, stroke="#333", sw=1, rx=0, opacity=1, dash=None):
        d = f" stroke-dasharray='{dash}'" if dash else ""
        self.add(f"<rect x='{x:.1f}' y='{y:.1f}' width='{w:.1f}' height='{h:.1f}' rx='{rx}' fill='{fill}' "
                 f"stroke='{stroke}' stroke-width='{sw}' opacity='{opacity}'{d}/>")

    def text(self, x, y, s, size=12, anchor="middle", fill="#222", weight="normal", rotate=None, halo=False):
        t = f" transform='rotate({rotate} {x:.1f} {y:.1f})'" if rotate is not None else ""
        if halo:
            t += " stroke='#fffaf0' stroke-width='3' paint-order='stroke'"
        self.add(f"<text x='{x:.1f}' y='{y:.1f}' font-size='{size}' text-anchor='{anchor}' "
                 f"font-weight='{weight}' fill='{fill}'{t}>{escape(s)}</text>")

    def line(self, pts, stroke, sw=2, dash=None, cap="round"):
        d = f" stroke-dasharray='{dash}'" if dash else ""
        p = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
        self.add(f"<polyline points='{p}' fill='none' stroke='{stroke}' stroke-width='{sw}' "
                 f"stroke-linejoin='round' stroke-linecap='{cap}'{d}/>")

    def circle(self, x, y, r, fill, stroke="#333", sw=1):
        self.add(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r}' fill='{fill}' stroke='{stroke}' stroke-width='{sw}'/>")

    def hexagon(self, x, y, r, fill, stroke="#555"):
        import math
        p = " ".join(f"{x + r * math.cos(math.radians(a)):.1f},{y + r * math.sin(math.radians(a)):.1f}" for a in range(0, 360, 60))
        self.add(f"<polygon points='{p}' fill='{fill}' stroke='{stroke}' stroke-width='1'/>")

    def save(self, path, title):
        with open(path, "w") as f:
            f.write(f"<svg xmlns='http://www.w3.org/2000/svg' width='{self.w}' height='{self.h}' "
                    f"viewBox='0 0 {self.w} {self.h}' {FONT}>\n<title>{escape(title)}</title>\n")
            f.write("\n".join(self.items))
            f.write("\n</svg>\n")


# ---------------------------------------------------------------- 1: inside view
def layout_svg(L, path):
    case_w, case_h, case_d, wall, case_r = L["case"]
    S = 7.0                      # px per mm
    ox, oy = 40, 80              # top-left of the case on the page
    legend_x = ox + case_w * S + 40
    W, H = int(legend_x + 340), int(oy + case_h * S + 50)
    g = Svg(W, H)

    def X(x): return ox + x * S              # seen from the back: model X to the right
    def Y(y): return oy + (case_h - y) * S   # model Y up

    def box(x, y, w, h, **kw): g.rect(X(x), Y(y + h), w * S, h * S, **kw)

    g.text(W / 2, 30, "Inside, seen from the back (lid off)", 20, weight="bold")
    g.text(W / 2, 54, "the Waveshare module turned by 180° · grip side (left hand) on the right · "
           "USB-C and microSD at the bottom edge", 13, fill="#555")
    box(0, 0, case_w, case_h, fill="#e9e9e9", stroke="#444", sw=2, rx=case_r * S)
    box(wall, wall, case_w - 2 * wall, case_h - 2 * wall, fill="#f7f7f7", stroke="#999", rx=max(case_r - wall, 0.3) * S)
    mx, my, mw, mh, wx, wy, aw, ah, pocket_x0 = L["module"]
    box(mx, my, mw, mh, fill="#cfe3cf", stroke="#3c6e3c", rx=2)
    g.text(X((pocket_x0 + case_w - wall) / 2), Y(my + mh - 4), "grip", 11, fill="#666")
    g.text(X((pocket_x0 + case_w - wall) / 2), Y(my + mh - 4) + 14, "pocket", 11, fill="#666")
    so_pos, so_r = L["standoffs"]
    for x, y in so_pos:
        g.hexagon(X(x), Y(y), so_r * S, "#c8c8c8")
    cx, cy1, cw_, cd, pl = L["socket"]
    box(cx - cw_ / 2, cy1 - cd, cw_, cd, fill="#ffffff", stroke="#666")
    box(cx - cw_ / 2 + 0.5, cy1, cw_ - 1, pl, fill="#f3f0e0", stroke="#888")

    # perfboard pieces with their notch
    pfx, pfy, pitch, _ = L["perf"]
    for name, (x0, y0, x1, y1), _ in L["pieces"][0]:
        box(x0, y0, x1 - x0, y1 - y0, fill="#d8b98a", stroke="#8a6a3a")
        for x, y in so_pos:
            r = so_r + 0.5
            if y < my + mh / 2 and x + r > x0 and x - r < x1 and y - r < y1:
                box(x - r, y0 - 0.1, 2 * r, y + r - y0 + 0.1, fill="#cfe3cf", stroke="#8a6a3a")
                g.hexagon(X(x), Y(y), so_r * S, "#c8c8c8")
    for c, r in holes(L):
        g.circle(X(pfx + pitch / 2 + c * pitch), Y(pfy + pitch / 2 + r * pitch), 1.3, "#b8946a", stroke="none")
    # Feather, SD, battery
    fx, fy, fw, fl, uw, uo = L["feather"]
    box(fx, fy, fw, fl, fill="#3b5fc0", stroke="#1d3270", rx=3, opacity=0.95)
    box(fx + fw / 2 - uw / 2, fy - uo, uw, 7.5, fill="#c9c9c9", stroke="#666")
    g.text(X(fx + fw / 2), Y(fy + fl / 2), "FeatherS3[D]", 14, weight="bold", fill="#fff")
    g.text(X(fx + fw / 2), Y(fy + fl / 2) + 16, "flat on the perfboard", 11, fill="#fff")
    g.text(X(fx + fw / 2), Y(fy + 2) + 4, "USB-C", 11)
    sx, sy, sw_, sl, sock_w, sock_l = L["sd"]
    box(sx, sy, sw_, sl, fill="#7b3a9a", stroke="#3d1050", rx=2)
    box(sx + sw_ / 2 - sock_w / 2, sy, sock_w, sock_l, fill="#cfcfcf", stroke="#666")
    g.text(X(sx + sw_ / 2), Y(sy + sl) + 13, "microSD (4682)", 11, fill="#fff", weight="bold")
    bx, by, bw, bl, bt = L["battery"]
    box(bx, by, bw, bl, fill="#f2d16b", stroke="#9a7b00", rx=4)
    g.text(X(bx + bw / 2), Y(by + bl / 2), f"LiPo {bt:g} × {bw:g} × {bl:g} mm", 14, weight="bold", fill="#5a4600")
    g.text(X(bx + bw / 2), Y(by + bl / 2) + 18, "1500–2000 mAh, taped to the perfboard", 11, fill="#5a4600")
    g.text(X(bx + bw / 2), Y(by + bl / 2) + 34, "leads at the top-left corner", 11, fill="#5a4600")
    # the boards under the battery, as dashed outlines
    for name, (x0, y0, x1, y1), h in L["pieces"][0]:
        if name == "A":
            continue
        g.rect(X(x0), Y(y1), (x1 - x0) * S, (y1 - y0) * S, "none", stroke=BOARD_COLORS[name][1], sw=1.5, dash="6 4")
        g.text(X((x0 + x1) / 2), Y(y1 - 3), f"board {name}" + ("" if h else " (filler)"), 12,
               fill=BOARD_COLORS[name][1], weight="bold")
    # switches
    sx0, sx1, sww, sby = L["side_buttons"]
    for y, name in zip(sby, ["PREV", "NEXT"]):
        box(sx0, y - sww / 2, sx1 - sx0, sww, fill="#111", stroke="#000")
        g.text(X((sx0 + sx1) / 2) + 4, Y(y), name, 11, weight="bold", fill="#fff", rotate=-90)
    ty0, ty1, tww, tbx = L["top_buttons"]
    for x, name in zip(tbx, ["MENU", "OK", "BACK"]):
        box(x - tww / 2, ty0, tww, ty1 - ty0, fill="#111", stroke="#000")
        g.text(X(x), Y(ty1) - 6, name, 12, weight="bold")
    slx, sb, y1 = L["slide"]
    box(slx - sb[0] / 2, y1 - sb[1], sb[0], sb[1], fill="#222", stroke="#000")
    g.text(X(slx), Y(y1) - 6, "power", 12, weight="bold")
    # pegs
    for x, y, z, d in L["pegs"][0]:
        g.circle(X(x), Y(y), d / 2 * S, "none", stroke="#444", sw=1.5)
        g.add(f"<path d='M{X(x) - 4:.1f},{Y(y) - 4:.1f} L{X(x) + 4:.1f},{Y(y) + 4:.1f} M{X(x) - 4:.1f},{Y(y) + 4:.1f} "
              f"L{X(x) + 4:.1f},{Y(y) - 4:.1f}' stroke='#444' stroke-width='1.5'/>")
    # wires
    for name, c, pts in L["top"][0]:
        g.line([(X(p[0]), Y(p[1])) for p in pts], "#fff", 4.2)
        g.line([(X(p[0]), Y(p[1])) for p in pts], col(c), 2.4)

    # legend
    lx, ly = legend_x, oy + 4
    g.text(lx, ly, "Wires on the component side", 15, anchor="start", weight="bold")
    ly += 10
    groups = [
        ("Display cable (9 wires, Dupont ends cut off)", [w for w in L["top"][0] if w[0].startswith("EPD")]),
        ("PREV / NEXT", [w for w in L["top"][0] if w[0] in ("PREV", "NEXT", "GND PREV–NEXT", "GND side buttons")]),
        ("MENU / OK / BACK", [w for w in L["top"][0] if w[0] in ("MENU", "OK", "BACK", "GND MENU–OK–BACK", "GND top buttons")]),
        ("Power", [w for w in L["top"][0] if w[0].startswith("BAT")]),
    ]
    for title, ws in groups:
        ly += 22
        g.text(lx, ly, title, 13, anchor="start", weight="bold", fill="#333")
        for name, c, _ in ws:
            ly += 18
            g.line([(lx, ly - 4), (lx + 26, ly - 4)], col(c), 3)
            g.text(lx + 34, ly, name, 12, anchor="start")
    ly += 28
    g.circle(lx + 8, ly - 4, 6, "none", stroke="#444", sw=1.5)
    g.text(lx + 22, ly, "peg on the lid: keep free of wires", 12, anchor="start")
    ly += 22
    g.hexagon(lx + 8, ly - 4, 7, "#c8c8c8")
    g.text(lx + 22, ly, "standoff: the lid is screwed to it", 12, anchor="start")
    ly += 22
    g.rect(lx + 1, ly - 11, 14, 10, "#cfe3cf", stroke="#3c6e3c")
    g.text(lx + 22, ly, "module board (turned by 180°)", 12, anchor="start")
    ly += 22
    g.rect(lx + 1, ly - 11, 14, 10, "#ffffff", stroke="#666")
    g.text(lx + 22, ly, "white socket with the cable's plug", 12, anchor="start")
    ly += 8
    notes = [
        "The display cable plugs into the white socket,",
        "bends back over it and runs down to the pads",
        "just above the Feather. Wires from the buttons and",
        "the power switch run left above the battery, then",
        "down the channel left of the Feather (column 1).",
        "Stranded wire 0.08 mm² (28–30 AWG).",
    ]
    for n in notes:
        ly += 17
        g.text(lx, ly, n, 12, anchor="start", fill="#444")
    g.save(path, "Inside view")


# ---------------------------------------------------------------- 2: the perfboard itself
def board_svg(L, path):
    pfx, pfy, pitch, notched = L["perf"]
    notched = {tuple(n) for n in notched}
    hs = holes(L)
    pieces = L["pieces"][0]
    # the panel shows board A and the columns of B that carry wiring
    a = pieces[0][2]
    used = [(p[0], p[1]) for p in L["pins"][0]] + [(l[0], l[1]) for l in L["landings"][0]] \
        + [tuple(q) for w in L["under"][0] for q in w[2]]
    cmin, cmax = a[0], max(c for c, _ in used)
    rmin, rmax = a[2], a[3]
    # pieces without holes (the filler) are drawn too: the panel reaches up to them
    for _, (_, _, _, y1), h in pieces:
        if not h:
            rmax = max(rmax, round((y1 - pfy - pitch / 2) / pitch))
    cols, rows = cmax - cmin + 1, rmax - rmin + 1
    P = 22                       # px per hole
    pw, ph = cols * P, rows * P
    ml, mt = 110, 90             # left margin (labels of column 1), top margin
    W, H = 2 * pw + 2 * ml + 60, ph + mt + 260
    g = Svg(W, H)
    pins = {(p[0], p[1]): (p[2], p[3]) for p in L["pins"][0]}
    lands = {(c, r): (lab, pin) for c, r, lab, pin in L["landings"][0]}
    rail_row, rc0, rc1 = L["rail"]

    def grid(x):            # model X → fractional column
        return (x - pfx - pitch / 2) / pitch

    def gridy(y):
        return (y - pfy - pitch / 2) / pitch

    def panel(x0, mirror, title, sub):
        def X(c): return x0 + ((cmax - c) if mirror else (c - cmin)) * P + P / 2
        def Y(r): return mt + (rmax - r) * P + P / 2
        g.text(x0 + pw / 2, 34, title, 17, weight="bold")
        g.text(x0 + pw / 2, 54, sub, 12, fill="#555")
        # each piece with its real outline (margins included), cut off at the panel's last column
        hi_x, hi_y = pfx + (cmax + 1) * pitch, pfy + (rmax + 1) * pitch
        (so_pos, so_r), my, mh = L["standoffs"], L["module"][1], L["module"][3]
        for name, (bx0, by0, bx1, by1), h in pieces:
            fill, edge = BOARD_COLORS.get(name, BOARD_COLORS["A"])
            xa, xb = sorted([X(grid(bx0)), X(grid(min(bx1, hi_x)))])
            ya, yb = Y(gridy(min(by1, hi_y))), Y(gridy(by0))
            g.rect(xa, ya, xb - xa, yb - ya, fill, stroke=edge, sw=1.5)
            if h:
                g.text((xa + xb) / 2, ya - 6, f"board {name}" + (" (part)" if bx1 > hi_x else ""), 11,
                       fill=edge, weight="bold")
            else:
                g.text((xa + xb) / 2, (ya + yb) / 2 - 2, f"board {name}", 11, fill=edge, weight="bold")
                g.text((xa + xb) / 2, (ya + yb) / 2 + 13, "filler, no holes", 10, fill=edge)
            for x, y in so_pos:     # notch round a bottom standoff
                r = so_r + 0.5
                if y < my + mh / 2 and x + r > bx0 and x - r < bx1 and y - r < by1:
                    na, nb = sorted([X(grid(max(x - r, bx0))), X(grid(min(x + r, bx1)))])
                    g.rect(na, Y(gridy(y + r)), nb - na, Y(gridy(by0)) - Y(gridy(y + r)) + 1, "#ffffff", stroke="none")
        for c, r in hs:
            if cmin <= c <= cmax and rmin <= r <= rmax:
                g.circle(X(c), Y(r), 3.0, "#c8a26a", stroke="#9b7a4a", sw=0.6)
        return X, Y

    def overlay(X, Y, x0, y0, w, h, fill, stroke):
        def px(c): return X(0) + c * (X(1) - X(0))
        def py(r): return Y(0) - r * P
        xa, xb = sorted([px(grid(x0)), px(grid(x0 + w))])
        ya, yb = sorted([py(gridy(y0)), py(gridy(y0 + h))])
        g.rect(xa, ya, xb - xa, yb - ya, fill, stroke=stroke, rx=6, opacity=0.22)

    fx, fy, fw, fl, _, _ = L["feather"]
    sx, sy, sw_, sl, _, _ = L["sd"]
    bx, by, bw, bl, _ = L["battery"]

    # component side (as seen from the back of the reader, lid off)
    X, Y = panel(ml, False, "Component side", "as in the reader, seen from the back (lid off)")
    overlay(X, Y, fx, fy, fw, fl, "#3b5fc0", "#1d3270")
    overlay(X, Y, sx, sy, sw_, sl, "#7b3a9a", "#3d1050")
    bw_ = min(bx + bw, pfx + (cmax + 1) * pitch) - bx
    bl_ = min(by + bl, pfy + (rmax + 1) * pitch) - by
    overlay(X, Y, bx, by, bw_, bl_, "#f2d16b", "#9a7b00")
    g.text(X(grid(fx + fw / 2)), Y(gridy(fy + fl / 2)), "FeatherS3[D]", 14, weight="bold", fill="#1d3270", halo=True)
    g.text(X(grid(sx + sw_ / 2)), Y(1.5), "microSD", 14, weight="bold", fill="#3d1050", halo=True)
    g.text(X(grid(bx + bw_ / 2)), Y(gridy(by + bl_ / 2)), "battery (taped on)", 14, weight="bold", fill="#7a6100", halo=True)
    for (c, r), (lab, kind) in pins.items():
        unused = kind.endswith("x")
        g.circle(X(c), Y(r), 6, "#ffffff" if unused else "#d9b44a", stroke="#999" if unused else "#555")
        if kind.startswith("f16"):
            g.text(X(c) - 10, Y(r) + 4, lab, 10, anchor="end", fill="#888" if unused else "#1d3270", weight="bold", halo=True)
        elif kind.startswith("f12"):
            g.text(X(c) + 10, Y(r) + 4, lab, 10, anchor="start", fill="#888" if unused else "#1d3270", weight="bold", halo=True)
        else:
            g.text(X(c), Y(r) - 10, lab, 9.5, fill="#3d1050", weight="bold", halo=True)
    for c in range(rc0, rc1 + 1):
        g.circle(X(c), Y(rail_row), 5, "#888", stroke="#333")
    g.text(X(rc1) + 12, Y(rail_row) + 4, "GND rail", 10.5, anchor="start", fill="#333", weight="bold", halo=True)
    for (c, r), (lab, pin) in lands.items():
        g.circle(X(c), Y(r), 6.5, "#ffffff", stroke="#c0392b", sw=2)
        if c == cmin:
            g.text(X(c) - 36, Y(r) + 4, lab, 10.5, anchor="end", fill="#c0392b", weight="bold")
        else:
            g.text(X(c) + 4, Y(r) - 10, lab, 10, anchor="start", fill="#c0392b", weight="bold", rotate=-90, halo=True)
    for x, y, z, d in L["pegs"][0]:
        c, r = grid(x), gridy(y)
        if cmin - 0.5 <= c <= cmax + 0.5 and rmin - 0.5 <= r <= rmax + 0.5:
            cx, cy = X(0) + c * (X(1) - X(0)), Y(0) - r * P
            g.circle(cx, cy, d / pitch * P / 2, "none", stroke="#444", sw=1.5)
            g.text(cx, cy + 4, "peg", 9.5, fill="#444", halo=True)
    g.text(ml + pw / 2, mt + ph + 22, "← narrow side            USB-C · microSD (bottom edge)            grip side →", 12, fill="#555")

    # solder side: board turned over about its vertical axis (left and right swap)
    x1 = 2 * ml + pw + 40 - 60
    X, Y = panel(x1, True, "Solder side", "turned over left to right: the narrow side is now on the right")
    for (c, r), (lab, kind) in pins.items():
        if not kind.endswith("x"):
            g.circle(X(c), Y(r), 6, "#d9b44a", stroke="#555")
    for (c, r) in lands:
        g.circle(X(c), Y(r), 6.5, "#ffffff", stroke="#c0392b", sw=2)
    for label, c, pts, net in L["under"][0]:
        if label.endswith("bridge"):
            g.line([(X(p[0]), Y(p[1])) for p in pts], "#8f8f8f", 7)
            continue
        bare = label.startswith("GND rail")
        g.line([(X(p[0]), Y(p[1])) for p in pts], "#fff", 6 if bare else 4.5)
        g.line([(X(p[0]), Y(p[1])) for p in pts], "#777" if bare else col(c), 4 if bare else 2.6)
    for (c, r), (lab, kind) in pins.items():
        if kind.endswith("x"):
            continue
        if kind == "f16":
            g.text(X(c) + 10, Y(r) + 4, lab, 10, anchor="start", fill="#1d3270", weight="bold", halo=True)
        elif kind == "f12":
            g.text(X(c) - 10, Y(r) + 4, lab, 10, anchor="end", fill="#1d3270", weight="bold", halo=True)
        else:
            g.text(X(c), Y(r) + 18, lab, 9.5, fill="#3d1050", weight="bold", halo=True)
    g.text(x1 + pw / 2, mt + ph + 22, "← grip side            USB-C · microSD (bottom edge)            narrow side →", 12, fill="#555")

    # legend under both
    ly = mt + ph + 56
    n_bridges = sum(1 for w in L["under"][0] if w[0].endswith("bridge"))
    items = [("#ffffff", 0, "red ring: landing pad, a wire from outside ends here (component side)"),
             ("#8f8f8f", 7, f"solder bridge underneath: landing pad ↔ Feather pin next to it ({n_bridges}×)"),
             ("#777", 4, "GND rail: bare tinned wire"),
             ("steelblue", 2.6, "enamelled wire 0.2 mm (insulated, may cross)"),
             ("#dddddd", 0, "white pad: Feather pin not soldered into the perfboard (nothing on it)")]
    for i, (c, w, t) in enumerate(items):
        y = ly + i * 22
        if w:
            g.line([(ml, y), (ml + 30, y)], c, w)
        elif c == "#ffffff":
            g.circle(ml + 15, y, 6.5, "#ffffff", stroke="#c0392b", sw=2)
        else:
            g.circle(ml + 15, y, 6, "#ffffff", stroke="#999")
        g.text(ml + 40, y + 4, t, 12.5, anchor="start")
    ly += len(items) * 22 + 14
    g.text(ml, ly, "Order: Feather and SD board flat on (pins through both boards, plastic spacer pulled off), pins trimmed "
           "to ≤ 0.5 mm, then bridges, rail and enamelled wires underneath,", 12, anchor="start", fill="#444")
    g.text(ml, ly + 18, "Kapton over the whole solder side, then the wires from outside on the component side.", 12, anchor="start", fill="#444")
    g.text(ml, ly + 36, "Board A is a whole 5 × 7 cm board; board B, sawn off a second one, carries the battery. The SD header "
           "goes through both and keeps them on one grid.", 12, anchor="start", fill="#444")
    g.save(path, "Perfboard wiring")


# ---------------------------------------------------------------- 3: layer stack
def stack_svg(L, path):
    (front_t, mod_t, back_clear, perf_t, mod_gap, feather_t, usbc_h, lid_t, case_d,
     bat_t, so_h, conn_h, btn_z, sw_t, split_z, sd_t, sd_sock_h, lip_h) = L["stack"]
    Z = 26                       # px per mm (depth)
    top, left = 100, 150
    cw = 140
    gap = 26
    cols = ["Feather (USB-C)", "microSD", "battery", "white socket", "standoff + screw", "buttons"]
    W = left + len(cols) * (cw + gap) + 60
    H = int(top + case_d * Z + 110)
    g = Svg(W, H)
    g.text(W / 2, 30, f"Layer stack: {case_d:.1f} mm from the front face to the back of the lid", 19, weight="bold")
    g.text(W / 2, 52, "front at the bottom, to scale in depth", 12, fill="#555")

    def Y(z): return top + (case_d - z) * Z

    def layer(i, z0, z1, fill, label, light=False):
        x = left + i * (cw + gap)
        g.rect(x, Y(z1), cw, (z1 - z0) * Z, fill, stroke="#333", sw=0.8)
        if (z1 - z0) * Z >= 13:
            g.text(x + cw / 2, (Y(z0) + Y(z1)) / 2 + 4, f"{label} {z1 - z0:.1f}", 11.5,
                   fill="#fff" if not light else "#222")

    mod_z1 = front_t + mod_t
    p0 = mod_z1 + back_clear
    p1 = p0 + perf_t
    for i, name in enumerate(cols):
        x = left + i * (cw + gap)
        g.text(x + cw / 2, top - 10, name, 13, weight="bold")
        layer(i, 0, front_t, "#555", "front")
        layer(i, split_z, case_d, "#888", "lid")
        if name != "buttons":
            layer(i, front_t, mod_z1, "#3c6e3c", "module")
    layer(0, mod_z1, p0, "#cfe3cf", "foam", light=True)
    layer(0, p0, p1, "#d8b98a", "perfboard", light=True)
    layer(0, p1 + mod_gap, p1 + mod_gap + feather_t, "#3b5fc0", "Feather")
    layer(0, p1 + mod_gap + feather_t, p1 + mod_gap + feather_t + usbc_h, "#aaaaaa", "USB-C")
    layer(1, mod_z1, p0, "#cfe3cf", "foam", light=True)
    layer(1, p0, p1, "#d8b98a", "perfboard", light=True)
    layer(1, p1 + mod_gap, p1 + mod_gap + sd_t, "#7b3a9a", "SD board")
    layer(1, p1 + mod_gap + sd_t, p1 + mod_gap + sd_t + sd_sock_h, "#aaaaaa", "socket")
    layer(2, mod_z1, p0, "#cfe3cf", "foam", light=True)
    layer(2, p0, p1, "#d8b98a", "perfboard", light=True)
    layer(2, p1, p1 + bat_t, "#f2d16b", "LiPo", light=True)
    layer(3, mod_z1, mod_z1 + conn_h, "#ffffff", "socket", light=True)
    layer(3, mod_z1 + conn_h + 0.4, mod_z1 + conn_h + 1.6, "#e58fb0", "cable", light=True)
    layer(4, mod_z1, mod_z1 + so_h, "#c8c8c8", "standoff", light=True)
    layer(4, mod_z1 + so_h + 0.2, split_z, "#999999", "lid tube")
    layer(5, btn_z - sw_t / 2, btn_z + sw_t / 2, "#111", "3×6 switch")
    for z in range(0, int(case_d) + 1):
        g.line([(left - 30, Y(z)), (left - 22, Y(z))], "#555", 1)
        g.text(left - 36, Y(z) + 4, f"{z}", 11, anchor="end", fill="#555")
    g.line([(left - 22, Y(0)), (left - 22, Y(case_d))], "#555", 1)
    g.text(left - 60, Y(case_d / 2), "mm", 12, fill="#555", rotate=-90)
    ly = Y(0) + 34
    g.text(left, ly, "The battery sets the depth, the USB-C receptacle is just below it. The perfboard lies between the "
           "standoffs, so they cost no depth.", 12, anchor="start", fill="#444")
    g.text(left, ly + 18, "The buttons sit beside the module board (grip pocket, top margin), down at the module's level.",
           12, anchor="start", fill="#444")
    g.save(path, "Layer stack")


def main():
    L = load()
    problems, crossings = check_underside(L)
    for p in problems:
        print("WIRING:", p)
    for c in crossings:
        print("crossing:", c)
    print(f"layout: underside {len(L['under'][0])} wires, {len(crossings)} crossing(s), {len(problems)} problem(s)")
    os.makedirs(OUT, exist_ok=True)
    layout_svg(L, os.path.join(OUT, "layout.svg"))
    board_svg(L, os.path.join(OUT, "perfboard.svg"))
    stack_svg(L, os.path.join(OUT, "stack.svg"))
    print("layout: wrote layout.svg, perfboard.svg, stack.svg to", os.path.relpath(OUT))
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
