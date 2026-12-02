#!/usr/bin/env python3
"""Collision check for the perfboard variant (see ../check.py): renders the intersection of every printed part
with every electronics stand-in, of the printed parts with each other and of
the stand-ins with each other and reports overlaps that
have real volume. Faces that merely touch (no volume) are ignored.

Usage: python3 check.py [path/to/openscad]
"""
import itertools
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
OPENSCAD = (sys.argv[1] if len(sys.argv) > 1 else None) or shutil.which("openscad") \
    or "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD"
PARTS = ["tub", "lid"]
DUMMIES = ["module_dummy", "perf_dummy", "feather_dummy", "sd_dummy", "battery_dummy", "buttons_dummy", "slide_dummy", "caps_placed"]
# Wires and the flex cable bend, so they are only checked against the printed parts.
FLEX = ["top_wires"]
# Room needed while assembling: the caps go into the empty tub from inside, so their way in
# must be free of the tub (it does not matter for the lid or the electronics, which come later).
ASSEMBLY = [("tub", "caps_insertion")]
MIN_VOLUME = 0.01  # mm³; less is touching faces / rounding noise  # mm; thinner overlaps are touching faces / rounding noise

HEADER = "".join(f"use <{HERE}/{f}>\n" for f in ("tub.scad", "lid.scad", "buttons.scad")) \
    + f"include <{HERE}/common.scad>\n"


def read_stl(path):
    """Triangles of an ASCII or binary STL, vertices rounded so shared corners match."""
    import struct
    data = open(path, "rb").read()
    tris = []
    if data[:5] == b"solid":
        cur = []
        for line in data.decode().splitlines():
            line = line.strip()
            if line.startswith("vertex"):
                cur.append(tuple(round(float(v), 4) for v in line.split()[1:]))
                if len(cur) == 3:
                    tris.append(cur)
                    cur = []
    else:
        for i in range(struct.unpack("<I", data[80:84])[0]):
            v = struct.unpack("<12f", data[84 + i * 50:84 + i * 50 + 48])
            tris.append([tuple(round(x, 4) for x in v[k:k + 3]) for k in (3, 6, 9)])
    return tris


def pieces(tris):
    """Separate solids: triangles that share vertices belong together. Bounding box of each."""
    parent = {}

    def find(a):
        while parent.setdefault(a, a) != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for t in tris:
        for v in t[1:]:
            parent[find(v)] = find(t[0])
    boxes = {}
    for t in tris:
        k = find(t[0])
        lo, hi, vol = boxes.get(k, ([1e9] * 3, [-1e9] * 3, 0.0))
        for v in t:
            lo = [min(a, b) for a, b in zip(lo, v)]
            hi = [max(a, b) for a, b in zip(hi, v)]
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = t
        vol += (ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)) / 6
        boxes[k] = (lo, hi, vol)
    return [(lo, hi, abs(vol)) for lo, hi, vol in boxes.values()]


def overlap(a, b, tmp):
    scad = os.path.join(tmp, "t.scad")
    stl = os.path.join(tmp, "t.stl")
    with open(scad, "w") as f:
        f.write(HEADER + f"intersection() {{ {a}(); {b}(); }}\n")
    if os.path.exists(stl):
        os.remove(stl)
    r = subprocess.run([OPENSCAD, "--backend=manifold", "-o", stl, scad], capture_output=True, text=True)
    if "empty" in r.stderr or not os.path.exists(stl):
        return None
    # judge every separate piece by its volume: faces that merely touch give pieces without
    # thickness, and their combined bounding box would look like a real overlap
    real = [(lo, hi) for lo, hi, vol in pieces(read_stl(stl)) if vol >= MIN_VOLUME]
    if not real:
        return None
    lo = [min(b[0][i] for b in real) for i in range(3)]
    hi = [max(b[1][i] for b in real) for i in range(3)]
    return lo, hi


def main():
    pairs = ASSEMBLY + [(p, d) for p in PARTS for d in DUMMIES + FLEX] + list(itertools.combinations(PARTS, 2)) \
        + list(itertools.combinations(DUMMIES, 2))
    bad = 0
    with tempfile.TemporaryDirectory() as tmp:
        for a, b in pairs:
            box = overlap(a, b, tmp)
            if box:
                bad += 1
                lo, hi = box
                print(f"COLLISION {a} × {b}: x {lo[0]:.2f}..{hi[0]:.2f}  y {lo[1]:.2f}..{hi[1]:.2f}  z {lo[2]:.2f}..{hi[2]:.2f}")
    # each printed part must be one piece: a loose island would print floating in the air
    for part in ("tub", "lid"):
        stl = os.path.join(HERE, "stl", part + ".stl")
        if os.path.exists(stl):
            n = len(pieces(read_stl(stl)))
            if n != 1:
                bad += 1
                print(f"PIECES {part}.stl: {n} separate solids, expected 1")
    print("check: no collisions" if not bad else f"check: {bad} problem(s)")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
