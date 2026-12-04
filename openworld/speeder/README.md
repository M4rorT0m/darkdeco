# Speeder in the city (scene 7)

Start with **7** or `--scene=openworld`. The detective stands beside the parked
speeder on the MERIDIAN forecourt, just before the bridge with the large central
opening toward THE COURIER. The parking position leaves the portal axis and routes
clear. **The flight physics is identical to scene 1**, including full rolls,
continuous self-righting and the agile acceleration/steering. The city vehicle
inherits the same controller; only parking, landing and collision surroundings differ.

| Input | Flying | Walking |
|---|---|---|
| F | Land / dock / exit when parked | Enter near either side of the speeder |
| Space | Brake; leave an edge hover berth with a fresh press | — |
| Mouse | Aim heading and pitch; idle pitch recovers toward level | Orbit camera |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around without changing mouse steering; release to recenter | Release/capture mouse |
| W / S | Forward / brake then slow reverse | Walk |
| A / D | Full rolls; release to recover upright, even under thrust | Walk sideways |
| Left / right arrows | Strafe | Walk sideways |
| Q / E | Descend / climb | — |
| Shift | — | Run |
| R | Return to MERIDIAN, standing beside the speeder | Same |
| Tab | Release/capture mouse; brakes while released | Release/capture mouse |
| F3 / M | Hints / scene menu | Same |

The mouse wheel selects a **5–350 km/h** speed limit, starting at **125 km/h**.
Wheel up raises the limit; wheel down lowers it, with finer steps near landing speed.
The HUD shows current speed and the chosen limit separately. W still provides thrust;
scrolling alone does not accelerate. Lowering the limit slows the ship smoothly, and
the setting survives landing, re-entry and R reset. Reverse retains its 3.2 m/s target,
sideways thrust and Q/E climb 5 m/s; at very low limits their combined movement is
capped too, for precise manoeuvring.

A/D allows complete rolls in either direction, in hover and at speed. A continuous
restoring spring acts at 20% strength while a roll key is held and at full strength
on release. It rights the body even from exactly upside down and while W remains
held at 350 km/h. Mouse turns add a small purposeful bank (up to 18°). A/D rolls
about the nose without automatically adding yaw. Manual roll rate rises from
90°/s in hover to 130°/s at full authority.

Mouse pitch reaches **60° up / 50° down**. After a short vertical-input pause and
time for the body to catch its target, the nose eases level at every speed;
continued input can maintain a climb. Space brakes translation while deliberate
pitch and rolls remain available. Q/E gives world-vertical thrust, including direct
ground takeoff. Free look does not postpone recovery.

The controller uses the same scene-1 acceleration: 32 m/s² forward, 40 m/s² lateral
correction, 20 m/s² vertical and 50 m/s² Space braking. Horizontal mouse steering
becomes progressively stiffer at speed, and yaw rate falls from 35°/s to about
17.4°/s at 350 km/h. Target lead is bounded to 0.6 seconds of attainable rotation,
so a large swipe does not queue a long turn. Both views compensate mouse axes for
camera bank. Only actual movement affects steering authority.

The chase camera follows large rolls above about 45° relative bank, then returns
upright with the craft, including at cruising speed. The cockpit and seated
detective follow the ship's actual orientation. The optional `--classic-flight`
flag selects the preceding controller for comparison in both scenes.

The third-person camera stays anchored to the current vehicle position, so it keeps
a constant following distance at full speed and through tight turns. Camera collision
uses a 0.30 m swept sphere to protect the lens from wall and railing edges. **V**
switches to a 78-degree perspective view from the existing seated detective's eyes.
The cockpit camera follows the actual vehicle pitch and roll, with mouse axes adjusted
for bank. Only the driver's head/hat are hidden; the body, hands, controls and approved
seat fit remain intact. HUD hints move above the windshield to leave the gauges clear.
Hold **right mouse** to orbit the ship or look around from the cockpit. Mouse motion
then changes only the view; thrust, keyboard movement and flight continue. Releasing
right mouse smoothly returns the view without changing the ship’s aim. Normal mouse
steering compensates for the camera’s bank. Tab releases the cursor. Menus, focus
loss, view changes and exits cancel free look safely. Exiting returns to the walking
camera; re-entering restores the selected flight view.

Land on **any actual terrace, roof or jetty with enough clear space**, including
unmarked generated surfaces and the city's architectural viaducts. Approach from
any direction, within about 14 m horizontally and 6 m vertically, and slow below
2.5 m/s. The marker and F hint appear for a nearby usable surface. The detector
checks real floor support, the vehicle footprint, obstacles and a safe standing exit;
it does not treat bridge holes, railing tops or empty bounding boxes as floors.

On broad surfaces **F** lands the ship; when already hovering low and still over the
floor, **F** exits directly. Enter with **F**, then use **E** to rise or **W** to fly
forward immediately. There is no automatic undocking sequence on supported ground.
Narrow ledges use an adjacent hover berth: **F** assists docking, another **F** exits,
and a fresh **Space** press departs. A blocked approach produces a hint. Existing
railings remain solid. Parking direction is chosen from the available clearance.

![Start beside the parked speeder at MERIDIAN](reference/meridian_start.png)

![Landed beside an unregistered narrow walkway](reference/free_landing.png)

![Ground parking, direct W/E takeoff and selected speed limit](reference/direct_start.png)

![Full roll in the city using the shared scene-1 controller](reference/spring_roll.png)

![Upright recovery at the same city position](reference/spring_recovered.png)

Earlier reference captures from the preceding controller are retained below:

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

The native Godot 4.7.2 check instantiates the real city and exercises input, roll,
collision, boarding, assisted docking and safe exits. The promoted controller
passes 594 native checks and 101 headless landing/lifecycle checks. On macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
```

A native display is needed for captured-input tests. Windows must use the existing
hidden-desktop runner as required by `AGENTS.md`.

`check.gd` covers the original 16 platform locations from four incoming
headings, actual keyboard input, full A/D rotations with self-righting under
thrust, seat/scale preservation and safe exits. The separate
`free_landing_check.gd` exercises previously unregistered generated roofs, casino
roofs and low-city decor, narrow hover berths, direct W/E takeoff, supported
walking, visibility/rebuild changes and pitched world collisions:

```sh
"$GODOT" --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
```

The latter also verifies that the city inherits the exact scene-1 controller,
retains A/D on the first ground-takeoff tick, and completes full rolls followed
by upright body/camera recovery under W at 125 and 350 km/h. The pitched-collision
cases use active input at the current 50-degree descent limit at 125 and 350 km/h,
checking hull clearance throughout the descent and after ground contact.
Minimum measured clearance is 0.02499 m at both speeds, with no final hull overlap.
The sandboxed macOS headless run logs an unrelated system-certificate lookup error;
all assertions pass and there are no script errors. The native run has no errors or warnings.

The shared controller passed 192 native checks in `speeder/tools/upright_check.gd`
before promotion to the city: both-direction rolls, recovery from exactly upside
down, active-input spring force, pitch recovery under thrust, bounded speed,
quick reversals, camera/RMB/cockpit axes, collisions and 30/60/144 Hz.
Full-orientation comparison suites in `speeder/tools/` remain available with
`--classic-flight`; see `speeder/README.md` for their scope.

City Forward+ captures show a complete roll followed by upright recovery at the
same position: 500 degrees of roll, zero pivot drift, no more than 44.7 degrees of
relative camera bank, then fully upright body and camera. Chase, cockpit and
recovered frames contain zero magenta opaque vehicle back-face pixels; the
native capture log contains no errors or warnings.
Physics setup copies 28 meshes (~683k triangles), taking about one second after
city generation on the test Mac.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. The flight model uses fictional repulsor stabilisation.
