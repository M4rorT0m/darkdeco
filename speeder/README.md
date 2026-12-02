# Speeder workshop

Open with **1**, **M → Speeder workshop**, or `--scene=speeder`.
The original city remains available through **M → City** and `--scene=city`.

The workshop is an open scene with a single-colour, untextured slate floor,
no walls or ceiling. The floor is a closed slab with a matching collider at y=0.
At the origin sits the first speeder shape study from the user's side sketch:
approximately 7 × 2.3 × 2.1 m, hovering about 0.7 m above the floor.

The front is -X, the rear +X. Two continuous side engines sit under the body;
its deep middle and arched cutaways expose their ends. The outer body is a
continuous rounded shell, with bulged flanks and rounded nose and tail in plan.
A curved windscreen wraps around both sides of the open two-seat cockpit.
Behind it, the cargo recess stays rectangular inside the rounded rear body.
The rectangular rear lights glow amber with painted bezel spill, following
the game's palette. **L** switches them on/off; their unlit fixtures remain.

Standard free camera: **WASD** move, **E/Q** up/down, **mouse** look,
**Shift** faster, **wheel** change speed, **Tab/right mouse** release/capture
the cursor, **H** home, **V** style lens/free perspective, **F3** hints.
It starts at 3.4 m/s for working around one vehicle. The standard style lens
keeps verticals parallel; V allows full pitch for looking down onto the speeder.
`--pose=x,y,z,yaw[,pitch]` and `--free` also work for review shots.

![First speeder study in the workshop](reference/workshop.png)

![Front quarter view of the twin engines and open cockpit](reference/three_quarter.png)

![Rounded outer body, wraparound glass and rectangular cargo recess](reference/top.png)

## Agreed sequence (2026-12-02)

1. Prepare this open floor and free camera.
2. Refine this first **speeder** together against the user's hand-drawn sketch.
3. Discuss and implement the handling after its shape is established. The player
   must eventually enter it as the existing detective and fly freely up/down,
   forward/backward and left/right. Reuse the game's character rig.

Entry/exit, flight physics and city traffic are future steps. `model.gd` assembles
the reusable geometry, with the curved shell in `body.gd` and wraparound glass in
`windscreen.gd`. `actors/vehicle.gd` only displays it, adds a gentle ±4 cm
hover and handles the rear light. `set_rear_light(on)` is available to future
vehicle controls. No player or vehicle flight controls have been added.

Review options: `--no-speeder`, `--no-rear-light`, `--shot-time=T`,
`--inside-check` (magenta back-face twins on opaque vehicle meshes).
