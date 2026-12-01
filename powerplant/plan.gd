extends RefCounted
## THE PLAN of scene "powerplant": THE POWER PLANT, the city's first megastructure. It stands on the
## outskirts, on the ground far below the city's layers, and rises into their height range: a
## kilometre of plain concrete that powers the city. Statics only; every region preloads this file.
##
## DESIGN
##   name / purpose ......... the power plant: coal, nuclear and "something else" in one works.
##   silhouette ............. a few colossal plain masses with strong verticals, no small parts:
##                            three waisted cooling towers (two big, one small) on the WEST, a
##                            stepped boiler house + long turbine hall in the CENTRE with three
##                            slim tapering stacks behind it (the tallest things, past L8), a
##                            broad stepped reactor drum set low in FRONT between the towers and
##                            the hall, a steep conveyor gallery climbing to the hall from the
##                            EAST, and three colossal solid pylons marching SOUTH-EAST (toward
##                            the city) with heavy sagging cables.
##   signature features ..... the waisted towers against the red sky; the stack trio; the furnace
##                            glow low in the boiler house; the pylon march.
##   human-scale places ..... none (no people, no signs).
##   what is lit ............ almost nothing: two furnace slits low on the boiler house (warm
##                            falloff on the piers and the ground in front), one control-room
##                            strip on the turbine hall, one amber point on each stack top and
##                            each pylon top. No red lights, no white, no rows.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The plant is modelled
## round x 0, d 0; the main front is the SOUTH (toward -d, world +z).
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for L1..L8) and
## OpenPlan.ground_y(), never as plain numbers. Defaults (layer gap 80, depth 450): ground -450,
## L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
##
## PARTS (one region file each, every one closes its own solids):
##   towers   the three cooling towers (+ the optional vapour plume, regions/plume.gd)
##   hall     the boiler house and the turbine hall, the furnace slits, the control strip
##   stacks   the three stacks and the duct band across them
##   reactor  the stepped drum with its ribs and dome, the duct bridge to the boiler house
##   lines    the conveyor gallery, the pylons and the cables

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

## Shared face colours (= tower/plan.gd, press/plan.gd, backdrop/plan.gd).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, undersides, roofs, every face looking up / down
const GLASS := Color("#151e23")       ## dark slits
const LIT := Color("#d08e4d")         ## warm light
const LIT_HOT := Color("#f6c27a")     ## the heart of a glow
const EDGE := Color("#6f8b93")        ## what the thin edge strips lean toward
const CABLE := Color("#141d22")       ## the cables: near-black thin bands

# ---------------------------------------------------------------------------------------------
# the masses (plan positions x, d in m; radii in m)

## Cooling towers: [centre (x, d), base radius, waist radius, top layer index]. Hyperboloids:
## the waist sits at WAIST_T of the height; the top radius follows from the curve.
const TOWERS := [
	[Vector2(-430.0, 190.0), 240.0, 148.0, 5],   # A: big, front west          top L6
	[Vector2(-80.0, 600.0), 240.0, 148.0, 5],    # B: big, behind the reactor  top L6
	[Vector2(-830.0, 640.0), 185.0, 116.0, 3],   # C: small, far west          top L4
]
const WAIST_T := 0.76
const TOWER_SIDES := 32
const RIM_BAND := 34.0        ## the broad band round the top of a tower (m tall)
const RIM_PROUD := 4.0        ## how far it stands proud of the shell
const SHELL := 9.0            ## the shell's thickness at the open top
const CAP_DROP := 46.0        ## the dark recessed cap below the rim

## Boiler house (tall) and turbine hall (long): [x0, x1, d0, d1, top layer index].
const BOILER := [180.0, 520.0, -140.0, 100.0, 3]       # top L4
const TURBINE := [520.0, 900.0, -110.0, 70.0, 1]       # top L2
const PIER_W := 26.0          ## the buttress piers
const PIER_P := 18.0          ## their projection at the foot (steps back twice)
const PIER_STEPS := [1.0, 0.62, 0.3]

## Stacks behind the boiler house: [centre (x, d), base radius, top radius, height above L8].
const STACKS := [
	[Vector2(250.0, 250.0), 40.0, 20.0, 110.0],
	[Vector2(370.0, 290.0), 46.0, 22.0, 220.0],   # the tallest thing
	[Vector2(490.0, 250.0), 36.0, 18.0, 30.0],
]
const STACK_SIDES := 24

## Reactor: centre, the drum's radius and the setback drum's radius, ribs.
const REACTOR_C := Vector2(-70.0, -230.0)
const REACTOR_R := 172.0
const REACTOR_R2 := 136.0
const REACTOR_RIBS := 12
const REACTOR_SIDES := 40

## The pylon line: from the turbine hall's south-east corner toward the south-east (the city).
const PYLONS := [Vector2(1120.0, -470.0), Vector2(1440.0, -920.0), Vector2(1760.0, -1370.0)]
const PYLON_TOP_LAYER := 1    ## L2

## The conveyor gallery: from a head house on the ground in the east up to the turbine hall.
const GALLERY_FOOT := Vector2(1480.0, -20.0)  ## the head house (x, d)
const GALLERY_D := -20.0


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func tower_y1(t: Array) -> float:
	return layer_y(int(t[3]))


static func boiler_y1() -> float:
	return layer_y(int(BOILER[4]))


static func turbine_y1() -> float:
	return layer_y(int(TURBINE[4]))


static func stack_y1(s: Array) -> float:
	return layer_y(7) + float(s[3])


static func reactor_y1() -> float:     ## top of the main drum
	return layer_y(0) - 190.0


static func reactor_y2() -> float:     ## top of the setback drum
	return layer_y(0) - 110.0


static func reactor_y3() -> float:     ## crown of the shallow dome
	return layer_y(0) - 40.0


static func pylon_y1() -> float:
	return layer_y(PYLON_TOP_LAYER)


## The very top of the plant (the tallest stack).
static func top_y() -> float:
	var m := -INF
	for s in STACKS:
		m = maxf(m, stack_y1(s))
	return m


## The unlit stone's soft height gradient over the whole kilometre (Light.stone): darker low
## down, lighter toward the top. Every part paints with stone_col(), so the masses agree.
static func stone_lift() -> Array:
	return [[ground_y(), -0.45], [layer_y(0), -0.18], [layer_y(3), 0.08], [layer_y(7), 0.22], [top_y(), 0.3]]


## The stone at p with outward normal n for a base colour. Flat faces looking up / down are DEEP.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The stone of a CURVED surface (towers, stacks, drums, dome): the wall colour blended smoothly
## by the true normal (no step between facets), a stronger sky-side lift so the round reads, and
## a smooth fade to DEEP as the surface turns to look up or down.
static func curve_col(p: Vector3, n: Vector3, base_mix := 0.0) -> Color:
	var h := Vector2(n.x, n.z)
	var hl2 := maxf(h.length_squared(), 1e-6)
	var base := WALL.lerp(WALL_X, n.x * n.x / hl2)
	if base_mix > 0.0:
		base = base.lerp(PIER, base_mix)
	var c := Light.stone(base, n, p.y, stone_lift(), 1.0, 0.36)
	var up := smoothstep(0.35, 0.7, absf(n.y))
	return c.lerp(DEEP, up)
