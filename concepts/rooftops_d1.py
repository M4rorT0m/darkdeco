"""Dark Deco, scene 2 "rooftops", concept d1: THE CORNER (from above and behind).

Concept C's painter, a new view: the top of the tallest tower in the city. The camera stands one
setback higher, behind and above the corner terrace, and looks over the dark parapet of its own
level (NP, d 13, the near-black band across the bottom). Below it the triangular terrace of the
lower setback (y 0, d 25..42) points away like a ship's prow: one flat snow plane between two thin
parapets that meet at the corner, where a small lamp burns on the corner pylon. The walker stands
at the corner, his trail of footprints coming back from the lit observation kiosk on the terrace
(the warm focal point, d 29.5). The building's own main tower (MT, d 16) rises at the right as a
monumental dark mass with tall lit strips; a dark pylon of the upper setback (NL, d 19) frames the
left.

Everything else lies BELOW the terrace (y < 0, most crowns 60-200 m down). With the raised horizon
(shift lens) the city becomes a carpet of stepped crowns and spires receding up to the horizon:
seven camera-facing silhouette layers (d 220..4200), each lighter and bluer than the one in front,
every layer fading lighter below its crowns (haze rising from the streets), thin pale snow lines
on the crown tiers, a few lit slits, tiny skybridges far down. Beside the parapets the eye drops
into the canyons, past two lower neighbours' crowns (d 240 at the left, d 310 at the right) whose
spires stop well under our feet. Above the far city only C's super-red sky with its painted cloud
streaks and the hot glow band where the city meets it; two very distant needles touch it. Snow
falls; snow lies on every ledge, crown tier and on the terrace.

Every element is a flat layer at a stated depth (tools/layerkit.py), so the frame can be built
in Godot 1:1 from rooftops_d1.json. The terrace floor and parapets carry per-vertex depths (dv).
Camera: the game camera, never rotated, raised horizon (shift lens): set_camera(v0=V0, cam_y=CAM)
-> (0, CAM, 0) looking -Z, f 1000 px, principal point (530, V0).

run:  python concepts/rooftops_d1.py      -> concepts/rooftops_d1.png + concepts/rooftops_d1.json
      python concepts/rooftops_d1.py --out DRAFT.png      (a draft elsewhere, no JSON)
"""
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, r"C:/code/darkdeco/tools")
import layerkit as LK  # noqa: E402

# ---- camera (set before any primitive is built) ---------------------------------------------
V0_CAM = 210.0                  # horizon row (raised: the camera looks down into the city)
CAM = 15.0                      # camera height above the terrace floor (y 0)
LK.set_camera(v0=V0_CAM, cam_y=CAM)

from layerkit import Kit, PAL, mul, mix, row_of, px_at, H, W  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_PNG = os.path.join(HERE, "rooftops_d1.png")
OUT_JSON = os.path.join(HERE, "rooftops_d1.json")

HZ = V0_CAM
F = LK.F
U0 = LK.U0

SNOW_PINK = "#8d7880"           # snow on top edges facing the red sky (concept C)
SNOW_PINK_HI = "#9c8890"
SNOW_COOL = "#8c9ea3"

# ---- the corner terrace (plan) ---------------------------------------------------------------
APEX_D = 42.0                   # the corner: depth of the parapets' inner corner
APEX_U = 872.0                  # its column
X_A = (APEX_U - U0) * APEX_D / F
_DD = math.hypot(F, APEX_U - U0)
ALPHA = math.atan((APEX_U - U0 + _DD) / F)    # left wall angle from the view axis
BETA = math.atan((_DD - (APEX_U - U0)) / F)   # right wall angle (ALPHA + BETA = 90 deg)
PAR_H = 0.8                     # parapet height (m)
PAR_W = 0.45                    # coping width (m)
D_FLOOR_MIN = 14.4              # the floor runs under the near parapet to this depth
KIOSK_D = 29.5                  # observation kiosk (frontal flat)
NP_D, NL_D, MT_D = 13.0, 19.0, 16.0           # near parapet, near-left pylon, main tower


def proj(x, y, d):
    return (U0 + F * x / d, HZ - F * (y - CAM) / d)


def left_pt(t, y=0.0, off=0.0):
    """point on the left parapet line, t m from the corner toward the camera; off = outward"""
    x = X_A - math.sin(ALPHA) * t - math.cos(ALPHA) * off
    d = APEX_D - math.cos(ALPHA) * t + math.sin(ALPHA) * off
    return x, y, d


def right_pt(t, y=0.0, off=0.0):
    x = X_A + math.sin(BETA) * t + math.cos(BETA) * off
    d = APEX_D - math.cos(BETA) * t + math.sin(BETA) * off
    return x, y, d


def t_left_at(d):
    return (APEX_D - d) / math.cos(ALPHA)


def t_right_at(d):
    return (APEX_D - d) / math.cos(BETA)


def parapet_row(u):
    """screen row of the parapets' inner foot at column u (the terrace's outline)"""
    A = proj(X_A, 0.0, APEX_D)
    BL = proj(*left_pt(t_left_at(D_FLOOR_MIN)))
    BR = proj(*right_pt(t_right_at(D_FLOOR_MIN)))
    if u <= A[0]:
        return A[1] + (A[0] - u) * (BL[1] - A[1]) / (A[0] - BL[0])
    return A[1] + (u - A[0]) * (BR[1] - A[1]) / (BR[0] - A[0])


# ---------------------------------------------------------------------------------------------
# helpers (concept C's, unchanged)
# ---------------------------------------------------------------------------------------------
def body(top, c_top, c_mid, c_bot, *, tip=None, tip_h=0.0, v_mid=HZ, bottom=H + 80):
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
# sky: concept C's super-red sky and cloud bands, fitted to the raised horizon
# ---------------------------------------------------------------------------------------------
def vs(v):
    """C's sky rows (horizon 440) -> this frame's rows (horizon HZ)"""
    return v * HZ / 440.0


def paint_sky(kit):
    stops = [(-320, "#2a0f13"), (-120, "#33121a"), (0, "#3d151a"), (70, "#4f1b21"), (140, "#64212a"),
             (205, "#76242a"), (260, "#87282c"), (310, "#982c2e"), (352, "#a8322f"), (388, "#b73a34"),
             (414, "#c4483a"), (430, "#bc4a3e"), (442, "#94464a"), (456, "#634e5a"), (476, "#4a5462")]
    st = [(vs(v), c) for v, c in stops] + [(HZ + 120, "#425664"), (1500, "#425664")]
    kit.sky(st)
    clouds = [
        # v, u0, u1, thick, color, slope, strokes  (C's bands, rows and thickness fitted)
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
        kit.cloud(vs(v) + 2, u0, u1, max(4.0, th * 0.62), col, seed=101 + i * 3, slope=sl * 0.8, strokes=n,
                  rag=0.55, name="cloud_%02d" % i)


# ---------------------------------------------------------------------------------------------
# the city below: a carpet of crowns receding up to the horizon (all crowns y < 0)
# ---------------------------------------------------------------------------------------------
BACK_D = 5000.0                 # haze backstop under the far skyline


def backstop(kit):
    """C's deep haze flat, at the raised horizon: the hot band turns mauve, then teal, under the
    farthest skyline, so the sky never shows below the city"""
    kit.rect(-500, HZ - 22, W + 500, H + 400, BACK_D, [(HZ - 22, "#8a4a4c", 0.0), (HZ - 10, "#74484f", 0.45),
                                                     (HZ - 2, "#585060", 0.92), (HZ + 6, "#4c5462"),
                                                     (HZ + 18, "#455866"), (HZ + 80, "#425866"),
                                                     (HZ + 300, "#455d6a"), (941, "#4b6471"), (1300, "#4b6471")],
             name="deep.haze")


def teal(t):
    """the city's value ladder: 0 = the darkest crown teal, 0.45 = C's mid canyon, 1 = the haze"""
    return mix("#14212a", "#2a3f4c", t / 0.45) if t < 0.45 else mix("#2a3f4c", "#4b6471", (t - 0.45) / 0.55)


CITY = [
    # d, shaft-top heights y (m below the terrace: rows from row_of), widths, gaps (px), color at the
    # crowns, deep down, lit slit colors, snow line color, haze band (px under the crowns), kinds
    (4200, (-45, -125), (6, 16), (0, 6), teal(0.66), teal(0.84), None, None, 8, (0, 0, 1, 1, 5, 2, 3)),
    (2500, (-55, -145), (8, 20), (0, 9), teal(0.56), teal(0.8), None, None, 12, (0, 0, 1, 5, 2, 3, 4)),
    (1500, (-60, -165), (10, 26), (1, 13), teal(0.46), teal(0.76), ("#57636a", "#66696a"), "#5a636c", 18,
     (0, 1, 1, 2, 2, 3, 4, 5)),
    (900, (-65, -180), (14, 34), (3, 22), teal(0.36), teal(0.72), ("#5b6569", "#7a7268"), "#62646d", 26,
     (0, 1, 2, 2, 3, 4, 4, 5)),
    (560, (-75, -180), (18, 44), (8, 36), teal(0.26), teal(0.66), ("#5f686b", "#8a7a6a"), "#6b6870", 40,
     (0, 1, 2, 2, 3, 4, 4, 5)),
    (350, (-85, -165), (24, 54), (16, 62), teal(0.17), teal(0.6), ("#66696a", "#98806a"), "#746c74", 56,
     (0, 1, 2, 2, 3, 4, 4, 5)),
    (220, (-80, -130), (30, 66), (40, 120), teal(0.08), teal(0.54), ("#6c6c6a", "#a4866a"), "#7d7078", 76,
     (0, 1, 2, 2, 3, 4, 5)),
]


def city_tower(kit, u, w, top, d, c_top, c_bot, kind, lit, seed, snow_col, band):
    """one slender tower of the city below (C's deep tower): crown and spire seen from above with
    thin snow lines on every tier, the shaft fading into the haze that rises from the streets"""
    cr, sp = [], None
    if kind == 1:
        cr = [(w * 0.22, w * 0.34, "slant")]
    elif kind == 2:
        cr, sp = [(w * 0.16, w * 0.6), (w * 0.14, w * 0.42)], (w * 1.4, max(1.2, w * 0.06), "needle")
    elif kind == 3:
        cr, sp = [(w * 0.15, w * 0.5), (w * 0.15, w * 0.34, "slant")], (w * 0.5, max(1.3, w * 0.08), "mast")
    elif kind == 4:
        sp = (w * 1.6, max(1.2, w * 0.08), "needle")
    elif kind == 5:
        cr = [(w * 0.12, w * 0.32), (w * 0.13, w * 0.3), (w * 0.14, w * 0.26)]
    t_row = top - crown_height(cr) - (sp[0] if sp else 0)
    st = [(t_row - 1, mix(c_top, "#4a3a46", 0.22)), (top, c_top)]
    if top + band < H + 60:
        st.append((top + band, mix(c_top, c_bot, 0.55)))
    if top + band * 2.6 < H + 70:
        st.append((top + band * 2.6, c_bot))
    st.append((H + 80, c_bot))
    fins = [(u + w * 0.44, u + w * 0.52, 1.1)] if w > 40 else []
    t = kit.tower(u, u + w, top, d, st, crown=cr, spire=sp, fins=fins, facet=(u + w * 0.74, 0.9),
                  name="city%d_%d" % (d, int(u)))
    if snow_col:
        th = 1.0 if d >= 700 else (1.3 if d >= 300 else 1.6)
        L, R, T = u, u + w, top
        if kind in (0, 4):
            snow_ledge(kit, L, R, T, d - 0.04, th, snow_col, soft=0.35, droop=0.3)
        else:
            for (nl, nr, nt) in t["steps"]:
                if nl - L > 1.2:
                    snow_ledge(kit, L, nl, T, d - 0.04, th * 0.9, snow_col, soft=0.35, droop=0.3)
                    snow_ledge(kit, nr, R, T, d - 0.04, th * 0.9, snow_col, soft=0.35, droop=0.3)
                L, R, T = nl, nr, nt
            if not sp or sp[2] != "needle" or R - L > 6:
                snow_ledge(kit, L, R, T, d - 0.04, th * 0.8, snow_col, soft=0.35, droop=0.3)
    if lit:
        rs = np.random.RandomState(seed)
        su = u + w * rs.uniform(0.3, 0.6)
        sv0 = top + rs.uniform(6, 30)
        pw, ph = max(1.2, px_at(0.42, d)), max(2.6, px_at(1.15, d))
        gu, gv = max(0.9, px_at(0.32, d)), max(1.6, px_at(0.62, d))
        rows = rs.randint(2, 6)
        v1 = min(H + 30, sv0 + rows * ph + (rows - 1) * gv)
        kit.windows(su - pw - gu / 2, sv0, su + pw + gu / 2, v1, d - 0.05, 2, rows, gap=(gu, gv), lit=0.8,
                    seed=seed, warm=lit, haze=0.0, name="city%d.win" % d)
    return t


def city_carpet(kit):
    """seven layers of the city below, far to near; a veil in front of each (haze rising from
    the streets, starting under the layer's crowns, never over the sky)"""
    for (d, (y0, y1), (w0, w1), (g0, g1), c_top, c_bot, lit, sc, band, kinds) in CITY:
        rs = np.random.RandomState(int(d) + 3)
        u, i = -320.0 + rs.uniform(0, 30), 0
        while u < W + 320:
            w = rs.uniform(w0, w1)
            kind = int(rs.choice(list(kinds)))
            top = row_of(rs.uniform(y0, y1), d)
            city_tower(kit, u, w, top, d, c_top, c_bot, kind, lit if rs.rand() < 0.5 else None,
                       int(d) * 13 + i, sc, band)
            u += w + rs.uniform(g0, g1)
            i += 1
        kit.veil(row_of(y0, d) - 2, H + 40, d * 0.8, color="#48636f", a0=0.0, a1=0.16, name="veil_%d" % d)
    # two very distant needles touch the hot band (the only things that reach the horizon)
    for (u, w, y, sp_h) in ((628.0, 14.0, -40.0, 34.0), (1236.0, 11.0, -52.0, 30.0)):
        d = 4100.0
        top = row_of(y, d)
        kit.tower(u, u + w, top, d, [(top - sp_h - 6, "#6a434c"), (top, "#545260"), (top + 12, "#4c5e6b"),
                                     (H + 80, "#4a6170")],
                  crown=[(w * 0.2, 3.0), (w * 0.18, 2.5)], spire=(sp_h, 1.6, "needle"), name="far_needle")


def skybridges(kit):
    """tiny skybridges far below, strung across canyon gaps (a fascia line and a snow line)"""
    for (d, y, u0, u1) in ((900.0, -150.0, 300.0, 520.0), (560.0, -150.0, 1010.0, 1160.0),
                           (560.0, -170.0, 150.0, 330.0), (1500.0, -150.0, 700.0, 900.0),
                           (350.0, -175.0, 1240.0, 1420.0)):
        vt = row_of(y, d)
        fas = max(1.4, px_at(2.0, d))
        kit.rect(u0, vt, u1, vt + fas, d + 0.3, [(vt, mix("#2c3f4b", "#3c5562", min(1.0, d / 1500))),
                                                 (vt + fas, mix("#2a3c48", "#3a5260", min(1.0, d / 1500)))],
                 name="skybridge")
        kit.rect(u0, vt - 0.9, u1, vt + 0.1, d + 0.29, mix("#7d6a72", "#55646e", min(1.0, d / 1500)),
                 snow=True, name="skybridge.snow")


# ---------------------------------------------------------------------------------------------
# two lower neighbours far below beside the terrace (C's crowns A and B, seen from above)
# ---------------------------------------------------------------------------------------------
def nb_mass(kit, u0, u1, top, d, cols, *, crown=(), spire=None, tip="#3a3340", tip_h=16.0, fins=(), facet=None,
            name=None, snow=1.6, snow_col="#82727a", band=70.0):
    """one volume of a neighbour's crown: a tower flat, dark at its crown, fading into the haze
    below; snow on its top and on every setback"""
    c_top, c_mid, c_bot = cols
    t_row = top - crown_height(crown) - (spire[0] if spire else 0)
    st = [(t_row - 1, tip), (t_row + tip_h, c_top), (top, c_top), (top + band, c_mid), (top + band * 3.0, c_bot),
          (max(H + 80, top + band * 3.0 + 2), c_bot)]
    t = kit.tower(u0, u1, top, d, st, crown=list(crown), spire=spire, fins=list(fins), facet=facet, name=name)
    if snow:
        snow_ledge(kit, u0, u1, top, d - 0.05, snow, snow_col, soft=0.4, droop=0.35)
        for (nl, nr, nt) in t["steps"]:
            snow_ledge(kit, nl, nr, nt, d - 0.05, snow * 0.9, snow_col, soft=0.4, droop=0.35)
    return t


def neighbours(kit):
    # ---- N_A (d 240, left): low wide base, wings, a slim central tower with a chamfered crown
    # and a long needle that stops ~20 m under the terrace (C's crown A)
    d = 240.0
    cols = (teal(0.05), teal(0.3), teal(0.58))
    va = row_of(-72.0, d)                                    # central shaft top
    nb_mass(kit, 168, 372, va + 64, d + 0.04, cols, fins=[(168, 178, 1.2), (362, 372, 0.84)], name="nA.base")
    nb_mass(kit, 168, 214, va + 30, d + 0.02, cols, crown=[(8, 6, 18)], spire=(26, 2.2, "needle"),
            fins=[(168, 176, 1.2)], name="nA.wing_l")
    nb_mass(kit, 330, 372, va + 40, d + 0.02, cols, crown=[(10, 14, "slant")], fins=[(362, 372, 0.84)],
            name="nA.wing_r")
    nb_mass(kit, 208, 336, va, d, cols, crown=[(13, 40), (11, 30), (10, 22, "slant")], spire=(118, 8, "needle"),
            tip_h=60, fins=[(208, 218, 1.22), (326, 336, 0.84)], name="nA")
    for u0 in (246, 255, 289, 298):
        lit_strip(kit, u0, u0 + 4, va - 38, va - 4, d - 0.03, cool="#34424b", warm="#9a7456", hot="#b4845c",
                  name="nA.strip")
    for su in (190, 228, 316, 352):
        kit.slits(su, va + 76, va + 200, d, w=2.6, pane_m=3.0, gap_m=1.0, lit=0.6, seed=int(su),
                  warm=("#5f6266", "#8e7a68"), haze=0.0, z=d - 0.04)
    # ---- N_B (d 310, right, behind the kiosk): two wings, a central tower with three setbacks and
    # a stepped spire, piers rising through the tiers (C's crown B)
    d = 310.0
    cols = (teal(0.11), teal(0.36), teal(0.62))
    vb = row_of(-96.0, d)
    nb_mass(kit, 1056, 1262, vb + 52, d + 0.04, cols, fins=[(1056, 1066, 1.22), (1252, 1262, 0.84)], name="nB.base")
    nb_mass(kit, 1056, 1108, vb + 18, d + 0.02, cols, crown=[(9, 8, 22, "slant")], name="nB.wing_l")
    nb_mass(kit, 1212, 1262, vb + 6, d + 0.02, cols, crown=[(8, 9, 24)], spire=(30, 3, "needle"), tip_h=30,
            name="nB.wing_r")
    nb_mass(kit, 1098, 1222, vb - 30, d, cols, crown=[(14, 42), (12, 32), (10, 26, "slant")],
            spire=(70, 24, "stepped"), tip_h=70, fins=[(1098, 1109, 1.22), (1211, 1222, 0.84)], name="nB")
    for (u0, u1) in ((1128, 1132), (1188, 1192)):
        kit.rect(u0, vb - 70, u1, H + 80, d - 0.02, [(vb - 70, "#243440"), (vb + 60, "#2d4452"), (H + 80, "#3b5563")],
                 name="nB.pier")
    for u0 in (1138, 1147, 1169, 1178):
        lit_strip(kit, u0, u0 + 5, vb - 66, vb - 34, d - 0.03, cool="#34424b", warm="#9a7456", hot="#b4845c",
                  name="nB.strip")
    for su in (1080, 1240):
        kit.slits(su, vb + 70, vb + 190, d, w=2.4, pane_m=3.0, gap_m=1.0, lit=0.6, seed=int(su),
                  warm=("#5f6266", "#8e7a68"), haze=0.0, z=d - 0.04)
    kit.veil(row_of(-110.0, 240.0), H + 40, 200.0, color="#48636f", a0=0.0, a1=0.14, name="veil_nb")


# ---------------------------------------------------------------------------------------------
# the corner terrace: snow floor, parapets, corner pylon + lamp, kiosk, walker, footprints
# ---------------------------------------------------------------------------------------------
TERR_Z = APEX_D + 0.6           # the floor sorts behind everything standing on the terrace


def terrace(kit):
    tl, tr = t_left_at(D_FLOOR_MIN), t_right_at(D_FLOOR_MIN)
    A = proj(X_A, 0.0, APEX_D)
    BL = proj(*left_pt(tl))
    BR = proj(*right_pt(tr))
    va = A[1]
    # the snow floor: one flat plane (y 0), cool shadowed snow; lighter only toward the tip, where
    # the haze light from the canyons reaches it, so the eye runs out to the corner
    floor = [(va - 2, "#7d8f95"), (va + 16, "#6b7f86"), (va + 44, "#5b6d74"), (va + 86, "#506269"),
             (va + 140, "#4a5c63"), (va + 230, "#46585f"), (H + 300, "#43555c")]
    kit.add([A, BR, BL], APEX_D, floor, z=TERR_Z, dv=[APEX_D, D_FLOOR_MIN, D_FLOOR_MIN], snow=True,
            name="terrace.floor")
    # parapets: the inner face (seen from above, a thin dark band), the snow on the coping
    for side, pt, tmax in (("L", left_pt, tl), ("R", right_pt, tr)):
        n = 24
        ts = [tmax * i / n for i in range(n + 1)]
        foot = [proj(*pt(t, 0.0)) for t in ts]
        top_in = [proj(*pt(t, PAR_H)) for t in ts]
        top_out = [proj(*pt(t, PAR_H, PAR_W)) for t in ts]
        d_in = [pt(t)[2] for t in ts]
        d_out = [pt(t, PAR_H, PAR_W)[2] for t in ts]
        face = [(va - 30, "#1c2830"), (va + 60, "#1a252c"), (va + 250, "#172128"), (H + 300, "#141d23")]
        kit.add(foot + top_in[::-1], APEX_D, face, z=TERR_Z - 0.1, dv=d_in + d_in[::-1], name="parapet%s.face" % side)
        # a lighter coping lip on the face (deco profile) and the snow on the coping
        lip = [proj(*pt(t, PAR_H - 0.12)) for t in ts]
        kit.add(lip + top_in[::-1], APEX_D, [(va - 30, "#2a3a42"), (va + 250, "#24323a")], z=TERR_Z - 0.11,
                dv=d_in + d_in[::-1], name="parapet%s.lip" % side)
        kit.add(top_in + top_out[::-1], APEX_D, [(va - 40, "#9c8890"), (va + 120, "#8d7880"), (H + 300, "#7d6a72")],
                z=TERR_Z - 0.12, dv=d_in + d_out[::-1], soft=0.35, snow=True, name="parapet%s.snow" % side)
        # the shadow the parapet throws on the snow at its foot (a soft darker strip)
        sh = [proj(*pt(t, 0.0, -0.9)) for t in ts]
        d_sh = [pt(t, 0.0, -0.9)[2] for t in ts]
        kit.add(sh + foot[::-1], APEX_D, [(va - 10, "#5a6c73", 0.0), (va + 30, "#43545b", 0.55),
                                          (H + 300, "#3d4e55", 0.7)],
                z=TERR_Z - 0.05, dv=d_sh + d_in[::-1], soft=1.2, snow=True, name="parapet%s.shadow" % side)
    return A


def corner_pylon(kit):
    """the deco pylon on the corner: a stepped pier rising over the parapets, a lamp on top"""
    x, d = X_A, APEX_D + 0.25
    u = proj(x, 0, d)[0]
    vb = row_of(PAR_H - 0.1, d)
    w1, w2, w3 = px_at(0.9, d), px_at(0.66, d), px_at(0.42, d)
    v1, v2, v3 = row_of(1.25, d), row_of(1.45, d), row_of(1.62, d)
    pts = [(u - w1 / 2, vb), (u - w1 / 2, v1), (u - w2 / 2, v1), (u - w2 / 2, v2), (u - w3 / 2, v2), (u - w3 / 2, v3),
           (u + w3 / 2, v3), (u + w3 / 2, v2), (u + w2 / 2, v2), (u + w2 / 2, v1), (u + w1 / 2, v1), (u + w1 / 2, vb)]
    kit.slab(pts, d, [(v3, "#222e36"), (vb, "#1a252c")], name="pylon", z=APEX_D - 0.3)
    for (a, b, v) in ((w1, w2, v1), (w2, w3, v2)):
        snow_ledge(kit, u - a / 2, u - b / 2, v, APEX_D - 0.32, 1.2, SNOW_PINK_HI, droop=0.2)
        snow_ledge(kit, u + b / 2, u + a / 2, v, APEX_D - 0.32, 1.2, SNOW_PINK_HI, droop=0.2)
    snow_ledge(kit, u - w3 / 2, u + w3 / 2, v3, APEX_D - 0.32, 1.4, SNOW_PINK_HI, droop=0.2)
    lv = row_of(2.35, d)
    kit.lamp(u, lv, APEX_D - 0.35, r_px=2.2, halo=6.0, halo_alpha=0.7, post_to=v3, post_px=1.4, shade="#0c1216",
             spill={"dx": 0, "dy": 34, "rx": 26, "ry": 7, "alpha": 0.18}, z=APEX_D - 0.36, name="corner_lamp")
    snow_ledge(kit, u - 3.2, u + 3.2, lv - 4.6, APEX_D - 0.37, 1.0, "#a09088", droop=0.2)
    return u, lv


def kiosk(kit):
    """The warm focal point: a lit glass observation kiosk standing on the terrace (frontal flat)."""
    d = KIOSK_D
    vf = row_of(0.0, d)
    u0, u1 = 1150.0, 1312.0
    # deco frame: a dark body with a stepped crest
    kit.slab([(u0, vf), (u0, vf - 78), (u0 + 10, vf - 78), (u0 + 10, vf - 86), (u0 + 24, vf - 86), (u0 + 24, vf - 94),
              (u1 - 24, vf - 94), (u1 - 24, vf - 86), (u1 - 10, vf - 86), (u1 - 10, vf - 78), (u1, vf - 78), (u1, vf)],
             d, [(vf - 94, "#20282e"), (vf, "#161e23")], name="kiosk.frame")
    kit.rect(u0 + 8, vf - 72, u1 - 8, vf, d - 0.01, [(vf - 72, "#121a1f"), (vf, "#141c21")], name="kiosk.recess")
    gu0, gu1 = u0 + 10, u1 - 44
    kit.rect(gu0, vf - 70, gu1, vf - 1, d - 0.02, [(vf - 70, "#8a5c3c"), (vf - 48, "#b77c4c"), (vf - 20, "#d99a5e"),
                                                   (vf - 1, "#e3a86c")], emissive=True, name="kiosk.interior")
    kit.rect(gu0, vf - 19, gu1, vf - 14, d - 0.025, [(vf - 19, "#4a3220"), (vf - 14, "#3a2818")], name="kiosk.counter")
    kit.person(gu0 + 54, vf - 15.5, d, "counter", height_px=30.0, color="#1d130c", z=d - 0.026, name="kiosk.attendant")
    pw = (gu1 - gu0) / 5.0
    for lu in (gu0 + pw * 1.3, gu0 + pw * 3.7):
        kit.rect(lu - 0.45, vf - 70, lu + 0.45, vf - 56, d - 0.027, "#4a3422", name="kiosk.lamp_cord")
        kit.lamp(lu, vf - 54, d - 0.028, r_px=2.6, color="#f0c080", core="#fff0d0", halo=4.0, halo_alpha=0.5,
                 spill=None, shade="#3a2a1c")
    kit.add([[(gu0 + k * pw - 1.3, vf - 70), (gu0 + k * pw + 1.3, vf - 70), (gu0 + k * pw + 1.3, vf - 1),
              (gu0 + k * pw - 1.3, vf - 1)] for k in range(1, 5)], d - 0.03, "#2a1d14", name="kiosk.mullions")
    for k in range(5):
        u = gu0 + k * pw + pw / 2
        kit.slab([(u - pw / 2 + 2, vf - 70), (u, vf - 76), (u + pw / 2 - 2, vf - 70)], d - 0.02, "#a8774f",
                 emissive=True, name="kiosk.fan")
    # door (lit) with a dark leaf ajar, a figure in the doorway
    kit.rect(gu1 + 4, vf - 64, u1 - 8, vf, d - 0.02, [(vf - 64, "#b88050"), (vf, "#dca064")], emissive=True,
             name="kiosk.door")
    kit.rect(gu1 + 4, vf - 64, gu1 + 11, vf, d - 0.03, "#33271f", name="kiosk.door_leaf")
    kit.person(u1 - 18, vf + 0.3, d - 0.2, "stairs", height_px=50.0, color="#17110d", z=d - 0.04, name="kiosk.figure")
    snow_ledge(kit, u0 + 22, u1 - 22, vf - 94, d - 0.05, 3.2, "#a08c88")
    snow_ledge(kit, u0 + 8, u0 + 26, vf - 86, d - 0.05, 2.0, "#a08c88", droop=0.3)
    snow_ledge(kit, u1 - 26, u1 - 8, vf - 86, d - 0.05, 2.0, "#a08c88", droop=0.3)
    snow_ledge(kit, u0 - 1, u0 + 12, vf - 78, d - 0.05, 1.6, "#a08c88", droop=0.3)
    snow_ledge(kit, u1 - 12, u1 + 1, vf - 78, d - 0.05, 1.6, "#a08c88", droop=0.3)
    kit.lamp(u1 - 26, vf - 74, d - 0.2, r_px=1.9, halo=5.5, halo_alpha=0.6, spill=None, shade="#14191d")
    kit.glow((u0 + u1) / 2, vf - 34, d - 0.3, 150, "#a0603a", 0.24, sy=0.55, name="kiosk.halo")
    # amber snow in front of the kiosk (its light on the terrace), soft
    kit.add([(u0 - 150, vf - 40), (u1 + 120, vf - 40), (u1 + 120, vf + 46), (u0 - 150, vf + 46)], d + 0.5,
            {"type": "radial", "center": [(u0 + u1) / 2, vf + 3], "radius": [190, 26],
             "stops": [[0.0, "#c08e64", 0.85], [0.45, "#a47d5d", 0.55], [1.0, "#8a6a52", 0.0]]},
            z=TERR_Z - 0.2, snow=True, soft=0.6, name="terrace.snow_amber")
    return vf, gu1


def walker_and_prints(kit, kiosk_door_u, kiosk_vf):
    """the player at the corner, his trail back to the kiosk door"""
    d_w = 40.6
    x_w = X_A - 0.25
    u_w, v_w = proj(x_w, 0.0, d_w)
    start = (kiosk_door_u + 14, kiosk_vf + 3)
    mid = (1010.0, row_of(0.0, 34.0) + 2)
    kit.footprints([start, mid, (u_w + 16, v_w + 0.6)], y=0.0, alpha=0.75, color="#3a4a51", name="terrace.prints")
    kit.person(u_w, v_w, d_w, "walker", flip=True, color="#0b1014", z=d_w - 0.3, name="player")
    return u_w, v_w


# ---------------------------------------------------------------------------------------------
# near frame: the parapet of our own level (NP), the near-left pylon (NL), the main tower (MT)
# ---------------------------------------------------------------------------------------------
FACE = [(-300, "#0e151b"), (200, "#0f161c"), (600, "#111a20"), (941, "#142028")]
SIDE = [(-300, "#172026"), (300, "#19232a"), (941, "#1e2c35")]


def near_frame(kit):
    # ---- MT: the building's main tower at the right, a setback near the top
    kit.slab([(1418, H + 300), (1418, 96), (1470, 96), (1470, -300), (W + 300, -300), (W + 300, H + 300)], MT_D, FACE,
             name="MT")
    kit.rect(1418, 96, 1446, H + 300, MT_D - 0.05, SIDE, name="MT.side")
    kit.rect(1470, -300, 1490, 96, MT_D - 0.05, SIDE, name="MT.side_hi")
    kit.rect(1484, 96, 1492, H + 300, MT_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="MT.slot")
    kit.rect(1446, 96, 1484, H + 300, MT_D - 0.04, [(96, "#10171d"), (440, "#121b21"), (941, "#16222a")], name="MT.plane")
    snow_ledge(kit, 1418, 1470, 96, MT_D - 0.1, 3.2)
    panes(kit, 1560, 40, MT_D - 0.1, 2, 2, 12.0, 112.0, 7.0, 9.0, "1110", name="MT.win_hi")
    panes(kit, 1572, 470, MT_D - 0.1, 2, 2, 12.0, 120.0, 7.0, 9.0, "0111", name="MT.win_lo")
    lit_strip(kit, 1512, 1518, 300, 420, MT_D - 0.1, cool="#36424a", warm="#9a7254", hot="#b8845a", name="MT.strip")
    # ---- NL: the near pylon at the left
    kit.slab([(-300, H + 300), (-300, -300), (92, -300), (92, 210), (150, 210), (150, H + 300)], NL_D, FACE, name="NL")
    kit.rect(136, 210, 150, H + 300, NL_D - 0.05, SIDE, name="NL.side")
    kit.rect(80, -300, 92, 210, NL_D - 0.05, SIDE, name="NL.side_hi")
    kit.rect(40, -300, 48, H + 300, NL_D - 0.05, [(-300, "#0b1116"), (941, "#0f171d")], name="NL.slot")
    snow_ledge(kit, 92, 150, 210, NL_D - 0.1, 3.0)
    panes(kit, 6, 90, NL_D - 0.1, 2, 2, 11.0, 96.0, 7.0, 8.0, "11", name="NL.win_hi")
    panes(kit, 70, 420, NL_D - 0.1, 2, 2, 11.0, 104.0, 7.0, 8.0, "10", name="NL.win_mid")
    # ---- NP: the parapet of our own level, across the bottom: a stepped deco profile
    prof = [(-300, 716), (196, 716), (196, 750), (330, 750), (330, 778), (470, 778), (470, 800),
            (1238, 800), (1238, 772), (1350, 772), (1350, 738), (W + 300, 738)]
    pts = [(-300, H + 300)] + prof + [(W + 300, H + 300)]
    kit.slab(pts, NP_D, [(690, "#0f161c"), (800, "#10181e"), (941, "#121c22")], name="NP")
    # pilasters on the steps' risers and a slot rhythm on the long run
    for (ua, ub, vt) in ((196, 214, 750), (330, 346, 778), (1222, 1238, 772), (1334, 1350, 738)):
        kit.rect(ua, vt, ub, H + 300, NP_D - 0.03, [(vt, "#172026"), (941, "#1b2830")], name="NP.riser")
    for uu in np.arange(560, 1200, 96.0):
        kit.rect(uu, 812, uu + 6, H + 300, NP_D - 0.03, [(812, "#0b1116"), (941, "#0d151a")], name="NP.slot")
    for (u0, u1, v) in ((-300, 196, 716), (196, 330, 750), (330, 470, 778), (470, 1238, 800), (1238, 1350, 772),
                        (1350, W + 300, 738)):
        snow_ledge(kit, u0, u1, v, NP_D - 0.1, 3.0, SNOW_PINK, droop=0.6)


SNOW_ARGS = dict(n=2400, seed=7, d_near=5.0, d_far=420.0, size_m=0.035, mix=(0.035, 0.45), col_near="#a6b4b8",
                 col_far="#7d8f95", col_sky="#c09ea2", opacity=0.9)


def snowfall_painted(kit, base, lamps=()):
    """Falling snow as concept C paints it: depth mix, size by depth, hazed, occluded by nearer
    layers; each flake reads the frame behind it (faint pinkish speck against the red sky, pale
    cool dot against dark masses, amber near the lamps)."""
    a = SNOW_ARGS
    img = np.asarray(base, np.float64) / 255.0
    rs = np.random.RandomState(a["seed"])
    n = a["n"]
    nn, nm = int(n * a["mix"][0]), int(n * a["mix"][1])
    dn = a["d_near"]
    ds = np.concatenate([dn * (1 + rs.rand(nn)), np.exp(rs.uniform(math.log(2 * dn), math.log(30.0), nm)),
                         np.exp(rs.uniform(math.log(30.0), math.log(a["d_far"]), n - nn - nm))])
    us = rs.uniform(-60, W + 60, n)
    vv = rs.uniform(-60, H + 60, n)
    prim = kit._prim("snowfall", "snowfall", dn, dict(a, lamps=list(lamps), painted="sky-aware"))
    for i in range(n):
        dd, u, v = float(ds[i]), float(us[i]), float(vv[i])
        size = a["size_m"] * 1000.0 / dd
        spx = min(max(size, 1.0), 8.0)
        al = min(max(size / spx, 0.22), 1.0) * a["opacity"]
        bg = img[int(np.clip(v, 0, H - 1)), int(np.clip(u, 0, W - 1))]
        red = bg[0] - max(bg[1], bg[2])
        lu_ = float(bg @ np.array([0.2126, 0.7152, 0.0722]))
        t = float(np.clip((dd - 4.0) / 56.0, 0, 1))
        if red > 0.1:
            c = mix(a["col_sky"], "#%02x%02x%02x" % tuple(int(x * 255) for x in bg), 0.35 + 0.4 * t)
            al *= 0.5 if dd < 12 else 0.32
        else:
            c = kit.haze(mix(a["col_near"], a["col_far"], t), dd, v, u)
            al *= float(np.clip(1.3 - lu_ * 2.4, 0.3, 1.0))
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
    backstop(kit)
    city_carpet(kit)
    skybridges(kit)
    neighbours(kit)
    terrace(kit)
    lamp_uv = corner_pylon(kit)
    vf, door_u = kiosk(kit)
    walker_and_prints(kit, door_u, vf)
    near_frame(kit)
    return kit, lamp_uv, vf


def main():
    out_png, out_json = OUT_PNG, OUT_JSON
    if "--out" in sys.argv:
        out_png, out_json = sys.argv[sys.argv.index("--out") + 1], None
    t0 = time.time()
    kit = Kit("rooftops")
    kit, lamp_uv, vf = build(kit)
    base = kit.render()
    snowfall_painted(kit, base, lamps=[(1231, vf - 30, KIOSK_D, 150), (lamp_uv[0], lamp_uv[1], APEX_D, 40)])
    t1 = time.time()
    kit.render(out_png)
    t2 = time.time()
    if out_json:
        kit.export_json(out_json)
    print("build %.1fs  render %.1fs  parts %d  -> %s" % (t1 - t0, t2 - t1, len(kit.parts), out_png))


if __name__ == "__main__":
    main()
