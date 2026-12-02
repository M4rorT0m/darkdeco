# Speeder workshop

Open with **1**, **M → Speeder workshop**, or `--scene=speeder`.
The original city remains available through **M → City** and `--scene=city`.

An empty, untextured slate floor with no walls, ceiling or fog surrounds one hovering
speeder. The design combines the broad roadster silhouette and exposed
front turbines of the user's yellow XJ6 images with the curved windscreen of the red
landspeeder. It uses the game's painted slate/teal palette and small amber lamps.

One NPC now occupies the driver's seat: the existing detective rig, at normal scale
with the established player outfit, both hands on the yoke and feet in the footwell.
The vehicle and all its controls are uniformly 20% smaller than the first occupied
pass; the NPC keeps his original size. Both seats sit 8 cm farther back and 3.2 cm
lower, with backrests reclined about 19 degrees. The driver's hips sit 9 cm above
the cushion; his 18-degree recline lowers his head by about 4.7 cm while adding room
between his torso and the yoke. Leg IK keeps his feet on the existing heel pads.
The pedals sit farther
forward to leave space for full-size shoes. The fixed seated pose follows the vehicle's hover. The
passenger seat stays empty. `--no-driver` shows the vehicle alone for comparison;
the unoccupied cockpit detail images below use that arrangement.

![Existing detective seated at the controls](reference/npc.png)

![Driver pose inside the cockpit](reference/npc_cockpit.png)

![Lower, slightly reclined driving position](reference/npc_profile.png)

The front is **−X**, the rear **+X**. The vehicle is about **6.6 × 2.5 m** in plan.
Two large forward turbines hang between narrow side strips and a low bumper.
The strips sit close to the intake envelope and blend into the body flanks.
Their recessed mouths contain broad fan vanes, dark center bullets and three casing
bands. Behind them are a low curved cowl, a deep two-seat cockpit, a wraparound
windscreen and a high rear deck that begins at roughly windscreen height behind the
cabin. It stays almost level for a short stretch before rolling softly into the round
tail. Two shallow headrest ridges follow that same gentle profile. One continuous amber
light bar follows both rear corners and joins across the centre of the tail. Its
6.4 cm face has a narrow bezel; **L** switches
the light and painted bezel spill together.

![Slim continuous rear light bar](reference/lightbar.png)

Short seat cushions leave deep separate footwells in front of both seats, with clear
space under the suspended dash.
Contoured backrests, head pads, seat rails, buckles and side armrests define the seats.
An aircraft-style two-horn yoke has curved grips, thumb controls and a stepped column.
Three analog instruments, two pedals, a central throttle and a passenger grab handle
complete the cabin. The actual scene was checked for an unscaled NPC, reachable
grips, supported soles and knee clearance after resizing.

![Two-seat cabin with recessed footwells](reference/cockpit.png)

![Aircraft-style yoke and analog instruments](reference/driver.png)

![Reference-based speeder, front quarter](reference/three_quarter.png)

![Raised rear deck and slim turbine-side strips](reference/side.png)

![High rear body rolling into the rounded tail](reference/rear.png)

![Cockpit, windscreen and exposed turbine arrangement](reference/top.png)

## Camera

**WASD** move, **E/Q** up/down, **mouse** look, **Shift** faster,
**wheel** change speed, **Tab/right mouse** release/capture the cursor,
**H** home, **V** style lens/free perspective, **F3** hints.

The home view fits the resized vehicle from the front quarter, with both intakes in view.
Speed starts at 3.4 m/s for working around one vehicle. The style lens keeps verticals
parallel; **V** enables full pitch for looking down onto the cockpit or inspecting
the underside. `--pose=x,y,z,yaw[,pitch]` and `--free` work for review shots.

## Implementation and scope

`model.gd` assembles reusable geometry, authored in model coordinates. Its `SCALE = 0.80`
is applied to a `Model` node beneath the unscaled hovering assembly; the driver is
its sibling, so he retains his normal size. The shadow and camera framing use the same
scale. `body.gd` supplies the curved shell and closed
cockpit well; `cockpit.gd` builds the seats as a separate offset assembly, plus footwells and controls, with the swept
steering assembly in `yoke.gd`. `engine.gd` builds the twin turbines; `windscreen.gd` supplies a curved,
closed glass shell; `rear_lights.gd` fits the lamps to the tail. The actor adds a gentle
±3.2 cm hover and handles the rear light switch. `driver.gd` attaches the existing rig
and reuses the casino's seated coat drape and arm reach. `set_rear_light(on)` is available to
future controls. Camera changes stay inside this scene's `camera.gd`.

This is a shape study for further refinement together. Entry/exit, vehicle
flight controls and city traffic follow after the form is agreed.

Review options: `--no-speeder`, `--no-driver`, `--no-rear-light`, `--shot-time=T`,
`--inside-check` (magenta back-face twins on opaque vehicle meshes). Check front,
rear, both sides, top and underside. The workshop's open background is intentional;
whole-frame background differences are not a hole test for this scene.
