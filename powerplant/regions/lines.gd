extends "res://powerplant/kit.gd"
## THE LINES: everything thin that leaves the plant. The conveyor gallery (a steep straight band
## from a head house on the ground in the east up into the turbine hall's east face, on two
## plain legs), the three colossal transmission pylons marching south-east toward the city
## (solid plain deco pylons, no lattice) and the heavy cables (thin dark sagging bands) from the
## turbine hall's terminal block to the first pylon and from pylon to pylon.

const SHAFT_U0 := 46.0       ## pylon shaft half size at the foot: across the line (u) ...
const SHAFT_V0 := 32.0       ## ... and along it (v)
const SHAFT_U1 := 15.0       ## at the top
const SHAFT_V1 := 11.0
## The arms: [drop below the pylon top, half span (u), half height, half depth (v)].
const ARMS := [[54.0, 124.0, 14.0, 10.0], [164.0, 96.0, 12.0, 9.0]]
const DROP := 26.0           ## the insulator drop below an arm tip (cable attach point)
const TIP_IN := 9.0         ## the attach point this far in from an arm's tip
const CABLE_HW := 1.6        ## cable half thickness
const SAG := 0.075           ## cable sag as a share of the span
const CABLE_SEGS := 12
const GAL_HW := 13.0         ## gallery half width (across) and half height
const GAL_HH := 15.0

var _anchor_x := [770.0, 810.0, 850.0, 885.0]   ## the hall terminal's cable points (x) ...
const TERM_D := -110.0                           ## ... on the turbine hall's south face


func build(p_b) -> void:
	begin_pp(p_b, 701)
	_gallery()
	var pts: Array = []          # per pylon: its 4 attach points
	for i in PP.PYLONS.size():
		pts.append(_pylon(i))
	var term := _terminal()
	var spans: Array = [[term, pts[0]]]
	for i in pts.size() - 1:
		spans.append([pts[i], pts[i + 1]])
	var csh := {"all": PP.CABLE}
	for sp in spans:
		for k in 4:
			_cable(sp[0][k], sp[1][k], csh)


## The pylon line's frame at pylon i: [origin (x, d), u (across the line), v (along it)].
func _frame(i: int) -> Array:
	var p: Vector2 = PP.PYLONS[i]
	var a: Vector2 = PP.PYLONS[maxi(i - 1, 0)] if i > 0 else Vector2(PP.TURBINE[1], PP.TURBINE[2])
	var q: Vector2 = PP.PYLONS[mini(i + 1, PP.PYLONS.size() - 1)] if i < PP.PYLONS.size() - 1 else p + (p - a)
	var v := (q - a).normalized()
	var u := Vector2(v.y, -v.x)
	return [p, u, v]


static func _rect(u: Vector2, v: Vector2, hu: float, hv: float) -> Array:
	return [-u * hu - v * hv, u * hu - v * hv, u * hu + v * hv, -u * hu + v * hv]


## One pylon; returns its 4 cable points (upper arm -u, +u, lower arm -u, +u), world. A solid
## deco pylon: a plinth, a battered shaft in two stages (a setback between), two heavy arms with
## dropped ends (the "insulators", plain blocks), a small finial on top for the lamp.
func _pylon(i: int) -> Array:
	var f := _frame(i)
	var u: Vector2 = f[1]
	var v: Vector2 = f[2]
	c = f[0]
	var y0 := PP.ground_y()
	var y1 := PP.pylon_y1()
	var ym := lerpf(y0, y1, 0.56)
	var pier := Callable(self, "pier_col")
	var wall := Callable(self, "wall_col")
	lamps = []
	_pylon_lamp(f[0], y1 + 26.0)
	c = f[0]
	prism(_rect(u, v, SHAFT_U0 + 22.0, SHAFT_V0 + 16.0), y0, y0 + 40.0, wall)
	taper(_rect(u, v, SHAFT_U0, SHAFT_V0), _rect(u, v, SHAFT_U0 * 0.66, SHAFT_V0 * 0.66), y0 + 40.0, ym, pier, true, false)
	taper(_rect(u, v, SHAFT_U0 * 0.56, SHAFT_V0 * 0.56), _rect(u, v, SHAFT_U1, SHAFT_V1), ym, y1, pier, true, false)
	prism(_rect(u, v, SHAFT_U1 * 0.6, SHAFT_V1 * 0.6), y1, y1 + 26.0, pier)
	var out: Array = []
	for arm in ARMS:
		var ya: float = y1 - float(arm[0])
		var hu: float = arm[1]
		var hh: float = arm[2]
		var hv: float = arm[3]
		prism(_rect(u, v, hu, hv), ya - hh, ya + hh, pier)
		for s in [-1.0, 1.0]:
			# the dropped end: a plain block hanging under the arm's tip
			var tip: Vector2 = c + u * s * (hu - TIP_IN)
			var cs := c
			c = tip
			prism(_rect(u, v, TIP_IN, hv * 0.8), ya - hh - DROP, ya - hh + 1.0, pier)
			c = cs
			out.append(Vector3(tip.x, ya - hh - DROP, -tip.y))
	c = Vector2.ZERO
	lamps = []
	return out


## The amber point on top of a pylon: a small hot block on the finial, a halo, and a little
## warm light on the finial and the top of the shaft.
func _pylon_lamp(p: Vector2, y: float) -> void:
	c = Vector2.ZERO
	lamp(Vector3(p.x, y + 3.5, -p.y), 3.0, 22.0, 1.3, 15.0)

## The terminal block on the turbine hall's south face where the cables leave; returns the four
## cable points (in the same order as a pylon's).
func _terminal() -> Array:
	var ya: float = PP.pylon_y1() - float(ARMS[0][0])
	var yb: float = PP.pylon_y1() - float(ARMS[1][0])
	var pier := Callable(self, "pier_col")
	var x0: float = _anchor_x[0] - 30.0
	var x1: float = PP.TURBINE[1] + 6.0
	box(x0, x1, yb - 40.0, ya + 24.0, TERM_D - 26.0, TERM_D + 4.0, pier)
	var dp := TERM_D - 26.0
	return [Vector3(_anchor_x[0], ya, -dp), Vector3(_anchor_x[1], ya, -dp),
		Vector3(_anchor_x[2], yb, -dp), Vector3(_anchor_x[3], yb, -dp)]


func _cable(a: Vector3, bq: Vector3, sh) -> void:
	var span := Vector2(bq.x - a.x, bq.z - a.z).length()
	var nodes: Array = []
	for k in CABLE_SEGS + 1:
		var t := float(k) / float(CABLE_SEGS)
		var p := a.lerp(bq, t)
		p.y -= SAG * span * 4.0 * t * (1.0 - t)
		nodes.append(p)
	tube(nodes, CABLE_HW, CABLE_HW, sh)


## The conveyor gallery: a head house on the ground, a straight steep band up into the turbine
## hall's east face, two plain legs under it.
func _gallery() -> void:
	var y0 := PP.ground_y()
	var gf: Vector2 = PP.GALLERY_FOOT
	var wall := Callable(self, "wall_col")
	var pier := Callable(self, "pier_col")
	c = gf
	block(46.0, 40.0, y0, y0 + 110.0, wall)
	c = Vector2.ZERO
	var a := Vector3(gf.x - 30.0, y0 + 80.0, -PP.GALLERY_D)
	var e := Vector3(PP.TURBINE[1] - 12.0, PP.layer_y(0) - 40.0, -PP.GALLERY_D)
	tube([a, e], GAL_HW, GAL_HH, pier)
	for t in [0.36, 0.68]:
		var p := a.lerp(e, t)
		box(p.x - 9.0, p.x + 9.0, y0, p.y - GAL_HH + 2.0, -p.z - 11.0, -p.z + 11.0, pier)
