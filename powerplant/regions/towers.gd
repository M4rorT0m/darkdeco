extends "res://powerplant/kit.gd"
## THE COOLING TOWERS (powerplant/plan.gd TOWERS): three waisted hyperboloid shells of plain
## concrete, two big and one small, the biggest forms of the plant. Each one is a closed solid:
## the smooth outer shell from the ground to the rim (TOWER_SIDES facets, coloured by their true
## normal so the facets do not show), a broad plain band round the top (the one piece of relief,
## at giant scale), the rim, the inner rim wall going down, and a dark recessed cap below the rim
## (no open shell). Nothing else: no ladders, no panel lines, no lights.


const INLET_H := 52.0        ## the dark air inlet round the foot (m tall) ...
const INLET_IN := 12.0       ## ... set this far in under the shell


func inlet_sh(p: Vector3, n: Vector3) -> Color:
	return PP.curve_col(p, n).lerp(PP.DEEP, 0.7)


func build(p_b) -> void:
	begin_pp(p_b, 301)
	for t in PP.TOWERS:
		_tower(t)


func _tower(t: Array) -> void:
	var cc: Vector2 = t[0]
	var r0: float = t[1]
	var rw: float = t[2]
	var y0 := PP.ground_y()
	var y1 := PP.tower_y1(t)
	var yw := lerpf(y0, y1, PP.WAIST_T)
	var cv := (yw - y0) / sqrt(pow(r0 / rw, 2.0) - 1.0)
	var prof := func(y: float) -> Array:
		var u := (y - yw) / cv
		var r := rw * sqrt(1.0 + u * u)
		var dr := rw * u / (cv * sqrt(1.0 + u * u))     # dr / dy
		var nm := Vector2(1.0, -dr).normalized()
		return [r, nm.x, nm.y]
	var rt: float = prof.call(y1)[0]
	var yb := y1 - PP.RIM_BAND
	var curve := Callable(self, "curve_sh")
	# the dark air inlet at the foot: a recessed drum under the shell
	var yi := y0 + INLET_H
	var ri0: float = prof.call(yi)[0] - INLET_IN
	revolve(cc, [y0, yi], cone(y0, ri0, yi, ri0), PP.TOWER_SIDES, Callable(self, "inlet_sh"), false, true)
	# the shell, the inlet .. the foot of the band (its underside an annulus)
	revolve(cc, heights(yi, yb, 14), prof, PP.TOWER_SIDES, curve, false, false)
	annulus(cc, yi, ri0 - 1.0, prof.call(yi)[0], PP.TOWER_SIDES, false)
	# the band: a plain proud ring round the top, its own closed solid
	var rbb: float = prof.call(yb)[0] + PP.RIM_PROUD
	var rbt := rt + PP.RIM_PROUD
	revolve(cc, [yb, y1], cone(yb, rbb, y1, rbt), PP.TOWER_SIDES, Callable(self, "curve_band_sh"), false, false)
	# the band's underside, the rim annulus, the inner wall down to the recessed cap
	var ri := rt - PP.SHELL
	annulus(cc, yb, rbb - PP.RIM_PROUD, rbb, PP.TOWER_SIDES, false)
	annulus(cc, y1, ri, rbt, PP.TOWER_SIDES, true)
	revolve(cc, [y1 - PP.CAP_DROP, y1], cone(y1 - PP.CAP_DROP, ri, y1, ri), PP.TOWER_SIDES, Callable(self, "inner_sh"), false, false, true)
	var cap := PackedVector3Array()
	for k in PP.TOWER_SIDES:
		cap.append(_rp(cc, TAU * float(k) / float(PP.TOWER_SIDES), [y1 - PP.CAP_DROP, ri]))
	b.poly(cap, PP.DEEP, Kit.N_UP)
