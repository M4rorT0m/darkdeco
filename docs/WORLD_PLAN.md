# Dark Deco — World Plan (shared contract for all authors)

Goal: a Godot 4.7 3D scene whose fixed-camera screenshot is **indistinguishable** from
`reference/concept.jpg` (1672x941). Train moves, people walk, one person is player-controlled.

## Camera (fixed, calibrated, verified to the pixel)
* Camera at `CAM = (0, 5.2, 0)`, looking straight down **-Z**, no pitch/yaw/roll.
* Off-axis lens: vanishing point of depth lines = concept pixel **(U0, V0) = (530, 440)**;
  focal length **F = 1000 px** (concept frame). The horizon (eye level, y = 5.2) is row v = 440.
* **depth d** = distance in front of the camera (world z = -d).
* Pixel → world: `P(u, v, d) = ( (u-530)·d/1000 , 5.2 − (v−440)·d/1000 , −d )`
* World → pixel: `u = 530 + 1000·x/d`, `v = 440 − 1000·(y − 5.2)/d`
* 1 px at depth d = d/1000 meters.  Railings/thin bars ≈ 1–2 px in the concept.

All verticals stay vertical, the bridges stay horizontal, and all lines parallel to the
depth axis converge at (530, 440). Measured from the concept: the main walkway's railing
line and its wall-side floor edge converge there. So do the upper walkway rail and the
lower fascia of the walkway slab.
Where the concept's perspective is inconsistent, use **forced perspective**: author the
shape in pixel space at a chosen depth (`prism_px`, `loft_px`, `poly_px`, `box_px`) so it
lands on the concept pixels. Keep walkable things physically consistent (people walk on them).

## Levels and anchors (meters)
| thing | value |
|---|---|
| main walkway floor + left bridge deck top | **y = 0** |
| eye height above walkway | 5.2 |
| main walkway near-edge railing (rail top y = 1.05) | line **x = 14.77**, from d ≈ 17.0 (u≈1399, disappears behind right edge buildings) to d ≈ 61.3 (junction, u≈771) |
| main walkway wall-side floor edge | x ≈ 23.0 (varies with facade setbacks / shop) |
| left bridge deck | y = 0, near edge d = 57.8 (v=530), far edge d = 63.4 (v=522), x from ≈ -14.4 (hidden behind left building, u≈281) to ≈ 14.8 (meets the walkway) |
| left bridge slab bottom | y ≈ -1.45 (fascia v 530–555 at d 57.8) |
| left bridge railing top | y ≈ 1.2 at near edge (v ≈ 509), posts every ≈ 2.15 m (≈ 37 px) |
| walkway railing posts | every ≈ 2.15 m along depth |
| shop facade (frontal) | d ≈ 32.5, x ≈ 21.5 … 28.3, floor y = 0 at v ≈ 600 |
| train viaduct | d ≈ 98, deck top y ≈ 18.4 (v ≈ 305), x from ≈ -40 (behind left building) to ≈ +12 (behind right buildings, u ≈ 630) |
| train | ≈ 4.2 m tall (≈ 43 px), nose at u ≈ 418, headlight (428, 282), heading −x (left) |
| player walker (concept pose) | feet at concept px (1088, 590) → world (19.36, 0, −34.7), 1.8 m tall |
| NPC on left bridge | feet ≈ px (365, 527) → d ≈ 59.8, x ≈ −9.9, walking right |
| NPC on upper walkway | feet ≈ px (695, 480), ≈ 28 px tall |
| seated customer in shop | ≈ px (1335, 585), behind the shop glass (d ≈ 34–35) |

## Region ownership (one author per file — never edit another author's files)
Regions are built in this order (later regions draw on top only through depth — order does
not matter for opaque geometry): `sky, far_city, train_bridge, chasm, left_bridge,
left_building, right_upper, junction, walkway, shop, right_edge, nav`.

| author | files | screen area / elements (concept px) |
|---|---|---|
| **skyline** | `regions/sky.gd`, `regions/far_city.gd`, own shaders `shaders/sky*.gdshader` | red cloudy sky; distant art-deco skyline, spires, the big central tower (u 450–640), lit slits, everything ABOVE the train viaduct deck between u≈270 and u≈640 (v < ~300). Depth 150 … 6000. |
| **train** | `regions/train_bridge.gd`, `scripts/actors/train.gd` | viaduct (deck, rail, arches, piers) u 270–640, v 285–~520; the moving streamliner + lit windows + headlight; loops left. |
| **chasm** | `regions/chasm.gd` | the hazy canyon: everything seen BELOW the viaduct deck in the central gap that is not the viaduct, left bridge or junction: towers between the bridges (u 285–640, v 335–505) and the abyss below the left bridge (u 285–790, v 555–941) incl. tiny lit windows. Depth 65 … 1500, y down to −600. |
| **left** | `regions/left_bridge.gd`, `regions/left_building.gd` | left foreground building (u 0–285, full height, facets, 3 tall lit windows); the left bridge (deck, railing, arch + spandrels + piers, u 280–790, v 500–650). |
| **right_upper** | `regions/right_upper.gd` | the big right building mass above walkway level: u 628–1400, v 0 … down to the walkway's back edge, EXCEPT the shop facade and junction elements. Pilasters/fins, giant slanted cantilever (u 655–1000, v 105–315), upper windows (u 760–790 column, 825–840 / 305–355, 940–962 / 290–400), the wall between junction and shop (u 920–1185, v 300–560). Must occlude the viaduct's right end (u ≥ ~630). |
| **junction** | `regions/junction.gd` | the upper walkway (u 575–720, v 445–500) with its railing; the stairs (u 720–850, v 418–505) with handrails; the landing (u 840–915, v 418–440) with railing; the doorway alcove + wall lamp (u 860–920, v 355–500) and its light. |
| **walkway** | `regions/walkway.gd` | main walkway floor, railing, slab fascia; all supports/buttresses/arches beneath it (u 760–1400, v 500–941); the lit windows at the bottom (u 840–860 / 760–941, u 1055–1068 / 885–941). Floor light receptivity must be **1.0** (the shop author's lamps paint the warm pool). |
| **shop** | `regions/shop.gd`, `regions/right_edge.gd` | shop (awning, glass, warm interior, 2 hanging lamps, counter, door u 1195–1222), the gooseneck wall lamp (≈1150–1195, 448–478) and ALL warm light on the walkway near it (OmniLight/SpotLight); right foreground buildings u ≥ 1395, full height. |
| **people** | `scripts/actors/people.gd` (+ any `scripts/actors/person*.gd`, `npc*.gd`, `player*.gd`), `regions/nav.gd` | person model (dark silhouette, coat, fedora), walk cycle, 2 NPC walkers + seated customer + player controller (WASD/arrows, Shift run, camera-relative), invisible colliders for all walkable surfaces/railings in `regions/nav.gd`, NPC paths. |
| **lead** | everything in `scripts/` (except actors files above), `shaders/deco_*`, `shaders/fog*`, `shaders/postfx*`, `docs/`, `tools/` | framework, look, fog, final filter. Ask (in your report) instead of editing. |

Seams: where two authors meet (bridge↔walkway, walkway↔shop, right_upper↔junction,
viaduct↔right_upper), each author stops at the shared edge given above; overlap a little
in depth *behind* the other's surface rather than leaving gaps.
