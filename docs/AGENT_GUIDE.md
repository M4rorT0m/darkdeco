# Dark Deco — Author Guide

Read `docs/WORLD_PLAN.md` first (camera math, anchors, who owns what).

> **Never start Godot yourself.** The user is often playing fullscreen on this machine, and any
> visible Godot window takes focus and kicks them out. Run the game only through
> `python tools/shot.py ...` and `python tools/holes.py ...`. They render on a hidden Windows
> desktop (tools/hidden_run.py), so nothing appears on screen. Do not call the Godot exe
> directly (no `--headless`, `--quit-after`, `--editor` or check runs), and never pass `--visible`.

## Quality bar
A screenshot of the game laid next to `reference/concept.jpg` must be indistinguishable.
That means: identical silhouettes/positions (±1–2 px on major edges), identical flat colors
per face (sample them!), the same soft vertical haze gradients, the same thin highlight
lines on edges, the same lit-window glow/mullions, the same tiny details (railing posts,
door frames, lamp shades). The art is a clean flat-shaded digital painting: smooth fills, no
grain, soft gradients, gentle atmospheric perspective (teal-slate haze, red sky, warm windows).

## Region script shape
```gdscript
extends RefCounted
func build(b) -> void:          # b = DecoBuilder (scripts/builder.gd)
    var wall := {"front": "#1b252b", "left": "#222d33", "top": "#2a353b"}
    b.prism_px([Vector2(700,0), Vector2(760,0), Vector2(760,420), Vector2(700,420)], 60.0, 90.0, wall)
    b.window_px(760, 10, 790, 190, 59.9, {"cols": 2, "rows": 4, "color": "#e39a55"})
```
Helpers may be local functions in your file. Never edit framework files (scripts/*.gd other
than your own, shaders/deco_*, shaders/fog*, postfx). Need something? Work around it
locally and mention it in your report.

## DecoBuilder API (see header comments in scripts/builder.gd for full details)
Camera math (static): `P(u,v,d)`, `Wd(x,y,d)`, `proj(p)->Vector2 px`, `depth(p)`,
`on_y(u,v,y)` (pixel ray ∩ plane Y=y), `on_x(u,v,x)`, `depth_for_row(v,y)`,
`m_at(px,d)`, `px_at(m,d)`, `pts_px(pts,d)`, `xy_px(pts,d)`.
Fog math (static): `fog_amount(p, w)`, `fogged(color, p)`, **`unfog(target_color, p)`** → the
base color to author so the surface renders as `target_color` at point p after fog.

Surfaces (flat painted, `shade` spec below):
* `poly(pts3, shade, n?)`, `quad(a,b,c,d, shade, n?)`, `tri(...)`, `poly_px(pts_px, d, shade)`,
  `rect_d(x0,x1,y0,y1,d, shade)`
* `prism_z(xy_pts, d0, d1, shade)` extrude a front profile along depth
* `prism_y(xd_pts, y0, y1, shade)` extrude a plan polygon (x, depth) vertically
* `prism_x(dy_pts, x0, x1, shade)` extrude a side profile (depth, y) along x
* `box_d(x0,x1,y0,y1,d0,d1, shade)`, `box(a,b, shade)`
* `box_px(u0,v0,u1,v1,d0,d1, shade)` / `prism_px(pts_px,d0,d1, shade)` — front face lands exactly on those pixels
* `loft(capA, capB, shade)` / `loft_px(front_px,d0, back_px,d1, shade)` — forced perspective
* `beam(a,b,w,h, shade)`, `post(base,h,w, shade)`, `railing(path3, shade, opts)`,
  `stairs(base, run_dir, width_vec, n, rise, run, shade)`, `pyramid(base_pts, apex, shade)`,
  `spire(x, d, y_base, half_w, y_tip, shade)`
* `b.target = b.custom_buffer(material)` routes surface primitives into a custom material
  (e.g. your own shader that `#include "res://shaders/fog.gdshaderinc"`); `b.target = b.surf` back.

Shade spec: `"#rrggbb"` or `{"all","front","back","left","right","top","bottom", "vmul":[y0,y1,m0,m1],
"vgrad":[y0,y1,c0,c1,amt], "umul":[u0,u1,m0,m1], "dmul":[d0,d1,m0,m1], "fog":w, "light":k}` or
`Callable(p, n) -> Color`. "front" faces the camera (+Z), "right" = normal +X (faces screen-right),
"left" = normal −X. Colors are sRGB as seen in the concept **before fog**. Default fog weight
`b.fog = 1.0` (set `"fog": 0.0` to make a color final), lamp receptivity `b.light = 0.35`.

Light & glow:
* `window(bl,br,tr,tl, style)`, `window_px(u0,v0,u1,v1,d, style)`, `window_on_x(x,d0,d1,y0,y1, style)`
  style: `color, cols, rows, bar (mullion half width in uv), intensity, bottom_boost, top_dim, frame, mullion, fog`
* `glow(pos, radius_m, color, intensity, falloff, fog_att, sx, sy)`, `glow_px(u,v,d,radius_px, ...)` additive halos
* `glow_poly(pts3, colors[], intensity, fog_att)` additive shapes (light cones), per-vertex alpha = strength
* `overlay_poly(pts3, colors[], intensity, fog_w)` alpha-blended painted gradients
* `omni(pos, color, energy, range, atten)`, `spot(pos, aim, color, energy, range, angle_deg, atten, angle_atten)`
  real lights; they paint surfaces in proportion to each surface's lamp receptivity.

Gameplay plumbing: `solid_box(center,size,basis)`, `solid_between(a,b)`, `solid_ramp(p0,p1,width)`,
`path(name, pts3, props)`, `anchor(name, value)` (shared registry: `world.registry`).

Depth tip: anything you place in front of another author's surface hides it — stay inside your area.

## Tools (run from C:\code\darkdeco; use a private output dir)
```
python tools/shot.py OUTDIR/shot.png                  # full scene, concept pose (t=0), ~3-10 s
python tools/shot.py OUTDIR/shot.png --only left_bridge,left_building --no-actors   # isolate
python tools/shot.py OUTDIR/shot.png --time 12        # later moment (animation check)
python tools/compare.py OUTDIR/shot.png --out OUTDIR/cmp --region 260,470,800,660 --zoom 2.5
python tools/sample.py "1088,565" "900,550" --shot OUTDIR/shot.png    # colors concept vs render
python tools/sample.py --rect 330,640,450,720
python tools/gridcrop.py reference/concept.jpg OUTDIR/crop.png x0 y0 x1 y1 SCALE [GRID]
```
`compare.py` writes `region_sbs.png` (concept above, render below, same px grid),
`region_edges.png` (render with concept edges in cyan = alignment check), `sbs.png`, `diff.png`,
and prints MAE plus the worst cells with mean colors (too bright / too dark / hue).
Read the PNGs with your image-reading tool. Godot prints script errors in shot.py output
(`SCRIPT ERROR`, `Parse Error`): fix them first. A region that fails to parse is skipped.

## Working loop
1. Zoom into your area of the concept (gridcrop at 2–4x) and write down exact pixel coordinates
   of every edge, and sample colors (sample.py). Identify which faces are frontal / receding.
2. Choose depths consistent with WORLD_PLAN anchors, then author geometry in pixel space.
3. Render, compare (region_sbs + region_edges), fix positions first, then colors, then details.
4. Iterate until your area is as close as you can get. Other authors work in parallel, so
   neighbouring areas may be empty or changing; judge only your own pixels.
5. Keep code tidy (functions per element, comments with the concept px you matched).
