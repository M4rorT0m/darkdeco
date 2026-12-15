# Speeder in the city

Start with **7** or `--scene=openworld`. The detective stands beside **Atlas**
on the MERIDIAN forecourt, just before the bridge with the large central opening
toward THE COURIER. The **original speeder** is parked alongside. Walk to either
car’s side and press **F** to board the nearer one. Both use the same
[flight controls](../../speeder/README.md#playtest-controls). **R** returns
both cars to their starting spots and puts you back on foot beside Atlas.
The Mail Yard start (`--yard-start`) and the scripted Getaway scene keep
a single original speeder.

![Atlas and the original speeder at the MERIDIAN starting position](reference/meridian_pair.png)

| Input | Seated | Walking |
|---|---|---|
| F | Land / dock / exit when parked | Board the nearer car from either side |
| C | Atlas only. Fold or deploy the roof, including in flight | — |
| T | Atlas only. Open or close both front doors while parked | — |
| Space or ↑ | Climb or take off directly from the ground. Press Space to leave an edge berth | — |
| Shift or ↓ | Descend | Shift runs |
| Ctrl | Brake to a hover, including on approach | — |
| Mouse | Left / right to steer, up / down to raise or lower the nose | Orbit camera |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around without changing mouse steering; release to recenter | Release/capture mouse |
| W / S | Forward / brake then reverse at up to 18 km/h | Walk |
| A / D | Strafe below 60 km/h, hold to roll at 60 km/h or faster | Walk sideways |
| Q / E | Hold to turn left / right continuously | — |
| Left / right arrows | One roll per press from 60 km/h forward speed | Walk sideways |
| R | Reset both cars at MERIDIAN and return on foot beside Atlas | Same |
| Tab | Release/capture mouse; brakes while released | Release/capture mouse |
| F3 / M | Hints / scene menu | Same |

On solid decks, the Atlas settles to a 10 cm gap below the turbines.
The cabin and seated driver rise together at takeoff. Side berths retain
their own sill height. Atlas needs room on both sides to open its front
doors. They close automatically before departure or exit.

The mouse wheel selects a **5–350 km/h** speed limit, starting at **125 km/h**.
Wheel up raises the limit; wheel down lowers it, with finer steps near landing speed.
The HUD shows current speed and the chosen limit separately. W still provides thrust;
scrolling alone does not accelerate. Lowering the limit slows the ship smoothly, and
the setting survives landing, re-entry and R reset. Reverse, strafe and vertical
movement reach 5 m/s each. The selected limit caps combined parking movements.
In a powered dive the craft can gain up to 20% above cruise, at most **30 km/h**.
The cockpit needle follows the extra speed to **380 km/h**. Level out to return
to the wheel setting or climb to shed the extra speed faster.

![Atlas diving past VALMONT at 380 km/h with cruise set to 350 km/h](reference/dive_380.png)

Below **60 km/h**, use **A/D** to slide alongside a berth while keeping your
heading. At **60 km/h** and above, hold **A/D** to roll left or right. Release
to stop spinning. Slowing below the threshold switches a held key back to sideways
thrust. The HUD follows the measured speed. Hold **Q** or **E** to turn
smoothly through 360° and keep turning, in place or at speed. Faster, tighter
turns lean farther. For one full roll, tap **←** or **→** at 60 km/h forward
speed or more. Each press completes one roll.

In chase and cockpit views, move the mouse left or right to steer and up or
down to pitch. The climb limit starts at **42°**. For a loop from level flight,
reach **250 km/h**, hold **W** and keep steering up through vertical. At the
default **125 km/h**, enter a steep dive first and pull up once your descent
rate passes **100 km/h**. At **60 km/h** or faster you can push through
straight down or pull through it after a half roll to reverse course.
On a steady heading the craft eases out of a bank, including during shallow
climbs and descents. Turns, loops and steep dives preserve your bank.
Brake to a level hover with **Ctrl**.
**Space** still lifts the speeder vertically from a hover.

The chase camera follows large rolls above about 45° relative bank, then returns
upright with the craft, including at cruising speed. The cockpit and seated
detective follow the ship's actual orientation.
`--classic-flight` restores A/D roll, left/right arrow strafe,
Q/E descent / climb and Space braking.

The third-person camera stays anchored to the current vehicle position, so it keeps
a constant following distance at full speed and through tight turns. During pitch
manoeuvres the boom follows the actual body attitude, keeping the view above the hull
instead of swinging ahead to the steering target. Camera collision
uses a 0.30 m swept sphere to protect the lens from wall and railing edges. **V**
switches to a 78-degree perspective view from the existing seated detective's eyes.
The cockpit camera follows the actual vehicle pitch and roll. Only the driver's head/hat are hidden; the body, hands, controls and approved
seat fit remain intact. HUD hints move above the windshield to leave the gauges clear.
Hold **right mouse** to orbit the ship or look around from the cockpit. Mouse motion
then changes only the view; thrust, keyboard movement and flight continue. Releasing
right mouse smoothly returns the view without changing the ship’s aim. Normal mouse
steering axes rotate only during a deliberate roll. Tab releases the cursor. Menus, focus
loss, view changes and exits cancel free look safely. Exiting returns to the walking
camera; re-entering restores the selected flight view.

Land on **any actual terrace, roof or jetty with enough clear space**, including
unmarked generated surfaces and the city's architectural viaducts. Approach from
any direction, within about 14 m horizontally and 6 m vertically, and slow below
2.5 m/s. The marker and F hint appear for a nearby usable surface. The detector
checks real floor support, the vehicle footprint, obstacles and a safe standing exit;
it does not treat bridge holes, railing tops or empty bounding boxes as floors.

On broad surfaces **F** lands the ship; when already hovering low and still over the
floor, **F** exits directly. Enter with **F**, then use **Space** or **↑** to rise or **W** to fly
forward immediately. There is no automatic undocking sequence on supported ground.
Narrow ledges use an adjacent hover berth: **F** assists docking, another **F** exits,
and a fresh **Space** press departs. Hold it to climb once clear. A blocked approach produces a hint. Existing
railings remain solid. Parking direction is chosen from the available clearance.

![Landed beside an unregistered narrow walkway](reference/free_landing.png)

![Ground parking, direct takeoff and selected speed limit](reference/direct_start.png)

Earlier starting position, manoeuvres and camera reference captures follow.

![Earlier single-speeder start at MERIDIAN](reference/meridian_start.png)

![Half-roll entry into inverted flight](reference/maneuver_inverted.png)

![Local pull-up through the descending half-loop; the camera stays above the hull](reference/maneuver_down.png)

![Upright recovery on the reversed course](reference/maneuver_recovered.png)

![Full roll in the city with the earlier restoring spring](reference/spring_roll.png)

![Earlier upright recovery at a fixed city position](reference/spring_recovered.png)

![Stable third-person framing in a 248 km/h curve](reference/chase_curve.png)

![First-person cockpit flight in the same curve](reference/cockpit_flight.png)

![Chase view follows the speeder through a nearly inverted roll](reference/bank_follow.png)

![Held right mouse orbits without changing the flight direction](reference/free_look.png)

![Held right mouse also looks around from the cockpit](reference/cockpit_look.png)

![Speeder and camera level themselves after braking from a steep rolled flight](reference/hover_level.png)

![Wider high-speed turn at 349 km/h with the 350 km/h limit](reference/curve_350.png)

![Cockpit view during the same high-speed turn](reference/cockpit_350.png)

## Implementation

`actors/speeder.gd` creates the berth registry, collision service and vehicle, and
disables the former Kreuzung player. At MERIDIAN, `parked.gd` keeps the unattended
car solid and empty. Boarding the other car swaps the model, collision hull,
berth and speed setting into the same controller. Both cars share one walking
detective and camera. The walker retains the city's 66-degree stair tolerance.
The walking fall guard tracks the last supported floor.

`berths.gd` preserves the MERIDIAN start and named platform references. `landing.gd`
discovers usable positions from nearby physics surfaces. Searches run at approach
speed, cached for 250 ms, and stop early on a suitable close surface. Typical broad
roof queries take about 0.2 ms on the test Mac; an irregular walkway took 3.1 ms.

`collisions.gd` supplies exact triangle copies of existing opaque city architecture,
including decorative viaducts and roofs; clouds and sky remain non-solid. Generated
architecture and service docks use layer9 (world + flight). Handbuilt/decor shells
use layer8. Walking uses those shells where no nearby authored floor exists, keeping
the established smooth navigation ramps elsewhere. Building replacements and city
rebuilds remove stale collision copies. The shared player's fall-reset height remains
-30 m by default; the world speeder pilot overrides it below the city's lowest floor.

`vehicle.gd` inherits `speeder/actors/roadster.gd` directly, adding surface landing
and direct ground starts. There is no separate copy of the flight tuning. Its world-floor
guard accounts for the pitched hull's lowest point and each car's level hover
height. `rig.gd` uses the shared speeder chase/walking camera. `--no-speeder`, `--pose`,
`--free`, `--fly`, `--fly-selftest`, `--walk-at` and `--walk-selftest` preserve the legacy
world camera and walking tools, including their original F toggle. `--start-docked`
and `--start-flight` are capture helpers; a normal scene starts on foot.

## Verification

The native Godot 4.7.2 check loads the city and exercises flight input, collision,
boarding, assisted docking and safe exits. Run it on macOS with a native display.

```sh
"$GODOT" --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
```

A native display is needed for captured-input tests. Windows must use the existing
hidden-desktop runner as required by `AGENTS.md`.

`check.gd` checks both vehicles in the opening view, moves the detective from
one car to the other and tests mouse input in chase and cockpit views. It approaches
every registered platform from four headings and verifies keyboard controls,
rolls, pilot placement and exits. The floor and clearance
probes include both authored navigation and architectural collision, so the
Mail Yard pad is covered too.

The separate `free_landing_check.gd` exercises unregistered roofs, narrow hover
berths, ground takeoff, supported walking, city rebuilds, full turns, a powered
loop after a dive and floor collisions in 50° and vertical dives.

```sh
"$GODOT" --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
```

See the [shared flight checks](../../speeder/README.md#validation) for the
practice jetty and the optional `--classic-flight` comparison suite.

The startup log reports how many architectural meshes and triangles the flight
collision service uses for the current city layout.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. The flight model uses fictional repulsor stabilisation.
