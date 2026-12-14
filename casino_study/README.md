# Casino building study

Open **M → MORE → Casino — building study** or start with `--scene=casino_study`.
The guest arch faces south and the service doors face east. This standalone design uses
the casino references in `tower/reference/` and the `darkdeco-style` skill.

At the default city settings it is **1,200 m tall**, from ground **−450 m** to mast **750 m**,
inside a **120 × 120 m** lot. Heights follow `openworld/plan.gd`. The guest doors are at L7
(480 m) and the service doors at L2 (80 m). Both entrances are closed. The study has
no exterior walks, balconies, docking platforms, neighbours or traversable interior.
The open world keeps its original casino tower.

The camera starts with the entire building visible. **H** returns to the full view.
Use **J** for the guest arch, **O** for the service side and **C** for the crown. Fly with **WASD**,
**Q/E** for down/up, **Shift** for speed, and **Tab** to release the mouse. **F** toggles
the optional city-haze preview. The default style lens keeps verticals vertical.

Edit `plan.gd` for dimensions, `regions/foot.gd`, `body.gd`, `front.gd` and `crown.gd`
for the four parts. `kit.gd` contains closed solids and painted light.

## Checks

The Python tools require Pillow and NumPy. They render through the hidden desktop
on Windows and use the installed Godot 4.7.2 runtime with Metal on macOS.

```sh
python casino_study/tools/views.py --name review
python casino_study/tools/views.py --name review --inside-check
python casino_study/tools/lit_share.py --tag review
```

Rendered views and logs go to the ignored `screenshots/casino_study_work/` folder.
`preview/design.jpg` shows the design from the original pull request.

On macOS, set `GODOT` to the Godot executable to run the geometry and camera checks.

```sh
"$GODOT" --headless --path . --script res://casino_study/tools/check.gd -- --scene=casino_study
```
