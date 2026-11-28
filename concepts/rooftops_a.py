"""Dark Deco -- scene 2 "rooftops", concept A: the skywalk across.

A slender skywalk crosses the whole frame at d 35 m, strung between two monumental dark towers
that frame the left and right edges. The walker crosses it in the snow toward the lit elevator
head-house where the skywalk enters the right tower. Above: a vast super-red sky, a few deco
crowns piercing it. Below the skywalk's big arch: the canyon dropping away through layered teal
haze, lighter toward its floor. Painted with tools/layerkit.py (every element has a depth).

Run:  python concepts/rooftops_a.py   -> concepts/rooftops_a.png + concepts/rooftops_a.json
"""
import os
import sys

import numpy as np

sys.path.insert(0, r"C:/code/darkdeco/tools")
from layerkit import (Kit, V, VREL, radial, mix, row_of, px_at, H, W, ellipse_pts)  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_PNG = os.path.join(HERE, "rooftops_a.png")
OUT_JSON = os.path.join(HERE, "rooftops_a.json")

# ------------------------------------------------------------------------------------------
# layout (screen px / meters)
# ------------------------------------------------------------------------------------------
D_SW = 35.0            # skywalk: near edge of the deck (deck top at y = 0)
SW_W = 3.2             # deck width -> back edge at 38.2
D_BACK = D_SW + SW_W
D_PAV = 38.3           # the elevator head-house facade (just behind the deck's back edge)
D_WALK = 36.6          # the walker's feet (mid deck)
U_WALK = 872.0
U_DOOR = 1316.0        # center of the lit elevator doorway
LS_U = 262.0           # left frame: right edge of its deeper slab
RT_U = 1428.0          # right frame tower: left edge
EDGE = 340.0           # everything reaches this far past the frame edges (camera drift + margin)
XL, XR = -EDGE - 60, W + EDGE + 60
WALKER_GAP = (812, 936)   # keep the far layers low behind the walker: his silhouette reads on haze


# ------------------------------------------------------------------------------------------
# sky
# ------------------------------------------------------------------------------------------
def sky(kit):
    kit.sky([(-140, "#3a1418"), (10, "#3c1519"), (110, "#561d23"), (205, "#76222a"), (300, "#952b2e"),
             (372, "#b03632"), (425, "#c0443a"), (470, "#c4483a"), (800, "#c4483a")])
    # the sky's own glow, low behind the city (not a lamp)
    kit.slab([(-200, 150), (1900, 150), (1900, 560), (-200, 560)], 5995,
             radial(820, 470, 1000, 290, [(0.0, "#c84c3b", 0.6), (0.4, "#c0443a", 0.3), (1.0, "#a9322f", 0.0)]),
             name="sky.glow")
    # painted clouds: flat darker maroon tongues rising to the right, torn edges; a dark ragged mass
    # across the top, big tongues below it, thin wisps toward the hot horizon
    C = kit.cloud
    C(-8, -380, 760, 92, "#2a0f13", seed=1, slope=-0.04, strokes=11, rag=0.55, head=0.55, name="cloud.top1")
    C(4, 520, 1360, 78, "#2c1014", seed=2, slope=-0.05, strokes=9, rag=0.55, head=0.6, name="cloud.top2")
    C(-12, 1150, 2000, 96, "#2a0f13", seed=3, slope=-0.03, strokes=11, rag=0.5, head=0.5, name="cloud.top3")
    C(84, 250, 860, 42, "#33121a", seed=4, slope=-0.09, strokes=6, rag=0.55, head=0.66, name="cloud.u1")
    C(118, 820, 1560, 38, "#38131a", seed=5, slope=-0.08, strokes=5, rag=0.5, head=0.6, name="cloud.u2")
    C(150, -200, 420, 28, "#3e161b", seed=6, slope=-0.1, strokes=4, rag=0.55, head=0.7, name="cloud.u3")
    C(96, 1420, 2000, 30, "#34121a", seed=7, slope=-0.06, strokes=4, rag=0.5, name="cloud.u4")
    C(188, 430, 900, 22, "#4f1b21", seed=8, slope=-0.11, strokes=3, rag=0.55, head=0.7, name="cloud.m1")
    C(214, 990, 1460, 19, "#581d23", seed=9, slope=-0.09, strokes=3, rag=0.5, name="cloud.m2")
    C(246, 120, 540, 15, "#5e1f25", seed=10, slope=-0.12, strokes=2, rag=0.6, head=0.72, name="cloud.m3")
    C(262, 1500, 1900, 14, "#622027", seed=11, slope=-0.08, strokes=2, rag=0.5, name="cloud.m4")
    C(292, 690, 1110, 10, "#6e2328", seed=12, slope=-0.1, strokes=2, rag=0.55, name="cloud.l1")
    C(322, 300, 620, 8, "#78252a", seed=13, slope=-0.12, strokes=1, rag=0.55, name="cloud.l2")
    C(352, 1040, 1360, 6, "#86282c", seed=14, slope=-0.08, strokes=1, rag=0.5, name="cloud.l3")
    C(386, 520, 780, 4, "#962c2e", seed=15, slope=-0.1, strokes=1, rag=0.5, name="cloud.l4")
    C(372, 1180, 1420, 4, "#9a2c2e", seed=16, slope=-0.07, strokes=1, rag=0.5, name="cloud.l5")


# ------------------------------------------------------------------------------------------
# slender deco towers in haze layers
# ------------------------------------------------------------------------------------------
class Layer:
    """colors of one haze layer: a tower's top color, its body, and the haze it dissolves into
    toward the canyon floor (screen rows)"""

    def __init__(self, d, tip, top, body, low, haze, v_body, v_low, v_haze, slit=None, slit_p=0.5):
        self.d, self.tip, self.top, self.body, self.low, self.haze = d, tip, top, body, low, haze
        self.v_body, self.v_low, self.v_haze = v_body, v_low, v_haze
        self.slit, self.slit_p = slit, slit_p

    def fill(self, v_tip, v_top):
        st = [(v_tip, self.tip or self.top), (v_top + 3, self.top)]
        for v, c in ((self.v_body, self.body), (self.v_low, self.low), (self.v_haze, self.haze)):
            if v > st[-1][0] + 1:
                st.append((v, c))
        st.append((1400, self.haze))
        return V(st)


def crown_for(kind, w, rs):
    """setback tiers + spire of a slender deco tower (insets small, like the painting's)"""
    crown, spire = [], None
    if kind == "step3":
        crown = [(w * 0.11, w * 0.3), (w * 0.1, w * 0.24), (w * 0.09, w * 0.2)]
        if rs.rand() < 0.5:
            spire = (w * rs.uniform(0.5, 1.0), max(1.0, w * 0.1), "mast")
    elif kind == "step2":
        crown = [(w * 0.13, w * 0.32), (w * 0.11, w * 0.26)]
    elif kind == "slant":
        crown = [(w * 0.16, w * 0.4, "slant"), (w * 0.09, w * 0.22)]
        spire = (w * rs.uniform(0.4, 0.8), max(1.0, w * 0.09), "mast")
    elif kind == "spire":
        crown = [(w * 0.13, w * 0.28), (w * 0.11, w * 0.22)]
        spire = (w * rs.uniform(1.1, 2.4), max(1.2, w * 0.24), "needle")
    elif kind == "mast":
        crown = [(w * 0.1, w * 0.24)]
        spire = (w * rs.uniform(0.7, 1.3), max(1.0, w * 0.07), "mast")
    elif kind == "notch":
        crown = [(w * 0.08, w * 0.12)]
    return crown, spire


def slender(kit, L, u0, w, top, rs, *, kind=None, name="t", d=None, slits=True, snow=None, tip=True):
    """one slender deco tower: shaft, setback crown, maybe a spire, a lit side facet, a pilaster,
    a few slit windows, snow lines on its setbacks"""
    d = L.d if d is None else d
    kind = kind or rs.choice(["step3", "step2", "flat", "flat", "mast", "notch", "spire"])
    crown, spire = crown_for(kind, w, rs)
    crown_h = sum(c[1] for c in crown) + (spire[0] if spire else 0.0)
    fill = L.fill(top - crown_h, top)
    side = rs.rand() < 0.5
    facet = (u0 + w * (0.58 if side else 0.36), 0.9 if side else 1.07)
    fins = [(u0 + w * 0.22, u0 + w * 0.22 + max(1.0, w * 0.06), 1.12)] if w > 16 else []
    t = kit.tower(u0, u0 + w, top, d, fill, crown=crown, spire=spire, fins=fins, facet=facet,
                  tip=L.tip if (tip and L.tip) else None, tip_to=top + 2, name=name)
    if snow:
        snow_crown(kit, t, d, snow)
    if slits and L.slit and w > 10 and rs.rand() < L.slit_p:
        ncol = 2 if w > 28 else 1
        for c in range(ncol):
            cu = u0 + w * ((c + 1) / (ncol + 1)) + rs.uniform(-1, 1)
            v0 = top + rs.uniform(8, 40)
            v1 = v0 + rs.uniform(16, 56)
            kit.slits(cu, v0, v1, d - 0.05, w=max(1.1, w * 0.06), lit=rs.uniform(0.4, 0.9), warm=L.slit, haze=0.0,
                      seed=int(rs.randint(1 << 30)), pane_m=px_to_m(rs.uniform(4.0, 7.0), d), gap_m=px_to_m(2.2, d),
                      name=name + ".slits")
    return t


def snow_crown(kit, t, d, color, thick=None):
    """thin snow lines on a tower's setback ledges and its top (we look down on them)"""
    th = thick or max(0.9, min(2.0, px_at(0.35, d)))
    L, R, T = t["u0"], t["u1"], t["top"]
    ledges = []
    for (nL, nR, nT) in t["steps"]:
        if nL - L > 1.5:
            ledges.append((L, nL, T))
        if R - nR > 1.5:
            ledges.append((nR, R, T))
        L, R, T = nL, nR, nT
    ledges.append((L, R, T))
    for (a, b, v) in ledges:
        kit.snow_cap([(a, v), (b, v)], d - 0.02, thick_px=th, under=0.3, color=color, soft=0.3, name="snow.ledge")


def px_to_m(px, d):
    return px * d / 1000.0


def tower_row(kit, L, u_from, u_to, seed, v_lo, v_hi, w_rng, gap_rng=(-0.3, 0.35), name="row", avoid=(), kinds=None,
              snow=None, clusters=None, tip=True):
    """slender towers side by side across u_from..u_to (small gaps / overlaps), tops in v_lo..v_hi;
    with clusters=[(u, width)] they rise tall near the cluster centers and stay low between"""
    rs = np.random.RandomState(seed)
    u = u_from
    i = 0
    while u < u_to:
        w = rs.uniform(*w_rng)
        top = rs.uniform(v_lo, v_hi)
        if clusters:
            k = max(np.exp(-0.5 * ((u + w / 2 - cu) / cw) ** 2) for (cu, cw) in clusters)
            top = v_hi - (v_hi - v_lo) * (0.1 + 0.9 * k) * rs.uniform(0.65, 1.0)
        for (a, b, vmin) in avoid:
            if a - w < u < b:
                top = max(top, vmin)
        kind = rs.choice(kinds) if kinds else None
        slender(kit, L, u, w, top, rs, kind=kind, name="%s_%d" % (name, i), snow=snow, tip=tip)
        u += w * (1.0 + rs.uniform(*gap_rng))
        i += 1


def placed(kit, L, towers, seed, name, snow=None):
    """hand-placed towers [(u0, w, top, kind)]"""
    rs = np.random.RandomState(seed)
    for i, (u0, w, top, kind) in enumerate(towers):
        slender(kit, L, u0, w, top, rs, kind=kind, name="%s_%d" % (name, i), snow=snow)


# ------------------------------------------------------------------------------------------
# the painting's window strips: tall pane pairs with a transom bar, warm, thick dark mullions
# ------------------------------------------------------------------------------------------
def window_pair(kit, u0, v0, w, h, d, *, transom=0.3, mull=None, warm=("#c3864f", "#d6975a"), name="win", sill=True,
                lit=(1, 1, 1, 1)):
    mull = mull if mull is not None else max(3.0, w * 0.16)
    pw = (w - mull) / 2.0
    tv = v0 + h * transom
    panes = [(u0, v0, u0 + pw, tv - mull / 2), (u0 + pw + mull, v0, u0 + w, tv - mull / 2),
             (u0, tv + mull / 2, u0 + pw, v0 + h), (u0 + pw + mull, tv + mull / 2, u0 + w, v0 + h)]
    kit.rect(u0 - 1.5, v0 - 1.5, u0 + w + 1.5, v0 + h + 1.5, d + 0.005, "#0b1013", name=name + ".frame")
    for i, (a, b, c, e) in enumerate(panes):
        if lit[i]:
            kit.rect(a, b, c, e, d, VREL((0.0, warm[0]), (0.55, mix(warm[0], warm[1], 0.6)), (1.0, warm[1])),
                     emissive=True, name=name + ".pane")
        else:
            kit.rect(a, b, c, e, d, VREL((0.0, "#1a1f22"), (1.0, "#22282a")), name=name + ".pane_dark")
    if sill:
        kit.snow_cap([(u0 - 3, v0 + h + 1.6), (u0 + w + 3, v0 + h + 1.6)], d - 0.01, thick_px=2.2, under=0.6,
                     color="#7d8f95", name=name + ".snow")


# ------------------------------------------------------------------------------------------
# the city
# ------------------------------------------------------------------------------------------
def city(kit):
    wg = WALKER_GAP
    # ---------------------------------------------------------------- haze below the horizon
    kit.rect(XL, 444, XR, H + 400, 3600,
             [(444, "#3b4d5a", 0.0), (456, "#3b4f5c"), (520, "#3c5562"), (700, "#3e5967"), (941, "#415d6b"), (1300, "#415d6b")],
             name="haze.backdrop")
    # the canyon's light: haze glowing brighter down the middle (the painting's central light shaft)
    kit.add([(300, 560), (1200, 560), (1200, H + 400), (300, H + 400)], 2000,
            {"type": "u", "stops": [[300, "#46636f", 0.0], [560, "#46636f", 0.35], [760, "#48666f", 0.5], [960, "#46636f", 0.35],
                                    [1200, "#46636f", 0.0]], "vmul": [[560, 0.92], [941, 1.0]]},
            name="haze.shaft")

    # ---------------------------------------------------------------- L6 (d 2600): the far city's crowns sink below the horizon
    L6 = Layer(2600, None, "#3d4955", "#3c4e5a", "#3c5462", "#3d5764", 458, 478, 530)
    tower_row(kit, L6, XL, XR, 11, 446, 461, (14, 40), gap_rng=(-0.45, -0.05), name="L6",
              kinds=["step2", "flat", "flat", "notch", "mast", "step3"])
    L6s = Layer(2600, "#583a40", "#3e4752", "#3c4c58", "#3c5361", "#3d5764", 458, 480, 540)
    placed(kit, L6s, [(132, 10, 432, "spire"), (506, 12, 428, "spire"), (1044, 11, 426, "spire"), (1352, 9, 434, "spire"),
                      (1188, 14, 440, "step3"), (700, 16, 442, "step3")], 61, "L6s")
    kit.veil(452, 620, 2300, color="#3d5764", a0=0.0, a1=0.85, name="veil6")

    # ---------------------------------------------------------------- L5 (d 1400): three clusters of designed crowns
    L5 = Layer(1400, "#56363c", "#3a434e", "#374652", "#38515f", "#3c5664", 450, 496, 570, slit=("#59606a", "#6e6a66"), slit_p=0.2)
    tower_row(kit, L5, XL, XR, 23, 444, 468, (16, 36), gap_rng=(-0.2, 0.5), name="L5f", tip=False,
              kinds=["flat", "flat", "notch", "step2"], avoid=[(wg[0], wg[1], 456)])
    placed(kit, L5, [(318, 22, 418, "step3"), (338, 16, 398, "spire"), (356, 28, 428, "step2"), (448, 18, 436, "slant"),
                     (778, 22, 430, "step2"), (802, 26, 410, "step3"), (932, 18, 402, "spire"), (946, 30, 424, "step2"),
                     (1030, 24, 418, "step3"), (1056, 16, 404, "spire"), (1078, 28, 432, "slant"), (1130, 18, 440, "step2")],
           24, "L5", snow="#5d5560")
    # P3: a slender needle piercing the sky (d 1150)
    slender(kit, Layer(1150, "#4d3035", "#2e3a47", "#30404d", "#36505e", "#3c5664", 330, 470, 560, slit=("#5b6068", "#75685e"),
                       slit_p=1.0), 976, 34, 296, np.random.RandomState(3), kind="spire", name="P3", snow="#6a5a62")
    kit.veil(456, 700, 1120, color="#3d5765", a0=0.0, a1=0.72, name="veil5")

    # ---------------------------------------------------------------- P1, P2b (d 900-950): tall needles
    LP = Layer(900, "#4d3035", "#283543", "#2c3c49", "#33495a", "#3c5664", 280, 480, 620)
    p1 = kit.tower(383, 431, 232, 900, LP.fill(232 - 58 - 68, 232), crown=[(6, 24), (5, 19), (4, 15)],
                   spire=(68, 4.5, "needle"), fins=[(398, 402, 1.18), (412, 416, 0.86)], facet=(407, 0.92),
                   tip=LP.tip, tip_to=236, name="P1")
    snow_crown(kit, p1, 900, "#6e5c64", thick=1.0)
    kit.slits(407, 262, 420, 899.9, w=2.2, lit=1.0, warm=("#4e5258", "#6e6660"), haze=0.0, pane_m=9.0, gap_m=3.0)
    kit.slits(392, 300, 380, 899.9, w=1.8, lit=0.7, warm=("#4e5258", "#5e5b58"), haze=0.0, pane_m=7.0, gap_m=3.0, seed=4)
    LP2 = Layer(950, "#4d3035", "#2a3744", "#2e3e4b", "#354c5b", "#3c5664", 260, 480, 620)
    p2b = kit.tower(742, 770, 205, 950, LP2.fill(205 - 42 - 46, 205), crown=[(4, 18), (3, 14), (3, 10)], spire=(46, 3, "mast"),
                    facet=(758, 0.9), tip=LP2.tip, tip_to=208, name="P2b")
    snow_crown(kit, p2b, 950, "#6e5c64", thick=1.0)
    kit.slits(752, 222, 300, 949.9, w=1.6, lit=0.8, warm=("#4f545a", "#666260"), haze=0.0, pane_m=8.0, gap_m=3.0, seed=9)

    # ---------------------------------------------------------------- L4 (d 700)
    L4 = Layer(700, None, "#303d49", "#2f404c", "#33495a", "#3b5563", 470, 550, 680, slit=("#56626a", "#7a6f66"), slit_p=0.3)
    tower_row(kit, L4, XL, XR, 37, 452, 526, (24, 54), gap_rng=(0.3, 1.4), name="L4",
              avoid=[(580, 720, 476), (wg[0], wg[1], 600)], kinds=["step2", "step3", "flat", "flat", "notch", "slant", "mast"],
              clusters=[(150, 120), (470, 90), (1010, 140), (1230, 90)], snow="#56636a")

    # ---------------------------------------------------------------- P2: the main deco tower (d 520) + a short sky bridge
    LM = Layer(520, "#4d3035", "#23313b", "#273845", "#2f4556", "#3a5462", 240, 540, 720)
    p2 = kit.tower(598, 702, 176, 520, LM.fill(176 - 87 - 70, 176), crown=[(9, 28), (8, 24), (8, 20), (7, 15)],
                   spire=(70, 14, "stepped"), fins=[(611, 616, 1.16), (684, 689, 0.86)], facet=(650, 0.9),
                   tip=LM.tip, tip_to=180, name="P2")
    snow_crown(kit, p2, 520, "#76626a", thick=1.3)
    for (a, b, v0, v1) in [(630.5, 636.5, 92, 174), (641.5, 647.5, 82, 172), (652.5, 658.5, 82, 172), (663.5, 669.5, 92, 174)]:
        kit.rect(a, v0, b, v1, 519.8, [(v0, "#3f4a55"), (v0 + 26, "#4a5258"), (v1 - 26, "#76665a"), (v1, "#a07c5e")],
                 emissive=True, name="P2.strip")
    for (cu, v0, v1, lit, sd) in [(624, 200, 268, 0.7, 1), (676, 222, 282, 0.6, 4), (636, 346, 396, 0.6, 2)]:
        kit.slits(cu, v0, v1, 519.8, w=2.6, lit=lit, warm=("#58585a", "#7d6d62"), haze=0.0, pane_m=6.5, gap_m=3.4, seed=sd)
    kit.veil(468, 941, 480, color="#3d5765", a0=0.0, a1=0.66, name="veil4")

    # ---------------------------------------------------------------- L3 (d 360): canyon crowns, snow on the setbacks
    L3 = Layer(360, None, "#28363f", "#283a46", "#2e4452", "#3a5462", 560, 700, 880, slit=("#5a6670", "#8a7564"), slit_p=0.6)
    tower_row(kit, L3, XL, XR, 53, 524, 650, (18, 46), gap_rng=(0.05, 1.0), name="L3",
              kinds=["flat", "flat", "flat", "notch", "step2", "mast", "spire"], clusters=[(420, 110), (1000, 130)],
              avoid=[(wg[0] - 30, wg[1] + 10, 660)], snow="#56666d")
    kit.veil(520, 941, 300, color="#3d5866", a0=0.0, a1=0.55, name="veil3")

    # ---------------------------------------------------------------- canyon bridge (d 170, y -42)
    kit.bridge(XL, XR, 170, -42.0, width_m=3.0, deck_m=1.2, rail_m=1.0, post_m=2.8, mid_rail=0.55,
               top=("#3f4d55", "#4a585e"), fascia=("#23333c", "#26363f"), rail="#22313a",
               under=[(700, "#26373f"), (800, "#2c404c"), (941, "#36505e")],
               arches=[(250, 560, 746, 34, 40), (610, 920, 746, 34, 40), (970, 1280, 746, 34, 40), (-100, 200, 746, 34, 40),
                       (1330, 1640, 746, 34, 40)],
               lamp_light=0.0, name="canyon_bridge", snow={"band": ("#5b6d74", "#6b7f86"), "line": "#5b6d74", "alpha": 0.8})

    # ---------------------------------------------------------------- L2 (d 210)
    L2 = Layer(210, None, "#222f37", "#22323b", "#2b3f4b", "#37505e", 660, 800, 960, slit=("#5c6a72", "#8f7a66"), slit_p=0.6)
    tower_row(kit, L2, XL, XR, 71, 606, 770, (22, 56), gap_rng=(0.2, 1.3), name="L2",
              kinds=["flat", "flat", "flat", "notch", "step2", "spire"], snow="#5a6b72")
    kit.veil(620, 941, 150, color="#3d5866", a0=0.0, a1=0.45, name="veil2")

    # ---------------------------------------------------------------- L1 (d 110): near canyon crowns
    L1 = Layer(110, None, "#1c2930", "#1d2b33", "#23343e", "#2f4552", 780, 880, 1000, slit=("#6a6a66", "#9a7c62"), slit_p=0.7)
    tower_row(kit, L1, 230, 1260, 89, 724, 880, (30, 64), gap_rng=(0.5, 1.8), name="L1",
              kinds=["flat", "flat", "notch", "step2", "spire", "mast"], snow="#62747b")
    kit.veil(700, 941, 80, color="#3d5866", a0=0.0, a1=0.25, name="veil1")


# ------------------------------------------------------------------------------------------
# the skywalk, the head-house, the frames
# ------------------------------------------------------------------------------------------
def skywalk(kit):
    deck_top = [(576, "#55636a"), (582, "#6b7c83"), (589, "#7d8f95")]
    band = {"type": "v", "stops": [[576, "#8d7880", 0.85], [580, "#8c9ea3", 0.9], [589, "#9daeb2", 0.92]],
            "umul": [[200, 0.78], [600, 0.88], [1000, 0.95], [1300, 1.04], [1700, 0.9]]}
    sw = kit.bridge(-EDGE, W + EDGE, D_SW, 0.0, width_m=SW_W, deck_m=0.9, rail_m=1.1, post_m=1.5, mid_rail=0.55,
                    rail_px=1.6, post_px=1.4, top=deck_top,
                    fascia=[(588, "#1d2a31"), (591, "#141f25"), (614, "#121c22")], rail="#0c1216",
                    under=[(614, "#121c22"), (700, "#141f25"), (941, "#18252c")],
                    arches=[(298, 1192, 619.5, (120, 210), (150, 230))],
                    lamp_light=0.35, name="skywalk",
                    snow={"band": band, "line": "#7d8f95", "soft": 0.5})
    # a fine groove along the fascia (deco banding)
    kit.rect(-EDGE, 603, W + EDGE, 604.4, D_SW - 0.01, "#0f171c", name="skywalk.groove")
    return sw


def head_house(kit, sw):
    """the elevator head-house where the skywalk enters the right tower; the warm focal point"""
    pav_top = 372.0
    face = V([(250, "#212c34"), (pav_top, "#19232a"), (460, "#162026"), (576, "#172127"), (700, "#141e24")])
    kit.tower(1206, 1560, pav_top, D_PAV, face, crown=[(0, 0, 1)], fins=[(1206, 1214, 1.3), (1258, 1263, 1.12), (1369, 1374, 1.12)],
              name="pavilion", base=700)
    kit.rect(1206, 384, 1560, 386.5, D_PAV - 0.003, "#10181d", name="pavilion.cornice")
    # central bay above the door: rises in setbacks, vertical fins, a short mast
    bay = V([(200, "#2a333b"), (290, "#1e2830"), (400, "#1a242b"), (500, "#182229")])
    kit.tower(U_DOOR - 46, U_DOOR + 46, 296, D_PAV - 0.004, bay, crown=[(9, 18), (9, 14), (8, 11)], spire=(34, 3, "mast"),
              base=470, name="pavilion.bay")
    for k, du in enumerate((-24, -8, 8, 24)):
        kit.rect(U_DOOR + du - 2.5, 300, U_DOOR + du + 2.5, 452, D_PAV - 0.006,
                 V([(300, "#2b353c"), (380, "#232d34"), (452, "#2a2a2a")]), name="pavilion.fin")
    # snow on the setbacks (lit by the red sky: pinkish)
    caps = [(1206, 1560, pav_top), (U_DOOR - 46, U_DOOR + 46, 296), (U_DOOR - 37, U_DOOR + 37, 278), (U_DOOR - 28, U_DOOR + 28, 264),
            (U_DOOR - 20, U_DOOR + 20, 253)]
    for (a, b, v) in caps:
        kit.snow_cap([(a, v), (b, v)], D_PAV - 0.008, thick_px=1.7, color="#8d7880", name="pav.snow")
    # the warm wash of the door on its own wall (painted, small)
    kit.add(ellipse_pts(U_DOOR, 540, 110, 80, 36), D_PAV - 0.007,
            radial(U_DOOR, 540, 110, 80, [(0.0, "#6a5444", 0.55), (0.5, "#4a4038", 0.3), (1.0, "#2a2a2a", 0.0)]),
            name="door.wash")
    # doorway: stepped deco surround, warm elevator cab, a figure waiting inside
    dv_b = row_of(0.0, D_PAV)
    dh = px_at(2.9, D_PAV)
    dw = px_at(1.7, D_PAV)
    a, b = U_DOOR - dw / 2, U_DOOR + dw / 2
    vt = dv_b - dh
    surround = [(a - 9, dv_b), (a - 9, vt + 2), (a - 4, vt + 2), (a - 4, vt - 6), (a + 6, vt - 6), (a + 6, vt - 12),
                (b - 6, vt - 12), (b - 6, vt - 6), (b + 4, vt - 6), (b + 4, vt + 2), (b + 9, vt + 2), (b + 9, dv_b)]
    kit.slab(surround, D_PAV - 0.01, [(vt - 12, "#3a3633"), (vt + 30, "#4c443d"), (dv_b, "#6a5a4a")], name="door.surround")
    opening = [(a, dv_b), (a, vt), (a + 8, vt), (a + 8, vt - 6), (b - 8, vt - 6), (b - 8, vt), (b, vt), (b, dv_b)]
    kit.slab(opening, D_PAV - 0.02, [(vt - 6, "#b9804f"), (vt + 20, "#d39556"), (dv_b - 10, "#f0b070"), (dv_b, "#f3bc7c")],
             emissive=True, name="door.light")
    kit.rect(a + 5, vt + 6, a + 13, dv_b - 2, D_PAV - 0.03, [(vt, "#a8744c"), (dv_b, "#c9894f")], emissive=True, name="door.leaf")
    kit.rect(b - 13, vt + 6, b - 5, dv_b - 2, D_PAV - 0.03, [(vt, "#a8744c"), (dv_b, "#c9894f")], emissive=True, name="door.leaf")
    kit.glow(U_DOOR, vt + dh * 0.55, D_PAV - 0.04, 80, "#d19158", 0.3, sy=0.85, name="door.halo")
    kit.person(U_DOOR + 6, dv_b - 1.0, D_PAV + 0.4, "stairs", color="#120c09", z=D_PAV - 0.035, name="door.figure")
    kit.rect(a + 2, vt - 26, b - 2, vt - 21, D_PAV - 0.02, [(vt - 26, "#9a6a48"), (vt - 21, "#c08453")], emissive=True,
             name="door.transom")
    # the light falling out of the door onto the snowy deck (amber snow, a small spill)
    kit.add(ellipse_pts(U_DOOR, 582, 115, 9, 40), D_BACK, radial(U_DOOR, 582, 115, 9,
            [(0.0, "#c89a6c", 0.85), (0.45, "#b88a62", 0.55), (1.0, "#8a6a52", 0.0)]), z=sw["z_on"] - 0.002,
            name="door.spill", snow=True)
    # wall lamp left of the door (gooseneck, tight halo)
    kit.rect(1262, 470, 1264.4, 492, D_PAV - 0.01, "#0e1418", name="lamp.arm")
    kit.lamp(1270, 494, D_PAV - 0.05, r_px=2.6, shade="#0e1418", halo=6.0, halo_alpha=0.5,
             spill={"dx": 0, "dy": 26, "rx": 26, "ry": 30, "alpha": 0.18}, name="lamp")


def frames(kit):
    """the monumental dark masses framing both edges: two depths each side, pilasters, a chamfer,
    sparse tall window pairs"""
    # ---------------------------------------------------------------- right: tower (d 27) + near pier (d 19)
    rfill = V([(-200, "#111a20"), (300, "#10181e"), (600, "#111a20"), (941, "#131d23"), (1300, "#131d23")])
    kit.rect(RT_U, -EDGE, W + EDGE, H + EDGE, 27.0, rfill, name="rtower")
    kit.rect(RT_U, -EDGE, RT_U + 26, H + EDGE, 26.99, V([(-200, "#1b2830"), (400, "#1e2b32"), (941, "#1d2a30")]), name="rtower.edge")
    kit.rect(RT_U + 26, -EDGE, RT_U + 31, H + EDGE, 26.99, "#0b1216", name="rtower.slot")
    kit.rect(1540, -EDGE, 1552, H + EDGE, 26.99, V([(-200, "#141e24"), (941, "#162127")]), name="rtower.fin")
    window_pair(kit, 1478, 100, 30, 236, 26.98, name="rtower.win1")
    window_pair(kit, 1482, 690, 26, 200, 26.98, lit=(1, 1, 0, 1), name="rtower.win2")
    nfill = V([(-200, "#0e151a"), (500, "#0d1419"), (941, "#0f171c"), (1300, "#0f171c")])
    kit.rect(1606, -EDGE, W + EDGE, H + EDGE, 19.0, nfill, name="rpier")
    kit.rect(1606, -EDGE, 1615, H + EDGE, 18.99, V([(-200, "#151f25"), (941, "#172228")]), name="rpier.edge")
    # ---------------------------------------------------------------- left: slab (d 22) + second slab (d 30)
    l2fill = V([(-200, "#121b21"), (400, "#111a20"), (941, "#141f25"), (1300, "#141f25")])
    kit.rect(40, -EDGE, LS_U, H + EDGE, 30.0, l2fill, name="lslab2")
    kit.rect(LS_U - 16, -EDGE, LS_U, H + EDGE, 29.99, V([(-200, "#1a272e"), (400, "#1c2930"), (941, "#1d2b31")]), name="lslab2.edge")
    kit.rect(LS_U - 20, -EDGE, LS_U - 16, H + EDGE, 29.99, "#0c1317", name="lslab2.groove")
    window_pair(kit, 196, 470, 18, 120, 29.98, mull=3.0, lit=(1, 1, 1, 0), name="lslab2.win")
    lfill = V([(-200, "#0f161c"), (300, "#0e151b"), (700, "#10181e"), (941, "#111a20"), (1300, "#111a20")])
    kit.rect(-EDGE, -EDGE, 182, H + EDGE, 22.0, lfill, name="lslab")
    kit.rect(160, -EDGE, 182, H + EDGE, 21.99, V([(-200, "#151f26"), (400, "#16222a"), (941, "#18242b")]), name="lslab.face")
    kit.rect(155, -EDGE, 160, H + EDGE, 21.99, "#0b1115", name="lslab.groove")
    kit.rect(18, -EDGE, 30, H + EDGE, 21.99, V([(-200, "#121a20"), (941, "#131c22")]), name="lslab.pilaster")
    window_pair(kit, 64, 44, 34, 240, 21.98, name="lslab.win1")
    window_pair(kit, 98, 708, 30, 214, 21.98, lit=(1, 0, 1, 1), name="lslab.win2")


def build(kit):
    sky(kit)
    city(kit)
    sw = skywalk(kit)
    head_house(kit, sw)
    # the walker crossing toward the light, footprints behind
    v_feet = row_of(0.0, D_WALK)
    kit.footprints([(600, v_feet), (U_WALK - 12, v_feet)], color="#4f626a", alpha=0.85, min_px=1.4, name="prints")
    kit.person(U_WALK, v_feet, D_WALK, "walker", color="#0b1013", z=sw["z_on"], name="walker")
    frames(kit)
    kit.snowfall(1200, seed=7, d_near=4.0, d_far=320.0, mix_frac=(0.06, 0.34),
                 lamps=[(U_DOOR, 540, D_PAV, 110), (1270, 494, D_PAV, 50)])
    return {"skywalk": sw}


def main():
    kit = Kit("rooftops")
    build(kit)
    img = kit.render(OUT_PNG)
    kit.export_json(OUT_JSON)
    print("parts", len(kit.parts), "->", OUT_PNG)
    return kit, img


if __name__ == "__main__":
    main()
