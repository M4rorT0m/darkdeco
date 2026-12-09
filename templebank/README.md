# AUREL BANK

A painted Art Deco bank with a continuous vertical city base and an Aztec-inspired
garden pyramid above it. Four main masses form the composition: the straight base,
the shopping tier, the sloping bank sanctuary and the smaller lantern tier. A small
classical temple crowns the top. The shopping passage and Babylon-inspired garden
terraces are integrated into the supported upper setbacks. This bank remains
separate from AUREL RESERVE (`bank/`).

The **192 × 152 m** base rises vertically from city ground (**−450 m**) to the
shopping terrace at **L2, y80 m**. Its uninterrupted lower silhouette keeps the same
footprint throughout. Above the passage, the main side flanks incline **20–22°
from vertical**, with front and rear flanks at approximately **17°**. Broad ribs
follow these upper slopes. The smaller lantern tier is more upright.

At default city tuning, the main masses have these dimensions:

| Height | Lower footprint | Upper footprint |
|---|---|---|
| y−450–80 m | 192 × 152 m | 192 × 152 m |
| y80–144 m | 168 × 128 m | 116 × 88 m |
| y144–204 m | 92 × 68 m | 48 × 32 m |
| y204–226 m | 44 × 30 m | 34 × 28 m |

The shopping street is on **L2, y80 m**. Its **168 m** wide frontage contains an
inset east–west passage **16 m** deep, under a **14 m** ceiling, with three broad
shop bays and open ends joining the terrace. The surrounding **192 × 152 m**
setback has **12 m** deep side and front garden walks, supported by the vertical
base beneath it.

The upper planted terrace is on **L3, y144 m**, supported by the **116 × 88 m**
tier below it. The setback is **12 m** wide at the sides and **10 m** at the front
and rear. It frames the great bank portal and the AUREL BANK name. The sanctuary
rises to **y204 m**, followed by a narrower lantern tier with a tall lit window.
The small classical temple stands at **y226 m** and reaches **y246 m**:
**166 m above the public shopping street**. Its six front columns and triangular
pediments remain a small symbol at the top of the composition.

Public floor heights follow `openworld/plan.gd` when the city's layer spacing
changes. The stated wall angles use the default spacing.

Press **1**, choose **M → AUREL BANK — Stepped gardens**, or launch with
`--scene=templebank`.

- **H**: the upper pyramid, showing its inclined flanks and garden setbacks.
- **J**: the shopping passage and its planted lower terrace.
- **T**: the upper garden terrace and bank entrance.
- **B**: the complete building, including the continuous vertical city base.
- **F**: toggle the city's haze preview.
- Mouse and **WASD**, **E/Q**: fly around the building using the shared style lens.

This is an exterior design scene with no permanent city lot or playable interior.
The bank portal and shop fronts imply interior rooms; the exterior passage is a
real open volume. The lower freight entrance is an alcove in the south wall at
**y0 m**, with its floor contained inside the vertical base. Thick stone parapets
follow the supported garden edges; the passage ends remain open to the adjoining
terraces. No city bridge connection is assigned yet.

The building uses the casino's red sky and fog-free design look. Slate-teal stone,
dark horizontal planes, broad Deco reliefs and sparse tall window strips keep the
silhouette clear. Warmth is concentrated around the bank entrance, a few shop
windows and lanterns, with painted falloff on nearby surfaces. Dark foliage and
the game's existing coat-and-hat figures give the terraces a human scale.

`plan.gd` owns dimensions, tiers, public floors, garden beds and colours. The regions
separate the closed foundation, facade, inset shopping passage, gardens, stone
parapets and rooftop temple. `kit.gd` supplies closed detail geometry and painted
spill; each parapet's stone wall and collider use the same boundary.

Render the views with `python templebank/tools/views.py --name review`; add
`--inside-check` for the closed-surface check. The four `*_full` views inspect the
entire building from south, southwest, east and north. `massing` includes more of
the vertical support; `hero` and `mid_front` focus on the occupied upper pyramid
and the top of its base. `passage`, `passage_east`, `gardens`, `garden_east`, `entry`
and `service` inspect the occupied places. `east`, `west`, `rear`, `temple`, `roof`,
`down` and `up` cover the side returns, upper planes and undersides.
`python templebank/tools/lit_share.py` compares warm-lit area with the casino tower
using `mid_front` and `front_full`.

On macOS, set `GODOT` to the Godot **4.7.2** executable. Windows uses the existing
hidden desktop renderer. Raw logs remain beside each generated frame in
`screenshots/templebank_work/`; failed renders and checks return a nonzero exit code.

Validated with Godot **4.7.2** on macOS: all **20 views** render without errors or
warnings and report **0 back-face pixels** in the inside check. **198/198 physics
checks** pass, including constant-width base faces at multiple heights, the
absence of lower ledges, the enclosed service floor and its parapet joints, plus
the unchanged upper passage, gardens, planters and temple.
Gap-colour views of the complete base, overview and freight alcove show no unintended
openings. Warm-lit area is **0.71% / 0.18%** (`mid_front` / `front_full`), below the
unchanged casino reference of **2.72% / 1.22%**.

![Garden temple above the continuous vertical base](preview/hero.jpg)
![Supported garden terrace](preview/gardens.jpg)

The [full contact sheet](preview/sheet.jpg) also shows the straight base from all
sides, the shopping passage, enclosed freight court and temple crown.
