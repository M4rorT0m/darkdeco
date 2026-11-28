# Centerpiece: notes

File: `casino/regions/centerpiece.gd` (the only file I touched besides this one).
Everything sits on the axis x = 0 at `K.D_DAIS`; all colors are final, no engine lights.
Last posted frames: `screenshots/casino/centerpiece_25.png` (close stand-in pose, chips
detailed), `_26` (tighter view of the chips); `_23` is the last entry frame.

## Interface for the seat owner (DESIGN.md section 10)
- `const CHAIRS`: ten angles in degrees around the table (0 = +x, 90 = toward the entry
  camera): 27, 53, 127, 153 on the near side, 205, 226, 244.4, 270, 295.6, 324.4 beyond it.
- `const PLAYER_CHAIR := 2`: the near chair at 127 deg, the one nearest the line from the table
  to where the detective arrives. Origin about (-1.42, 0.6, -47.36). My static build skips
  this chair and its painted shadow on the platform.
- `static func chair_xform(i: int) -> Transform3D`: origin = the middle of the seat ON THE
  PLATFORM (y `K.DAIS_TOP`); local -Z looks at the table, +X is the sitter's right, +Y up.
- `static func build_chair(b, lit: float = -1.0) -> void`: one chair in local space in that
  frame. `build_chair(b)` gives the detective's chair as it looks in place. Colors are final
  and every face has its own normal, so the builder needs no `K.begin`.
- Chair sizes: 46 cm wide; seat top 0.48 above the platform, seat from -0.24 to +0.24 along
  local Z; the back behind it at +0.24..+0.36, top 1.04. In place, the seat's front edge is
  6 cm outside the table's edge.
- `const HANDS := [0, 3, 5, 7, 8]`: the seats that have a dealt hand on the felt besides the
  detective's. That is where the five seated players belong, and the only seats with chips.
  `const GLASSES := [0, 3, 5, 8]`.
- Heights: the felt is at `FELT_Y` = `K.TABLE_TOP` - 0.045 (1.405); the crown of the padded
  rail is at `K.TABLE_TOP` + 0.04 (1.49), 26 cm wide. Forearms rest on the rail, cards and
  chips lie on the felt.

## What is built
- **Dais.** Four round steps on `K.DAIS_R` (0.15 m each, platform at y 0.6), 160 segments.
  Risers cool slate, treads a little lighter, a 3 cm amber nosing strip on each riser's top
  edge at the lit middle of the front.
- **Platform.** A radial pool: bright amber to r 2.0, brown by r 3.0, up to the amber inlay
  ring (r 4.05..4.21); outside the ring cool slate. On the axis in front of the table the
  light runs on softly to the platform's edge (`_tongue`).
- **Table.** Oval 4.12 x 3.0 m on a wide dark drum base (half axes 1.2 x 0.86, 16 faint panel
  lines). A raised padded rail, 26 cm wide and 8.5 cm above the felt: a darker crown, lit
  outer and inner walls. The felt is the second concept's oxblood (`FELT`, a little lighter
  under the lamp) with a thin inlay line at 78 % of the way out.
  From the entry camera (2 deg above the top) the rail hides the felt completely, so the
  table is still concept 1's warm lit oval there; the red appears as the camera rises along
  the rail.
- **Table dressing** (sizes about 1.5 x life, like the table): five face-up community cards
  in a row that faces the detective's seat (cream cards, one to three pips as small diamonds,
  a mark in two corners, red or dark); a deck beside them; five loose chips of the pot on his
  side; at the `HANDS` seats two to four stacks of chips; two face-down cards (cream edge,
  red back) at the `HANDS` seats and at his; four whisky glasses
  (a short prism, amber below, paler above), each on the side away from his place. His place
  is clear except for his two cards, and the four seats where nobody sits have nothing.
  A chip is a twelve-sided prism, 7.2 cm across: six of its sides in a contrasting insert
  color, a thin dark line under each chip of a stack, and on the top chip the inserts running
  on over the rim plus a thin inner ring. Four kinds with clear value steps (`CHIPS`:
  near-black, oxblood, cream, amber). No bevels, no text.
- **Chairs.** Ten as in the concept, nine built here: four legs 0.30 m, a thick seat block,
  a solid back to 1.04 m, slightly tapered and leaning, its top 6 cm drawn in to read rounded.
  Near-black outside, a dim warm inside, thin warm edges.
- **Chandelier.** Unchanged from pass 2 (concept 1): four nested drums with rounded lit
  undersides and ribs, a hexagonal glass stem with dark rods.
- **Painted light.** The cone of haze: two alpha sheets filled from tables traced from concept
  1 against the background with the mirror on (unchanged from pass 2). Flat dark ovals under
  the nine static chairs.

## Checked
- Entry, table: the lit band of the rail is at v 534..542 against the concept's 536..544,
  about `#c98243` in the middle of the band against the concept's `#f4ac5e`: warm, but a step
  dimmer than painted (the crown and the felt must stay dark for the close view).
- Entry, platform and steps on the axis: table foot v 586; platform edge and tread lines at
  v 598 / 608 / 618 / 628 against the concept's 596 / 606 / 616 / 626.
- Entry, cone: within a few levels of the concept from v 268 to v 480; (990, 400) `#2d3032`
  against `#2a2f33`.
- Entry, my area (u 740..1400, v 100..660): mean / median `#353230` / `#242b2e` against the
  concept's `#363431` / `#242b2f`.
- Close stand-in pose `--pose=-6.2,5.6,-42.6,52,0,2000,836,-560` (behind the detective's
  seat, looking down by lens shift): the table fills the middle of the frame; cards, chips and
  glasses read. `--pose=mid`, `--pose=end`: no missing faces.
- `python tools/holes.py --scene casino`: 0 hole px over 9 offsets (run with the rail and the
  dressing in; the last change after it only lowered the felt by 4.5 cm and brightened the
  rail's walls).

## Where it deviates from the concepts, and why
- **Entry, table band a step dimmer than concept 1** (see Checked).
- **The detective's chair is missing from every frame** until `actors/seat.gd` builds it.
- **Cards carry shapes, not ranks.** Pips and corner marks are small squares; no text.
- **The chandelier's undersides are bowls,** not flat discs seen from below (pass 2).
- **The amber on the steps and in front of the table is baked,** not a reflection.
- **A brighter band behind the table at the entry** (about u 1040..1096, v 500..530): it
  appears only with the mirror and the chandelier both on, so it is the mirror's streak of
  the chandelier on the far floor, added on top of the haze.

## Still missing / could be better
- The close view was only checked from stand-in poses; the real `table` pose may want the
  board nearer the detective or larger cards (`CARD_W`, `CARD_L`).
- The haze tables are calibrated against the background as it was in pass 2. If the wall
  behind the table changes a lot, trace them again: median the concept and the background
  render (centerpiece hidden, mirror on) at each (x, y) of the sheet, average left and right,
  solve the opacity of the row's haze color in linear light, cap it at 0.82 (0.6 near the
  table). The script was a scratch file and is not in the repo.

## Things in files I do not own
- **reflection.gd (camera):** the streak of the chandelier on the far floor behind the dais.
- **calib.gd / nav.gd:** the calib ring still draws the table top at `K.TABLE_TOP` with half
  width 1.1. A collider for the table needs half axes 2.06 x 1.5; the chairs reach to about
  2.75 x 2.2.
- **camera_rail.gd:** `TABLE` (the point the rail frames) is the pinned table top; the felt is
  4.5 cm below it, the rail's crown 4 cm above.
