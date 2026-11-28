"""Dark Deco, scene 2 "rooftops", concept c: AMONG THE CROWNS.

At the very top of the city. The walker crosses a narrow skywalk (S1, d 42..45, deck y 0) strung
between two crowns at mid-distance: crown A at the left (d 41), crown B at the right (d 47) with
the lit observation kiosk at deck level (the warm focal point). A second, farther skywalk (S2,
d 165, y +16) crosses between two far crowns high against the sky. Crowns and spires stack in
four layers against a vast super-red sky with painted cloud bands; the city far below sinks under
the horizon and dissolves in teal haze, lighter toward the bottom. A near slab with one setback
(NL, d 20) frames the left edge, a monumental slab (NR, d 15) the right edge. Snow falls; snow
lies on every ledge, rail and on the deck; a trail of footprints follows the walker.

Every element is a flat layer at a stated depth (tools/layerkit.py), so the frame can be built
in Godot 1:1 from rooftops_c.json. Camera: the game camera, (0, 5.2, 0) looking -Z, f 1000 px,
principal point (530, 440), horizon v 440.

run:  python concepts/rooftops_c.py      -> concepts/rooftops_c.png + concepts/rooftops_c.json
"""
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, r"C:/code/darkdeco/tools")
from layerkit import Kit, PAL, mul, mix, row_of, px_at, H, W  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_PNG = os.path.join(HERE, "rooftops_c.png")
OUT_JSON = os.path.join(HERE, "rooftops_c.json")

HZ = 440.0                      # horizon row
S1_D, S1_W = 42.0, 3.0          # walker's skywalk: near edge depth, deck width (m); deck y = 0
S2_D, S2_Y = 165.0, 16.0        # far skywalk: depth, deck height
CA_D, CB_D = 41.0, 47.0         # crown A, crown B (front faces)
NL_D, NR_D = 20.0, 15.0         # near frame slabs

SNOW_PINK = "#8d7880"           # snow on top edges facing the red sky
SNOW_PINK_HI = "#9c8890"
SNOW_COOL = "#8c9ea3"


# ---------------------------------------------------------------------------------------------
# helpers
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


def lit_strip(kit, u0, u1, v0, v1, d, *, cool="#3c4a52", warm="#b07c56", hot="#c98e60", name="strip"):
    """a tall lit window strip, cool at its top, warm at its foot (the painting's tower strips)"""
    kit.rect(u0, v0, u1, v1, d, [(v0, cool), (v0 + (v1 - v0) * 0.35, mix(cool, warm, 0.25)),
                                 (v1 - (v1 - v0) * 0.18, warm), (v1, hot)], emissive=True, name=name)


def panes(kit, u0, v0, d, cols, rows, pw, ph, gu, gv, lit, *, warm=("#a86f45", "#d19158"), name="panes"):
    """tall narrow warm panes in a grid without a frame (the wall shows between them)"""
    kit.windows(u0, v0, u0 + cols * pw + (cols - 1) * gu, v0 + rows * ph + (rows - 1) * gv, d, cols, rows,
                gap=(gu, gv), lit=lit, warm=warm, haze=0.0, name=name)


# ---------------------------------------------------------------------------------------------
# sky
# ---------------------------------------------------------------------------------------------
def paint_sky(kit):
    kit.sky([(-320, "#2a0f13"), (-120, "#33121a"), (0, "#3d151a"), (70, "#4f1b21"), (140, "#64212a"),
             (205, "#76242a"), (260, "#87282c"), (310, "#982c2e"), (352, "#a8322f"), (388, "#b73a34"),
             (414, "#c4483a"), (430, "#bc4a3e"), (442, "#94464a"), (456, "#634e5a"), (476, "#4a5462"),
             (560, "#425664"), (1500, "#425664")])
    # cloud bands: flat darker maroon tongues rising to the right with torn edges, in clusters;
    # darkest high up, thinner and sparser toward the hot band (the painting's sky, in super-red)
    clouds = [
        # v, u0, u1, thick, color, slope, strokes
        (8, -240, 300, 62, "#2b0f16", -0.06, 8), (26, 250, 650, 50, "#2d1017", -0.07, 7),
        (4, 560, 1010, 58, "#2b0f16", -0.05, 8), (30, 940, 1380, 46, "#2d1017", -0.06, 6),
        (10, 1300, 1920, 60, "#2b0f16", -0.05, 8),
        (98, 100, 430, 30, "#38131a", -0.09, 5), (86, 520, 830, 26, "#38131a", -0.08, 4),
        (112, 870, 1250, 32, "#3b141b", -0.1, 5), (80, 1280, 1620, 24, "#38131a", -0.08, 4),
        (160, 230, 560, 22, "#481920", -0.1, 4), (148, 640, 870, 16, "#481920", -0.12, 3),
        (188, 930, 1270, 20, "#4f1b21", -0.1, 3), (170, 1360, 1660, 18, "#4b1a20", -0.08, 3),
        (236, 370, 630, 12, "#5c2127", -0.12, 2), (262, 720, 990, 12, "#64252b", -0.11, 2),
        (250, 1170, 1430, 10, "#60232a", -0.1, 2),
        (318, 520, 740, 7, "#7a282d", -0.14, 1), (346, 820, 1020, 6, "#8c2d2f", -0.12, 1),
        (366, 1240, 1400, 5, "#9c312f", -0.1, 1),
    ]
    for i, (v, u0, u1, th, col, sl, n) in enumerate(clouds):
        kit.cloud(v, u0, u1, th, col, seed=101 + i * 3, slope=sl, strokes=n, rag=0.55, name="cloud_%02d" % i)


# ---------------------------------------------------------------------------------------------
# far crowns above the horizon (layers F4..F2), F1 + the far skywalk S2
# ---------------------------------------------------------------------------------------------
def far_tower(kit, u0, u1, top, d, cols, *, crown=(), spire=None, tip=None, tip_h=10.0, slits=(), lit=0.8,
              warm=None, fins=(), name=None, seed=0, facet=None):
    c_top, c_mid, c_bot = cols
    t_row = top - crown_height(crown) - (spire[0] if spire else 0)
    f = body(t_row, c_top, c_mid, c_bot, tip=tip, tip_h=tip_h)
    t = kit.tower(u0, u1, top, d, f, crown=list(crown), spire=spire, fins=list(fins), name=name, facet=facet)
    for (su, sv0, sv1) in slits:
        kit.slits(su, sv0, sv1, d, lit=lit, seed=seed, warm=warm, haze=0.0, z=d - 0.05)
    return t


def far_layers(kit):
    """High above the city: the far crowns sink just under the horizon, only the supertall
    towers rise into the sky, so the hot band glows along the whole horizon."""
    # ---- F4: the farthest line (d 2200) straddling the horizon, a few needles poking up
    rs = np.random.RandomState(4)
    u = -280.0
    i = 0
    while u < W + 280:
        w = rs.uniform(26, 74)
        top = rs.uniform(432, 447)
        cr = [(w * 0.2, rs.uniform(2, 5))] if rs.rand() < 0.45 else []
        sp = (rs.uniform(10, 26), rs.uniform(1.2, 2.4), "needle") if rs.rand() < 0.22 else None
        far_tower(kit, u, u + w, top, 2200, ("#5a4a55", "#4f5663", "#465a67"), crown=cr, spire=sp,
                  tip="#6a434c", tip_h=8, name="f4_%d" % i)
        u += w + rs.uniform(0, 26)
        i += 1
    # ---- F3 (d 1000): only the supertall rise above the horizon: slender, needles, violet tips
    #   (u0, width, shaft top, kind): 1 crown + mast, 2 stepped crown + needle
    f3 = [(-150, 60, 380, 1), (236, 32, 362, 2), (522, 30, 376, 2), (716, 38, 352, 2), (868, 32, 384, 1),
          (1092, 30, 368, 2), (1446, 36, 350, 2), (1580, 40, 372, 1)]
    for i, (u0, w, top, k) in enumerate(f3):
        if k == 2:
            cr, sp = [(w * 0.18, w * 0.6), (w * 0.16, w * 0.4)], (w * 1.7, 2.2, "needle")
        else:
            cr, sp = [(w * 0.2, w * 0.5, "slant")], (w * 0.5, 2.6, "mast")
        far_tower(kit, u0, u0 + w, top, 1000, ("#4b3f4b", "#3f505d", "#405663"), crown=cr, spire=sp,
                  tip="#5c3640", tip_h=22, fins=[(u0 + w * 0.7, u0 + w, 0.9)],
                  slits=[(u0 + w * 0.5, top + 6, top + 44)], lit=0.6, warm=("#6a5755", "#8c6c5c"),
                  name="f3_%d" % i, seed=i)
    # ---- F2 (d 420): tall stepped crowns rising into the sky, the vertical accents
    f2 = [(496, 58, 344, [(8, 36), (7, 22, "slant")], (64, 3, "needle")),
          (1050, 66, 328, [(9, 40), (8, 26)], (58, 6, "stepped")),
          (1452, 80, 300, [(11, 44), (10, 28, "slant")], (70, 4, "needle")),
          (172, 76, 318, [(10, 40), (9, 24)], (60, 4, "needle"))]
    for i, (u0, w, top, cr, sp) in enumerate(f2):
        far_tower(kit, u0, u0 + w, top, 420, ("#3a374a", "#34475a", "#385060"), crown=cr, spire=sp, tip="#523039",
                  tip_h=30, fins=[(u0 + w * 0.36, u0 + w * 0.43, 1.12), (u0 + w * 0.8, u0 + w, 0.86)],
                  slits=[(u0 + w * 0.22, top + 14, top + 72), (u0 + w * 0.6, top + 20, top + 60)],
                  lit=0.7, warm=("#6c5a55", "#9a7a62"), name="f2_%d" % i, seed=10 + i)


def far_skywalk(kit):
    """F1 crowns (d 160..172) and the far skywalk S2 strung between them, high against the sky."""
    cols = ("#2b2c38", "#2c3d49", "#344c5b")
    warm = ("#76604f", "#b0835c")
    tip = "#41283a"
    sn = dict(snow=1.3, snow_col="#7a626c")
    # F1a (d 160): base, two wings, a central tower with a chamfered crown and a stepped spire
    mass(kit, 596, 690, 352, 160.04, cols=cols, tip=tip, fins=[(676, 690, 0.84)], name="f1a.base", **sn)
    mass(kit, 596, 618, 328, 160.02, cols=cols, tip=tip, crown=[(6, 12, "slant")], name="f1a.wing_l", **sn)
    mass(kit, 670, 690, 338, 160.02, cols=cols, tip=tip, crown=[(5, 10)], spire=(16, 1.6, "needle"), name="f1a.wing_r", **sn)
    a = mass(kit, 612, 676, 300, 160.0, cols=cols, tip=tip, tip_h=60, crown=[(9, 36), (8, 22, "slant")],
             spire=(70, 6, "stepped"), fins=[(612, 620, 1.18), (640, 645, 1.14), (668, 676, 0.84)], name="f1a", **sn)
    for su in (628, 657):
        kit.slits(su, 312, 440, 160, lit=0.8, seed=int(su), warm=warm, haze=0.0, z=159.95)
    # F1b (d 172): base, a wing with a pinnacle, a tall central tower with a needle
    mass(kit, 934, 1020, 344, 172.04, cols=cols, tip=tip, fins=[(934, 946, 0.84)], name="f1b.base", **sn)
    mass(kit, 934, 954, 324, 172.02, cols=cols, tip=tip, crown=[(5, 10, "slant")], name="f1b.wing_l", **sn)
    mass(kit, 1002, 1020, 314, 172.02, cols=cols, tip=tip, crown=[(4, 12)], spire=(22, 1.6, "needle"), name="f1b.wing_r", **sn)
    b = mass(kit, 950, 1006, 288, 172.0, cols=cols, tip=tip, tip_h=60, crown=[(8, 40), (7, 26)],
             spire=(92, 3.4, "needle"), fins=[(950, 958, 1.18), (976, 981, 1.14), (998, 1006, 0.84)], name="f1b", **sn)
    for su in (966, 991):
        kit.slits(su, 300, 440, 172, lit=0.8, seed=int(su), warm=warm, haze=0.0, z=171.95)
    # S2: the deck is above the eye, so we see its fascia, its rail line and an arch rib under it
    v_top = row_of(S2_Y, S2_D)
    fas = px_at(1.5, S2_D)
    u_l, u_r = 690.0, 934.0
    kit.rect(u_l - 4, v_top, u_r + 4, v_top + fas, S2_D, [(v_top, "#2c3440"), (v_top + fas, "#27303b")], name="s2.fascia")
    rail_v = row_of(S2_Y + 1.1, S2_D)
    posts = [[(u - 0.45, rail_v), (u + 0.45, rail_v), (u + 0.45, v_top), (u - 0.45, v_top)] for u in np.arange(698, 930, 12.0)]
    kit.add(posts + [[(u_l, rail_v - 0.55), (u_r, rail_v - 0.55), (u_r, rail_v + 0.55), (u_l, rail_v + 0.55)]],
            S2_D + 0.5, "#2c3541", name="s2.rail")
    top, bot = [], []
    for i in range(49):
        t = i / 48.0
        u = u_l + (u_r - u_l) * t
        sag = 1.0 - (2 * t - 1) ** 2                       # 0 at the springings, 1 at mid-span
        top.append((u, v_top + fas - 0.4 + (1 - sag) * 30))
        bot.append((u, v_top + fas + 2.6 + (1 - sag) * 35))
    kit.slab(top + bot[::-1], S2_D + 0.2, [(v_top, "#29323e"), (v_top + 40, "#2d3946")], name="s2.arch")
    hang = []
    for u in np.arange(712, 918, 17.0):
        t = (u - u_l) / (u_r - u_l)
        sag = 1.0 - (2 * t - 1) ** 2
        vb = v_top + fas + (1 - sag) * 30
        if vb - (v_top + fas) > 2:
            hang.append([(u - 0.6, v_top + fas - 0.5), (u + 0.6, v_top + fas - 0.5), (u + 0.6, vb + 1), (u - 0.6, vb + 1)])
    kit.add(hang, S2_D + 0.3, "#2a333e", name="s2.hangers")
    kit.snow_cap([(u_l, rail_v - 0.55), (u_r, rail_v - 0.55)], S2_D, thick_px=0.9, color="#7c6870", soft=0.3)
    # a tiny figure on S2, walking left
    kit.person(812, v_top - 0.3, S2_D + 1.0, "bridge", flip=True, color="#272c36", z=S2_D + 0.4, name="s2.person")
    return a, b


# ---------------------------------------------------------------------------------------------
# the city far below: crowns sinking under the horizon, dissolving in teal haze (lighter below)
# ---------------------------------------------------------------------------------------------
DEEP = [
    # d, shaft-top rows, widths, gaps (px), color at the top, at the frame bottom, lit slit colors
    (2400, (443, 452), (14, 34), (0, 14), "#44535f", "#4a6270", None),
    (1300, (449, 468), (16, 40), (2, 20), "#3c4e5b", "#47606e", ("#57636a", "#66696a")),
    (700, (458, 502), (18, 44), (6, 30), "#354856", "#435c6a", ("#5b6569", "#7a7268")),
    (380, (482, 572), (22, 52), (12, 46), "#2e4250", "#3f5866", ("#5f686b", "#8a7a6a")),
    (210, (562, 690), (26, 60), (22, 76), "#283c49", "#3a5361", ("#66696a", "#98806a")),
    (120, (690, 860), (30, 70), (48, 130), "#21343f", "#344c5a", ("#6c6c6a", "#a4866a")),
]


def deep_tower(kit, u, w, top, d, c_top, c_bot, kind, lit, seed):
    """one slender tower of the city below: its crown sinks under the horizon, its shaft
    dissolves in the haze rising from below"""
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
    mid = top + (H - top) * 0.45
    f = [(t_row - 1, mix(c_top, "#4a3a46", 0.22)), (top, c_top), (mid, mix(c_top, c_bot, 0.5)), (H + 80, c_bot)]
    fins = [(u + w * 0.44, u + w * 0.52, 1.1)] if w > 40 else []
    kit.tower(u, u + w, top, d, f, crown=cr, spire=sp, fins=fins, facet=(u + w * 0.74, 0.9), name="deep%d_%d" % (d, int(u)))
    if lit:
        rs = np.random.RandomState(seed)
        su = u + w * rs.uniform(0.3, 0.6)
        sv0 = top + rs.uniform(10, 50)
        # a pair of small lit slits, like the painting's abyss windows
        pw, ph = max(1.2, px_at(0.42, d)), max(2.6, px_at(1.15, d))
        gu, gv = max(0.9, px_at(0.32, d)), max(1.6, px_at(0.62, d))
        rows = rs.randint(2, 6)
        v1 = min(H + 30, sv0 + rows * ph + (rows - 1) * gv)
        kit.windows(su - pw - gu / 2, sv0, su + pw + gu / 2, v1, d - 0.05, 2, rows, gap=(gu, gv), lit=0.8,
                    seed=seed, warm=lit, haze=0.0, name="deep%d.win" % d)


def deep_city(kit):
    kit.rect(-500, HZ - 22, W + 500, H + 400, 3000, [(HZ - 22, "#8a4a4c", 0.0), (HZ - 10, "#74484f", 0.45),
                                                    (HZ - 2, "#585060", 0.92), (HZ + 6, "#4c5462"), (HZ + 18, "#455866"),
                                                    (500, "#415765"), (700, "#445b69"), (941, "#4b6471"), (1300, "#4b6471")],
             name="deep.haze")
    for (d, (t0, t1), (w0, w1), (g0, g1), c_top, c_bot, lit) in DEEP:
        rs = np.random.RandomState(int(d) + 3)
        u, i = -320.0 + rs.uniform(0, 30), 0
        while u < W + 320:
            w = rs.uniform(w0, w1)
            kind = int(rs.choice([0, 1, 2, 2, 2, 3, 4, 4]))
            deep_tower(kit, u, w, rs.uniform(t0, t1), d, c_top, c_bot, kind,
                       lit if rs.rand() < 0.55 else None, int(d) * 13 + i)
            u += w + rs.uniform(g0, g1)
            i += 1
        kit.veil(HZ, H + 40, d * 0.8, color="#48636f", a0=0.03, a1=0.18, name="veil_%d" % d)


# ---------------------------------------------------------------------------------------------
# mid layer: crown A (left), crown B (right) with the lit kiosk, the walker's skywalk S1
# ---------------------------------------------------------------------------------------------
MID = ("#1b222a", "#1b2932", "#2b414d")          # mid crowns: top, at the horizon, at the frame bottom
MID_TIP = "#2f2329"


def mass(kit, u0, u1, top, d, *, crown=(), spire=None, cols=MID, tip=MID_TIP, tip_h=24.0, fins=(), facet=None,
         name=None, snow=2.4, snow_col=SNOW_PINK, k=1.0):
    """one volume of a crown (a wing, the central tower, a pier): a tower flat with its own sky-lit
    tip, the shared vertical ramp below it, snow on its top and every setback"""
    t_row = top - crown_height(crown) - (spire[0] if spire else 0)
    c = tuple(mul(x, k) for x in cols)
    t = kit.tower(u0, u1, top, d, body(t_row, c[0], c[1], c[2], tip=tip, tip_h=tip_h), crown=list(crown), spire=spire,
                  fins=list(fins), facet=facet, name=name)
    if snow:
        snow_ledge(kit, u0, u1, top, d - 0.05, snow, snow_col)
        for (nl, nr, nt) in t["steps"]:
            snow_ledge(kit, nl, nr, nt, d - 0.05, snow * 0.9, snow_col)
    return t


def crowns(kit):
    # ---- crown A (d 41): low wide base, a lower wing each side, a slim central tower with a
    # chamfered crown and a needle; the left end of S1
    d = CA_D
    mass(kit, 252, 474, 404, d + 0.04, fins=[(252, 264, 1.2), (462, 474, 0.82)], name="crownA.base")
    mass(kit, 252, 304, 352, d + 0.02, crown=[(10, 8, 26)], spire=(34, 3, "needle"), tip_h=40,
         fins=[(252, 262, 1.22)], name="crownA.wing_l")
    mass(kit, 428, 474, 376, d + 0.02, crown=[(12, 18, "slant")], fins=[(462, 474, 0.8)], name="crownA.wing_r")
    a = mass(kit, 300, 432, 300, d, crown=[(14, 56), (12, 42), (11, 32, "slant")], spire=(150, 11, "needle"),
             tip_h=120, fins=[(300, 312, 1.22), (420, 432, 0.8)], name="crownA")
    for u0 in (342, 352, 374, 384):
        lit_strip(kit, u0, u0 + 5, 252, 296, d - 0.03, name="crownA.strip")
    for su in (276, 318, 412, 450):
        kit.slits(su, 410, 548, d, w=3.4, pane_m=3.0, gap_m=0.9, lit=0.7, seed=int(su),
                  warm=("#6c5a50", "#c08a5c"), haze=0.0, z=d - 0.04)

    # ---- crown B (d 47): the hero crown. Two wings (the right one higher, with a pinnacle), a
    # central tower with three setbacks and a stepped spire, piers rising through the tiers, lit
    # strips cool at the top and warm at their feet
    d = CB_D
    mass(kit, 1166, 1440, 372, d + 0.04, fins=[(1166, 1180, 1.22), (1426, 1440, 0.8)], name="crownB.base")
    mass(kit, 1166, 1236, 318, d + 0.02, crown=[(12, 10, 30, "slant")], fins=[(1166, 1178, 1.22)], name="crownB.wing_l")
    mass(kit, 1372, 1440, 290, d + 0.02, crown=[(10, 12, 34)], spire=(46, 4, "needle"), tip_h=60,
         fins=[(1426, 1440, 0.8)], name="crownB.wing_r")
    b = mass(kit, 1222, 1386, 236, d, crown=[(18, 60), (16, 46), (13, 36, "slant")], spire=(96, 34, "stepped"),
             tip_h=110, fins=[(1222, 1236, 1.22), (1372, 1386, 0.8)], name="crownB")
    for (u0, u1) in ((1262, 1268), (1340, 1346)):
        kit.rect(u0, 176, u1, H + 80, d - 0.02, [(176, "#232a31"), (HZ, "#1f2d36"), (H + 80, "#2f4652")], name="crownB.pier")
    for u0 in (1274, 1286, 1314, 1326):
        lit_strip(kit, u0, u0 + 7, 182, 232, d - 0.03, name="crownB.strip")
    for u0 in (1244, 1352):
        lit_strip(kit, u0, u0 + 6, 246, 330, d - 0.03, cool="#36424a", warm="#9a7254", hot="#b8845a",
                  name="crownB.strip_lo")
    for su in (1196, 1410):
        kit.slits(su, 384, 500, d, w=3.4, pane_m=3.0, gap_m=1.0, lit=0.6, seed=int(su),
                  warm=("#66574f", "#b8865c"), haze=0.0, z=d - 0.04)
    for su in (1210, 1300, 1390):
        kit.slits(su, 640, 941 + 40, d, w=3.4, pane_m=3.0, gap_m=1.0, lit=0.5, seed=int(su) + 7,
                  warm=("#5a5e60", "#8a7866"), haze=0.0, z=d - 0.04)
    return a, b


def kiosk(kit):
    """The warm focal point: the observation kiosk in crown B's face at deck level."""
    d = CB_D - 0.1
    vf = row_of(0.0, CB_D)                            # floor line at crown B's face (v 550.6)
    # deco frame: a dark recess with a stepped crest
    kit.slab([(1190, vf), (1190, vf - 64), (1200, vf - 64), (1200, vf - 70), (1214, vf - 70), (1214, vf - 76),
              (1330, vf - 76), (1330, vf - 70), (1344, vf - 70), (1344, vf - 64), (1352, vf - 64), (1352, vf)],
             d, [(vf - 76, "#20282e"), (vf, "#161e23")], name="kiosk.frame")
    kit.rect(1198, vf - 60, 1344, vf, d - 0.01, [(vf - 60, "#121a1f"), (vf, "#141c21")], name="kiosk.recess")
    # the glass: a warm interior (dim at the top, bright at the counter), the attendant at the
    # counter (the painting's shop man), two hanging lamps, thin mullions, a fan transom
    kit.rect(1200, vf - 58, 1304, vf - 1, d - 0.02, [(vf - 58, "#8a5c3c"), (vf - 40, "#b77c4c"), (vf - 16, "#d99a5e"),
                                                     (vf - 1, "#e3a86c")], emissive=True, name="kiosk.interior")
    kit.rect(1200, vf - 15, 1304, vf - 11, d - 0.025, [(vf - 15, "#4a3220"), (vf - 11, "#3a2818")], name="kiosk.counter")
    kit.person(1262, vf - 12.5, d, "counter", height_px=22.0, color="#1d130c", z=d - 0.026, name="kiosk.attendant")
    for lu in (1228.0, 1284.0):
        kit.rect(lu - 0.4, vf - 58, lu + 0.4, vf - 46, d - 0.027, "#4a3422", name="kiosk.lamp_cord")
        kit.lamp(lu, vf - 44.5, d - 0.028, r_px=2.4, color="#f0c080", core="#fff0d0", halo=4.0, halo_alpha=0.5,
                 spill=None, shade="#3a2a1c")
    kit.add([[(1200 + k * 20.8 - 1.2, vf - 58), (1200 + k * 20.8 + 1.2, vf - 58), (1200 + k * 20.8 + 1.2, vf - 1),
              (1200 + k * 20.8 - 1.2, vf - 1)] for k in range(1, 5)], d - 0.03, "#2a1d14", name="kiosk.mullions")
    for k in range(5):
        u = 1200 + k * 20.8 + 10.4
        kit.slab([(u - 8, vf - 58), (u, vf - 63), (u + 8, vf - 58)], d - 0.02, "#a8774f", emissive=True, name="kiosk.fan")
    # door (lit) with a dark leaf ajar
    kit.rect(1306, vf - 54, 1336, vf, d - 0.02, [(vf - 54, "#b88050"), (vf, "#dca064")], emissive=True, name="kiosk.door")
    kit.rect(1306, vf - 54, 1312, vf, d - 0.03, "#33271f", name="kiosk.door_leaf")
    snow_ledge(kit, 1198, 1346, vf - 76, d - 0.05, 2.0, "#a08c88")
    snow_ledge(kit, 1190, 1352, vf - 64, d - 0.05, 1.2, "#a08c88", droop=0.3)
    # lamp over the door, the figure in the doorway, a warm halo
    kit.lamp(1321, vf - 66, d - 0.2, r_px=1.7, halo=5.5, halo_alpha=0.6, spill=None, shade="#14191d")
    kit.person(1323, vf + 0.3, CB_D - 0.4, "stairs", color="#17110d", z=d - 0.3, name="kiosk.figure")
    kit.glow(1270, vf - 28, d - 0.3, 140, "#a0603a", 0.24, sy=0.5, name="kiosk.halo")
    return vf


def skywalk(kit):
    """S1: the walker's skywalk, a thin band crossing the frame (deck y 0, d 42..45), springing
    from crown A in an arch to crown B, then running on as a terrace along crown B's face."""
    vn, vb = row_of(0, S1_D), row_of(0, S1_D + S1_W)
    vfb = row_of(-1.05, S1_D)
    s1 = kit.bridge(440, W + 220, S1_D, 0.0, width_m=S1_W, deck_m=1.05, rail_m=1.1, post_m=2.2, mid_rail=0.55,
                    top=[(vb - 0.5, "#3a4448"), (vn, "#4c5456")],
                    fascia=[(vn, "#121b20"), (vfb, "#172229")],
                    rail="#0d1418", under=[(vfb, "#141d23"), (640, "#162129"), (760, "#1c2a33"), (941, "#24363f")],
                    arches=[(474, 1166, vfb + 9, 118.0, 124.0), (1190, W + 420, vfb + 1.5, 36.0, 30.0)],
                    snow={"band": [(vb, "#7d8f95"), (vn, "#9daeb2")], "alpha": 0.92, "soft": 0.5, "line": "#8c9ea3"},
                    name="s1", lamp_light=0.4)
    # the terrace strip between the deck's back edge and crown B's face (d 45..47)
    vf = row_of(0, CB_D)
    kit.add([(1160, vf), (W + 220, vf), (W + 220, vb + 0.2), (1160, vb + 0.2)], S1_D + 2.0,
            [(vf, "#6f7f86"), (vb, "#8a9aa0")], z=CB_D - 0.05, dv=[CB_D, CB_D, S1_D + S1_W, S1_D + S1_W],
            snow=True, name="s1.terrace_snow")
    return s1


def skywalk_details(kit, s1, vf):
    vb, vn = row_of(0, S1_D + S1_W), row_of(0, S1_D)
    # amber snow in front of the kiosk (its light on the deck), soft
    kit.add([(1080, vf - 1), (1480, vf - 1), (1480, vn), (1080, vn)], S1_D + 1.5,
            {"type": "radial", "center": [1268, vb - 2], "radius": [200, 16],
             "stops": [[0.0, "#c08e64", 0.9], [0.45, "#a47d5d", 0.62], [1.0, "#8a6a52", 0.0]]},
            z=s1["z_on"] + 0.004, snow=True, soft=0.6, name="s1.snow_amber")
    # small lamps on two posts
    for u in (700.0, 1010.0):
        vt = s1["v_top"](u)
        kit.lamp(u, vt - 44, S1_D + 0.2, r_px=2.1, halo=6.0, halo_alpha=0.75, post_to=vt - 1, post_px=1.6,
                 shade="#0c1216", spill={"dx": 0, "dy": 40, "rx": 24, "ry": 6, "alpha": 0.22}, z=S1_D - 0.01)
        snow_ledge(kit, u - 3.6, u + 3.6, vt - 47.4, S1_D - 0.02, 1.1, "#a09088", droop=0.2)
    # the walker (the game's player) walking right toward the kiosk; footprints behind
    u_w = 846.0
    v_feet = (s1["v_top"](u_w) + s1["v_back"](u_w)) / 2.0 + 1.2
    dd = S1_D + S1_W * 0.55
    kit.footprints([(552, v_feet + 0.3), (836, v_feet)], y=0.0, alpha=0.8, color="#5a6a71", name="s1.prints")
    kit.person(u_w, v_feet, dd, "walker", color="#0b1014", z=s1["z_on"] - 0.002, name="player")
    # a second, small figure at the rail near crown A
    kit.person(528, (s1["v_top"](528) + s1["v_back"](528)) / 2.0 + 0.6, S1_D + 2.4, "stairs", color="#0d1317",
               z=s1["z_on"] - 0.003, name="s1.npc")


# ---------------------------------------------------------------------------------------------
# near frame: NL (d 20) with one setback, NR (d 15)
# ---------------------------------------------------------------------------------------------
def near_frame(kit):
    face = [(-300, "#0e151b"), (200, "#0f161c"), (600, "#111a20"), (941, "#142028")]
    side = [(-300, "#172026"), (300, "#19232a"), (941, "#1e2c35")]
    # ---- NL: the face, its lit side strip, one big setback near the top
    kit.slab([(-300, H + 300), (-300, -300), (168, -300), (168, 136), (232, 136), (232, H + 300)], NL_D, face, name="NL")
    kit.rect(218, 136, 232, H + 300, NL_D - 0.05, side, name="NL.side")
    kit.rect(156, -300, 168, 136, NL_D - 0.05, side, name="NL.side_hi")
    kit.rect(96, -300, 104, H + 300, NL_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="NL.slot")
    kit.rect(104, 136, 218, H + 300, NL_D - 0.04, [(136, "#10181e"), (500, "#121c22"), (941, "#16232b")], name="NL.plane")
    snow_ledge(kit, 168, 232, 136, NL_D - 0.1, 3.2)
    panes(kit, 30, 176, NL_D - 0.1, 2, 2, 11.0, 96.0, 7.0, 8.0, "11", name="NL.win_hi")
    panes(kit, 128, 238, NL_D - 0.1, 2, 2, 11.0, 104.0, 7.0, 8.0, "10", name="NL.win_mid")
    panes(kit, 38, 690, NL_D - 0.1, 2, 2, 11.0, 110.0, 7.0, 8.0, "1101", name="NL.win_lo")
    # ---- NR: monumental slab at the right edge
    kit.rect(1500, -300, W + 300, H + 300, NR_D, face, name="NR")
    kit.rect(1500, -300, 1528, H + 300, NR_D - 0.05, side, name="NR.pilaster")
    kit.rect(1566, -300, 1574, H + 300, NR_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="NR.slot")
    kit.rect(1528, -300, 1566, H + 300, NR_D - 0.04, [(-300, "#10171d"), (440, "#121b21"), (941, "#16222a")], name="NR.plane")
    panes(kit, 1602, 70, NR_D - 0.1, 2, 2, 12.0, 112.0, 7.0, 9.0, "1110", name="NR.win_hi")
    panes(kit, 1610, 640, NR_D - 0.1, 2, 2, 12.0, 120.0, 7.0, 9.0, "0111", name="NR.win_lo")


def far_viaduct(kit):
    """a viaduct far below in the haze (d 300, deck y -62), crossing the abyss under the arch"""
    d, y = 300.0, -62.0
    vt = row_of(y, d)
    vb = row_of(y - 2.2, d)
    kit.rect(-300, vt, W + 300, vb, d, [(vt, "#30454f"), (vb, "#2c414e")], name="abyss_viaduct.fascia")
    kit.rect(-300, vt - 1.4, W + 300, vt, d - 0.01, "#3a4e58", name="abyss_viaduct.rail")
    # arcade under it: piers every 26 m with round arches, the haze rising between them
    pier_px = px_at(26.0, d)
    outline = [(-300, vb), (W + 300, vb), (W + 300, H + 300)]
    u = W + 300 - 20.0
    while u > -300:
        ua, ub = u - pier_px + px_at(4.0, d), u
        r = (ub - ua) / 2.0
        outline += [(ub, H + 300), (ub, vb + 8 + r * 0.9)]
        for i in range(1, 13):
            a = math.pi * i / 12.0
            outline.append(((ua + ub) / 2.0 + r * math.cos(a), vb + 8 + r * 0.9 - r * 0.9 * math.sin(a)))
        outline += [(ua, H + 300)]
        u -= pier_px
    outline.append((-300, H + 300))
    kit.slab(outline, d + 0.02, [(vb, "#2c414e"), (760, "#324957"), (941, "#3c5563")], name="abyss_viaduct.arcade")
    kit.veil(vt - 20, H + 40, d * 0.8, color="#48636f", a0=0.0, a1=0.16, name="veil_viaduct")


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
        if red > 0.1:                                    # backlit by the sky: faint, pinkish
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
    far_layers(kit)
    far_skywalk(kit)
    deep_city(kit)
    far_viaduct(kit)
    crowns(kit)
    s1 = skywalk(kit)
    vf = kiosk(kit)
    skywalk_details(kit, s1, vf)
    near_frame(kit)
    return kit


def main():
    t0 = time.time()
    kit = Kit("rooftops")
    build(kit)
    base = kit.render()
    snowfall_painted(kit, base, lamps=[(1270, 520, CB_D, 150), (700, 512, S1_D, 40), (1010, 512, S1_D, 40)])
    t1 = time.time()
    kit.render(OUT_PNG)
    t2 = time.time()
    kit.export_json(OUT_JSON)
    print("build %.1fs  render %.1fs  parts %d  -> %s" % (t1 - t0, t2 - t1, len(kit.parts), OUT_PNG))


if __name__ == "__main__":
    main()
