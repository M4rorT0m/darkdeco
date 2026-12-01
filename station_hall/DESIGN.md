# Station hall (interior of scene "station"): design notes

The inside of STATION WEST, the station hall at the foot of the MERIDIAN department store
(scene `station`), at true human scale and walkable. `--scene=station_hall`. Config:
`station_hall/scene.gd`. Built in the casino's manner: a scene-local kit
(`regions/kit.gd`), painted light only, a mirrored floor, a rail camera.

## 1. Coordinates and lens
- Station axes as in `station/plan.gd`: x east, d north, **world z = -d**. **y = 0 is the
  platform top**; the track deck is at y -1.1. `plan.gd` copies the station's hall numbers
  (hall x +-36, colonnade front d -51.5, glass wall d 22, tunnels 28 m wide) and adds the
  scene's own (bridge, stair, fittings).
- Lens: frame 1672 x 941, focal **F 1000 px** at the entry, lens shift with the principal point
  at (620, 540). The camera never rolls or pitches (pitch 0: verticals stay vertical); the
  shift puts the horizon at row 540 so the glass wall and the ceiling fill the upper frame.
- Entry pose: camera (34.5, 4.4, 32.0), i.e. d -32 at the south-east corner of the south
  platform, eye 4.4 m, yaw -62 (looking west-north-west).

## 2. Rail camera (`camera_rail.gd`, the casino's model)
The walker's progress s along START (26, d -23) -> GOAL (-15, d -26, the MERIDIAN stair's
foot) drives a frame guard, a critically damped spring and an ease, then natural cubic splines
through the knots:

| e | cam x, y, z | yaw | f | pp |
|---|---|---|---|---|
| 0.00 | 34.5, 4.4, 32.0 | -62 | 1000 | 620, 540 |
| 0.40 | 24.0, 4.4, 30.5 | -70 | 980 | 660, 530 |
| 0.75 | 12.0, 4.5, 27.0 | -83 | 940 | 760, 515 |
| 1.00 | 3.0, 4.6, 24.0 | -95 | 900 | 860, 500 |

The view only turns left, from glass wall + footbridge (entry) to the stair square on (end).
Envelope checked by `tools/rail_sheet.py`. Off the rail line (bridge, north platform) the
camera keeps following the walker's projected progress; it does not frame the north platform
specially (see section 6).

## 3. Layout
| part | where (x, d) | notes |
|---|---|---|
| south platform | x -36..36, d -51.5..-6.2, y 0 | walkable, the player starts at (26, -23) |
| tracks | d -4 (south), d 4 (north), deck y -1.1 | trough, rails as thin light lines, tunnels to x +-130 |
| north platform | x -36..36, d 6.2..22 | walkable, under the glass wall |
| glass wall | d 22, mullions at x -24..24 step 12 | three tiers per bay, bright low, stone transoms |
| colonnade | d -51.5, five openings | parapet is the barrier, red sky through the openings |
| tunnel mouths | x +-36, d -14..14 | stepped portal rings, sky beyond |
| footbridge | deck x -2..1.6, d -11.6..11.6, y 7.2 | two flights along the platforms, feet at x 15 |
| MERIDIAN stair | d -32..-20, foot x -21, landing x -37..-47 at y 8 | lit doorway, small lit sign |
| clock + board | hung at x 10, d -17 (clock y 15.2, board y 9..12.2) | both from the ceiling on thin rods |
| kiosk | (14, -42), 6 x 3.6 m | warm window band on N and E faces, TICKETS |
| lanterns | (28,-15) (6,-15) (-14,-15) (-2,17.5) (-26,17.5) | on plinths, light on vertical faces only |
| benches | (24,-40) (0,-40) (-18,-40) (-14,18) | |

## 4. Decisions
- **The platform edge has no railing.** A real platform edge has none; it is a lighter painted
  strip (0.45 m, `floor.gd`) plus an invisible blocking wall (`nav.gd`) the walker cannot pass.
- Railings only on the real open edges: the platform ends inside the tunnel mouths (x +-36,
  between the portal leg and the platform edge), every open side of the footbridge deck and
  flights (solid stone parapets, joined at the corners, open only where flight meets deck),
  both sides of the MERIDIAN stair. The colonnade parapet is the barrier of the open front.
- Painted light only: the glass wall is a `b.window` shader face plus painted area light
  (`kit.gd srcs()`), the kiosk, door and lanterns the same. No engine lights, no fog.
- Amber only as light (glass, lamps, dial, dots, door); red only in the sky cards.
- People: the game's own rig only (`scripts/actors/person_rig.gd`), the player is the
  detective (casino cfg). Waiting, seated and two walking figures.
- Trains (`actors/train.gd`, `train2.gd`, adapters of `scripts/actors/train.gd`): one pulls in,
  stands and leaves on the north track (cycle: in 14 s, stand 24 s, out 12 s, gone 10 s), a
  second passes on the south track now and then (cycle 75 s). Paint darkened toward the stone.

## 5. Game args
`--train-x=X` pins the north train's head at x (shots), `--no-train`, `--train2-x=X` pins the
south train (e.g. -400 to keep it out), `--no-board-scroll`, plus the rail args
`--pose=entry|mid|end|8 numbers`, `--rail=S`, `--walker=x,z[,yaw]`, `--par=mx,my`,
`--rail-log`, `--rail-dump=N`, and the player's `--player-test=...`.

Tools (from the repo root): `python station_hall/tools/rail_sheet.py`,
`python station_hall/tools/rail_holes.py --no-table [--backstop]` (`--backstop` hides the
`shell` region), `python station_hall/tools/rail_poses.py`, `python station_hall/tools/post.py`.

## 6. Known gaps
- `tools/holes.py --scene station_hall` fails (it has no entry for this scene in its CONFIGS
  table, a shared file); the rail copy covers the camera's actual poses instead.
- When the walker is on the north platform the rail camera does not reframe; with the train
  standing he is hidden behind it.
- The rail's end frame (s = 1) is much blank wall; the red sky of the colonnade only shows as
  slivers at the frame's left.
