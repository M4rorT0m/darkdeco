# SERAPHINE

Two residential wings share one penthouse at the west end of the main canyon.
A cut-glass pendant hangs from the salon over the winter garden. Look for its
outline again in the stone crest, the canopy and the five penthouse windows.

![Exterior and terrace views of SERAPHINE](preview/sheet.png)

## Visit

In **THE CITY** fly west along the main canyon to **A3**, two blocks west of the
opera. The entrance faces south. Land on either side of the illuminated canopy
at L4. The clear areas centre on world x = −566 and −484, z = −58, at y = 244
with the standard layer spacing. Both have space to exit the speeder and walk
up to the doors. The building is an exterior. The doors stay closed.

In **THE BUILDINGS** use N or P to find SERAPHINE, or start with
`--scene=lineup --lineup-at=seraphine`.

For free flight, choose **M → MORE → SERAPHINE** or start with `--scene=seraphine`.
Use WASD to fly and E/Q for height.

| Key | View |
| --- | --- |
| H | Upper tower and arrival court |
| J | Entrance under the canopy |
| B | Hanging diamond |
| T | Penthouse loggia |
| F | Toggle city haze |

## Construction and checks

`plan.gd` sets the seams and palette. The arrival court sits on the foundation
at L4. Its three exposed edges share one path for the rail, curb and blockers.
The salon's rail closes the opening between the two wings. `routes/arrival.txt`
records the walk from the west landing to the door and back out to the east
landing in world x and northward depth. The six guests use the game's
`PersonRig` and the casino terrace wardrobe. `--no-figures` hides them.

Run from the project root on Windows. The views and lit-share helpers call
the project's hidden-desktop renderer.

```powershell
python seraphine/tools/views.py --name review --inside-check
python seraphine/tools/lit_share.py --views mid_front,front_full
python tools/holes.py --scene seraphine --extra=--pose=-10,261,70,0,-8
python tools/holes.py --scene seraphine --extra=--pose=-6,611,35,0,0
python tools/holes.py --scene seraphine --extra=--pose=30,500,35,0,0
python tools/holes.py --scene seraphine --extra=--pose=90,80,10,-90,0
python tools/holes.py --scene seraphine --extra=--pose=14,300,-100,180,0
```

The gap test compares two background colours. The overview intentionally
shows the sky outside the silhouette and through the opening around the
pendant. The five poses above fill the frame with the entrance, loggia,
east wing, foundation and rear wall so a visible background pixel indicates
a gap. The inside check tests the exterior from all sides.
