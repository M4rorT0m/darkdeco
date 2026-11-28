# Interior (scene 4): design notes

The first time inside a building: a small apartment high in a tower, seen through its
doorway. The murder scene. Edward Hopper's lamp-lit rooms (Nighthawks, Room in New York,
Office at Night) in the game's flat, layered art-deco style. Key 4 in game,
`--scene=interior` for the tools. Same world, camera, lens, builder, post filter and characters
as the city (`docs/SCENES.md`).

## How the existing scenes are made (what this scene copies)
- **One fixed camera for every scene**: CAM (0, 5.2, 0) looking down -Z, F 1000 px, vanishing
  point (530, 440) in the 1672×941 frame. Shapes are authored in concept pixels at a depth
  (`b.P(u, v, d)`, `poly_px`, `box_d`), so every edge lands where it was drawn.
- **Flat slabs at discrete depths**: camera-facing silhouettes, plus a few side faces that run
  along the view rays toward the VP, so they are only a few px wide.
  - near layer: nearly black blue-slate `#0d141a`..`#111a20`, with a narrow lit side strip;
  - middle layers: dark slate `#121b21`..`#1b252b`;
  - far layers: teal haze `#3c5764`.
- **Colors are painted, not lit.** Every face carries its final sRGB color (`fog: 0`,
  `light: 0`); soft vertical ramps (`vgrad`, Callable fields) do the shading. Light is painted:
  small halos (`glow`), additive or alpha shapes (`glow_poly`, `overlay_poly`), and thin
  bright highlight lines on edges.
- **Windows**: never a grid. Narrow paired columns: a dark frame `#170b03`, and 2-3 stacked
  sections, each ramping from dim amber `#8a5a37` at its top to bright amber `#d08b4d` at its
  bottom (`kit.column` / `kit.pair`, the same construction as the painting's left building).
- **Warm is an accent**: shops, lamps and window pairs. Red only in the sky. People are the
  game's own rig (`person_rig.gd`): coat, fedora, flat colors, no lamp light.

## This scene
Indoors, the near "black slab" is the doorway we look through. The room behind it is a
Hopper stage: one frontal wall, a receding floor and ceiling, and nothing else that recedes.

| region | what | depth |
|---|---|---|
| portal.gd | stepped deco doorway: outer frame (u 112..1568, v 124) and door frame (u 150..1530, v 160), near-black, thin light inner edge | d 2.52-2.65 |
| room.gd | back wall (Hopper green-teal, lighter and warmer low down near the lamp), wainscot + dado rail + baseboard + stepped cornice; a closed door (u 190..330) with deco panels, a brass knob and a line of warm light under it: a portal (walk into it -> city); plank floor with seams toward the VP; dark ceiling | d 8 |
| window.gd | sash window u 1000..1290 / v 290..528 (sill above the dado rail): dark frame and bars, roller shade a quarter down, sill board, faint sheen | d 8-8.22 |
| outside.gd | the city through the window is scene 1 itself: a crop of the city render (u 200..712 / v 0..420, `textures/city_view.png`), on a flat plane behind the glass, with a faint haze | d 60 |
| clock.gd | flat 2D cuckoo clock (drawn at u 540..620, shifted right by 120 px), v 296..530: chalet roof, closed cuckoo door, cream dial stopped at 11:50, two chains with pine-cone weights | d 7.98 |
| furniture.gd | round table (x 1.75, d 5.9; the brightest surface), deco chair seen from the front, stepped-cone pendant lamp, every part on the lamp's own plane (d 5.9), the glowing lens inside the rim, deco wall sconce at (470, 398) | d 5.6-8 |
| shelf.gd | deco bookcase at the far right (u 1338..1502): stepped crown, 4 shelves of slim books in muted colors (fixed seed), a lying stack, a vase, cupboard base | d 7.82-7.97 |
| light.gd | painted light only: the lamp's pool on the floor in 2 hard posterized steps with the table's shadow cut out; the sconce's light: a soft wash on the wall, crisp fans that carry over the cornice onto the ceiling and down the wainscot to the floor, a spill on the floor; the window's four panes laid on the floor as cold slanted parallelograms | |
| victim.gd | the knife standing straight up out of her chest (black handle, steel bolster and a bit of blade), a small wound stain, the dark blood pool with a glossy rim | d 4.6-4.8 |
| nav.gd | floor y 3.4, d 3.75..7.65 between the view rays u 175 / 1510; table, chair and body are obstacles | |

Actors:
- `people.gd`:
  - the player: the city's detective, same cfg, standing at (0.05, 3.4, -6.3), facing the body, about 300 px tall;
  - the victim: the same rig in a slate-blue dress (legs_w 0: stockings) with a cloche hat. She is laid on her back along x (head left at x 0.43, d 4.7), one arm thrown over her head.
- `pendulum.gd`: the clock's pendulum swinging (period 1.5 s).

Floor y = 3.4, so the eye is 1.8 m above the floor (Hopper's eye-level view). The figures are
5-6× larger than in the city: the camera is close to the subjects.

## Palette
- doorway: `#0b1115` / `#0f171c`;
- upper wall: `#121c1f` → `#223330`, warmed toward `#3b3a2c` near the lamp;
- wainscot: `#141c1d`;
- floor: `#2b221c` → `#161210`;
- lamp pool: `#d6955a` at α 0.30 + 0.18;
- table top: `#c68c55`..`#d29a60`;
- window light: `#8fb0b6` at α 0.11;
- dress: `#43505f`; blood: `#380e0e`.

## Gates
`python tools/holes.py --scene interior`: 0 hole px across the drift box
(x ±0.25, y ±0.1, z −0.3..0). The box is small because the doorway is 2.6 m away.
