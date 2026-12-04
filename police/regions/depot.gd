extends RefCounted
## Scene "police", part "depot": THE DEPOT, the broad base either side of the tower (the user,
## 2026-12-04: "at the bottom ... extended towards like 2 blocks ... not such a thin, narrow
## building"; garages for all the vehicles, repair, equipment stores, a bigger holding area).
## MASSING TRIAL ONLY (the lead's plain blocks, to choose the size from): a block on the
## neighbouring lot on each side, ground .. depot_y() (the door's layer), tied to the tower's east
## and west wings by a bridge building over each side canyon (link_y0() .. depot_y()); the canyons
## stay open below the links.
## Game arg --police-depot=both (default) | east (one block only: two lots wide) | 0 (none).
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	var mode := "both"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--police-depot="):
			mode = a.get_slice("=", 1)
	if mode == "0":
		return
	for sx in [1.0, -1.0]:
		if mode == "east" and sx < 0.0:
			continue
		_block(sx)


func _block(sx: float) -> void:
	var x0: float = Plan.DEPOT_X0
	var x1: float = Plan.DEPOT_X1
	var h: float = Plan.DEPOT_HALF_D
	var yt := Plan.depot_y()
	_xbox(sx, x0, x1, Plan.ground_y(), yt, -h, h, k.wall(), true)
	# the bridge building over the side canyon, from the wing's end face to the block
	_xbox(sx, Plan.WING_OUT, x0, Plan.link_y0(), yt, -Plan.WING_HALF_W, Plan.WING_HALF_W, k.wall(), true)
	# a hint of what it is: long garage deck slots on the front and back (dark bands), four tiers
	for i in 4:
		var y := Plan.layer_y(0) + 40.0 + float(i) * 52.0
		for sd in [-1.0, 1.0]:
			var da: float = sd * h
			var db: float = sd * (h + 0.3)
			_xbox(sx, x0 + 10.0, x1 - 10.0, y, y + 14.0, minf(da, db), maxf(da, db), Plan.GLASS_DARK, false)
	# a low roof hall along the block's north half, so the roof is not one bare deck
	_xbox(sx, x0 + 12.0, x1 - 12.0, yt, yt + 26.0, 6.0, h - 8.0, k.wall(), true)


## A box mirrored to the side sx (+1 east, -1 west): xa..xb are distances from the axis.
func _xbox(sx: float, xa: float, xb: float, y0: float, y1: float, d0: float, d1: float, sh, edged: bool) -> void:
	var x0 := minf(sx * xa, sx * xb)
	var x1 := maxf(sx * xa, sx * xb)
	if edged:
		k.box_edged(x0, x1, y0, y1, d0, d1, sh)
	else:
		k.box(x0, x1, y0, y1, d0, d1, sh)
