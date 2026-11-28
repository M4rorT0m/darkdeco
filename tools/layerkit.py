#!/usr/bin/env python3
"""layerkit -- paint Dark Deco frames in the painting's layered art-deco style (numpy + PIL).

The game's look comes from one painting (reference/concept.jpg): flat silhouette layers at
discrete depths, like stage flats. Each layer is lighter and bluer than the one in front, every
surface carries its own soft vertical gradient, verticals stay vertical, bridges cross the frame
as thin bands, light is painted (window strips, small halos), and the red belongs to the sky.
docs/STYLE_BIBLE.md has the measured numbers. This module paints 1672x941 frames from such
primitives and records every primitive as data, so the same frame can be built in Godot as
camera-facing flats.

QUICK START
    import sys; sys.path.insert(0, r"C:/code/darkdeco/tools")
    from layerkit import Kit
    kit = Kit("rooftops")                      # FOG from rooftops/look_params.gd
    kit.sky([(0, "#3a1418"), (200, "#7a2328"), (430, "#c4483a")])
    kit.clouds(seed=3)
    t = kit.tower(700, 760, 300, d=900, crown=[(4, 14), (5, 12)], spire=(40, 3))
    kit.slits(720, 330, 600, 900)
    kit.bridge(-200, 1900, d=35, deck_m=1.2, arches=[(300, 900, 600, 120, 90)])
    kit.person(820, kit.row_of(0, 37), 37)     # feet on the deck, 1.8 m tall -> 48.6 px
    kit.snowfall(800, seed=1)
    kit.render("out.png"); kit.export_json("out.json")

CAMERA (the game camera, never rotated)
    camera at (0, 5.2, 0) looking -Z; focal 1000 px; principal point (530, 440); 1672x941.
    P(u, v, d) = ((u-530)*d/1000, 5.2-(v-440)*d/1000, -d)   world point at pixel (u, v), depth d
    row_of(y, d) = 440 - 1000*(y-5.2)/d                      screen row of height y at depth d
    px_at(m, d) = m*1000/d,  m_at(px, d) = px*d/1000,  person height = 1800/d px
    depth_for_row(v, y): depth where the horizontal plane Y=y shows at row v.

PRIMITIVES (all take screen px + a depth d in meters; colors are sRGB "#rrggbb" as seen on screen)
    slab(pts, d, fill) / rect(u0, v0, u1, v1, d, fill)       any flat polygon
    tower(u0, u1, top, d, crown=, spire=, fins=, facet=, tip=) shaft + stepped crown + spire
    windows(u0, v0, u1, v1, d, cols, rows, lit=)             pane grid, lit/unlit, frame/mullions
    slits(u, v0, v1, d)                                      a vertical column of slit windows
    bridge(u0, u1, d, y=0, arches=, corbels=)                deck band, fascia, railing, arches
    lamp(u, v, d)                                            small shape + tight halo + small spill
    sky(stops) / cloud(...) / clouds(seed)                   gradient + painted cloud streaks
    person(u, v_feet, d, kind)                               the painting's people, cut + scaled
    snow_cap(pts, d) / snow_band(poly, d)                    snow lines on edges, bands on decks
    snowfall(n) / footprints(path)                           flakes by depth, a trail of prints
    veil(v0, v1, d) / glow(u, v, d, r)                       haze veil between layers, additive halo
  Every primitive returns a dict (geometry handles such as the deck rows). Pass name= to label it.

FILLS (the `fill` argument)
    "#hex"                          solid
    ("#top", "#bottom")             vertical ramp over the shape's own height
    [(v, "#hex"), (v, "#hex", a)]   vertical ramp in absolute screen rows (optional alpha)
    V(stops) U(stops)               explicit vertical / horizontal ramp (absolute px)
    VREL(stops) UREL(stops)         ramp over each polygon's own bbox, positions 0..1
    radial(cu, cv, rx, ry, stops)   radial ramp, positions 0..1 of the radii
    linear(p0, p1, stops)           ramp along a direction, positions 0..1
    any fill dict may add "vmul": [(v, k), ...] / "umul": [(u, k), ...] brightness multipliers
    None                            the kit's tone for that depth: tone(d, v) over the shape

FOG / HAZE (exact port of scripts/builder.gd fog_amount / fog_color_lin / fogged / unfog)
    kit.haze(color, d, v, u=530, weight=1)   -> on-screen color of `color` at P(u, v, d)
    kit.unhaze(color, d, v, u=530)           -> base color that renders as `color` there
    kit.tone(d, v)                           -> the architecture color at depth d (haze of ARCH)
    kit.tone_ramp(d, v0, v1)                 -> vertical ramp stops of tone over v0..v1
  The fog dict is the active scene's FOG (rooftops/look_params.gd or scripts/look_params.gd).

PAINTER'S ORDER
  Parts are drawn far to near by their sort depth z (default z = d); equal z keeps call order,
  so details added after a face at the same depth sit on it. A bridge deck's top band sorts at
  its back edge, so people, prints and snow on the deck (z between the edges) draw over the band
  and under the railing.

RENDER
  kit.render(path=None, window=None, ss=3) -> PIL.Image. Polygons are rasterized at the sample
  centers of a 3x supersampled canvas (exact, no library rasterizer), composited in sRGB (additive
  parts in linear light), box-downsampled, then softened with the game's post filter
  (shaders/postfx.gdshader, blur_px 0.45 = a 9-tap Gaussian at +-0.45 px). window=(u0, v0, u1, v1)
  renders only part of the frame.

EXPORT FORMAT (kit.export_json(path))
  {"format": "darkdeco.layerkit/1", "scene": str, "frame": [1672, 941],
   "camera": {"pos": [0, 5.2, 0], "look": "-Z", "f": 1000, "u0": 530, "v0": 440},
   "fog": {...FOG dict...}, "post": {"blur_px": 0.45},
   "primitives": [{"id": int, "type": str, "name": str, "d": float, "args": {...},
                   "parts": [PART, ...]}, ...]}
  PART = {"name": str, "kind": "poly" | "person" | "flake",
          "d": float              geometric depth (m) of the flat,
          "z": float              painter's sort depth (draw far z first),
          "polys": [[[u, v], ...], ...]   screen px polygons (kind poly / flake),
          "dv": [[d per vertex], ...] | null   per-vertex depths for receding parts (deck tops),
          "fill": FILL dict (type solid|v|u|vrel|urel|radial|linear, "stops": [[pos, hex, alpha]]),
          "alpha": float, "blend": "mix" | "add", "soft": px (edge feather, Gaussian sigma),
          "fog": weight (0 = colors are final screen colors; 1 = colors are base colors and
                 the fog is applied on top, as Godot does),
          "emissive": bool (self-lit: windows, lamp shapes), "glow": bool (additive halo),
          "lamp_light": 0..1 (how much real Godot lamps should paint it), "snow": bool,
          person parts add {"person": kind, "feet": [u, v], "height_px": h, "flip": bool, "color"}}
  Godot import: for every part build a flat polygon from the world points P(u, v, d) (or
  P(u, v, dv[i]) per vertex), shade it with the fill evaluated at proj(p) with fog weight `fog`
  (0 -> final colors, exactly like regions/far_city.gd), route emissive parts to the window
  buffer, glow/add parts to the additive glow buffer, alpha < 1 / alpha stops / soft parts to the
  overlay buffer; spawn the game's person rig for person parts (feet at P(u, v, d)); the
  snowfall primitive's args configure the snow actor and its parts list every painted flake.

CLI
  python tools/layerkit.py proof        repaint the painting's canyon strip -> concepts/kit_proof*.png
  python tools/layerkit.py demo         a small rooftops sketch with every primitive -> concepts/kit_demo*
  python tools/layerkit.py fogtable [--scene rooftops]   tone(d, v) table of the scene's fog
  python tools/layerkit.py people OUT.png                the cut silhouettes, for checking
"""
from __future__ import annotations

import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONCEPT = os.path.join(PROJECT, "reference", "concept.jpg")
LOOKS = {"city": os.path.join("scripts", "look_params.gd"), "rooftops": os.path.join("rooftops", "look_params.gd")}

# ---------------------------------------------------------------------------------------------
# camera (identical to scripts/builder.gd)
# ---------------------------------------------------------------------------------------------
W, H = 1672, 941
F = 1000.0
U0, V0 = 530.0, 440.0
CAM_Y = 5.2


def set_camera(u0=None, v0=None, cam_y=None, f=None):
    """Use a different game camera for this scene. Call it BEFORE building primitives.

    The default is the city camera: (0, 5.2, 0) looking -Z, focal 1000 px, principal point
    (530, 440). The camera is never rotated, so verticals stay vertical.
    - v0 moves the horizon row. A smaller v0 raises the horizon, so the level camera looks
      "down" into the city like a shift lens.
    - cam_y is the camera height above the walkable level y = 0.
    export_json() records the camera in use, and the scene's Godot config must use the same
    values. Read the current values as layerkit.V0 etc.: a `from layerkit import V0` copy does
    not follow set_camera().
    """
    global U0, V0, CAM_Y, F
    if u0 is not None:
        U0 = float(u0)
    if v0 is not None:
        V0 = float(v0)
    if cam_y is not None:
        CAM_Y = float(cam_y)
    if f is not None:
        F = float(f)
    return {"u0": U0, "v0": V0, "cam_y": CAM_Y, "f": F}


def P(u, v, d):
    """World point (x, y, z) that renders at pixel (u, v) at depth d."""
    return ((u - U0) * d / F, CAM_Y - (v - V0) * d / F, -d)


def proj(x, y, z):
    """Pixel (u, v) of world point (x, y, z)."""
    d = -z
    return (U0 + F * x / d, V0 - F * (y - CAM_Y) / d)


def px_at(m, d):
    """pixels spanned by m meters at depth d"""
    return m * F / d


def m_at(px, d):
    """meters spanned by px pixels at depth d"""
    return px * d / F


def row_of(y, d):
    """screen row of world height y at depth d"""
    return V0 - F * (y - CAM_Y) / d


def col_of(x, d):
    """screen column of world x at depth d"""
    return U0 + F * x / d


def depth_for_row(v, y=0.0):
    """depth at which the horizontal plane Y = y shows at screen row v"""
    k = -(v - V0) / F
    if abs(k) < 1e-9:
        return float("inf")
    return (y - CAM_Y) / k


def person_px(d, h_m=1.8):
    """screen height of a person (h_m tall) at depth d"""
    return h_m * F / d


# ---------------------------------------------------------------------------------------------
# palette (measured on the painting; see docs/STYLE_BIBLE.md)
# ---------------------------------------------------------------------------------------------
ARCH = "#0e151b"          # local color of the architecture (what the nearest slabs show)
INK = "#0a0f13"           # people / railings, before haze
PAL = {
    "dark": ["#0e151b", "#10171d", "#11191f", "#131e24", "#162229"],
    "mid": ["#1b242a", "#1d2b31", "#202f37", "#223036", "#293237", "#2a3d49"],
    "light": ["#36454a", "#3c4544", "#41484e"],
    "warm_grey": "#665e55",
    "haze": ["#1c2d35", "#2f4250", "#3b5260"],
    "fog": "#3c5764",
    "far": ["#23313a", "#2c3f4d"],
    "far_tip": "#4d3035",
    "warm": ["#a16f4d", "#d19158"],
    "warm_hot": "#f0b070",
    "lamp_core": "#ffd7a0",
    "sky_city": ["#7b4441", "#804744", "#7c4f52", "#78555c", "#685d63", "#515868"],   # v 0, 80, 150, 200, 250, 275
    "cloud_city": ["#5c393d", "#634449"],                                    # high, low
    "sky_super": ["#3a1418", "#5a1e24", "#7a2328", "#9a2c2e", "#b83a34", "#c4483a"],
    "cloud_super": ["#4a1a20", "#6a2a30"],
    "deck": ["#5a6465", "#5c5b56", "#525250"],                               # lit deck band top..front
    "deck_curb": "#29333d",                                                  # dark line at its back edge
    "snow_shadow": "#4a5c63",
    "snow_mid": ["#6b7f86", "#8c9ea3"],
    "snow_lit": "#aab8bb",
    "snow_bright": "#c6cfcf",
    "snow_pink": ["#7d6a72", "#9c8890"],
    "snow_amber": ["#8a6a52", "#b88a62"],
}


# ---------------------------------------------------------------------------------------------
# colors
# ---------------------------------------------------------------------------------------------
def rgb(c) -> np.ndarray:
    """'#rrggbb' / 'rrggbb' / (r, g, b) floats 0..1 or ints 0..255 -> float array 0..1"""
    if isinstance(c, str):
        s = c.strip().lstrip("#")
        return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float64) / 255.0
    a = np.asarray(c, np.float64)[:3]
    return a / 255.0 if a.max() > 1.0 else a


def hexc(c) -> str:
    c = np.clip(np.asarray(rgb(c) if isinstance(c, str) else c, np.float64), 0.0, 1.0)
    return "#%02x%02x%02x" % tuple(int(round(float(x) * 255.0)) for x in c[:3])


def is_color(c) -> bool:
    if isinstance(c, str):
        return bool(re.fullmatch(r"#?[0-9a-fA-F]{6}", c.strip()))
    if isinstance(c, np.ndarray):
        return c.shape == (3,)
    return isinstance(c, (tuple, list)) and len(c) == 3 and all(isinstance(x, (int, float, np.floating, np.integer)) for x in c)


def s2l(c):
    c = np.asarray(c, np.float64)
    return np.where(c < 0.04045, c / 12.92, np.power((np.maximum(c, 0.0) + 0.055) / 1.055, 2.4))


def l2s(c):
    c = np.asarray(c, np.float64)
    return np.where(c < 0.0031308, 12.92 * c, 1.055 * np.power(np.maximum(c, 0.0), 1.0 / 2.4) - 0.055)


def mix(a, b, t) -> str:
    """sRGB lerp of two colors -> hex"""
    return hexc(rgb(a) * (1.0 - t) + rgb(b) * t)


def mul(c, k) -> str:
    """brightness multiply -> hex"""
    return hexc(rgb(c) * k)


def lum(c) -> float:
    return float(rgb(c) @ np.array([0.2126, 0.7152, 0.0722]))


# ---------------------------------------------------------------------------------------------
# look params (FOG / POST / BACKGROUND parsed from the scene's look_params.gd)
# ---------------------------------------------------------------------------------------------
def load_look(scene_or_path: str) -> dict:
    rel = LOOKS.get(scene_or_path, scene_or_path)
    path = rel if os.path.isabs(rel) else os.path.join(PROJECT, rel)
    txt = open(path, encoding="utf-8").read()
    out = {"path": path}
    for name in ("FOG", "POST"):
        m = re.search(r"const\s+%s\s*:?=\s*\{(.*?)\n\}" % name, txt, re.S)
        dct = {}
        if m:
            for k, v in re.findall(r'"(\w+)"\s*:\s*("[^"]*"|[-+0-9.eE]+)', m.group(1)):
                dct[k] = v.strip('"') if v.startswith('"') else float(v)
        out[name] = dct
    m = re.search(r'const\s+BACKGROUND\s*:?=\s*"([^"]+)"', txt)
    out["BACKGROUND"] = m.group(1) if m else "#000000"
    return out


class Fog:
    """The game's atmospheric fog (shaders/fog.gdshaderinc, scripts/builder.gd), vectorized."""

    def __init__(self, params: dict):
        self.p = dict(params)

    def amount(self, x, y, z, weight=1.0):
        fp = self.p
        x, y, z = (np.asarray(a, np.float64) for a in (x, y, z))
        dist = np.sqrt(x * x + (y - CAM_Y) ** 2 + z * z)
        d = np.maximum(dist - float(fp["start"]), 0.0)
        od = float(fp["density"]) * d
        k = 1.0 / max(float(fp["hfalloff"]), 0.001)
        a0 = float(np.clip(-(CAM_Y - float(fp["href"])) * k, -60.0, 60.0))
        a1 = np.clip(-(y - float(fp["href"])) * k, -60.0, 60.0)
        da = a1 - a0
        small = np.abs(da) < 1e-3
        integ = np.where(small, math.exp(a0), (np.exp(a1) - math.exp(a0)) / np.where(small, 1.0, da))
        od = od + float(fp["hdensity"]) * d * integ
        return np.minimum((1.0 - np.exp(-od)) * weight, float(fp["max"]))

    def color_lin(self, y):
        fp = self.p
        lo, hi = s2l(rgb(fp["color_low"])), s2l(rgb(fp["color_high"]))
        y0, y1 = float(fp["color_y0"]), float(fp["color_y1"])
        y = np.asarray(y, np.float64)
        t = np.zeros_like(y) if abs(y1 - y0) < 1e-9 else np.clip((y - y0) / (y1 - y0), 0.0, 1.0)
        return lo + (hi - lo) * t[..., None]

    def fogged(self, c, x, y, z, weight=1.0):
        """sRGB color(s) c seen at world point(s) -> sRGB after fog (arrays broadcast)"""
        a = self.amount(x, y, z, weight)[..., None]
        lin = s2l(c) * (1.0 - a) + self.color_lin(y) * a
        return l2s(lin)

    def unfog(self, target, x, y, z, weight=1.0):
        a = float(self.amount(x, y, z, weight))
        if a >= 0.999:
            return rgb(target)
        t = s2l(rgb(target))
        f = self.color_lin(y)
        return l2s(np.maximum((t - a * f) / (1.0 - a), 0.0))


# ---------------------------------------------------------------------------------------------
# fills
# ---------------------------------------------------------------------------------------------
def _stops_norm(stops):
    out = []
    for s in stops:
        out.append([float(s[0]), hexc(rgb(s[1])), float(s[2]) if len(s) > 2 else 1.0])
    out.sort(key=lambda s: s[0])
    return out


def V(*stops):
    """vertical ramp, absolute screen rows: V((v, color), (v, color, alpha), ...)"""
    stops = stops[0] if len(stops) == 1 and isinstance(stops[0], list) else stops
    return {"type": "v", "stops": _stops_norm(stops)}


def U(*stops):
    """horizontal ramp, absolute screen columns"""
    stops = stops[0] if len(stops) == 1 and isinstance(stops[0], list) else stops
    return {"type": "u", "stops": _stops_norm(stops)}


def VREL(*stops):
    """vertical ramp over each polygon's own height, positions 0 (top) .. 1 (bottom)"""
    stops = stops[0] if len(stops) == 1 and isinstance(stops[0], list) else stops
    return {"type": "vrel", "stops": _stops_norm(stops)}


def UREL(*stops):
    """horizontal ramp over each polygon's own width, positions 0 (left) .. 1 (right)"""
    stops = stops[0] if len(stops) == 1 and isinstance(stops[0], list) else stops
    return {"type": "urel", "stops": _stops_norm(stops)}


def radial(cu, cv, rx, ry, stops):
    return {"type": "radial", "center": [float(cu), float(cv)], "radius": [float(rx), float(ry)], "stops": _stops_norm(stops)}


def linear(p0, p1, stops):
    return {"type": "linear", "p0": [float(p0[0]), float(p0[1])], "p1": [float(p1[0]), float(p1[1])], "stops": _stops_norm(stops)}


def _with_mul(f, vmul=None, umul=None):
    f = dict(f)
    if vmul:
        f["vmul"] = [[float(a), float(b)] for a, b in vmul]
    if umul:
        f["umul"] = [[float(a), float(b)] for a, b in umul]
    return f


def scale_fill(f, k):
    """the same fill, every color multiplied by k (k may be a (r, g, b) tint)"""
    f = json.loads(json.dumps(f))
    kk = np.asarray(k, np.float64) if not np.isscalar(k) else np.array([k, k, k], np.float64)
    if f["type"] == "solid":
        f["color"] = hexc(rgb(f["color"]) * kk)
    else:
        for s in f["stops"]:
            s[1] = hexc(rgb(s[1]) * kk)
    return f


def _interp_stops(stops, x):
    pos = np.array([s[0] for s in stops], np.float64)
    cols = np.array([rgb(s[1]) for s in stops], np.float64)
    al = np.array([s[2] for s in stops], np.float64)
    x = np.asarray(x, np.float64)
    if len(pos) == 1:
        c = np.broadcast_to(cols[0], x.shape + (3,)).copy()
        return c, np.full(x.shape, al[0])
    c = np.stack([np.interp(x, pos, cols[:, i]) for i in range(3)], -1)
    return c, np.interp(x, pos, al)


# ---------------------------------------------------------------------------------------------
# geometry helpers
# ---------------------------------------------------------------------------------------------
def ellipse_pts(cu, cv, rx, ry, n=24, a0=0.0, a1=2 * math.pi):
    return [(cu + rx * math.cos(a0 + (a1 - a0) * i / n), cv + ry * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + (0 if a1 - a0 >= 2 * math.pi - 1e-9 else 1))]


def clip_half(poly, u_split, keep="right"):
    """Sutherland-Hodgman clip of a polygon against the vertical line u = u_split."""
    def inside(p):
        return p[0] >= u_split if keep == "right" else p[0] <= u_split
    out = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        ia, ib = inside(a), inside(b)
        if ia:
            out.append(a)
        if ia != ib:
            t = (u_split - a[0]) / (b[0] - a[0])
            out.append((u_split, a[1] + t * (b[1] - a[1])))
    return out


def clip_rows(poly, v_lo, v_hi):
    """clip a polygon to the band v_lo <= v <= v_hi"""
    def clip(pl, v, keep_below):
        out = []
        n = len(pl)
        for i in range(n):
            a, b = pl[i], pl[(i + 1) % n]
            ia = a[1] >= v if keep_below else a[1] <= v
            ib = b[1] >= v if keep_below else b[1] <= v
            if ia:
                out.append(a)
            if ia != ib:
                t = (v - a[1]) / (b[1] - a[1])
                out.append((a[0] + t * (b[0] - a[0]), v))
        return out
    return clip(clip(poly, v_lo, True), v_hi, False) if poly else poly


def band_along(pts, thick_top, thick_bot=0.0):
    """polygon of a band following polyline pts (left to right): thick_top px above, thick_bot below"""
    top = [(u, v - thick_top) for u, v in pts]
    bot = [(u, v + thick_bot) for u, v in reversed(pts)]
    return top + bot


def _bbox(polys):
    a = np.concatenate([np.asarray(p, np.float64) for p in polys], 0)
    return a[:, 0].min(), a[:, 1].min(), a[:, 0].max(), a[:, 1].max()


# ---------------------------------------------------------------------------------------------
# rasterizer + filters
# ---------------------------------------------------------------------------------------------
def _raster(poly_ss, bx0, by0, bw, bh):
    """Even-odd coverage of one polygon (ss-canvas coords) at the sample centers of the box
    [bx0, bx0+bw) x [by0, by0+bh). Returns bool (bh, bw)."""
    pts = np.asarray(poly_ss, np.float64)
    if len(pts) < 3 or bw <= 0 or bh <= 0:
        return np.zeros((max(bh, 0), max(bw, 0)), bool)
    xa, ya = pts[:, 0], pts[:, 1]
    xb, yb = np.roll(xa, -1), np.roll(ya, -1)
    yc = (by0 + np.arange(bh) + 0.5)[:, None]
    cond = ((ya <= yc) & (yc < yb)) | ((yb <= yc) & (yc < ya))
    if not cond.any():
        return np.zeros((bh, bw), bool)
    dy = np.where(yb != ya, yb - ya, 1.0)
    xc = xa + (yc - ya) * (xb - xa) / dy
    k = np.floor(xc - 0.5).astype(np.int64) + 1 - bx0
    k = np.clip(k, 0, bw)
    cnt = np.zeros((bh, bw + 1), np.int32)
    r, e = np.nonzero(cond)
    np.add.at(cnt, (r, k[r, e]), 1)
    return (np.cumsum(cnt[:, :bw], axis=1) & 1).astype(bool)


def _blur1d(a, sigma, axis):
    if sigma <= 1e-6:
        return a
    R = int(math.ceil(3.0 * sigma))
    x = np.arange(-R, R + 1, dtype=np.float64)
    k = np.exp(-0.5 * (x / sigma) ** 2)
    k /= k.sum()
    pad = [(0, 0)] * a.ndim
    pad[axis] = (R, R)
    ap = np.pad(a, pad, mode="edge")
    out = np.zeros_like(a)
    n = a.shape[axis]
    for i, kv in enumerate(k):
        sl = [slice(None)] * a.ndim
        sl[axis] = slice(i, i + n)
        out += kv * ap[tuple(sl)]
    return out


def gauss(a, sigma):
    return _blur1d(_blur1d(a, sigma, 0), sigma, 1)


def post_soften(img, blur_px=0.45):
    """The game's final filter (shaders/postfx.gdshader sample_soft): 3x3 taps at +-blur_px px,
    weights exp(-0.5*(x^2+y^2)), bilinear sampling. Separable; img float (h, w, 3)."""
    if blur_px <= 0.01:
        return img
    w1 = math.exp(-0.5)
    taps = [(-blur_px, w1), (0.0, 1.0), (blur_px, w1)]
    s = sum(w for _, w in taps)
    ker = {}
    for o, w in taps:
        f = math.floor(o)
        t = o - f
        ker[f] = ker.get(f, 0.0) + w / s * (1.0 - t)
        ker[f + 1] = ker.get(f + 1, 0.0) + w / s * t
    R = max(abs(k) for k in ker)
    out = img
    for axis in (0, 1):
        pad = [(0, 0)] * out.ndim
        pad[axis] = (R, R)
        ap = np.pad(out, pad, mode="edge")
        acc = np.zeros_like(out)
        n = out.shape[axis]
        for off, w in ker.items():
            if w == 0.0:
                continue
            sl = [slice(None)] * out.ndim
            sl[axis] = slice(R + off, R + off + n)
            acc += w * ap[tuple(sl)]
        out = acc
    return out


# ---------------------------------------------------------------------------------------------
# people: silhouettes cut from the painting
# ---------------------------------------------------------------------------------------------
# crop = (u0, v0, u1, v1) of the painting; poly = generous outline of the figure (anything
# inside it that is darker than the inpainted background becomes the figure); rails = painting
# rows where a railing line crosses the figure (filled from the rows above/below).
PEOPLE = {
    # the walker on the right walkway (the game's player pose): 1.8 m at d 34.7 = 52 px
    "walker": {"crop": (1068, 530, 1106, 596), "rails": [],
               "poly": [(1086.5, 534.6), (1093.4, 534.6), (1093.4, 543.5), (1093.2, 568.5), (1096.2, 569.5),
                        (1096.2, 585.5), (1098.8, 588.0), (1098.8, 592.0), (1089.5, 592.0), (1087.0, 586.5),
                        (1084.5, 592.0), (1075.0, 592.0), (1075.2, 583.0), (1076.6, 571.0), (1079.6, 556.0),
                        (1081.2, 547.5), (1084.6, 543.5), (1085.6, 536.5)]},
    # the figure walking on the left bridge (39 px). Its hat brim and legs are lost in the rails
    # and the haze, so it is cut along this traced outline (solid): fedora, coat, swinging arm,
    # striding legs.
    "bridge": {"crop": (350, 482, 384, 531), "rails": [509, 516, 522], "solid": True,
               "poly": [(366.0, 488.0), (370.0, 488.0), (369.6, 489.3), (370.0, 490.0), (370.0, 491.8),
                        (369.0, 492.0), (368.6, 493.0), (369.0, 494.2), (369.2, 496.0), (369.4, 499.0),
                        (370.0, 500.0), (370.2, 503.4), (371.2, 504.2), (372.0, 505.2), (373.2, 506.2),
                        (373.6, 507.6), (372.6, 508.2), (370.6, 507.8), (370.4, 509.5), (370.8, 512.0),
                        (372.0, 513.2), (372.2, 518.6), (372.0, 520.4), (372.8, 522.0), (373.0, 524.0),
                        (375.0, 524.8), (376.0, 525.6), (375.8, 527.0), (370.2, 527.0), (370.0, 525.6),
                        (369.2, 523.0), (368.6, 521.0), (368.0, 519.4), (366.8, 518.8), (365.6, 519.2),
                        (363.8, 520.0), (362.4, 521.6), (361.2, 523.0), (360.6, 525.0), (361.8, 526.0),
                        (362.6, 527.0), (355.0, 527.0), (355.4, 526.0), (356.8, 525.0), (357.0, 523.6),
                        (358.4, 521.2), (359.0, 519.4), (359.6, 517.0), (360.2, 513.0), (360.8, 510.0),
                        (360.6, 508.0), (360.0, 506.0), (360.4, 504.0), (361.0, 501.0), (361.8, 499.0),
                        (362.2, 497.0), (362.8, 495.2), (364.0, 494.0), (365.0, 493.2), (364.8, 492.2),
                        (364.0, 491.8), (364.0, 490.2), (365.0, 489.4), (365.6, 488.6)]},
    # the figure on the stairs (33 px). Its right side is as dark as the wall behind it, so it
    # is cut along this traced outline instead (solid): hat, head, coat, two legs.
    "stairs": {"crop": (683, 444, 707, 486), "rails": [], "solid": True,
               "poly": [(694.6, 448.4), (697.6, 448.4), (698.0, 449.6), (699.4, 450.0), (698.6, 450.8),
                        (698.6, 454.6), (700.2, 455.8), (700.6, 462.0), (701.0, 470.0), (700.6, 475.6),
                        (699.4, 476.0), (699.6, 481.6), (700.4, 482.6), (697.2, 482.6), (697.0, 477.0),
                        (695.4, 477.0), (695.0, 481.8), (695.8, 482.6), (692.4, 482.6), (692.8, 476.0),
                        (692.4, 470.0), (692.8, 462.0), (693.2, 456.0), (694.6, 454.6), (694.6, 450.8),
                        (693.6, 450.0), (694.6, 449.6)]},
    # the man at the shop counter, seated, upper body above the counter
    "counter": {"crop": (1314, 548, 1356, 594), "rails": [],
                "poly": [(1334.0, 553.8), (1344.0, 553.8), (1344.6, 561.0), (1342.6, 563.4), (1344.8, 567.0),
                         (1345.4, 574.4), (1350.2, 575.0), (1350.2, 580.6), (1345.0, 582.6), (1344.0, 586.0),
                         (1323.6, 586.0), (1324.6, 572.0), (1327.0, 565.0), (1331.4, 561.6), (1333.0, 558.0)]},
}
_PEOPLE_CACHE: dict = {}
_CONCEPT_CACHE: dict = {}


def _concept() -> np.ndarray:
    if "im" not in _CONCEPT_CACHE:
        _CONCEPT_CACHE["im"] = np.asarray(Image.open(CONCEPT).convert("RGB")).astype(np.float64) / 255.0
    return _CONCEPT_CACHE["im"]


def _shift_or(m, k=1):
    p = np.pad(m, k)
    out = np.zeros_like(m)
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            out |= p[k + dy:k + dy + m.shape[0], k + dx:k + dx + m.shape[1]]
    return out


def _flood(seed_mask, allowed):
    """pixels of `allowed` 4-connected to seed_mask"""
    reach = seed_mask & allowed
    while True:
        p = np.pad(reach, 1)
        grow = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & allowed & ~reach
        if not grow.any():
            return reach
        reach |= grow


def cut_person(kind: str) -> dict:
    """Alpha mask of one of the painting's people. Returns {"alpha": (h, w) float, "top": row of
    the hat top (mask px), "feet": row below the shoes, "cx": center column, "height": feet - top}."""
    if kind in _PEOPLE_CACHE:
        return _PEOPLE_CACHE[kind]
    spec = PEOPLE[kind]
    u0, v0, u1, v1 = spec["crop"]
    img = _concept()[v0:v1, u0:u1].copy()
    h, w = img.shape[:2]
    poly = [((u - u0) * 4.0, (v - v0) * 4.0) for u, v in spec["poly"]]
    covr = _raster(poly, 0, 0, w * 4, h * 4).reshape(h, 4, w, 4).mean((1, 3))
    inside = covr > 0.0
    lw = np.array([0.2126, 0.7152, 0.0722])
    L = img @ lw
    ink = img[inside][np.argsort(L[inside])[:max(3, int(0.06 * inside.sum()))]].mean(0)
    if spec.get("solid"):
        alpha = gauss(covr, 0.35)
    else:
        # background behind the figure: diffusion inpainting from the pixels around it
        B = img.copy()
        known = ~inside
        B[inside] = img[known].mean(0)
        for _ in range(600):
            P_ = np.pad(B, ((1, 1), (1, 1), (0, 0)), mode="edge")
            avg = (P_[:-2, 1:-1] + P_[2:, 1:-1] + P_[1:-1, :-2] + P_[1:-1, 2:]) * 0.25
            B[inside] = avg[inside]
        diff = B - ink
        den = np.maximum((diff * diff).sum(-1), 1e-6)
        alpha = np.clip(((B - img) * diff).sum(-1) / den, 0.0, 1.0)
        alpha[~inside] = 0.0
        for r in spec["rails"]:
            j = r - v0
            if 0 < j < h - 1:
                alpha[j] = np.minimum(alpha[j - 1], alpha[j + 1])
        # solid silhouette: close small gaps, fill holes, keep the main body, soft rim
        core = alpha > 0.42
        core = ~_shift_or(~_shift_or(core), 1) if core.any() else core      # closing (dilate, erode)
        outside = _flood(np.pad(np.ones((h - 2, w - 2), bool), 1, constant_values=False) == False, ~core)  # noqa: E712
        core = core | ~outside                                              # holes filled
        lab = core.copy()
        if lab.any():
            yy, xx = np.unravel_index(np.argmax(gauss(core.astype(float), 2.0)), core.shape)
            seed = np.zeros_like(core)
            seed[yy, xx] = True
            core = _flood(seed, core)
        rim = _shift_or(core) & ~core
        alpha = np.where(core, 1.0, np.where(rim, np.clip((alpha - 0.08) / 0.5, 0.0, 1.0), 0.0))
    rows = np.nonzero(alpha.max(1) >= 0.5)[0]
    top, bot = float(rows[0]), float(rows[-1] + 1)
    cols = alpha.sum(0)
    cx = float((cols * (np.arange(w) + 0.5)).sum() / cols.sum())
    out = {"alpha": alpha.astype(np.float32), "top": top, "feet": bot, "cx": cx, "height": bot - top,
           "ink": hexc(ink), "src": spec["crop"]}
    _PEOPLE_CACHE[kind] = out
    return out


# ---------------------------------------------------------------------------------------------
# smooth 1-D noise for painted edges (clouds, snow)
# ---------------------------------------------------------------------------------------------
def _noise1d(x, seed, waves=((260, 1.0), (120, 0.55), (55, 0.3), (23, 0.14))):
    rs = np.random.RandomState(seed)
    out = np.zeros_like(np.asarray(x, np.float64))
    tot = 0.0
    for lam, amp in waves:
        lam2 = lam * (0.75 + 0.5 * rs.rand())
        ph = rs.rand() * 2 * math.pi
        out += amp * np.sin(2 * math.pi * np.asarray(x) / lam2 + ph)
        tot += amp
    return out / tot


def _smoothstep(e0, e1, x):
    t = np.clip((np.asarray(x, np.float64) - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------------------------------------
# the kit
# ---------------------------------------------------------------------------------------------
class Kit:
    """A layered painter for one frame of one scene. See the module docstring."""

    def __init__(self, scene: str = "rooftops", ss: int = 3):
        self.scene = scene
        self.look = load_look(scene)
        self.fog = Fog(self.look["FOG"])
        self.blur_px = float(self.look["POST"].get("blur_px", 0.45))
        self.background = self.look["BACKGROUND"]
        self.ss = int(ss)
        self.prims: list = []
        self.parts: list = []

    # ---- camera / fog helpers (instance aliases for convenience) ----------------------------
    P = staticmethod(P)
    proj = staticmethod(proj)
    px_at = staticmethod(px_at)
    m_at = staticmethod(m_at)
    row_of = staticmethod(row_of)
    col_of = staticmethod(col_of)
    depth_for_row = staticmethod(depth_for_row)
    person_px = staticmethod(person_px)

    def haze(self, color, d, v, u=U0, weight=1.0) -> str:
        """On-screen color of a surface of (base) color `color` at pixel (u, v), depth d."""
        x, y, z = P(u, v, d)
        return hexc(self.fog.fogged(rgb(color), x, y, z, weight))

    def unhaze(self, color, d, v, u=U0, weight=1.0) -> str:
        """Base color that the fog at P(u, v, d) turns into the on-screen `color`."""
        x, y, z = P(u, v, d)
        return hexc(self.fog.unfog(color, x, y, z, weight))

    def fog_amount(self, d, v, u=U0) -> float:
        return float(self.fog.amount(*P(u, v, d)))

    def tone(self, d, v, u=U0, base=ARCH) -> str:
        """The architecture's on-screen color at depth d and row v (haze of ARCH)."""
        return self.haze(base, d, v, u)

    def tone_ramp(self, d, v0, v1, base=ARCH, n=5, u=U0, k=1.0):
        """Vertical ramp stops of tone(d, v) between rows v0 and v1 (times brightness k)."""
        vs = np.linspace(v0, v1, n)
        return [(float(v), mul(self.haze(base, d, v, u), k)) for v in vs]

    # ---- bookkeeping ------------------------------------------------------------------------
    def _prim(self, type_, name, d, args):
        prim = {"id": len(self.prims), "type": type_, "name": name or "%s_%d" % (type_, len(self.prims)),
                "d": float(d) if np.isscalar(d) else [float(x) for x in d], "args": _jsonable(args), "parts": []}
        self.prims.append(prim)
        return prim

    def _fill(self, fill, polys, d, k=1.0):
        """normalize a fill argument (see FILLS in the module docstring)"""
        if fill is None:
            _, vt, _, vb = _bbox(polys)
            return {"type": "v", "stops": _stops_norm(self.tone_ramp(d, vt, vb, k=k))}
        if isinstance(fill, dict):
            f = json.loads(json.dumps(fill))
            if "stops" in f:
                f["stops"] = _stops_norm(f["stops"])
            if "color" in f:
                f["color"] = hexc(rgb(f["color"]))
            return f
        if is_color(fill):
            return {"type": "solid", "color": hexc(rgb(fill))}
        if isinstance(fill, (tuple, list)) and len(fill) == 2 and is_color(fill[0]) and is_color(fill[1]):
            _, vt, _, vb = _bbox(polys)
            return {"type": "v", "stops": _stops_norm([(vt, fill[0]), (vb, fill[1])])}
        if isinstance(fill, (tuple, list)) and all(isinstance(s, (tuple, list)) and len(s) >= 2 for s in fill):
            return {"type": "v", "stops": _stops_norm(fill)}
        raise ValueError("bad fill: %r" % (fill,))

    def add(self, polys, d, fill=None, *, z=None, alpha=1.0, blend="mix", soft=0.0, name="", prim=None,
            emissive=False, glow=False, lamp_light=0.0, fog=0.0, snow=False, dv=None, kind="poly", extra=None):
        """Low-level: one flat part (one or more polygons sharing a fill) at depth d.
        polys: a polygon [(u, v), ...] or a list of polygons. Returns the part dict."""
        if polys and isinstance(polys[0][0], (int, float, np.floating, np.integer)):
            polys = [polys]
        polys = [[(float(u), float(v)) for u, v in p] for p in polys if len(p) >= 3]
        if not polys and kind == "poly":
            return None
        own = prim is None
        if own:
            prim = self._prim("slab", name, d, {})
        part = {"name": name or prim["name"], "kind": kind, "d": float(d), "z": float(d if z is None else z),
                "polys": polys, "dv": dv, "fill": self._fill(fill, polys, d) if polys or fill is not None else None,
                "alpha": float(alpha), "blend": blend, "soft": float(soft), "fog": float(fog),
                "emissive": bool(emissive), "glow": bool(glow), "lamp_light": float(lamp_light), "snow": bool(snow),
                "seq": len(self.parts)}
        if extra:
            part.update(extra)
        prim["parts"].append(part)
        self.parts.append(part)
        return part

    # ---- flats --------------------------------------------------------------------------------
    def slab(self, pts, d, fill=None, *, name=None, **kw):
        """Any flat polygon at depth d (a frame slab, a facade, a cut-out)."""
        prim = self._prim("slab", name, d, {"pts": pts, "fill": fill})
        self.add(pts, d, fill, prim=prim, name=prim["name"], **kw)
        return {"prim": prim}

    def rect(self, u0, v0, u1, v1, d, fill=None, *, name=None, **kw):
        prim = self._prim("slab", name, d, {"rect": [u0, v0, u1, v1], "fill": fill})
        self.add([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], d, fill, prim=prim, name=prim["name"], **kw)
        return {"prim": prim}

    # ---- tower --------------------------------------------------------------------------------
    def tower(self, u0, u1, top, d, fill=None, *, base=None, crown=(), spire=None, fins=(), facet=None,
              tip=None, tip_to=None, name=None, z=None, lamp_light=0.0):
        """A tower flat: shaft u0..u1 from row `top` down to `base` (default below the frame),
        crowned by setback tiers and an optional spire. Returns geometry handles.
          crown : [(inset_px, height_px), ...] tiers from the shaft up; a tier may be
                  (inset, h, "slant") for a chamfered shoulder, or (inset_l, inset_r, h[, kind]).
          spire : (height_px, base_width_px[, "needle" | "stepped" | "mast"]) on the top tier.
          fins  : [(ua, ub, k[, v_top])] vertical strips, k = brightness multiple of the fill
                  (1.2 = lighter pilaster, 0.8 = darker slot); v_top defaults to the shaft top.
          facet : (u_split, k) the part of the silhouette right of u_split times k (a side face).
          tip   : color at the very top (maroon-violet against the sky), blending into the
                  fill by row tip_to (default: the shaft top).
          fill  : any fill; None = tone(d) over the whole height."""
        base = H + 300.0 if base is None else float(base)
        prim = self._prim("tower", name, d, dict(u0=u0, u1=u1, top=top, base=base, crown=crown, spire=spire,
                                                 fins=fins, facet=facet, tip=tip, fill=fill))
        L, R, T = float(u0), float(u1), float(top)
        left = [(L, base), (L, T)]
        right = [(R, T), (R, base)]
        steps = []
        for tier in crown:
            kind = "step"
            if len(tier) == 2:
                il, ir, h = tier[0], tier[0], tier[1]
            elif len(tier) == 3 and isinstance(tier[2], str):
                il, ir, h, kind = tier[0], tier[0], tier[1], tier[2]
            else:
                il, ir, h = tier[0], tier[1], tier[2]
                kind = tier[3] if len(tier) > 3 else "step"
            nL, nR, nT = L + il, R - ir, T - h
            if kind == "slant":
                left += [(nL, nT)]
                right = [(nR, nT)] + right
            else:
                left += [(nL, T), (nL, nT)]
                right = [(nR, nT), (nR, T)] + right
            steps.append((nL, nR, nT))
            L, R, T = nL, nR, nT
        outline = left + right
        top_row = T
        spire_poly = None
        if spire:
            sh, sw = float(spire[0]), float(spire[1])
            sk = spire[2] if len(spire) > 2 else "needle"
            cu = (L + R) / 2.0
            if sk == "stepped":
                # three little ribbed tiers then a needle (tower C of the painting)
                w0 = sw
                pts_l, pts_r = [], []
                v = T
                for i in range(3):
                    hh = sh * (0.17, 0.12, 0.09)[i]
                    pts_l += [(cu - w0 / 2, v), (cu - w0 / 2, v - hh)]
                    pts_r = [(cu + w0 / 2, v - hh), (cu + w0 / 2, v)] + pts_r
                    v -= hh
                    w0 *= 0.68
                pts_l += [(cu - w0 / 2.6, v), (cu, T - sh)]
                pts_r = [(cu + w0 / 2.6, v)] + pts_r
                spire_poly = pts_l + pts_r
            elif sk == "mast":
                spire_poly = [(cu - sw / 2, T + 0.5), (cu - sw / 2, T - sh * 0.85), (cu, T - sh),
                              (cu + sw / 2, T - sh * 0.85), (cu + sw / 2, T + 0.5)]
            else:
                spire_poly = [(cu - sw / 2, T + 0.5), (cu - sw * 0.32, T - sh * 0.45), (cu - sw * 0.12, T - sh * 0.85),
                              (cu, T - sh), (cu + sw * 0.12, T - sh * 0.85), (cu + sw * 0.32, T - sh * 0.45),
                              (cu + sw / 2, T + 0.5)]
            top_row = T - sh
        # fill over the whole height (+ tip tint)
        if fill is None:
            f = {"type": "v", "stops": _stops_norm(self.tone_ramp(d, top_row, min(base, H + 50), n=7))}
        else:
            f = self._fill(fill, [outline], d)
        if tip is not None and f["type"] in ("v", "solid"):
            st = f["stops"] if f["type"] == "v" else [[top_row, f["color"], 1.0], [base, f["color"], 1.0]]
            t_end = float(top) if tip_to is None else float(tip_to)
            c_end = hexc(_interp_stops(st, np.array([t_end]))[0][0])
            st = [s for s in st if s[0] > t_end + 0.01]
            f = {"type": "v", "stops": _stops_norm([(top_row, tip), (t_end, c_end)] + [tuple(s) for s in st])}
            for key in ("vmul", "umul"):
                if fill is not None and isinstance(fill, dict) and key in fill:
                    f[key] = fill[key]
        zz = d if z is None else z
        self.add(outline, d, f, prim=prim, name=prim["name"] + ".body", z=zz, lamp_light=lamp_light)
        if spire_poly:
            self.add(spire_poly, d, f, prim=prim, name=prim["name"] + ".spire", z=zz)
        if facet:
            us, k = facet
            fp = clip_half(outline, float(us), "right")
            if len(fp) >= 3:
                self.add(fp, d, scale_fill(f, k), prim=prim, name=prim["name"] + ".facet", z=zz)
        for fin in fins:
            ua, ub, k = fin[0], fin[1], fin[2]
            vt = float(fin[3]) if len(fin) > 3 else float(top)
            self.add([(ua, vt), (ub, vt), (ub, base), (ua, base)], d, scale_fill(f, k), prim=prim,
                     name=prim["name"] + ".fin", z=zz)
        return {"prim": prim, "fill": f, "top": float(top), "crown_top": T, "tip": top_row, "u0": float(u0),
                "u1": float(u1), "steps": steps, "outline": outline}

    # ---- windows ------------------------------------------------------------------------------
    def windows(self, u0, v0, u1, v1, d, cols=1, rows=1, *, gap=None, lit=1.0, seed=0, warm=None,
                unlit=None, frame=None, haze=0.55, name=None, z=None, glow=0.0):
        """A grid of panes inside the rect: cols x rows, gap = (gu, gv) px between panes
        (default ~0.5 m). lit: fraction (seeded random), or a string/list of 1/0 per pane,
        row-major. Lit panes get a warm ramp (top warm[0] -> bottom warm[1], default
        #a16f4d -> #d19158) hazed with weight `haze` (lit windows cut through the haze).
        unlit: color for dark panes (None = leave the wall). frame: color under the whole grid
        (shows in the gaps as mullions). glow > 0 adds a faint additive halo around lit panes."""
        prim = self._prim("windows", name, d, dict(rect=[u0, v0, u1, v1], cols=cols, rows=rows, gap=gap, lit=lit,
                                                   seed=seed, warm=warm, unlit=unlit, frame=frame))
        zz = d if z is None else z
        if gap is None:
            g = max(1.0, px_at(0.45, d))
            gap = (g if cols > 1 else 0.0, g if rows > 1 else 0.0)
        gu, gv = gap
        cw = (u1 - u0 - (cols - 1) * gu) / cols
        ch = (v1 - v0 - (rows - 1) * gv) / rows
        n = cols * rows
        if isinstance(lit, (int, float)):
            rs = np.random.RandomState(seed)
            pattern = list(rs.rand(n) < lit)
        else:
            s = "".join(str(c) for c in lit) if not isinstance(lit, str) else lit
            s = s.replace(" ", "").replace("\n", "")
            pattern = [(s[i % len(s)] == "1") for i in range(n)]
        if frame is not None:
            self.add([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], d, frame, prim=prim, name=prim["name"] + ".frame", z=zz)
        lit_p, dark_p = [], []
        for r in range(rows):
            for c in range(cols):
                a, b = u0 + c * (cw + gu), v0 + r * (ch + gv)
                q = [(a, b), (a + cw, b), (a + cw, b + ch), (a, b + ch)]
                (lit_p if pattern[r * cols + c] else dark_p).append(q)
        if dark_p and unlit is not None:
            self.add(dark_p, d, unlit, prim=prim, name=prim["name"] + ".unlit", z=zz)
        if lit_p:
            w0, w1 = warm or PAL["warm"]
            vm = (v0 + v1) / 2.0
            c0 = self.haze(w0, d, vm, (u0 + u1) / 2, weight=haze)
            c1 = self.haze(w1, d, vm, (u0 + u1) / 2, weight=haze)
            self.add(lit_p, d, VREL((0.0, c0), (1.0, c1)), prim=prim, name=prim["name"] + ".lit", z=zz, emissive=True)
            if glow > 0:
                for q in lit_p:
                    a, b = q[0]
                    cww, chh = q[2][0] - a, q[2][1] - b
                    self.glow(a + cww / 2, b + chh / 2, d, max(cww, chh) * 0.9, c1, glow, _prim=prim, z=zz)
        return {"prim": prim, "pane": (cw, ch)}

    def slits(self, u, v0, v1, d, *, w=None, pane_m=3.4, gap_m=1.0, lit=1.0, seed=0, warm=None, haze=0.55,
              name=None, z=None, unlit=None):
        """A vertical column of slit windows centered on column u, from row v0 down to v1:
        width w px (default 0.9 m, at least 1.2 px), panes pane_m tall with gap_m between."""
        w = max(1.2, px_at(0.9, d)) if w is None else w
        ph, gp = max(1.5, px_at(pane_m, d)), max(1.0, px_at(gap_m, d))
        rows = max(1, int(round((v1 - v0 + gp) / (ph + gp))))
        return self.windows(u - w / 2, v0, u + w / 2, v1, d, 1, rows, gap=(0.0, gp), lit=lit, seed=seed, warm=warm,
                            haze=haze, name=name or "slits_%d" % len(self.prims), z=z, unlit=unlit)

    # ---- bridges / walkways -------------------------------------------------------------------
    def bridge(self, u0, u1, d, y=0.0, *, width_m=4.0, deck_m=1.2, rail_m=1.1, post_m=2.15, rail_px=None,
               post_px=None, mid_rail=0.67, top=None, fascia=None, rail=None, under=None, arches=(),
               under_to=None, corbels=None, posts=True, name=None, lamp_light=0.35, snow=None, curb=True):
        """A bridge / skywalk crossing the frame as a thin band. d = depth of its near edge (or
        (d_left, d_right) for a walkway that recedes gently). y = deck top height (0 = the main
        walkway level, 5.2 m under the camera).
          deck top band  : near edge row_of(y, d) up to the back edge row_of(y, d + width_m)
          fascia         : deck_m tall front face under the near edge
          railing        : top rail at y + rail_m (rail_px thick), posts every post_m, mid rail at
                           mid_rail * rail_m (the painting's: 0.67; False = none)
          curb           : thin dark line along the deck's back edge (True = deck_curb hazed,
                           a color, or False)
          under/arches   : wall under the fascia down to under_to (default below the frame) with
                           arch openings [(ua, ub, v_crown, rx, ry)]: an opening from ua to ub
                           whose top is at v_crown, top corners rounded with radii rx, ry px
                           (rx = (ub-ua)/2 gives a full round/elliptic arch); open below.
          corbels        : {"every_m": 4.3, "w_m": 0.5, "h_m": 1.0} small stepped brackets
          snow           : None or a dict for snow_band/snow_cap colors ({} = defaults)
        Returns rows/handles: v_top(u), v_back(u), v_bottom(u), v_rail(u), z_on (sort depth for
        things standing on the deck)."""
        dl, dr = (float(d), float(d)) if np.isscalar(d) else (float(d[0]), float(d[1]))
        prim = self._prim("bridge", name, (dl, dr), dict(u0=u0, u1=u1, d=[dl, dr], y=y, width_m=width_m, deck_m=deck_m,
                                                        rail_m=rail_m, post_m=post_m, arches=arches, under_to=under_to,
                                                        corbels=corbels))
        x0, x1 = (u0 - U0) * dl / F, (u1 - U0) * dr / F

        def at(s, yy, extra_d=0.0):
            X = x0 + s * (x1 - x0)
            D = dl + s * (dr - dl) + extra_d
            return (U0 + F * X / D, V0 - F * (yy - CAM_Y) / D)

        def dep(s):
            return dl + s * (dr - dl)

        dm = (dl + dr) / 2.0
        tl, tr = at(0, y), at(1, y)
        bl, br = at(0, y, width_m), at(1, y, width_m)
        fl, fr = at(0, y - deck_m), at(1, y - deck_m)
        zf = min(dl, dr)
        # deck top band (visible from above when the deck is under the eye)
        if tl[1] > bl[1] + 0.05 or tr[1] > br[1] + 0.05:
            topf = top if top is not None else (mul(self.tone(dm + width_m, (bl[1] + br[1]) / 2), 1.0), mul(self.tone(dm, (tl[1] + tr[1]) / 2), 1.0))
            band = [bl, br, tr, tl]
            self.add(band, dm, topf, prim=prim, name=prim["name"] + ".top", z=max(dl, dr) + width_m,
                     dv=[dl + width_m, dr + width_m, dr, dl], lamp_light=lamp_light)
            if curb and (tl[1] - bl[1] > 2.5 or tr[1] - br[1] > 2.5):
                cc = curb if is_color(curb) else self.haze(self.unhaze(PAL["deck_curb"], 63.4, 522.0), dm + width_m,
                                                          (bl[1] + br[1]) / 2)
                cw = 1.3
                self.add([bl, br, (br[0], br[1] + cw), (bl[0], bl[1] + cw)], dm, cc, prim=prim, name=prim["name"] + ".curb",
                         z=max(dl, dr) + width_m - 0.0005, dv=[dl + width_m, dr + width_m, dr + width_m, dl + width_m])
        # fascia (front face)
        ff = fascia if fascia is not None else None
        self.add([tl, tr, fr, fl], dm, ff, prim=prim, name=prim["name"] + ".fascia", z=zf + 0.002,
                 dv=[dl, dr, dr, dl] if dl != dr else None, lamp_light=lamp_light * 0.5)
        # under-structure with arch openings
        if arches or under_to is not None:
            vb = float(under_to) if under_to is not None else H + 300.0
            outline = [fl, fr, (fr[0], vb)]

            def pair(x, dflt):
                if x is None:
                    return (dflt, dflt)
                return (float(x[0]), float(x[1])) if isinstance(x, (tuple, list)) else (float(x), float(x))

            for (ua, ub, vc, *rad) in sorted(arches, key=lambda a: -a[0]):
                # vc, rx, ry may be (left, right) pairs: sloped tops / splayed corners of a
                # receding arcade
                vcl, vcr = pair(vc, 0.0)
                rxl, rxr = pair(rad[0] if len(rad) > 0 else None, (ub - ua) / 2.0)
                ryl, ryr = pair(rad[1] if len(rad) > 1 else None, None) if len(rad) > 1 else (rxl, rxr)
                rxl, rxr = min(rxl, (ub - ua) / 2.0), min(rxr, (ub - ua) / 2.0)

                def top_at(uu):
                    return vcl + (vcr - vcl) * (uu - ua) / max(ub - ua, 1e-6)

                outline.append((ub, vb))
                outline.append((ub, top_at(ub - rxr) + ryr))
                for i in range(1, 13):           # right corner: from (ub, top+ry) to (ub-rx, top)
                    a = math.pi / 2 * i / 12
                    outline.append((ub - rxr + rxr * math.cos(a), top_at(ub - rxr) + ryr - ryr * math.sin(a)))
                outline.append((ua + rxl, top_at(ua + rxl)))
                for i in range(1, 13):           # left corner: from (ua+rx, top) to (ua, top+ry)
                    a = math.pi / 2 + math.pi / 2 * i / 12
                    outline.append((ua + rxl + rxl * math.cos(a), top_at(ua + rxl) + ryl - ryl * math.sin(a)))
                outline.append((ua, vb))
            outline.append((fl[0], vb))
            uf = under if under is not None else None
            self.add(outline, dm, uf, prim=prim, name=prim["name"] + ".under", z=zf + 0.003)
        # corbels
        if corbels:
            cb = {"every_m": 4.3, "w_m": 0.5, "h_m": 1.0, "steps": 2}
            cb.update(corbels if isinstance(corbels, dict) else {})
            length = math.hypot(x1 - x0, dr - dl)
            n = max(1, int(length / cb["every_m"]))
            cps = []
            for i in range(n + 1):
                s = i / n
                D = dep(s)
                cu, cv = at(s, y - deck_m)
                wpx, hpx = px_at(cb["w_m"], D), px_at(cb["h_m"], D)
                st = int(cb["steps"])
                pts = [(cu - wpx / 2, cv - 0.5)]
                for k in range(st):
                    f0 = 1.0 - k / st
                    f1 = 1.0 - (k + 1) / st
                    pts.append((cu - wpx / 2 * f0, cv + hpx * (k + 1) / st))
                    pts.append((cu - wpx / 2 * max(f1, 0.25), cv + hpx * (k + 1) / st))
                right = [(2 * cu - a, b) for a, b in reversed(pts)]
                cps.append(pts + right)
            self.add(cps, dm, fascia if fascia is not None else None, prim=prim, name=prim["name"] + ".corbels", z=zf + 0.0025)
        # railing (top rail, mid rail, posts) at the near edge
        rc = rail if rail is not None else self.haze(INK, dm, (tl[1] + tr[1]) / 2)
        rpx = rail_px if rail_px is not None else max(1.1, px_at(0.07, dm))
        ppx = post_px if post_px is not None else max(1.0, px_at(0.06, dm))
        rl, rr = at(0, y + rail_m), at(1, y + rail_m)
        zr = zf - 0.002
        if rail_m > 0:
            parts = [[(rl[0], rl[1] - rpx / 2), (rr[0], rr[1] - rpx / 2), (rr[0], rr[1] + rpx / 2), (rl[0], rl[1] + rpx / 2)]]
            if mid_rail:
                mf = 0.5 if mid_rail is True else float(mid_rail)
                ml, mr = at(0, y + rail_m * mf), at(1, y + rail_m * mf)
                mp = rpx * 0.75
                parts.append([(ml[0], ml[1] - mp / 2), (mr[0], mr[1] - mp / 2), (mr[0], mr[1] + mp / 2), (ml[0], ml[1] + mp / 2)])
            if posts:
                length = math.hypot(x1 - x0, dr - dl)
                n = max(1, int(length / post_m))
                for i in range(n + 1):
                    s = i / n
                    D = dep(s)
                    pu, pv0 = at(s, y + rail_m)
                    _, pv1 = at(s, y)
                    pw = max(ppx * dm / D, 0.9) if dl != dr else ppx
                    parts.append([(pu - pw / 2, pv0), (pu + pw / 2, pv0), (pu + pw / 2, pv1), (pu - pw / 2, pv1)])
            self.add(parts, dm, rc, prim=prim, name=prim["name"] + ".rail", z=zr)
        if snow is not None:
            sc = dict(snow)
            band_col = sc.get("band", (PAL["snow_mid"][0], PAL["snow_lit"]))
            # pale soft band on the deck top + a fine line on the rail
            self.add([bl, br, tr, tl], dm, band_col, prim=prim, name=prim["name"] + ".snow", z=max(dl, dr) + width_m - 0.001,
                     soft=sc.get("soft", 0.6), alpha=sc.get("alpha", 0.9), snow=True, dv=[dl + width_m, dr + width_m, dr, dl])
            if rail_m > 0:
                lc = sc.get("line", PAL["snow_mid"][1])
                self.add([[(rl[0], rl[1] - rpx / 2 - max(0.8, rpx * 0.6)), (rr[0], rr[1] - rpx / 2 - max(0.8, rpx * 0.6)),
                           (rr[0], rr[1] - rpx / 2 + 0.2), (rl[0], rl[1] - rpx / 2 + 0.2)]], dm, lc, prim=prim,
                         name=prim["name"] + ".snowline", z=zr - 0.001, soft=0.25, snow=True)

        def lerp_row(pa, pb):
            return lambda u: pa[1] + (pb[1] - pa[1]) * (u - pa[0]) / (pb[0] - pa[0] if pb[0] != pa[0] else 1.0)

        return {"prim": prim, "v_top": lerp_row(tl, tr), "v_back": lerp_row(bl, br), "v_bottom": lerp_row(fl, fr),
                "v_rail": lerp_row(rl, rr), "z_on": max(dl, dr) + width_m - 0.01, "near": (tl, tr), "back": (bl, br),
                "fascia_bottom": (fl, fr)}

    # ---- light ----------------------------------------------------------------------------------
    def glow(self, u, v, d, r, color, strength=0.5, *, z=None, name=None, _prim=None, sy=1.0):
        """Additive soft halo of radius r px (falls to zero at r)."""
        prim = _prim or self._prim("glow", name, d, dict(u=u, v=v, r=r, color=color, strength=strength))
        c = hexc(rgb(color))
        f = radial(u, v, r, r * sy, [(0.0, c, 1.0), (0.18, c, 0.62), (0.45, c, 0.2), (0.75, c, 0.05), (1.0, c, 0.0)])
        sq = [(u - r, v - r * sy), (u + r, v - r * sy), (u + r, v + r * sy), (u - r, v + r * sy)]
        return self.add(sq, d, f, prim=prim, name=prim["name"] + ".halo", z=d if z is None else z, alpha=strength,
                        blend="add", glow=True)

    def lamp(self, u, v, d, *, color=None, core=None, r_m=0.16, r_px=None, halo=5.0, halo_alpha=0.5, spill=True,
             shade=None, post_to=None, post_px=None, name=None, z=None):
        """A small lamp: a bright bulb (r_m, at least 1 px), a tight additive halo (halo x the
        bulb radius), and a small soft spill below it (spill=True, a dict(dx, dy, rx, ry,
        alpha) relative to the bulb in px, or None). shade = color of a small dark cap above
        the bulb (wall / gooseneck lamps). post_to = row of the ground for a lamp post."""
        color = color or PAL["warm"][1]
        core = core or PAL["lamp_core"]
        prim = self._prim("lamp", name, d, dict(u=u, v=v, color=color, core=core, r_m=r_m, halo=halo, spill=spill,
                                                shade=shade, post_to=post_to))
        zz = d if z is None else z
        r = max(0.9, px_at(r_m, d)) if r_px is None else float(r_px)
        if post_to is not None:
            pw = post_px if post_px is not None else max(1.0, px_at(0.12, d))
            self.add([(u - pw / 2, v), (u + pw / 2, v), (u + pw / 2, post_to), (u - pw / 2, post_to)], d,
                     self.haze(INK, d, v), prim=prim, name=prim["name"] + ".post", z=zz + 0.001)
        if spill:
            sp = {"dx": 0.0, "dy": r * 4.0, "rx": r * 7.0, "ry": r * 5.0, "alpha": 0.22}
            if isinstance(spill, dict):
                sp.update(spill)
            cu, cv = u + sp["dx"], v + sp["dy"]
            c = hexc(rgb(color))
            f = radial(cu, cv, sp["rx"], sp["ry"], [(0.0, c, 1.0), (0.35, c, 0.55), (0.7, c, 0.15), (1.0, c, 0.0)])
            self.add(ellipse_pts(cu, cv, sp["rx"], sp["ry"], 28), d, f, prim=prim, name=prim["name"] + ".spill",
                     z=zz + 0.0005, alpha=sp["alpha"], lamp_light=0.0)
        if shade is not None:
            self.add([(u - r * 1.9, v - r * 0.15), (u - r * 1.4, v - r * 1.5), (u, v - r * 2.1), (u + r * 1.4, v - r * 1.5),
                      (u + r * 1.9, v - r * 0.15)], d, shade, prim=prim, name=prim["name"] + ".shade", z=zz)
        c = hexc(rgb(color))
        self.add(ellipse_pts(u, v, r, r, 16), d, radial(u, v, r, r, [(0.0, core), (0.55, core), (1.0, c)]), prim=prim,
                 name=prim["name"] + ".bulb", z=zz - 0.0005, emissive=True)
        if halo and halo_alpha > 0:
            self.glow(u, v, d, r * halo, color, halo_alpha, _prim=prim, z=zz - 0.001)
        return {"prim": prim, "r_px": r}

    # ---- sky ------------------------------------------------------------------------------------
    def sky(self, stops, *, d=6000.0, name="sky", u0=-500.0, u1=W + 500.0, v0=-500.0, v1=H + 500.0):
        """The sky backdrop: a vertical ramp (absolute rows) over the whole frame + margins."""
        prim = self._prim("sky", name, d, dict(stops=stops))
        self.add([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], d, V(list(stops)), prim=prim, name=name, z=d)
        return {"prim": prim}

    def _tongue(self, v, u0, u1, thick, *, seed, slope, head, rag, under, step):
        """Outline of one torn cloud stroke (see cloud)."""
        us = np.arange(u0, u1 + step, step, dtype=np.float64)
        t = np.clip((us - u0) / max(u1 - u0, 1.0), 0.0, 1.0)
        env = np.where(t < head, (t / head) ** 0.55, ((1.0 - t) / (1.0 - head)) ** 0.8)
        n1 = _noise1d(us, seed * 7 + 1, ((150, 1.0), (60, 0.7), (24, 0.45), (11, 0.25)))
        n2 = _noise1d(us, seed * 7 + 2, ((180, 1.0), (70, 0.55), (28, 0.35), (12, 0.2)))
        n3 = _noise1d(us, seed * 7 + 3, ((420, 1.0), (160, 0.4)))
        cv = v + slope * (us - (u0 + u1) / 2.0) + thick * 0.25 * n3
        top = cv - thick * 0.5 * env * np.clip(1.0 + rag * n1, 0.12, 2.4)
        bot = cv + thick * 0.5 * under * env * np.clip(1.0 + rag * 1.2 * n2, 0.05, 2.4)
        return list(zip(us, top)) + list(zip(us[::-1], bot[::-1]))

    def cloud(self, v, u0, u1, thick, color, *, seed=0, d=5990.0, slope=-0.08, head=0.62, rag=0.5, strokes=None,
              under=0.8, soft=0.35, alpha=1.0, name=None, z=None, step=2.0, lobes=None):
        """One painted cloud: flat darker sky color, `thick` px tall, from u0 to u1, centered on
        row v at its middle. Built like the painting's clouds: a stack of thin torn strokes (each
        a long tongue with pointed ends, thickest at fraction `head` of its length) laid over each
        other, so the cloud reads as layered cut paper with fingers trailing off its ends. The
        clouds rise to the right (slope = dv/du, -0.08 default); edges crisp (soft 0.35 px), rag =
        edge noise. strokes default ~thick/7 (1 for thin wisps)."""
        n = int(strokes if strokes is not None else (lobes if lobes is not None else max(1, round(thick / 7.0))))
        prim = self._prim("cloud", name, d, dict(v=v, u0=u0, u1=u1, thick=thick, color=color, seed=seed, slope=slope,
                                                head=head, strokes=n))
        rs = np.random.RandomState(seed + 7919)
        L = float(u1 - u0)
        mid_u = (u0 + u1) / 2.0
        out = []
        for i in range(n):
            f = (i + 0.5) / n                                   # 0 top .. 1 bottom of the cloud
            prof = math.sin(math.pi * (0.15 + 0.7 * f)) if n > 1 else 1.0
            ln = L * (0.5 + 0.5 * prof) * (0.75 + 0.35 * rs.rand()) if n > 1 else L
            a = u0 + (L - ln) * (0.05 + 0.9 * rs.rand()) if n > 1 else u0
            vv = v - thick / 2.0 + thick * f + slope * ((a + ln / 2.0) - mid_u) + (rs.rand() - 0.5) * thick / n * 0.6
            th = (thick / n) * (1.9 + 0.8 * rs.rand()) if n > 1 else thick
            out.append(self._tongue(vv, a, a + ln, th, seed=seed * 31 + i, slope=slope * (0.9 + 0.9 * rs.rand()),
                                    head=float(np.clip(head + (rs.rand() - 0.5) * 0.5, 0.2, 0.85)), rag=rag,
                                    under=under, step=step))
        for i, pts in enumerate(out):          # separate parts: overlapping strokes unite
            self.add(pts, d, color, prim=prim, name=prim["name"] + (".%d" % i if i else ""),
                     z=d if z is None else z, soft=soft, alpha=alpha)
        return {"prim": prim}

    def clouds(self, seed=0, *, rows=None, colors=None, d=5990.0, u0=-300.0, u1=W + 300.0, density=1.0, soft=0.35,
               slope=-0.08):
        """A field of clouds like the painting's: a ragged dark mass across the top of the sky,
        then tongues rising to the right, thinner and sparser toward the horizon, the darkest
        high up. rows = [(v, thick), ...] (default v -20..250); colors = [dark, light]
        (default the super-red cloud colors)."""
        rs = np.random.RandomState(seed)
        dark, lite = colors or PAL["cloud_super"]
        rows = rows or [(-22, 70), (40, 22), (62, 18), (104, 14), (150, 10), (200, 7), (250, 5)]
        out = []
        for i, (v, th) in enumerate(rows):
            tt = i / max(len(rows) - 1, 1)
            span = (u1 - u0)
            nseg = max(1, int(round(span / 420.0 * density * (0.8 + 0.4 * rs.rand()))))
            for k in range(nseg):
                ln = span / nseg * (0.45 + 0.45 * rs.rand()) * (1.6 if i == 0 else 1.0)
                a = u0 + span * (k + rs.rand() * 0.5) / nseg - ln * 0.15
                col = mix(dark, lite, min(1.0, tt * 0.85 + 0.15 * rs.rand()))
                out.append(self.cloud(v + rs.randn() * th * 0.3, a, a + ln, th * (0.75 + 0.5 * rs.rand()), col,
                                      seed=seed * 101 + i * 13 + k, d=d - 0.01 * i, soft=soft, slope=slope,
                                      name="cloud_%d_%d" % (i, k)))
        return out

    # ---- people -------------------------------------------------------------------------------
    def person(self, u, v_feet, d, kind="walker", *, height_px=None, h_m=1.8, flip=False, color=None, z=None, name=None):
        """One of the painting's people (kind: walker | bridge | stairs | counter), feet at
        (u, v_feet), scaled to height_px (default 1800/d: 1.8 m at depth d), flipped to face
        left with flip=True, colored `color` (default the coat ink hazed at that depth)."""
        cut = cut_person(kind)
        hp = person_px(d, h_m) if height_px is None else float(height_px)
        col = color or self.haze(INK, d, v_feet - hp / 2, u)
        prim = self._prim("person", name, d, dict(u=u, v_feet=v_feet, kind=kind, height_px=hp, flip=flip, color=col))
        s = hp / cut["height"]
        hh, ww = cut["alpha"].shape
        top = v_feet - cut["feet"] * s
        left = u - (ww - cut["cx"] if flip else cut["cx"]) * s
        box = [(left, top), (left + ww * s, top), (left + ww * s, top + hh * s), (left, top + hh * s)]
        self.add(box, d, col, prim=prim, name=prim["name"], z=d if z is None else z, kind="person",
                 extra={"person": kind, "feet": [float(u), float(v_feet)], "height_px": hp, "flip": bool(flip),
                        "color": col, "scale": s, "origin": [left, top]})
        return {"prim": prim, "height_px": hp, "top": top}

    # ---- snow -----------------------------------------------------------------------------------
    def snow_cap(self, pts, d, *, thick_px=None, color=None, soft=0.3, z=None, name=None, under=0.4, alpha=1.0):
        """A thin pale snow line sitting on a top edge / ledge / rail given as a polyline (left
        to right, screen px). thick_px default 0.12 m (at least 1 px)."""
        th = max(1.0, px_at(0.12, d)) if thick_px is None else thick_px
        prim = self._prim("snow_cap", name, d, dict(pts=pts, thick_px=th, color=color))
        col = color or PAL["snow_mid"][1]
        self.add(band_along(pts, th, under), d, col, prim=prim, name=prim["name"], z=(d if z is None else z) - 0.001,
                 soft=soft, snow=True, alpha=alpha)
        return {"prim": prim}

    def snow_band(self, poly, d, *, fill=None, soft=0.8, alpha=0.95, z=None, name=None, dv=None):
        """A soft pale band of snow on a deck / roof surface (polygon in screen px)."""
        prim = self._prim("snow_band", name, d, dict(poly=poly))
        f = fill or (PAL["snow_mid"][0], PAL["snow_lit"])
        self.add(poly, d, f, prim=prim, name=prim["name"], z=(d if z is None else z) - 0.001, soft=soft, alpha=alpha,
                 snow=True, dv=dv)
        return {"prim": prim}

    def snowfall(self, n=900, *, seed=0, d_near=3.5, d_far=320.0, size_m=0.03, mix_frac=(0.05, 0.3), area=None,
                 col_near=None, col_far=None, opacity=0.9, lamps=(), name="snowfall"):
        """Falling snow: n soft round flakes. Depths: mix_frac[0] of them near (d_near..2 d_near,
        5-7 px), mix_frac[1] mid (2 d_near..30 m, 1-3 px), the rest far (30 m..d_far, 1 px,
        faint). Each flake is hazed at its depth and drawn at its depth (occluded by nearer
        layers). Size = size_m * 1000 / d px clamped 1..8 (as rooftops/shaders/snow.gdshader);
        sub-pixel flakes fade with their coverage. lamps = [(u, v, d, r_px)] turn nearby flakes
        amber."""
        rs = np.random.RandomState(seed)
        a0, a1, b0, b1 = (-60.0, -60.0, W + 60.0, H + 60.0) if area is None else area
        col_near = col_near or PAL["snow_mid"][1]
        col_far = col_far or PAL["snow_mid"][0]
        prim = self._prim("snowfall", name, d_near, dict(n=n, seed=seed, d_near=d_near, d_far=d_far, size_m=size_m,
                                                         mix=mix_frac, area=[a0, a1, b0, b1], col_near=col_near,
                                                         col_far=col_far, opacity=opacity))
        nn = int(n * mix_frac[0])
        nm = int(n * mix_frac[1])
        ds = np.concatenate([d_near * (1 + rs.rand(nn)), np.exp(rs.uniform(math.log(2 * d_near), math.log(30.0), nm)),
                             np.exp(rs.uniform(math.log(30.0), math.log(d_far), n - nn - nm))])
        us = rs.uniform(a0, b0, n)
        vs = rs.uniform(a1, b1, n)
        for i in range(n):
            dd, u, v = float(ds[i]), float(us[i]), float(vs[i])
            size = size_m * F / dd
            spx = min(max(size, 1.0), 8.0)
            al = min(max(size / spx, 0.22), 1.0) * opacity
            t = float(_smoothstep(4.0, 60.0, dd))
            base = mix(col_near, col_far, t)
            for (lu, lv, ld, lr) in lamps:
                if abs(ld - dd) < ld * 0.5 and (u - lu) ** 2 + (v - lv) ** 2 < lr * lr:
                    w = 1.0 - math.sqrt((u - lu) ** 2 + (v - lv) ** 2) / lr
                    base = mix(base, PAL["snow_amber"][1], 0.85 * w * w)
            c = self.haze(base, dd, v, u)
            r = spx / 2.0
            f = radial(u, v, r, r, [(0.0, c, 1.0), (0.25, c, 1.0), (1.0, c, 0.0)])
            sq = [(u - r, v - r), (u + r, v - r), (u + r, v + r), (u - r, v + r)]
            self.add(sq, dd, f, prim=prim, name="flake", z=dd, alpha=al, kind="flake", snow=True)
        return {"prim": prim}

    def footprints(self, path, *, y=0.0, step_m=0.72, side_m=0.11, foot_m=(0.27, 0.11), color=None, alpha=0.7,
                   z_bias=-0.004, name=None, min_px=0.9):
        """A trail of footprints on the horizontal plane Y=y along a screen-px path (the walker's
        route, oldest first). Prints alternate left/right every step_m/2, foreshortened exactly
        by the camera; color default the snow shadow tone hazed at their depth."""
        pts3 = []
        for u, v in path:
            dd = depth_for_row(v, y)
            pts3.append(np.array(P(u, v, dd)))
        prim = self._prim("footprints", name, pts3[0][2] * -1, dict(path=path, y=y, step_m=step_m))
        seg = [np.linalg.norm(pts3[i + 1] - pts3[i]) for i in range(len(pts3) - 1)]
        total = sum(seg)
        s, k = 0.25, 0
        polys_by_d = []
        while s < total:
            acc, i = s, 0
            while i < len(seg) - 1 and acc > seg[i]:
                acc -= seg[i]
                i += 1
            a, b = pts3[i], pts3[i + 1]
            dirv = (b - a) / max(np.linalg.norm(b - a), 1e-9)
            p = a + dirv * acc
            side = np.array([-dirv[2], 0.0, dirv[0]]) * (side_m if k % 2 == 0 else -side_m)
            c = p + side
            ring = []
            for j in range(10):
                ang = 2 * math.pi * j / 10
                q = c + dirv * (foot_m[0] / 2 * math.cos(ang)) + np.array([-dirv[2], 0, dirv[0]]) * (foot_m[1] / 2 * math.sin(ang))
                ring.append(proj(q[0], q[1], q[2]))
            vv = [r[1] for r in ring]
            vc = sum(vv) / len(vv)
            hpx = max(vv) - min(vv)
            if hpx < min_px:
                ring = [(r[0], vc + (r[1] - vc) * min_px / max(hpx, 1e-6)) for r in ring]
            polys_by_d.append((-c[2], ring, vc))
            s += step_m / 2.0
            k += 1
        for dd, ring, vc in polys_by_d:
            col = color or self.haze(PAL["snow_shadow"], dd, vc)
            self.add(ring, dd, col, prim=prim, name="print", z=dd + z_bias, alpha=alpha, soft=0.15, snow=True)
        return {"prim": prim, "n": len(polys_by_d)}

    # ---- atmosphere -----------------------------------------------------------------------------
    def veil(self, v0, v1, d, *, color=None, a0=0.0, a1=0.5, u0=-500.0, u1=W + 500.0, z=None, name=None, stops=None):
        """A haze veil: a translucent flat of fog color at depth d, alpha a0 at row v0 to a1 at
        row v1 (haze rising from below: a1 > a0). It lightens everything behind it, so put one
        between depth layers to separate them. stops = [(v, color, alpha), ...] overrides."""
        prim = self._prim("veil", name, d, dict(v0=v0, v1=v1, a0=a0, a1=a1, color=color))
        if stops is None:
            c = color or hexc(l2s(self.fog.color_lin(np.array(P(U0, (v0 + v1) / 2, d)[1]))))
            stops = [(v0, c, a0), (v1, c, a1)]
        vt = min(s[0] for s in stops)
        vb = max(s[0] for s in stops)
        top = min(vt, v0) if a0 > 0 else vt
        bot = H + 500.0 if stops[-1][2] > 0 else vb
        self.add([(u0, top), (u1, top), (u1, bot), (u0, bot)], d, V(list(stops)), prim=prim, name=prim["name"],
                 z=d if z is None else z)
        return {"prim": prim}

    # ---- render -------------------------------------------------------------------------------
    def render(self, path=None, *, window=None, ss=None, blur=None, background=None, linear_out=False):
        """Paint all parts far to near. window = (u0, v0, u1, v1) frame px (default the frame).
        Returns a PIL image (and saves it to path)."""
        ss = int(ss or self.ss)
        wu0, wv0, wu1, wv1 = window or (0, 0, W, H)
        pad = 3
        ou, ov = wu0 - pad, wv0 - pad
        cw, ch = (wu1 - wu0 + 2 * pad) * ss, (wv1 - wv0 + 2 * pad) * ss
        bg = rgb(background or self.background)
        canvas = np.empty((ch, cw, 3), np.float32)
        canvas[:] = bg
        order = sorted(self.parts, key=lambda p: (-p["z"], p["seq"]))
        for part in order:
            if part["kind"] == "person":
                self._draw_person(canvas, part, ou, ov, ss)
            else:
                self._draw_poly(canvas, part, ou, ov, ss)
        img = canvas.reshape(ch // ss, ss, cw // ss, ss, 3).mean((1, 3))
        img = post_soften(img.astype(np.float64), self.blur_px if blur is None else blur)
        img = img[pad:-pad, pad:-pad]
        out = Image.fromarray(np.clip(np.round(img * 255.0), 0, 255).astype(np.uint8), "RGB")
        if path:
            os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
            out.save(path)
        return out

    def _draw_poly(self, canvas, part, ou, ov, ss):
        fill = part["fill"]
        polys = part["polys"]
        if fill["type"] in ("vrel", "urel") and len(polys) > 1:
            for p in polys:
                q = dict(part)
                q["polys"] = [p]
                self._draw_poly(canvas, q, ou, ov, ss)
            return
        ch, cw = canvas.shape[:2]
        soft = part["soft"] * ss
        R = int(math.ceil(3 * soft)) + 1 if soft > 0 else 1
        su0, sv0, su1, sv1 = _bbox(polys)
        bx0 = max(int(math.floor((su0 - ou) * ss)) - R, 0)
        by0 = max(int(math.floor((sv0 - ov) * ss)) - R, 0)
        bx1 = min(int(math.ceil((su1 - ou) * ss)) + R + 1, cw)
        by1 = min(int(math.ceil((sv1 - ov) * ss)) + R + 1, ch)
        if bx1 <= bx0 or by1 <= by0:
            return
        bw, bh = bx1 - bx0, by1 - by0
        cov = np.zeros((bh, bw), bool)
        for p in polys:
            pss = [((u - ou) * ss, (v - ov) * ss) for u, v in p]
            cov |= _raster(pss, bx0, by0, bw, bh)
        if not cov.any() and soft <= 0:
            return
        A = cov.astype(np.float32)
        if soft > 0:
            A = gauss(A, soft).astype(np.float32)
        us = ou + (bx0 + np.arange(bw) + 0.5) / ss
        vs = ov + (by0 + np.arange(bh) + 0.5) / ss
        if fill["type"] in ("vrel", "urel"):
            a, b, c, e = _bbox(polys)
            f2 = {"type": "v" if fill["type"] == "vrel" else "u",
                  "stops": [[(b + s[0] * (e - b)) if fill["type"] == "vrel" else (a + s[0] * (c - a)), s[1], s[2]] for s in fill["stops"]]}
            for key in ("vmul", "umul"):
                if key in fill:
                    f2[key] = fill[key]
            fill = f2
        col, al = self._eval_fill(fill, us, vs, part)
        A = A * np.asarray(al, np.float32) * part["alpha"]
        dst = canvas[by0:by1, bx0:bx1]
        A3 = A[..., None]
        col = np.asarray(col, np.float32)
        if part["blend"] == "add":
            lin = s2l(dst) + s2l(np.broadcast_to(col, dst.shape)) * A3
            dst[:] = l2s(np.minimum(lin, 1.0))
        else:
            dst[:] = dst * (1.0 - A3) + col * A3

    def _eval_fill(self, fill, us, vs, part):
        t = fill["type"]
        if t == "solid":
            col = rgb(fill["color"])[None, None, :]
            al = np.float32(fill.get("alpha", 1.0))
        elif t == "v":
            c, a = _interp_stops(fill["stops"], vs)
            col, al = c[:, None, :], a[:, None]
        elif t == "u":
            c, a = _interp_stops(fill["stops"], us)
            col, al = c[None, :, :], a[None, :]
        elif t == "radial":
            Ug, Vg = np.meshgrid(us, vs)
            (cu, cv), (rx, ry) = fill["center"], fill["radius"]
            r = np.sqrt(((Ug - cu) / max(rx, 1e-6)) ** 2 + ((Vg - cv) / max(ry, 1e-6)) ** 2)
            col, al = _interp_stops(fill["stops"], r)
        elif t == "linear":
            Ug, Vg = np.meshgrid(us, vs)
            (a0, b0), (a1, b1) = fill["p0"], fill["p1"]
            du, dv = a1 - a0, b1 - b0
            tt = ((Ug - a0) * du + (Vg - b0) * dv) / max(du * du + dv * dv, 1e-9)
            col, al = _interp_stops(fill["stops"], tt)
        else:
            raise ValueError("unknown fill type %s" % t)
        if "vmul" in fill:
            m = np.interp(vs, [s[0] for s in fill["vmul"]], [s[1] for s in fill["vmul"]])
            col = col * m[:, None, None]
        if "umul" in fill:
            m = np.interp(us, [s[0] for s in fill["umul"]], [s[1] for s in fill["umul"]])
            col = col * m[None, :, None]
        if part["fog"] > 0:
            Ug, Vg = np.meshgrid(us, vs)
            x, y, z = P(Ug, Vg, part["d"])
            col = self.fog.fogged(np.broadcast_to(col, Ug.shape + (3,)), x, y, z, part["fog"])
        return col, al

    def _draw_person(self, canvas, part, ou, ov, ss):
        cut = cut_person(part["person"])
        s = part["scale"] * ss
        a = cut["alpha"]
        if part["flip"]:
            a = a[:, ::-1]
        hh, ww = a.shape
        left, top = part["origin"]
        x0 = (left - ou) * ss
        y0 = (top - ov) * ss
        ix0, iy0 = int(math.floor(x0)), int(math.floor(y0))
        tw = int(math.ceil(x0 + ww * s)) - ix0 + 1
        th = int(math.ceil(y0 + hh * s)) - iy0 + 1
        if tw < 1 or th < 1:
            return
        # resample: target pixel center (ix0 + j + .5) <- source coord ((ix0 + j + .5) - x0) / s
        jx = (ix0 + np.arange(tw) + 0.5 - x0) / s - 0.5
        jy = (iy0 + np.arange(th) + 0.5 - y0) / s - 0.5
        big = np.asarray(Image.fromarray(a, "F").resize((max(1, int(round(ww * s))), max(1, int(round(hh * s)))),
                                                         Image.BICUBIC if s > 1 else Image.LANCZOS), np.float32)
        bh_, bw_ = big.shape
        gx = np.clip(np.round((jx + 0.5) * bw_ / ww - 0.5).astype(int), -1, bw_)
        gy = np.clip(np.round((jy + 0.5) * bh_ / hh - 0.5).astype(int), -1, bh_)
        A = np.zeros((th, tw), np.float32)
        okx = (gx >= 0) & (gx < bw_)
        oky = (gy >= 0) & (gy < bh_)
        A[np.ix_(oky, okx)] = big[np.ix_(gy[oky], gx[okx])]
        A = np.clip(A, 0, 1) * part["alpha"]
        ch, cw = canvas.shape[:2]
        cx0, cy0 = max(ix0, 0), max(iy0, 0)
        cx1, cy1 = min(ix0 + tw, cw), min(iy0 + th, ch)
        if cx1 <= cx0 or cy1 <= cy0:
            return
        A = A[cy0 - iy0:cy1 - iy0, cx0 - ix0:cx1 - ix0][..., None]
        dst = canvas[cy0:cy1, cx0:cx1]
        dst[:] = dst * (1 - A) + rgb(part["color"]).astype(np.float32) * A

    # ---- export ---------------------------------------------------------------------------------
    def export_json(self, path):
        """Write every primitive and its parts (see EXPORT FORMAT in the module docstring)."""
        prims = []
        for pr in self.prims:
            q = {k: pr[k] for k in ("id", "type", "name", "d", "args")}
            parts = []
            for p in pr["parts"]:
                r = {k: v for k, v in p.items() if k not in ("seq",)}
                r["polys"] = [[[round(u, 3), round(v, 3)] for u, v in poly] for poly in p["polys"]]
                parts.append(_jsonable(r))
            q["parts"] = parts
            prims.append(q)
        doc = {"format": "darkdeco.layerkit/1", "scene": self.scene, "frame": [W, H],
               "camera": {"pos": [0.0, CAM_Y, 0.0], "look": "-Z", "f": F, "u0": U0, "v0": V0},
               "fog": self.fog.p, "post": {"blur_px": self.blur_px}, "background": self.background,
               "primitives": prims}
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, indent=1)
        return path


def _jsonable(x):
    if isinstance(x, dict):
        return {str(k): _jsonable(v) for k, v in x.items()}
    if isinstance(x, (list, tuple)):
        return [_jsonable(v) for v in x]
    if isinstance(x, (np.floating,)):
        return float(x)
    if isinstance(x, (np.integer,)):
        return int(x)
    if isinstance(x, np.ndarray):
        return _jsonable(x.tolist())
    if callable(x):
        return None
    return x


# ---------------------------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------------------------
def _fogtable(scene):
    kit = Kit(scene)
    print("scene %s fog %s" % (scene, kit.fog.p))
    print("tone(d, v) = haze(ARCH %s) at u 530      (y = world height of that pixel)" % ARCH)
    rows = [0, 200, 350, 440, 520, 650, 800, 940]
    print("   d    " + "".join("   v=%-4d       " % v for v in rows))
    for d in (8, 15, 25, 35, 60, 100, 150, 250, 400, 600, 900, 1400, 2200, 3500):
        cells = []
        for v in rows:
            y = P(U0, v, d)[1]
            cells.append("%s %4.2f %5.0f" % (kit.tone(d, v), kit.fog_amount(d, v), y))
        print("%6.0f  %s" % (d, "  ".join(cells)))


def _people_sheet(out):
    tiles = []
    for k in PEOPLE:
        c = cut_person(k)
        a = (c["alpha"] * 255).astype(np.uint8)
        im = Image.fromarray(255 - a, "L").resize((a.shape[1] * 6, a.shape[0] * 6), Image.NEAREST)
        tiles.append(im)
        print(k, "native height %.1f px, ink %s, crop %s" % (c["height"], c["ink"], c["src"]))
    w = sum(t.width for t in tiles) + 10 * len(tiles)
    h = max(t.height for t in tiles)
    sheet = Image.new("L", (w, h), 255)
    x = 0
    for t in tiles:
        sheet.paste(t, (x, 0))
        x += t.width + 10
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    args = sys.argv[1:]
    cmd = args[0] if args else "help"
    if cmd == "fogtable":
        sc = args[args.index("--scene") + 1] if "--scene" in args else "rooftops"
        _fogtable(sc)
    elif cmd == "people":
        _people_sheet(args[1] if len(args) > 1 else "people.png")
    elif cmd == "proof":
        from layerkit_proof import main as _proof_main  # noqa: E402  (optional helper next to this file)
        _proof_main()
    else:
        print(__doc__)
