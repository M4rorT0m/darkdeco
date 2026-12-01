extends RefCounted
## THE FAR SKYLINE (decoration only, into ctx.decor): three rings of very large, simple deco
## silhouettes beyond the outer city, about 1.5-4.5 km out: closed boxes with setbacks,
## setback crowns and spires, the tallest with the maroon-violet tip on their top tens of
## metres. Each ring is a step lighter and bluer (and carries a little less fog weight, so the
## farthest still read as silhouettes against the red sky rather than melting into the haze).
## The real fog does the fading.

const Plan = preload("res://openworld/plan.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")

## Per ring: offset beyond the outer city (m) lo/hi, spacing along the ring lo/hi, footprint lo/hi,
## roof height lo/hi (x the top layer height), fog weight, face colours (n/s, e/w).
const RINGS := [
	{"off": [260.0, 520.0], "gap": [150.0, 260.0], "w": [45.0, 110.0], "h": [0.7, 2.1], "fw": 0.72, "ns": "#1b2830", "ew": "#222f36"},
	{"off": [900.0, 1300.0], "gap": [190.0, 320.0], "w": [70.0, 150.0], "h": [0.9, 2.6], "fw": 0.6, "ns": "#222f38", "ew": "#28353d"},
	{"off": [1800.0, 2500.0], "gap": [240.0, 400.0], "w": [100.0, 210.0], "h": [1.1, 3.1], "fw": 0.5, "ns": "#2a3742", "ew": "#2f3c46"},
]

static var stats := {}


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	stats = {"towers": 0, "strips": 0}
	var he := Outer.half_extent()
	var H := maxf(Plan.top_y(), 100.0)
	var gy := Plan.ground_y()
	for k in RINGS.size():
		var R: Dictionary = RINGS[k]
		var rng := RandomNumberGenerator.new()
		rng.seed = (int(Plan.tune["seed"]) * 0x2545F491) ^ (0x9E3779B9 + k * 0x85EBCA6B)
		var fw: float = R["fw"]
		var ns := Color(String(R["ns"]))
		var ew := Color(String(R["ew"]))
		var p := DK.pal(ns, ew, DK.ROOF, fw)
		var th := 0.0
		while th < TAU:
			var off := rng.randf_range(R["off"][0], R["off"][1])
			var dir := Vector2(cos(th), sin(th))
			# distance from the centre to the outer city's box along dir, then the ring offset
			var tb := minf(he.x / maxf(absf(dir.x), 1e-4), he.y / maxf(absf(dir.y), 1e-4))
			var dist := tb + off
			var pos := dir * dist
			var w := rng.randf_range(R["w"][0], R["w"][1])
			var wd := w * rng.randf_range(0.6, 1.25)
			var top := H * rng.randf_range(R["h"][0], R["h"][1])
			_tower(b, rng, pos, w, wd, gy, top, H, p, fw, ns, ew)
			# sometimes a slimmer companion right beside it
			if rng.randf() < 0.35:
				var side := Vector2(-dir.y, dir.x) * (w * 0.5 + rng.randf_range(20.0, 60.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
				var back := dir * rng.randf_range(-40.0, 120.0)
				var w2 := w * rng.randf_range(0.35, 0.6)
				_tower(b, rng, pos + side + back, w2, w2 * rng.randf_range(0.7, 1.2), gy, top * rng.randf_range(0.6, 1.15), H, p, fw, ns, ew)
			th += rng.randf_range(R["gap"][0], R["gap"][1]) / dist


static func _tower(b, rng: RandomNumberGenerator, pos: Vector2, w: float, wd: float, gy: float, top: float, H: float, p: Array, fw: float, ns: Color, ew: Color) -> void:
	# world: x = pos.x, d = pos.y
	var f := [pos.x - w * 0.5, pos.x + w * 0.5, pos.y - wd * 0.5, pos.y + wd * 0.5]
	var tip := top > H * 1.15
	var pt := p
	if tip:
		pt = DK.pal_ramp(DK.c_fw(ns, fw), DK.c_fw(DK.TIP, fw * 0.6), DK.c_fw(ew, fw), DK.c_fw(DK.TIP, fw * 0.6), DK.c_fw(DK.ROOF, fw), top - 25.0, top + 90.0)
	var parts := DK.tower(b, rng, f, gy, top, {"pal": p, "pal_tip": pt, "tip": tip, "spire_p": 0.6, "setback_p": 0.75})
	stats["towers"] += 1
	# a group of 3-4 tall lit strips high on some shafts: cool above, warm at the feet
	if parts.is_empty() or rng.randf() > 0.22:
		return
	var sh: Array = parts[parts.size() - 1]
	var sf: Array = sh[0]
	var y1: float = float(sh[2]) - 6.0
	var hh := minf(rng.randf_range(40.0, 90.0), (float(sh[2]) - float(sh[1])) * 0.5)
	if hh < 20.0:
		return
	var face := rng.randi_range(0, 3)
	var fo := DK.face_of(sf, face)
	var L: float = float(fo[2]) - float(fo[1])
	var n := rng.randi_range(3, 4)
	var sw := clampf(L * 0.05, 2.5, 6.0)
	var sp := sw * rng.randf_range(0.6, 1.2)
	var total := n * sw + (n - 1) * sp
	if total > L - 8.0:
		return
	var t0: float = float(fo[1]) + (L - total) * 0.5
	var col := DK.c_fw(Color("#9a8370"), fw * 0.85)
	for i in n:
		DK.pane(b, face, fo[0], t0 + i * (sw + sp), t0 + i * (sw + sp) + sw, y1 - hh, y1, col, 1, 1, 0.0, 1.0)
		stats["strips"] += 1
