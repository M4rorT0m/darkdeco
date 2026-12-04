# Speeder in the city (scene 7)

Start with **7** or `--scene=openworld`. The detective stands beside the parked
speeder on the MERIDIAN forecourt, just before the bridge with the large central
opening toward THE COURIER. The parking position leaves the portal axis and routes
clear. Scene 1 remains the separate vehicle workshop/test jetty.

| Input | Flying | Walking |
|---|---|---|
| F | Land / dock / exit when parked | Enter near either side of the speeder |
| Space | Brake; leave an edge hover berth with a fresh press | — |
| Mouse | Aim; full 3D manoeuvres become available with speed | Orbit camera |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around without changing mouse steering; release to recenter | Release/capture mouse |
| W / S | Forward / brake then slow reverse | Walk |
| A / D | Roll; authority increases with travel speed | Walk sideways |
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

At rest the speeder gently recovers to an **upright, horizontal hover when steering
is idle**, including its mouse target and both camera views. All three orientation
axes remain manually available at zero speed: mouse up/down and left/right, plus
A/D roll. This also works while holding Space to brake translation. Hover steering
is gentler (35% pitch sensitivity, up to 55 degrees/second manual body response and
about 24 degrees/second roll). Input pauses levelling; the body can first catch the
requested target, then 0.8 seconds of quiet input followed by a 0.6-second fade
restores the hover assist. The catch-up wait is capped at 2.5 seconds if geometry
blocks the turn. Free look does not renew this delay. Idle assistance is strongest
below **15 km/h** and fades out by **60 km/h**. Pitch and A/D roll still gain response
along their established curve up to
**250 km/h** (95 degrees/second roll), retaining that response through the new
**350 km/h** maximum. Horizontal mouse steering instead becomes exponentially
stiffer above **60 km/h**: the same swipe changes heading less, and the physical
horizontal turn cap falls from 35 to about 17.4 degrees/second by 350 km/h. Rapid
swipes have a bounded target lead of 40 to 15 degrees as speed rises; excess input
is discarded so a large turn does not remain queued. This limit also updates while
accelerating without new mouse input. Screen-space X is weighted before bank
compensation, preserving horizontal/vertical directions in both views. Pitch and
held-right-mouse free look retain their existing sensitivity. Steering uses actual movement,
not the wheel setting or thrust held against a wall. Braking and coasting back down
restore the hover assistance without an abrupt mode switch. Q/E still provides
vertical thrust for lifting off before accelerating.

At flight speed mouse steering has no pitch limit: point straight up, down, and
continue through full loops. Released A/D input slows the roll and holds the bank
while sufficient speed remains. The chase camera starts following when relative
bank reaches about 45 degrees, then settles toward the ship’s up direction through
full turns. During hover recovery it also removes smaller residual camera tilts.
The seated detective and collision hull follow the ship's full orientation.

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

![Full-pitch camera past vertical in the city](reference/vertical_flight.png)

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

`vehicle.gd` adapts the workshop controller to surface landing and direct ground
starts. `rig.gd` uses the shared speeder chase/walking camera. `--no-speeder`, `--pose`,
`--free`, `--fly`, `--fly-selftest`, `--walk-at` and `--walk-selftest` preserve the legacy
world camera and walking tools, including their original F toggle. `--start-docked`
and `--start-flight` are capture helpers; a normal scene starts on foot.

## Verification

The native Godot 4.7.2 check instantiates the real city and exercises input, roll,
collision, boarding, assisted docking and safe exits. On macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://openworld/speeder/check.gd -- --scene=openworld --no-hud --buildings-watch=0
```

A native display is needed for captured-input tests. Windows must use the existing
hidden-desktop runner as required by `AGENTS.md`.

`check.gd` passes 595 assertions covering the original 16 platform locations from four incoming headings,
input, full A/D rotations, seat/scale preservation and safe exits. The separate
`free_landing_check.gd` exercises previously unregistered generated roofs, casino
roofs and low-city decor, narrow hover berths, direct W/E takeoff, supported walking,
visibility/rebuild changes and full-pitch world collisions (81 assertions):

```sh
"$GODOT" --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
```

The native `speeder/tools/pitch_check.gd` checks unrestricted steering, vertical
speed at the full 350 km/h setting, continuous loops, camera framing and full-orientation hull collision. The
workshop regression remains in `speeder/tools/flight_check.gd` (59 assertions); the
pitch check passes 84 assertions including continuous loop sweeps.
`speeder/tools/speed_check.gd` passes 34 assertions for captured wheel input, range
limits, precise low-speed control, smooth deceleration, high-speed collision and
actual HUD speed while blocked. `speeder/tools/camera_check.gd` passes 72 assertions
for 350 km/h tracking and curves at 30/60/144 Hz, cockpit eye/roll alignment, input,
view restoration, and direct/grazing camera collisions. `speeder/tools/lookaround_check.gd`
passes 83 assertions for thresholded bank follow, continuous rolls, held-RMB input,
aim isolation, keyboard flight during free look, view return and cancellation on
pause/focus/boarding transitions. The three bank/free-look city renders contain no
opaque back-face pixels with the vehicle's inside check enabled.
`speeder/tools/dynamics_check.gd` adds 199 checks for speed-dependent turning,
hover recovery at 30/60/144 Hz, combined loop/roll poses without camera tipping,
stable horizontal course, collision-limited authority, mouse axes at intermediate
speed, parking yaw/strafe and the berth handoff. Manual stationary pitch/roll,
Space-held manoeuvres, target catch-up, slow flight, blocked-rotation timeout and
idle/reset/free-look behaviour are included. The city recovery capture brakes
from 125 km/h, 35 degrees pitch and 140 degrees bank to a stationary upright hover;
the camera also levels and the subsequent berth handoff preserves that orientation.
`speeder/tools/steering_check.gd` adds 78 assertions for stiffness at 125/250/350 km/h,
physical turn rates, bounded/reversed aim, changing speed without new input,
30/60/144 Hz, banked and vertical camera axes, and unaffected RMB free look.
The final city turn reaches 349.5 km/h with a 350 km/h limit, 12.6 degrees of
visible bank, 5.4 degrees of target lead and zero camera-focus lag. Both chase and
cockpit renders have zero magenta opaque vehicle back-face pixels and no errors.
The manual-hover city capture holds Space at 0 km/h and pitches the nose to
64 degrees without translation. After steering is released, both body and camera
return upright at the same position. Both views have zero magenta opaque vehicle
back-face pixels and no script errors. See [manual hover](reference/manual_hover.png).
Physics setup copies
28 meshes (~683k triangles), taking about one second after city generation on the test Mac.

Entry and exit still switch between standing and seated poses; a climbing animation
is not part of this test. Hover assistance and speed-dependent angular control are a game flight model; aerodynamic lift and stall simulation are outside this test.
