extends RefCounted
## Massing of the open world: pure data, no nodes. The "Towers" package replaces the body of
## generate(); footprint_at() and top_of() are final.

const Plan = preload("res://openworld/plan.gd")

## No setback within this distance (m) of a level: deck bands wrap footprint_at(spec, level_y).
const LEVEL_CLEAR := 14.0


## One spec per lot of the 8x6 grid (including plazas):
## {"c": int, "r": int, "name": "D3", "district": String, "type": "tall"|"twin"|"stepped"|"short"|"plaza",
##  "solids": [{"x0","x1","d0","d1","y0","y1"}, ...],   # every closed box of the massing, WORLD coordinates, y absolute
##  "spire": {} or {"x","d","y0","y1","hw"}}
## Extra keys (Towers package only, others may ignore them):
##   solid "role": "shaft" | "step" | "crown" | "roof" (a small stair house on a short roof)
##   spire "kind": "needle" | "mast" | "stepped"
##   spec "spires": every spire of the lot (a twin can have two; "spire" is the first or {})
## At any height the solids of one spec never overlap (stacked tiers or disjoint twins), and no
## footprint changes within LEVEL_CLEAR of a level.
static func generate() -> Array:
	var out: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			out.append(_lot(c, r))
	return out


static func _lot(c: int, r: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.lot_seed(c, r)
	var district := Plan.district_of(c, r)
	var dl := Plan.district_levels(c, r)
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
	if district != "":
		if kind == "plaza":
			kind = "tall"
		elif kind == "short" and dl.has(2):
			kind = "stepped"
	var spec := {"c": c, "r": r, "name": Plan.lot_name(c, r), "district": district,
		"type": kind, "solids": [], "spire": {}, "spires": []}
	var rc := Plan.lot_rect(c, r)
	match kind:
		"tall":
			_tall(rng, spec, _inset_rect(rng, rc, 4.0, 14.0))
		"twin":
			_twin(rng, spec, rc, c, r)
		"stepped":
			_stepped(rng, spec, _inset_rect(rng, rc, 4.0, 9.0))
		"short":
			_short(rng, spec, _inset_rect(rng, rc, 4.0, 14.0))
	if not (spec["spires"] as Array).is_empty():
		spec["spire"] = spec["spires"][0]
	return spec


## [x0, x1, d0, d1] with each side inset by its own random amount.
static func _inset_rect(rng: RandomNumberGenerator, rc: Rect2, lo: float, hi: float) -> Array:
	return [rc.position.x + rng.randf_range(lo, hi), rc.end.x - rng.randf_range(lo, hi),
		rc.position.y + rng.randf_range(lo, hi), rc.end.y - rng.randf_range(lo, hi)]


static func _solid(f: Array, y0: float, y1: float, role: String) -> Dictionary:
	return {"x0": f[0], "x1": f[1], "d0": f[2], "d1": f[3], "y0": y0, "y1": y1, "role": role}


static func _scale() -> float:
	return float(Plan.tune["gap"]) / 280.0


## y pushed out of every level's clear zone (upward if possible).
static func _clear(y: float) -> float:
	for i in 3:
		var ly := Plan.level_y(i)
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


## Shaft from the ground to (top level + rise), crown tiers, often a spire.
static func _tall(rng: RandomNumberGenerator, spec: Dictionary, f: Array, rise_lo := 60.0, rise_hi := 320.0, spire_p := 0.75) -> void:
	var s := _scale()
	var w: float = minf(f[1] - f[0], f[3] - f[2])
	var n := _tier_count(rng)
	var total := Plan.level_y(2) + rng.randf_range(rise_lo, rise_hi) * s
	var shaft_top := maxf(Plan.level_y(2) + LEVEL_CLEAR + 6.0 * s, total - _crown_est(n, w))
	var solids: Array = spec["solids"]
	solids.append(_solid(f, Plan.level_y(0), shaft_top, "shaft"))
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


## The shaft narrows in 2-3 steps on the way up (between ground and mid, between mid and top,
## above top), then 1-2 crown tiers and sometimes a spire.
static func _stepped(rng: RandomNumberGenerator, spec: Dictionary, f: Array) -> void:
	var g := float(Plan.tune["gap"])
	var s := _scale()
	var yg := Plan.level_y(0)
	var ym := Plan.level_y(1)
	var yt := Plan.level_y(2)
	var bands := [[yg + 0.3 * g, ym - 0.12 * g], [ym + 0.2 * g, yt - 0.12 * g], [yt + 0.12 * g, yt + 0.4 * g]]
	var pick: Array = [0, 1, 2]
	if rng.randf() < 0.6:
		pick.remove_at(rng.randi_range(0, 2))
	var solids: Array = spec["solids"]
	var cur: Array = f.duplicate()
	var y := yg
	var w0: float = minf(f[1] - f[0], f[3] - f[2])
	for bi in pick:
		var ys := _clear(rng.randf_range(bands[bi][0], bands[bi][1]))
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
		if nf[1] - nf[0] < 36.0 or nf[3] - nf[2] < 36.0:
			continue
		solids.append(_solid(cur, y, ys, "step"))
		cur = nf
		y = ys
	var w: float = minf(cur[1] - cur[0], cur[3] - cur[2])
	var n := 1 if rng.randf() < 0.5 else 2
	var total := yt + rng.randf_range(50.0, 280.0) * s
	var shaft_top := maxf(maxf(yt + LEVEL_CLEAR + 6.0 * s, y + 0.12 * g), total - _crown_est(n, w))
	solids.append(_solid(cur, y, shaft_top, "shaft"))
	var cr := _crown(rng, solids, cur, shaft_top, n, w0 * 0.8)
	if rng.randf() < 0.5:
		spec["spires"].append(_spire(rng, cr[0], cr[1], w))


## A flat roof below the top level (between mid + 60 m and top - 40 m at gap 280), sometimes
## a podium step below mid and a small stair house on the roof.
static func _short(rng: RandomNumberGenerator, spec: Dictionary, f: Array) -> void:
	var g := float(Plan.tune["gap"])
	var yg := Plan.level_y(0)
	var ym := Plan.level_y(1)
	var yt := Plan.level_y(2)
	var roof := rng.randf_range(ym + g * 60.0 / 280.0, yt - g * 40.0 / 280.0)
	roof = clampf(roof, ym + LEVEL_CLEAR, yt - LEVEL_CLEAR)
	var solids: Array = spec["solids"]
	var cur: Array = f.duplicate()
	var y := yg
	if rng.randf() < 0.35:
		var ys := _clear(rng.randf_range(yg + 0.3 * g, ym - 0.15 * g))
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
