# Speeder in the city (scene 7)

Start with **7** or `--scene=openworld`. The detective stands beside the parked
speeder on the MERIDIAN forecourt, just before the bridge with the large central
opening toward THE COURIER. The parking position leaves the portal axis and routes
clear. Scene 1 remains the separate vehicle workshop/test jetty.

| Input | Flying | Walking |
|---|---|---|
| F | Dock / exit when parked | Enter near either side of the speeder |
| Space | Undock with a fresh press / brake and stop rotation | — |
| Mouse | Aim heading and climb angle | Orbit camera |
| W / S | Forward / brake then slow reverse | Walk |
| A / D | Unlimited roll about the longitudinal axis | Walk sideways |
| Left / right arrows | Strafe | Walk sideways |
| Q / E | Descend / climb | — |
| Shift | — | Run |
| R | Return to MERIDIAN, standing beside the speeder | Same |
| Tab / right mouse | Release/capture mouse; brakes while released | Release/capture mouse |
| F3 / M | Hints / scene menu | Same |

Roll accelerates smoothly to 95 degrees/second and can continue through any number
of full turns. Releasing A/D stops rotation while retaining the reached bank. The
camera keeps a level horizon. The normal-size detective follows the same body
transform; a measured longitudinal cylinder encloses the vehicle at every roll angle.

The waypoint marks the nearest existing landing area. There are **16** in the default
city: MERIDIAN's forecourt, the casino and Courier loading decks, and all 13 generated
district docks. Approach from any heading, come within 14 m horizontally and 6 m
vertically, and slow below 2.5 m/s. **F** starts a collision-checked lift, alignment
and descent onto the deck. Wide decks retain a fitting heading; narrow decks turn
the hull parallel to the edge. Existing rails stay intact. The exit is checked for
floor support and room to stand. Space must be released and pressed again to depart.
A wall or railing that blocks the approach gives a context hint instead of allowing
the assisted route through the geometry.

![Start beside the parked speeder at MERIDIAN](reference/meridian_start.png)

![Full roll in the city, with a level camera horizon](reference/roll_in_city.png)

## Implementation

`actors/speeder.gd` creates the berth registry, collision service and vehicle, and
disables the former Kreuzung player. There is one active walking detective. The
vehicle/pilot reuse the existing rig and walker; the city's established 66-degree
stair tolerance is retained. The walking fall guard tracks the last supported floor.

`berths.gd` derives destinations from the installed building transforms, source plans
and `EmitDecks.layout`, including changes to the layer stack. `collisions.gd` supplies
exact triangle collision copies of existing city surfaces, excluding distant skyline,
clouds, people and moving trains. Generated architecture and service docks use layer9
(world + flight); handbuilt flight shells use layer8, preserving the existing walking
navigation. The ship and chase camera query layer8. Building replacements and city
rebuilds remove stale collision copies.

`vehicle.gd` adapts the workshop controller to those destinations. `rig.gd` uses the
shared speeder chase/walking camera. `--no-speeder`, `--pose`, `--free`, `--fly`,
`--fly-selftest`, `--walk-at` and `--walk-selftest` preserve the legacy world camera and
walking tools, including their original F toggle. `--start-docked` and `--start-flight`
are capture helpers; a normal scene starts on foot.

## Verification

The native Godot 4.7.2 check instantiates the real city and exercises input, roll,
collision, boarding, assisted docking and safe exits. On macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
```

A native display is needed for captured-input tests. Windows must use the existing
hidden-desktop runner as required by `AGENTS.md`.

The integration check passes **460 assertions**, including all 16 destinations from
four incoming headings, actual A/D full rotations, held bank, scale/seat preservation,
and a level camera. Separate route checks cover eight headings per destination
(128 cases); all 16 departure routes and 64 standing exits are clear. The existing
workshop suite still passes its 59 assertions. On the test Mac the physics service
builds 27 mesh bodies (~602k triangles) in about one second, after the city build.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. Roll preserves bank without a flight-simulation lift model.
