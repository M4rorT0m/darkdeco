# Arch notes (owner: arch)

Files: `casino/regions/arch.gd`, `casino/regions/outside.gd`. Nothing else touched.
Scratch renders: `screenshots/casino_work/arch/`. Posted frames: `screenshots/casino/arch_NN.png`.

## What is built

### The arch wall (`arch.gd`, d 63.5 = `K.D_ARCH`)
- Wall x -9.26 .. 9.2 (left end at column 689, so the left bay's glazing shows to u 688 and
  the left owner's closing pier at d 63.7 covers the seam; right end 1 m past u 1400), up to
  y 32, 1.6 m thick (back face d 65.1),
  closed (front, back, ends, inner face).
- The arch is TRACED from the concept, not a semicircle: the concept's arch is flattened and
  not symmetric. Each edge is two superellipse quarters meeting at the crown column u 1072
  (x +0.10), fitted by least squares to about 45 edge points per curve (residual < 1.6 px):

  | edge | left jamb u / x | right jamb u / x | apex v / y | spring L v, n | spring R v, n |
  |---|---|---|---|---|---|
  | outer | 792 / -6.73 | 1351 / +6.90 | -41.9 / 15.09 | 168.6, 1.84 | 178.6, 2.58 |
  | inner | 820 / -6.05 | 1329.5 / +6.38 | -3.3 / 14.15 | 188.7, 1.92 | 227.0, 2.77 |

  (DESIGN.md says "semicircle, spring y 7.3": the real springs are near y 9.5..10, the inner
  apex is at the frame's top edge, the outer one 42 px above it.)
- The arch band (outer..inner) is a proud prism (0.12 m, front at d 63.38). It runs down both
  jambs to the plinths (v 508 left, v 506 right) and its color turns from cool stone to amber
  there: those ARE the two tall light strips of the concept. The left haunch is warm brown
  (it catches the chandelier), the right one gray, as sampled.
- Inner face (the wall's thickness): one dark tone (#111a20 .. #141d24). At the entry it shows
  as a 6 px strip inside the left jamb and a 6 px strip inside the right jamb.
- Pilasters proud 0.35 m: left u 742..767 floor to top; right u 1392..1417 (mostly behind the
  right owner's pier) from a pedestal + lit cap (v 506..512) up to v 115.
- Plinths (real boxes in front of the wall, 1.69 m tall): a lit block under each amber strip
  (it steps 0.3 m into the opening, as the concept shows) and a dark block beside it.
- The tall amber window strips high on the right: A u 1368..1379 (3 panes in frame), B u
  1389..1397 (2 panes), stacked panes that continue above the frame, dimmer the higher.

### The far zone (`arch.gd`), flat layers in real depth
| layer | depth | what |
|---|---|---|
| far wall | 143.5 | x -20.9 .. 52, y 0..34: bays with a tall pointed window (a real hole onto the city), a balcony, a lower opening (lit niche 1.2 m deep) |
| balconies | 141.0..143.5 | slab 0.3 m, railing 0.9 m (light top rail, dark posts every 0.44 m) |
| pilaster clusters | 143.2 | u 929..957 and u 1199..1229: one proud pier each, two dark grooves, an amber slit window |
| central recess | 143.5..165 | x -6.1 .. 7.2, side faces + back wall at d 165 (lighter: haze), warm haze baked in |
| far floor | 65.1..165 | x -22 .. 52, y 0.006 (above floor.gd's slab and inlay, under the reflection gloss) |

- Right bay (the concept's): window center x 13.52, 3.09 m wide, sill = balcony floor y 6.65,
  spring y 18.0, apex y 21.4; balcony x 10.0 .. 17.0, floor y 6.65 (the pinned figure at
  (13.0, 6.65, -141.8) stands 0.8 m behind the rail); lower opening 3.09 m wide, head at
  y 4.31 (v 428) with chamfered corners.
- The same bay repeats at x 22.5, 31.5, 40.5 (hidden behind the right pier at the entry; the
  rail camera sees them through the arch from the left).
- Left bay: window u 867..892 (x -11.09 .. -9.71), spring y 16.9, apex y 18.55; balcony
  x -12.0 .. -8.6, floor y 5.76; small pointed opening u 878..890, apex y 2.82; a slightly
  lighter pointed surround (u 847..906) as in the concept.
- The far windows carry a dark glass tint (alpha 0.95 at the apex, 0 at the sill): the concept's
  far windows are dark at the head and hazy-light low down, while the same sky is light in the
  left bay's big window.
- Warm grey-brown haze behind the chandelier (lead's note, concept #534237 at u 1068,
  v 440..500): baked into the recess's own surface colors (back wall, side faces, clusters,
  far floor), no overlay. Share = 0.9 * gauss(x / 5.4 m) * height profile (1 at the floor,
  0.8 at y 3.7, 0.38 at y 6.3, 0 from y 12.6), see `WARM*` in arch.gd. Cool slate at the sides.

### The city (`outside.gd`)
- Haze backdrop at d 412 (x -109.5 .. 89.5, y 0..80) plus the same haze on both sides
  (x = -109.5 / 89.5, d 150..412) and as a lid at y 79.9, so windows seen at an angle never
  show the dark shell (at `mid` the camera looks up through the left bay's window past y 80).
- Four layers of flat tower silhouettes at d 270 / 315 / 360 / 400 (setback crowns, needles),
  lighter and more teal with depth, each dissolving into the haze toward its foot. No red.
- The towers the concept shows are traced (`HEROES`): the tall spire in the left bay's window
  (tip at (616, 8), d 300) with its warm slits, two pyramid-crowned neighbours, a block, and
  the spire in the right far window (tip (1306, 296), d 330).
- Behind the left bay's window (x / d < about -0.11) the skyline is tall and dense with high
  haze; everywhere else it is low (tops about v 290+ at the entry), as the far windows show.
- These towers are "toy scale" (3..6 m wide, up to 55 m) because the brief puts them at
  d 260..400; as silhouettes behind glass that is what the concept shows.

## Deviations from the concept, and why
1. **Balcony rails and window transoms are horizontal.** The concept tilts them (about 10 px
   over 75 px), which in consistent 3D needs side walls almost parallel to the hall's axis:
   then the "slit" windows would be about 10 m wide in reality and the pinned figure would
   stand outside its own rail. Frontal far walls keep the slits slits and the human scale.
2. **The far zone is not mirror-symmetric** (left window narrow at x -10.4, right one wide at
   x 13.5; left balcony 0.9 m lower): each side follows the concept. Only the entry sees both.
3. **The lower openings are niches with a lit back**, not see-through arches (flat teal, like
   the concept). Their reflection below the floor line comes from the mirrored floor.
4. **A dark inner face inside the arch band** (6 px each side at the entry): the concept shows
   none; the brief asks for real wall thickness.
5. **Strip B** (top right) is a clean two-pane strip; the concept's has a diagonal smear.
6. **No haze sheet or glow overlay of mine.** A first version had a warm alpha sheet in the
   air behind the dais, a second one a glow painted over the back wall; both slid away from the
   chandelier by parallax. The warm tone is now in the recess surfaces' own colors.

## Things in files I do not own
- **centerpiece.gd, the cone of haze**: early on it was wider than the concept's at mid
  height; as of the last render (with the baked haze) cone + walls match the concept within a
  few units off the axis ((990, 440) #3c3734 vs #343435, (970, 480) #373636 vs #353637).
- **floor.gd** ends at d 70 in the hall's dark tone; the concept's floor behind the arch is
  already hazy-light. My far floor therefore starts at the back of the arch wall (d 65.1) at
  y 0.006 and fades in from the hall floor's tone, covering floor.gd's last 5 m. If floor.gd's
  inlay height (0.004) or the gloss height (0.008, reflection.gd) change, `Y_FLOOR` must stay
  between them.
- **left_wall.gd**: the big window is a plain hole onto my city, with no glass tint (an
  earlier dark sample of the traced tower there was one of its mullions, since removed). It
  sits in the glazed side wall x -20.6 (glazing d 108..140.9, wall solid to d 150). My far
  wall closes against that wall at x -20.9 and must not go further left: beyond about x -20.95
  at d 143.5 it would show through the glazing's far end. The far floor runs under it to x -22.
  This closed the floor-level opening under the gallery that the rail hole test found.
- **DESIGN.md section 3** calls the arch a semicircle with spring y 7.3 (so does calib.gd's
  marker); the concept's arch is flatter (see the table above).
- The `mid` / `end` presets moved during the work (camera owner); checked against the rail
  as of the last render.

## Checks
- No script errors or warnings from `arch.gd` / `outside.gd`.
- `python tools/holes.py --scene casino`: 0 hole px over 9 offsets.
- `python casino/tools/rail_holes.py --backstop --rest-only`: 0 px of bare backstop over 13
  poses (9 rail steps, 4 table-stage steps).

## Still missing / could be better
- The inset panel on the left plinth's face and the faint mullion pattern of the far windows
  (the concept hints at more bars) are left out.
- The far windows have no reveal (the far wall is one face); at 100+ m it does not read.
- Tower silhouettes in the far windows only loosely follow the concept (one traced spire).
