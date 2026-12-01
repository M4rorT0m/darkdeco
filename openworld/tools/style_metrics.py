"""Form metrics for the Dark Deco look, measured on one frame (see openworld/tools/style_gate.py).

Every function takes an sRGB float image (H x W x 3, 0..1) already resized to 1672 x 941 and
returns plain numbers. Pure NumPy, no SciPy, no Godot. Luma is sRGB luma on the gamma values, as
in docs/STYLE_BIBLE.md.
"""
import numpy as np

W, H = 1672, 941
LUMA = np.array([0.2126, 0.7152, 0.0722])


def luma(rgb):
    return rgb @ LUMA


# ---------------------------------------------------------------------------------------------
# colour families (same definition as tools/style_check.py, copied so this module stands alone)

def families(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    neutral = (mx - mn) < 0.035
    teal = ~neutral & (b >= r) & (g >= r - 0.01)
    red = ~neutral & (r > g + 0.04) & (r > b) & ((r - g) > 1.4 * np.maximum(g - b, 0))
    warm = ~neutral & ~red & (r > b + 0.04) & (g > b)
    n = r.size
    return {"teal": 100.0 * teal.sum() / n, "red": 100.0 * red.sum() / n, "warm": 100.0 * warm.sum() / n}


# ---------------------------------------------------------------------------------------------
# helpers

def _box(a, r):
    """Mean over a (2r+1)^2 window, edge padded (summed-area table)."""
    c = np.pad(a, ((r + 1, r), (r + 1, r)), mode="edge").cumsum(0).cumsum(1)
    k = 2 * r + 1
    return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)


def _largest_component(mask):
    """Pixel count of the largest 4-connected True region (run-based union-find)."""
    h, _ = mask.shape
    lab = np.zeros(mask.shape, dtype=np.int32)
    parent = [0]

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    nxt = 1
    for y in range(h):
        row = mask[y]
        if not row.any():
            continue
        idx = np.flatnonzero(np.diff(np.r_[0, row.astype(np.int8), 0]))
        for s, e in zip(idx[::2], idx[1::2]):
            ids = {find(int(i)) for i in np.unique(lab[y - 1, s:e]) if i} if y else set()
            if ids:
                root = min(ids)
                for i in ids:
                    parent[i] = root
            else:
                root = nxt
                parent.append(nxt)
                nxt += 1
            lab[y, s:e] = root
    if nxt == 1:
        return 0
    roots = np.array([find(i) for i in range(nxt)])
    return int(np.bincount(roots[lab[mask]]).max())


def value_grid(L):
    """The 8 x 5 thumbnail value map of STYLE_BIBLE section 3 (mean luma per cell)."""
    return np.array([[L[r * 188:(r + 1) * 188, c * 209:(c + 1) * 209].mean() for c in range(8)] for r in range(5)])


# ---------------------------------------------------------------------------------------------
# the metrics

def measure(rgb):
    """All metrics for one frame. Returns (dict of numbers, 8x5 value grid)."""
    L = luma(rgb)
    m = {}

    # 1. value structure
    nb = L < 0.09
    m["near_black"] = 100 * nb.mean()
    m["near_black_outer"] = 100 * min(nb[:, :418].mean(), nb[:, 1254:].mean())
    m["mid_grey"] = 100 * ((L >= 0.15) & (L < 0.25)).mean()
    m["p95"] = float(np.percentile(L, 95))
    m["median"] = float(np.median(L))
    m["iqr"] = float(np.percentile(L, 75) - np.percentile(L, 25))

    # 2. layering: distinct flat value levels crossed along rows through the middle of the frame.
    #    A plateau is 8+ px with steps < 1/255; levels are counted in 5/255 buckets per row.
    counts = []
    for v in range(150, 800, 10):
        row = L[v] * 255
        flat = np.abs(np.diff(row)) < 1.0
        levels, run = set(), 0
        for i in range(flat.size):
            if flat[i]:
                run += 1
                if run == 8:
                    levels.add(int(row[i] // 5))
            else:
                run = 0
        counts.append(len(levels))
    m["layer_steps"] = float(np.mean(counts))

    # 3. density (section 14 recipe)
    mid = L[:, 418:1254]
    m["edges_per_row"] = float((np.abs(np.diff(mid, axis=1)) * 255 > 6).sum(1).mean())
    tiles = [np.abs(np.diff(L[v:v + 48, u:u + 48], axis=1)).max() * 255 < 3
             for v in range(0, 893, 48) for u in range(0, 1624, 48)]
    m["flat_tiles"] = 100 * float(np.mean(tiles))

    # 4. verticals: structure tensor (9 px window) at strong, coherent edges
    gx = np.zeros_like(L)
    gy = np.zeros_like(L)
    gx[:, 1:-1] = (L[:, 2:] - L[:, :-2]) / 2
    gy[1:-1, :] = (L[2:, :] - L[:-2, :]) / 2
    jxx, jyy, jxy = _box(gx * gx, 4), _box(gy * gy, 4), _box(gx * gy, 4)
    tr = np.maximum(jxx + jyy, 0)
    coh = np.sqrt((jxx - jyy) ** 2 + 4 * jxy ** 2) / np.maximum(tr, 1e-12)
    th = 0.5 * np.degrees(np.arctan2(2 * jxy, jxx - jyy))    # 0 deg = a vertical edge
    energy = np.sqrt(tr) * 255
    sel = (energy > 2.0) & (coh > 0.8)
    nv = sel & (np.abs(th) < 25)                             # near-vertical edges
    w, tilt = energy[nv], th[nv]
    ws = max(w.sum(), 1e-9)
    m["tilted_verticals"] = 100 * float((w * (np.abs(tilt) > 1.5)).sum() / ws)
    if w.sum() > 0:
        u = np.broadcast_to(np.arange(L.shape[1], dtype=np.float64)[None, :], L.shape)[nv]
        mt, mu = (w * tilt).sum() / ws, (w * u).sum() / ws
        su = np.sqrt((w * (u - mu) ** 2).sum() / ws)
        m["vertical_fan"] = float(abs((w * (tilt - mt) * (u - mu)).sum() / ws / max(su, 1e-9)))
    else:
        m["vertical_fan"] = 0.0

    # 5. light floor / top faces
    sm = L[::4, ::4]
    light = sm >= 0.28
    light[: sm.shape[0] // 2] = False
    m["light_floor"] = 100 * _largest_component(light) / sm.size
    m["light_share"] = 100 * (L >= 0.28).mean()

    # 6. thumbnail value map
    g = value_grid(L)
    m["outer_columns"] = 100 * float(np.r_[g[:, 0], g[:, 7]].mean())
    m["edge_cell_max"] = 100 * float(max(g[1:, 0].max(), g[1:, 7].max(), g[4].max()))

    # 7. softness / texture
    lap = np.abs(4 * L[1:-1, 1:-1] - L[:-2, 1:-1] - L[2:, 1:-1] - L[1:-1, :-2] - L[1:-1, 2:]) * 255
    gm = np.hypot(gx, gy)[1:-1, 1:-1] * 255
    flat = gm < 3
    m["flat_laplacian"] = float(lap[flat].mean()) if flat.any() else 0.0
    m["soft_ramps"] = 100 * float(((gm > 0.35) & (gm < 2.0)).mean())

    # 8. colour
    f = families(rgb[::2, ::2])
    m["warm"] = f["warm"]
    m["red_below_mid"] = families(rgb[H // 2:][::2, ::2])["red"]
    return m, g
