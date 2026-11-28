# Casino (scene 5): design notes

The grand casino hall. The detective walks through it to the one poker table, where the story
continues. Key 5 in game, `--scene=casino` for the tools. Config: `casino/scene.gd`.

**Read this whole file before touching anything.** Then `casino/regions/kit.gd`.

## 1. What the user asked for (their words)
- "a grand, giant casino hall", "a grand staircase in the back", "2-3 slot machines where
  someone is playing", "one poker table where the character moves to continue with the story",
  "not too cluttered".
- "match the concept art 1-to-1 essentially, while also allowing for camera movement":
  `casino/reference/concept.png` is the entry frame.
- "when you look at the first scene, it's just squares perfectly aligned to match the concept
  art. The issue was always an art style issue ... it really looks like a very cheap 3D model.
  We just need to match this more and have this real painted comic style."
- "one smooth camera motion": the concept is the entry; as he walks toward the poker table the
  camera moves in a right-hand curve toward it and ends looking down at the table from a high
  three-quarter view.
- They have had "lots of agents going rogue and creating a 3D model or something super weird",
  so they watch `screenshots/casino/` live. Post early and often (section 8).

## 2. The lens (solved from the concept, verified with `--only backstop,calib`)
The concept is a LONG-LENS frame: the round dais and table are very flat ellipses, which only
a far camera gives. This is not the shared lens of the other scenes.

```
frame 1672 x 941     focal F = 2600 px     vanishing point (U0, V0) = (1068, 450)
entry camera CAM = (0, 3.1, 0), looking down -Z, no rotation.  Floor: y = 0.  +Y up.
depth d = meters in front of the entry camera (world z = -d)
K.P(u, v, d)   = ((u-1068)*d/2600, 3.1-(v-450)*d/2600, -d)     world point of a concept pixel
K.ppm(d)       = 2600/d        px per meter           K.row(y, d) = 450 + (3.1-y)*2600/d
K.depth_y(v,y) = 2600*(3.1-y)/(v-450)                 depth where row v meets height y (floor: y 0)
```

| d (m) | 27 | 38 | 41 | 49 | 63.5 | 104 | 142 |
|---|---|---|---|---|---|---|---|
| px per m | 96 | 68 | 63 | 53 | 41 | 25 | 18 |
| a 1.8 m person, px | 173 | 123 | 114 | 96 | 74 | 45 | 33 |
| floor row v | 748 | 662 | 647 | 614 | 577 | 527 | 507 |
| frame spans x (m) | -11.1..6.3 | -15.6..8.8 | -16.8..9.5 | -20.1..11.4 | -26.1..14.8 | -42.7..24.2 | -58.3..33 |
| frame top y (m) | 7.8 | 9.7 | 10.2 | 11.6 | 14.1 | 21.1 | 27.7 |

The hall's axis is x = 0 (column 1068): the great arch, the chandelier, the dais and the
table are all centered on it. The nearest floor in the entry frame is at d 16.4.

**`Builder.P`, `b.poly_px`, `b.box_px`, `b.prism_px`, `b.window_px`, `b.glow_px`, `Builder.proj`,
`Builder.on_y` use the shared lens and are WRONG here.** Use the `K.*` helpers (`K.P`, `K.rpx`,
`K.ppx`, `K.box_px`, `K.prism_px`, `K.amber`, ...) and the builder's world-space primitives
(`b.poly`, `b.quad`, `b.box_d`, `b.prism_x/y/z`, `b.beam`, `b.railing`, `b.stairs`, `b.glow`,
`b.glow_poly`, `b.overlay_poly`, `b.solid_box`).

## 3. Layout (measured on the concept; owners refine their own, keep the pinned ones)
| what | concept px | world | pinned? |
|---|---|---|---|
| detective (player start) | feet (560, 750), hat top v 570 | (-5.25, 0, -26.9) | yes (`K.WALKER`) |
| dais: 4 round steps, 0.15 m each | rings a = 315 .. 266 px | center (0, -, -48.8), radii 5.9 / 5.6 / 5.3 / 5.0 (`K.DAIS_R`, the last is the platform), top y 0.6 | yes |
| poker table: oval, 10 chairs | u 957..1177, top v 540 | center (0, -, -48.8), top y 1.45, half axes 2.06 x 1.5 | yes |
| chandelier: 4 stepped tiers | tiers u 995..1143 / 1021..1117 / 1045..1093 / 1059..1079, v 143..353 | axis x 0, d 48.8, y 4.9..8.9, stem up out of frame | yes |
| great arch: piers + a flattened, slightly asymmetric arch (traced in `arch.gd`, not a semicircle) | outer u 792..1351, inner 820..1329.5 | d 63.5: wall x -10..9.2, 1.6 m thick; outer apex y 15.1, inner 14.15, springs y 9.5..10 | yes (`K.D_ARCH`) |
| far zone behind the arch | | far wall d 143.5 (x -17.5..52), central recess back wall d 165, far floor d 65.1..165 at y 0.006 | owner: arch |
| grand staircase | foot v 645 (u 310..665), landing v 410 (u 210..420) | foot d 41, about 24 steps, landing y 4 at d 58, flight angled about 23 deg left of the axis | no |
| left wall: amber strips, sunburst, door | u 0..500 | d about 60 | no |
| lanterns on plinths | left u 243..285 v 438..545, right u 642..668 v 472..532 | d about 40 and 42.5 | no |
| left balcony + figure, tall window | figure feet (616, 355), 46 px | gallery floor y 6.9, x -20.6..-18.1; the figure stands at (-18.55, 6.9, -106.7) | yes (human scale) |
| alcove balcony + figure (right, through the arch) | figure feet (1307, 385), 33 px | feet (13.0, 6.65, -141.8) | yes (human scale) |
| slot machines (2 in the concept, tall and ornate) | u 1490..1610, v 494..668 | feet d 37.8, x about 6..8.5, 2.4 m tall | no |
| right piers / wall | u 1400..1672 | d about 40..50 | no |

Depth layers, like every scene of the game, but in real depth:
side piers, lanterns, slots (d 30-45) | stairs, arch wall, dais (d 41-64) | the far zone seen
through the arch and the bays: balconies, far walls (d 100-160), lighter and hazier |
the night city behind the tall windows (d 260-400).

The concept is an AI painting, so its perspective is not perfectly consistent. **Real,
consistent 3D at true human scale wins; match the concept's silhouettes at the entry pose as
closely as that allows,** and note where you had to deviate.

## 4. The camera moves
`casino/camera_rail.gd`. Poses for checking (`--extra=--pose=NAME`):

| pose | position | looks | lens |
|---|---|---|---|
| `entry` | (0, 3.1, 0) | straight down -Z | F 2600, vanishing point (1068, 450): the concept |
| `mid` | the live rail at half way, about (-4.6, 3.7, -17) | about 8 deg right | F about 1950 |
| `end` | the live rail's end, about (-5, 5.2, -34.5) | about 19 deg right, looking down onto the felt by lens shift (verticals stay vertical) | F 1250 |

`mid` and `end` always come from the live rail in `casino/camera_rail.gd` (the camera owner
tunes it), so re-render them rather than trusting these numbers.

Envelope: the camera stays within x -8..1, y 3..5.2, z 0..-41, looks between straight ahead
and 40 deg to the right, at most 15 deg down. It never looks left of the axis or backward,
and never sees higher than the entry frame does (build walls to y 32).

Consequences for everyone:
- Every shape sits at its TRUE depth. No forced perspective, no "edge-on from the camera"
  tricks, no flat cards for things the camera passes (a flat card is fine for something far
  that is flat in reality: a wall, a window, the city).
- The surface shader culls back faces: a face is visible only from its normal's side. Build
  closed volumes (`K.box_px`, `b.box_d`, `b.prism_*`), and check `mid` and `end`.
- The floor will get a real mirrored reflection later (an actor), so nothing may exist below
  y = 0 except the backstop slab, and do not paint fake reflections on the floor.

## 5. The style: painted, not modelled
The entry frame must read as the concept painting, and the other poses as the same painting
seen from elsewhere. What makes it painted:
1. **Aligned to the concept.** Trace your area: every major edge within about 2 px of the
   concept at the entry pose. Zoom in (`tools/gridcrop.py`), write down pixel coordinates.
2. **Big simple shapes.** A wall is one face, a few pilaster boxes and a few strips. A step
   is a box. No bevels, no mouldings, no small modelled parts that the concept does not show.
3. **Flat final colors, sampled from the concept** (`DECO_CONCEPT=casino/reference/concept.png
   python tools/sample.py "u,v" ...`). One flat tone per face, at most a soft vertical gradient
   (`K.SG`). A box gets its side faces one step darker or lighter than its front (`K.SF`),
   chosen from the concept. That flat tone per face is the comic look.
4. **No engine light.** Never `b.omni` / `b.spot`, no shadows, no fog (the scene's fog is off),
   no textures, no noise, no gloss. `K.begin(b)` first in every `build(b)`.
5. **Light is painted.** Lit panes are amber, dimmer at the top and brightest at the bottom
   (`K.amber`). Halos are small and tight (`b.glow`). Washes on walls and floor are soft alpha
   shapes (`b.overlay_poly`, `b.glow_poly`, `K.light_shape`). Lit edges get a thin 1-2 px
   highlight line (a slim quad).
6. **Low key.** The concept: median luma 0.14, 95% of pixels below 0.37, about 10% amber
   (chandelier, table, strips, lanterns, lit steps), about 10% near-black. Do not brighten it.
7. **Palette: blue-slate and teal plus amber. Nothing else.** No red, no green felt, no
   chrome, no white. "Black" is blue-slate `#0d141a`, never `#000000`. Far layers are lighter
   and more teal (`#283a46`..`#364c57`), as haze.
8. **Thin things are thin lines:** railings, mullions, rods are 1-2 px at their depth
   (width in m = px / `K.ppm(d)`).
9. **People** are the game's rig only (`scripts/actors/person_rig.gd`), 1.8 m tall. Never a
   new figure, never a painted stand-in.

What reads as a cheap 3D model, and gets a frame thrown away:
gray or default-shaded boxes; faces lit by a lamp; round light pools; bright or saturated
frames; many small modelled parts; geometry that is "roughly there" instead of on the
concept's edges; objects out of scale; anything not in the concept that draws the eye.
**Never post a gray blockout.** Your first posted frame is already in final colors on the
concept's edges, even if it only has three shapes.

## 6. Who owns what (one owner per file; never edit another owner's file)
| owner | files | what (entry-frame columns) |
|---|---|---|
| lead (the main session) | `scene.gd`, `look_params.gd`, `regions/kit.gd`, `regions/backstop.gd`, `regions/calib.gd`, `DESIGN.md`, `tools/post.py` | config, lens, shared helpers, the dark shell |
| left | `regions/left_wall.gd`, `regions/stairs.gd` | u < 700 above the floor: wall with amber strips, sunburst, door, the grand staircase, both lanterns, the left balcony with its tall window and the archway under it |
| arch | `regions/arch.gd`, `regions/outside.gd` | u 700..1400 above the floor: the great arch wall and piers, everything seen through the arch (far walls, slit windows, small balconies), and the night city behind ALL tall windows of the hall |
| centerpiece | `regions/centerpiece.gd` | the dais, the poker table and chairs, the chandelier, its painted light |
| right | `regions/right_wall.gd`, `regions/slots.gd`, `regions/floor.gd`, `regions/nav.gd`, `actors/people.gd` | u > 1400: the right piers and wall, the slot machines, the whole floor with its inlay, colliders, all people |
| camera | `camera_rail.gd`, `actors/reflection.gd`, `tools/rail_*.py`, and the minimal hooks in `scripts/` | the rail camera, camera-relative walking, the mirrored floor |

Need something in a file you do not own (a helper in kit.gd, an anchor moved)? Work around it
locally and say so in your notes file `casino/notes/<owner>.md`. Walls of neighbours meet at
pier masses: run your wall about 1 m past your boundary, behind the neighbour's pier.

## 7. Tools (run from the repo root)
**Never start Godot yourself**: no editor, no direct exe, no `--headless`, never `--visible`.
The user plays fullscreen on this machine. Render only through `tools/shot.py`, which uses a
hidden desktop.

```
python tools/shot.py screenshots/casino_work/OWNER/full.png --scene casino          # entry frame, everything
python tools/shot.py OUT.png --scene casino --only backstop,stairs --no-actors      # isolate regions
python tools/shot.py OUT.png --scene casino --extra=--pose=end                      # mid / end / 8 numbers
python tools/shot.py OUT.png --scene casino --only backstop,calib --no-actors       # the lens markers
DECO_CONCEPT=casino/reference/concept.png python tools/compare.py OUT.png --out screenshots/casino_work/OWNER/cmp --region x0,y0,x1,y1 --zoom 2
DECO_CONCEPT=casino/reference/concept.png python tools/sample.py "u,v" "u,v" --shot OUT.png
python tools/gridcrop.py casino/reference/concept.png OUT.png x0 y0 x1 y1 SCALE [GRID]
```
Godot prints script errors in the shot log (`SCRIPT ERROR`, `Parse Error`): fix yours first; a
region that fails to parse is skipped. Other owners work at the same time, so their regions
may be missing, half done or briefly broken: judge your own pixels, ignore their errors.
Scratch files go to `screenshots/casino_work/OWNER/` (not committed).

## 8. Posting frames for the user (mandatory)
The user keeps `screenshots/casino/` open and steers from what lands there.
```
python casino/tools/post.py RENDER.png OWNER "what changed; what is still missing" [--region x0,y0,x1,y1] [--no-concept]
```
It writes `screenshots/casino/OWNER_NN.png`: the concept above, your render below, captioned.
- Post your first frame within your first three renders. Then post at least every second
  render that changed the picture. Small and often beats big and late.
- Mostly post the full entry frame (the user judges the whole picture); add `--region` crops
  of your area when detail matters; post `--pose=mid` / `end` frames with `--no-concept`.
- Look at every frame you post (read the PNG) and compare it with the concept before you
  continue. If it looks like a 3D model rather than the painting, fix that before anything else.

## 10. The table stage (added after the user's second concept)
`casino/reference/concept_table.png` is the LAST frame of the scene: a close view down onto the
poker table with players seated around it, cards, chips and glasses readable on the felt, the
chandelier above, and dark foreground architecture (a diagonal balustrade, pillars) framing the
left. The user: "more close-up of the table so you can see actual cards (a poker minigame has
to be played from that angle)", "check out" whether our own stairs / pillars can give that
foreground, "click the chair and he pulls it out slightly and sits down. This should then also
finalize the camera movement to the last concept." Our figures are the game's rig, not the
concept's detailed characters; it is the vibe, composition and light that count. The chandelier
stays ours (concept 1).

The scene now has two camera stages:
1. `walk`: the rail of section 4, driven by the walker's progress, ending at the high view.
2. `table`: after he sits, one more smooth move into the close poker view of the second concept.

Interfaces (keep these names):
- **Camera** (`camera_rail.gd`, owner camera): the rig adds itself to group `"casino_camera"` and
  has `set_stage(name: String)` with `"walk"` and `"table"`; the change glides (about 3 s, eased).
  `--pose=table` renders the final pose, `--stage=table` starts in it.
- **Chairs** (`regions/centerpiece.gd`, owner centerpiece): `const CHAIRS` (angles, deg),
  `const PLAYER_CHAIR` (index of the detective's chair; the static build skips it),
  `static func chair_xform(i) -> Transform3D` (chair origin on the platform, facing the table) and
  `static func build_chair(b) -> void` (one chair in LOCAL space, for a builder on a moving node).
  The detective's chair is on the near side toward where he arrives (the south-west of the
  table), so the final camera sees him from behind, like the foreground figures of the concept.
- **Sitting** (`actors/seat.gd`, owner seat): owns the detective's chair as a moving node, the
  click, the walk to the chair, pulling it out, sitting down, and calls `set_stage("table")`.
  `--sit` runs the sequence at once (for shots: add `--frames N`).
- **Players** (`actors/players.gd`, owner seat): five seated figures at the table (the rig,
  `pose_sit`), a little idle motion; one chair stays free for the detective.
- **Table dressing** (owner centerpiece): cards, chips and glasses on the felt as small flat
  shapes, readable from the `table` pose; the felt is the second concept's deep oxblood under the
  amber light. This is the one place red is allowed.

## 9. Checks
- No script errors from your files; your area is on the concept's edges and colors at `entry`.
- `mid` and `end` show no missing faces or see-through backs in your area.
- `python tools/holes.py --scene casino` (hole test around the entry pose) passes.
