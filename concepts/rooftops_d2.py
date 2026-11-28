"""Dark Deco, scene 2 "rooftops", concept d2: THE CORNER, FROM ACROSS THE CANYON.

Concept C's style (rooftops_c.py: crowns, snow lines, lit strip pairs, super-red sky, teal haze,
the lit kiosk, near-black slabs), a new view: the camera floats across the canyon from a
neighboring tower and looks at the CORNER of the tallest skyscraper in the city. At its top
setback the walkable terrace is a TRIANGLE: two low parapets (the tops of the two facades) meet at
the corner tip, and the chamfered wall of the crown closes it at the back. The crown above is C's
crown B (wings, a central tower with three setbacks and a stepped spire, piers, lit strips) and
the only thing that rises into the super-red sky. At its foot the glazed observation lounge is the
warm focal point; the walker has come out of its door and walked out to the tip, leaving
footprints in the snow, to look down into the city.

THE CITY LIES FAR BELOW. Every city crown is 60-225 m under the terrace, so with the raised horizon
(a shift lens: the camera is never rotated) the city becomes a carpet of stepped crowns and
spires receding up to the hot band at the horizon, each row one camera-facing flat, lighter and
bluer with distance and lighter toward the depths (haze rising from below), thin pale snow lines
on the crown tiers seen from above, a few lit slits, tiny skybridges and a viaduct deep below.
Below the terrace the corner edge drops away into the haze. A near-black slab of the neighboring
tower (the one the camera stands on) crops the left edge, a monumental pier the right edge.
Snow falls.

Every element is a flat layer at a stated depth (tools/layerkit.py). The corner's receding faces,
its parapets and the terrace carry per-vertex depths (dv), so the frame can be built in Godot 1:1
from rooftops_d2.json.

Camera: the game camera, never rotated, raised horizon: set_camera(v0=V0_, cam_y=CAMY) -> camera
(0, CAMY, 0) looking -Z, f 1000 px, principal point (530, V0_). The terrace is y = 0. A crown top
at height y and depth d shows at row V0_ + 1000 * (CAMY - y) / d.

run:  python concepts/rooftops_d2.py      -> concepts/rooftops_d2.png + concepts/rooftops_d2.json
"""
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, r"C:/code/darkdeco/tools")
import layerkit as LK  # noqa: E402

# ---- camera: set BEFORE anything is built -----------------------------------------------------
V0_, CAMY = 250.0, 14.0
LK.set_camera(v0=V0_, cam_y=CAMY)

from layerkit import Kit, PAL, mul, mix, px_at, H, W  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_PNG = os.path.join(HERE, "rooftops_d2.png")
OUT_JSON = os.path.join(HERE, "rooftops_d2.json")

HZ = V0_                         # true horizon row (eye level)
SKYL = HZ + 40.0                 # the visible skyline: the far city's crowns, where the haze meets the sky

SNOW_PINK = "#8d7880"            # snow on top edges facing the red sky
SNOW_PINK_HI = "#9c8890"
SNOW_COOL = "#8c9ea3"

# ---- the hero building: plan (x, d) of the corner; the terrace is y = 0 --------------------------
DT = 38.0                        # depth of the corner tip
UC = 960.0                       # screen column of the corner
XT = (UC - LK.U0) * DT / LK.F    # world x of the corner
SQ = math.sqrt(0.5)
PT = 7.0                         # chamfer depth behind the tip: A, B at DT + PT
LF = 15.0                        # facade length from the corner to the back corners (m)
HP = 0.6                         # parapet height (m)
NL_D, NR_D = 18.0, 14.0          # near frame slabs


def pr(x, y, d):
    """world (x, y, depth) -> screen (u, v)"""
    return (LK.U0 + LK.F * x / d, LK.V0 - LK.F * (y - LK.CAM_Y) / d)


def yrow(y, d):
    """screen row of world height y at depth d"""
    return LK.V0 + LK.F * (LK.CAM_Y - y) / d


def fl(s):
    """plan point on the LEFT facade, s m from the corner"""
    return (XT - s * SQ, DT + s * SQ)


def fr(s):
    """plan point on the RIGHT facade, s m from the corner"""
    return (XT + s * SQ, DT + s * SQ)


T = (XT, DT)
A = (XT - PT, DT + PT)           # chamfer wall, left end (on the left facade)
B = (XT + PT, DT + PT)
SA = PT / SQ                     # facade distance of A / B from the corner
BL, BR = fl(LF), fr(LF)
DW = DT + PT                     # depth of the chamfer wall (frontal): the crown's plane
UA, VF = pr(A[0], 0.0, DW)       # left end of the chamfer wall, the terrace row at the wall
UB = pr(B[0], 0.0, DW)[0]
CS = (UB - UA) / 274.0           # concept C's crown B (274 px wide) mapped onto the chamfer wall


def cbu(u):
    """C crown B column -> hero crown column"""
    return UA + (u - 1166.0) * CS


def cbv(v):
    """C crown B row (deck at 550.6) -> hero crown row (terrace at VF)"""
    return VF - (550.6 - v) * CS


Y1 = LK.CAM_Y - (cbv(372.0) - LK.V0) * DW / LK.F    # the crown base's setback height (m)


# ---------------------------------------------------------------------------------------------
# helpers (concept C's, plus the receding-face painter of the corner)
# ---------------------------------------------------------------------------------------------
def body(top, c_top, c_mid, c_bot, *, tip=None, tip_h=0.0, v_mid=HZ, bottom=H + 80):
    """vertical ramp of a tower: (tip ->) c_top at its top row, c_mid at v_mid, c_bot at the
    frame bottom (the haze rises from below)"""
    st = [(top - 1, tip if tip else c_top)]
    if tip:
        st.append((top + tip_h, c_top))
    if v_mid > st[-1][0] + 1:
        st.append((v_mid, c_mid))
    st.append((max(bottom, st[-1][0] + 2), c_bot))
    return st


def crown_height(crown):
    return sum((t[1] if len(t) == 2 or isinstance(t[2], str) else t[2]) for t in crown)


def snow_ledge(kit, u0, u1, v, d, thick, color=SNOW_PINK, *, z=None, soft=0.45, droop=0.5, name=None, seed=None):
    """snow lying on a ledge (top edge u0..u1 at row v): soft drifts, thickest in the middle,
    tapering to the corners, overhanging the edge a little"""
    n = max(12, int((u1 - u0) / 4))
    sd = int(abs(u0 * 7 + v * 13 + d)) % 10007 if seed is None else seed
    nz = np.random.RandomState(sd)
    ph = nz.rand(3) * 6.28
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        u = u0 - 1.0 + (u1 - u0 + 2.0) * t
        prof = math.sin(math.pi * t) ** 0.4
        drift = 1.0 + 0.28 * math.sin(t * 9.0 + ph[0]) * math.sin(t * 3.1 + ph[1]) + 0.12 * math.sin(t * 23 + ph[2])
        top.append((u, v - thick * (0.25 + 0.75 * prof) * drift))
        bot.append((u, v + droop * prof))
    kit.add(top + bot[::-1], d, color, z=(d if z is None else z) - 0.002, soft=soft, snow=True,
            name=name or "snow_ledge")


def snow_line3(kit, p0, p1, y, thick, color, *, z=None, soft=0.4, name="snow_edge", n=24, seed=0, droop=0.4):
    """snow lying on a receding top edge from plan point p0 to p1 at height y (a sloped line on
    screen): soft drifts, per-vertex depths"""
    rs = np.random.RandomState(seed)
    ph = rs.rand(3) * 6.28
    top, bot, dvt, dvb = [], [], [], []
    for i in range(n + 1):
        t = i / n
        x = p0[0] + (p1[0] - p0[0]) * t
        d = p0[1] + (p1[1] - p0[1]) * t
        u, v = pr(x, y, d)
        k = px_at(1.0, d) / px_at(1.0, p0[1])
        prof = 0.55 + 0.45 * math.sin(math.pi * t) ** 0.3
        drift = 1.0 + 0.25 * math.sin(t * 9.0 + ph[0]) * math.sin(t * 3.1 + ph[1]) + 0.1 * math.sin(t * 23 + ph[2])
        top.append((u, v - thick * k * prof * drift))
        bot.append((u, v + droop * k))
        dvt.append(d)
        dvb.append(d)
    dm = (p0[1] + p1[1]) / 2
    kit.add(top + bot[::-1], dm, color, z=(min(p0[1], p1[1]) if z is None else z) - 0.003, soft=soft, snow=True,
            dv=dvt + dvb[::-1], name=name)


def lit_strip(kit, u0, u1, v0, v1, d, *, cool="#3c4a52", warm="#b07c56", hot="#c98e60", name="strip"):
    """a tall lit window strip, cool at its top, warm at its foot (the painting's tower strips)"""
    kit.rect(u0, v0, u1, v1, d, [(v0, cool), (v0 + (v1 - v0) * 0.35, mix(cool, warm, 0.25)),
                                 (v1 - (v1 - v0) * 0.18, warm), (v1, hot)], emissive=True, name=name)


def panes(kit, u0, v0, d, cols, rows, pw, ph, gu, gv, lit, *, warm=("#a86f45", "#d19158"), name="panes"):
    """tall narrow warm panes in a grid without a frame (the wall shows between them)"""
    kit.windows(u0, v0, u0 + cols * pw + (cols - 1) * gu, v0 + rows * ph + (rows - 1) * gv, d, cols, rows,
                gap=(gu, gv), lit=lit, warm=warm, haze=0.0, name=name)


def wall(kit, p0, p1, y0, y1, fill, *, z=None, name="wall", emissive=False, alpha=1.0, soft=0.0):
    """a vertical wall face between plan points p0 -> p1 (x, d) from height y0 to y1: a receding
    flat with per-vertex depths"""
    (x0, d0), (x1, d1) = p0, p1
    pts = [pr(x0, y1, d0), pr(x1, y1, d1), pr(x1, y0, d1), pr(x0, y0, d0)]
    return kit.add(pts, (d0 + d1) / 2, fill, z=(min(d0, d1) if z is None else z), dv=[d0, d1, d1, d0], name=name,
                   emissive=emissive, alpha=alpha, soft=soft)


# ---------------------------------------------------------------------------------------------
# sky (concept C's, its rows moved up with the raised horizon)
# ---------------------------------------------------------------------------------------------
def paint_sky(kit):
    k = (SKYL + 2.0) / 442.0        # C's rows 0..442 squeezed into 0..SKYL+2 (the band above the far city)

    def r(v):
        return v * k if v > 0 else v

    kit.sky([(-320, "#2a0f13"), (-120, "#33121a"), (0, "#3d151a"), (r(70), "#4f1b21"), (r(140), "#64212a"),
             (r(205), "#76242a"), (r(260), "#87282c"), (r(310), "#982c2e"), (r(352), "#a8322f"), (r(388), "#b73a34"),
             (r(414), "#c4483a"), (r(430), "#bc4a3e"), (SKYL + 2, "#94464a"), (SKYL + 16, "#634e5a"),
             (SKYL + 36, "#4a5462"), (SKYL + 120, "#425664"), (1500, "#425664")])
    clouds = [
        # v, u0, u1, thick, color, slope, strokes
        (6, -240, 300, 56, "#2b0f16", -0.06, 8), (22, 250, 650, 46, "#2d1017", -0.07, 7),
        (2, 560, 1010, 52, "#2b0f16", -0.05, 8), (26, 940, 1380, 42, "#2d1017", -0.06, 6),
        (8, 1300, 1920, 54, "#2b0f16", -0.05, 8),
        (78, 100, 430, 26, "#38131a", -0.09, 5), (70, 520, 830, 22, "#38131a", -0.08, 4),
        (90, 870, 1250, 28, "#3b141b", -0.1, 5), (64, 1280, 1620, 20, "#38131a", -0.08, 4),
        (120, 230, 560, 18, "#481920", -0.1, 4), (112, 640, 870, 14, "#481920", -0.12, 3),
        (140, 930, 1270, 17, "#4f1b21", -0.1, 3), (128, 1360, 1660, 15, "#4b1a20", -0.08, 3),
        (172, 370, 630, 10, "#5c2127", -0.12, 2), (190, 720, 990, 10, "#64252b", -0.11, 2),
        (182, 1170, 1430, 9, "#60232a", -0.1, 2),
        (222, 520, 740, 6, "#7a282d", -0.14, 1), (240, 820, 1020, 5, "#8c2d2f", -0.12, 1),
        (256, 1240, 1400, 4, "#9c312f", -0.1, 1),
    ]
    for i, (v, u0, u1, th, col, sl, n) in enumerate(clouds):
        kit.cloud(v, u0, u1, th, col, seed=101 + i * 3, slope=sl, strokes=n, rag=0.55, name="cloud_%02d" % i)


# ---------------------------------------------------------------------------------------------
# the far skyline at the horizon (C's F4 band) and two needles reaching into the hot band
# ---------------------------------------------------------------------------------------------
def far_tower(kit, u0, u1, top, d, cols, *, crown=(), spire=None, tip=None, tip_h=10.0, slits=(), lit=0.8,
              warm=None, fins=(), name=None, seed=0, facet=None):
    c_top, c_mid, c_bot = cols
    t_row = top - crown_height(crown) - (spire[0] if spire else 0)
    f = body(t_row, c_top, c_mid, c_bot, tip=tip, tip_h=tip_h, v_mid=SKYL + 40)
    t = kit.tower(u0, u1, top, d, f, crown=list(crown), spire=spire, fins=list(fins), name=name, facet=facet)
    for (su, sv0, sv1) in slits:
        kit.slits(su, sv0, sv1, d, lit=lit, seed=seed, warm=warm, haze=0.0, z=d - 0.05)
    return t


def horizon_band(kit):
    """The farthest crowns straddle the skyline (d 2200, 60-100 m under the terrace); the hot band
    glows along the whole horizon above them. Two hair-thin needles reach into the band."""
    rs = np.random.RandomState(4)
    u = -280.0
    i = 0
    while u < W + 280:
        w = rs.uniform(24, 70)
        top = SKYL + rs.uniform(-8, 7)
        cr = [(w * 0.2, rs.uniform(2, 5))] if rs.rand() < 0.45 else []
        sp = None
        if rs.rand() < 0.22:
            h = min(rs.uniform(8, 20), top - crown_height(cr) - 266.0)      # tips stay under the terrace level
            sp = (h, rs.uniform(1.2, 2.2), "needle") if h > 3 else None
        far_tower(kit, u, u + w, top, 2200, ("#5a4a55", "#4f5663", "#465a67"), crown=cr, spire=sp,
                  tip="#6a434c", tip_h=8, name="f4_%d" % i)
        u += w + rs.uniform(0, 26)
        i += 1
    for (u0, w, top, sh) in [(392.0, 20.0, SKYL - 4, 38.0), (1318.0, 16.0, SKYL - 2, 34.0)]:
        far_tower(kit, u0, u0 + w, top, 2600, ("#574853", "#4d5562", "#465a67"), crown=[(w * 0.22, 4.0)],
                  spire=(sh, 2.0, "needle"), tip="#6a434c", tip_h=10, name="f4_needle")


# ---------------------------------------------------------------------------------------------
# the city far below: a carpet of crowns receding to the horizon, dissolving in teal haze
# ---------------------------------------------------------------------------------------------
CITY = [
    # d, shaft tops y (m, under the terrace), widths, gaps (px), color at the layer's top row, at the
    # frame bottom, lit slit colors, snow line px (None: too far)
    (2400, (-150, -88), (14, 34), (0, 14), "#44535f", "#4a6270", None, None),
    (1700, (-175, -95), (14, 36), (0, 16), "#40505d", "#4a6270", ("#56626a", "#646a6c"), None),
    (1100, (-195, -90), (16, 42), (2, 22), "#3a4c59", "#46606e", ("#5a646a", "#787068"), 0.8),
    (720, (-215, -85), (18, 48), (6, 30), "#334654", "#425b69", ("#5e676b", "#88786a"), 1.0),
    (460, (-225, -80), (22, 58), (12, 44), "#2d404e", "#3d5664", ("#636a6b", "#957e6a"), 1.3),
    (300, (-215, -72), (26, 70), (20, 70), "#273a47", "#38515f", ("#686b6a", "#a0846a"), 1.7),
    (195, (-140, -64), (32, 86), (44, 120), "#21333e", "#324a58", ("#6c6c6a", "#a4866a"), 2.2),
]


def city_tower(kit, u, w, y_top, d, ramp, kind, lit, seed, snow_px, snow_col, tint):
    """one tower of the city below: a stepped crown seen from above (thin snow lines on its tiers),
    its shaft dissolving in the haze rising from below"""
    top = yrow(y_top, d)
    cr, sp = [], None
    if kind == 1:
        cr = [(w * 0.22, w * 0.34, "slant")]
    elif kind == 2:
        cr, sp = [(w * 0.16, w * 0.6), (w * 0.14, w * 0.42)], (w * 1.4, max(1.2, w * 0.06), "needle")
    elif kind == 3:
        cr, sp = [(w * 0.15, w * 0.5), (w * 0.15, w * 0.34, "slant")], (w * 0.5, max(1.3, w * 0.08), "mast")
    elif kind == 4:
        sp = (w * 1.6, max(1.2, w * 0.08), "needle")
    t_row = top - crown_height(cr) - (sp[0] if sp else 0)
    if sp and yrow(0.0, d) > t_row - 2:                 # every tip stays under the terrace level
        sp = None
        t_row = top - crown_height(cr)
    c_at = ramp(top)
    f = [(t_row - 1, mix(c_at, "#4a3a46", tint)), (top, c_at)] + [(v, c) for (v, c) in ramp.stops if v > top + 1]
    fins = [(u + w * 0.44, u + w * 0.52, 1.1)] if w > 40 else []
    t = kit.tower(u, u + w, top, d, f, crown=cr, spire=sp, fins=fins, facet=(u + w * 0.74, 0.9),
                  name="city%d_%d" % (d, int(u)))
    if snow_px:
        kit.snow_cap([(u, top), (u + w, top)], d, thick_px=snow_px, color=snow_col, soft=0.3)
        for (nl, nr, nt) in t["steps"]:
            kit.snow_cap([(nl, nt), (nr, nt)], d, thick_px=snow_px * 0.85, color=snow_col, soft=0.3)
    if lit:
        rs = np.random.RandomState(seed)
        su = u + w * rs.uniform(0.3, 0.6)
        sv0 = top + rs.uniform(8, 40)
        pw, ph = max(1.2, px_at(0.42, d)), max(2.6, px_at(1.15, d))
        gu, gv = max(0.9, px_at(0.32, d)), max(1.6, px_at(0.62, d))
        rows = rs.randint(2, 6)
        v1 = min(H + 30, sv0 + rows * ph + (rows - 1) * gv)
        if v1 > sv0 + 2:
            kit.windows(su - pw - gu / 2, sv0, su + pw + gu / 2, v1, d - 0.05, 2, rows, gap=(gu, gv), lit=0.8,
                        seed=seed, warm=lit, haze=0.0, name="city%d.win" % d)
    return t


class Ramp:
    """a layer's vertical ramp in absolute rows (all its towers share it: the haze is the same at the
    same height)"""

    def __init__(self, stops):
        self.stops = stops

    def __call__(self, v):
        vs = [s[0] for s in self.stops]
        cs = [LK.rgb(s[1]) for s in self.stops]
        return LK.hexc(np.array([np.interp(v, vs, [c[i] for c in cs]) for i in range(3)]))


def city(kit):
    kit.rect(-500, SKYL - 22, W + 500, H + 400, 3000, [(SKYL - 22, "#8a4a4c", 0.0), (SKYL - 10, "#74484f", 0.45),
                                                      (SKYL - 2, "#585060", 0.92), (SKYL + 6, "#4c5462"),
                                                      (SKYL + 18, "#455866"), (SKYL + 120, "#415765"),
                                                      (SKYL + 330, "#445b69"), (941, "#4b6471"), (1300, "#4b6471")],
             name="deep.haze")
    horizon_band(kit)
    for (d, (y0, y1), (w0, w1), (g0, g1), c_top, c_bot, lit, snow_px) in CITY:
        v_hi = yrow(y1, d)                              # the layer's highest shaft top
        ramp = Ramp([(v_hi - 60, c_top), (v_hi, c_top), (v_hi + (H - v_hi) * 0.45, mix(c_top, c_bot, 0.5)),
                     (H + 80, c_bot)])
        rs = np.random.RandomState(int(d) + 3)
        u, i = -320.0 + rs.uniform(0, 30), 0
        tint = 0.22 if d >= 1100 else 0.1
        while u < W + 320:
            w = rs.uniform(w0, w1)
            kind = int(rs.choice([0, 1, 2, 2, 2, 3, 4, 4]))
            yt = rs.uniform(y0, y1)
            snow_col = kit.haze(mix(SNOW_COOL, SNOW_PINK, 0.35), d, yrow(yt, d)) if snow_px else None
            city_tower(kit, u, w, yt, d, ramp, kind, lit if (lit and rs.rand() < 0.55) else None, int(d) * 13 + i,
                       snow_px, snow_col, tint)
            u += w + rs.uniform(g0, g1)
            i += 1
        kit.veil(v_hi + 10, H + 40, d * 0.8, color="#48636f", a0=0.0, a1=0.16, name="veil_%d" % d)


def far_viaduct(kit):
    """a viaduct deep below in the haze (d 420, deck 205 m under the terrace), its arcade, the haze
    rising between the piers"""
    d = 420.0
    vt = yrow(-205.0, d)
    vb = vt + px_at(2.2, d)
    kit.rect(-300, vt, W + 300, vb, d, [(vt, "#30454f"), (vb, "#2c414e")], name="abyss_viaduct.fascia")
    kit.rect(-300, vt - 1.4, W + 300, vt, d - 0.01, "#3a4e58", name="abyss_viaduct.rail")
    kit.snow_cap([(-300, vt - 1.4), (W + 300, vt - 1.4)], d - 0.01, thick_px=1.2, color=kit.haze("#7d8f95", d, vt))
    pier_px = px_at(26.0, d)
    outline = [(-300, vb), (W + 300, vb), (W + 300, H + 300)]
    u = W + 300 - 20.0
    while u > -300:
        ua, ub = u - pier_px + px_at(4.0, d), u
        r = (ub - ua) / 2.0
        outline += [(ub, H + 300), (ub, vb + 6 + r * 0.9)]
        for i in range(1, 13):
            a = math.pi * i / 12.0
            outline.append(((ua + ub) / 2.0 + r * math.cos(a), vb + 6 + r * 0.9 - r * 0.9 * math.sin(a)))
        outline += [(ua, H + 300)]
        u -= pier_px
    outline.append((-300, H + 300))
    kit.slab(outline, d + 0.02, [(vb, "#2c414e"), (vb + 90, "#324957"), (941, "#3c5563")], name="abyss_viaduct.arcade")
    kit.veil(vt - 10, H + 40, d * 0.8, color="#48636f", a0=0.0, a1=0.14, name="veil_viaduct")


def far_bridges(kit):
    """tiny skybridges strung between the towers far below (city detail)"""
    for (u0, u1, y, d) in [(250, 520, -150, 720), (1110, 1330, -165, 460), (300, 610, -160, 460),
                           (1240, 1490, -140, 1100), (420, 640, -130, 300), (1150, 1420, -150, 300)]:
        v = yrow(y, d)
        th = max(1.4, px_at(1.6, d))
        kit.rect(u0, v, u1, v + th, d - 0.5, [(v, "#2f4350"), (v + th, "#2c404d")], name="far_bridge")
        kit.snow_cap([(u0, v), (u1, v)], d - 0.5, thick_px=max(0.9, px_at(0.5, d)), color=kit.haze("#7d8f95", d, v))


# ---------------------------------------------------------------------------------------------
# the hero: the corner, the triangle terrace, C's crown B on the chamfer
# ---------------------------------------------------------------------------------------------
MID = ("#1b222a", "#1b2932", "#2b414d")          # C's crowns: top, mid, frame bottom
MID_TIP = "#2f2329"
HERO = [(-200, "#1b222a"), (HZ, "#1b2830"), (VF, "#1c2a33"), (H + 80, "#2a3e4a")]
KL, KR = 1.15, 0.84                              # left facade (faces the canyon light), right facade


def hero_ramp(k):
    return [(v, mul(c, k)) for (v, c) in HERO]


def mass(kit, u0, u1, top, d, *, crown=(), spire=None, cols=MID, tip=MID_TIP, tip_h=24.0, fins=(), facet=None,
         name=None, snow=2.4, snow_col=SNOW_PINK, k=1.0, v_mid=VF):
    """one volume of a crown (a wing, the central tower, a pier): a tower flat with its own sky-lit
    tip, the shared vertical ramp below it, snow on its top and every setback"""
    t_row = top - crown_height(crown) - (spire[0] if spire else 0)
    c = tuple(mul(x, k) for x in cols)
    t = kit.tower(u0, u1, top, d, body(t_row, c[0], c[1], c[2], tip=tip, tip_h=tip_h, v_mid=v_mid), crown=list(crown),
                  spire=spire, fins=list(fins), facet=facet, name=name)
    if snow:
        snow_ledge(kit, u0, u1, top, d - 0.05, snow, snow_col)
        for (nl, nr, nt) in t["steps"]:
            snow_ledge(kit, nl, nr, nt, d - 0.05, snow * 0.9, snow_col)
    return t


def hero_lower(kit):
    """the two facades of the corner below the terrace, dropping into the haze: fins, lit slits"""
    yb = -400.0
    wall(kit, T, BL, yb, 0.0, hero_ramp(KL), z=DT + 0.4, name="hero.lower_l")
    wall(kit, T, BR, yb, 0.0, hero_ramp(KR), z=DT + 0.4, name="hero.lower_r")
    for s in np.arange(1.6, LF - 0.5, 2.6):
        wall(kit, fl(s), fl(s + 0.7), yb, 0.0, hero_ramp(KL * 1.12), z=DT + 0.35, name="hero.fin_l")
    for s in np.arange(1.2, LF - 0.5, 2.6):
        wall(kit, fr(s), fr(s + 0.5), yb, 0.0, hero_ramp(KR * 0.82), z=DT + 0.35, name="hero.slot_r")
    wall(kit, T, fl(0.35), yb, HP, hero_ramp(KL * 1.25), z=DT + 0.3, name="hero.quoin")
    for (s, rows_lit) in [(4.9, 0.75), (5.5, 0.6), (10.1, 0.7), (10.7, 0.55)]:
        slits_on(kit, fl, s, -1.5, -20.0, lit=rows_lit, seed=int(s * 10), warm=("#7c573c", "#b88058"), name="hero.slit_l")
    slits_on(kit, fr, 5.4, -1.5, -20.0, lit=0.5, seed=77, warm=("#66574f", "#9a7656"), name="hero.slit_r")


def slits_on(kit, face, s, y_top, y_bot, *, lit=0.7, seed=0, warm=("#7c573c", "#b88058"), name="slits", w_m=0.45,
             pane_m=1.6, gap_m=0.9):
    """a column of slit windows on a receding facade at facade distance s, from y_top down to y_bot"""
    rs = np.random.RandomState(seed)
    y = y_top
    p0, p1 = face(s), face(s + w_m)
    while y - pane_m > y_bot:
        if rs.rand() < lit:
            vt = min(pr(p0[0], y, p0[1])[1], pr(p1[0], y, p1[1])[1])
            vb = max(pr(p0[0], y - pane_m, p0[1])[1], pr(p1[0], y - pane_m, p1[1])[1])
            wall(kit, p0, p1, y - pane_m, y, [(vt, warm[0]), (vb, warm[1])], z=min(p0[1], p1[1]) - 0.06,
                 name=name, emissive=True)
        y -= pane_m + gap_m


def hero_sides(kit):
    """the two receding side faces beside the chamfer, from the terrace up to the crown base's
    setback: the corner's facades continue up here, fins, a lit slit pair, snow on the setback"""
    wall(kit, A, BL, 0.0, Y1, hero_ramp(KL), z=DW + 1.5, name="hero.side_l")
    wall(kit, B, BR, 0.0, Y1, hero_ramp(KR), z=DW + 1.5, name="hero.side_r")
    for s in np.arange(SA + 1.0, LF - 0.4, 2.6):
        wall(kit, fl(s), fl(s + 0.7), 0.0, Y1, hero_ramp(KL * 1.12), z=DW + 1.45, name="hero.fin_ul")
    for s in np.arange(SA + 1.2, LF - 0.4, 2.6):
        wall(kit, fr(s), fr(s + 0.5), 0.0, Y1, hero_ramp(KR * 0.82), z=DW + 1.45, name="hero.slot_ur")
    for (s, rows_lit) in [(SA + 3.6, 0.8), (SA + 4.2, 0.7)]:
        slits_on(kit, fl, s, Y1 - 1.2, 0.6, lit=rows_lit, seed=int(s * 7), warm=("#76604f", "#b0835c"),
                 name="hero.slit_ul", pane_m=1.8, gap_m=0.8)
    snow_line3(kit, A, BL, Y1, px_at(0.12, DW), SNOW_PINK, z=DW + 1.4, name="hero.side_l.snow", seed=11)
    snow_line3(kit, B, BR, Y1, px_at(0.12, DW), mix(SNOW_PINK, SNOW_COOL, 0.3), z=DW + 1.4, name="hero.side_r.snow",
               seed=13)


def hero_crown(kit):
    """C's crown B on the chamfer (d DW): a wide base (the chamfer wall's sides) with a setback,
    two wings (the right one higher, with a pinnacle), a central tower rising from the terrace
    with three setbacks and a stepped spire, piers through the tiers, lit strips cool at the top
    and warm at their feet, slit columns. The only thing that rises into the sky."""
    d = DW
    s = CS
    mass(kit, cbu(1166), cbu(1440), cbv(372), d + 0.04, fins=[(cbu(1166), cbu(1180), 1.2), (cbu(1426), cbu(1440), 0.82)],
         name="crown.base")
    mass(kit, cbu(1166), cbu(1236), cbv(318), d + 0.02, crown=[(12 * s, 10 * s, 30 * s, "slant")],
         fins=[(cbu(1166), cbu(1178), 1.22)], name="crown.wing_l")
    mass(kit, cbu(1372), cbu(1440), cbv(290), d + 0.02, crown=[(10 * s, 12 * s, 34 * s)], spire=(46 * s, 4 * s, "needle"),
         tip_h=60, fins=[(cbu(1426), cbu(1440), 0.8)], name="crown.wing_r")
    t = mass(kit, cbu(1222), cbu(1386), cbv(236), d, crown=[(18 * s, 60 * s), (16 * s, 46 * s), (13 * s, 36 * s, "slant")],
             spire=(96 * s, 34 * s, "stepped"), tip_h=110, fins=[(cbu(1222), cbu(1236), 1.22), (cbu(1372), cbu(1386), 0.8)],
             name="crown")
    for (u0, u1) in ((1262, 1268), (1340, 1346)):
        kit.rect(cbu(u0), cbv(176), cbu(u1), VF + 1, d - 0.02, [(cbv(176), "#232a31"), (HZ, "#1f2b33"), (VF, "#22313b")],
                 name="crown.pier")
    for u0 in (1274, 1286, 1314, 1326):
        lit_strip(kit, cbu(u0), cbu(u0 + 7), cbv(182), cbv(232), d - 0.03, name="crown.strip")
    for u0 in (1244, 1352):
        lit_strip(kit, cbu(u0), cbu(u0 + 6), cbv(246), cbv(330), d - 0.03, cool="#36424a", warm="#9a7254", hot="#b8845a",
                  name="crown.strip_lo")
    for su in (1196, 1410):
        kit.slits(cbu(su), cbv(384), cbv(500), d, w=3.6, pane_m=3.0, gap_m=1.0, lit=0.6, seed=int(su),
                  warm=("#66574f", "#b8865c"), haze=0.0, z=d - 0.04)
    return t


def lounge(kit):
    """The warm focal point: the glazed observation lounge at the foot of the central tower (C's
    kiosk), its door at the left, open onto the terrace."""
    d = DW - 0.1
    vf = VF
    cu = (UA + UB) / 2 - 4
    h = px_at(3.4, DW)                                  # glass height
    dr0, dr1 = cu - 92, cu - 64                         # door
    g0, g1 = cu - 58, cu + 70                           # glass
    fr0, fr1 = dr0 - 10, g1 + 10
    kit.slab([(fr0, vf), (fr0, vf - h - 6), (fr0 + 10, vf - h - 6), (fr0 + 10, vf - h - 12), (fr0 + 24, vf - h - 12),
              (fr0 + 24, vf - h - 18), (fr1 - 24, vf - h - 18), (fr1 - 24, vf - h - 12), (fr1 - 10, vf - h - 12),
              (fr1 - 10, vf - h - 6), (fr1, vf - h - 6), (fr1, vf)], d, [(vf - h - 18, "#20282e"), (vf, "#161e23")],
             name="lounge.frame")
    kit.rect(dr0 - 2, vf - h - 2, g1 + 2, vf, d - 0.01, [(vf - h, "#121a1f"), (vf, "#141c21")], name="lounge.recess")
    kit.rect(g0, vf - h, g1, vf - 1, d - 0.02, [(vf - h, "#8a5c3c"), (vf - h * 0.7, "#b77c4c"), (vf - h * 0.28, "#d99a5e"),
                                                (vf - 1, "#e3a86c")], emissive=True, name="lounge.interior")
    kit.rect(g0, vf - h * 0.26, g1, vf - h * 0.19, d - 0.025, [(vf - h * 0.26, "#4a3220"), (vf - h * 0.19, "#3a2818")],
             name="lounge.counter")
    kit.person(g0 + 76, vf - h * 0.21, d, "counter", height_px=px_at(1.45, DW), color="#1d130c", z=d - 0.026,
               name="lounge.attendant", flip=True)
    nm = 5
    pw = (g1 - g0) / nm
    for lu in (g0 + pw * 1.5, g0 + pw * 4.0):
        kit.rect(lu - 0.4, vf - h, lu + 0.4, vf - h * 0.78, d - 0.027, "#4a3422", name="lounge.lamp_cord")
        kit.lamp(lu, vf - h * 0.75, d - 0.028, r_px=2.2, color="#f0c080", core="#fff0d0", halo=4.0, halo_alpha=0.5,
                 spill=None, shade="#3a2a1c")
    kit.add([[(g0 + k * pw - 1.1, vf - h), (g0 + k * pw + 1.1, vf - h), (g0 + k * pw + 1.1, vf - 1),
              (g0 + k * pw - 1.1, vf - 1)] for k in range(1, nm)], d - 0.03, "#2a1d14", name="lounge.mullions")
    for k in range(nm):
        u = g0 + k * pw + pw / 2
        kit.slab([(u - pw * 0.38, vf - h), (u, vf - h - 5), (u + pw * 0.38, vf - h)], d - 0.02, "#a8774f", emissive=True,
                 name="lounge.fan")
    kit.rect(dr0, vf - h * 0.92, dr1, vf, d - 0.02, [(vf - h * 0.92, "#b88050"), (vf, "#dca064")], emissive=True,
             name="lounge.door")
    kit.rect(dr1 - 6, vf - h * 0.92, dr1, vf, d - 0.03, "#33271f", name="lounge.door_leaf")
    snow_ledge(kit, fr0 + 24, fr1 - 24, vf - h - 18, d - 0.05, 1.8, "#a08c88")
    snow_ledge(kit, fr0, fr1, vf - h - 6, d - 0.05, 1.2, "#a08c88", droop=0.3)
    kit.lamp((dr0 + dr1) / 2, vf - h - 1, d - 0.2, r_px=1.6, halo=5.0, halo_alpha=0.6, spill=None, shade="#14191d")
    kit.person(dr0 + 11, vf + 0.3, DW - 0.4, "stairs", color="#17110d", z=d - 0.3, name="lounge.figure")
    kit.glow((dr0 + g1) / 2, vf - h * 0.45, d - 0.3, 130, "#a0603a", 0.22, sy=0.5, name="lounge.halo")
    return vf, (g0, g1, dr0, dr1)


def terrace(kit):
    """the triangle: the floor between the parapets, snow on it, the parapets (low deco bands with
    a coping, a snow line, a stepped pylon at the tip)"""
    tri = [pr(A[0], 0, A[1]), pr(B[0], 0, B[1]), pr(T[0], 0, T[1])]
    vA, vT = tri[0][1], tri[2][1]
    kit.add(tri, DW - 1, [(vA, "#5f7279"), (vT, "#8a9ca2")], z=DW - 0.6, dv=[A[1], B[1], T[1]], name="terrace.floor")
    kit.add(tri, DW - 1, [(vA - 2, "#7d8f95"), (vA + 14, "#8c9ea3"), (vT, "#aab8bb")], z=DW - 0.59, alpha=0.92, soft=0.6,
            dv=[A[1], B[1], T[1]], snow=True, name="terrace.snow")
    for (end, k, nm) in ((A, KL, "l"), (B, KR, "r")):
        wall(kit, T, end, -0.25, HP, [(pr(T[0], HP, T[1])[1] - 30, mul("#1e2a32", k)), (pr(T[0], 0, T[1])[1], mul("#1a2730", k))],
             z=DT + 0.05, name="parapet_%s.face" % nm)
        wall(kit, T, end, HP - 0.16, HP, mul("#2a3a44", k), z=DT + 0.04, name="parapet_%s.coping" % nm)
        wall(kit, T, end, HP - 0.26, HP - 0.16, mul("#121a20", k), z=DT + 0.04, name="parapet_%s.shadow" % nm)
        snow_line3(kit, T, end, HP, px_at(0.16, DT), "#9daeb2" if nm == "l" else "#8c9ea3", z=DT + 0.03,
                   name="parapet_%s.snow" % nm, seed=3 if nm == "l" else 5)
    u_t, _ = pr(T[0], 0, T[1])
    vt0 = pr(T[0], -0.25, T[1])[1]
    for i, (hw, top) in enumerate([(0.55, HP + 0.25), (0.40, HP + 0.55), (0.26, HP + 0.85)]):
        pw = px_at(hw, DT)
        vtop = pr(T[0], top, DT)[1]
        kit.slab([(u_t - pw, vt0), (u_t - pw, vtop), (u_t + pw, vtop), (u_t + pw, vt0)], DT - 0.1,
                 [(vtop, mul("#24323b", 1.0 - 0.06 * i)), (vt0, "#1a252d")], name="pylon.%d" % i)
        kit.rect(u_t, vtop, u_t + pw, vt0, DT - 0.105, [(vtop, "#151f26"), (vt0, "#121b21")], name="pylon.%d.side" % i)
        snow_ledge(kit, u_t - pw, u_t + pw, vtop, DT - 0.12, 1.6, "#a6b4b8", droop=0.3)


def floor_at(u, v):
    """plan point (x, d) of the terrace floor (y 0) seen at pixel (u, v)"""
    d = LK.depth_for_row(v, 0.0)
    return ((u - LK.U0) * d / LK.F, d)


def terrace_details(kit, vf, lg):
    g0, g1, dr0, dr1 = lg
    tri = [pr(A[0], 0, A[1]), pr(B[0], 0, B[1]), pr(T[0], 0, T[1])]
    kit.add(tri, DW - 1, {"type": "radial", "center": [(dr0 + g1) / 2, vf + 2], "radius": [190, 34],
                          "stops": [[0.0, "#c08e64", 0.85], [0.45, "#a47d5d", 0.55], [1.0, "#8a6a52", 0.0]]},
            z=DW - 0.58, snow=True, soft=0.6, dv=[A[1], B[1], T[1]], name="terrace.snow_amber")
    # the walker (the game's player) out near the tip, looking down; the trail of prints from the
    # lounge door, across the terrace
    u_w, v_w = pr(XT + 0.35, 0.0, DT + 2.7)
    d_w = DT + 2.7
    door = ((dr0 + dr1) / 2, vf + 2.5)
    path = [door, (door[0] + 30, vf + 9), (door[0] + 80, vf + 18), (u_w - 26, v_w - 4.5), (u_w - 9, v_w - 0.6)]
    kit.footprints(path, y=0.0, alpha=0.85, color="#56656c", name="terrace.prints", min_px=1.1)
    kit.person(u_w, v_w, d_w, "walker", color="#0b1014", z=DT + 2.0, name="player")
    return (u_w, v_w, d_w)


# ---------------------------------------------------------------------------------------------
# near frame: NL (the neighboring tower the camera stands on, d 18), NR (a monumental pier, d 14)
# ---------------------------------------------------------------------------------------------
def near_frame(kit):
    face = [(-300, "#0e151b"), (200, "#0f161c"), (600, "#111a20"), (941, "#142028")]
    side = [(-300, "#172026"), (300, "#19232a"), (941, "#1e2c35")]
    kit.slab([(-300, H + 300), (-300, -300), (150, -300), (150, 118), (214, 118), (214, H + 300)], NL_D, face, name="NL")
    kit.rect(200, 118, 214, H + 300, NL_D - 0.05, side, name="NL.side")
    kit.rect(138, -300, 150, 118, NL_D - 0.05, side, name="NL.side_hi")
    kit.rect(84, -300, 92, H + 300, NL_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="NL.slot")
    kit.rect(92, 118, 200, H + 300, NL_D - 0.04, [(118, "#10181e"), (500, "#121c22"), (941, "#16232b")], name="NL.plane")
    snow_ledge(kit, 150, 214, 118, NL_D - 0.1, 3.0)
    panes(kit, 22, 160, NL_D - 0.1, 2, 2, 11.0, 96.0, 7.0, 8.0, "11", name="NL.win_hi")
    panes(kit, 116, 236, NL_D - 0.1, 2, 2, 11.0, 104.0, 7.0, 8.0, "10", name="NL.win_mid")
    panes(kit, 30, 672, NL_D - 0.1, 2, 2, 11.0, 110.0, 7.0, 8.0, "1101", name="NL.win_lo")
    kit.rect(1500, -300, W + 300, H + 300, NR_D, face, name="NR")
    kit.rect(1500, -300, 1528, H + 300, NR_D - 0.05, side, name="NR.pilaster")
    kit.rect(1566, -300, 1574, H + 300, NR_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="NR.slot")
    kit.rect(1528, -300, 1566, H + 300, NR_D - 0.04, [(-300, "#10171d"), (440, "#121b21"), (941, "#16222a")], name="NR.plane")
    panes(kit, 1602, 70, NR_D - 0.1, 2, 2, 12.0, 112.0, 7.0, 9.0, "1110", name="NR.win_hi")
    panes(kit, 1610, 640, NR_D - 0.1, 2, 2, 12.0, 120.0, 7.0, 9.0, "0111", name="NR.win_lo")


# ---------------------------------------------------------------------------------------------
# snow falling (C's painted flakes)
# ---------------------------------------------------------------------------------------------
SNOW_ARGS = dict(n=2400, seed=7, d_near=5.0, d_far=420.0, size_m=0.035, mix=(0.035, 0.45), col_near="#a6b4b8",
                 col_far="#7d8f95", col_sky="#c09ea2", opacity=0.9)


def snowfall_painted(kit, base, lamps=()):
    """Falling snow as the kit paints it (depth mix, size by depth, hazed, occluded by nearer
    layers), but each flake reads the frame behind it: in front of the red sky it is a faint
    pinkish speck (backlit), against dark masses a pale cool dot, amber near the lamps."""
    a = SNOW_ARGS
    img = np.asarray(base, np.float64) / 255.0
    rs = np.random.RandomState(a["seed"])
    n = a["n"]
    nn, nm = int(n * a["mix"][0]), int(n * a["mix"][1])
    dn = a["d_near"]
    ds = np.concatenate([dn * (1 + rs.rand(nn)), np.exp(rs.uniform(math.log(2 * dn), math.log(30.0), nm)),
                         np.exp(rs.uniform(math.log(30.0), math.log(a["d_far"]), n - nn - nm))])
    us = rs.uniform(-60, W + 60, n)
    vs = rs.uniform(-60, H + 60, n)
    prim = kit._prim("snowfall", "snowfall", dn, dict(a, lamps=list(lamps), painted="sky-aware"))
    for i in range(n):
        dd, u, v = float(ds[i]), float(us[i]), float(vs[i])
        size = a["size_m"] * 1000.0 / dd
        spx = min(max(size, 1.0), 8.0)
        al = min(max(size / spx, 0.22), 1.0) * a["opacity"]
        bg = img[int(np.clip(v, 0, H - 1)), int(np.clip(u, 0, W - 1))]
        red = bg[0] - max(bg[1], bg[2])
        lum = float(bg @ np.array([0.2126, 0.7152, 0.0722]))
        t = float(np.clip((dd - 4.0) / 56.0, 0, 1))
        if red > 0.1:
            c = mix(a["col_sky"], "#%02x%02x%02x" % tuple(int(x * 255) for x in bg), 0.35 + 0.4 * t)
            al *= 0.5 if dd < 12 else 0.32
        else:
            c = kit.haze(mix(a["col_near"], a["col_far"], t), dd, v, u)
            al *= float(np.clip(1.3 - lum * 2.4, 0.3, 1.0))
        for (lu, lv, ld, lr) in lamps:
            if abs(ld - dd) < ld * 0.6 and (u - lu) ** 2 + (v - lv) ** 2 < lr * lr:
                w = 1.0 - math.sqrt((u - lu) ** 2 + (v - lv) ** 2) / lr
                c = mix(c, PAL["snow_amber"][1], 0.85 * w * w)
        r = spx / 2.0
        f = {"type": "radial", "center": [u, v], "radius": [r, r],
             "stops": [[0.0, c, 1.0], [0.3, c, 1.0], [1.0, c, 0.0]]}
        kit.add([(u - r, v - r), (u + r, v - r), (u + r, v + r), (u - r, v + r)], dd, f, prim=prim, name="flake",
                z=dd, alpha=al, kind="flake", snow=True)


def build(kit):
    paint_sky(kit)
    city(kit)
    far_viaduct(kit)
    far_bridges(kit)
    hero_lower(kit)
    hero_sides(kit)
    hero_crown(kit)
    vf, lg = lounge(kit)
    terrace(kit)
    walker = terrace_details(kit, vf, lg)
    near_frame(kit)
    return kit, vf, lg, walker


def main():
    out_png = sys.argv[1] if len(sys.argv) > 1 else OUT_PNG     # a test render elsewhere skips the export
    t0 = time.time()
    kit = Kit("rooftops")
    kit, vf, lg, walker = build(kit)
    base = kit.render()
    g0, g1, dr0, dr1 = lg
    snowfall_painted(kit, base, lamps=[((dr0 + g1) / 2, vf - 30, DW, 150)])
    t1 = time.time()
    kit.render(out_png)
    t2 = time.time()
    if out_png == OUT_PNG:
        kit.export_json(OUT_JSON)
    print("build %.1fs  render %.1fs  parts %d  -> %s" % (t1 - t0, t2 - t1, len(kit.parts), out_png))
    print("corner u %.0f v %.0f | A %s B %s | DW %.1f | Y1 %.1f m | walker %s" % (
        pr(XT, 0, DT)[0], pr(XT, 0, DT)[1], tuple(round(x) for x in pr(A[0], 0, DW)),
        tuple(round(x) for x in pr(B[0], 0, DW)), DW, Y1, tuple(round(x, 1) for x in walker)))


if __name__ == "__main__":
    main()
