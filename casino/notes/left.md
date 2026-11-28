# Casino, owner "left": notes

Files: `casino/regions/stairs.gd`, `casino/regions/left_wall.gd`. Area: everything left of
column u 700 of the entry frame, above the floor. Last posted frames:
`screenshots/casino/left_14.png` (entry), `left_13.png` (mid), `left_15.png` (the stairs seen
from behind and above, the check for the table stage).

## What the concept says under this lens (why the layout differs from DESIGN.md section 3)
DESIGN.md gave rough numbers: flight 23 degrees left of the axis rising into depth, landing
y 4 at d 58, a frontal wall at d 60. Measured with the casino lens, the concept says this:

- The first riser meets the floor on the line (310, 660) .. (665, 613). Those two floor
  points are d 38.3 and d 49.4: the foot is 11.7 m long and runs INTO depth, 17.4 degrees
  off the hall axis. So the flight climbs to the LEFT (72.6 degrees left of the axis) and
  the camera looks across it. That is also why the concept shows the far balustrade's inner
  face and the near balustrade's outer face.
- With that direction the far rail and the line of step ends give a real stair: 23 steps of
  0.152 x 0.2365 m (the "into depth" reading needs treads 0.77 m deep).
- Both plinths show two faces in the ratio of a square box turned with the stairs.
- The door wall stands square to the flight. On that plane the strips come out symmetric
  about the door (2.2 m and 4.4 m to each side, equal widths), which explains why the
  concept's right-hand strips are narrower than the left ones.
- The gallery in the far bay: its floor edge and rail run exactly through the vanishing
  point (1068, 450), so it is a gallery along a true side wall parallel to the axis.

## The stair frame (stairs.gd, also used by left_wall.gd)
`sp(r, w, y)`: r = meters up the flight, w = meters across it toward the camera, y = height.
Origin F0 = world (-7.664, 0, -49.448) = far end of the first riser, concept (665, 613).
Tread direction (x, depth) = (0.299, 0.954). `w_at(u, r)`, `r_at(u, w)`, `on_r(u, v, r)`
put a concept column or pixel on a plane of the frame.

## What is built, with sizes
Stairs (`stairs.gd`)
- Flight: 23 steps, rise 0.152, run 0.2365, landing y 3.496 from r 5.2 to the wall (r 6.2).
  Upper flight 6.16 m wide (w 0 .. 6.158). The lowest eight steps flare: near end from
  w 11.7 at the floor to the corner (r 1.858, w 6.358) = concept (397, 500).
  Each step: a slab back to the wall (solid flight), a painted riser face and a lit nosing
  band 0.045 m (0.057 on the lowest eight). Riser and nosing tones are color fields over
  entry-frame pixels sampled column by column (cool grey upper left, amber lower right).
- Far balustrade: 0.12 m thick at w 0 .. -0.12, rail top y = 0.914 + 0.6178 r up to r 5.2
  (y 4.13), then level to the wall. Starts behind the right plinth (r 0.6).
- Near balustrade: 0.2 m thick, outer face w 6.358, from the corner to the wall; rail top
  2.12 at the corner rising 0.6855 per m to r 5.45 (y 4.58), then level. Its outer face goes
  down to the floor (the big dark shape under the rail).
- Flare balustrade: 0.14 m thick, from (r 0, w 11.7) to the corner, rail top 1.23 .. 2.19,
  seven thin dark ribs on its inner face, lit top.
- Rails are the balustrades' own tops (a 2.5..3 cm cap): the lit line is the sloped top face.
  Measured on the last render against the concept's lines: near, far and flare rail all
  within 2 px.
- Left lantern: plinth 0.95 m square (r 0.05..1.0, w 11.6..12.55, world about (-11.8, -38.1)),
  body 1.57 high, slab to 1.76, base to 1.89, panes to 3.24, cap to 3.30; lantern 0.42 m.
- Right lantern: plinth 0.62 x 0.64 (front corner = F0, world about (-7.9, -49.9)), body
  1.293, slab to 1.464, base to 1.56, panes to 2.64, cap 2.69; lantern 0.32 m.
- Painted light: one tight halo per lantern (`b.glow`, radius 1.05 / 0.8 m); a soft warm
  wash on the floor where the detective stands (center (-5.0, -28.2), radii 2.0 x 11 m,
  y 0.016). His painted shadow exists in the code but is off (see "Open points").
- Closed from every side (checked from the head of the flight, from behind the far
  balustrade and from above the left lantern, for the table stage): step slabs, all three
  balustrades with their caps, landing, plinths; the lanterns carry panes on all four faces;
  each tread has a painted top, quieter than its lit edge.

Left wall (`left_wall.gd`)
- Recess plane r = 6.2 (17.4 degrees off the axis): from concept u -420 to u 513, that is
  world (-16.8, d 41.0) at u 0 to (-12.0, d 56.3) at u 513, y 0..32, with a closed back.
- Lighter faces 0.12 m proud at their concept columns: u 53..77, 103..128, 174..208,
  251..273, 280..382 (the door panel), 393..414, 446..465, 470..481. Each is one face with a
  vertical color ramp sampled from the concept; the lit strips are those ramps turning amber
  toward their lower end (ends at rows 364 / 380 / 401 / 408 / 411).
- Strip A (u 107..127.5): two lit pieces with a break, inside the second pilaster face.
- The low block at u 142..161 (top at row 134) that catches the strip's warm light.
- Door: u 289..370.5 (2.7 m wide), head y 6.1, sill = landing; flat dark leaf, lighter low
  down; a slim lit lintel, brightest at its middle.
- Sunburst: five blades traced from the concept (u 297..370, v 71..258, y 6.8..10.3), each
  on a dark outline a good px bigger, the middle blade in front.
- Low parapet at the left edge of the frame: d 34.6..34.9, x up to -11.9, 0.86 m high.
- Far bay: side wall x = -20.6 from d 80 to d 150. Gallery slab x -20.6..-18.1, y 6.5..6.9
  (covers the pinned feet (-19.4, 6.9, -104)); railing at x -18.1, top y 7.8, posts every
  5 m. Glazing = a real opening d 108..140.9 (concept u 572..688), y 6.9..32, with thin
  mullions at u 604, 627.5, 639.5, 666 and transoms at y 18.0 and 22.8. No glass, no tint.
  Under the gallery a tall arch (u 573..625, head row 403) and a slit (u 672..688) as flat
  hazy bays. A dark pier u 689..745 at d 63.7 closes the bay behind the arch wall.

## The table stage's foreground (`casino/actors/foreground.gd`, DESIGN.md section 10)
Posted: `screenshots/casino/left_18.png` (final frame beside concept 2), `left_19.png` (the
stage blend in steps). The first draft (`left_16.png`, `left_17.png`) also had three piers at
the left edge; the user had them removed, so the foreground is the balustrade alone.
- One stage flat, laid out in pixels of the table pose (camera (-4.2, 6.2, -41.2), heading
  28.9 degrees right) on a vertical plane square to its heading, 4.4 m in front of the camera;
  it stands on the floor (y 0).
  - A stair balustrade descending to the right at 38 degrees: its handrail's top edge enters
    at the left frame edge near row 470 and leaves the frame at the bottom near u 620.
    Handrail 0.15 x 0.11 m with a lit top, square 0.11 m balusters every 0.235 m, a stringer
    0.92 m below and a dark flank down to the floor.
  - Its upper end lies 900 px outside the left frame edge, so no end shows in the picture, at
    blend 1 or on the way in.
  - Clear of the felt, the board cards, every player, the detective (u 670..850) and his
    chair (u 680..830). Only the lower corner of the blue player's chair is behind it.
- How it appears: it slides along its plane from the left. Each frame the slide is solved in
  screen space from the rig's `stage_b` and rail pose, so its leading (lower right) end goes
  from 70 px outside the left frame edge (blend 0.38) to its place (blend 1, offset exactly
  0). Hidden below blend 0.38 and in the F1 / F2 compare views. It first shows in the frame a
  little after blend 0.5.
- Layer 20 (the mirror's cameras skip it): the floor's reflection is identical with and
  without it. Entry and `--rail=1` frames are pixel-identical with and without it.
- `--pose=table` shows it in place; `--no-foreground` leaves it out.
- Tones under the current mood: handrail top #5d2f24, handrail face #1c1819 (concept 2:
  #703629, #221e1f). If the mood changes, the C_* constants at the top of the file are the
  only thing to retune.

## Deviations from the concept, and why
1. Level edges slant less than in the concept (strip tops, lintel, transoms): the concept
   draws the left wall with a much wider lens than the dais. Real planes under this lens give
   the same direction of slant, about a third as strong.
2. The top of the flight is level at row 427; in the concept its left end climbs to row 410
   (the concept's stairs have their own horizon near row 538).
3. The treads' tops are edge-on from 3.1 m eye height (under 1 px). The lit nosing band
   stands for the concept's lit treads.
4. 23 steps of 0.152 m; the concept draws about 27 finer ones (0.13 m).
5. The far balustrade is lower (about 0.6 m over the nosing) and thinner than the near one,
   and the two lanterns differ in real size (panes 1.35 m and 1.08 m): both as drawn.
6. The door is not centered on the landing (it sits toward the far balustrade): it keeps its
   concept column with a 1 m landing in front.
7. The arch and slit under the gallery are flat painted bays on the side wall, 12.8 m and
   4 m long in real meters. Only people, steps, rails and doors are held to human scale.
8. No bar at u 616 in the big window: that dark line in the concept is the spire.

## Open points
- **The detective's shadow** (`stairs.gd`, `WALKER_SHADOW`) is switched off by the lead's
  decision: it was paint on the floor at K.WALKER and stayed there when he walked away. The
  player actor is to get a moving one. The code (shape, direction, its own draw-last buffer)
  is still in `_walker_shadow` as a reference.
- The warm wash on the floor is a 2 x 11 m ellipse; seen from high above it reads as a pool
  of light around the start spot. If the table stage shows that floor, it may need to fade.
- Stair colliders are not built (nav.gd is the right owner's). Footprint in plan: the foot
  line world (-11.16, -38.28) .. (-7.66, -49.45), the flight goes 6.2 m from it in direction
  (-0.954, -0.299); the upper part is 6.36 m wide measured from the far end.
- Not built: the window's rounded top left corner, the peaked lantern caps, the door's seam
  and handles.

## Things in files I do not own
- **arch.gd `X_L`** was -10.0 (column 659) and covered the last 29 px of the big window, the
  slit under the gallery and my closing pier. The arch owner has moved it; in the last entry
  render the glazing is free to u 688. My pier at d 63.7 covers the seam from u 689 to 745.
- **arch.md** says left_wall.gd has a glass tint that darkens the towers. It has none. With
  and without left_wall the towers render the same (`--only backstop,outside` against
  `--only backstop,outside,left_wall`: #243742 at (622, 200), #304651 at (612, 250)). The
  dark sample was my mullion at u 616 on the spire's axis, now removed.
- **reflection.gd**: its gloss layers have material priority 3 and 4, so they are drawn after
  the builder's overlays (priority 1) whatever the heights. Floor paint at y 0.012..0.02 does
  not cover the reflection. The shadow therefore uses its own buffer (the overlay shader,
  priority 6). The reflection of the lit steps right under the stair foot is about twice as
  bright as the concept's floor there (render #955f3f, concept #4b3b32 around (435, 665)).
- **DESIGN.md section 3** gives the left balcony figure as (584, 355); in the concept he
  stands at (616, 355). The gallery holds both; people.gd already uses column 616.

## Checks
- No script errors or warnings from my two files.
- `python tools/holes.py --scene casino`: 0 hole px over 9 offsets.
- `mid` and `end`: no missing faces or open backs (the far side of the stairs, the right
  lantern and the gallery are in view at `end`).
- Three free poses onto the stairs from the west and from above
  (`--pose=-13.8,7.5,-48.2,92,40,900,836,470`, `-9,7,-55,190,35,900,836,470`,
  `-14,7,-38,24,30,900,836,470`): nothing open.
- Nothing of mine is below y 0.
