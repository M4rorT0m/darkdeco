# Camera notes (owner: camera)

Files: `casino/camera_rail.gd` (the rail, the table stage and its mood),
`casino/actors/reflection.gd` (the mirrored floor), `casino/tools/rail_sheet.py`,
`rail_holes.py`, `rail_poses.py`, `rail_mood.py`. Docs: `docs/SCENES.md`, section "The
casino's rail camera".

## 1. The presets (for everyone who checks art from them)
`--pose=mid`, `end` and `table` come from the live rig (`pose_at(0.5)`, `pose_at(1.0)`,
`table_pose()`), not from fixed numbers. Today:

| pose | position | yaw right | pitch down | focal | principal point |
|---|---|---|---|---|---|
| `entry` | (0, 3.1, 0) | 0 | 0 | 2600 | (1068, 450): the concept, unchanged |
| `mid` | (-4.2, 3.7, -17.0) | 7.5 | 1.0 | 1946 | (1005, 433) |
| `end` | (-4.0, 5.2, -34.0) | 15.1 | 3.0 | 1250 | (960, 259) |
| `table` | (-4.2, 6.2, -41.2) | 28.9 | 8.0 | 1950 | (900, -286) |

`end`: the whole dais (about u 450..1470, v 496..865) and the table (centered on u 960)
from above, the two piers of the great arch behind it left and right of the table (outer feet
at u 498 and 1072), the chandelier's lowest tiers at the top edge, stairs and the right
lantern at the left edge. The look down comes from the lens shift; the pitch is 3 degrees,
so verticals stay vertical. The v0 preset (x -6, 34 degrees of yaw, 12 of pitch) had no arch
behind the table and cut the dais off.

`table`: from the south-west, behind the detective's chair, 28 degrees down onto the felt.
The table spans u 464..1296 (50 % of the frame), v 299..666; the seated detective's head is
at about (753, 592), his chair's feet at v 920. **The stage foreground
(`casino/actors/foreground.gd`) is placed against this pose: if `TABLE_VIEW` changes, tell
the lead.**

`--extra=--rail=S` renders any point of the walk with the walker where he then is;
`--extra=--rail=1 --extra=--stage-blend=B` any point of the glide into the table stage.

## 2. The rail (stage "walk")
The pose is a function of where the walker is, never of time.

1. **Progress** `progress_of(p)`: his position projected on the line from `K.WALKER` to
   `GOAL` = (-3.2, 0, -43.85), the near-left foot of the dais, clamped to 0..1. `GOAL` is
   where holding "forward" from the start takes him (forward follows the turning camera).
2. **Frame guard** `guarded_progress(p)`: the rail turns toward the table, so if he walks off
   to the stairs or the slot machines it would lose him. The progress is held back to where
   he still sits inside the frame: the solution s of `s = progress * smoothstep(framing(s))`,
   by bisection. `framing` is 1 when he is at least `GUARD_FREE` px inside the frame (300
   left / right, 60 under his feet, 80 over his hat) and 0 at `GUARD_HOLD` (120 / 15 / 20). On
   his normal way to the table the guard is idle.
3. **Smoothing in time**: a critically damped spring pulls the camera's progress `s_cam`
   toward that target (`FOLLOW_W` = 2.4 1/s, so the camera lags about 0.8 s). It is the exact
   closed form, so it does not depend on the frame rate, and it smooths ONE number: the camera
   never leaves the rail, it cannot cut corners or wobble.
4. **Ease** `ease_s(s)` = (3 - k) s² + (k - 2) s³ with k = `END_SLOPE` = 0.5: slope 0 at the
   start (the first steps still show the entry frame), slope 0.5 at the end (the camera still
   trails him as he arrives; with a full ease-out it ran ahead and he dropped out of the frame
   bottom).
5. **Pose** `pose_at(e)`: natural cubic splines (C2) through the knots `RAIL`, one row per
   knot: `[e, x, y, z, pitch, focal, uT, vT]`. What is NOT keyed: yaw and principal point.
   The optical axis always points at the hall's axis through the table (yaw = look-at), and
   the principal point is solved so that the center of the table top (`TABLE`, from kit.gd)
   lands on the frame pixel (uT, vT). So the dais, the table and the chandelier stay symmetric
   and unskewed all the way, and `uT, vT` are the composition handles: "where is the table in
   the frame". e <= 0 returns `POSES.entry` exactly; the first knot is rebuilt from the entry
   pose and `TABLE` when the splines are solved, so the start is seamless even when the table
   anchor in kit.gd moves (it did: 1.3 -> 1.45 m).

Mouse parallax (`PARALLAX` from scene.gd) slides the camera in its own image plane. F1 / F2
compare return to the exact entry pose. Shots are exact (no smoothing, no parallax); a shot
with `--player-test` or `--sit` runs the springs as the game does. There is no zoom.

### Tuning
Render `python casino/tools/rail_sheet.py` after every change: frames at s = 0, 0.25, 0.5,
0.75, 1, a plan of the rail and a check of the envelope of DESIGN.md section 4. What I held
on to while tuning the knots:
- the table grows monotonically (53 px per m at the entry, 82 at the end), the focal length
  only shortens, the view only turns right, the camera only rises;
- the distance camera to walker shrinks monotonically from 27 m to 10 m and his feet never
  sink below row 872 of 941 (z roughly linear in e does that, together with `END_SLOPE`);
- the path bulges left to x -5 and comes back to x -4: the right-hand curve. Its end at
  x -4 is what puts the arch behind the table; at x -5 the right pier stood behind it;
- the end's uT = 960 keeps the bright right wall out of the frame.
Envelope of the walk stage: x -5.0..0, y 3.1..5.2, z 0..-34, yaw 0..15.1, pitch 0..3.

Checked on a scripted walk through the live spring (forward 5 s, wait, back 3 s, wait, run
5 s, wait; `--rail-log=all`): the camera reverses exactly twice (the two scripted turns), and
the largest change of speed from one frame to the next is under 2 % of the top speed for
position, yaw and focal length: no steps.

## 3. The table stage (DESIGN.md section 10)
- The rig is in group `"casino_camera"`. `set_stage("table")` / `set_stage("walk")`.
- **`stage_b` is public: 0 = walk (the rail), 1 = table.** seat.gd and foreground.gd read it.
  (`stage_a` beside it is the first of the two springs, not for others.)
- The glide: the keyed values of the rail's current point and of `TABLE_VIEW`
  `[x, y, z, pitch, focal, uT, vT]` are blended by `stage_b` (focal length in log space), yaw
  and principal point follow as on the rail, so the table center crosses the frame in a
  straight line. `stage_b` follows the stage through two critically damped springs in a row
  (`STAGE_W` = 3.4 1/s): no jolt at the start, no overshoot, reversible at any moment.
  Measured with `--rail=1 --sit --rail-log=all`: 5 % after 0.3 s, 50 % after 1.0 s, 95 % after
  2.2 s, 99 % after 2.9 s; largest frame-to-frame change of speed 3-4 % of the top speed.
- The mouse parallax shrinks to 15 % in the table stage (`STAGE_PARALLAX`): the view is for
  playing cards.
- **Mood.** With `stage_b` two layers fade in (and out again on "walk"): a dark wash lying on
  the platform, its steps and the floor around the dais (world space, 2 cm above them, under
  chairs and players, so table, cards and people keep their light), and a soft dark frame
  around the table in screen space on a canvas layer under the post filter. Constants
  `MOOD_*`. `python casino/tools/rail_mood.py` compares the 8 x 5 mean-luma grid with
  `casino/reference/concept_table.png`: mean 0.137 against 0.133, median 0.104 against 0.107,
  95th percentile 0.280 against 0.302 (without the mood: 0.276 / 0.250 / 0.550). The one cell
  group that differs is the concept's chandelier (top center, 0.30 there, 0.11 here).
- Debug: `--pose=table`, `--stage=table`, `--stage-blend=B`, `--no-mood`.

### What the second concept asks for and the hall cannot give (posted as camera_07)
- **Foreground.** The staircase cannot frame a look-down close-up. Its rails near the table
  are 1.3 to 2.5 m high (4.1 to 4.6 m only at the very top, 14 m from the table); a sight
  line that looks 20 degrees or more down onto the felt passes 3 to 4 m above them, and a
  lens long enough to make the table half the frame only sees about 7 degrees up and down.
  A rail gets into the frame only from a camera about 0.3 m above it: then the table is seen
  at 5 to 13 degrees, a third of the frame wide, and the detective from the side
  (candidates B and C on the sheet). The arch's left pier is the only tall dark mass that can
  be brought to the left edge (candidate D), 22 m behind the table. Hence the stage
  foreground the user approved (left owner, `casino/actors/foreground.gd`).
- **Chandelier.** Its lowest tier hangs 3.45 m above the felt. At any pose where the table
  spans half the frame that is 0.7 to 0.9 table widths above the table's center: outside a
  16:9 frame. It shows only if the table is 40 % of the frame or less and sits at the bottom.
  What is left of it in the table frame is its warm haze.

## 4. Edits outside my files
- `scripts/actors/player.gd`, 5 lines in `_physics_process`: if the current camera carries
  the meta `walk_yaw`, the input vector is rotated by the camera's yaw. Only the casino's
  rail sets that meta, so every other scene (also with `--cam`) behaves exactly as before
  (checked: city and interior scripted walks unchanged).
- `docs/SCENES.md`: the casino row, the `CAMERA_RIG` row, the section on the rail camera.
- `scripts/main.gd`: nothing (the `CAMERA_RIG` hook was already there).
- At run time only: the rail sets the meta `walk_yaw` on the main camera; the reflection
  takes render layer 19 out of the main camera's cull mask and moves floor paint to layer 20
  (see below). No file of another owner is changed.

## 5. The mirrored floor
`casino/actors/reflection.gd` (its header has the details).
- Two mirror cameras (the main camera reflected about y = 0, the same off-axis lens, 1.3 x
  overscan) render the shared world at half size: the color, and the height above the floor of
  every mirrored point (a screen quad turns the depth buffer into height). The floor and the
  backstop slab are culled from below, so the cameras see through them.
- Two small 2D passes: one keeps only the amber lights (per texel, with their height), one
  smears them vertically. The smear grows with the height of the light (45 px per m, up to
  300 px): a lantern gives a short streak, the chandelier the long center column. It is
  longer toward the light's foot than toward the viewer.
- Two gloss layers 8 mm above the floor (above the inlay at 4 mm) sample these in screen
  space: `mirror` (mix: the crisp reflection, fading with the height of the mirrored thing,
  so a figure's reflection is strongest at the feet) and `streaks` (add).
- They draw after the overlays and glows (render priority 3 and 4), so the detective's dark
  reflection cuts into the warm pool under him.
- Lit things within 1.4 m of the floor (stair nosings, the lit edges of the dais) do not
  count as lamps; they only mirror crisply and dimly. That is what brought the floor under
  the stair foot down (left owner's note): #5c3e2f now against #835338 before and the
  concept's #4b3b31 at entry pixel (435, 665).
- Floor of the entry frame (rows below 650), concept against game: mean luma 0.169 / 0.171,
  median 0.138 / 0.133, 95th percentile 0.379 / 0.354, amber share 0.104 / 0.143.
- Paint that lies on the floor (overlay / glow triangles entirely below y 0.06: the warm pool
  in stairs.gd) is double sided and would be mirrored from below. At setup those triangles
  are moved into meshes on a layer the mirror does not see, and so is every region mesh that
  lies below 6 cm as a whole (a painted shadow in a custom buffer, for instance). Keep floor
  paint below 6 cm and it needs no further care. Paint made outside the regions (by an
  actor) needs `layers = 1 << 19` on its MeshInstance3D, as the mood wash has.
- The mirror cameras have their own Environment, so `--gap-color` never shows in the floor.
- Knobs: `PARAMS` in the file; try values with `--extra=--refl=key:value,...`. Raw images:
  `--extra=--reflection-debug=mirror|height|streaks`. Off: `--extra=--no-reflection`.

## 6. Posted frames
`screenshots/casino/camera_01.png` .. `camera_10.png`; the last ones: `camera_07` (table stage
candidates against concept 2, with the paint-over of the foreground), `camera_08` (the mood,
with the 8 x 5 luma grids), `camera_09` (the glide into the table stage), `camera_10` (the
rail, final). `camera_rail_move.gif`: the first move as an animation (61 frames at equal
steps of the walker's progress, half size; the walker is placed on his straight line, the
camera exactly where the rail puts it, no time smoothing).

## 7. Hole tests
- `python tools/holes.py --scene casino`: 0 px (9 offsets around the entry pose).
- `python casino/tools/rail_holes.py`: 9 steps of the rail and 4 of the glide into the table
  stage, each at rest and at the 4 corners of the parallax: 0 px over 65 poses (with the mood).
- `python casino/tools/rail_holes.py --backstop --rest-only` lists what ONLY the backstop
  shell covers. Table stage and its glide: nothing. Walk stage: one opening at the far end
  of the left bay, at floor level under the gallery, between the bay's back wall and the
  arch wall's left pier (the lighter far zone shows there with the backstop behind it):

  | frame | px | box |
  |---|---|---|
  | `--rail=0.25` | 14 | u 660..664, v 500..503 |
  | `--rail=0.375` | 339 | u 614..625, v 457..494 |
  | `--rail=0.5` | 752 | u 523..558, v 434..470 |
  | `--rail=0.625` | 1336 | u 435..480, v 385..425 |
  | `--rail=0.75` | 920 | u 389..419, v 322..366 |

## 8. Open problems
- The streaks are real reflections, so they do not match the concept streak by streak: the
  left third of the entry floor has more amber than the concept (the tall wall strips mirror
  too), and the center column is weaker in its upper half (in the concept it is brightest
  right under the dais; physically the chandelier's mirror image lies at the frame bottom).
  `h_light`, `streak_gain`, `streak_len` trade these against each other.
- Only the plane y = 0 mirrors. The dais top and the stair treads do not.
- Cost: two extra half-size renders of the hall plus the smear (about 350 taps per pixel of a
  quarter-size image). Fine here; if the Mac struggles, lower `streak_len_max` first.
- The table rim is brighter than in the second concept (#704529 with the mood against
  #352821 at its near edge); the mood leaves the table alone on purpose. Centerpiece owner's
  call.
- `b.glow` cards face the entry camera, so from `end` the haze cards above the table read as
  slanted soft patches left of the chandelier (centerpiece).
- At s = 0 the walker can walk toward the camera and out of the bottom of the entry frame
  (the floor is visible from d 16.4); a collider near d 18 would stop that (nav). The frame
  guard keeps the entry frame in that case, it cannot follow him there.
- Not tested in a live window (agents may only render through tools/shot.py): the mouse
  parallax follow, F1 / F2 compare and keyboard walking. Their code paths are exercised in
  shots only through `--par`, `--player-test` and `--sit`.
