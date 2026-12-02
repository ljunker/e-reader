#!/usr/bin/env python3
"""Printability check for the exported STLs, in their print orientation.

Slices a part into print layers, rasters each layer and looks at every connected area of
a layer: how much of it rests on the layer below.
  - nothing: the area starts in the air (a part that floats, or a lid without its plate)
  - only a small share: the area hangs on a thin remainder (a screw tube held by a thin ring
    round a counterbore, a cap flange standing on a small nub)
Ordinary overhangs and bridges rest on most of their area and pass. Only numpy is needed.

Usage: python3 printcheck.py part.stl [...]      exit code 1 if a part fails
"""
import struct
import sys

import numpy as np

LAYER = 0.2          # mm, layer height
RES = 0.1            # mm, raster cell
MIN_SHARE = 0.5      # an area must rest on at least this share of itself
MIN_AREA = 0.5       # mm²; smaller areas are slicing noise


def read_stl(path):
    data = open(path, "rb").read()
    if data[:5] == b"solid" and b"facet" in data[:400]:
        v = [list(map(float, l.split()[1:])) for l in data.decode().splitlines() if l.strip().startswith("vertex")]
        return np.array(v, dtype=float).reshape(-1, 3, 3)
    n = struct.unpack("<I", data[80:84])[0]
    a = np.frombuffer(data[84:84 + n * 50], dtype=np.dtype([("n", "<3f4"), ("v", "<9f4"), ("a", "<u2")]))
    return a["v"].astype(float).reshape(-1, 3, 3)


def section(tris, z):
    """Segments where the plane at height z cuts the mesh: array (M, 2, 2)."""
    zs = tris[:, :, 2]
    hit = (zs.min(1) < z) & (zs.max(1) > z)
    t = tris[hit]
    segs = []
    for a, b in ((0, 1), (1, 2), (2, 0)):
        pa, pb = t[:, a], t[:, b]
        cross = (pa[:, 2] - z) * (pb[:, 2] - z) < 0
        f = np.where(cross, (z - pa[:, 2]) / np.where(cross, pb[:, 2] - pa[:, 2], 1), np.nan)
        segs.append(pa[:, :2] + f[:, None] * (pb[:, :2] - pa[:, :2]))
    pts = np.stack(segs, 1)                       # (M, 3, 2), one of the three is nan
    ok = ~np.isnan(pts[:, :, 0])
    out = np.array([p[k] for p, k in zip(pts, ok) if k.sum() == 2])
    return out.reshape(-1, 2, 2)


def raster(segs, x0, y0, nx, ny):
    """Even-odd fill of the section on a grid of nx × ny cells (cell centres)."""
    mask = np.zeros((ny, nx), dtype=bool)
    if len(segs) == 0:
        return mask
    ys = y0 + (np.arange(ny) + 0.5) * RES + 1e-4
    (ax, ay), (bx, by) = segs[:, 0].T, segs[:, 1].T
    lo, hi = np.minimum(ay, by), np.maximum(ay, by)
    for j, y in enumerate(ys):
        m = (lo <= y) & (hi > y)
        if not m.any():
            continue
        xs = np.sort(ax[m] + (y - ay[m]) * (bx[m] - ax[m]) / (by[m] - ay[m]))
        for xa, xb in zip(xs[0::2], xs[1::2]):
            i0 = int(np.ceil((xa - x0) / RES - 0.5))
            i1 = int(np.floor((xb - x0) / RES - 0.5))
            if i1 >= i0:
                mask[j, max(i0, 0):min(i1 + 1, nx)] = True
    return mask


def regions(mask):
    """Connected areas of a layer (4-neighbour, by runs): list of lists of (row, c0, c1)."""
    runs = []
    for j, row in enumerate(mask):
        d = np.diff(np.concatenate(([0], row.view(np.int8), [0])))
        for a, b in zip(np.where(d == 1)[0], np.where(d == -1)[0]):
            runs.append((j, a, b))
    parent = list(range(len(runs)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    by_row = {}
    for k, (j, a, b) in enumerate(runs):
        by_row.setdefault(j, []).append(k)
    for k, (j, a, b) in enumerate(runs):
        for m in by_row.get(j - 1, []):
            _, c, d = runs[m]
            if c < b and a < d:
                parent[find(k)] = find(m)
    groups = {}
    for k in range(len(runs)):
        groups.setdefault(find(k), []).append(runs[k])
    return list(groups.values())


def check(path):
    tris = read_stl(path)
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    x0, y0 = lo[0] - 1, lo[1] - 1
    nx, ny = int((hi[0] - lo[0] + 2) / RES) + 1, int((hi[1] - lo[1] + 2) / RES) + 1
    problems = []
    prev = None
    n_layers = int(np.ceil((hi[2] - lo[2]) / LAYER))
    if lo[2] > 1e-3:
        problems.append(f"lowest point at z = {lo[2]:.2f}, not on the bed")
    for n in range(n_layers):
        z = lo[2] + (n + 0.5) * LAYER + 0.0137      # off the usual vertex heights
        mask = raster(section(tris, z), x0, y0, nx, ny)
        if prev is not None:
            cum = np.concatenate([np.zeros((ny, 1), dtype=int), np.cumsum(prev, 1)], 1)
            for reg in regions(mask):
                area = sum(b - a for _, a, b in reg) * RES * RES
                if area < MIN_AREA:
                    continue
                rest = sum(cum[j, b] - cum[j, a] for j, a, b in reg) * RES * RES
                if rest < MIN_SHARE * area:
                    js = [j for j, _, _ in reg]
                    xs = [a for _, a, _ in reg] + [b for _, _, b in reg]
                    where = (f"x {x0 + min(xs) * RES:.1f}..{x0 + max(xs) * RES:.1f}  "
                             f"y {y0 + min(js) * RES:.1f}..{y0 + (max(js) + 1) * RES:.1f}")
                    what = "starts in the air" if rest == 0 else f"rests on only {rest / area:.0%} of itself"
                    problems.append(f"layer {n} (z {z - 0.0137:.1f}): {area:.1f} mm² {what}, {where}")
        prev = mask
    return problems


def main():
    bad = 0
    for path in sys.argv[1:]:
        problems = check(path)
        name = path.rsplit("/", 1)[-1]
        for p in problems:
            print(f"PRINT {name}: {p}")
        print(f"printcheck: {name}: {'ok' if not problems else f'{len(problems)} problem(s)'}")
        bad += len(problems)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
