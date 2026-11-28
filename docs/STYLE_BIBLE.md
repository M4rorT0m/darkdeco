# Dark Deco: Style Bible

How to paint a new Dark Deco scene so it looks like the game. Every number here was measured on
the painting (`reference/concept.jpg`, 1672x941), on the kit's repaint of it
(`concepts/kit/kit_proof.py`, mean error 4/255), or on the two rejected rooftops frames. Paint with
`tools/layerkit.py` (the "kit"). The kit is frozen: do not edit it.

The look in one sentence: **a stage of flat, nearly black slabs framing a hazy teal canyon of
art-deco towers, built as 5 to 7 flat layers that each get lighter and bluer with distance, with
bridges crossing as thin bands, small painted warm lights, tiny people, and red only in the sky.**

---------------------------------------------------------------------------------------------------

## 0. The twelve rules

1. **Flats at discrete depths.** Build the image like stage flats or a multiplane camera: flat
   silhouettes at 5 to 7 depths. Nothing is modeled, and nothing points into the picture.
2. **A dark proscenium.** Near slabs at both frame edges are cropped by the frame and nearly black
   (#0e151b-#10171d). They cover 25-40% of the frame and carry only a few tall lit windows.
3. **Layer steps.** Each layer is 5-10/255 lighter than the one in front, has lower contrast, and
   sits closer to the haze teal #3c5764.
4. **Haze rises from below.** Far surfaces get lighter toward their bottom, so the canyon floor is
   the lightest architecture in the frame.
5. **Verticals stay vertical.** Use pilasters, fins, slit windows and setback crowns. Bridges cross
   the frame as thin bands 25-60 m away. At most one walkway may recede, gently.
6. **No top faces** except thin walkable deck bands (at most 15 px tall at d >= 35 m).
7. **Light is painted.** Use window strips, tight halos, small spills and ONE warm focal point.
   Warm light covers about 3% of the frame.
8. **Red belongs to the sky.** Architecture and haze stay slate and teal. The only maroon is on far
   tips against the sky.
9. **A clean flat digital painting.** Polygons with 1-1.5 px anti-aliased edges, soft vertical
   gradients and a 0.45 px final blur. No texture, no noise, no outlines.
10. **People** are the painting's figures (coat, fedora), 1800/d px tall, standing on walkways and
    seen as silhouettes against light.
11. **Snow is graphic:** thin pale lines on edges, a soft band on decks, small soft flakes and
    dashed footprints.
12. **Everything is a kit primitive,** because the Godot build is made from the export. The gate
    `style_check --scene rooftops` must pass, and you then judge the form yourself at full size and
    at 418 px wide (section 14).

---------------------------------------------------------------------------------------------------

## 1. Sources

| what | path |
|---|---|
| the painting | `reference/concept.jpg` |
| the city in Godot (matches the painting) | `screenshots/progress_02_render.png` |
| an early city WIP that already reads as layers | `screenshots/progress_01_compare.png` (bottom half) |
| the kit, its API and its palette `PAL` | `tools/layerkit.py` (module docstring) |
| the kit's proof (the best example of the style) | `concepts/kit/kit_proof.py`, `concepts/kit/kit_proof_vs_concept.png` |
| REJECTED rooftops v1 ("red boxes") | `screenshots/rooftops_wip_01.png` (also scratchpad `rooftops_v1_rejected/b02.png`) |
| REJECTED rooftops v2 ("a 3D game level") | `screenshots/rooftops_v2_wip_03.png` (also scratchpad `rooftops_v2_3d_rejected/r05_3d_level.png`) |
| kit smoke test (not a concept; see the lesson in section 12) | `screenshots/rooftops_v3_kit_test.png` |
| the gate | `python tools/style_check.py IMAGE --scene rooftops` |
| fog per depth | `python tools/layerkit.py fogtable --scene rooftops` |

Never run Godot, `tools/shot.py` or `tools/holes.py` while the user is playing. All of this work is
pure Python.

---------------------------------------------------------------------------------------------------

## 2. Camera, scale, parallax

The game camera is fixed. It never rotates, and every scene uses it exactly.

```
camera (0, 5.2, 0) looking -Z, focal 1000 px, principal point (530, 440), frame 1672 x 941
P(u, v, d) = ((u-530)*d/1000, 5.2-(v-440)*d/1000, -d)      # world point at pixel (u, v), depth d
row_of(y, d) = 440 - 1000*(y-5.2)/d                        # screen row of height y at depth d
1 px at depth d = d/1000 m        person height = 1800/d px        horizon = row 440
```

The main deck sits at y = 0, 5.2 m under the eye. These are the sizes on screen (px) for a deck at
y = 0:

| d (m) | near edge v | top band, 3 m deep | top band, 4 m | fascia 1.2 m | rail 1.1 m | post spacing 2.15 m | person |
|---|---|---|---|---|---|---|---|
| 25 | 648 | 22 | 29 | 48 | 44 | 86 | 72 |
| 30 | 613 | 16 | 20 | 40 | 37 | 72 | 60 |
| **35** | **589** | **12** | 15 | 34 | 31 | 61 | **51** |
| 40 | 570 | 9 | 12 | 30 | 28 | 54 | 45 |
| 45 | 556 | 7 | 9 | 27 | 24 | 48 | 40 |
| 60 | 527 | 4 | 5 | 20 | 18 | 36 | 30 |
| 80 | 505 | 2 | 3 | 15 | 14 | 27 | 23 |

**Top faces vanish with distance.** For a roof 20 m deep, the top band is
`row_of(y, d) - row_of(y, d + 20)`. At y = -20 it is 42 px at d 100, 12 px at d 200, 5 px at
d 300 and 2 px at d 500. At y = -60 it is 109 px at d 100, 14 px at d 300 and 5 px at d 500. So
any roof below the eye must be 300 m or more away, or hidden behind something.

**Parallax margins.** The game drifts the camera up to ±2.2 m sideways, ±0.5 m vertically and up
to 1.5 m forward. Against the sky, a layer at depth d slides by `2200/d` px sideways and `500/d` px
vertically:

| d | 16 | 25 | 36 | 60 | 100 | 250 | 600 |
|---|---|---|---|---|---|---|---|
| sideways shift (px) | 138 | 88 | 61 | 37 | 22 | 9 | 4 |

* Draw every layer at least 150 px past the frame edges. The kit's sky, veils and `base=` already
  run 300-500 px past them.
* Anything that passes behind a nearer layer must continue behind its edge by at least
  `2200*(1/d_front - 1/d_back)` px. For example, a skywalk at d 36 behind a slab at d 16 needs
  76 px or more. Run bridges from u -200 to W + 200.
* The far city needs a continuous backstop (section 9). A gap between two flats shows the sky or
  the background color.

---------------------------------------------------------------------------------------------------

## 3. Composition: the frame is a stage

These are measurements of the painting. The city render matches them within 1%.

* **The dark proscenium:**
  * The left slab spans u 0-271 and the right slabs span u 1400-1672: 32% of the frame, full
    height.
  * Near-black (luma < 0.09) covers 23% of the frame overall, 39% of the left quarter, 42% of the
    right quarter and only 6% of the middle half.
* **The light opening:** the hazy canyon between them (u 270-660), with the sky as a notch at the
  top of it.
* **The main walkway** is one band across the right half, at 55-75% of the frame height. The warm
  focal point (the shop) sits about a third of the way in from the right edge.
* **Thumbnail value map** (8 x 5 cells, mean luma x100). Your frame should have the same structure:
  dark outer columns, a light center, and no light cells at the edges or in the bottom row.

```
painting                          rejected v2 (3D level)
12  22  23  18  16  18  14   9     8  13  13  13  13  14  12  11
10  21  21  15  15  18  15   9    10  16  19  18  22  16  13  10
13  20  21  17  18  21  21   9     9  16  22  27  24  19  20  14
11  21  21  13  14  24  22   9    10  18  20  21  38  36  40  26   <- the lit deck from the camera
10  21  23  14  12  11  14   9    21  16  21  12  19  35  49  35
```

* **Values** (style_check bands): 0-0.08: 6%, 0.08-0.15: 45%, 0.15-0.25: 32%, 0.25-0.40: 16%,
  0.40-0.60: 1.5%, above 0.6: 0.3%. Median luma 0.148, p95 0.32, p99.5 0.57, std 0.088. It is a
  low-key image, and almost nothing is bright.
* **Color families:** slate/teal 89%, warm amber 3.4%, red 3.1% (the sky), neutral 4%.
* **Warm light** covers 3.1% of the frame: windows and lamps 1.7%, the shop window 0.5%, and the
  floor wash in front of the shop 0.9%.
* **Density:** across the middle half, every row crosses about 67 shape edges (luma steps above
  6/255), and only 17% of 48 px tiles are empty and flat. The painting is packed with overlapping
  flats. A sparse frame reads as a game mock-up even when its colors pass the gate (section 14).
* **People:** 4 in the whole frame.

---------------------------------------------------------------------------------------------------

## 4. Depth layers, near to far

Colors are on-screen sRGB at the top and the bottom of each gradient, sampled from the painting (or
from the proof, which matches it). Luma is sRGB luma 0..1.

| # | layer | d (m) | in the painting | top → bottom | luma |
|---|---|---|---|---|---|
| 0 | **near frame slabs** | 14-25 | left building u 0-270, right piers u 1400-1672 | fronts flat: #0e151b, #0f161c, #10171d (change of 2/255 or less over 941 px); faces turned to the canyon: #16232b → #18252d; near right pier #1f2c32 → #212e34; teal fin #152932; sloped roof band #213036 | 0.08 (fronts), 0.13-0.17 (sides) |
| 1 | **mid buildings, walkways, bridges** | 30-65 | right building mass (d 45), left bridge (d 57.8), walkway (d 17-61) | light pilasters #334247 → #37464b (or a flat #354346); slots #10171d-#131c21; bridge fascia #0e171b → #1b262c; bridge underside #1c262e → #18232a; deck band #5a6465 → #525250; rail #132129 | 0.08-0.26 |
| 2 | **near canyon** | 70-130 | viaduct (d 96-120), dark towers | towers: #18262e → #1c2d36 (d 80), #21333f → #273b46 (d 96), #2a3d4b → #304654 (d 120); viaduct fascia #182931, underside #1c2d37 → #20313b | 0.13-0.21 |
| 3 | **canyon towers** | 150-330 | towers between the bridges | #233742 → #324957 (d 150), #2c424f → #3b5260 (d 160), #2a3f4d → #374f5d (d 260) | 0.20-0.30 |
| 4 | **far towers** | 400-650 | big tower d 420, towers A/C/D d 560-650 | big tower #1c2c36 → #2e424d; A: tip #4a2e34 → #293542 (v 64) → #334652; C #293843 → #384e5b | 0.17-0.28 |
| 5 | **farthest towers** | 900-2400 | tower B d 900, far spires, "pink gap" towers | B #353c4a → #283a47 → #354d59, tip #56353a; far #393b45 → #3a4c57 → #344652; gap towers #5d5961 → #485867; spire tip #4d3035 | 0.23-0.33 |
| 6 | **haze floor** | 1400 | the canyon backdrop | #3c5461 (v 320) → #445e6c (v 420); below the bridge #405a68 (v 540) → #38525f (v 734) → #3e5865 (v 941) | 0.30-0.35 |
| 7 | **sky** | 6000 | the notch | section 9 | 0.24-0.35 |

**Measured layer steps.** One row across the canyon (v 700) steps through 0.11 (near slab), 0.15,
0.18, 0.21, 0.24, 0.26 and 0.30 (farthest haze). That is 6-7 distinct flats with a step of
0.02-0.04 luma (5-10/255) each. Against the sky (row v 150), the towers sit at 0.17-0.26 and the
sky at 0.32-0.35, so every tower reads as a backlit silhouette.

**Gradient strength grows with depth:**
* Near slabs are practically flat (2/255 or less).
* Mid faces change by 2-6/255. Some get lighter going up and some going down; keep it subtle.
* Canyon and far towers change by 10-25/255 and get **lighter toward their bottom**. Their top
  5-20 px carry the **maroon-violet tip** (#4a2e34-#56353a, or #4d3035) when they stand against
  the sky.

**Haze between layers.** Use `kit.veil(v0, v1, d, color="#3c5764" or "#435f6d", a0=0, a1=0.1-0.35)`
between layers, transparent at the top and denser at the bottom (the proof uses `a1=0.12`). Never
start a veil above the farthest skyline: a veil over the red sky produces off-palette mauve.

**The fog model versus the painting.** `kit.tone(d, v)` (or `fill=None`) gives the architecture
color under the scene's fog. This is the rooftops fog at row 300 (`layerkit.py fogtable --scene
rooftops`):

| d | 15 | 25 | 35 | 60 | 100 | 200 | 400 | 800 | 1600 | 3000 |
|---|---|---|---|---|---|---|---|---|---|---|
| tone | #0f171d | #111920 | #121b22 | #151f26 | #18252c | #1f2f37 | #273a45 | #2f4652 | #364f5c | #395462 |
| fog | 0.01 | 0.03 | 0.04 | 0.08 | 0.14 | 0.26 | 0.46 | 0.71 | 0.92 | 0.98 (at row 440) |

* tone() is a good start for layers 0-2.
* The painting's canyon (layers 3-6) is **lighter low down** than tone() predicts. The proof
  therefore uses explicit ramps, and you should too.
* **Rooftops caveat:** in `rooftops/look_params.gd`, FOG `color_low` #2a4250 is darker than
  `color_high` #3a5563. tone() therefore gets slightly darker deep below at d of 600 m and more
  (#2a424f at the bottom). Paint the rising haze yourself with explicit ramps that end lighter
  (#3e5865) and with veils.

---------------------------------------------------------------------------------------------------

## 5. Shape vocabulary (px at their depth)

The painting is a few big simple shapes. A facade is 1-3 flat shapes, plus a lighter side strip,
plus a few slits. It is never 50 modeled parts.

**Near slabs (d 14-25)**
* A front face, flat and nearly black.
* One lighter strip where the slab turns toward the canyon: 34-51 px wide on the left
  (#16232b-#18252d), and an 88 px pier on the right (#1f2c32-#212e34).
* Optionally a 5-8 px teal fin (#152932) and one sloped facet band (#213036, about 45°), which is
  the only diagonal allowed on a near slab.
* 0-3 window pairs (section 6). The painting's right slabs have none.

**Mid facades (d 30-65)**
* Pilasters 23-38 px wide (1.2-2 m at d 50), light #334247-#37464b, with dark slots 8-35 px
  between them (#10171d-#131c21). The pilaster faces are nearly flat in value.
* Fins near the focal light: alternating 16-19 px light and 8-13 px dark, about 28 px per period.
* One big cantilever or slab mass is allowed (the painting's runs u 655-1000, v 105-315, in
  #243137-#27363b), sloping gently toward the vanishing point.

**Towers (far)**
* Shafts 9-60 px wide (tower A is 35 px at d 560, about 20 m).
* Facets and pilasters 2-18 px wide. Use `facet=(u_split, 0.92-0.985)` for a slightly darker side.
* Lighter pilasters: `fins=[(ua, ub, 1.15-1.25)]`.

**Setback crowns** (`crown=[(inset, height), ...]` or `(inset_l, inset_r, height)`)
* Inset 8-20% of the current width per side. Each tier is 40-50% of the shaft width tall, or 10-18
  px. Use 1-3 tiers. Asymmetric insets are fine.
* Proof values:
  * tower A, d 560, shaft 35 px: tiers (7.3, 6.7, 17.1), (4.6, 5.4, 14.5), (2.7, 0.6, 14.3); mast
    spire 12.7 x 1.1 px.
  * small tower, d 1500, 19 px: tier (6.5, 4.4, 11.5); needle 13.5 x 1.5.
  * dark stepped tower, d 300, 48 px: (14, 10.5, 10.5), (0, 8.9, 18.1), (17, 2.8, 12.4); mast
    12.5 x 1.6.
* A chamfered shoulder (the big tower's) is a `(inset, h, "slant")` tier.

**Spires** (`spire=(height, base_width, kind)`)
* `"mast"`: 1-2 px wide.
* `"needle"`: a base 15-30% of the top tier, for example 18 x 6 or 17.5 x 7 at d 120.
* `"stepped"`: three ribbed tiers and then a needle.
* A spire is 35-130% of the shaft width tall. Needles and masts are where the maroon tip shows.

**Bridges and decks** (the left bridge at d 57.8, measured)

```
v 509  top rail       1.25 px dark line (#132129); 1 px at d 96, 2 px at d 25-35
v 516  mid rail       1 px, at 0.67 of the rail height
       posts          1.6 px wide (2 px at d 30), every 2.15 m (37 px at d 57.8)
v 522  curb           1-2 px dark line at the deck's back edge (#3b4245)
v 523-530 deck band   9 px for a 5.6 m deep deck, lit from above (#5a6465 -> #525250),
                      1 px brighter lip at the front edge (luma 0.40-0.47)
v 531-555 fascia      25 px (1.45 m), darkest at the top (#0e171b -> #1b262c)
v 555+ underside      spandrel / pier wall (#1c262e -> #18232a), with an arch opening
```

* **Arches** are wide openings with a flat crown and big rounded upper corners.
  * Left bridge: one opening 470 px wide (u 289.5-760), crown at v 555.5 (right under the
    fascia), corner radii 72 x 88 px.
  * Viaduct (d 96-120): openings 188 px and 87 px wide, radii 30-36 x 27-32 px, piers 20-70 px.
  * In general, openings are 3-6 times the pier width, with corner radius 15-40% of the opening.
* **Corbels:** small stepped brackets under the fascia (`corbels={"every_m": 4.3, "w_m": 0.5,
  "h_m": 1.0}` gives 14 x 28 px every 119 px at d 36). The painting's main walkway rests on heavy
  drop blocks and quarter-round haunches that run down into piers: 2-4 big masses per span.
* **Run under-structures out of the frame**, or into a pier or building. A wall that stops in
  mid-air reads as a floating block.

**Diagonals.** The painting has three diagonal masses:
* the receding walkway with its fascia: rail slope 0.33, about 18°;
* the cantilever above it;
* the left slab's roof band.

All three are mid-ground or nearer and slope toward the vanishing point. Everything else is
vertical or horizontal.

---------------------------------------------------------------------------------------------------

## 6. Light

All light is painted. Windows and bulbs are flat emissive shapes (`emissive=True`). Halos are small
additive radials. Nothing is lit by a simulated lamp. Lit panes are **darker at the top and
brightest at the bottom**.

| windows | d | size and spacing (px) | colors top → bottom |
|---|---|---|---|
| near slab pairs | 22-25 | 2 panes, 10-13 wide, 7 apart; each pane 60-130 tall, cut by a 4-6 px transom; a whole pair is about 30 x 170-200 | #8a5834 → #9a643e → #d08e4d; hottest #cc8648 → #dd9250 |
| mid slit pairs | 40-55 | 2 columns of 6-10 px, 11-13 apart; panes 25-30 tall with a 2 px transom; about 40 px of wall between pairs | #7c573c → #b88058; tall window #634635 → #cb8b50 |
| mid-far slits | 80-130 | 2-4 px wide, 4-9 tall | warm grey #988c80 → #ab998b, #62615d → #95958d |
| far slits | 150-330 | 1.6-3.6 px wide, 3-11 tall, 1.5-6 px apart, in columns of 2-8 | **pale cool** #4e606c → #697a84 (only a few warm-grey) |
| far tower strips | 400-650 | groups of 3-4 strips, 5-8 px wide, 2-5 apart, 100-120 tall | cool top #3f4d55 → #5b5d5c → warm feet #8a7663 → #a08066 |
| far pane grids | 600-900 | 2 x 3 panes, 2-4 px gaps | dim #4a545a → #3e474f |

**Sparsity.** Lit windows and lamps cover 1.7% of the frame. A near slab carries 0-3 pairs, and a
mid facade one slit column plus 2-3 pairs. Never draw a grid of windows over a whole facade.

**Lamps** (the painting's): a tiny bright core inside a dark shade. The halo is **tight**.
* Gooseneck wall lamp by the shop, d 35 (`regions/shop.gd`): the lit underside is about 20 x 5 px,
  peak #f8e7c9, with a dark shade above (#353b39). The glow is back to the wall value within 6 px.
* Door lamp in the stair alcove, d 90 (`regions/junction.gd`): an 18 px dark shade, a glowing
  underside ellipse about 15 x 3 px (rim #9c8466, core #f6cc96, peak #f0e2c7) and almost no halo:
  the wall 10 px away keeps its own value (#282e2e).
* Train headlight, d 96: radius 3.6 px, halo 12 px, peak #ffedc2.
* Shop pendants: flat ellipses about 22 x 7 px, #ffd9a9.

**Spill.** The wall lamp throws a soft trapezoid down the wall, 20 px wide at the lamp and 60 px
wide 90 px below. It runs from #ae7849 just under the lamp to #765b3e at the bottom. Kit lamps
default to a small elliptic spill. Never a round pool.

**One warm focal point per frame.** In the painting it is the shop: interior #915931 → #ce8445 →
#d68d4a. In front of it is a single soft warm wash on the floor: #d69151 at the door, #a87246, then
#684f3f within about 60 px, then back to the cool floor #3a3d41. The player walks through this
light as a dark silhouette. For the rooftops, use a lit doorway, kiosk or elevator, with a halo of
`kit.glow(r=30-45 px, strength 0.3-0.4)`.

**Warm hexes:** #8a5834, #a16f4d, #c58557, #d08e4d, #d19158, #dd9250, #f0b070 (hot), #ffd7a0
(lamp core), #f8e7c9 (bulb peak). Keep warm amber at 4% of the frame or less; the gate fails above
12%.

---------------------------------------------------------------------------------------------------

## 7. Edges and softness

* **Silhouette edges** in the painting measure 0.9-1.6 px (10-90% rise). The kit's output measures
  1.2-1.35 px: it renders 3x supersampled polygons, then applies the game's 0.45 px blur. Do not
  blur shapes further and do not outline anything.
* **Soft on purpose, and only these:**
  * cloud edges: torn, about 2 px (`soft=0.35`, `rag=0.5`);
  * snow lines (`soft` 0.25-0.3) and snow bands (0.6-0.8);
  * halos and spills (radial falloff);
  * veils (vertical alpha ramps).
* **Fills** are flat colors with a vertical ramp. The painting's flat areas have a median Laplacian
  of 0.2/255, so: no texture, noise, grain, dithering or photo detail. In each scene's
  `look_params.gd`, `POST` `grain` and `mottle` stay at 0.
* **Small details** stay 1-2 px lines (rails, mullions, masts). Thicken a line only because it is
  nearer, following the tables above.

---------------------------------------------------------------------------------------------------

## 8. People

* Use `kit.person(u, v_feet, d, kind)`. These are the painting's own figures, cut out of it, in
  dark coats and fedoras. Never draw a new figure.
* Kinds: `walker` (striding: the player's pose, 54 px native), `bridge` (mid-stride with a swinging
  arm, 39 px), `stairs` (narrow, standing or walking, 33 px), `counter` (seated, 31 px).
  `flip=True` faces left.
* **Height = 1800/d px:** 51 at d 35, 45 at d 40, 40 at d 45. The painting's walker is 54 px at
  d 34.7 (hat included). Its bridge figure is 39 px at d about 60, so a little over scale is
  allowed far away.
* **Color:** the default (ink #0a0f13, hazed at the person's depth) is right. The proof uses
  #0d1418 at d 60.
* **Placement:** feet on the deck band (`v_feet = bridge["v_top"](u) - 2..4`), with
  `z=bridge["z_on"]` so the railing draws over them. Put 2-4 people in a frame, on walkways only.
  At least one should stand in the focal light or against a light band (the haze, the sky, the
  lit floor), as the walker does in the painting.

---------------------------------------------------------------------------------------------------

## 9. Sky and clouds

**The painting's sky (the city)**, from the top down: #7b4441 (v 0), #7f4744 (v 80), #7c4f52
(v 150), #78555c (v 200), #685d63 (v 250), #515868 (v 275), #3e4e5a (v 310), where it meets the
haze. It covers 7% of the frame.

**Clouds**
* Flat, darker, slightly cooler tongues: #5c393d high, #603d41, #634449 low. That is about 0.75x
  the sky's luma.
* They are built like layered cut paper: long strokes with pointed ends and torn edges, stacked.
* They **rise to the right** with slope -0.03 to -0.25 (2-14°).
* The darkest and thickest sit at the top: a 44 px mass, then tongues 18-24 px thick, then 14 px,
  then 7 px wisps near the horizon. In the narrow notch they are 50-240 px long.

**The rooftops super-red sky** (the subject of that scene)
* Stops: deep at the top, a red body, and a hot band right above the far skyline:

  ```python
  kit.sky([(-500, "#2a0f13"), (0, "#3a1418"), (110, "#5a1e24"), (220, "#7a2328"), (320, "#9a2c2e"),
           (395, "#b83a34"), (440, "#c4483a"), (1500, "#c4483a")])
  kit.clouds(seed=4, rows=[(-22, 70), (40, 24), (70, 18), (120, 14), (175, 11), (235, 8), (300, 6), (350, 4)])
  ```

* Cloud colors default to `PAL["cloud_super"]`: #4a1a20 high and #6a2a30 low. They are dark
  maroon streaks, darkest at the top.
* **Sky luma:** #3a1418 is 0.11, #5a1e24 0.17, #7a2328 0.21, #9a2c2e 0.27, #c4483a 0.38.
  * The painting's rule is that the sky is lighter than every tower in front of it. Under the
    super-red sky that holds only below about v 200.
  * Stand the crowns against the red body and the hot band (v 200-440). Only near and mid towers
    (d 250 or less, luma 0.17 or less) should rise into the dark top, where they read dark on dark
    like the painting's big tower against its clouds.
* **The horizon is a silhouette, not a gradient.** The hot band is cut by the far skyline. Below
  it the haze is teal.
  * Do not fade red into teal or lay veils over the sky: the mixtures (#784848, #583838) are off
    the palette.
  * Put a haze backstop flat at d 3000 under the farthest skyline (section 13), so the sky never
    shows below the city. The v3 smoke test showed pink "sky" under its arches: 15% of its frame
    was off-palette.
* **Share:** the sky is the biggest single shape of the rooftops frame, 25-35% of it. Between the
  near slabs it is above the far skyline. The gate allows red/maroon up to 60%; the slate/teal
  family must stay at 30% or more.

---------------------------------------------------------------------------------------------------

## 10. Snow (rooftops and undercity)

The painting has no snow. These rules extend it and use the colors the gate allows
(`ROOFTOPS_EXT` in `tools/style_check.py`).

| where | color | kit |
|---|---|---|
| lines on top edges, ledges, cornices | #8c9ea3 (mid), #aab8bb (lit) | `snow_cap(pts, d, thick_px=...)` |
| line on a rail | #8c9ea3, 1-1.5 px above the top rail | automatic with `bridge(..., snow={})` |
| deck band | #6b7f86 (back edge) → #aab8bb (front lip), alpha 0.9, soft 0.6 | `bridge(..., snow={})` or `snow_band(poly, d)` |
| the brightest accent | #c6cfcf, 1-2 px lips only | `snow_cap(..., color="#c6cfcf")` |
| shadow sides, far snow | #4a5c63 | |
| snow facing the red sky (crown shoulders, parapets against the sky) | #7d6a72-#9c8890 | `snow_crown()` helper (section 13) |
| under a lamp (inside its spill) | #8a6a52-#b88a62 | `color=` / `snowfall(lamps=...)` |

* **Thickness:** a snow line is 2-3 px at d < 30, 1-2 px at d 30-100 and 1 px beyond. Pass
  `thick_px`: the default of 0.12 m gives 7.5 px at d 16, which reads as a band, not a line.
* **Haze far snow yourself.** Kit colors are final (fog 0), so pass
  `color=kit.haze("#8c9ea3", d, v)` for d over 60. At v 300, #8c9ea3 becomes #85979c at d 100,
  #7e9096 at d 200 and #73858d at d 400.
* **Amount:** snow is a graphic accent. Lines plus a deck band (12-15 px at d 35-40) come to about
  3% of the frame. Never paint white roofs or snow fields: v1 had 8% of its frame in one pink
  #c09098.
* **Falling flakes:** use `kit.snowfall(600-900, seed, size_m=0.025, lamps=[(u, v, d, r_px)])`.
  * Sizes: 5% near (3.5-7 px), 30% mid (1-3.5 px), the rest far (1 px, faint).
  * Each flake is hazed and occluded at its depth, so they read best against dark masses.
  * If they speckle the sky too much, use opacity 0.5-0.7, or add a second, denser pass with
    `area=(u0, v0, u1, v1)` over the dark slabs.
* **Footprints:** `kit.footprints(path, y=0)` lays a trail of darker marks (#4a5c63 hazed, alpha
  0.7) behind the walker on the deck band. Across the frame, prints foreshorten into a dashed line
  of 7 x 1 px dashes, which is the intended graphic look. Use the oldest point first.

---------------------------------------------------------------------------------------------------

## 11. Applying it to the rooftops (scene 2)

The brief: high up on a skywalk, looking into the super-red sky, with snow falling and footprints
in the snow. **It is a sky scene.** The super-red sky is the subject, framed by the dark
proscenium, with the city's crowns sinking toward the horizon in teal haze. Here is a depth plan
that keeps the painting's structure:

| layer | d (m) | what | screen | colors |
|---|---|---|---|---|
| L0 near slabs | 14-25 | 1-2 slabs per side, cropped; a lit side strip toward the center; 0-3 window pairs; 2-3 px snow lines on 1-2 ledges | u < 250-330 and u > 1340-1450 (25-40% of the frame) | fronts #0e151b-#10171d; strips #162229 → #18252d, #1f2c32 → #212e34 |
| L1 skywalk | 30-45 | the walkway band crossing the frame (deck y 0, 3-4 m deep), arcade or corbels below, railing, snow band, the focal doorway, 2-3 people, footprints, 1-2 small lamps | near edge v 555-613 | fascia #0e171b → #1b262c, underside #1c262e → #18232a, walls #1d2b31 → #223036 |
| L2 mid towers, far bridge | 60-250 | 2-4 setback towers with crowns in the sky (fins, lit strips, snow on the shoulders); 1 thin bridge crossing higher up (y +8..+20) | crowns v 50-300 | tone(d) #151f26-#1f2f37, lighter toward the bottom; maroon tips |
| L3 far towers | 300-700 | a dense skyline, crowns above the horizon | crowns v 250-420 | #23313a → #2f4552, tips #4d3035 |
| L4 farther | 900-1500 | a skyline, crowns at the horizon | v 370-440 | #30404c → #36505e |
| L5 farthest | 2000-2600 | crowns at or just under the horizon | v 400-450 | #3a4856 → #3b5260 |
| L6 backstop | 3000 | haze under the skyline | v 430 and down | #3a5563 → #37515f → #3e5865 |
| L7 sky | 6000 | super-red with clouds | everything above | section 9 |

* Use veils between L3 and L4 and between L2 and L3: `color="#3c5764"`, `a1` 0.2-0.35, starting
  below the crowns.
* **The city below is never a field of roofs.** Keep roofs 300 m or more away (5 px or less) and
  let towers continue down out of the frame into the haze.
* **Fill the canyon** under the skywalk with overlapping tower flats (layers 2-5, lighter toward
  the bottom) and a few pale slit columns, like the painting's chasm. Do not leave a flat empty
  wash.
* **One receding walkway at most,** far away (d 60+), sloping gently along a facade.

---------------------------------------------------------------------------------------------------

## 12. Do / Don't, with the rejected frames

**v1 "red boxes"** (`screenshots/rooftops_wip_01.png`). The user said: "this does not look at all
like the rest of the game".

| it did | measured | do instead |
|---|---|---|
| red everywhere: buildings, haze and snow tinted red | red/maroon 96% of pixels (painting 3%), slate/teal 0% | red only in the sky; architecture slate/teal (section 4) |
| pink snow fields on roofs | 8% of the frame one off-palette #c09098; 29% off-palette in all | thin snow lines and one deck band (section 10) |
| bright, high-key frame with a sun disc | 25% of pixels brighter than 0.4 (painting 1.8%); p95 luma 0.65 (0.32) | a low key, with lights as small accents |
| no dark frame | near-black 3.7% (painting 23%) | near slabs nearly black, 25-40% of the frame |
| boxy blocks with flat tops, the deck starting at the camera | | flats with crowns; walkways 25-60 m away |
| new stick figures | | `kit.person`: the game's own people |

**v2 "3D game level"** (`screenshots/rooftops_v2_wip_03.png`). It passed the gate. The user said:
"its not at all that layered art deco kinda style. u made it 3d".

| the 3D tell | in v2 | do instead |
|---|---|---|
| camera proximity | the deck starts 1.5 m from the camera and fills the lower right; big posts and lamps; bottom-right value cells 0.35-0.49 | the walkway is a thin band 25-60 m away; people 40-60 px; the architecture dominates |
| perspective-driven composition | a bridge pointing into the picture toward the vanishing point; converging railings and window rows | frontal planes and verticals; bridges cross the frame; at most one gentle receding walkway, far away |
| top faces | roofs, water tanks and parapet blocks seen from above | no top faces except thin deck bands; roofs 300 m or more away |
| render-engine lighting | round light pools under 5 lamp posts; a broad warm wash on a wall; warm amber 11.8% (painting 3.4%) | painted light: window strips, tight halos, one focal point |
| CG surfaces | uniform faces, hard edges, many small modeled parts (frames, blocks, crenellations), window grids | big simple shapes, a soft vertical gradient on every surface, slit windows in columns |
| weak atmosphere | a crisp mid-ground in similar values; the far city a grid of windows | 5-7 layers in 5-10/255 steps, haze rising from below, pale far windows |
| too little dark frame | near-black 15.6%, right quarter 22% (painting 42%) | both edges are dark slabs |

**v3 kit smoke test** (`screenshots/rooftops_v3_kit_test.png`; not a concept, but a lesson):
* The sky showed below the horizon under the arches: #784848 mauve, 15% off-palette. Always put a
  haze backstop under the far city.
* 4 isolated towers make no layer stack. Fill every layer densely.
* The near slab had a grid of square windows. Use tall slit pairs instead.

**Do:** look at `concepts/kit/kit_proof_vs_concept.png`. That is the bar: repaint quality, every
area built from layered flats.

---------------------------------------------------------------------------------------------------

## 13. Kit cheat-sheet

```python
import sys; sys.path.insert(0, r"C:/code/darkdeco/tools")
from layerkit import Kit, PAL, V, U, VREL, mix, mul, row_of, px_at, H, W
kit = Kit("rooftops")          # FOG from rooftops/look_params.gd; Kit("city") for the painting's fog
```

* Fills:
  * `"#hex"` is solid.
  * `("#top", "#bottom")` ramps over the shape's own height.
  * `[(v, "#hex"), ...]` ramps over absolute screen rows. The proof uses this almost everywhere.
  * `None` gives `tone(d)`.
* Colors are final on-screen colors (fog 0). Compute far colors with `kit.haze(c, d, v)` or
  `kit.tone(d, v)`.
* Pass `emissive=True` for windows and bulbs.
* Draw order is far to near by `z` (default `d`); at equal z, call order wins. Use `z=` to force.
* Rendering a full frame of about 1500 parts takes about 8 s: `kit.render(path)`, then
  `kit.export_json(path)`.

### Methods by element, with values from the proof (city fog) unless marked rooftops

```python
# sky + clouds: rooftops stops in section 9. One painted cloud (proof):
kit.cloud(16, 262, 500, 44, "#5c393d", seed=11, slope=-0.1, strokes=7, rag=0.5)   # the dark top mass
kit.cloud(50, 598, 642, 7, "#603d41", seed=17, slope=-0.12, strokes=1, rag=0.5)    # a thin wisp

# haze backstop (proof d 1400; rooftops d 3000) and a veil
kit.rect(262, 540, 662, 960, 1400, [(540, "#405a68"), (734, "#38525f"), (941, "#3e5865")])
kit.veil(330, 540, 190, color="#435f6d", a0=0.0, a1=0.12)

# far tower: setback crown + mast + slightly darker right facet, maroon tip in the ramp (tower A, d 560)
kit.tower(287.0, 321.9, 64.1, 560,
          [(5, "#4a2e34"), (17, "#3a2f3a"), (34, "#2e333c"), (64, "#293542"), (144, "#2f3f4c"), (340, "#334652")],
          crown=[(7.3, 6.7, 17.1), (4.6, 5.4, 14.5), (2.7, 0.6, 14.3)], spire=(12.7, 1.1, "mast"),
          facet=(304.5, 0.985))
kit.tower(377.7, 397, 225, 1500, [(224, "#3d4a59"), (264, "#3c4d5b"), (300, "#394e5c")],
          crown=[(6.5, 4.4, 11.5)], spire=(13.5, 1.5), tip="#6b4f58")               # needle + tip
kit.tower(304, 339.5, 874, 120, [(856, "#2a3d4b"), (905, "#2a3f4c"), (960, "#293f4c")],
          spire=(18, 6, "needle"))                                                  # canyon tower
kit.tower(266, 314.2, 265, 300, [(212, "#2f4250"), (225, "#223543"), (264, "#243745"), (340, "#283944")],
          crown=[(14, 10.5, 10.5), (0, 8.9, 18.1), (17, 2.8, 12.4)], spire=(12.5, 1.6, "mast"), base=340)

# far block (canyon, d 260) and a pale far slit
kit.rect(270, 320, 315.2, 540, 260, [(350, "#2a3f4d"), (420, "#324957"), (505, "#374f5d")])
kit.rect(306.6, 430.0, 308.9, 436.8, 259.9, [(430.0, "#526470"), (436.8, "#536370")], emissive=True)

# far tower lit strip (big tower, d 420): cool top, warm feet
kit.rect(545.7, -60, 551.8, 51.5, 419.2,
         [(-60, "#3f4d55"), (0, "#46525a"), (30, "#5b5d5c"), (43.5, "#8a7663"), (51.5, "#a08066")], emissive=True)
# far pane grid (d 630)
kit.windows(431.2, 159.6, 438.4, 185.6, 629.5, 2, 3, gap=(2.0, 4.0), lit=1.0,
            warm=("#4a545a", "#3e474f"), haze=0.0, frame="#323a44")

# a crossing bridge with one big arch (left bridge, d 57.8)
lb = kit.bridge(262, 664, 57.8, 0.0, width_m=5.6, deck_m=1.4, rail_m=1.17, post_m=2.15, rail_px=1.25,
                post_px=1.6, mid_rail=0.67,
                top=[(522, "#3b4245"), (523.5, "#5a6465"), (526, "#585a56"), (528.5, "#5e5b54"), (531, "#525250")],
                fascia=[(530, "#0e171b"), (535, "#111d22"), (538, "#19242a"), (555, "#1b262c")], rail="#132129",
                under=[(555, "#1c262e"), (600, "#1d2830"), (700, "#1a252c"), (941, "#18232a")],
                arches=[(289.5, 760.0, 555.5, 72.0, 88.0)])
# a gently receding viaduct: d as (d_left, d_right); arch crowns / radii as (left, right) pairs
kit.bridge(262, 640, (96.0, 120.0), 18.4, width_m=4.45, deck_m=1.0, rail_m=0.96, post_m=2.7, mid_rail=True,
           rail="#1a2830", fascia=[(300, "#182931"), (330, "#182931")], lamp_light=0.0,
           under=[(310, "#1c2d37"), (420, "#1f303a"), (520, "#20313b")], under_to=540,
           arches=[(294.5, 482.5, (336.0, 345.0), (36, 27), (30, 32)), (553.0, 640.0, (351.0, 352.0), (14, 14), (16, 16))])
# rooftops skywalk: snow={} adds the deck snow band and the rail snow line
sw = kit.bridge(-200, W + 200, 36, y=0.0, width_m=4.0, deck_m=1.3, rail_m=1.1, snow={},
                arches=[(260, 760, 650, 60, 70), (860, 1360, 650, 60, 70)], corbels={"every_m": 4.3})
# handles: sw["v_top"](u), sw["v_back"](u), sw["v_rail"](u), sw["v_bottom"](u), sw["z_on"]

# people (proof: the bridge walker, 39 px at d 60.5)
kit.person(366.5, 526.6, 60.5, "bridge", height_px=39.0, color="#0d1418", z=lb["z_on"])
kit.person(700, sw["v_top"](700) - 4, 37.5, z=sw["z_on"])                          # rooftops: 48 px

# lamps: train headlight (proof), a post lamp on the skywalk railing (rooftops)
kit.lamp(426.5, 281.5, 96.5, r_px=3.6, color="#e8c890", core="#fff2d0", halo=3.4, halo_alpha=0.55, spill=None)
kit.lamp(980, sw["v_rail"](980) - 34, 36, post_to=sw["v_top"](980), shade="#0e151b")
kit.glow(1414, sw["v_back"](1395) - 30, 38.8, 40, "#d19158", 0.35)                 # focal doorway halo

# near slab (proof, d 25) and a chamfered mass (right building top, d 45)
kit.rect(160, -50, 271.5, 1000, 25, [(0, "#141d24"), (300, "#121d23"), (500, "#121d23"), (941, "#132028")])
kit.slab([(628.5, 131.0), (645.0, 96.5), (656.0, 87.5), (657.5, 60.0), (720.0, 40.0), (720, 1000), (628.5, 1000)],
         45, [(88, "#24323b"), (300, "#21323a"), (440, "#24343c"), (941, "#1e2e36")])

# snow
kit.snow_cap([(-300, 452), (318, 452)], 15.9, thick_px=3.0)        # a near ledge line
kit.snowfall(800, seed=7, size_m=0.025, lamps=[(980, sw["v_rail"](980) - 34, 36, 30)])
kit.footprints([(300, sw["v_top"](300) - 4), (690, sw["v_top"](690) - 4)], y=0.0)
```

### Helpers (tested, copy them)

```python
import numpy as np

def far_layer(d, v_top, v_jit, widths, c_top, c_bot, seed, spire_p=0.35, lit_p=0.3):
    """One far skyline flat: towers side by side, explicit slate ramp, maroon tips, tiny pale slits."""
    rs = np.random.RandomState(seed)
    u = -250.0
    while u < W + 250:
        w = rs.uniform(*widths)
        top = v_top + rs.uniform(0, v_jit)
        crown = [(w * 0.18, w * 0.35)] if rs.rand() < 0.6 else []
        if crown and rs.rand() < 0.5:
            crown.append((w * 0.15, w * 0.3))
        spire = (w * rs.uniform(0.8, 1.6), max(1.2, w * 0.08)) if rs.rand() < spire_p else None
        kit.tower(u, u + w, top, d, [(top, c_top), (H, c_bot)], crown=crown, spire=spire,
                  tip=PAL["far_tip"], tip_to=top + 6)
        if rs.rand() < lit_p:
            slit_column(u + w * rs.uniform(0.3, 0.7), top + 8, top + 8 + rs.uniform(10, 40), d,
                        w=1.6, pane=4.0, gap=4.0, colors=(mix(c_bot, "#a16f4d", 0.4),) * 2, seed=seed)
        u += w * rs.uniform(0.85, 1.2)

def slit_column(u, v0, v1, d, w=2.2, pane=7.0, gap=5.0, colors=("#526470", "#5e707a"), seed=0, p=0.8):
    """Far facades: a vertical column of tiny pale slits (most cool-pale, a few warm-grey)."""
    rs = np.random.RandomState(seed)
    v = v0
    while v + pane <= v1:
        if rs.rand() < p:
            kit.rect(u, v, u + w, v + pane, d - 0.1, [(v, colors[0]), (v + pane, colors[-1])], emissive=True)
        v += pane + gap

def lit_strips(u0, n, v0, v1, d, w=6.5, gap=2.5):
    """Far tower lit strips: cool at the top, warm at their feet."""
    for i in range(n):
        a = u0 + i * (w + gap)
        kit.rect(a, v0, a + w, v1, d - 0.1, [(v0, "#3f4d55"), (v0 + 0.55 * (v1 - v0), "#5b5d5c"),
                                             (v1 - 8, "#8a7663"), (v1, "#a08066")], emissive=True)

def window_pair(u, v0, h, d, pane_w=12, gap=7, transom=5, lit="1111", warm=("#8a5834", "#d08e4d")):
    """Near slabs: two tall panes side by side, each cut by a transom, brighter at the bottom."""
    kit.windows(u, v0, u + 2 * pane_w + gap, v0 + h, d, cols=2, rows=2, gap=(gap, transom),
                lit=lit, warm=warm, haze=0.0)

def snow_crown(t, d, color="#9c8890", px=1.0):
    """1 px snow on every shoulder of a kit.tower() crown (pinkish: it faces the red sky)."""
    L, R, T = t["u0"], t["u1"], t["top"]
    for (nl, nr, nt) in t["steps"]:
        c = kit.haze(color, d, T)
        kit.snow_cap([(L, T), (nl, T)], d, thick_px=px, color=c)
        kit.snow_cap([(nr, T), (R, T)], d, thick_px=px, color=c)
        L, R, T = nl, nr, nt
    kit.snow_cap([(L, T), (R, T)], d, thick_px=px, color=kit.haze(color, d, T))
```

### Rooftops skeleton (runs in 8 s and passes the gate; a starting point, not a finished frame)

```python
# L7 sky + clouds: section 9
kit.rect(-500, 430, W + 500, H + 500, 3000, [(430, "#3a5563"), (600, "#37515f"), (941, "#3e5865")])  # L6 backstop
far_layer(2400, 405, 30, (14, 34), "#3a4856", "#3b5260", seed=1)                                     # L5
far_layer(1300, 380, 50, (18, 44), "#30404c", "#36505e", seed=2)                                     # L4
kit.veil(470, 941, 1100, color="#3c5764", a0=0.0, a1=0.25)
far_layer(650, 320, 90, (24, 60), "#23313a", "#2f4552", seed=3, spire_p=0.5)                         # L3
kit.veil(480, 941, 520, color="#3c5764", a0=0.0, a1=0.22)
for (u, w, top, d) in [(330, 120, 150, 240), (1010, 150, 90, 190)]:                                 # L2
    t = kit.tower(u, u + w, top, d, crown=[(w * 0.12, 26), (w * 0.1, 20), (w * 0.12, 16)], spire=(70, 4, "stepped"),
                  fins=[(u + w * 0.2, u + w * 0.26, 1.18), (u + w * 0.74, u + w * 0.8, 1.18)],
                  facet=(u + w * 0.5, 0.92), tip=PAL["far_tip"], tip_to=top - 20)
    snow_crown(t, d)
    lit_strips(u + w * 0.34, 4, top + 10, top + 120, d, w=5.0, gap=4.0)
    slit_column(u + w * 0.12, top + 160, top + 260, d)
    kit.veil(top + 150, 941, d - 5, color="#3c5764", a0=0.0, a1=0.35)
kit.bridge(-200, W + 200, 110, y=12.0, width_m=4.0, deck_m=1.0, rail_m=0.0, snow={},                # far bridge
           arches=[(150, 600, row_of(11.0, 110) + 6, 40, 30), (700, 1250, row_of(11.0, 110) + 6, 40, 30)])
sw = kit.bridge(-200, W + 200, 36, y=0.0, width_m=4.0, deck_m=1.3, rail_m=1.1, snow={}, name="skywalk",  # L1
                arches=[(260, 760, 650, 60, 70), (860, 1360, 650, 60, 70)], corbels={"every_m": 4.3})
kit.rect(1300, 120, W + 300, H + 300, 39, [(120, "#1d2b31"), (941, "#223036")])                    # wall, focal door
vb = sw["v_back"](1395)
kit.rect(1395, vb - 64, 1433, vb, 38.9, [(vb - 64, "#a16f4d"), (vb, "#d19158")], emissive=True)
kit.glow(1414, vb - 30, 38.8, 40, "#d19158", 0.35)
kit.lamp(980, sw["v_rail"](980) - 34, 36, post_to=sw["v_top"](980), shade="#0e151b")
kit.person(700, sw["v_top"](700) - 4, 37.5, z=sw["z_on"])
kit.person(1180, sw["v_top"](1180) - 2, 36.5, "bridge", flip=True, z=sw["z_on"])
kit.footprints([(300, sw["v_top"](300) - 4), (690, sw["v_top"](690) - 4)], y=0.0)
kit.rect(-300, -300, 290, H + 300, 16, [(0, "#10171d"), (941, "#0e151b")])                          # L0 left
kit.rect(290, -300, 318, H + 300, 16.5, [(0, "#162229"), (941, "#18252d")])
kit.rect(-300, 452, 318, 470, 15.95, "#162229")
kit.snow_cap([(-300, 452), (318, 452)], 15.9, thick_px=3.0)
window_pair(120, 120, 210, 15.9, lit="1101")
window_pair(60, 560, 210, 15.9)
kit.rect(1390, -300, W + 300, H + 300, 18, "#0f161c")                                               # L0 right
kit.rect(1390, -300, 1470, H + 300, 17.9, [(0, "#1f2c32"), (941, "#212e34")])
window_pair(1560, 300, 220, 17.8, pane_w=13, gap=6, lit="1011")
kit.snowfall(800, seed=7, size_m=0.025, lamps=[(980, sw["v_rail"](980) - 34, 36, 30)])
kit.render("out.png"); kit.export_json("out.json")
```

How the skeleton compares, honestly:
* What matches: the value map and dark frame (near-black 28%, outer quarters 65% / 47%) and the
  gate (PASS: teal 80%, red 18%, warm 0.9%).
* What is missing: **density.** It has 17 edges per row in the middle half against the painting's
  67, and 34% flat tiles against 17%. A finished frame needs about 1200 or more non-flake parts:
  the proof spends 311 parts on a 400 px strip. It also needs varied towers (the two mid towers are
  clones) and a filled canyon.

---------------------------------------------------------------------------------------------------

## 14. Checks before anyone sees a frame

1. **The gate:** `python tools/style_check.py out.png --scene rooftops` must print `RESULT: PASS`.
   It checks palette, values and teal against red. It does **not** check form.
2. **Form, side by side:** the script below writes the painting and the render stacked at full
   size and side by side at 418 px wide. Look at both and be honest: does it read as the same
   painter's work, and as flat layers?

   ```python
   # python checks.py RENDER.png OUT_PREFIX
   import sys
   import numpy as np
   from PIL import Image
   a = Image.open(r"C:/code/darkdeco/reference/concept.jpg").convert("RGB")
   b = Image.open(sys.argv[1]).convert("RGB").resize(a.size, Image.LANCZOS)
   full = Image.new("RGB", (a.width, a.height * 2 + 10), (12, 14, 16))
   full.paste(a, (0, 0)); full.paste(b, (0, a.height + 10)); full.save(sys.argv[2] + "_full.png")
   th = Image.new("RGB", (844, 235), (12, 14, 16))
   th.paste(a.resize((418, 235), Image.LANCZOS), (0, 0)); th.paste(b.resize((418, 235), Image.LANCZOS), (426, 0))
   th.save(sys.argv[2] + "_thumb.png")
   for name, im in (("painting", a), ("render", b)):
       L = np.asarray(im).astype(float) / 255 @ [0.2126, 0.7152, 0.0722]
       print(name)
       for r in range(5):
           print("   " + " ".join("%3d" % (100 * L[r*188:(r+1)*188, c*209:(c+1)*209].mean()) for c in range(8)))
       print("   near-black %.0f%%  left q %.0f%%  right q %.0f%%  middle %.0f%%" % (100 * (L < 0.09).mean(),
             100 * (L[:, :418] < 0.09).mean(), 100 * (L[:, 1254:] < 0.09).mean(), 100 * (L[:, 418:1254] < 0.09).mean()))
       tiles = [np.abs(np.diff(L[v:v+48, u:u+48], axis=1)).max() * 255 < 3 for v in range(0, 893, 48) for u in range(0, 1624, 48)]
       print("   density: %.0f edges/row (middle half), %.0f%% flat 48-px tiles" % (
             (np.abs(np.diff(L[:, 418:1254], axis=1)) * 255 > 6).sum(1).mean(), 100 * np.mean(tiles)))
   ```

   Targets, with the painting's values in brackets:
   * near-black 20% or more of the frame and 35% or more of each outer quarter [23 / 39 / 42];
   * no value cell above about 0.30 in the outer columns or the bottom row (sky cells excepted);
   * at least about 50 edges per row [67] and at most 25% flat tiles [17].
3. **Checklist:**
   * Can you name the 5-7 layers and their depths?
   * Is every layer lighter than the one in front? Does the haze rise from below?
   * Are the near slabs nearly black and cropped?
   * Is every walkway 25 m or more away, and do bridges cross the frame?
   * Are there no top faces except thin deck bands?
   * Is there exactly one warm focal point, with tight halos and no pools?
   * Are windows slits and pairs, never grids?
   * Are people 1800/d px tall, on walkways, silhouetted?
   * Does red appear only in the sky, with the sky never showing below the far city?
   * Is snow kept to lines and one band, with far snow hazed?
   * Does every layer run 150+ px past the frame edges, and does everything behind a near slab
     continue behind it?
