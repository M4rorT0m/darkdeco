# AUREL BANK

A low, monumental bank branch at STATION WEST's level: a broad triangular temple,
eight faceted front columns, a deeply framed central entrance and four tall civic
lanterns. The AUREL BANK name sits on the entablature; shallow stone sunrise reliefs
decorate the pediments. It is a separate building from AUREL RESERVE (`bank/`).

At the default city tuning, the public forecourt is on **L2, y80 m**. Twelve broad
steps rise to the portico at **y83 m**. The column hall reaches **y123 m**, the
entablature **y133 m**, and the pediment ridge **y151 m**: **71 m above the forecourt**,
close to the lower station's hall and sign composition. The temple is **116 m wide**;
the supporting forecourt is **120 × 102 m**. Its closed city foundation descends to
the common ground at −450 m. Heights follow `openworld/plan.gd` when the layers change.

Press **1**, choose **M → AUREL BANK — Temple branch**, or launch with `--scene=templebank`.

- **H**: overview of the temple and lantern forecourt.
- **J**: close view of the monumental entrance.
- **B**: overview of the occupied lower house and its service levels.
- **F**: toggle the city's haze preview.
- Mouse and **WASD**, **E/Q**: fly around the building using the shared style lens.

This is an exterior design scene with no assigned city lot and no playable interior.
The building uses the casino's red sky and fog-free design look. Slate-teal stone,
dark roof planes, one warm entrance and sparse side windows follow darkdeco-style.
All figures use the existing coat-and-hat rig. The forecourt perimeter is closed
until a real city approach is assigned; the upper railing opens only at the stair.

The lower house is dressed on all four sides. Each face has five mostly dark
vertical window groups with three short illuminated sections, two large stone
chevron reliefs and paired service pipes. Four bracket-supported loading decks sit
at staggered heights: south **y0 m**, east **−108 m**, north **−216 m**, and west
**−63 m** at the default tuning. Their warm glazed service entrances, crates and
small figures give the foundation a working scale. Each deck is 22 m wide and
projects 9 m from its wall, with a continuous perimeter barrier.

`plan.gd` owns dimensions and colours. The regions divide responsibility between
the foundation/stair, hall/columns/entrance, roof/sign, forecourt/lanterns/rails,
lower facade details and service docks.
`kit.gd` supplies closed geometry, painted spill and boundary rails with colliders.

Render the views with `python templebank/tools/views.py --name review`; add
`--inside-check` for the closed-surface check. The views include the complete
foundation from all four sides and closer temple, entry and roof compositions.
The `lower_hero`, `base_south/east/north/west`, `service_dock` and `service_rear`
views inspect the lower house and its loading decks.
`python templebank/tools/lit_share.py` compares warm-lit area with the casino tower.
On macOS, set `GODOT` to the Godot 4.7.2 executable. Windows uses the existing hidden
desktop renderer. Raw logs remain beside each generated frame in
`screenshots/templebank_work/`; failed renders and checks return a nonzero exit code.

Validated on macOS with Godot **4.7.2**, Forward+ / Metal:

- Thirteen current foundation, dock and full-building views: inside check **0 magenta
  pixels, 0 script errors/warnings**. The original temple views passed eleven views too.
- Twenty physics rays: forecourt, stair slope, open central approach, perimeter and
  stair-side rails, column bases, portal jambs, lantern bases and roof support all pass.
- Fifty-six further physics rays cover all four loading decks: floors, routes, three
  rail edges, doors, jambs, canopy surfaces, crates, brackets and unsupported air.
- Warm-lit share: **1.99% mid_front / 0.57% front_full**; casino reference in the same
  run: **2.72% / 1.22%**. Most warmth belongs to the one entrance and bank name.
- Casino tower, THE COURIER, city and open-world temporary building load: clean starts.
  The test uses `--buildings-test=res://templebank/scene.gd`; no permanent lot is changed.

![Temple branch](preview/hero.jpg)
![Entrance and lanterns](preview/entry.jpg)
![Temple views](preview/sheet.jpg)
![Occupied lower house](preview/base_sheet.jpg)
![South loading deck](preview/service_dock.jpg)
