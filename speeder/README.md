# Speeder workshop

Open with **1**, **M → Speeder workshop**, or `--scene=speeder`.
The original city remains available through **M → City** and `--scene=city`.

The workshop is an open scene with only a single-colour, untextured slate floor.
No walls or ceiling. The floor is a closed slab with a matching collider at y=0;
the world origin is reserved for the future speeder.

Standard free camera: **WASD** move, **E/Q** up/down, **mouse** look,
**Shift** faster, **wheel** change speed, **Tab/right mouse** release/capture
the cursor, **H** home, **V** style lens/free perspective, **F3** hints.
It starts at 3.4 m/s for working around one vehicle. The standard style lens
keeps verticals parallel; V allows full pitch for looking down onto the speeder.
`--pose=x,y,z,yaw[,pitch]` and `--free` also work for review shots.

![Empty workshop, before adding the speeder](reference/workshop.png)

## Agreed sequence (2026-12-02)

1. Prepare this open floor and free camera.
2. Build one **speeder**, step by step together, from the user's hand-drawn sketch.
3. Discuss and implement the handling after its shape is established. The player
   must eventually enter it as the existing detective and fly freely up/down,
   forward/backward and left/right. Reuse the game's character rig.

Vehicle geometry, entry/exit, flight physics and city traffic are future steps.
Keep the eventual vehicle separate from the workshop so it can also be used in
the city; the workshop floor collider is only the static testing surface.
