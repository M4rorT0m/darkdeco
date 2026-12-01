---
name: darkdeco-style
description: The confirmed visual style of the Dark Deco game (Godot, flat painted art deco noir). Use it whenever you build or change any building, scene geometry, lighting, windows, signs, ornament or figures in Dark Deco, and whenever you review a rendered frame or screenshot for style before showing it. Covers the rules the user has approved, the measured palette, the painted-light model, the few-windows rule with its lit-share check, and a review checklist.
---

# Dark Deco style (confirmed rules)

This is the source of truth for the look. Every rule below was stated or approved by the user.
How to build (steps, kit code, tools, commands) is in `docs/BUILDING_GUIDE.md`; the long
measurements of the original painting are in `docs/STYLE_BIBLE.md`.
References (open them, do not copy them): `reference/concept.jpg` (the city painting),
`tower/reference/concept_exterior.png` (the casino tower and its terrace),
`tower/reference/concept_service_dock.png`.

The look in one sentence: monumental, flat, painted art deco at night, near-black and slate-teal
stone in big simple vertical shapes, small warm painted lights, red only in the sky.

## Rules

Each rule: what, why, DO, DON'T, where it is done.

1. Flat and painted, never "a cheap 3D model".
   Why: the user's main rejection, every time, was that a result looked like a 3D game level.
   DO: big simple monumental shapes, strong verticals (piers, fins, slits, setbacks), flat
   colour with a soft vertical gradient. DON'T: many small modelled parts (frames, blocks,
   crenellations), textures, noise, grain, outlines, photo detail.
   See: `tower/regions/shaft.gd` (organ-pipe piers), `press/regions/body.gd` (piers and broad flutes).

2. Closed solids that are right from every side.
   Why: buildings are flown round in the open world; an open shell or a missing back shows at once.
   DO: closed boxes and prisms with outward normals; each part closes its own top and bottom; run
   the inside check (back faces magenta) and get 0. DON'T: one-sided facades, flats that only work
   from the front.
   See: `blank/regions/massing.gd` `box()`, `tower/regions/env.gd` `_inside_check`.

3. Red belongs to the sky; amber only as light.
   Why: the painting's rule; buildings tinted red were rejected ("does not look at all like the
   rest of the game"). DO: stone in slate and teal, warm amber only on things that glow or are lit
   by something that glows. DON'T: red or maroon stone, warm-coloured unlit walls, red haze.
   See: `tower/plan.gd` colours, `docs/STYLE_BIBLE.md` section 12.

4. A design scene shows ONE building with no fog in front of it.
   Why: the user asked to "remove the fog / haze in front of building" to judge the design.
   DO: the tower scene's red sky and light backdrop below the horizon (`tower/look_params.gd`,
   `tower/haze.gd`, `tower/regions/env.gd`); colours you write are the colours on screen. In the
   open world the same files take the city fog, and the installer darkens dark colours (TONE).
   DON'T: add fog, veils or haze to the design scene; paint colours that only work under fog.

5. Light is painted, and it must light things.
   Why: the first lit pass was "very dark and not really nice"; what fixed it was light that
   visibly falls on the stone round it. DO: every source (window, door, slot, lamp, sign) throws a
   warm falloff onto the surfaces next to it (sills, reveals, flanking piers, the floor in front);
   figures stand in light as dark silhouettes with a warm rim; unlit stone has a soft height
   gradient (darker low, lighter high) and thin lighter edges. DON'T: engine lights (OmniLight,
   SpotLight) or round light pools; lit shapes with nothing lit round them; one flat near-black
   value over a whole face.
   See: `tower/light.gd`, `tower/paint.gd`, `press/regions/body.gd` `_lit()`,
   `press/actors/entry_people.gd` (rim-lit figures).

6. Few windows: tall narrow strips, mostly dark, a handful lit.
   Why: a grid of small lit office windows and a continuous lit band were rejected: "all the tiny
   ones are just a tiny bit too much ... the other buildings from concept arts have way less
   windows ... it feels more sparkly than the casino". DO: a few tall narrow window runs per face,
   most of them dark glass, a few lit in loose groups; check the lit share against the casino
   tower (below). DON'T: window grids, rows of small panes, a lit band round the building, lit
   windows spread evenly everywhere.
   See: `press/regions/body.gd` (window runs in channels, 2-3 lit groups per face).

7. Glass is clean glowing glass with a few thin bars.
   Why: windows with machinery silhouettes behind them were rejected: "too dark or overlayed ...
   too detailed. I don't think anyone will get it's a printing press. Just make it simpler."
   DO: a glowing pane, brighter at the bottom, with a few thin mullions or transoms. DON'T: layer
   silhouettes, interiors or props behind glass.
   See: the great windows of `press/regions/hall.gd`.

8. Signs, labels, a clock and moving text are welcome; make them big.
   Why: the user liked the news ticker, the roof sign, the blade signs, the marquee and the clock.
   DO: lit block capitals and dot-matrix text (`press/letters.gd`), sized to read from 600 m.
   DON'T: small text, many little signs.
   See: `press/regions/top.gd` (roof sign, clock), `press/regions/front.gd`, `press/actors/ticker.gd`.

9. Grandeur: a human-scale place needs a giant composition round it.
   Why: on a 100 m face an entrance with people disappears; the user liked the grandeur. DO: frame
   each human-scale place (entrance, terrace, dock) with a giant-scale form: a tall arch, nested
   reveals, a marquee, pylons, a sign, a lit column of glass above it. DON'T: a small door alone on
   a big wall.
   See: the casino's nested arch and terrace (`tower/regions/portal.gd`), THE COURIER's entrance
   with marquee and pylons (`press/regions/front.gd`).

10. Figures are the game's own rig only.
    Why: the project rule; invented figures broke the look. DO: `scripts/actors/person_rig.gd`
    (as `press/actors/entry_people.gd`), dark coats and hats, faceless, seen as silhouettes against
    light. DON'T: new character models, drawn faces, bright clothing.

11. Railings follow the walkable edges.
    Why: project rule (`AGENTS.md`). DO: derive rails from the actual walkable boundary, both open
    sides of a bridge, joined corners, openings where routes meet; colliders agree with what is
    drawn. DON'T: arbitrary fence runs, duplicate rails, floating ends, rails across a route.

12. Verticals stay vertical.
    Why: the style lens of every camera keeps verticals parallel (the look of the painting).
    DO: judge frames with the style lens (`--pose=x,y,z,yaw,pitch`; pitch becomes a lens shift).
    DON'T: judge or compose with a tilted free lens.

## Palette (sRGB, on screen in a design scene)

- Stone, shared by every building (`tower/plan.gd`, `press/plan.gd`, `blank/plan.gd`):
  WALL #1e2c32 (faces north / south), WALL_X #223238 (east / west, a step lighter),
  PIER #283840 (pier and rib fronts), DEEP #10181d (recesses, undersides, roofs, every face
  looking up or down). Lighter edge strips lean toward #6f8b93. The city's haze teal #3c5764 is
  the stone's light end (`press/regions/body.gd` lerps toward it with height).
- Light: LIT #d08e4d (warm strips, windows), LIT_HOT #f6c27a (signs, clock dial, the heart of a
  glow), lamp amber #f2a04e and over-exposure #ffd08a (`tower/light.gd`; never white). From the
  painting: #8a5834, #a16f4d, #c58557, #d19158, #dd9250, #f0b070, lamp core #ffd7a0.
- Sky (`tower/look_params.gd`, shader `tower/shaders/sky.gdshader`): saturated red with dark
  streaks #5c3735 / #633d3a / #5a4443, a teal-grey horizon band #4f5c64, the backdrop below the
  horizon #5f6f79 falling to #4d5b64.
- The open world (fogged): near-black walls #0b1116 / #0d151a (`openworld/gen/kit.gd` MASS);
  the installer darkens a design scene's dark colours to sit there (`openworld/lots/buildings/building.gd` TONE 0.7).

## The painted-light model (`tower/light.gd`)

- A source is a glowing rectangle: `Light.area(centre, normal, half_u, half_v, intensity, reach)`.
- A surface point gets k = intensity x facing (its normal toward the source, slightly wrapped) x
  emission (how squarely it sits in front of the source) x a falloff 1 / (1 + (d / reach)^2)^2
  that really ends (cut between 2.5 and 4.5 reaches, because on near-black stone even a little
  light shows).
- k is added in LINEAR light to the unlit colour as warm amber, with a soft knee so hot spots
  roll toward #ffd08a instead of clipping: `Light.lit(base, p, n, srcs)` in a shade Callable.
- The unlit stone: `Light.stone(base, n, y, lift, w)`, a height ramp plus a small lift on faces
  turned to the sky side (south-east, `Light.SKY`).
- Alternatives that give the same result: additive spill grids on big flat faces
  (`tower/paint.gd` `spill`), alpha overlays fading from warm to clear round a lit window
  (`press/regions/body.gd` `_lit`), tight additive halos (`b.glow`, crossed in two planes so they
  show from the side, `tower/regions/crown.gd` `_halo`).
- Lit panes are brighter at the bottom, dimmer at the top (`b.window` `bottom_boost`, `top_dim`).

## The lit-share check

`python blank/tools/lit_share.py --views mid_front,front_full` (or the copy in your building's
`tools/`) prints the share of warm lit pixels on the building for your scene and the casino
tower at the same views. Reference values: casino mid_front 2.71 %, front_full 1.27 %; THE
COURIER after the fix 2.14 % / 3.10 % (its front_full is dominated by the hall's great windows,
the roof sign and the clock, not by office windows). Rule: about the casino's share; if yours is
clearly higher, the windows are too many, not too bright. Windows only (shot.py, hidden desktop).

## Review checklist (run on every rendered frame before you show it)

1. From far away (front_full, corner_full, north_full): one clear silhouette, different from the
   casino tower and THE COURIER; it says what the building is from 600 m (a sign, a clock, a lit
   crown...).
2. Big simple shapes and strong verticals; nothing that reads as a pile of small modelled parts.
3. No red or warm colour on unlit stone; red only in the sky.
4. The stone is not one flat near-black: gradient low to high, lighter edges, a step between
   faces looking north / south and east / west.
5. Every lit thing lights its surroundings (sills, reveals, the floor, flanking piers); no lit
   shape floats on dark stone with nothing round it; no round pools, no engine lights.
6. Windows: few tall strips, mostly dark, a handful lit; no grid, no band; lit share about the
   casino's.
7. Glass is clean: glow and a few thin bars, nothing layered behind it.
8. Each human-scale place sits in a giant composition and reads at the views that show it;
   figures are the rig's dark silhouettes with a warm rim.
9. No top faces read as lit decks; faces looking up or down are DEEP.
10. Closed from every side: inside check 0 magenta pixels; the log has 0 errors and warnings.
11. Caption the frame honestly: what changed, what is still missing.
