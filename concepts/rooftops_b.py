"""Rooftops concept "b": the setback terrace.

A snowy terrace walkway runs along a tower's setback in the right half, receding gently toward
a lit elevator house 46 m away; the tower rises out of frame with fins and lit slits. The left
half opens onto the canyon and the super-red sky: layered deco towers in teal haze, a dirigible
moored at a far mast, a second skywalk crossing far away. Dark near slabs crop both edges.

Painted with tools/layerkit.py (flat layers at discrete depths; painted colors are final screen
colors, fog weight 0). Every element has a depth; receding parts (the terrace deck, its railings,
the podium face, the tower facade) carry per-vertex depths (dv) on one vertical or horizontal
world plane. Run:  python concepts/rooftops_b.py  -> concepts/rooftops_b.png + rooftops_b.json
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, r"C:/code/darkdeco/tools")
from layerkit import (Kit, V, U, VREL, UREL, radial, linear, PAL, mul, mix, hexc, rgb, W, H,  # noqa: E402
                      ellipse_pts)

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_PNG = os.path.join(HERE, "rooftops_b.png")
OUT_JSON = os.path.join(HERE, "rooftops_b.json")


def pj(x, y, z):
    """world -> screen px (the game camera: (0, 5.2, 0) looking -Z, f 1000, pp (530, 440))"""
    d = -z
    return (530.0 + 1000.0 * x / d, 440.0 - 1000.0 * (y - 5.2) / d)


def row(y, d):
    return 440.0 - 1000.0 * (y - 5.2) / d


def col(x, d):
    return 530.0 + 1000.0 * x / d


# =============================================================================================
# terrace geometry (world, deck plane y = 0). The walkway runs along the tower's facade and
# recedes gently to the left (46 deg off the view axis), from d ~31 (under the right slab) to
# the elevator house at d 46.5.
# =============================================================================================
THETA = math.radians(46.0)
FD = np.array([-math.sin(THETA), -math.cos(THETA)])          # along the facade, away (x, z)
NR = np.array([FD[1], -FD[0]])
NR = -NR if NR[1] < 0 else NR                                 # facade -> camera side
F0 = np.array([(1478 - 530) * 34.0 / 1000.0, -34.0])          # facade base at the slab edge: u 1478, d 34
WALK = 4.5                                                    # walkway width (m)
S_NEAR = -6.0                                                 # hidden under the right slab
D_LIFT = 46.5                                                 # elevator house front face (frontal)


def fac(s):
    return F0 + s * FD


def par(s):
    return F0 + s * FD + WALK * NR


def mid(s, k=0.5):
    return F0 + s * FD + WALK * k * NR


def sp(xz, y):
    return pj(xz[0], y, xz[1])


def dd(xz):
    return float(-xz[1])


def s_at_u(line, u, y=0.0):
    lo, hi = -40.0, 80.0
    for _ in range(80):
        m = (lo + hi) / 2
        if sp(line(m), y)[0] > u:
            lo = m
        else:
            hi = m
    return (lo + hi) / 2


def s_at_d(line, d):
    lo, hi = -40.0, 80.0
    for _ in range(80):
        m = (lo + hi) / 2
        if dd(line(m)) < d:
            lo = m
        else:
            hi = m
    return (lo + hi) / 2


S_CORNER = s_at_u(fac, 1262)                 # the tower's left corner (d ~38)
S_END_P = s_at_d(par, D_LIFT)                # the walkway meets the elevator house
S_END_F = s_at_d(fac, D_LIFT)


def vquad(line, s0, s1, y0, y1):
    """a vertical band on a receding line: screen polygon + per-vertex depths"""
    pts = [sp(line(s0), y1), sp(line(s1), y1), sp(line(s1), y0), sp(line(s0), y0)]
    dv = [dd(line(s0)), dd(line(s1)), dd(line(s1)), dd(line(s0))]
    return pts, dv


def add_vband(kit, line, s0, s1, y0, y1, fill, *, z, name="", **kw):
    pts, dv = vquad(line, s0, s1, y0, y1)
    return kit.add(pts, sum(dv) / 4.0, fill, z=z, dv=dv, name=name, **kw)


# =============================================================================================
# palette (final screen colors; the painting's measured palette + the agreed super-red sky)
# =============================================================================================
SKY = [(-300, "#2c0f13"), (0, "#3a1418"), (70, "#481a1f"), (140, "#5a1e24"), (210, "#6c2126"), (270, "#7a2328"),
       (320, "#8a282c"), (365, "#9a2c2e"), (405, "#a9322f"), (440, "#b83a34"), (470, "#c4483a"), (520, "#c4483a"),
       (600, "#b83a34"), (800, "#9a2c2e")]
TIP = "#4d3035"
WARM0, WARM1 = PAL["warm"]
SNOW_SH, SNOW_MID0, SNOW_MID1, SNOW_LIT = "#4a5c63", "#6b7f86", "#8c9ea3", "#aab8bb"
SNOW_PINK0, SNOW_PINK1 = "#7d6a72", "#9c8890"
SNOW_AMB0, SNOW_AMB1 = "#8a6a52", "#b88a62"


# =============================================================================================
# sky
# =============================================================================================
def sky(kit):
    kit.sky(SKY)
    # painted clouds like the painting's: thick torn tongues rising to the right, lobed edges,
    # flat color a step darker than the sky behind them; a ragged dark mass high up, thinner
    # and sparser toward the hot horizon band
    C = [
        # (v, u0, u1, thick, color, seed, slope, strokes, rag, head)
        (-30, -320, 820, 110, "#2c0f13", 3, -0.07, 11, 0.7, 0.6),
        (-20, 640, 1520, 96, "#2e1014", 4, -0.05, 10, 0.7, 0.55),
        (64, -200, 330, 40, "#32121a", 5, -0.12, 5, 0.65, 0.7),
        (100, 260, 760, 44, "#3c151b", 6, -0.11, 5, 0.7, 0.65),
        (92, 800, 1400, 40, "#38141a", 17, -0.09, 5, 0.7, 0.6),
        (168, 60, 520, 30, "#4b1a20", 7, -0.15, 4, 0.7, 0.7),
        (190, 600, 1180, 30, "#521c22", 8, -0.1, 4, 0.65, 0.6),
        (236, -80, 300, 20, "#5e2026", 9, -0.16, 3, 0.65, 0.7),
        (262, 380, 760, 18, "#652228", 10, -0.12, 3, 0.6, 0.65),
        (300, 880, 1250, 15, "#6e2529", 15, -0.1, 2, 0.6, 0.6),
        (318, 170, 470, 12, "#76272b", 11, -0.12, 2, 0.55, 0.7),
        (350, 640, 960, 9, "#84292d", 12, -0.09, 2, 0.5, 0.6),
        (380, 260, 520, 6, "#93302f", 13, -0.07, 1, 0.45, 0.6),
        (404, 760, 950, 5, "#a03331", 14, -0.05, 1, 0.45, 0.6),
    ]
    for i, (v, u0, u1, th, c, sd, sl, st, rag, head) in enumerate(C):
        kit.cloud(v, u0, u1, th, c, seed=sd, slope=sl, strokes=st, rag=rag, head=head, name="cloud_%d" % i)


# =============================================================================================
# far city (d 3200 .. 800): skyline sinking under the horizon, slender deco towers in the red
# =============================================================================================
def deco_tower(kit, cu, w, top, d, body, *, kind="zig", tip=TIP, tip_to=None, name="tower", lit=None, needle=None):
    """a far deco tower centered at column cu, shaft width w px, shaft top row `top`"""
    u0, u1 = cu - w / 2.0, cu + w / 2.0
    tt = top + 18 if tip_to is None else tip_to
    if kind == "zig":          # ziggurat crown: four setbacks + needle
        k = w / 40.0
        t = kit.tower(u0, u1, top, d, body, crown=[(5 * k, 9 * k), (4 * k, 8 * k), (4 * k, 7 * k), (3 * k, 6 * k)],
                      spire=needle or (30 * k, 2.4 * k, "needle"), tip=tip, tip_to=tt,
                      fins=[(cu - 1.2 * k, cu + 1.2 * k, 1.12)], facet=(cu + w * 0.18, 0.93), name=name)
    elif kind == "wing":       # core + two lower wings + stepped spire
        k = w / 40.0
        wing = [(s[0], mul(s[1], 0.97)) for s in body] if isinstance(body, list) else body
        kit.tower(u0, u0 + w * 0.3, top + 30 * k, d + 1, wing, crown=[(2 * k, 0, 6 * k)], tip=tip, tip_to=top + 50 * k,
                  name=name + ".wl")
        kit.tower(u1 - w * 0.3, u1, top + 22 * k, d + 1, wing, crown=[(0, 2 * k, 6 * k)], tip=tip, tip_to=top + 42 * k,
                  name=name + ".wr")
        t = kit.tower(u0 + w * 0.26, u1 - w * 0.26, top, d, body, crown=[(2 * k, 6 * k), (2 * k, 5 * k)],
                      spire=needle or (34 * k, 7 * k, "stepped"), tip=tip, tip_to=tt, name=name)
    else:                      # "fin": slim shaft with crown fins rising past the roof
        k = w / 40.0
        t = kit.tower(u0, u1, top, d, body, crown=[(6 * k, 10 * k)], spire=needle or (20 * k, 2 * k, "mast"), tip=tip,
                      tip_to=tt, name=name)
        for (a, b, h) in [(u0 + 2 * k, u0 + 6 * k, 18 * k), (u1 - 6 * k, u1 - 2 * k, 18 * k)]:
            kit.slab([(a, top + 4 * k), (a, top - h + 3 * k), ((a + b) / 2, top - h), (b, top - h + 3 * k), (b, top + 4 * k)],
                     d - 0.3, [(top - h, tip), (top + 6 * k, body[1][1] if isinstance(body, list) else body)], name=name + ".fin")
    if lit:
        for (du, v0, v1) in lit:
            kit.slits(cu + du * w, v0, v1, d - 0.5, w=max(1.2, w * 0.05), lit=0.65, seed=int(cu + v0), warm=("#7c5a4e", "#986a50"),
                      haze=0.0, name=name + ".slits")
    return t


def far_city(kit):
    # farthest skyline, d 3200: blocks + small crowns sinking just under the horizon (v ~455-500)
    rs = np.random.RandomState(21)
    u = -320.0
    pts = [(-320.0, H + 400.0)]
    while u < W + 320:
        w = rs.uniform(16, 52)
        top = rs.uniform(458, 494)
        r = rs.rand()
        if r < 0.22:
            pts += [(u, top), (u + w * 0.2, top), (u + w * 0.2, top - 5), (u + w * 0.38, top - 5), (u + w * 0.38, top - 10),
                    (u + w * 0.62, top - 10), (u + w * 0.62, top - 5), (u + w * 0.8, top - 5), (u + w * 0.8, top), (u + w, top)]
        elif r < 0.3:
            pts += [(u, top), (u + w * 0.45, top), (u + w * 0.5, top - 16), (u + w * 0.55, top), (u + w, top)]
        else:
            pts += [(u, top), (u + w, top)]
        u += w
    pts.append((W + 320.0, H + 400.0))
    kit.slab(pts, 3200, [(440, "#544250"), (458, "#46505c"), (472, "#3e5563"), (520, "#3c5764"), (700, "#3b5664"),
                         (941, "#3a5462")], name="skyline_far")
    for (cu, top, w) in [(150, 412, 8), (338, 430, 6), (770, 420, 7), (1112, 414, 8), (1180, 440, 6)]:
        kit.tower(cu - w / 2, cu + w / 2, top, 3000, [(top - 22, "#5a3a42"), (top + 10, "#4a4d5a"), (480, "#3f5462")],
                  crown=[(w * 0.25, 5)], spire=(16, 2.0, "needle"), name="far_needle")
    # the hottest band of the sky sinking into the city haze
    kit.veil(440, 520, 2900, stops=[(436, "#c4483a", 0.0), (466, "#a04a48", 0.22), (500, "#3c5764", 0.0)], name="horizon_glow")


def ribbed_tower(kit, cu, w, top, d, body, *, ribs=5, rib_h=None, needle=None, tip=TIP, lit=True, wings=True,
                 name="tower", strip_cols=("#4a4a50", "#8a6e5c")):
    """a deco tower like the painting's: shaft + side wings, a crown of vertical ribs rising
    to pointed tops (the middle one tallest), lit vertical strips between the ribs, a needle"""
    u0, u1 = cu - w / 2.0, cu + w / 2.0
    k = w / 40.0
    rib_h = rib_h or 38 * k
    if wings:
        kit.tower(u0 - 7 * k, u0 + 4 * k, top + 26 * k, d + 1.0, body, crown=[(1.5 * k, 0, 5 * k)], tip=tip,
                  tip_to=top + 40 * k, name=name + ".wl")
        kit.tower(u1 - 4 * k, u1 + 7 * k, top + 34 * k, d + 1.0, body, crown=[(0, 1.5 * k, 5 * k)], tip=tip,
                  tip_to=top + 48 * k, name=name + ".wr")
    t = kit.tower(u0, u1, top, d, body, tip=tip, tip_to=top + 30 * k, facet=(cu + w * 0.2, 0.92), name=name)
    rw = w / ribs
    fill = t["fill"]
    for i in range(ribs):
        a = u0 + i * rw + rw * 0.12
        b = a + rw * 0.76
        c = 1.0 - abs((i + 0.5) / ribs - 0.5) * 2.0          # 1 in the middle, 0 at the ends
        h = rib_h * (0.35 + 0.65 * c ** 1.3)
        pts = [(a, top + 1), (a, top - h + rw * 0.9), ((a + b) / 2, top - h), (b, top - h + rw * 0.9), (b, top + 1)]
        kit.add(pts, d, fill, z=d - 0.2, name=name + ".rib")
    if needle:
        kit.add([(cu - needle[1] / 2, top - rib_h + 2), (cu, top - rib_h - needle[0]), (cu + needle[1] / 2, top - rib_h + 2)],
                d, fill, z=d - 0.2, name=name + ".needle")
    if lit:
        for i in range(1, ribs):
            if i % 2 == 0 and ribs > 3:
                continue
            uu = u0 + i * rw
            kit.rect(uu - max(0.7, rw * 0.13), top - rib_h * 0.25, uu + max(0.7, rw * 0.13), top + 40 * k, d - 0.3,
                     [(top - rib_h * 0.25, strip_cols[0]), (top + 40 * k, strip_cols[1])], emissive=True, name=name + ".strip")
    return t


def far_towers(kit):
    b15 = [(200, "#34404e"), (330, "#374757"), (420, "#3a4f5e"), (500, "#3c5764")]
    # d 1500: T1 carries the dirigible's mooring mast
    kit.tower(552, 584, 262, 1500, b15, crown=[(4, 10), (4, 9), (3, 8)], spire=(36, 3.0, "mast"), tip=TIP, tip_to=300,
              fins=[(566, 570, 1.12)], name="t1_mast")
    ribbed_tower(kit, 414, 26, 352, 1450, b15, ribs=3, needle=(14, 2.0), name="t2", strip_cols=("#4a4448", "#6a5a54"))
    ribbed_tower(kit, 1024, 36, 316, 1550, b15, ribs=5, needle=(22, 2.4), name="t3", strip_cols=("#4a4448", "#6e5c56"))
    deco_tower(kit, 712, 20, 376, 1400, b15, kind="fin", name="t4", tip_to=392)
    kit.tower(466, 500, 396, 1300, b15, crown=[(5, 8)], tip=TIP, tip_to=412, name="t5")
    kit.tower(1150, 1176, 386, 1350, b15, crown=[(4, 7), (4, 6)], spire=(14, 1.6, "needle"), tip=TIP, tip_to=404, name="t6")
    # d 800: two bigger deco towers, the high sky bridge between them
    b8 = [(80, "#2a3644"), (200, "#2c3c4a"), (330, "#2f424f"), (430, "#344a58"), (560, "#3a5461")]
    ribbed_tower(kit, 232, 64, 214, 800, b8, ribs=5, rib_h=58, needle=(40, 3.0), name="m1", strip_cols=("#4c4a4e", "#9a7a62"))
    kit.slits(214, 300, 420, 799.5, w=1.6, lit=0.5, seed=3, warm=("#6a5c54", "#8a6e5c"), haze=0.0, name="m1.slits")
    kit.slits(252, 280, 420, 799.5, w=1.6, lit=0.5, seed=4, warm=("#6a5c54", "#8a6e5c"), haze=0.0, name="m1.slits")
    ribbed_tower(kit, 638, 48, 262, 820, b8, ribs=4, rib_h=40, needle=(26, 2.4), name="m2", strip_cols=("#4c4a4e", "#8e725e"))
    kit.slab([(266, 372), (614, 368), (614, 378), (266, 382)], 810, [(368, "#2a3542"), (382, "#2e3b48")], name="sky_bridge")
    kit.slab([(266, 370.4), (614, 366.4), (614, 367.8), (266, 371.8)], 809.5, "#5c3d45", name="sky_bridge.lit")
    for uu in np.arange(300, 600, 46):
        vv = 382 - (uu - 266) * 4 / 348
        kit.slab([(uu - 5, vv), (uu + 5, vv), (uu + 2, vv + 5), (uu - 2, vv + 5)], 810, "#2e3b48", name="sky_bridge.corbel")


def dirigible(kit):
    """the airship moored nose-first at T1's mast (d 1500): 245 m long -> ~165 px"""
    d = 1500.0
    mast_u, mast_v = 568.0, 226.0
    L, R = 172.0, 14.0
    cx, cy = mast_u - 6.0 - L / 2.0, mast_v + 3.0
    n = 56
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        x = cx - L / 2 + L * t
        prof = math.sin(math.pi * (0.5 * (t ** 0.8) + 0.5 * t)) ** 0.55
        r = R * prof
        top.append((x, cy - r))
        bot.append((x, cy + r * 0.97))
    body = top + bot[::-1]
    kit.slab(body, d, V((cy - R, "#5e3b43"), (cy - R * 0.45, "#47414d"), (cy + R * 0.15, "#3b4552"), (cy + R, "#34404c")),
             name="dirigible.body")
    # longitudinal light along its back (the red sky on the envelope) + ring frames
    hl = [(x, y + 1.0) for (x, y) in top[5:-3]]
    kit.add(hl + [(x, y + 2.6) for (x, y) in top[5:-3]][::-1], d - 0.15, "#6c4048", name="dirigible.rim", alpha=0.9)
    tx = cx - L / 2
    kit.slab([(tx + 4, cy - 2), (tx + 26, cy - 3), (tx + 22, cy - R - 8), (tx + 10, cy - R - 9)], d - 0.2,
             [(cy - R - 9, "#5a3b43"), (cy, "#3e434f")], name="dirigible.fin_top")
    kit.slab([(tx + 4, cy + 2), (tx + 26, cy + 3), (tx + 22, cy + R + 8), (tx + 10, cy + R + 9)], d - 0.2,
             [(cy, "#3a4450"), (cy + R + 9, "#333e4a")], name="dirigible.fin_bot")
    gx = cx + L * 0.14
    kit.slab([(gx - 15, cy + R * 0.92), (gx + 13, cy + R * 0.92), (gx + 10, cy + R + 4.6), (gx - 13, cy + R + 4.6)], d - 0.3,
             "#2f3945", name="dirigible.gondola")
    kit.windows(gx - 10, cy + R + 0.8, gx + 8, cy + R + 3.2, d - 0.4, 4, 1, gap=(1.5, 0), lit=1.0,
                warm=("#a8765a", "#b88a62"), haze=0.0, name="dirigible.windows")
    kit.slab([(cx + L / 2 - 2, cy - 0.5), (mast_u, mast_v - 0.6), (mast_u, mast_v + 0.6), (cx + L / 2 - 2, cy + 0.6)], d - 0.1,
             "#3a3c46", name="dirigible.line")
    kit.lamp(mast_u, mast_v - 3, d - 0.5, color="#d0503c", core="#ffb090", r_px=1.5, halo=4.0, halo_alpha=0.6, spill=None,
             name="mast_light")


# =============================================================================================
# canyon / the city below (left half and behind the open walkway): layered towers in haze
# =============================================================================================
def city_layer(kit, d, u0, u1, vtop, wid, top_col, bot_col, *, seed, name, snow_col=None, slit_col=None,
               crown_p=0.55, spire_p=0.18, slit_p=0.5, gap=(-0.25, 0.12), z_jit=0.4, tip=None):
    """one depth layer of the city: a row of deco towers side by side (stepped crowns, needles),
    soft vertical gradient top_col -> bot_col (lighter toward the canyon floor), thin snow lines
    on every crown step, columns of slit windows"""
    rs = np.random.RandomState(seed)
    u = u0
    i = 0
    out = []
    while u < u1:
        w = rs.uniform(*wid)
        top = rs.uniform(*vtop)
        body = [(top - 60, top_col), (top + 40, top_col), (top + 220, mix(top_col, bot_col, 0.55)), (H + 60, bot_col)]
        crown, spire = [], None
        r = rs.rand()
        if r < crown_p:
            n = rs.randint(1, 4)
            crown = [(max(1.2, w * rs.uniform(0.06, 0.12)), max(3.0, w * rs.uniform(0.25, 0.55))) for _ in range(n)]
            if rs.rand() < spire_p / max(crown_p, 1e-6):
                spire = (w * rs.uniform(0.5, 1.1), max(1.2, w * 0.07), "needle" if rs.rand() < 0.7 else "mast")
        fins = []
        if w > 30 and rs.rand() < 0.5:
            fu = u + w * rs.uniform(0.3, 0.6)
            fins = [(fu, fu + max(1.2, w * 0.06), 1.1 if rs.rand() < 0.5 else 0.9)]
        zz = d + rs.uniform(-z_jit, z_jit)
        t = kit.tower(u, u + w, top, d, body, crown=crown, spire=spire, fins=fins,
                      facet=(u + w * rs.uniform(0.55, 0.8), rs.uniform(0.9, 0.97)), tip=tip,
                      tip_to=(top + 6) if tip else None, z=zz, name="%s_%d" % (name, i))
        if snow_col:
            kit.snow_cap([(u - 0.3, top), (u + w + 0.3, top)], d, thick_px=1.0, under=0.25, color=snow_col, z=zz,
                         soft=0.25, name="%s_%d.snow" % (name, i))
            for (a, b, c) in t["steps"]:
                kit.snow_cap([(a - 0.3, c), (b + 0.3, c)], d, thick_px=0.9, under=0.2, color=snow_col, z=zz, soft=0.25,
                             name="%s_%d.snow" % (name, i))
        if slit_col and w > 14:
            for k in range(rs.randint(1, 3)):
                if rs.rand() < slit_p:
                    su = u + w * rs.uniform(0.2, 0.8)
                    v0 = top + rs.uniform(10, 60)
                    kit.slits(su, v0, v0 + rs.uniform(60, 260), d - 0.05, w=max(1.1, 1000 * 0.9 / d),
                              lit=rs.uniform(0.35, 0.7), seed=seed * 97 + i * 7 + k, warm=slit_col, haze=0.0,
                              z=zz - 0.01, name="%s_%d.slits" % (name, i))
        out.append(t)
        u += w + w * rs.uniform(*gap)
        i += 1
    return out


def canyon(kit):
    # the haze floor behind all city layers: lighter toward the bottom (haze rising from below)
    kit.rect(-320, 496, W + 320, H + 400, 1400, [(496, "#3c5664"), (560, "#3e5866"), (680, "#415b69"), (941, "#44606e")],
             name="canyon_haze")
    city_layer(kit, 950, -260, W + 260, (452, 486), (10, 26), "#36495a", "#3e5967", seed=31, name="city950",
               snow_col="#5e6e78", slit_col=("#56626a", "#646c70"), crown_p=0.5, spire_p=0.15, tip="#4a4250")
    kit.veil(440, 900, 820, color="#3e5866", a0=0.0, a1=0.22, name="veil_820")
    city_layer(kit, 620, -260, W + 260, (446, 500), (14, 34), "#2e4150", "#3a5563", seed=32, name="city620",
               snow_col="#62747c", slit_col=("#5e6468", "#6e6c66"), crown_p=0.55, spire_p=0.2, tip="#4a3a46")
    kit.veil(440, 900, 520, color="#3e5866", a0=0.0, a1=0.2, name="veil_520")
    city_layer(kit, 400, -260, W + 260, (462, 540), (18, 44), "#283a47", "#355062", seed=33, name="city400",
               snow_col="#6b7f86", slit_col=("#66635e", "#7e7062"), crown_p=0.6, spire_p=0.2)
    kit.veil(470, 941, 330, color="#3d5765", a0=0.0, a1=0.18, name="veil_330")
    city_layer(kit, 260, -260, 860, (520, 620), (24, 56), "#213240", "#2e4654", seed=34, name="city260",
               snow_col="#71858c", slit_col=("#706458", "#8c745e"), crown_p=0.6, spire_p=0.12, gap=(0.0, 0.35))
    city_layer(kit, 260, 1000, 1500, (520, 620), (24, 56), "#213240", "#2e4654", seed=35, name="city260r",
               snow_col="#71858c", slit_col=("#706458", "#8c745e"), crown_p=0.6, spire_p=0.12, gap=(0.0, 0.35))
    kit.veil(540, 941, 200, color="#3d5765", a0=0.0, a1=0.16, name="veil_200")
    # d 150-170: the canyon's near walls; the second skywalk crosses between them
    c15 = [(360, "#1a2832"), (480, "#1d2c36"), (600, "#213340"), (760, "#283e4b"), (941, "#2e4553")]
    t = kit.tower(118, 236, 398, 150, c15, crown=[(10, 12), (12, 10), (10, 8)], spire=(18, 3.0, "mast"), tip="#3e2e36",
                  tip_to=398, fins=[(176, 182, 1.15), (200, 206, 0.85)], facet=(206, 0.92), name="c_n1")
    for (a, b, c) in [(118, 236, 398)] + t["steps"]:
        kit.snow_cap([(a - 0.5, c), (b + 0.5, c)], 150, thick_px=1.6, under=0.3, color=SNOW_PINK0, name="c_n1.snow")
    t2 = kit.tower(746, 812, 446, 170, c15, crown=[(8, 10), (8, 8)], fins=[(776, 781, 1.12)], facet=(790, 0.92), name="c_n2")
    for (a, b, c) in [(746, 812, 446)] + t2["steps"]:
        kit.snow_cap([(a - 0.5, c), (b + 0.5, c)], 170, thick_px=1.4, under=0.3, color=SNOW_MID0, name="c_n2.snow")
    for (u, v0, v1) in [(150, 470, 700), (160, 520, 760), (222, 480, 640)]:
        kit.slits(u, v0, v1, 149.5, w=2.4, lit=0.55, seed=u + 31, warm=("#8a6a52", "#a77852"), haze=0.0)
    for (u, v0, v1) in [(762, 480, 640), (800, 520, 700)]:
        kit.slits(u, v0, v1, 169.5, w=2.2, lit=0.5, seed=u + 37, warm=("#8a6a52", "#a77852"), haze=0.0)
    sw = kit.bridge(228, 756, 155, -16.0, width_m=3.6, deck_m=1.2, rail_m=1.1, post_m=2.6, mid_rail=0.6,
                    top=[(0, "#4e5b62"), (2000, "#4e5b62")], fascia=[(0, "#1b2a33"), (2000, "#1b2a33")], rail="#18232b",
                    under=[(560, "#1c2b35"), (620, "#1f303d"), (760, "#273d4a"), (941, "#2e4553")],
                    arches=[(250, 482, 592, 116, 52), (502, 736, 592, 116, 52)], corbels={"every_m": 3.0, "w_m": 0.6, "h_m": 0.9},
                    snow={"band": ("#7d8f95", "#8c9ea3")}, name="skywalk2")
    for lu in (380, 612):
        kit.lamp(lu, sw["v_rail"](lu) - 7, 154.5, r_px=1.3, halo=4.5, halo_alpha=0.55,
                 spill={"dx": 0, "dy": 7, "rx": 10, "ry": 3.5, "alpha": 0.22}, post_to=sw["v_top"](lu), name="skywalk2.lamp")
    kit.person(468, sw["v_top"](468) + 0.8, 157.0, "bridge", color="#141d24", z=sw["z_on"], name="skywalk2.person")
    return sw


# =============================================================================================
# our tower: podium face, facade + fins + slits, terrace deck with snow, railings, lift house
# =============================================================================================
def podium(kit):
    """the tower's lower body under the walkway: a receding plane flush with the parapet,
    descending into the haze, with pilasters, a few lit slits and a snowy lower setback"""
    s0, s1 = S_NEAR, S_END_P
    base = [(540, "#111a20"), (640, "#131d23"), (760, "#16222a"), (870, "#1a2830"), (941, "#1d2c34")]
    add_vband(kit, par, s0, s1, -400.0, -0.9, base, z=60.0, name="podium.face")
    for i, s in enumerate(np.arange(s1 - 1.0, s0, -2.6)):
        k = 1.22 if i % 2 == 0 else 0.84
        fill = [(s_[0], mul(s_[1], k)) for s_ in base]
        add_vband(kit, par, s - 0.8, s, -400.0, -1.7, fill, z=59.9, name="podium.pilaster")
    # a few lit slits (sparse)
    rs = np.random.RandomState(11)
    for s in np.arange(s1 - 2.3, s0 + 2, -5.2):
        for ya in np.arange(-6.0, -40.0, -4.4):
            if rs.rand() < 0.45:
                pts, dv = vquad(par, s - 0.35, s + 0.35, ya - 3.2, ya)
                kit.add(pts, sum(dv) / 4, VREL((0.0, WARM0), (1.0, WARM1)), z=59.8, dv=dv, emissive=True, name="podium.slit")
    # the deck edge: fascia band with a lit top line; small stepped corbels under it
    add_vband(kit, par, s0, s1, -0.9, 0.0, [(540, "#1e2b32"), (640, "#1e2b32")], z=59.7, name="terrace.fascia")
    add_vband(kit, par, s0, s1, -0.12, 0.0, [(540, "#36454a"), (640, "#3c4544")], z=59.69, name="terrace.fascia_lit")
    cps = []
    for s in np.arange(s1 - 0.6, s0, -1.3):
        a, b = sp(par(s - 0.22), -0.9), sp(par(s + 0.22), -0.9)
        c, e = sp(par(s + 0.1), -1.6), sp(par(s - 0.1), -1.6)
        m1, m2 = sp(par(s + 0.22), -1.25), sp(par(s - 0.22), -1.25)
        cps.append([a, b, m1, (c[0], m1[1]), c, e, (e[0], m2[1]), m2])
    kit.add(cps, 40.0, "#18242b", z=59.65, name="terrace.corbels")


def facade(kit):
    """the tower above the terrace: receding facade, pilaster fins, lit slit windows. Rises out
    of frame; one setback high up steps the corner back (snow on its edge)."""
    s0, s1 = S_NEAR - 2.0, S_CORNER
    y_set = 16.0
    s_set = S_CORNER - 3.6
    base = [(-200, "#10181e"), (200, "#121b21"), (450, "#141e24"), (600, "#162229")]
    add_vband(kit, fac, s0, s1, 0.0, y_set, base, z=45.0, name="tower.facade_low")
    add_vband(kit, fac, s0, s_set, y_set, 90.0, base, z=45.0, name="tower.facade_high")
    # corner pilasters (lighter, they catch the sky) on both tiers
    corner = [(-200, "#2a373e"), (120, "#29363d"), (330, "#26343b"), (600, "#203038")]
    add_vband(kit, fac, s1 - 1.5, s1, 0.0, y_set, corner, z=44.9, name="tower.corner")
    add_vband(kit, fac, s_set - 1.3, s_set, y_set, 90.0, corner, z=44.9, name="tower.corner_high")
    # the setback ledge: a thin band + snow line along its top edge
    add_vband(kit, fac, s_set - 0.2, s1 + 0.05, y_set - 0.5, y_set, "#2c3940", z=44.85, name="tower.ledge")
    a, b = sp(fac(s_set), y_set), sp(fac(s1 + 0.05), y_set)
    kit.snow_cap([a, b], 38.0, thick_px=1.6, under=0.3, color=SNOW_PINK0, z=44.84, name="tower.ledge_snow")
    # fins every 2.6 m
    fins = []
    s = s1 - 1.5 - 1.8
    while s > s0:
        fins.append(s)
        s -= 2.6
    fin_fill = [(-200, "#1d2930"), (300, "#1c2a31"), (600, "#1a2830")]
    for s in fins:
        top = y_set if s > s_set else 90.0
        add_vband(kit, fac, s - 0.7, s, 0.0, top, fin_fill, z=44.9, name="tower.fin")
        if s > s_set:
            add_vband(kit, fac, s - 0.7, s, y_set, 90.0, fin_fill, z=44.9, name="tower.fin_high")
    # lit slit windows between the fins (columns of tall narrow panes)
    rs = np.random.RandomState(5)
    for s in fins + [s1 - 1.5]:
        sm = s - 1.3 - 0.0
        if sm < s0 + 0.5:
            continue
        for yb in np.arange(0.9, 30.0, 4.3):
            pts, dv = vquad(fac, sm - 0.3, sm + 0.3, yb, yb + 3.3)
            if rs.rand() < 0.5:
                kit.add(pts, sum(dv) / 4, VREL((0.0, WARM0), (1.0, WARM1)), z=44.8, dv=dv, emissive=True, name="tower.slit")
            else:
                kit.add(pts, sum(dv) / 4, "#0c1318", z=44.8, dv=dv, name="tower.slit_dark")
    return {"s_set": s_set}


def terrace(kit):
    """the walkway deck: a thin band between the parapet and the facade base, with snow"""
    s0, s1p, s1f = S_NEAR, S_END_P + 0.3, S_END_F + 0.3
    band = [sp(par(s0), 0.0), sp(par(s1p), 0.0), sp(fac(s1f), 0.0), sp(fac(s0), 0.0)]
    dv = [dd(par(s0)), dd(par(s1p)), dd(fac(s1f)), dd(fac(s0))]
    kit.add(band, sum(dv) / 4, [(540, "#3a464c"), (620, "#46545a")], z=50.0, dv=dv, name="terrace.deck")
    sb = [sp(par(s0) - NR * 0.2, 0.0), sp(par(s1p) - NR * 0.2, 0.0), sp(fac(s1f) + NR * 0.3, 0.0), sp(fac(s0) + NR * 0.3, 0.0)]
    kit.snow_band(sb, sum(dv) / 4, fill=[(540, SNOW_MID0), (580, "#7d8f95"), (620, SNOW_MID1)], soft=0.8, alpha=0.95,
                  z=50.0, dv=dv, name="terrace.snow")
    # a little drift along the facade base (lighter, soft)
    drift = [sp(fac(s0) + NR * 0.3, 0.0), sp(fac(S_CORNER) + NR * 0.3, 0.0), sp(fac(S_CORNER), 0.0), sp(fac(s0), 0.0)]
    kit.add(drift, 38.0, SNOW_MID1, z=49.99, soft=0.8, alpha=0.8, snow=True, name="terrace.drift")


def railing(kit, line, s0, s1, *, z, name, posts_every=2.1, snow=True, color="#0e161c", rail_m=1.1, skip=None):
    """a fine railing on a receding line: top rail, mid rail, posts (per-vertex depths)"""
    a, b = sp(line(s0), rail_m), sp(line(s1), rail_m)
    dn, df = dd(line(s0)), dd(line(s1))
    t0, t1 = max(0.6, 1000 * 0.045 / dn), max(0.55, 1000 * 0.045 / df)
    parts = [[(a[0], a[1] - t0), (b[0], b[1] - t1), (b[0], b[1] + t1), (a[0], a[1] + t0)]]
    a2, b2 = sp(line(s0), rail_m * 0.55), sp(line(s1), rail_m * 0.55)
    parts.append([(a2[0], a2[1] - t0 * 0.7), (b2[0], b2[1] - t1 * 0.7), (b2[0], b2[1] + t1 * 0.7), (a2[0], a2[1] + t0 * 0.7)])
    for s in np.arange(s1, s0 - 0.01, -posts_every):
        if skip and skip[0] < s < skip[1]:
            continue
        p, q = sp(line(s), rail_m), sp(line(s), 0.0)
        w = max(0.8, 1000 * 0.05 / dd(line(s)))
        parts.append([(p[0] - w / 2, p[1]), (p[0] + w / 2, p[1]), (q[0] + w / 2, q[1]), (q[0] - w / 2, q[1])])
    kit.add(parts, (dn + df) / 2, color, z=z, name=name + ".rail", dv=None)
    if snow:
        th0, th1 = max(1.0, 1000 * 0.05 / dn), max(0.8, 1000 * 0.05 / df)
        kit.add([(a[0], a[1] - t0 - th0), (b[0], b[1] - t1 - th1), (b[0], b[1] - t1 + 0.3), (a[0], a[1] - t0 + 0.3)],
                (dn + df) / 2, "#9daeb2", z=z - 0.001, soft=0.3, snow=True, name=name + ".snowline")


def lift_house(kit):
    """the elevator house at the end of the walkway: frontal at D_LIFT, stepped deco crown,
    a lit door with a fan transom, a small lamp; stands on the podium's far corner"""
    d = D_LIFT
    ul = sp(par(S_END_P), 0.0)[0] - 8.0
    ur = sp(fac(S_END_F), 0.0)[0] + 6.0
    vb = row(0.0, d)
    body = [(400, "#22303a"), (460, "#1e2b33"), (vb, "#1b272e")]
    t = kit.tower(ul, ur, row(5.4, d), d, body, base=vb + 26, crown=[(7, 6), (7, 6), (6, 5)], spire=(42, 2.0, "mast"),
                  tip="#40303a", tip_to=row(5.4, d) + 6, fins=[(ul + 8, ul + 13, 1.18), (ur - 13, ur - 8, 0.85)], name="lift")
    for (a, b, c) in [(ul, ur, row(5.4, d))] + [(a, b, c) for (a, b, c) in t["steps"]]:
        kit.snow_cap([(a - 0.5, c), (b + 0.5, c)], d - 0.2, thick_px=1.8, under=0.3, color=SNOW_PINK1, name="lift.snowcap")
    # fluted center panel above the door
    um = sp(mid(S_END_F + 0.2), 0.0)[0]
    dw = 1000 * 1.45 / d
    for k in (-2, -1, 0, 1, 2):
        kit.rect(um + k * 5 - 1.0, row(5.0, d), um + k * 5 + 1.0, row(3.9, d), d - 0.05, "#2a3840", name="lift.flute")
    kit.rect(um - dw / 2 - 3, row(2.95, d), um + dw / 2 + 3, vb, d - 0.05, "#121a20", name="lift.door_frame")
    kit.rect(um - dw / 2, row(2.6, d), um + dw / 2, vb, d - 0.1,
             VREL((0.0, "#e6ac6c"), (0.55, "#d8995c"), (1.0, "#c48452")), emissive=True, name="lift.door")
    kit.rect(um - 0.5, row(2.6, d), um + 0.5, vb, d - 0.12, "#a87650", name="lift.door_split")
    fan = [(um, row(2.62, d))] + ellipse_pts(um, row(2.62, d), dw / 2, 1000 * 0.42 / d, 12, math.pi, 2 * math.pi)
    kit.slab(fan, d - 0.1, "#c08a5c", emissive=True, name="lift.transom")
    kit.lamp(um, row(3.55, d), d - 0.3, r_px=1.8, halo=6.0, halo_alpha=0.5, shade="#121a20",
             spill={"dx": 0, "dy": 18, "rx": 24, "ry": 10, "alpha": 0.18}, name="lift.lamp")
    # amber light of the doorway on the snow in front of it
    kit.add(ellipse_pts(um - 4, vb + 4, 46, 7, 28), d - 3.0,
            radial(um - 4, vb + 4, 46, 7, [(0, SNOW_AMB1, 0.75), (0.45, SNOW_AMB0, 0.45), (1, SNOW_AMB0, 0.0)]),
            z=d - 3.0, name="lift.door_spill", snow=True)
    # slit windows flanking the door
    for uu in (ul + 22, ur - 22):
        kit.windows(uu - 2.5, row(5.0, d), uu + 2.5, row(1.0, d), d - 0.1, 1, 3, gap=(0, 2.5), lit="101", haze=0.0,
                    unlit="#121a20", name="lift.slits")
    return {"ul": ul, "ur": ur, "vb": vb, "um": um}


# =============================================================================================
# near frame slabs
# =============================================================================================
def near_left(kit):
    d = 20.0
    kit.slab([(-420, -300), (124, -300), (124, H + 300), (-420, H + 300)], d,
             [(-300, "#0d141a"), (0, "#0e151b"), (400, "#10171d"), (700, "#11191f"), (941, "#131e24")], name="near_left")
    kit.rect(102, -300, 124, H + 300, d - 0.2, [(-300, "#17222a"), (300, "#1a252b"), (700, "#1a272d"), (941, "#1d2b32")],
             name="near_left.pilaster")
    kit.rect(124, -300, 146, H + 300, d - 0.3, [(0, "#11191f"), (941, "#15212a")], name="near_left.pilaster_side")
    # a chamfered bay (angled facet) like the painting's left building
    kit.slab([(146, 600), (192, 640), (192, H + 300), (146, H + 300)], d - 0.4,
             [(600, "#1a262c"), (760, "#1b282f"), (941, "#1e2c33")], name="near_left.bay")
    kit.slab([(124, 600), (146, 600), (192, 640), (124, 640)], d - 0.45, "#22313a", name="near_left.bay_top")
    kit.snow_cap([(124, 600), (146, 600), (192, 640)], d - 0.5, thick_px=2.2, under=0.4, color=SNOW_MID1, name="near_left.bay_snow")
    kit.windows(30, 96, 68, 300, d - 0.1, 2, 4, gap=(3, 4), lit="11011111", warm=(WARM0, WARM1), haze=0.0, frame="#0b1115",
                name="near_left.win_a")
    kit.windows(48, 690, 84, 880, d - 0.1, 2, 4, gap=(3, 4), lit="10111101", warm=(WARM0, WARM1), haze=0.0, frame="#0b1115",
                name="near_left.win_b")
    kit.rect(-420, 470, 146, 477, d - 0.4, [(470, "#16212a"), (477, "#111a20")], name="near_left.ledge")
    kit.snow_cap([(-420, 470), (147, 470)], d - 0.5, thick_px=2.4, under=0.4, color=SNOW_MID1, name="near_left.ledge_snow")


def near_right(kit):
    d = 21.0
    u0 = 1478.0
    kit.slab([(u0, -300), (W + 420, -300), (W + 420, H + 300), (u0, H + 300)], d,
             [(-300, "#0d141a"), (0, "#0e161c"), (500, "#0f171d"), (941, "#121c22")], name="near_right")
    kit.rect(u0, -300, u0 + 18, H + 300, d - 0.2, [(-300, "#1b272d"), (300, "#1e2b31"), (700, "#1f2d33"), (941, "#22313a")],
             name="near_right.edge")
    kit.rect(u0 + 56, -300, u0 + 63, H + 300, d - 0.2, "#0b1116", name="near_right.slot")
    kit.rect(u0 + 118, -300, u0 + 150, H + 300, d - 0.2, [(0, "#121b21"), (941, "#15212a")], name="near_right.pilaster")
    kit.windows(u0 + 76, 290, u0 + 104, 520, d - 0.1, 2, 5, gap=(3, 4), lit="1110111011", warm=(WARM0, WARM1), haze=0.0,
                frame="#0b1115", name="near_right.win")
    kit.rect(u0, 712, W + 420, 719, d - 0.4, [(712, "#17222a"), (719, "#11191f")], name="near_right.ledge")
    kit.snow_cap([(u0 - 1, 712), (W + 420, 712)], d - 0.5, thick_px=2.6, under=0.4, color=SNOW_MID1, name="near_right.ledge_snow")


# =============================================================================================
# the player, prints, lamps, snowfall
# =============================================================================================
def walker_and_prints(kit):
    s_w = s_at_u(mid, 1128)
    p = mid(s_w)
    u, v = sp(p, 0.0)
    kit.person(u, v + 0.6, dd(p), "walker", flip=True, z=dd(p) - 0.01, name="player")
    path = []
    for s in np.linspace(s_w - 6.5, s_w - 0.45, 10):
        q = mid(s, 0.5 + 0.03 * math.sin(s * 0.9))
        path.append(sp(q, 0.0))
    kit.footprints(path, step_m=0.78, side_m=0.13, foot_m=(0.2, 0.16), color=SNOW_SH, alpha=0.85, min_px=1.3, name="prints")
    return (u, v, dd(p))


def build(kit):
    sky(kit)
    far_city(kit)
    far_towers(kit)
    dirigible(kit)
    canyon(kit)
    podium(kit)
    facade(kit)
    terrace(kit)
    lh = lift_house(kit)
    s_door = s_at_u(par, lh["um"] + 22)
    railing(kit, par, S_NEAR, S_END_P - 0.05, z=30.0, name="terrace.parapet")
    railing(kit, fac, S_CORNER + 0.1, S_END_F - 0.05, z=44.0, name="terrace.back", posts_every=2.0)
    wk = walker_and_prints(kit)
    # gooseneck lamp on the corner pilaster, small amber spill on the snow below it
    lp = fac(S_CORNER - 0.75)
    lu, lv = sp(lp, 3.3)
    kit.add([(lu - 0.8, lv - 1), (lu + 0.8, lv - 1), (lu + 0.8, lv + 14), (lu - 0.8, lv + 14)], dd(lp) - 0.3, "#141c22",
            z=dd(lp) - 0.3, name="corner_lamp.arm")
    kit.lamp(lu - 6, lv, dd(lp) - 0.5, r_px=1.9, halo=6.0, halo_alpha=0.5, shade="#141c22",
             spill={"dx": 0, "dy": 24, "rx": 22, "ry": 10, "alpha": 0.2}, name="corner_lamp")
    kit.add([(lu - 6, lv - 2.5), (lu + 0.8, lv - 2.5), (lu + 0.8, lv - 1), (lu - 6, lv - 1)], dd(lp) - 0.3, "#141c22",
            z=dd(lp) - 0.3, name="corner_lamp.neck")
    cu, cv = sp(mid(S_CORNER - 0.5), 0.0)
    kit.add(ellipse_pts(cu - 6, cv, 40, 6, 28), dd(mid(S_CORNER)), radial(cu - 6, cv, 40, 6,
            [(0, SNOW_AMB1, 0.6), (0.5, SNOW_AMB0, 0.35), (1, SNOW_AMB0, 0.0)]), z=dd(mid(S_CORNER)) + 0.5, snow=True,
            name="corner_lamp.snow_light")
    near_left(kit)
    near_right(kit)
    kit.snowfall(2200, seed=7, d_near=4.0, d_far=420.0, size_m=0.036, mix_frac=(0.035, 0.34), opacity=0.9,
                 lamps=[(lh["um"], lh["vb"] - 50, D_LIFT, 80), (lu, lv, 38, 60)], name="snowfall")
    return {"lift": lh, "walker": wk}


def main():
    kit = Kit("rooftops")
    info = build(kit)
    kit.render(OUT_PNG)
    kit.export_json(OUT_JSON)
    print("S_CORNER %.2f d %.1f | S_END_P %.2f S_END_F %.2f | walker u %.0f v %.0f d %.1f | parts %d" % (
        S_CORNER, dd(fac(S_CORNER)), S_END_P, S_END_F, *info["walker"], len(kit.parts)))
    print(OUT_PNG)


if __name__ == "__main__":
    main()
