# Speeder in the city

Start with **1** or `--scene=openworld`. The detective stands beside the parked
speeder on the MERIDIAN forecourt, just before the bridge with the large central
opening toward THE COURIER. The city shares the [flight trial](../../speeder/README.md)
controller and adds surface landing, parking and ground starts.

| Input | Flying | Walking |
|---|---|---|
| F | Land / dock / exit when parked | Enter near either side of the speeder |
| Space or ↑ | Climb or take off directly from the ground. Press Space to leave an edge berth | — |
| Shift or ↓ | Descend | Shift runs |
| Ctrl | Brake to a hover, including on approach | — |
| Mouse | Steer and pitch, including loops in flight | Orbit camera |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around without changing mouse steering; release to recenter | Release/capture mouse |
| W / S | Forward / brake then reverse at up to 18 km/h | Walk |
| A / D | Strafe left / right | Walk sideways |
| Q / E | Turn left / right | — |
| Left / right arrows | One roll per press from 60 km/h forward speed | Walk sideways |
| R | Return to MERIDIAN, standing beside the speeder | Same |
| Tab | Release/capture mouse; brakes while released | Release/capture mouse |
| F3 / M | Hints / scene menu | Same |

The mouse wheel selects a **5–350 km/h** speed limit, starting at **125 km/h**.
Wheel up raises the limit; wheel down lowers it, with finer steps near landing speed.
The HUD shows current speed and the chosen limit separately. W still provides thrust;
scrolling alone does not accelerate. Lowering the limit slows the ship smoothly, and
the setting survives landing, re-entry and R reset. Reverse, strafe and vertical
movement reach 5 m/s each. The selected limit caps combined movement too.
The cockpit speedometer tracks actual travel speed in km/h.

Use **A/D** to slide alongside a berth while keeping your heading. The hull leans
into the movement and rocks back gently on release. **Q/E** turns in place or
banks into a curve at speed. Faster, tighter turns lean farther. Horizontal mouse
steering stiffens at speed. For a full roll, tap **←** or **→** at 60 km/h forward
speed or more. Loops are possible in motion. The speeder rights itself after a
manoeuvre, with stronger recovery when inverted.

The chase camera follows large rolls above about 45° relative bank, then returns
upright with the craft, including at cruising speed. The cockpit and seated
detective follow the ship's actual orientation. The optional `--classic-flight`
flag restores A/D roll, left/right arrow strafe, Q/E descent / climb and Space braking.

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
steering follows the vehicle’s local axes. Tab releases the cursor. Menus, focus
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

![Start beside the parked speeder at MERIDIAN](reference/meridian_start.png)

![Landed beside an unregistered narrow walkway](reference/free_landing.png)

![Ground parking, direct takeoff and selected speed limit](reference/direct_start.png)

Earlier manoeuvre and camera reference captures follow.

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
disables the former Kreuzung player. There is one active walking detective. The
vehicle/pilot reuse the existing rig and walker; the city's established 66-degree
stair tolerance is retained. The walking fall guard tracks the last supported floor.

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
guard accounts for the pitched hull's lowest point, while preserving the original
level hover height. `rig.gd` uses the shared speeder chase/walking camera. `--no-speeder`, `--pose`,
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

`check.gd` approaches every registered platform from four headings and verifies
keyboard controls, rolls, pilot placement and exits. The floor and clearance
probes include both authored navigation and architectural collision, so the
Mail Yard pad is covered too.

The separate `free_landing_check.gd` exercises unregistered roofs, narrow hover
berths, ground takeoff, supported walking, city rebuilds and pitched collisions.

```sh
"$GODOT" --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
```

See the [shared flight checks](../../speeder/README.md#validation) for the
practice jetty and the optional `--classic-flight` comparison suite.

The startup log reports how many architectural meshes and triangles the flight
collision service uses for the current city layout.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. The flight model uses fictional repulsor stabilisation.
