# Speeder workshop

Open with **1**, **M → Speeder workshop**, or `--scene=speeder`.
The original city remains available through **M → City** and `--scene=city`.

The first step is only an empty room: a single-colour, untextured slate floor,
plain walls and a fixed style camera. Wheel / +/- zoom; middle mouse resets.
All six room surfaces are closed solids with matching colliders. The floor is
at y=0, with the world origin reserved for the future speeder.

![Empty workshop, before adding the speeder](reference/workshop.png)

## Agreed sequence (2026-12-02)

1. Prepare this empty room.
2. Build one **speeder**, step by step together, from the user's hand-drawn sketch.
3. Discuss and implement the handling after its shape is established. The player
   must eventually enter it as the existing detective and fly freely up/down,
   forward/backward and left/right. Reuse the game's character rig.

Vehicle geometry, entry/exit, flight physics and city traffic are future steps.
Keep the eventual vehicle separate from the workshop so it can also be used in
the city; the room's colliders are only its static enclosure.
