# Right notes (owner: right)

Files: `regions/right_wall.gd`, `regions/slots.gd`, `regions/floor.gd`, `regions/nav.gd`,
`actors/people.gd`. Last posted frame: `screenshots/casino/right_08.png` (entry), `right_06.png`
(mid), `right_07.png` (end). Hole test: 0 px over 9 offsets.

## What is built

### East wall (`right_wall.gd`)
The concept's vertical bands right of column 1400 (edges at u 1403 | 1426 | 1484 | 1556 | 1612)
are read as a row of deep piers along the wall, each farther one showing past the nearer one.
All inner faces lie in one plane `X_P = 8.1` (8.1 m at d 63.5 is column 1400), so a pier corner
at depth d sits at column 1068 + 8.1 * 2600 / d. Light bands are inner faces (-X), dark bands
are fronts (+Z).

| pier | depth | entry frame |
|---|---|---|
| P1 | 38.71 .. 43.16 | front = dark band 1612.., inner face = light band B 1556..1612 |
| P2 | 50.63 .. 58.83 | front = dark band 1484..1556, inner face = light band A 1426..1484 |
| P3 | 62.87 .. 64.6 | front = dark band 1403..1426; runs 1.1 m past the arch wall |
| P0 and three more | same size, every 11.7 m toward the camera | outside the entry frame |

- Built to y 32. Colors are vertical ramps sampled per band (within 1 to 2 levels of the
  concept at every sampled point).
- Between the piers the wall is set back to `X_BAY = 9.7`. From the entry camera, and over the
  whole hole-test drift, the bay walls stay hidden behind the nearer pier.
- Three tall amber window strips (0.42 m wide, y 2.3 .. 15.5, two dark transoms, a soft wash)
  stand in the bay walls at d 46.7, 48.8 and 62.2. They are not in the entry frame; they show
  once the camera has turned right (checked at `--rail=0.35`, `mid` and `end`).

### Slot machines (`slots.gd`)
- Three machines in a row, turned 50 deg from the camera toward the hall's center. Cabinet
  0.70 wide x 0.77 deep, 0.85 m apart along the row, 2.235 m to the top of the arch, 2.43 m
  with the finial.
- Front edge center of the concept's right machine: (7.11, d 37.9); the concept's left one is
  (6.56, d 38.55); the third is (6.02, d 39.2), at the hall end of the row.
- Each: plinth, base cabinet, shelf with a sloped deck, sloped front with the reel window,
  arched crown with a lit panel (barrel roof), lever with a round knob on the side the camera
  sees, finial. Flat tones sampled on the concept, one small tight halo per reel window.
- `Slots.frames()` / `Slots.lp()` give the machines' frames to nav and people.

### Floor (`floor.gd`)
- Slab y = 0 over x -45..40, z 5..-70; color by entry-frame row (#141d25 at the frame's bottom
  to #1e262c at d 40), darker toward the left and right of the view low in the frame.
- Far left bay floor (lead's request): x -45..-17.5, d 70..145, y 0, in the arch owner's far
  floor tone at its left edge (#242d33 toward #2a363d), fading in from the hall floor by d 77.
- Inlay at y 0.004, traced on the concept and unprojected to plan (x, d):
  - arc: ring segment of an oval around (-2.415, 14.07), half axes 4.70 x 10.55 outer and
    3.96 x 9.78 inner, from the ray B1 round to the frame's bottom
  - B1 (0.25 to 0.215 m wide, slightly bent, with a dark joint along its left edge):
    (-4.10, 16.4) (-3.79, 20.7) (-3.48, 24.6) (-3.0, 29.1) (-2.47, 34.2) (-2.21, 35.2)
  - B2 (-2.74, 23.6) to (-1.80, 35.2); L1 (-14.5, 18.3) to (-7.95, 41), 0.36 m, wider at the
    frame's edge; L2 (-10.3, 13.6) to (-6.5, 34), 0.6 to 0.4 m
  - R1 (2.74, 41.9) to (3.0, 34.5); R2 (4.17, 41.9) to (5.43, 33.9)
  - T: brass line in front of the dais at d 41.87, x -3.4..4.6; X: brass from (-2.21, 35.23)
    to (3.13, 34.52), then plain stone on to the bay wall; Y from (5.43, 33.9) to the bay wall
- The stone is #2e2d2d, dimmer toward the edges of the view; it turns warm grey-amber where
  light falls (`glow()`: under the chandelier around u 1065, in the lit middle of the hall, at
  the stairs' foot). No reflections and no vertical streaks are painted.

### People (`people.gd`), all the game's rig at scale 1.0
- Player: unchanged rig, gait and start. Per the lead's notes: coat #10191f, hat #0e1519,
  trousers #0b1115, skin #1b2127, hand #171d23, hair #0f151a, shirt #2b3138 (its collar was
  the pale fleck at the back of the neck). Shoes, sweater and tie are the city's.
- His shadow (`_make_shadow` / `_place_shadow`): one flat soft wedge on the floor that follows
  him, pointing away from the chandelier's foot (0, d 48.8). Length = 0.17 x his distance from
  it (3.8 m at the start: 187 px in the entry frame, from his feet (560, 750) to about
  (379, 798)), at most 4.2 m; opacity 0.78 at 14 m and more, gone inside 6.5 m, so it shortens
  and fades toward the dais. It has its own material (the overlay shader's look plus an
  opacity uniform) at render priority 6, lies at y 0.02, and sits on the gloss layer (20) so
  the mirror cameras do not see it.
- Gambler: at the third machine, feet (5.74, d 38.8), facing it, right arm up at the lever;
  he pulls it every 6 s; breathing.
- Left watcher: feet (-18.55, 6.9, -106.7). Right watcher: feet (13.0, 6.65, -141.8). Both
  face the table with their hands on the rail; breathing, a slow head turn.

### Colliders (`nav.gd`)
- Floor slab; near limit d 17.5; arch wall d 62.6 (front of its plinths); east piers x 8.1;
  west side x -12.6.
- Dais: one convex cone from `K.DAIS_R[0]` at y 0 to the last `K.DAIS_R` at `K.DAIS_TOP`
  (34 deg), so he walks up the steps. Table and chairs: an oval block 2.8 x 2.25.
- Slots: one box turned with the row; the gambler: a 0.5 m box.
- Staircase: a solid block in the left owner's stair frame (flight between its balustrades,
  the flare wedge, both lantern plinths) plus the door wall as the hall's west wall. The
  numbers are copied from `stairs.gd`, not preloaded.
- Scripted walks checked: forward onto the dais (ends at y 0.61 against the table block),
  right to the east piers (stops at x 7.82), left (stops at x -12.32), forward along the west
  side (stops at the left plinth, d 37.4).

## Where it deviates from the concept, and why
1. **Third slot machine and the gambler** are additions (the brief asks for them). They stand
   at the hall end of the row, in front of light band A (u 1440..1492), so the concept's two
   machines stay unobstructed.
2. **Wall bases.** With the piers at their true depths, the bands meet the floor at v 578
   (P3), 587..609 (band A), 609 (P2 front), 658 (P1), not at v 643..650 as the concept's
   bands seem to. In the concept the polished floor mirrors the bands down the frame; the
   mirror layer currently only carries dark things 2.4 m up, so the floor under the far
   piers is lighter than in the concept (about u 1403..1484, v 580..645).
3. **The arc is an oval in plan** (4.7 x 10.55 m), not a circle: a circle on the floor cannot
   give the concept's curve with this lens. It leaves the frame before the mid pose.
4. **The inlay lines are individual straight strips**, not one regular fan: the concept's
   rays do not share a center (they converge between d 58 and 90).
5. **Left watcher's column.** DESIGN.md lists his feet at (584, 355); the concept's figure
   stands at column 616. He is placed on column 616, 0.45 m behind the left owner's rail
   (x -18.1), which puts him at d 106.7 and his feet at row 357.
6. **Stairs are not climbable.** The rail camera turns away from them (at s = 1 they are left
   of the frame), so the flight is a solid block.

## Still missing / open
- Slot details: the concept's crown emblem and the buttons are simplified to a bar with a U
  and four dashes.
- The shadow points away from the chandelier only (the stair lanterns are not weighed in), so
  its angle is a little flatter than the concept's at the start, and it is shorter than the
  concept's (which runs on to about (300, 835)); the lead asked for about his own height.
- The warm lift on the inlay (`glow()`) is a smooth approximation of the concept's lit zones;
  it adds to the left owner's pool on the lines near the detective.

## Closed from above and from the west (for the table stage)
Checked with two free poses (`--pose=-3,9,-47,118,32,750,836,470` and
`--pose=-5,7,-30,62,20,800,836,470`): the slot machines show closed roofs, backs and sides; the
piers show fronts, inner faces and backs. Not built, because nothing inside the hall can see
them: the piers' outer (+X) ends beyond x 12, anything east of the bay wall plane x 9.7, and
the undersides of the machines.

## Files I do not own: things I noticed
- `DESIGN.md` section 3: the left balcony figure is at concept column 616, not 584.
- `--pose=mid`: a pale teal sliver at the top edge of the frame, u 806..898, v 0..5 (through
  the top of the arch). It is in the arch owner's area; I did not trace it.
- `casino/camera_rail.gd` failed to parse once during my first render (`ease()` with one
  argument, lines 115, 116, 258, 296); it was fixed a minute later.
