# AUREL BANK

A broad Aztec-inspired pyramid translated into the game's painted Art Deco. Its
seven tiers have clearly inclined stone flanks, with deep setbacks carrying
Babylon-inspired garden terraces. The upper silhouette finishes with a small
classical temple. The shopping passage, gardens and bank entrance sit within the
supported building mass. This bank remains separate from AUREL RESERVE (`bank/`).

The public pyramid is **264 m wide and 208 m deep at y0 m**, narrowing to the
**34 × 28 m** temple support at **y226 m**. The principal side walls incline
**20–24° from vertical**; the corresponding front and rear walls incline
**17–19°**. Broad ribs follow these slopes, so the taper is visible across each
face as well as in the outline. The smaller upper lantern tier is more upright.

At default city tuning, the main tiers have these dimensions:

| Height | Lower footprint | Upper footprint |
|---|---|---|
| y0–80 m | 264 × 208 m | 192 × 152 m |
| y80–144 m | 168 × 128 m | 116 × 88 m |
| y144–204 m | 92 × 68 m | 48 × 32 m |
| y204–226 m | 44 × 30 m | 34 × 28 m |

The shopping street is on **L2, y80 m**. Its **168 m** wide frontage contains an
inset east–west passage **16 m** deep, under a **14 m** ceiling, with three broad
shop bays and open ends joining the terrace. The surrounding **192 × 152 m**
setback has **12 m** deep side and front garden walks, supported by the sloping
tier beneath it.

The upper planted terrace is on **L3, y144 m**, supported by the **116 × 88 m**
tier below it. The setback is **12 m** wide at the sides and **10 m** at the front
and rear. It frames the great bank portal and the AUREL BANK name. The sanctuary
rises to **y204 m**, followed by a narrower lantern tier with a tall lit window.
The small classical temple stands at **y226 m** and reaches **y246 m**:
**166 m above the public shopping street**. Its six front columns and triangular
pediments remain a small symbol at the top of the composition.

The lower city foundation continues the taper down to a **520 × 420 m** footprint
at ground level (**−450 m**). Public floor heights follow `openworld/plan.gd` when
the city's layer spacing changes. The stated wall angles use the default spacing.

Press **1**, choose **M → AUREL BANK — Stepped gardens**, or launch with
`--scene=templebank`.

- **H**: the broad public pyramid, showing its inclined flanks and garden setbacks.
- **J**: the shopping passage and its planted lower terrace.
- **T**: the upper garden terrace and bank entrance.
- **B**: the complete building, from the broad city foundation to the temple.
- **F**: toggle the city's haze preview.
- Mouse and **WASD**, **E/Q**: fly around the building using the shared style lens.

This is an exterior design scene with no permanent city lot or playable interior.
The bank portal and shop fronts imply interior rooms; the exterior passage is a
real open volume. The lower freight entrance is recessed into the south slope at
**y0 m**. Thick stone parapets follow the supported outer edges; the passage ends
remain open to the adjoining terraces. No city bridge connection is assigned yet.

The building uses the casino's red sky and fog-free design look. Slate-teal stone,
dark horizontal planes, broad Deco reliefs and sparse tall window strips following the inclined walls keep
the silhouette clear. Warmth is concentrated around the bank entrance, a few shop
windows and lanterns, with painted falloff on nearby surfaces. Dark foliage and
the game's existing coat-and-hat figures give the terraces a human scale.

`plan.gd` owns dimensions, tiers, public floors, garden beds and colours. The regions
separate the closed sloping foundation, facade, inset shopping passage, gardens,
stone parapets and rooftop temple. `kit.gd` supplies closed detail geometry and
painted spill; each parapet's stone wall and collider use the same boundary.

Render the views with `python templebank/tools/views.py --name review`; add
`--inside-check` for the closed-surface check. The four `*_full` views inspect the
entire building from south, southwest, east and north. `massing` includes the lower
sloping tiers; `hero` and `mid_front` frame the whole public pyramid from y0 to the
temple. `passage`, `passage_east`, `gardens`, `garden_east`, `entry` and `service`
inspect the occupied places. `east`, `west`, `rear`, `temple`, `roof`, `down` and
`up` cover the side returns, upper planes and undersides.
`python templebank/tools/lit_share.py` compares warm-lit area with the casino tower
using `mid_front` and `front_full`.

On macOS, set `GODOT` to the Godot **4.7.2** executable. Windows uses the existing
hidden desktop renderer. Raw logs remain beside each generated frame in
`screenshots/templebank_work/`; failed renders and checks return a nonzero exit code.

Validated on macOS with Godot **4.7.2**: all **20 views** render without errors or
warnings; all 20 inside checks report **0 back-face pixels**. **157/157 physics
checks** pass, including the inclined mass surfaces/normals, 186 m person-sized
passage sweeps, garden routes, all 14 planters, stone parapet/coping/corner
collisions, the freight court and temple structure. Switching from the city with
**1** also opens the bank and its new overview correctly.
Gap-colour views of the overview, passage exit and roof setbacks show no unintended
openings. Warm-lit area is **0.57% / 0.09%** (`mid_front` / `front_full`), versus
the casino's **2.72% / 1.22%** in the same comparison run.

![Broad pyramid with inclined Art Deco flanks](preview/hero.jpg)
![Shopping passage carved into the sloping mass](preview/passage_east.jpg)
![Planted upper terrace and solid stone parapets](preview/gardens.jpg)

The [full contact sheet](preview/sheet.jpg) also shows the whole city foundation,
all four sides, the smaller temple crown and the roof planes.
