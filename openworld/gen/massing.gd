extends RefCounted
## Massing of the open world: pure data, no nodes. Towers run from Plan.ground_y() (deep in the
## cloud) up past the top layer; short towers end between two layers in the upper half.
## Each lot also gets the walkable layers it carries, its stairs and its elevator shafts (all
## data here; emit_decks.gd builds them, emit_labels.gd and figures.gd keep clear of them).

const Plan = preload("res://openworld/plan.gd")

## No footprint change within this distance (m) of ANY layer: deck bands wrap footprint_at(spec, layer_y).
const LEVEL_CLEAR := 14.0

## Stair doors (the painting's stair, regions/junction.gd proportions): between two adjacent
## carried layers the way up is INSIDE the tower. Outside, on the lower deck, a solid stair block
## runs along the facade up one storey to a small landing with a lit doorway; on the upper deck a
## plain lit doorway sits directly above it. The deck band is widened under the stair (up to
## STAIR_WIDEN, never past the lot line).
const STAIR_RISE := 5.85       # one storey
const STAIR_RUN := 7.3
const STAIR_STEPS := 16
const STAIR_W := 3.0           # across the stair, from the wall
const STAIR_LAND := 3.0        # landing length along the face
const STAIR_WIDEN := 6.5       # deck width under the unit
const STAIR_CORNER := 3.0      # keep this far from the face's corners
const STAIR_PAD := 1.0         # widened deck before the foot and past the landing
const DOOR_W := 1.2
const DOOR_H := 2.4
## Elevator shafts: a plain strip LIFT_W along the face, LIFT_OUT out from the wall, at least
## LIFT_CORNER from the face's corners (the deck band wraps it, its ring must not reach round the corner).
const LIFT_W := 3.5
const LIFT_OUT := 1.0
const LIFT_CORNER := 7.0
const LIFT_RING := 4.0
const LIFT_CAP := 6.0          # the shaft runs this far above its top door / below its lowest deck


## One spec per lot of the 8x6 grid (including plazas):
## {"c": int, "r": int, "name": "D3", "district": String, "type": "tall"|"twin"|"stepped"|"short"|"plaza"|"handbuilt",
##  "solids": [{"x0","x1","d0","d1","y0","y1"}, ...],   # every closed box of the massing, WORLD coordinates, y absolute
##  "spire": {} or {"x","d","y0","y1","hw"},
##  "layers": [int, ...],   # the walkable layers this lot carries (sorted; [] for plazas)
##  "stairs": [{"lo", "hi", "face", "e", "foot", "dir", "widen", "a0", "a1", "door"}, ...],
##  "lifts":  [{"face", "e", "t0", "t1", "y0", "y1", "doors": [y, ...], "express": bool}, ...]}
## Faces: 0 north (d max), 1 south (d min), 2 east (x max), 3 west (x min); e = the wall plane
## (d for 0/1, x for 2/3), a0..a1 / t0..t1 = extent along the face (x for 0/1, d for 2/3).
## Stair doors: the foot at "foot" along the face, the stair rises in direction "dir" (+1 / -1
## along the face) to the landing, "door" = centre of both doorways along the face, a0..a1 = the
## unit's extent along the face incl. the widened deck, "widen" = deck width there.
## Extra keys (Towers package only, others may ignore them):
##   solid "role": "shaft" | "step" | "crown" | "roof" (a small stair house on a short roof)
##   spire "kind": "needle" | "mast" | "stepped"
##   spec "spires": every spire of the lot (a twin can have two; "spire" is the first or {})
## At any height the solids of one spec never overlap (stacked tiers or disjoint twins), and no
## footprint changes within LEVEL_CLEAR of a layer. Lifts are NOT solids (footprint_at ignores them).
static func generate() -> Array:
	# layer centres: the smooth field ranked over the grid and spread evenly over the stack, so
	# neighbours stay similar and every layer gets used about equally
	var vals: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			vals.append([_field(c, r), c, r])
	vals.sort_custom(func(a, b): return a[0] < b[0])
	var centre := {}
	var nl := float(Plan.LAYER_COUNT)
	for i in vals.size():
		centre[Vector2i(vals[i][1], vals[i][2])] = (float(i) + 0.5) / float(vals.size()) * nl - 0.5
	var out: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			out.append(_lot(c, r, centre[Vector2i(c, r)]))
	if bool(Plan.tune.get("dump", false)):
		for sp in out:
			var w := 0.0
			for s in sp["solids"]:
				if s.get("role", "") == "shaft":
					w = maxf(w, minf(float(s["x1"]) - float(s["x0"]), float(s["d1"]) - float(s["d0"])))
			print("[massing] %s %-9s layers %s top %.0f shaft_w %.0f spires %d" % [sp["name"], sp["type"], str(sp["layers"]), top_of(sp), w, (sp["spires"] as Array).size()])
	return out


## as_generated: build the lot's generated spec even when it is hand-built (Plan.DEPTH_AS_GENERATED).
static func _lot(c: int, r: int, centre: float, as_generated := false) -> Dictionary:
	if Plan.is_handbuilt(c, r) and not as_generated:
		var hb := {"c": c, "r": r, "name": Plan.lot_name(c, r), "district": Plan.district_of(c, r),
			"type": "handbuilt", "solids": [], "spire": {}, "spires": [], "layers": [], "stairs": [], "lifts": []}
		# the generated tower it replaces, for the depth dressing's main-canyon rules only
		# (gen/backdrop_depth.gd viaducts and free towers), so the seed-1 canyon stays as it was
		if Plan.DEPTH_AS_GENERATED.has(hb["name"]):
			hb["gen"] = _lot(c, r, centre, true)
		return hb
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(c, r)
	var district := Plan.district_of(c, r)
	var roll := rng.randf()
	var kind := "tall"
	if roll < 0.45:
		kind = "tall"
	elif roll < 0.60:
		kind = "twin"
	elif roll < 0.80:
		kind = "stepped"
	elif roll < 0.94:
		kind = "short"
	else:
		kind = "plaza"
	var nm := Plan.lot_name(c, r)
	var needs_top := Plan.district_layers(c, r).has(Plan.LAYER_COUNT - 1) or nm == "C3" or nm == "C4"
	if district != "" or nm == "C3" or nm == "C4":
		if kind == "plaza":
			kind = "tall"
		elif kind == "short" and needs_top:
			kind = "stepped"
	var spec := {"c": c, "r": r, "name": Plan.lot_name(c, r), "district": district,
		"type": kind, "solids": [], "spire": {}, "spires": [], "layers": [], "stairs": [], "lifts": []}
	var rc := Plan.lot_rect(c, r)
	var max_layer := Plan.LAYER_COUNT - 1
	match kind:
		"tall":
			_tall(rng, spec, _inset_rect(rng, rc, 4.0, 14.0))
		"twin":
			_twin(rng, spec, rc, c, r)
		"stepped":
			_stepped(rng, spec, _inset_rect(rng, rc, 4.0, 9.0))
		"short":
			max_layer = _short(rng, spec, _inset_rect(rng, rc, 4.0, 14.0))
	if not (spec["spires"] as Array).is_empty():
		spec["spire"] = spec["spires"][0]
	if kind != "plaza":
		var cap := Plan.layer_cap(c, r)
		spec["layers"] = _carried(c, r, mini(max_layer, cap), centre)
		_upper_setback(spec, kind)
		if cap < Plan.LAYER_COUNT - 1:
			_cap_top(spec, cap)
		_furniture(spec, kind)
	return spec


## Plan.LAYER_CAPS: cut the tower off in the gap above layer `cap` (a little under half way up,
## clear of both layers) and finish it with one plain setback tier. No random draws, so the rest
## of the lot and every other lot stay exactly as generated.
static func _cap_top(spec: Dictionary, cap: int) -> void:
	var y_lo := Plan.layer_y(cap)
	var y_hi := Plan.layer_y(cap + 1)
	var cut := y_lo + (y_hi - y_lo) * 0.45
	var kept: Array = []
	var top_solid: Dictionary = {}
	for sd in spec["solids"]:
		if float(sd["y0"]) >= cut:
			continue
		if float(sd["y1"]) > cut:
			sd["y1"] = cut
		kept.append(sd)
		if is_equal_approx(float(sd["y1"]), cut):
			var area: float = (float(sd["x1"]) - float(sd["x0"])) * (float(sd["d1"]) - float(sd["d0"]))
			if top_solid.is_empty() or area > float(top_solid["_a"]):
				top_solid = {"s": sd, "_a": area}
	spec["solids"] = kept
	spec["spires"] = []
	spec["spire"] = {}
	if top_solid.is_empty():
		return
	var t: Dictionary = top_solid["s"]
	var w: float = float(t["x1"]) - float(t["x0"])
	var dd: float = float(t["d1"]) - float(t["d0"])
	var h := clampf(0.25 * minf(w, dd), 10.0, minf(24.0, y_hi - LEVEL_CLEAR - cut))
	if h < 6.0:
		return
	var ix := w * 0.14
	var idd := dd * 0.14
	kept.append(_solid([float(t["x0"]) + ix, float(t["x1"]) - ix, float(t["d0"]) + idd, float(t["d1"]) - idd], cut, cut + h, "crown"))


# =====================================================================================
# Upper setback (the painting's big setbacks; keeps every footprint below it)
# =====================================================================================

## SETBACK RULE: somewhere in the middle of the stack (in the gap above layer 2, 3 or 4, clear of
## both layers) the main shaft of a tall or stepped tower steps back from the canyons: each east /
## west face by SETBACK_X (often), each north / south face by SETBACK_D (sometimes), never leaving
## less than SETBACK_MIN_W. So the side canyons widen upward into a notch of sky and haze, the upper
## shafts are 40-75 m wide (the painting's towers, not 100 m walls), and crowns and spires move
## with the upper shaft. Twins (already slim) and short towers keep their shafts. Explicit
## per-lot settings: Plan.SETBACKS.
const SETBACK_X := Vector2(12.0, 30.0)
const SETBACK_X_P := 0.8
const SETBACK_D := Vector2(6.0, 16.0)
const SETBACK_D_P := 0.4
const SETBACK_MIN_W := 40.0


static func _upper_setback(spec: Dictionary, kind: String) -> void:
	var o: Dictionary = Plan.SETBACKS.get(String(spec["name"]), {})
	if o.is_empty() and not (kind == "tall" or kind == "stepped"):
		return
	if bool(o.get("off", false)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(int(spec["c"]), int(spec["r"])) ^ 0x2D5E7A11
	var k := int(o.get("k", rng.randi_range(2, 4)))
	var band := _gap_band(k)
	var ys := lerpf(band.x, maxf(band.x, band.y), rng.randf_range(0.25, 0.75))
	if o.has("y"):
		ys = float(o["y"])
	# the main (tallest) shaft
	var solids: Array = spec["solids"]
	var si := -1
	for i in solids.size():
		var s: Dictionary = solids[i]
		if String(s.get("role", "")) == "shaft" and (si < 0 or float(s["y1"]) > float(solids[si]["y1"])):
			si = i
	if si < 0:
		return
	var sh: Dictionary = solids[si]
	if ys <= float(sh["y0"]) + 4.0 or ys >= float(sh["y1"]) - 20.0:
		return
	var f := [float(sh["x0"]), float(sh["x1"]), float(sh["d0"]), float(sh["d1"])]
	var ins := [0.0, 0.0, 0.0, 0.0]   # west, east, south, north
	for side in 2:
		ins[side] = rng.randf_range(SETBACK_X.x, SETBACK_X.y) if rng.randf() < SETBACK_X_P else 0.0
	for side in 2:
		ins[2 + side] = rng.randf_range(SETBACK_D.x, SETBACK_D.y) if rng.randf() < SETBACK_D_P else 0.0
	for key in ["w", "e", "s", "n"]:
		if o.has(key):
			ins[["w", "e", "s", "n"].find(key)] = float(o[key])
	# keep the minimum width (scale the insets down)
	for ax in 2:
		var w: float = f[2 * ax + 1] - f[2 * ax]
		var tot: float = ins[2 * ax] + ins[2 * ax + 1]
		if w - tot < SETBACK_MIN_W and tot > 0.0:
			var k2 := maxf(w - SETBACK_MIN_W, 0.0) / tot
			ins[2 * ax] *= k2
			ins[2 * ax + 1] *= k2
	if ins[0] + ins[1] + ins[2] + ins[3] < 4.0:
		return
	var nf := [f[0] + ins[0], f[1] - ins[1], f[2] + ins[2], f[3] - ins[3]]
	var y_top := float(sh["y1"])
	solids[si] = _solid(f, float(sh["y0"]), ys, "shaft")
	solids.append(_solid(nf, ys, y_top, "shaft"))
	# everything standing on the shaft top (crowns, roof houses) and the spires move with it
	var sx: float = (nf[1] - nf[0]) / maxf(f[1] - f[0], 0.01)
	var sd: float = (nf[3] - nf[2]) / maxf(f[3] - f[2], 0.01)
	for s in solids:
		if float(s["y0"]) >= y_top - 0.01 and String(s.get("role", "")) != "shaft":
			s["x0"] = nf[0] + (float(s["x0"]) - f[0]) * sx
			s["x1"] = nf[0] + (float(s["x1"]) - f[0]) * sx
			s["d0"] = nf[2] + (float(s["d0"]) - f[2]) * sd
			s["d1"] = nf[2] + (float(s["d1"]) - f[2]) * sd
	for sp in spec["spires"]:
		if float(sp["y0"]) >= y_top - 0.01:
			sp["x"] = nf[0] + (float(sp["x"]) - f[0]) * sx
			sp["d"] = nf[2] + (float(sp["d"]) - f[2]) * sd
			if String(sp.get("kind", "")) != "mast":
				sp["hw"] = float(sp["hw"]) * minf(sx, sd)


# =====================================================================================
# Which layers a lot carries
# =====================================================================================

## A run of 2-5 layers (mostly contiguous) round the lot's centre (generate(): a coarse random
## field over the grid, ranked, so neighbours get similar centres and share layers, bridges exist,
## and the centres spread evenly over the whole stack: some lots low, some middle, some high). District lots add their
## listed layers; C3 and C4 (the spawn bridge) always carry the spawn layer and the top layer.
static func _carried(c: int, r: int, max_layer: int, centre_in: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(c, r) ^ 0x51ED27
	var top := Plan.LAYER_COUNT - 1
	var centre := centre_in + rng.randf_range(-0.8, 0.8)
	var lr := rng.randf()
	var n := 2 if lr < 0.2 else (3 if lr < 0.55 else (4 if lr < 0.85 else 5))
	var hi_lim := mini(max_layer, top)
	n = mini(n, hi_lim + 1)
	var start := clampi(roundi(centre - float(n - 1) * 0.5), 0, hi_lim - n + 1)
	var out: Array = []
	for i in n:
		out.append(start + i)
	if n >= 4 and rng.randf() < 0.25:
		out.remove_at(rng.randi_range(1, n - 2))   # one gap: "mostly contiguous"
	for li in Plan.district_layers(c, r):
		if not out.has(li):
			out.append(li)
	var nm := Plan.lot_name(c, r)
	if nm == "C3" or nm == "C4":
		for li in [Plan.SPAWN_LAYER, top]:
			if not out.has(li):
				out.append(li)
	out.sort()
	return out


## Smooth random value over the grid: bilinear between random nodes every 3 lots.
static func _field(c: int, r: int) -> float:
	var sp := 3.0
	var fx := float(c) / sp
	var fy := float(r) / sp
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := fx - ix
	var ty := fy - iy
	var v00 := _node(ix, iy)
	var v10 := _node(ix + 1, iy)
	var v01 := _node(ix, iy + 1)
	var v11 := _node(ix + 1, iy + 1)
	var v := lerpf(lerpf(v00, v10, tx), lerpf(v01, v11, tx), ty)
	return v


static func _node(i: int, j: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(1000 + i, 2000 + j)
	return rng.randf_range(-0.5, float(Plan.LAYER_COUNT) - 0.5)


# =====================================================================================
# Towers
# =====================================================================================

## [x0, x1, d0, d1] with each side inset by its own random amount.
static func _inset_rect(rng: RandomNumberGenerator, rc: Rect2, lo: float, hi: float) -> Array:
	return [rc.position.x + rng.randf_range(lo, hi), rc.end.x - rng.randf_range(lo, hi),
		rc.position.y + rng.randf_range(lo, hi), rc.end.y - rng.randf_range(lo, hi)]


static func _solid(f: Array, y0: float, y1: float, role: String) -> Dictionary:
	return {"x0": f[0], "x1": f[1], "d0": f[2], "d1": f[3], "y0": y0, "y1": y1, "role": role}


## Height scale: 1 at the default layer gap of 80 m.
static func _scale() -> float:
	return float(Plan.tune["layer_gap"]) / 80.0


## Height band [lo, hi] for a footprint change between layer i and i + 1 (i = -1: between the
## ground and layer 0; i = LAYER_COUNT - 1: above the top layer), clear of both layers.
static func _gap_band(i: int) -> Vector2:
	var lo: float
	var hi: float
	if i < 0:
		lo = Plan.ground_y() + 0.3 * float(Plan.tune["depth"])
		hi = Plan.layer_y(0) - LEVEL_CLEAR
	elif i >= Plan.LAYER_COUNT - 1:
		lo = Plan.top_y() + LEVEL_CLEAR
		hi = Plan.top_y() + LEVEL_CLEAR + 30.0 * _scale()
	else:
		lo = Plan.layer_y(i) + LEVEL_CLEAR
		hi = Plan.layer_y(i + 1) - LEVEL_CLEAR
	return Vector2(lo, hi)


## y pushed out of every layer's clear zone (upward).
static func _clear(y: float) -> float:
	for i in Plan.LAYER_COUNT:
		var ly := Plan.layer_y(i)
		if absf(y - ly) < LEVEL_CLEAR:
			y = ly + LEVEL_CLEAR
	return y


static func _tier_count(rng: RandomNumberGenerator) -> int:
	var t := rng.randf()
	return 1 if t < 0.2 else (2 if t < 0.62 else 3)


## Estimated height of n crown tiers on a shaft of min width w.
static func _crown_est(n: int, w: float) -> float:
	var h := 0.0
	for i in n:
		h += 0.45 * w * pow(0.8, i)
	return h


## Setback crown tiers on top of footprint f at y. Each tier is inset 8-20 % of the current
## width per side (asymmetric often) and 40-50 % of the shaft width tall. Returns [f, top_y].
static func _crown(rng: RandomNumberGenerator, solids: Array, f: Array, y: float, n: int, shaft_w: float) -> Array:
	var cur: Array = f.duplicate()
	for i in n:
		var w: float = cur[1] - cur[0]
		var dd: float = cur[3] - cur[2]
		var a := rng.randf_range(0.08, 0.2)
		var sym := rng.randf() < 0.55
		var ix0 := w * a
		var ix1 := w * (a if sym else rng.randf_range(0.08, 0.2))
		var b := rng.randf_range(0.08, 0.2)
		var id0 := dd * b
		var id1 := dd * (b if sym else rng.randf_range(0.08, 0.2))
		var nf := [cur[0] + ix0, cur[1] - ix1, cur[2] + id0, cur[3] - id1]
		if nf[1] - nf[0] < 7.0 or nf[3] - nf[2] < 7.0:
			break
		var h := shaft_w * rng.randf_range(0.4, 0.5) * pow(0.85, i)
		solids.append(_solid(nf, y, y + h, "crown"))
		cur = nf
		y += h
	return [cur, y]


## A spire on top of footprint f at y: 35-130 % of the shaft width tall.
static func _spire(rng: RandomNumberGenerator, f: Array, y: float, shaft_w: float) -> Dictionary:
	var top_w: float = minf(f[1] - f[0], f[3] - f[2])
	var k := rng.randf()
	var kind := "needle" if k < 0.5 else ("stepped" if k < 0.8 else "mast")
	var hw := top_w * rng.randf_range(0.15, 0.3) * 0.5
	if kind == "mast":
		hw = rng.randf_range(0.8, 1.4)
	elif kind == "stepped":
		hw = top_w * rng.randf_range(0.22, 0.34) * 0.5
	var h := shaft_w * rng.randf_range(0.35, 1.3)
	if kind == "mast":
		h = maxf(h, 30.0)
	return {"x": (f[0] + f[1]) * 0.5, "d": (f[2] + f[3]) * 0.5, "y0": y, "y1": y + h, "hw": hw, "kind": kind}


## Shaft from the ground to (top layer + rise), crown tiers, often a spire.
static func _tall(rng: RandomNumberGenerator, spec: Dictionary, f: Array, rise_lo := 60.0, rise_hi := 320.0, spire_p := 0.75) -> void:
	var s := _scale()
	var w: float = minf(f[1] - f[0], f[3] - f[2])
	var n := _tier_count(rng)
	var yt := Plan.top_y()
	var total := yt + rng.randf_range(rise_lo, rise_hi) * s
	var shaft_top := maxf(yt + LEVEL_CLEAR + 6.0 * s, total - _crown_est(n, w))
	var solids: Array = spec["solids"]
	solids.append(_solid(f, Plan.ground_y(), shaft_top, "shaft"))
	var cr := _crown(rng, solids, f, shaft_top, n, w)
	if rng.randf() < spire_p:
		spec["spires"].append(_spire(rng, cr[0], cr[1], w))


## Two slab towers on one lot, split along x or d with a 16-26 m slot between them.
static func _twin(rng: RandomNumberGenerator, spec: Dictionary, rc: Rect2, c: int, r: int) -> void:
	var along_x := rng.randf() < 0.5
	var gp := rng.randf_range(16.0, 26.0)
	var f := _inset_rect(rng, rc, 4.0, 12.0)
	var fa: Array
	var fb: Array
	if along_x:
		var mid: float = (f[0] + f[1]) * 0.5
		fa = [f[0], mid - gp * 0.5, f[2], f[3]]
		fb = [mid + gp * 0.5, f[1], f[2], f[3]]
	else:
		var mid: float = (f[2] + f[3]) * 0.5
		fa = [f[0], f[1], f[2], mid - gp * 0.5]
		fb = [f[0], f[1], mid + gp * 0.5, f[3]]
	var mirrored := rng.randf() < 0.55
	var sa := Plan.lot_seed(c, r) ^ 0x2545F491
	var ra := RandomNumberGenerator.new()
	ra.seed = sa
	var rb := RandomNumberGenerator.new()
	rb.seed = sa if mirrored else (sa ^ 0x1B873593)
	_tall(ra, spec, fa, 40.0, 240.0, 0.5)
	_tall(rb, spec, fb, 40.0, 240.0, 0.5)


## The shaft narrows in 2-3 steps on the way up: a podium below layer 0 (in the cloud), one
## somewhere in the stack (pushed clear of the layers), one above the top layer; then crown tiers.
## (The random draws keep the order of the original three-level version, so a seed keeps its
## footprints and setbacks.)
static func _stepped(rng: RandomNumberGenerator, spec: Dictionary, f: Array) -> void:
	var s := _scale()
	var yt := Plan.top_y()
	var bands := [_gap_band(-1),
		Vector2(Plan.layer_y(1) + LEVEL_CLEAR, Plan.layer_y(Plan.LAYER_COUNT - 2) - LEVEL_CLEAR),
		_gap_band(Plan.LAYER_COUNT - 1)]
	var pick: Array = [0, 1, 2]
	if rng.randf() < 0.6:
		pick.remove_at(rng.randi_range(0, 2))
	var solids: Array = spec["solids"]
	var cur: Array = f.duplicate()
	var y := Plan.ground_y()
	var w0: float = minf(f[1] - f[0], f[3] - f[2])
	for bi: int in pick:
		var band: Vector2 = bands[bi]
		var ys := _clear(rng.randf_range(band.x, maxf(band.x, band.y)))
		var nf: Array = cur.duplicate()
		var any := false
		for side in 4:
			if rng.randf() < 0.65:
				var amt := rng.randf_range(5.0, 14.0)
				nf[side] += amt if side % 2 == 0 else -amt
				any = true
		if not any:
			nf[0] += rng.randf_range(6.0, 12.0)
			nf[1] -= rng.randf_range(6.0, 12.0)
		if nf[1] - nf[0] < 36.0 or nf[3] - nf[2] < 36.0 or ys <= y + 4.0:
			continue
		solids.append(_solid(cur, y, ys, "step"))
		cur = nf
		y = ys
	var w: float = minf(cur[1] - cur[0], cur[3] - cur[2])
	var n := 1 if rng.randf() < 0.5 else 2
	var total := yt + rng.randf_range(50.0, 280.0) * s
	var shaft_top := maxf(maxf(yt + LEVEL_CLEAR + 6.0 * s, y + 10.0), total - _crown_est(n, w))
	solids.append(_solid(cur, y, shaft_top, "shaft"))
	var cr := _crown(rng, solids, cur, shaft_top, n, w0 * 0.8)
	if rng.randf() < 0.5:
		spec["spires"].append(_spire(rng, cr[0], cr[1], w))


## A flat roof between two layers in the upper half (between layer k and k + 1, k = 4..6),
## sometimes a podium step deep below, and a small stair house on the roof. Returns k (the
## highest layer the tower can carry).
static func _short(rng: RandomNumberGenerator, spec: Dictionary, f: Array) -> int:
	# one draw for both the gap and the height in it (the original version drew one roof height)
	var u := rng.randf() * 3.0
	var k := Plan.LAYER_COUNT / 2 + mini(int(u), 2)
	var lo := Plan.layer_y(k) + LEVEL_CLEAR
	var hi := Plan.layer_y(k + 1) - LEVEL_CLEAR - 12.0
	if hi < lo:
		hi = maxf(lo, Plan.layer_y(k + 1) - LEVEL_CLEAR)
	var roof := lerpf(lo, hi, u - floorf(u))
	var solids: Array = spec["solids"]
	var cur: Array = f.duplicate()
	var y := Plan.ground_y()
	if rng.randf() < 0.35:
		var band := _gap_band(-1)
		var ys := rng.randf_range(band.x, band.y)
		var nf: Array = cur.duplicate()
		var side := rng.randi_range(0, 3)
		var amt := rng.randf_range(8.0, 20.0)
		nf[side] += amt if side % 2 == 0 else -amt
		solids.append(_solid(cur, y, ys, "step"))
		cur = nf
		y = ys
	solids.append(_solid(cur, y, roof, "shaft"))
	if rng.randf() < 0.55:
		var w: float = cur[1] - cur[0]
		var dd: float = cur[3] - cur[2]
		var bw := rng.randf_range(12.0, 28.0)
		var bd := rng.randf_range(10.0, 22.0)
		var bx: float = cur[0] + rng.randf_range(4.0, maxf(4.0, w - bw - 4.0))
		var bz: float = cur[2] + rng.randf_range(4.0, maxf(4.0, dd - bd - 4.0))
		solids.append(_solid([bx, bx + bw, bz, bz + bd], roof, roof + rng.randf_range(6.0, 12.0), "roof"))
	return k


# =====================================================================================
# Stairs and elevator shafts (data)
# =====================================================================================

## Stairs between adjacent carried layers, elevator shafts on about half the towers, an express
## shaft from the ground to the top layer on about one tower in six.
static func _furniture(spec: Dictionary, kind: String) -> void:
	var layers: Array = spec["layers"]
	if layers.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(int(spec["c"]), int(spec["r"])) ^ 0x3C6EF372
	var occ: Array = []   # [face, e, s0, s1, y0, y1]
	var top := Plan.LAYER_COUNT - 1

	# elevator first (it wants a long, clear face)
	var express := kind != "short" and layers.has(top) and rng.randf() < 0.42
	var want_lift := express or (layers.size() >= 2 and rng.randf() < 0.5)
	if want_lift:
		var ylo := Plan.ground_y() + 2.0 if express else Plan.layer_y(int(layers[0])) - LIFT_CAP
		var yhi := Plan.layer_y(int(layers[layers.size() - 1])) + LIFT_CAP
		var doors: Array = []
		for li in layers:
			doors.append(Plan.layer_y(int(li)))
		if express:
			doors.push_front(Plan.ground_y())
		var faces := [0, 1, 2, 3]
		_shuffle(rng, faces)
		for f: int in faces:
			var at := _attach(spec, f, ylo + 0.5, yhi - 0.5, LIFT_W + 2.0 * LIFT_CORNER, LIFT_RING + LIFT_OUT)
			if at.is_empty():
				continue
			var lo: float = at[1]
			var hi: float = at[2]
			var t0 := rng.randf_range(lo + LIFT_CORNER, hi - LIFT_CORNER - LIFT_W)
			spec["lifts"].append({"face": f, "e": at[0], "t0": t0, "t1": t0 + LIFT_W,
				"y0": ylo, "y1": yhi, "doors": doors, "express": express})
			occ.append([f, at[0], t0 - LIFT_RING - 1.0, t0 + LIFT_W + LIFT_RING + 1.0, ylo, yhi])
			break

	# one stair door per connection between adjacent carried layers
	var pref := rng.randi_range(0, 3)
	var unit := STAIR_RUN + STAIR_LAND
	var lot := Plan.lot_rect(int(spec["c"]), int(spec["r"]))
	for k in layers.size() - 1:
		var lo_l: int = layers[k]
		var hi_l: int = layers[k + 1]
		if hi_l != lo_l + 1:
			continue
		var y0 := Plan.layer_y(lo_l)
		var y1 := Plan.layer_y(hi_l)
		var yt := y1 + DOOR_H + 1.0
		var faces := [0, 1, 2, 3]
		# prefer faces with room in front (the widened deck stays inside the lot)
		# and keep off the lift's face (one warm focus per place)
		var lift_face := -1 if (spec["lifts"] as Array).is_empty() else int(spec["lifts"][0]["face"])
		faces.sort_custom(func(a, b): return _room(spec, lot, a, y0) - (50.0 if a == lift_face else 0.0) > _room(spec, lot, b, y0) - (50.0 if b == lift_face else 0.0))
		var placed := false
		for f: int in faces:
			var at := _attach(spec, f, y0 + 0.5, y1 + 0.5, unit + 2.0 * (STAIR_CORNER + STAIR_PAD), 4.0)
			if at.is_empty():
				continue
			var room := _room(spec, lot, f, y0)
			if room < 4.0:
				continue
			var widen := minf(STAIR_WIDEN, room - 0.3)
			var lo: float = float(at[1]) + STAIR_CORNER + STAIR_PAD
			var hi: float = float(at[2]) - STAIR_CORNER - STAIR_PAD - unit
			for attempt in 3:
				var sa := rng.randf_range(lo, hi)
				var dir := 1.0 if rng.randf() < 0.5 else -1.0
				var foot := sa if dir > 0.0 else sa + unit
				var a0 := sa - STAIR_PAD
				var a1 := sa + unit + STAIR_PAD
				if _occupied(occ, f, at[0], a0, a1, y0, yt):
					continue
				spec["stairs"].append({"lo": lo_l, "hi": hi_l, "face": f, "e": at[0], "foot": foot, "dir": dir,
					"widen": widen, "a0": a0, "a1": a1, "door": foot + dir * (STAIR_RUN + STAIR_LAND * 0.5)})
				occ.append([f, at[0], a0, a1, y0, yt])
				placed = true
				break
			if placed:
				break


## Free distance from face f of the tower (at height y) to the lot line.
static func _room(spec: Dictionary, lot: Rect2, f: int, y: float) -> float:
	var rc := _main_rect(spec, y + 1.0)
	if rc.size == Vector2.ZERO:
		return 0.0
	match f:
		0: return lot.end.y - rc.end.y
		1: return rc.position.y - lot.position.y
		2: return lot.end.x - rc.end.x
	return rc.position.x - lot.position.x


static func _occupied(occ: Array, f: int, e: float, s0: float, s1: float, y0: float, y1: float) -> bool:
	for o in occ:
		if int(o[0]) != f or absf(float(o[1]) - e) > 0.01:
			continue
		if s1 + 1.0 > float(o[2]) and s0 - 1.0 < float(o[3]) and y1 + 0.5 >= float(o[4]) and y0 - 0.5 <= float(o[5]):
			return true
	return false


static func _shuffle(rng: RandomNumberGenerator, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## Can something stand against face f of the tower over the whole height y0..y1? The wall must be
## the same plane over that height for a stretch of at least min_len, and the strip out_w in
## front of it must not touch any other solid of the lot. Returns [e, lo, hi] (the common extent
## along the face) or [] if not.
static func _attach(spec: Dictionary, f: int, y0: float, y1: float, min_len: float, out_w: float) -> Array:
	var base := _main_rect(spec, y0)
	if base.size == Vector2.ZERO:
		return []
	var e := face_e(base, f)
	var lo := face_lo(base, f)
	var hi := face_hi(base, f)
	# solids of this column (the ones overlapping the base rect in plan) over y0..y1
	var cov: Array = []
	for s in spec["solids"]:
		var sy0 := float(s["y0"])
		var sy1 := float(s["y1"])
		if sy1 <= y0 or sy0 >= y1:
			continue
		var rc := _rect(s)
		if not rc.intersects(base):
			continue
		if not is_equal_approx(face_e(rc, f), e):
			return []
		lo = maxf(lo, face_lo(rc, f))
		hi = minf(hi, face_hi(rc, f))
		cov.append(Vector2(sy0, sy1))
	if hi - lo < min_len:
		return []
	# the column must cover y0..y1 without a hole
	cov.sort_custom(func(a, b): return a.x < b.x)
	var reach := y0
	for v: Vector2 in cov:
		if v.x > reach + 0.01:
			return []
		reach = maxf(reach, v.y)
	if reach < y1 - 0.01:
		return []
	# the strip in front must be clear of every other solid of the lot in that height range
	var strip := strip_rect(f, e, lo, hi, 0.0, out_w)
	for s in spec["solids"]:
		if float(s["y1"]) <= y0 or float(s["y0"]) >= y1:
			continue
		var rc := _rect(s)
		if rc.intersects(base):
			continue
		if rc.grow(0.5).intersects(strip):
			return []
	return [e, lo, hi]


static func _main_rect(spec: Dictionary, y: float) -> Rect2:
	var best := Rect2()
	for rc: Rect2 in footprint_at(spec, y):
		if rc.get_area() > best.get_area():
			best = rc
	return best


static func _rect(s: Dictionary) -> Rect2:
	return Rect2(float(s["x0"]), float(s["d0"]), float(s["x1"]) - float(s["x0"]), float(s["d1"]) - float(s["d0"]))


## Wall plane of face f of rect rc (d for north / south, x for east / west).
static func face_e(rc: Rect2, f: int) -> float:
	match f:
		0: return rc.end.y
		1: return rc.position.y
		2: return rc.end.x
	return rc.position.x


static func face_lo(rc: Rect2, f: int) -> float:
	return rc.position.x if f <= 1 else rc.position.y


static func face_hi(rc: Rect2, f: int) -> float:
	return rc.end.x if f <= 1 else rc.end.y


## Outward sign of face f along its axis (+1 north / east, -1 south / west).
static func face_sign(f: int) -> float:
	return 1.0 if f == 0 or f == 2 else -1.0


## Plan rect (x, d) of the strip t0..t1 along face f (wall plane e), o0..o1 out from the wall.
static func strip_rect(f: int, e: float, t0: float, t1: float, o0: float, o1: float) -> Rect2:
	match f:
		0: return Rect2(t0, e + o0, t1 - t0, o1 - o0)
		1: return Rect2(t0, e - o1, t1 - t0, o1 - o0)
		2: return Rect2(e + o0, t0, o1 - o0, t1 - t0)
	return Rect2(e - o1, t0, o1 - o0, t1 - t0)


## The lift shafts of the spec that pass height y, as plan rects.
static func lift_rects_at(spec: Dictionary, y: float) -> Array:
	var out: Array = []
	for lf in spec.get("lifts", []):
		if float(lf["y0"]) <= y and y < float(lf["y1"]):
			out.append(strip_rect(int(lf["face"]), float(lf["e"]), float(lf["t0"]), float(lf["t1"]), 0.0, LIFT_OUT))
	return out


## Intervals [s0, s1] along face f of rect rc that stairs or lifts occupy within heights y0..y1.
static func face_obstacles(spec: Dictionary, rc: Rect2, f: int, y0: float, y1: float) -> Array:
	var e := face_e(rc, f)
	var out: Array = []
	for st in spec.get("stairs", []):
		if int(st["face"]) != f or absf(float(st["e"]) - e) > 0.01:
			continue
		var ylo := Plan.layer_y(int(st["lo"]))
		var yhi := Plan.layer_y(int(st["hi"]))
		# the stair unit on the lower deck, the doorway on the upper one
		if y1 >= ylo and y0 <= ylo + STAIR_RISE + DOOR_H + 1.0:
			out.append(Vector2(float(st["a0"]), float(st["a1"])))
		elif y1 >= yhi and y0 <= yhi + DOOR_H + 0.5:
			out.append(Vector2(float(st["door"]) - DOOR_W, float(st["door"]) + DOOR_W))
	for lf in spec.get("lifts", []):
		if int(lf["face"]) != f or absf(float(lf["e"]) - e) > 0.01:
			continue
		if float(lf["y1"]) < y0 or float(lf["y0"]) > y1:
			continue
		out.append(Vector2(float(lf["t0"]) - 0.5, float(lf["t1"]) + 0.5))
	return out


## Centre (along face f of rc) of the widest stretch free of obstacles, if it is at least w long;
## the face centre if nothing is in the way; NAN if nothing fits.
static func free_spot(spec: Dictionary, rc: Rect2, f: int, y0: float, y1: float, w: float, margin := 1.0) -> float:
	var lo := face_lo(rc, f) + margin
	var hi := face_hi(rc, f) - margin
	var obs := face_obstacles(spec, rc, f, y0, y1)
	if obs.is_empty():
		return (lo + hi) * 0.5 if hi - lo >= w else NAN
	obs.sort_custom(func(a, b): return a.x < b.x)
	var best_len := -1.0
	var best := NAN
	var cur := lo
	for o: Vector2 in obs:
		if o.x - cur > best_len:
			best_len = o.x - cur
			best = (cur + o.x) * 0.5
		cur = maxf(cur, o.y)
	if hi - cur > best_len:
		best_len = hi - cur
		best = (cur + hi) * 0.5
	return best if best_len >= w else NAN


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
