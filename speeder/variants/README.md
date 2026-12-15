# Speeder body workshop

Open **M → MORE → Tests and dev → Speeder · Karosserie-Werkstatt** or run
`--scene=coachwork`. Press **J / K** to compare models at the same camera pose.
**Enter** starts a flight with the selected car. **Backspace** restores the workshop.

Press **8**, then **P** on foot to see the whole row on the [test pier](../README.md#three-car-test-pier).
Walk up to any bay and press **F**. **R** returns everyone to their starting place.
Press **7** to try Atlas and the original speeder at MERIDIAN in the [full city](../../openworld/speeder/README.md).
Walk to the side of either car and press **F** to board the nearer one.
**R** resets both cars and returns you to Atlas on foot.

## Ten new bodies

![Ten new speeders in the body workshop](reference/fleet.jpg)

The table follows the workshop order after the original three. Each ID works
with `--variant=`, for example `--scene=coachwork --variant=eclipse`.
The historical references informed the proportions. The little Lido also
borrows the low stance of the 1953 Spyder, just outside the 1915–1950 period.

| Model and ID | Body and drive | Design reference |
|---|---|---|
| Lido · `lido` | Short nose, wide oval intakes, a curved screen and twin headrest fairings. | [Porsche 356 No. 1](https://newsroom.porsche.com/en/history/porsche-356-no-1-roadster-world-tour-16789.html) and [550 Spyder](https://newsroom.porsche.com/en/innovation/engineering/porsche-four-cylinder-flat-engine-history-12270.html) |
| Flèche · `fleche` | Outboard engines on exposed wishbones, a single aero screen and a pointed tail. | [Bugatti Type 35](https://newsroom.bugatti.com/en/press-releases/bugatti-type-35-the-race-where-it-all-began-exactly-100-years-ago) |
| Éclipse · `eclipse` | Upward-facing fans in the front wings and a bright spine over split glass. | [Bugatti Type 57 SC Atlantic](https://newsroom.bugatti.com/press-releases/bugatti-type-57-sc-atlantic-a-style-icon) |
| Motte · `motte` | Four stubby, round pods under separate visors and a fabric roof insert. | [Fiat 500 Topolino](https://www.stellantisheritage.com/fr-fr/heritage/histoires/fiat-topolino) |
| Regent · `regent` | A long bonnet, open chauffeur’s seat, enclosed rear salon and long swept nacelles. | [Bugatti Type 41 Royale](https://newsroom.bugatti.com/en/press-releases/bugatti-legends-type-41-la-royale-a-royal-vehicle) |
| Orion · `orion` | Recessed intakes under overhanging brows, three headlights and a centre fin. | [Tatra T87](https://www.lanemotormuseum.org/collection/cars/item/tatra-t-87-saloon-1947/) |
| Porter · `porter` | Single cab and a ribbed open bed between the long rear wings. | [Ford Model A DeLuxe Pickup](https://www.thehenryford.org/collections/explore/artifact/487932) |
| Courier · `courier` | Rounded box intakes, ribbed steps and a raised mail compartment with twin doors. | [Citroën Type H](https://www.media.stellantis.com/de-de/citroen/press/der-citroen-typ-h-der-beruhmteste-transporter-der-marke) |
| Cistern · `cistern` | Two outboard front engines and four staggered outlets beside a banded oval tank. | [Dodge Airflow tank truck](https://www.thehenryford.org/collections/explore/artifact/151653) |
| Aerobus · `aerobus` | Deep side ducts with slanted gills, a glazed passenger cabin and a MERIDIAN destination board. | [Yellow Coach Silversides](https://pacbus.org/see-also/silverside/) |

## Original workshop bodies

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
| L | Switch the rear lamps on or off |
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
existing pivot. For the coachbuilt bodies, the complete practice jetty, rails
and colliders move 0.24 m outward. The original uses its normal berth.

`coach.gd` mounts the shared cockpit, fans and lighting. The individual shapes
live in `sport.gd`, `saloon.gd` and `utility.gd`. The latter two have matching
`*_gear.gd` files for the ducts and engine housings. All models use the same
flight controller. Only Atlas has working doors and a folding roof.

On macOS, run the integration and native input checks with Godot 4.7.2.

```sh
"$GODOT" --headless --path . --fixed-fps 60 --script res://speeder/variants/check.gd -- --no-hud
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/interaction_check.gd -- --hud
```

The first check compares flight traces, driver anchors, collider coverage and
boarding, equipment and rotor fit for all 13 models. The second replays selection, camera restoration,
boarding, undocking and flight controls. It writes captures to the ignored
`screenshots/coachwork/` folder. On Windows use the hidden-desktop runner.

For visual review, capture seven angles per car in a single run.

```sh
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/views.gd -- --variants=lido,eclipse --views=quarter,side,rear
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/views.gd -- --inside-check --gap-color=#00ff00 --hide=floor
```

Omit both filters to capture every car and angle. Images go to
`screenshots/coachwork/views/` or `screenshots/coachwork/inside/`.
The inside check highlights exposed back faces in magenta. Add `--hide=floor` for the underside. With `--gap-color`
the empty background and clear glass should show the test colour.
For stills with `--shot`, use `--atlas-roof=0.5` for a half-folded roof or
`--atlas-roof=1 --atlas-doors=1` for the closed roof and open front doors.

![Atlas open tourer with recessed intakes](reference/tourer.png)

![Atlas rear lamps and recessed exhausts](reference/atlas_lamps.png)

![Earlier Atlas rear window and open front doors](reference/tourer_doors.png)

![Velour roadster with a low bonnet and swept screen](reference/streamliner.png)

![Velour side view showing the continuous fender and turbine profile](reference/streamliner_side.png)
