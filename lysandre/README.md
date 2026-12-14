# LYSANDRE

Two private residential wings flank a courtyard high near the west end of the city.
A supper club spans the opening at L8. Look for its chandelier on the flight
in from the west. The same cut-glass pendant marks the doors and the fountain.

![LYSANDRE in the design scene and on the city skyline](preview/lysandre.jpg)

## Visiting

Open **M → MORE → LYSANDRE** or use `--scene=lysandre` to fly around the exterior.
Use **WASD** and **E/Q** to move. **F** toggles the city haze.

| Key | View |
| --- | --- |
| H | Both wings and the main terrace |
| I | Ventilation system below the main entrance |
| O | Fan housing and pipe bends on the east pier |
| J | Fanlight and arrival court |
| N | Doorway under the canopy |
| K | Reflecting pool and garden |
| L | Sky salon and twin lanterns |

In **THE CITY** the entrance faces south on lot **A2**. Fly west along the
main canyon and turn north at SERAPHINE. Land on the open stone to either side of the front canopy.
The valet landing, arrival court and garden are separate outdoor destinations.
The apartments and salon have closed doors. There is no interior or lift.
In **THE BUILDINGS** use N/P to step to LYSANDRE or launch with
`--scene=lineup --lineup-at=lysandre`.

![Arrival from the main canyon](preview/arrival.jpg)

## Below the entrance

The two fan housings beneath the arrival court mirror the pendants on the
towers. Follow the dark return lines past the valet landing to the third
fan, then hold **Q** to descend along the corner pipes to the foundation.
The fan blades are fixed. On the other three sides, the air intakes sit
between the service windows.

![The two upper fans and central outlet seen from the canyon](preview/plant.jpg)

## Checking the building

The same geometry, painted light and guests run in all three scenes.
`plan.gd` follows the city layer heights. The last region, `nav.gd`, takes
its collision faces from the built terraces, including the chamfered garden
parapet. The open rails at the valet dock have continuous blockers along
their centre lines.

For the [view sheet](preview/sheet.jpg) and warm pixel comparison, install
Pillow and NumPy. On macOS set `GODOT` to the Godot 4.7.2 executable.
Windows uses the project's hidden desktop.

```sh
python lysandre/tools/views.py --name lysandre --inside-check
python lysandre/tools/lit_share.py --tag lysandre
```

The inside check paints exposed back faces magenta. Use `--extra=--gap-color`
separately for a visual check because that flag also paints the sky magenta.

At the default layer heights these are the walk test starts in world coordinates.
Route files use the project's x and northward depth convention.

| Terrace | Start for `--walk-at` | Route under `lysandre/tools/routes/` |
| --- | --- | --- |
| L2 valet | `-525,80.08,-201` | `valet.txt` |
| L4 arrival | `-525,244.08,-203` | `arrival.txt` |
| L6 garden | `-518,412.08,-228` | `garden.txt` |

On Windows run `python openworld/tools/walk_check.py --no-keys --route lysandre/tools/routes/garden.txt --at=-518,412.08,-228`.
On macOS use the equivalent game arguments
`--scene=openworld --walk-keys=0 --walk-selftest=res://lysandre/tools/routes/garden.txt --walk-at=-518,412.08,-228`.
