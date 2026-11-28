#!/usr/bin/env python3
"""Corner test sky generator: writes cornertest/regions/sky.gd.

The sky is a closed 8-sided room (walls at 6000 m, floor in the deep fog, lid). The north wall
carries scene 1's traced cloud rings unchanged; everywhere else the streaks are continued with a
field defined per view direction (field.py), posterized into the same five tones and traced into
rings per wall, in each wall's own planar pixel space (1 px = 6 m, like scene 1's backdrop).
"""
import base64
import gzip
import re
import sys

import contourpy
import numpy as np
from matplotlib.path import Path

import field
import skylib

OUT = r'C:/code/darkdeco/cornertest/regions/sky.gd'
TEMPLATE = 'sky_template.gd'
NF = 8
HALF = 1000.0 * np.tan(np.pi / NF)      # facet half width in px (414.2)
WIN = (256.5, 675.5, -0.5, 135.0)       # scene 1's traced window on the north wall (u0, u1, v0, v1)
C_EDGE = np.cos(np.pi / NF)


D0 = np.radians(15.5)                  # the ramp is planar within this azimuth of N / E / S / W
D1 = np.pi / 4
C45 = np.cos(D0) - np.sin(D0) * (D1 - D0) * 0.5


def c_of(az):
    """row scale of the tone ramp per azimuth: cos (planar rows) near the four cardinal
    directions, a smooth dip to C45 at the diagonals."""
    d = np.abs((az + np.pi / 4) % (np.pi / 2) - np.pi / 4)
    t = np.clip((d - D0) / (D1 - D0), 0, 1)
    p0 = np.cos(D0)
    m0 = -np.sin(D0) * (D1 - D0)
    herm = (2 * t**3 - 3 * t**2 + 1) * p0 + (t**3 - 2 * t**2 + t) * m0 + (-2 * t**3 + 3 * t**2) * C45
    return np.where(d <= D0, np.cos(np.minimum(d, D0)), herm)


def facet_dirs(f, a, h):
    """facet px (a to the right from the wall's middle, h = planar row) -> az, tan(elev), v_eq"""
    da = np.arctan(a / 1000.0)
    az = f * 2 * np.pi / NF + da
    tane = (440.0 - h) / 1000.0 * np.cos(da)
    veq = 440.0 - 1000.0 * tane / c_of(az)
    return az, tane, veq


def dp_closed(p, tol):
    """Douglas-Peucker on a closed ring (first point not repeated)."""
    n = len(p)
    if n < 8:
        return p
    # split at the two extreme points
    i0 = int(np.argmin(p[:, 0]))
    i1 = int(np.argmax(p[:, 0]))
    if i0 == i1:
        return p
    q = np.roll(p, -i0, axis=0)
    k = (i1 - i0) % n
    a = dp_open(np.vstack([q[:k + 1]]), tol)
    b = dp_open(np.vstack([q[k:], q[:1]]), tol)
    return np.vstack([a[:-1], b[:-1]])


def dp_open(p, tol):
    keep = np.zeros(len(p), bool)
    keep[0] = keep[-1] = True
    stack = [(0, len(p) - 1)]
    while stack:
        i, j = stack.pop()
        if j <= i + 1:
            continue
        seg = p[j] - p[i]
        L = np.hypot(*seg)
        r = p[i + 1:j] - p[i]
        if L < 1e-9:
            d = np.hypot(r[:, 0], r[:, 1])
        else:
            d = np.abs(r[:, 0] * seg[1] - r[:, 1] * seg[0]) / L
        k = int(np.argmax(d))
        if d[k] > tol:
            m = i + 1 + k
            keep[m] = True
            stack.append((i, m))
            stack.append((m, j))
    return p[keep]


QUANT = 4.0          # stored coordinate steps per px
STATS = {'dropped': 0, 'split': 0}


def first_fault(p):
    """None if the ring is simple, else (i, j, X): edges i and j (i < j, not adjacent) meet at X."""
    n = len(p)
    a = p
    b = np.roll(p, -1, axis=0)
    d = b - a
    for i in range(n - 2):
        js = np.arange(i + 2, n if i > 0 else n - 1)
        if len(js) == 0:
            continue
        c = a[js]
        e = d[js]
        den = d[i, 0] * e[:, 1] - d[i, 1] * e[:, 0]
        w = c - a[i]
        t_num = w[:, 0] * e[:, 1] - w[:, 1] * e[:, 0]
        u_num = w[:, 0] * d[i, 1] - w[:, 1] * d[i, 0]
        ok = np.abs(den) > 1e-12
        t = np.where(ok, t_num / np.where(ok, den, 1), -1)
        u = np.where(ok, u_num / np.where(ok, den, 1), -1)
        hit = ok & (t >= 0) & (t <= 1) & (u >= 0) & (u <= 1)
        if np.any(hit):
            k = int(np.argmax(hit))
            return i, int(js[k]), a[i] + d[i] * t[k]
        par = ~ok & (np.abs(t_num) < 1e-12)
        if np.any(par):
            L = d[i] @ d[i]
            s0 = (w @ d[i]) / L
            s1 = ((w + e) @ d[i]) / L
            hit = par & (np.maximum(s0, s1) >= 0) & (np.minimum(s0, s1) <= 1)
            if np.any(hit):
                k = int(np.argmax(hit))
                return i, int(js[k]), a[js[k]].copy()
    return None


def split_simple(p, depth=0):
    """split a ring at self contacts into simple rings (same fill)"""
    keep = np.any(p != np.roll(p, 1, axis=0), axis=1)
    p = p[keep]
    if len(p) < 3 or abs(area(p)) < 0.05:
        return []
    f = first_fault(p)
    if f is None:
        return [p]
    if depth > 60:
        return []
    i, j, X = f
    A = np.vstack([X[None, :], p[i + 1:j + 1]])
    B = np.vstack([X[None, :], p[j + 1:], p[:i + 1]])
    return split_simple(A, depth + 1) + split_simple(B, depth + 1)


def area(p):
    return 0.5 * float(np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]))


def trace(S, xs, ys, tol, min_area):
    """S on nodes (ys, xs) in tone units -> rings [(tone, layer, pts)] in painter's order."""
    S = np.clip(S, -0.5, 4.5)
    eps = 0.02
    xp = np.concatenate([[xs[0] - eps], xs, [xs[-1] + eps]])
    yp = np.concatenate([[ys[0] - eps], ys, [ys[-1] + eps]])
    Z = np.full((len(yp), len(xp)), -3.0)
    Z[1:-1, 1:-1] = S
    cg = contourpy.contour_generator(x=xp, y=yp, z=Z, line_type=contourpy.LineType.Separate)
    rings = []
    for k in range(1, 5):
        for line in cg.lines(k - 0.5):
            if len(line) < 4 or not np.allclose(line[0], line[-1]):
                continue
            p = line[:-1]
            a = area(p)
            if abs(a) < min_area:
                continue
            tone = k if a > 0 else k - 1
            rings.append([tone, 0, p])
    # containment depth
    paths = [Path(r[2]) for r in rings]
    bb = np.array([[r[2][:, 0].min(), r[2][:, 0].max(), r[2][:, 1].min(), r[2][:, 1].max()] for r in rings]) if rings else np.zeros((0, 4))
    for j, r in enumerate(rings):
        pj = r[2]
        q = pj[int(np.argmax(np.minimum(np.minimum(pj[:, 0] - xs[0], xs[-1] - pj[:, 0]), np.minimum(pj[:, 1] - ys[0], ys[-1] - pj[:, 1]))))]
        cand = np.nonzero((bb[:, 0] <= q[0]) & (bb[:, 1] >= q[0]) & (bb[:, 2] <= q[1]) & (bb[:, 3] >= q[1]))[0]
        depth = 0
        aj = abs(area(r[2]))
        for i in cand:
            if i == j or abs(area(rings[i][2])) <= aj:
                continue
            if paths[i].contains_point(q):
                depth += 1
        r[1] = depth
    out = []
    for tone, layer, p0 in rings:
        p = dp_closed(p0, tol)
        p = np.round(p * QUANT) / QUANT
        parts = split_simple(p)
        if len(parts) != 1:
            STATS['split'] += 1
        for q in parts:
            if abs(area(q)) >= min(min_area * 0.5, 1.0):
                out.append((tone, layer, q))
    out.sort(key=lambda r: r[1])
    return out


SS = 2                                   # window raster: samples per px
FAR = r'C:/code/darkdeco/cornertest/regions/far_city.gd'


def blur(a, sigma):
    """gaussian blur with edge replication (numpy only)"""
    pad = int(3 * sigma) + 1
    p = np.pad(a, pad, mode='edge')
    k = np.exp(-0.5 * (np.arange(-pad, pad + 1) / sigma) ** 2)
    k /= k.sum()
    p = np.apply_along_axis(lambda r: np.convolve(r, k, mode='same'), 1, p)
    p = np.apply_along_axis(lambda r: np.convolve(r, k, mode='same'), 0, p)
    return p[pad:-pad, pad:-pad]


def tower_mask(shape):
    """where scene 1's towers (and the two buildings at the window's sides) cover the traced
    window: there the trace is an inpaint with ghosts of the towers in it"""
    txt = open(FAR, encoding='utf-8').read()
    blk = re.search(r'const SHAPES := \{\n(.*?)\n\}\n', txt, re.S).group(1)
    us = 256.0 + (np.arange(shape[1]) + 0.5) / SS
    vs = 0.0 + (np.arange(shape[0]) + 0.5) / SS
    U, V = np.meshgrid(us, vs)
    pts = np.stack([U.ravel(), V.ravel()], 1)
    M = np.zeros(len(pts), bool)
    for line in blk.split('\n'):
        m = re.match(r'\t"(\w+)": \{.*"t": ([0-9.]+).*"px": \[([^\]]*)\]', line)
        if not m or float(m.group(2)) <= 0.45:
            continue
        p = np.array([float(x) for x in m.group(3).split(',')]).reshape(-1, 2)
        if p[:, 1].min() > 140 or p[:, 0].max() < 250 or p[:, 0].min() > 680:
            continue
        M |= Path(p).contains_points(pts)
    M = M.reshape(shape)
    M |= (U < 281.0) | (U > 652.0)
    for _ in range(3 * SS):                # dilate 3 px
        M2 = M.copy()
        M2[1:] |= M[:-1]
        M2[:-1] |= M[1:]
        M2[:, 1:] |= M[:, :-1]
        M2[:, :-1] |= M[:, 1:]
        M = M2
    return M


def depth_in(M):
    """steps (4-neighbour) from each masked sample to the nearest unmasked one"""
    d = np.zeros(M.shape, int)
    cur = M.copy()
    k = 0
    while cur.any() and k < 400:
        k += 1
        e = cur.copy()
        e[1:] &= cur[:-1]
        e[:-1] &= cur[1:]
        e[:, 1:] &= cur[:, :-1]
        e[:, :-1] &= cur[:, 1:]
        d[cur & ~e] = k
        cur = e
    d[cur] = k + 1
    return d


def window_field(old_rings):
    """Scene 1's traced tone map as a smooth field (tone units) on a SS x grid over the window,
    with the towers' ghosts taken out: under the towers the streaks are carried across (Laplace
    fill from both sides), and deep under the broad ones replaced by the round field."""
    T = skylib.raster_old(old_rings, ss=SS).astype(float)
    S = blur(T, 0.45 * SS)
    M = tower_mask(S.shape)
    us = 256.0 + (np.arange(S.shape[1]) + 0.5) / SS
    vs = 0.0 + (np.arange(S.shape[0]) + 0.5) / SS
    U, V = np.meshgrid(us, vs)
    az = np.arctan((U - 530.0) / 1000.0)
    G = np.clip(field.tone_field(az, (440.0 - V) / 1000.0 * np.cos(az), V), -0.5, 4.5)
    # seamless fill: under the towers the round field G, shifted by a smooth offset that makes it
    # meet the traced map at the towers' outlines (the offset = S - G carried inward)
    D = S - G
    D[M] = blur(D * ~M, 8.0 * SS)[M] / np.maximum(blur((~M).astype(float), 8.0 * SS)[M], 1e-3)
    for _ in range(4000):
        P = np.pad(D, 1, mode='edge')
        avg = 0.25 * (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:])
        D[M] = avg[M]
    R = G + D
    # scene 1's trace stops dead at row 135: let the streaks run out just above it instead
    return R - 7.0 * field.smooth(V, 121.0, 135.0)


def window_blend(S, A, H, W):
    """north wall: scene 1's (cleaned) map inside its window, blended into the round field outside"""
    u = A + 530.0
    u0, u1, v0, v1 = 256.0, 676.0, 0.0, 135.0
    x = np.clip((u - u0) * SS - 0.5, 0, W.shape[1] - 1.001)
    y = np.clip((H - v0) * SS - 0.5, 0, W.shape[0] - 1.001)
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx = x - x0
    fy = y - y0
    ext = (W[y0, x0] * (1 - fx) + W[y0, x0 + 1] * fx) * (1 - fy) + (W[y0 + 1, x0] * (1 - fx) + W[y0 + 1, x0 + 1] * fx) * fy
    ext = np.where(H > v1, -0.5, ext)
    dx = np.maximum(np.maximum(u0 - u, u - u1), 0)
    dy = np.maximum(np.maximum(v0 - H, H - v1), 0)
    w = field.smooth(np.hypot(dx, dy), 0.0, 45.0)
    return ext * (1 - w) + S * w


def pack(rings):
    vals = []
    for tone, layer, p in rings:
        vals += [tone, layer, len(p)]
        vals += [int(v) for v in np.round(p * QUANT).astype(int).ravel()]
    raw = np.array(vals, dtype='<i2').tobytes()
    return base64.b64encode(gzip.compress(raw, 9, mtime=0)).decode('ascii'), len(raw)


def main():
    tv, tones, old_rings = skylib.load_old()
    W = window_field(old_rings)
    rects = []      # (facet, a0, a1, h0, h1, step, tol, min_area)
    m = HALF + 2.0
    for f in range(NF):
        fine = f in (0, 1, 2, 3)       # the walls the rail camera sees (north .. south-east)
        tol = 0.4 if fine else 0.6
        rects.append((f, -m, m, -130.0, 192.0, 0.5 if f == 0 else 1.0, 0.3 if f == 0 else tol, 3.0))
        rects.append((f, -m, m, -1500.0, -129.0, 2.0, 1.0, 40.0))
    blobs = []
    total = 0
    nr = 0
    for (f, a0, a1, h0, h1, step, tol, mina) in rects:
        xs = np.arange(a0, a1 + 1e-6, step)
        ys = np.arange(h0, h1 + 1e-6, step)
        if xs[-1] < a1 - 1e-6:
            xs = np.append(xs, a1)
        if ys[-1] < h1 - 1e-6:
            ys = np.append(ys, h1)
        A, H = np.meshgrid(xs, ys)
        az, tane, veq = facet_dirs(f, A, H)
        S = field.tone_field(az, tane, veq)
        if f == 0:
            S = window_blend(S, A, H, W)
        rings = trace(S, xs, ys, tol, mina)
        nv = sum(len(r[2]) for r in rings)
        total += nv
        nr += len(rings)
        s, rawlen = pack(rings)
        blobs.append((f, s))
        print('facet %d rect a %.0f..%.0f h %.0f..%.0f: %d rings, %d vertices, max layer %d, %d bytes b64' % (
            f, a0, a1, h0, h1, len(rings), nv, max([r[1] for r in rings] + [0]), len(s)), flush=True)
    print('TOTAL rings %d vertices %d, split %d' % (nr, total, STATS['split']))
    src = open(skylib.SRC, encoding='utf-8').read()
    data = re.search(r'(## Row stops \(concept v\).*?)## Cloud rings in painter', src, re.S).group(1)
    gen = 'const CLOUDS := [\n' + ''.join('\t[%d, "%s"],\n' % (f, s) for f, s in blobs) + ']\n'
    tpl = open(TEMPLATE, encoding='utf-8').read()
    out = tpl.replace('#@OLD_DATA@', data.rstrip() + '\n').replace('#@GEN_DATA@', gen)
    open(OUT, 'w', encoding='utf-8', newline='\n').write(out)
    print('wrote', OUT, len(out), 'bytes')


if __name__ == '__main__':
    main()
