# Speeder body workshop

**1** or **M → Speeder · Karosserie-Werkstatt** opens the empty workshop.
AUREL BANK remains available through M. Scene 7 retains the existing speeder.

Two new wheel-less body studies interpret the supplied Mercedes references:

- **Atlas / Tourer:** tall radiator face, long bonnet, upright split windscreen,
  open rear passenger bench and folded roof; broad flowing fenders cover four exposed turbines.
- **Velour / Roadster:** lower two-seat cabin, long narrow bonnet, swept fenders and
  tapering boat tail, with four exposed turbines below the swept fenders.
- **Speedster / Original:** the existing twin-turbine speeder, for comparison.

The turbines reuse the original speeder engine at 70% intake diameter: open recessed
fans, centre bullets, casing bands and ribs. Their exposed housings keep the designs
clearly science-fiction, rather than replicas of historical cars.

The palette stays painted slate/teal with small amber lamps. The existing full-size
detective, front seats, footwells, yoke and gauges retain their established fit.

| Key | Workshop |
|---|---|
| J / K | Previous / next body |
| WASD, Q / E, mouse | Move around the vehicle |
| Shift, wheel | Move faster / change camera speed |
| H | Home view |
| V | Switch style lens / freely pitched perspective |
| Enter | Fly the selected body at the existing practice jetty |
| Backspace | Return from the flight trial to the workshop |
| Tab, F3, M | Release cursor, hints, scenes |

Flight uses the unchanged `speeder/actors/roadster.gd` and `speeder/camera.gd`:
W/S thrust, wheel 5–350 km/h, A/D roll, local mouse yaw/pitch, Q/E height,
Space brake/undock, F dock/enter/exit, V cockpit, held RMB free look, R reset.
Quiet-input upright recovery, turn stiffness and camera behaviour are unchanged.
The variant collision cylinder is fitted to actual model and driver vertices around
the existing pivot. Only its dimensions differ to cover the longer body.

```
Godot --path . -- --scene=coachwork
Godot --path . -- --scene=coachwork --variant=streamliner
Godot --path . -- --scene=coachwork --variant=tourer --flight
```

The workshop uses one vehicle at a time, so only one controller reads input.
`session.gd` remembers the choice and mode during scene reloads. The base vehicle's
model construction is a small overridable method; the original default and city
model are unchanged. New geometry, camera wrapper and selector live in this folder.

The integration check passes **74 assertions**: all three selections, original seated
anchors, full mesh coverage by the final collider, clear dock placement, camera/boarding
behaviour and identical sampled flight traces under the same thrust, mouse and roll input.
Twelve Forward+ round-trip review views (front, rear, both sides, top and underside for
each new body) contain **zero magenta back-face pixels** and no script errors or warnings.
The floor is omitted for underside review; the empty background is intentional.

```sh
"$GODOT" --headless --path . --script res://speeder/variants/check.gd -- --no-hud
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/interaction_check.gd -- --hud
```

The native input run passes **29 assertions**, including J/K selection and wraparound,
Enter/Backspace transitions, cockpit switching, boarding, undocking, forward thrust,
speed wheel and held-RMB free look. The harness restores capture with Tab if the OS
releases the off-screen test window during a scene change.

Native input and cockpit captures are written to ignored `screenshots/coachwork/`.
On Windows run native checks through the existing hidden-desktop runner.

![Atlas open tourer with four exposed turbines](reference/tourer.png)

![Velour roadster with the smaller original-style turbines](reference/streamliner.png)
