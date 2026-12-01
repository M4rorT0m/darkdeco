extends "res://powerplant/kit.gd"
## THE STACKS (powerplant/plan.gd STACKS): three slim tapering round chimneys behind the boiler
## house, the tallest things of the plant, rising past L8. Each: a square plinth at the foot, the
## smooth tapering shaft, a plain proud crown band, a dark recessed cap inside the rim. One plain
## duct band runs across all three above the boiler house's roof (a horizontal band in the sky).
## LIGHT: one small amber point on the rim of each stack (step 4), lighting the crown band.

const PLINTH_H := 70.0
const CROWN_H := 26.0
const CROWN_P := 3.5
const CAP_DROP := 14.0
const DUCT_HH := 11.0        ## the duct band: half height ...
const DUCT_HD := 9.0         ## ... half depth


func build(p_b) -> void:
	begin_pp(p_b, 501)
	var y0 := PP.ground_y()
	var curve := Callable(self, "curve_sh")
	var band := Callable(self, "curve_band_sh")
	for s in PP.STACKS:
		var cc: Vector2 = s[0]
		var r0: float = s[1]
		var r1: float = s[2]
		var y1 := PP.stack_y1(s)
		var yc := y1 - CROWN_H
		_lamps_for(cc, r1, y1)
		# plinth
		c = cc
		block(r0 + 12.0, r0 + 12.0, y0, y0 + PLINTH_H, Callable(self, "wall_col"))
		corner_edges(r0 + 12.0, r0 + 12.0, y0, y0 + PLINTH_H)
		c = Vector2.ZERO
		# shaft (its top closed under the crown)
		var prof := cone(y0, r0, y1, r1)
		revolve(cc, heights(y0 + PLINTH_H, yc, 4), prof, PP.STACK_SIDES, curve, true, false)
		# crown band, rim, inner wall, recessed cap
		var rc: float = float(prof.call(yc)[0]) + CROWN_P
		var ri := r1 - 3.0
		revolve(cc, [yc, y1], cone(yc, rc, y1, rc), PP.STACK_SIDES, band, false, false)
		annulus(cc, yc, float(prof.call(yc)[0]) - 0.5, rc, PP.STACK_SIDES, false)
		annulus(cc, y1, ri, rc, PP.STACK_SIDES, true)
		revolve(cc, [y1 - CAP_DROP, y1], cone(y1 - CAP_DROP, ri, y1, ri), PP.STACK_SIDES, Callable(self, "inner_sh"), false, false, true)
		var cap := PackedVector3Array()
		for k in PP.STACK_SIDES:
			cap.append(_rp(cc, TAU * float(k) / float(PP.STACK_SIDES), [y1 - CAP_DROP, ri]))
		b.poly(cap, PP.DEEP, Kit.N_UP)
		lamps = []
	# the duct band across the three stacks, above the boiler house's crown
	var yd := PP.layer_y(4) + 30.0
	var s0: Array = PP.STACKS[0]
	var s2: Array = PP.STACKS[PP.STACKS.size() - 1]
	var a := Vector3(s0[0].x - 20.0, yd, -s0[0].y)
	var e := Vector3(s2[0].x + 20.0, yd, -s2[0].y)
	var mid: Array = PP.STACKS[1]
	var m := Vector3(mid[0].x, yd, -mid[0].y)
	tube([a, m], DUCT_HD, DUCT_HH, Callable(self, "pier_col"))
	tube([m, e], DUCT_HD, DUCT_HH, Callable(self, "pier_col"))


## The amber point on the rim (on its south side): a small hot block, a halo, and a warm falloff
## on the crown band under it.
func _lamps_for(cc: Vector2, r1: float, y1: float) -> void:
	lamps = []
	lamp(Vector3(cc.x, y1 + 3.0, -(cc.y - r1 - CROWN_P + 1.5)), 2.5, 20.0, 1.3, 13.0)
