extends "res://powerplant/kit.gd"
## THE VAPOUR PLUME (optional; game arg --plume=0 leaves it out): a still column of vapour standing
## over each of the two big cooling towers: ONE closed smooth form per tower, rising out of the
## rim, widening a little, leaning gently east and closing in a broad rounded head. Flat haze teal
## (a step darker than the city haze #3c5764 low, lighter toward the head); no noise, no
## transparency, no lobes.

const LOW := Color("#2f4752")
const HIGH := Color("#3f5b66")
const PLUMED := [0, 1]       ## which TOWERS carry a plume
const SIDES := 24
const RISE := 560.0          ## from the rim to the top of the head
const LEAN := 230.0          ## eastward drift of the head (m)
const SWELL := 1.15          ## the column's widest radius, as a share of the rim radius


func build(p_b) -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--plume=0":
			return
	begin_pp(p_b, 801)
	for i in PLUMED:
		var t: Array = PP.TOWERS[i]
		_plume(t[0], PP.tower_y1(t), _rim_r(t))


## Rings from inside the tower's top up to the head; the centre drifts east with height.
func _plume(cc: Vector2, y1: float, rt: float) -> void:
	var ya := y1 - 30.0
	var n := 16
	var rings: Array = []
	for k in n + 1:
		var s := float(k) / float(n)
		var y := ya + (RISE + 30.0) * s
		var body := lerpf(0.9, SWELL, smoothstep(0.0, 0.7, s))
		var head := sqrt(maxf(1.0 - pow(maxf(s - 0.8, 0.0) / 0.2, 2.0), 0.0))
		var r := rt * body * head
		var x := LEAN * s * s
		rings.append([y, r, x])
	var sh := Callable(self, "vapour")
	for k in n:
		var r0: Array = rings[k]
		var r1: Array = rings[k + 1]
		for j in SIDES:
			var a0 := TAU * float(j) / float(SIDES)
			var a1 := TAU * float(j + 1) / float(SIDES)
			var p00 := _pp(cc, a0, r0)
			var p01 := _pp(cc, a1, r0)
			var p10 := _pp(cc, a0, r1)
			var p11 := _pp(cc, a1, r1)
			var n00 := _pn(a0, r0, rings, k)
			var n01 := _pn(a1, r0, rings, k)
			var n10 := _pn(a0, r1, rings, k + 1)
			var n11 := _pn(a1, r1, rings, k + 1)
			var fn := (n00 + n01 + n10 + n11).normalized()
			if float(r0[1]) > 0.01:
				_vtri(p00, p01, p11, n00, n01, n11, sh, fn)
			if float(r1[1]) > 0.01:
				_vtri(p00, p11, p10, n00, n11, n10, sh, fn)
	# the bottom (inside the tower, under its cap): a disc
	var ring := PackedVector3Array()
	for j in SIDES:
		ring.append(_pp(cc, TAU * float(j) / float(SIDES), rings[0]))
	b.poly(ring, LOW, Kit.N_DOWN)


static func _pp(cc: Vector2, a: float, ring: Array) -> Vector3:
	var r: float = ring[1]
	return Vector3(cc.x + float(ring[2]) + r * cos(a), float(ring[0]), -(cc.y + r * sin(a)))


## The meridian normal from the neighbouring rings (central difference of the radius).
static func _pn(a: float, ring: Array, rings: Array, k: int) -> Vector3:
	var lo: Array = rings[maxi(k - 1, 0)]
	var hi: Array = rings[mini(k + 1, rings.size() - 1)]
	var dr := (float(hi[1]) - float(lo[1])) / maxf(float(hi[0]) - float(lo[0]), 1e-3)
	var m := Vector2(1.0, -dr).normalized()
	if k == rings.size() - 1:
		m = Vector2(0.0, 1.0)
	return Vector3(cos(a) * m.x, m.y, -sin(a) * m.x).normalized()


static func _rim_r(t: Array) -> float:
	var r0: float = t[1]
	var rw: float = t[2]
	var y0 := PP.ground_y()
	var y1 := PP.tower_y1(t)
	var yw := lerpf(y0, y1, PP.WAIST_T)
	var cv := (yw - y0) / sqrt(pow(r0 / rw, 2.0) - 1.0)
	var u := (y1 - yw) / cv
	return rw * sqrt(1.0 + u * u)


## Flat haze teal, lighter toward the head and a touch lighter on the sky side; no DEEP tops.
func vapour(p: Vector3, n: Vector3) -> Color:
	var t := clampf((p.y - PP.layer_y(5)) / RISE, 0.0, 1.0)
	return Light.stone(LOW.lerp(HIGH, t), n, 0.0, [], 1.0, 0.14)
