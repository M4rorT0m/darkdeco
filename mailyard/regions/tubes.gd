extends "res://mailyard/kit.gd"
## TERRITORY tubes: the Tube Exchange building, every pneumatic trunk (plan trunks()) all the way into
## the faces it enters, its drops and pylons, and the rail: rail head platforms, track bed, the run
## through the rail gate, the rail viaduct stub with its piers. Numbers: mailyard/plan.gd.
## Trunks: each is a flat band of P.TUBE_COUNT square tubes side by side at ONE height
## (P.tube_y()), straight runs with mitred bends, near-black (P.CABLE); a short drop into the
## exchange roof at the start; slim pylons every P.TUBE_PYLON_STEP m where nothing stands under it.


func build(p_b) -> void:
	begin_my(p_b, 16)
	_exchange()
	_rail()
	var tr: Dictionary = P.trunks()
	for key in tr:
		var pts: Array = tr[key]
		for k in P.TUBE_COUNT:
			var off := (float(k) - (P.TUBE_COUNT - 1) * 0.5) * (P.TUBE_W + P.TUBE_GAP)
			_tube(pts, off)
		_drops(pts)
		_pylons(pts)


# -------------------------------------------------------------------------------------------
# 13  the Tube Exchange

func _exchange() -> void:
	rbox(P.EXCHANGE, P.deck_y() - P.SINK, P.layer_y(P.L3) + P.EXCHANGE_H)


# -------------------------------------------------------------------------------------------
# 10  rail head, the run to the rail gate, the viaduct stub

func _rail() -> void:
	var y := P.deck_y()
	var s := P.SINK
	for r in P.PLATFORMS:
		rbox(r, y - s, y + P.PLATFORM_H)
	rbox(P.TRACK_BED, y - s, y + P.TRACK_BED_H, pier_sh)
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5
	# the track bed from the rail head's east end through the gate to the viaduct's end
	box(P.RAIL_HEAD[1] - s, P.viaduct_x1(), y - s, y + P.TRACK_BED_H, g0 + 2.0, g1 - 2.0, pier_sh)
	# viaduct slab: from inside the deck edge out to the stub's end, on plain piers
	box(P.X1 - 10.0, P.viaduct_x1(), y - P.VIADUCT_T, y, g0, g1, wall)
	for x in P.link_pier_xs(P.viaduct_x1()):
		link_pier(x, g0, g1, y - P.VIADUCT_T)


# -------------------------------------------------------------------------------------------
# trunks

## The left normal (toward +90 degrees) of a plan direction.
static func _left(t: Vector2) -> Vector2:
	return Vector2(-t.y, t.x)


## The plan point of offset `o` at polyline vertex i (mitred at the bends).
static func _at(pts: Array, i: int, o: float) -> Vector2:
	var n := pts.size()
	var p: Vector2 = pts[i]
	if i == 0:
		return p + _left((pts[1] - pts[0]).normalized()) * o
	if i == n - 1:
		return p + _left((pts[n - 1] - pts[n - 2]).normalized()) * o
	var na := _left((pts[i] - pts[i - 1]).normalized())
	var nb := _left((pts[i + 1] - pts[i]).normalized())
	var m := (na + nb).normalized()
	return p + m * (o / m.dot(nb))


static func _w(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


## One closed square tube along the polyline at lateral offset `off`.
func _tube(pts: Array, off: float) -> void:
	var h := P.TUBE_W * 0.5
	var yc := P.tube_y()
	var secs: Array = []
	for i in pts.size():
		var a := _at(pts, i, off - h)
		var c2 := _at(pts, i, off + h)
		secs.append([_w(a, yc - h), _w(c2, yc - h), _w(c2, yc + h), _w(a, yc + h)])
	for i in pts.size() - 1:
		var sa: Array = secs[i]
		var sb: Array = secs[i + 1]
		var mid := Vector3.ZERO
		for v in sa + sb:
			mid += v
		mid /= 8.0
		for e in 4:
			var j := (e + 1) % 4
			var q := PackedVector3Array([sa[e], sa[j], sb[j], sb[e]])
			var n := Builder.newell(q).normalized()
			if n.dot((q[0] + q[1] + q[2] + q[3]) * 0.25 - mid) < 0.0:
				n = -n
			b.quad(q[0], q[1], q[2], q[3], P.CABLE, n)
	var t0: Vector2 = (pts[1] - pts[0]).normalized()
	var last := pts.size() - 1
	var t1: Vector2 = (pts[last] - pts[last - 1]).normalized()
	var s0: Array = secs[0]
	var s1: Array = secs[last]
	b.quad(s0[0], s0[1], s0[2], s0[3], P.CABLE, -_w(t0, 0.0))
	b.quad(s1[0], s1[1], s1[2], s1[3], P.CABLE, _w(t1, 0.0))


## The drop at the trunk's start: each tube turns down into the exchange's roof.
func _drops(pts: Array) -> void:
	var h := P.TUBE_W * 0.5
	var roof := P.layer_y(P.L3) + P.EXCHANGE_H
	for k in P.TUBE_COUNT:
		var off := (float(k) - (P.TUBE_COUNT - 1) * 0.5) * (P.TUBE_W + P.TUBE_GAP)
		var p := _at(pts, 0, off)
		box(p.x - h, p.x + h, roof - P.SINK, P.tube_y() - h + 0.3, p.y - h, p.y + h, P.CABLE)


## Slim pylons every TUBE_PYLON_STEP m along the trunk where no building stands under it.
func _pylons(pts: Array) -> void:
	var foot: Array = P.footprints()
	var dist := 0.0
	var nxt := P.TUBE_PYLON_STEP * 0.5
	var pw := P.TUBE_PYLON_W * 0.5
	var hw := P.TUBE_PYLON_HEAD * 0.5
	var y_head := P.tube_y() - P.TUBE_W * 0.5
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var c2: Vector2 = pts[i + 1]
		var seg := a.distance_to(c2)
		while nxt <= dist + seg:
			var p := a.lerp(c2, (nxt - dist) / seg)
			nxt += P.TUBE_PYLON_STEP
			var blocked := false
			for r in foot:
				if p.x > r[0] - hw and p.x < r[1] + hw and p.y > r[2] - hw and p.y < r[3] + hw:
					blocked = true
					break
			if blocked:
				continue
			var dk: Array = P.DECK
			var on_deck: bool = p.x > dk[0] and p.x < dk[1] and p.y > dk[2] and p.y < dk[3]
			var y0 := P.deck_y() - P.SINK if on_deck else P.ground_y()
			box(p.x - pw, p.x + pw, y0, y_head - 2.0 + 0.2, p.y - pw, p.y + pw, pier_sh)
			box(p.x - hw, p.x + hw, y_head - 2.0, y_head + 0.3, p.y - hw, p.y + hw, pier_sh)
		dist += seg
