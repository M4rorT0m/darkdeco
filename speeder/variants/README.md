# Speeder body workshop

Open **M → MORE → Tests and dev → Speeder · Karosserie-Werkstatt** or run
`--scene=coachwork`. To try Atlas in the [city](../../openworld/speeder/README.md),
press **7**. You start on foot beside Atlas and the original speeder at MERIDIAN.
Press **8** for the [test pier](../README.md#three-car-test-pier) with all three cars.
Walk to the side of either car and press **F** to board the nearer one.
**R** resets both cars and returns you to Atlas on foot.

| Model | Body |
|---|---|
| Atlas · Tourer | Tall split screen, second bench, folding fabric roof and two hinged front doors. The crowned bonnet has upright louvres and three exposed exhaust pipes on each side. Each uninterrupted rear quarter covers one long turbine. |
| Velour · Roadster | Open two-seater with a swept screen, a lower domed bonnet, three tapered side vents, a scalloped door line and a narrow boat tail. |
| Speedster · Original | The existing twin-turbine speeder, included for comparison. |

The front intakes sit ahead of the fenders. Each has a rolled rim, a recessed
throat, swept fan blades and a central spinner. The engine shoulders follow
the fender curves while the rounded lower casings project below and outboard.
The inboard faces clear the footwells. The rear pods end in slim exhaust grilles.
On Atlas, one round amber lamp sits above each outlet. **L** switches both
lamps together. Their dark lenses and metal bezels remain visible when off.

The Atlas bonnet rises gently into a higher windscreen base. Its bright
shoulder trim continues along the tops of the doors. The front roof bow
meets the raised frame while the seats, eye point and controls stay in place.
On each side, three pipes converge above the front fender. A single downpipe
passes through the cover and curves beneath the running board to the rear
turbine. In the workshop and on city decks the lowest turbine floats 10 cm
above the ground.

![Three Atlas pipes merging above the front fender](reference/atlas_collector.png)

## Compare and fly

| Key | Workshop |
|---|---|
| J / K | Previous / next body at the current camera position |
| C | Atlas only. Fold or deploy the roof, including in flight |
| T | Atlas only. Open or close both front doors in the workshop or while seated at the berth |
| WASD, Q / E, mouse | Move around the vehicle, descend / ascend, look around |
| Shift, wheel | Move faster / change camera speed |
| H | Return to the front three-quarter view |
| V | Switch between the style lens and freely pitched perspective |
| Enter | Fly the selected body at the practice jetty |
| Backspace | Return to the same body and inspection view |
| Tab, F3, M | Release cursor, toggle hints, open the scene menu |

Press C or T again to reverse an animation in progress. The Atlas starts open.
Four folding sections settle behind the bench, with the padded header on top.
The rear window pivots with the last bow. Bound canvas panels wrap forward
beside the rear bench and slide back onto the deck as the roof folds.
The selected roof position carries into the flight trial. Doors start shut there.
Undocking with open doors closes them before the berth gate rises. If a door
is moving, F waits for the swing to finish before placing the walker on the deck.

In flight the [shared speeder controls](../README.md#playtest-controls) take over.
**W/S** flies forward / backward. Below **60 km/h**, **A/D** moves sideways.
At **60 km/h** and above, hold **A/D** to roll left or right and release
to stop spinning. Hold **Q** or **E** to turn
smoothly through 360° and beyond, even in a hover. Use **Space** or **↑** to
climb and **Shift** or **↓** to descend. Tap **←/→** at 60 km/h forward speed or
more for one roll. The body rocks gently after a sideways move, banks into turns
and eases out of a bank on a steady course. It holds the bank through
turns, loops and steep dives even when mouse input pauses.

In either camera view, move the mouse left or right to steer and up or down to
pitch. The initial climb limit is **42°**. At **250 km/h** or after a steep
dive, hold **W** and keep steering up through vertical for a loop.
Diving can raise actual speed to **380 km/h** at the full wheel setting.
See the [shared flight controls](../README.md) for entry speeds and recovery.

Press **Space** to undock and hold it to climb once clear. **Ctrl** brakes to
a hover, including on approach. **F** docks, enters or exits. **V** switches to
the cockpit, where the central needle shows measured km/h. The wheel adjusts
the 5–350 km/h limit. Hold the right mouse button to look around. **R** resets
the trial.

The centre dial follows the measured speed, including braking and reverse.
The fuel and temperature gauges, indicator lamps and winged clock are decorative.

![Atlas cockpit at 125 km/h](reference/atlas_cockpit.png)

```sh
"$GODOT" --path . -- --scene=coachwork
"$GODOT" --path . -- --scene=coachwork --variant=streamliner
"$GODOT" --path . -- --scene=coachwork --variant=tourer --flight
```

Only one vehicle receives input at a time. Switching bodies or returning from
a trial restores the camera pose, lens and speed. Leaving through the scene
menu clears the view and flight mode while retaining the last selected body.

## Implementation and checks

`profile.gd` interpolates cross sections for the body, bonnet, running boards
and engine casings. Trim follows the same surfaces. The original seats, yoke,
gauges and full-size detective use their existing anchors. The vehicle fits a
roll-safe cylinder around the scaled vertices of the new body and driver at the
existing pivot. For the two wider bodies, the complete practice jetty, rails
and colliders move 0.24 m outward. The original uses its normal berth.

On macOS, run the integration and native input checks with Godot 4.7.2.

```sh
"$GODOT" --headless --path . --fixed-fps 60 --script res://speeder/variants/check.gd -- --no-hud
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/interaction_check.gd -- --hud
```

The first check compares flight traces, driver anchors, collider coverage and
boarding for all three models. The second replays selection, camera restoration,
boarding, undocking and flight controls. It writes captures to the ignored
`screenshots/coachwork/` folder. On Windows use the hidden-desktop runner.

For visual review use `--inside-check` from the front, front quarter, sides,
rear, above and below. Add `--hide=floor` for the underside. With `--gap-color`
the empty background and clear glass should show the test colour.
For stills with `--shot`, use `--atlas-roof=0.5` for a half-folded roof or
`--atlas-roof=1 --atlas-doors=1` for the closed roof and open front doors.

![Atlas open tourer with recessed intakes](reference/tourer.png)

![Atlas rear lamps and recessed exhausts](reference/atlas_lamps.png)

![Earlier Atlas rear window and open front doors](reference/tourer_doors.png)

![Velour roadster with a low bonnet and swept screen](reference/streamliner.png)

![Velour side view showing the continuous fender and turbine profile](reference/streamliner_side.png)
