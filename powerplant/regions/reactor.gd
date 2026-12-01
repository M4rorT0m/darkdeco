extends "res://powerplant/kit.gd"
## THE REACTOR (powerplant/plan.gd REACTOR_*): a broad stepped drum set low in front, between the
## cooling towers and the boiler house, "something else is in here too". A smooth drum with a
## ring of giant flat ribs (REACTOR_RIBS) rising from the ground and dying into a heavy plain
## cornice ring, a setback drum on it, and a shallow dome. One plain duct bridge (a horizontal
## band) joins it to the boiler house's west face. No windows, no light.

const RIB_W := 22.0          ## rib width (m) ...
const RIB_P := 12.0          ## ... and projection
const CORNICE_H := 30.0
const CORNICE_P := 6.0
const DUCT_HW := 14.0
const DUCT_HH := 16.0


func build(p_b) -> void:
	begin_pp(p_b, 601)
	var cc := PP.REACTOR_C
	var y0 := PP.ground_y()
	var y1 := PP.reactor_y1()
	var y2 := PP.reactor_y2()
	var r := PP.REACTOR_R
	var curve := Callable(self, "curve_sh")
	var corn0 := y1 - CORNICE_H
	revolve(cc, heights(y0, corn0, 3), cone(y0, r, corn0, r), PP.REACTOR_SIDES, curve, false, true)
	# the cornice ring (its underside an annulus), its top closes the drum
	var rc := r + CORNICE_P
	revolve(cc, [corn0, y1], cone(corn0, rc, y1, rc), PP.REACTOR_SIDES, Callable(self, "curve_band_sh"), true, false)
	annulus(cc, corn0, r - 0.5, rc, PP.REACTOR_SIDES, false)
	# the ribs: flat-fronted radial piers, ground .. into the cornice
	var pier := Callable(self, "pier_col")
	for i in PP.REACTOR_RIBS:
		var a := TAU * (float(i) + 0.5) / float(PP.REACTOR_RIBS)
		var o := Vector2(cos(a), sin(a))
		var t := Vector2(-o.y, o.x)
		c = cc
		var ri := r - 4.0
		var ro := r + RIB_P
		var pts := [o * ri - t * RIB_W * 0.5, o * ro - t * RIB_W * 0.5, o * ro + t * RIB_W * 0.5, o * ri + t * RIB_W * 0.5]
		prism(pts, y0, corn0 + 1.0, pier, true, true)
		c = Vector2.ZERO
	# the setback drum and the dome
	revolve(cc, [y1, y2], cone(y1, PP.REACTOR_R2, y2, PP.REACTOR_R2), PP.REACTOR_SIDES, curve, false, false)
	_dome(cc, y2, PP.reactor_y3(), PP.REACTOR_R2)
	# the duct bridge to the boiler house (a box along x, its ends buried in both masses)
	var dd := -118.0
	var yd := y1 - 120.0
	var xa := cc.x + sqrt(r * r - pow(dd - cc.y, 2.0)) - 22.0
	box(xa, float(PP.BOILER[0]) + 10.0, yd - DUCT_HH, yd + DUCT_HH, dd - DUCT_HW, dd + DUCT_HW, Callable(self, "band_col"))


## A shallow spherical dome of radius rb on the plane y2 rising to y3 (the drum below it has no
## top, so the dome is its roof).
func _dome(cc: Vector2, y2: float, y3: float, rb: float) -> void:
	var h := y3 - y2
	var rs := (rb * rb + h * h) / (2.0 * h)
	var yc := y3 - rs
	var ys: Array = []
	for i in 7:
		ys.append(lerpf(y2, y3, 1.0 - pow(1.0 - float(i) / 6.0, 1.6)))
	var prof := func(y: float) -> Array:
		var rr := sqrt(maxf(rs * rs - (y - yc) * (y - yc), 0.0))
		var nm := Vector2(rr, y - yc).normalized()
		return [rr, nm.x, nm.y]
	revolve(cc, ys, prof, PP.REACTOR_SIDES, Callable(self, "curve_sh"), false, false)
