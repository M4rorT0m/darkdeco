# Dark Deco — Design

## Intent
Turn the concept painting `reference/concept.jpg` into a small playable Godot scene. The
fixed-camera view should match the painting so closely that a screenshot and the painting
side by side are hard to tell apart. A streamliner crosses the viaduct, a few people walk
the walkways, and the player can steer one of them.

## Approach (chosen by the user: real 3D, matched camera)
Considered:
1. **2D painted layers.** Every shape is traced in screen space and characters are scaled
   along hand-placed paths. This gives the closest pixel match, but the camera can never move.
2. **3D scene with a calibrated camera (chosen).** Real geometry, fog, lights and post-process,
   with the camera solved from the painting's perspective. It can be extended later; a
   pixel-exact match is harder.

## How the match is achieved
* **Camera solved from the painting.** Verticals stay vertical and the bridges stay
  horizontal, so the camera uses one-point perspective with zero pitch and yaw. Depth lines
  converge at pixel (530, 440). An off-axis frustum (Godot `PROJECTION_FRUSTUM` +
  `frustum_offset`) reproduces that shift. The focal length is 1000 px: it makes the
  railing-post spacing on the frontal bridge and on the receding walkway agree (2.15 m).
  Camera height is 5.2 m above the walkway: it makes the walker 1.8 m tall. Marker tests
  land on the target pixels exactly.
* **Authoring in pixel space at a depth.** `scripts/builder.gd` unprojects concept pixels
  at a chosen depth, so geometry lands on the painting's edges by construction. The scene is
  still real, mostly axis-aligned 3D. Forced perspective (`loft_px`) is used only where the
  painting's perspective is inconsistent.
* **Painted shading.** Faces carry their sRGB color per facing direction as vertex color and
  are emitted flat (`deco_surface`). Real omni and spot lights add warm light, scaled by each
  surface's lamp receptivity. Lit windows use a procedural mullion shader. Glows and
  overlays are additive or alpha painted light.
* **Atmosphere.** Custom exponential + height fog (`shaders/fog.gdshaderinc`) runs in every
  material through the `FOG` output. The builder mirrors the fog math, so `unfog()` turns a
  color sampled from the painting into the base color that renders exactly that color.
* **Final filter.** `shaders/postfx.gdshader` adds slight softening, grading and optional
  texture. In game, F1/F2 compare against the painting (split screen or crossfade).

## Structure
* `scripts/main.gd` entry and screenshot mode; `look.gd` + `look_params.gd` camera,
  environment, fog and filter; `world.gd` builds `regions/*.gd`; `actors/` holds the train
  and people.
* One owner per region file. `docs/WORLD_PLAN.md` holds the shared anchors.
* Determinism: actors derive their pose from `Sim.t`, and t = 0 is the concept composition.
  `tools/shot.py` renders a frame and `tools/compare.py` measures it against the painting.

## Non-goals
Free camera, cast shadows, physically based materials, a full game loop.
