# Undercity (scene 3): design notes

The abandoned snowy street at the very bottom of the canyon, under centuries of city built on top (no sky, no tower tops; dead windows; old iron). Same world, camera, lens, characters and
look framework as the city (`docs/SCENES.md`). Key 3 in game, `--scene=undercity` for tools.

## Style rules (measured on reference/concept.jpg)
- Everything is a flat shape: camera-facing slabs at discrete depths, plus a few side faces that
  run toward the vanishing point (530, 440). No visible roofs or boxes and no modeled details. Snow on
  ledges is a 2-3 px light line. Drifts are flat angular wedges.
- "Black" is blue-slate `#0e151b`..`#11191f` (the concept has no pixel below luma 0.04).
- Layers: near (d 13-15) fog 0, nearly black. Tower feet (d 46-60) fog weight 0.45, still nearly
  black. Far crowns (d 125-900) are full fog, so they fade into the mist. Mist sheets between the
  layers fade upward, because the haze is lighter low down, as in the city's chasm.
- Windows (regions/deco.gd) sit in recessed vertical bays stacked up into the dark (Deco.bay_stack), never pasted on a flat face; all dead but one dim pair. Pairs are narrow: dark frame, 2-3 amber sections each brightening toward its bottom, never a grid. Far towers carry tiny stacked slits.
- Warm appears only as rare accents: one dim window pair, one flickering bulb, the sun shaft. No red, no sky.
- People: the city's rig and colors, about 50 px tall at d 36 (unfogged at their position).

## Layout (concept-frame px, d = depth m)
| layer | what | where |
|---|---|---|
| near.gd | left pier (u < 232, stepped base), right pier (u > 1440, teal side strip), window pairs, plain foreground wall top v 652 with a snow line (the user prefers it plain) | d 12.4-15 |
| street.gd | snow y = 0 (darker near the camera), curb at d 45.3, trodden track d 41-44, shade band under the wall | d 14.6-2900 |
| mid.gd | left tower u 130-384 (d 55-58), right mass split into 3 buildings R1 u 624-874 / R2 906-1300 / R3 1318-1470 with fins, slight variation only (a haze lift low on each face, one recessed panel a shade darker or lighter per building, a faint ledge line high up), the stepped portal of an old underpass, drifts, plinth snow lines | d 50-90 |
| mist.gd | 5 overlay sheets fading upward | d 47-800 |
| far.gd | 16 hand-placed towers in the gap in 6 depth layers (d 92-1250, haze weight grows with depth), lit side faces, fins, all rising out of the frame, rare far slits, 4 girder trusses | d 70-1300 |
| sky.gd | mist backdrop only; fog goes near-black high up | d 3000 |
| machine.gd | dead pump engine in the portal (flywheel, housing, gauge, pipes), near girder truss at d 30 (the 5 hanging chains are actors/chains.gd: slow pendulums in a draught, about +-10 px at the hook) | d 30-130 |
| nav.gd | floor, d 25..44.6 between the view rays u 300 / 1385 | |

Actors: `people.gd` (player only, at (13.3, 0, -36); the walker and the sun shaft were removed at the user's request), `chains.gd` (swaying chains), `lamp.gd` (bulb on R2's wall right of the portal: painted wall wash + snow pool, smooth breathing/sagging via undercity/shaders/glow_dim.gdshader, no hard on/off), `snow.gd`
(700 falling flakes, soft blue-gray #4f5a5f-ish, never white; the glitter was removed at the user's request), `prints.gd` (the player's footprints, which fill in after 40 s).

## Gates
`python tools/style_check.py shot.png --scene rooftops` (its snow-tone palette) and
`python tools/holes.py --scene undercity` both pass (0 hole px across the drift box).
