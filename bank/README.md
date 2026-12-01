# AUREL RESERVE

A broad bank with rounded corners, two occupied setbacks and a Roman temple on the roof.
The temple keeps an 82 m frontage above an 86 m upper tier. Its ridge is at **377 m** above
L1 with the default city tuning, below L6 (412 m); the deep foundation runs to -450 m.
The lower tiers are 112 / 100 / 86 m wide. All layer heights follow `openworld/plan.gd`.

Press **4**, choose **M → AUREL RESERVE — Bank**, or launch the project with `--scene=bank`.

- **H**: overview using the style lens.
- **J**: public forecourt on L3, with a monumental entrance and three figures.
- **T**: rooftop temple, six columns per front, pediment scales and AUREL lettering.
- **B**: east-facing VAULT air dock on L4, an idle hovering armored car and an attendant.
- **F**: preview the city's haze. WASD and E/Q fly as in the other building scenes.

The design scene uses the casino's red sky and fog-free backdrop. Slate-teal masonry,
dark roof planes, sparse narrow windows and painted amber spill follow darkdeco-style.
Figures reuse `scripts/actors/person_rig.gd`. The car is a small local closed silhouette;
its idle hover is cosmetic. The bank is an exterior design scene, with no playable interior.

`plan.gd` owns dimensions, seams and colors. `kit.gd` supplies closed rounded prisms,
window spill, and a single rail path for visible geometry and colliders. The terrace
boundaries are the union of the lower tier footprint and the attached platform; the
air gate is the only opening in the dock perimeter. `foundation`, `body`, `terraces`
and `temple` can be built separately. Roof and setback floors have collision support.

No existing city lot is replaced. The standard installer can build the same regions and
actors via `--scene=openworld --buildings-test=res://bank/scene.gd` for an in-city preview.

## Rendering and checks

Use Godot 4.7.2. On macOS, set `GODOT` to the installed application executable; Python needs
Pillow and NumPy. Windows keeps the existing hidden-desktop `tools/shot.py` path.

```sh
python bank/tools/views.py --name bank
python bank/tools/views.py --name bank --inside-check
python bank/tools/lit_share.py --tag bank
```

Views include the four full-height sides, the occupied tiers, temple, public entrance, dock,
and elevated/lower views of seams and terraces. The render helper saves per-view logs on
macOS and reports process failures. `--no-figures` and `--no-aircar` hide the local actors.

Validation on macOS, Godot 4.7.2 / Metal Forward+: all eleven inside-check views have
0 magenta pixels and clean logs. The scene-menu self-test passes, including a real
scene reload. Casino, Courier, original city and the bank's open-world test install
start without errors or warnings. Six gap-color views were inspected: the only enclosed
background areas are the intended gaps between the temple columns; walls and terraces
are continuous. Warm lit share: bank **2.38% / 0.80%**, casino **2.73% / 1.22%**
(`mid_front` / `front_full`, each scene's standard view).

![Occupied tiers](preview/overview.jpg)
![Temple in the city, temporary installer preview](preview/city.jpg)
