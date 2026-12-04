extends RefCounted
## THE PLAN of scene "backdrop": FIVE PLAIN BACKGROUND BUILDINGS, placeholders that fill the lots
## round the hero buildings (the casino tower, tower/; THE COURIER, press/). Same stone, same
## kind of relief (piers, flutes, bands, recessed window channels, lighter edge strips) as those
## two, but a lot less grand: no entrances, marquees, signs, clocks or figures, and very little
## light (a handful of tall lit strips per building, most faces fully dark), so they sit back.
## Statics only; every other script of the scene preloads this file.
##
## The five (reshaped 2026-12-04 for more variety in roof and size; one file each in backdrop/buildings/, modelled round x 0, d 0, front = SOUTH face):
##   works      a low, heavy works hall (90 x 112 m): a round barrel roof whose gable
##              ends face south / north, two chimney stacks of unequal height      crown L3 + 72, stack L3 + 182
##   slab       a broad thin slab (110 x 26 m): the top steps up to the east end
##              in three steps and ends in a blade fin                             steps to L6 - 6, fin L6 + 48
##   octagon    the slimmest and tallest (38 m, chamfered corners): a blunt crown
##              of four drums telescoping in to a flat cap, a short mast           L8 + 75
##   twin       THE GATE: two shafts on a lower block, joined by a heavy lintel,
##              a 48 x 164 m opening right through (L2 .. L4), a flat bar roof    L5 + 12
##   ziggurat   the biggest mass (112 m square base): two heavy setbacks with
##              clean edges, a plain terrace and one broad flat stele on top       L4 + 56
## The five must keep five different outlines and sizes: no two share a roof shape.
##
## TWO WAYS TO SEE THEM
##   the lineup   scene "backdrop" (backdrop/scene.gd): all five in a row along x, SLOT_PITCH
##                apart, in the order SLOTS. The lineup's region files (backdrop/regions/<name>.gd)
##                only move the building's node to its slot and build the building file.
##   alone        backdrop/scene_<name>.gd: a scene config with that one building at x 0, d 0,
##                for the open world's installer (openworld/lots/buildings/building.gd).
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. HEIGHTS come from
## the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for L1..L8), never plain numbers.
## Defaults (layer gap 80, depth 450): ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412,
## L7 480, L8 568. SIZE: the lot is 120 m square; keep every solid inside +-60 m.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const SLOT_PITCH := 150.0      ## lot + side canyon, as in the open world
const SLOTS := ["works", "slab", "octagon", "twin", "ziggurat"]   ## west to east in the lineup

## Shared face colours (= tower/plan.gd, press/plan.gd, blank/plan.gd). No fog in the design
## scene, so these are the colours on screen.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const GLASS := Color("#151e23")       ## unlit glass in the window channels
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward

## LIGHT BUDGET per building (the whole building, all four faces): at most this many lit strips,
## each a tall narrow piece of one window channel. Most channels stay dark glass.
const LIT_MAX := 6


static func slot_x(bname: String) -> float:
	var i := SLOTS.find(bname)
	return (float(i) - float(SLOTS.size() - 1) * 0.5) * SLOT_PITCH


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## The unlit stone's soft height gradient for a building whose roof is at y_top
## (tower/light.gd Light.stone): darker low down, lighter toward the top.
static func stone_lift(y_top: float) -> Array:
	return [[ground_y(), -0.45], [layer_y(0), -0.22], [y_top, 0.12], [y_top + 60.0, 0.24]]


## The unlit stone at point p with outward normal n for a base colour (WALL / WALL_X / PIER).
## Faces looking up or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3, lift: Array) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, lift, 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
