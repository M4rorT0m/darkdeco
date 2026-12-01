extends "res://station/kit.gd"
## Part "link" of scene "station": THE LINK, the street at L4 from the arcade's centre landing
## across the main canyon to THE COURIER's doorstep (the store stands on lot F4, its front facing
## the Courier in F3 across the 90 m canyon). Plan: station/plan.gd (LINK, LANDING).
##
## FORM: a thin flat band LINK[0] * 2 wide from the landing's edge (o = LANDING[1]) to o = LINK[1]
##   (lot edge 60 + canyon 90 - the Courier's 8 m doorstep), a shallow dark beam under its middle,
##   no piers (a pier would stand in front of the station's colonnade, the view from the Courier
##   looks straight down past it). In this design scene the link simply ends in the air; in the
##   open world its far end lands on the Courier's doorstep.
## RAILINGS: on both open sides, starting where the store's ledge railings end at the landing
##   (regions/store.gd _rails), joined there; none across the far end (it is the route onto the
##   Courier's doorstep, whose railing opens there).
## Axes: x east, d north (world z = -d), y up. The link runs along o = -d = world z.

const BAND_T := 1.6            ## the band's thickness
const BEAM := [3.0, 3.0]       ## the beam under it: half width, depth below the band
const RAIL_COL := Color("#141b1f")


func build(p_b) -> void:
	var ys := S.store_y()
	start(p_b, 7707, [ys, ys - BAND_T])
	c = Vector2.ZERO
	var hw: float = S.LINK[0]
	var o0: float = float(S.LANDING[1]) - 0.1
	var o1: float = S.LINK[1]
	box(-hw, hw, ys - BAND_T, ys, -o1, -o0, Callable(self, "deck_col"))
	# the slim lighter kerb on both edges
	for sx in [-1.0, 1.0]:
		var a: float = sx * (hw - 0.45)
		var e: float = sx * (hw + 0.08)
		box(minf(a, e), maxf(a, e), ys - BAND_T - 0.1, ys + 0.12, -o1, -o0, Callable(self, "edge_col"))
	var bw: float = BEAM[0]
	box(-bw, bw, ys - BAND_T - float(BEAM[1]), ys - BAND_T, -(o1 - 1.0), -o0, Callable(self, "pier_col"))
	# the railings on both open sides, from the landing's edge to the far end (left open)
	var r := 0.15
	for sx in [-1.0, 1.0]:
		var x: float = sx * (hw - r)
		b.railing(PackedVector3Array([Vector3(x, ys, float(S.LANDING[1]) - r), Vector3(x, ys, o1)]),
			RAIL_COL, {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08})
		print("[station link] railing at y %.1f, x %.2f, d %.2f .. %.2f" % [ys, x, -(float(S.LANDING[1]) - r), -o1])


## The walking surface: DEEP stone (no lit deck), the band's sides as piers.
func deck_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return Plan.DEEP.lerp(Plan.WALL, 0.3)
	return pier_col(p, n)
