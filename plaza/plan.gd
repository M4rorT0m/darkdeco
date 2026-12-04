extends RefCounted
## THE PLAN of scene "plaza": lot E3, between the casino (D3, west), VALMONT (E2, north) and THE
## COURIER (F3, east), on the main canyon's north side. Statics only; every script of the scene
## preloads this file.
##
## DESIGN (user, 2026-12-04, second version: "make the plaza not as prunk ... put it on the level
## of the train station ... the casino and this millionaire's mansion just share like a flight
## deck or parking space there, but the main space goes down to the station level"):
##   THE PLAZA ...... an everyday public square of the city at L2 (the level of STATION WEST's
##                    track deck and concourse), the flat top of a low closed PODIUM that fills
##                    the lot. Plain and calm: dark paving in big fields, a low basin of water, a
##                    few ordinary street lamps, benches, a kiosk, a clock post, passers-by.
##   THE GARAGE ..... an L-shaped building standing on the plaza in the lot's north-west corner (the
##                    corner nearest both entrances), from L2 up to L4: a heavy calm wall behind the
##                    square with a few giant hangar bays (two dimly lit, a parked machine half
##                    seen). A lift tower at the L's inner corner (doors on the plaza and the deck).
##   THE FLIGHT DECK  the garage's roof at L4, shared by the casino and VALMONT: guests arrive by
##                    flying car and park. Painted bay lines, a landing pad, a few low marker
##                    lamps, parked cars, a valet and guests. Two short NECKS at L4: west across the
##                    D|E canyon to the casino's stub, north across the cross street to VALMONT's
##                    gate.
##   what is lit .... a few street lamps and the kiosk on the plaza; the basin's water; two hangar
##                    bays; the deck's marker lamps and the cars' lamps. Nothing else.
##   parts .......... podium (ground .. L2), square (the plaza's floor and furniture at L2), garage
##                    (L2 .. L4 and the deck's things), neck_w / neck_n (one region each), cars (the
##                    flying cars, static), nav (walk colliders), actors/square_people (figures).
##
## THE CONTRACT with the casino entry (tower/) and VALMONT's doorstep (valmont/), both at L4:
## necks 16 m wide (8 m either side of the axis), slab 2 m deep, a shallow girder, solid parapets
## PARAPET_H x PARAPET_T with a cap CAP_T high standing CAP_O proud. West neck on local d 0 from the
## casino stub's open end (local x NECK_W_X0 = world x -9) to the garage's west face; north neck on
## local x 0 from the garage's north face to VALMONT's gate (local d NECK_N_D1 = world d 191).
##
## AXES: x east, d = depth NORTH, world z = -d, y up. In the open world it stands in lot E3 with its
## front SOUTH: world x = 75 + x, world d = 105 + d.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const PROUD := 3.0

## Shared face colours (= tower/plan.gd).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, undersides, every face looking up or down
const LIT := Color("#d08e4d")         ## warm light (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const FLOOR := Color("#121b20")       ## the paving (a dark floor; the light on it is painted)
const JOINT := Color("#1b272d")       ## the paving's thin lighter joints
const LINE := Color("#3b4c53")        ## the deck's painted bay lines (dull, not lit)

const PLAZA_LAYER := 1         ## L2: the plaza (= station/plan.gd DECK_LAYER)
const DECK_LAYER := 3          ## L4: the flight deck (the casino's and VALMONT's entrances)
const HALF := 58.0             ## the podium's half width
const PARAPET_H := 1.25
const PARAPET_T := 0.7
const CAP_T := 0.16            ## the parapet's lighter cap strip: height ...
const CAP_O := 0.05            ## ... and how far it stands proud of both faces (= the casino stub's)
const CORNICE := [2.6, 1.0]    ## a cornice band under a roof edge: height, how proud

## THE GARAGE: two arms [x0, x1, d0, d1] (local), L2 .. L4; the L's inner corner is (W_ARM[1], N_ARM[2]).
const W_ARM := [-58.0, -30.0, -16.0, 58.0]
const N_ARM := [-58.0, 16.0, 30.0, 58.0]
const BAY_DEPTH := 7.0         ## the hangar bays' depth into the faces toward the plaza
## hangar bays: [face "w" (the west arm's east face) | "n" (the north arm's south face), u0, u1
## (d on "w", x on "n"), y0, y1 above the plaza, lit (0..1)]
const BAYS := [
	["w", -12.0, 8.0, 0.0, 22.0, 1.0],
	["w", -12.0, 8.0, 96.0, 118.0, 0.0],
	["n", -16.0, 4.0, 52.0, 74.0, 0.7],
	["n", -2.0, 14.0, 124.0, 144.0, 0.0],
]
## the lift tower at the inner corner [x0, x1, d0, d1]; it rises LIFT_TOP above the deck
const LIFT := [-33.0, -22.0, 19.0, 33.0]
const LIFT_TOP := 7.0
const LIFT_DOOR := [2.2, 3.4]  ## half width, height of its doors (plaza: south face; deck: north face)

## The necks at L4 (contract above).
const NECK_HALF := 8.0
const NECK_SLAB := 2.0
const GIRDER := [3.0, 2.0]     ## half width, depth below the slab
const NECK_W_X0 := -84.0       ## the west neck's west end (world x -9: the casino stub's open end)
const NECK_N_D1 := 86.0        ## the north neck's north end (world d 191: VALMONT's gate)

## The deck's furniture (local x, d).
const PAD := [-50.0, -36.0, -12.0, 22.0]       ## a landing pad on the west arm [x0, x1, d0, d1] (painted)
## parking bays: [x, d, yaw deg (0 = the car's nose north)]; the cars stand in them (cars.gd)
const PARKED := [
	[-50.0, 38.0, 90.0], [-36.0, 51.5, 180.0], [-22.0, 51.5, 180.0], [10.0, 51.5, 180.0], [-12.0, 36.5, 0.0],
]
const BAY_LINES := [[-43.0, -29.0, -15.0, 3.0, 17.0], 45.5]   ## x of the north row's bay dividers, their d0
const ARRIVING := [-43.0, 5.0, 9.0, 60.0]      ## a car hovering over the pad: x, d, height, yaw deg
const CAR_LEN := 8.4
const CAR_HALF_W := 1.15
## low marker lamps on the deck: short lit lines [x0, d0, x1, d1] at the pad's corners
const MARKERS := [[-50.0, -12.0, -46.0, -12.0], [-40.0, -12.0, -36.0, -12.0], [-50.0, 22.0, -46.0, 22.0], [-40.0, 22.0, -36.0, 22.0]]

## THE PLAZA at L2: its furniture (local x, d).
const BASIN := [2.0, 26.0, -30.0, -16.0]       ## a low basin [x0, x1, d0, d1] (outer kerb)
const KERB := [0.5, 0.45]                       ## the kerb: thickness, height
const WATER_Y := 0.3
## street lamps (the kind STATION WEST's forecourt has): [x, d]
const LAMPS := [[-1.0, -13.0], [29.0, -13.0], [-1.0, -33.0], [29.0, -33.0], [-14.0, 8.0], [40.0, 22.0], [-40.0, -40.0], [44.0, -46.0]]
const LAMP_H := 6.0
## benches [x, d, along "x" | "d"]
const BENCHES := [[14.0, -11.5, "x"], [14.0, -34.5, "x"], [-3.5, -23.0, "d"], [31.5, -23.0, "d"], [36.0, 22.0, "x"], [-44.0, -46.0, "x"]]
const BENCH_HALF := 1.6
const KIOSK := [-40.0, -30.0]                   ## centre; its window faces east
const KIOSK_SIZE := [4.0, 5.0, 3.4]             ## x, d, height
const CLOCK := [40.0, -6.0]                     ## a clock post
const CLOCK_H := 7.5


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## The plaza's floor (L2).
static func plaza_y() -> float:
	return OpenPlan.layer_y(PLAZA_LAYER)


## The flight deck (L4).
static func deck_y() -> float:
	return OpenPlan.layer_y(DECK_LAYER)


## The unlit stone's soft height gradient: [y, extra brightness] stops.
static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [plaza_y(), 0.2], [deck_y(), 0.5]]


static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The flight deck's open edges at deck_y(): parapet runs [x0, x1, d0, d1] (each PARAPET_T thick,
## inside the edge), joined at the corners; openings at the two necks; the lift tower closes the
## inner corner.
static func deck_parapets() -> Array:
	var t := PARAPET_T
	var w: Array = W_ARM
	var n: Array = N_ARM
	var h := NECK_HALF
	var l: Array = LIFT
	return [
		[w[0], w[0] + t, w[2], -h], [w[0], w[0] + t, h, n[3]],          # west edge, either side of the west neck
		[n[0], -h, n[3] - t, n[3]], [h, n[1], n[3] - t, n[3]],          # north edge, either side of the north neck
		[n[1] - t, n[1], n[2], n[3] - t],                               # the north arm's east end
		[w[0] + t, w[1], w[2], w[2] + t],                               # the west arm's south end
		[w[1] - t, w[1], w[2] + t, l[2]],                               # the west arm's inner edge, to the lift tower
		[l[1], n[1] - t, n[2], n[2] + t],                               # the north arm's inner edge, from the lift tower
	]


## The plaza's open edges at plaza_y() (the garage closes the rest): parapet runs [x0, x1, d0, d1].
static func plaza_parapets() -> Array:
	var t := PARAPET_T
	var h := HALF
	return [
		[-h, h, -h, -h + t],                         # south
		[h - t, h, -h + t, h],                       # east
		[-h, -h + t, -h + t, float(W_ARM[2])],       # west, south of the garage
		[float(N_ARM[1]), h - t, h - t, h],          # north, east of the garage
	]
