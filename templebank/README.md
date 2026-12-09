# AUREL BANK

A steep, Maya-inspired stepped temple translated into the game's painted Art Deco.
Seven increasingly narrow masses rise from the city ground to a small classical
temple crown, with columns and a triangular pediment. The lower walls lean inward; broad upper setbacks hold gardens, a shopping
passage and the monumental bank entrance. These public spaces belong to the solid
building below them. The bank remains separate from AUREL RESERVE (`bank/`).

At the default city tuning, the public shopping street is on **L2, y80 m**. Its
**68 × 11 m** east–west passage is carved into the south side of the tier, under a
**14 m** ceiling, and opens onto the terraces at both ends. Three broad shop bays
face the route. An **88 × 74 m** lower terrace surrounds the inset building, with
small gardens and lanterns alongside the path.

The upper planted terrace is on **L3, y144 m**, supported by the **68 × 54 m** tier
below it. It frames the great bank portal and the AUREL BANK name. The sanctuary
rises to **y204 m**, followed by a narrower lantern tier with a tall lit window.
A small classical temple stands on its roof at **y226 m**, reaching **y246 m**:
**166 m above the public shopping street**, still below the city's taller towers.
At ground level (**−450 m**), the closed foundation is **120 × 104 m**. The heights
of public floors follow `openworld/plan.gd` when the city's layer spacing changes.

Press **1**, choose **M → AUREL BANK — Stepped gardens**, or launch with
`--scene=templebank`.

- **H**: overview of the stepped bank and its public terraces.
- **J**: close view of the shopping passage.
- **T**: upper garden terrace and bank entrance.
- **B**: complete building, from city ground to crown.
- **F**: toggle the city's haze preview.
- Mouse and **WASD**, **E/Q**: fly around the building using the shared style lens.

This is an exterior design scene with no permanent city lot or playable interior.
The bank portal and shop fronts imply interior rooms; the exterior passage is a
real open volume. The lower freight entrance is recessed into the south side at
**y0 m**. Thick stone parapets with restrained Deco reliefs follow the supported outer edges; the passage ends
remain open to the adjoining terraces. No city bridge connection is assigned yet.

The building uses the casino's red sky and fog-free design look. Slate-teal stone,
dark horizontal planes, broad Deco reliefs and sparse vertical window runs keep
the silhouette clear. Warmth is concentrated around the bank entrance, a few shop
windows and lanterns, with painted falloff on nearby surfaces. Dark foliage and
the game's existing coat-and-hat figures give the terraces a human scale.

`plan.gd` owns dimensions, tiers, public floors, garden beds and colours. The regions
separate the closed stepped foundation, facade and crown, inset shopping passage,
gardens, stone parapets and the small rooftop temple. `kit.gd` supplies closed geometry, painted spill and
closed detail geometry; the parapets derive their stone walls and colliders from the same boundary.

Render the views with `python templebank/tools/views.py --name review`; add
`--inside-check` for the closed-surface check. The four `*_full` views inspect the
entire building from south, southwest, east and north. `massing` shows the occupied
stack; `hero` and `mid_front` frame the public levels. `passage`, `passage_east`,
`gardens`, `garden_east`, `entry` and `service` inspect the human-scale places.
`east`, `west`, `rear`, `temple`, `roof`, `down` and `up` cover the side returns, upper planes
and undersides. `python templebank/tools/lit_share.py` compares warm-lit area with
the casino tower using `mid_front` and `front_full`.

On macOS, set `GODOT` to the Godot **4.7.2** executable. Windows uses the existing
hidden desktop renderer. Raw logs remain beside each generated frame in
`screenshots/templebank_work/`; failed renders and checks return a nonzero exit code.

Validated with Godot 4.7.2 on macOS: all 20 views render without errors or warnings;
the corresponding inside checks report **0 back-face pixels**. Physics probes pass
**111/111** checks, covering supported floors, person-sized passage sweeps, garden
routes, stone parapet faces/coping/corners, projecting portal stone and the small
temple's structural colliders. Switching from the city with **1** also passes.
Warm-lit area is **2.10% / 0.38%** (`mid_front` / `front_full`), versus the casino's
**2.72% / 1.22%** in the same comparison run.

![Stepped bank and small temple crown](preview/hero.jpg)
![Classical temple above the tall crown window](preview/temple.jpg)
![Inset shopping passage and stone parapets](preview/passage.jpg)
![Supported upper garden terrace](preview/gardens.jpg)

The [full contact sheet](preview/sheet.jpg) also shows every side, the deep city
foundation, passage exits, freight recess and roof planes.
