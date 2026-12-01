extends RefCounted
## Massing of the open world: pure data, no nodes. The "Towers" package replaces the body of
## generate(); footprint_at() and top_of() are final.

const Plan = preload("res://openworld/plan.gd")


## One spec per lot of the 8x6 grid (including plazas):
## {"c": int, "r": int, "name": "D3", "district": String, "type": "tall"|"twin"|"stepped"|"short"|"plaza",
##  "solids": [{"x0","x1","d0","d1","y0","y1"}, ...],   # every closed box of the massing, WORLD coordinates, y absolute
##  "spire": {} or {"x","d","y0","y1","hw"}}
static func generate() -> Array:
	# STUB (package 0): one box per lot, inset 8 m, ground to above the top level.
	var out: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			var rc := Plan.lot_rect(c, r)
			var inset := 8.0
			var top := Plan.level_y(2) + 60.0 + float(Plan.lot_seed(c, r) % 200)
			out.append({
				"c": c, "r": r, "name": Plan.lot_name(c, r), "district": Plan.district_of(c, r),
				"type": "tall",
				"solids": [{"x0": rc.position.x + inset, "x1": rc.end.x - inset,
					"d0": rc.position.y + inset, "d1": rc.end.y - inset,
					"y0": Plan.level_y(0), "y1": top}],
				"spire": {},
			})
	return out


## The footprint rectangles (Rect2 in x, d) of the solids that pass through height y (y0 <= y < y1).
static func footprint_at(spec: Dictionary, y: float) -> Array:
	var out: Array = []
	for s in spec.get("solids", []):
		if float(s["y0"]) <= y and y < float(s["y1"]):
			out.append(Rect2(float(s["x0"]), float(s["d0"]), float(s["x1"]) - float(s["x0"]), float(s["d1"]) - float(s["d0"])))
	return out


## Top of the highest solid (-INF if the spec has none).
static func top_of(spec: Dictionary) -> float:
	var t := -INF
	for s in spec.get("solids", []):
		t = maxf(t, float(s["y1"]))
	return t
