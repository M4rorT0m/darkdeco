extends "res://mailyard/kit.gd"
## TERRITORY sheds: the six sheds S1..S6 with their roof strips, the conveyor spine with its legs and
## branches (to the sheds, and to the hall's north face, ending at that wall plane), the two sorting
## towers with their galleries and the link to the hall, the drone roost, the substation.
## Numbers: mailyard/plan.gd. Helpers: mailyard/kit.gd.
##
## Detail pass 1 (the working buildings: plainer than the hall and the HQ, each one recognisable):
##   sheds      one shared design (_shed): buttress piers on the long sides, corner blocks, a raised
##              monitor strip, a 30 x 30 m door in a stepped reveal in the SOUTH end with a big
##              numeral above it; varied by content: S3 dark slits (one lit), S4 battered base and
##              heavy piers with no openings, S5 cooling fins on the roof, S6 door open (lit slot).
##   spine      paired legs under a cross-head, dark slit groups, one lit group (south face, between
##              the tower galleries); inclined branches into the sheds, level ones into the hall.
##   towers     corner piers, two flutes a face, two telescoping flat tiers, one tall lit slot each.
##   roost      a honeycomb of deep cells on the south face (three glow dimly), plain piered faces,
##              a flat roof with a painted pad ring and a low parapet.
##   substation a plain block with transformer fins on its east and west faces and three stepped
##              eight-sided insulator stacks on the roof. Nothing lit.
## Light (painted only): 2 numerals, 1 slit, 1 slot, 1 spine group, 2 tower slots, 3 roost cells.

const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")

const LAMP := Color("#f2a04e")         ## the painted light's colour (tower/light.gd WARM)
const NUM_STONE := Color("#566b73")    ## unlit numerals: a light stone
const PAD_MARK := Color("#3a4d55")     ## the roost's painted pad ring (light stone, muted on the DEEP roof)
const CELL_GLOW := Color("#c58557")    ## the dim warm glow deep in three roost cells

# sheds
const SHED_IN := 4.0                   ## body inset from the long sides and the north end (piers stand in it)
const FRONT_T := 8.0                   ## the south frame: outer step 4 m, inner step 4 m, then the door
const DOOR_W := 30.0
const DOOR_H := 30.0
const REVEAL := 6.0                    ## the outer reveal: the door + REVEAL each side and above
const CORNER := 10.0                   ## corner blocks (square)
const CORNER_UP := 4.0                 ## corner blocks stand this far above the eave
const MON_W := 40.0                    ## the raised monitor strip (width) ...
const MON_H := 10.0                    ## ... and its height above the eave
const NUM_H := 17.0                    ## the shed numerals (read from 600 m)
const BUTT_N := 7                      ## intermediate buttresses per long side
const RECESS := 28.0                   ## S6: depth of the open door bay behind the door plane


func build(p_b) -> void:
	begin_my(p_b, 14)
	for i in P.SHED_X0S.size():
		_shed(i)
	_spine()
	_towers()
	_roost()
	_substation()
	c = Vector2.ZERO


# ===========================================================================================
# helpers: faces, ramps, light

## A flat quad on the plane x = xp, facing nx (+1 east, -1 west), d0..d1, y0..y1.
func _qx(xp: float, nx: float, d0: float, d1: float, y0: float, y1: float, sh) -> void:
	b.quad(Vector3(xp, y0, -d0), Vector3(xp, y0, -d1), Vector3(xp, y1, -d1), Vector3(xp, y1, -d0), sh, Vector3(nx, 0, 0))


## A flat quad on the plane d = dp, facing nd (+1 north, -1 south), x0..x1, y0..y1.
func _qd(dp: float, nd: float, x0: float, x1: float, y0: float, y1: float, sh) -> void:
	b.quad(Vector3(x0, y0, -dp), Vector3(x1, y0, -dp), Vector3(x1, y1, -dp), Vector3(x0, y1, -dp), sh, Vector3(0, 0, -nd))


## A closed six-faced solid from a bottom ring and a top ring of 4 world points (same order).
func _hexa(bot: Array, top: Array, sh) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in bot + top:
		mid += p
	mid /= 8.0
	for i in 4:
		var j := (i + 1) % 4
		_oquad(bot[i], bot[j], top[j], top[i], sh, mid)
	_oquad(top[0], top[1], top[2], top[3], sh, mid)
	_oquad(bot[0], bot[1], bot[2], bot[3], sh, mid)


func _oquad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, sh, mid: Vector3) -> void:
	var n: Vector3 = Builder.newell(PackedVector3Array([p0, p1, p2, p3])).normalized()
	if n.dot((p0 + p1 + p2 + p3) * 0.25 - mid) < 0.0:
		n = -n
	b.quad(p0, p1, p2, p3, sh, n)


## An inclined closed box running along d: x0..x1; at d0 from ya0 to ya1, at d1 from yb0 to yb1.
func _ramp_d(x0: float, x1: float, d0: float, d1: float, ya0: float, ya1: float, yb0: float, yb1: float) -> void:
	_hexa([Vector3(x0, ya0, -d0), Vector3(x1, ya0, -d0), Vector3(x1, yb0, -d1), Vector3(x0, yb0, -d1)],
		[Vector3(x0, ya1, -d0), Vector3(x1, ya1, -d0), Vector3(x1, yb1, -d1), Vector3(x0, yb1, -d1)], wall)


## An inclined closed box running along x: d0..d1; at x0 from ya0 to ya1, at x1 from yb0 to yb1.
func _ramp_x(x0: float, x1: float, d0: float, d1: float, ya0: float, ya1: float, yb0: float, yb1: float) -> void:
	_hexa([Vector3(x0, ya0, -d0), Vector3(x0, ya0, -d1), Vector3(x1, yb0, -d1), Vector3(x1, yb0, -d0)],
		[Vector3(x0, ya1, -d0), Vector3(x0, ya1, -d1), Vector3(x1, yb1, -d1), Vector3(x1, yb1, -d0)], wall)


## Lit glass between the bottom corners p0, p1 (their y is ignored), y0..y1, facing n: a glow,
## brighter at the bottom, a few thin transoms.
func _glass(p0: Vector3, p1: Vector3, y0: float, y1: float, n: Vector3, col: Color, inten := 0.95, rows := 3) -> void:
	var a := Vector3(p0.x, y0, p0.z) + n * 0.06
	var e := Vector3(p1.x, y0, p1.z) + n * 0.06
	var up := Vector3(0, y1 - y0, 0)
	b.view_origin = (a + e) * 0.5 + up * 0.5 + n * 1000.0
	b.window(a, e, e + up, a + up, {
		"color": col, "cols": 1, "rows": rows, "bar": 0.12 / maxf(y1 - y0, 1.0),
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})


## An additive spill grid (tower/paint.gd) over the rectangle origin + u + v laid in front of a
## face with normal n: the painted warm falloff of srcs on that surface.
func _spill(origin: Vector3, u: Vector3, v: Vector3, n: Vector3, srcs: Array, gain := 1.0) -> void:
	var nu := clampi(int(u.length() / 1.2), 2, 48)
	var nv := clampi(int(v.length() / 1.2), 2, 48)
	Paint.spill(b, origin, u, v, nu, nv, n, srcs, 0.07, 1.0, gain)


## A vertical segment source (a lit slot) from a to e.
func _seg(a: Vector3, e: Vector3, r: float, s: float):
	return Paint.segment(a, e, r, s, LAMP)


# ===========================================================================================
# colours (unlit stone; faces looking up or down stay DEEP through wall_col / pier_col)

## The front frame's outer step: the front face is plain wall, the reveal sides a step darker.
func _frame_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.x) > 0.5:
		return wall_col(p, n).lerp(Plan.DEEP, 0.4)
	return wall_col(p, n)


## The inner step of a reveal: darker again, its sides darkest.
func _reveal_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if absf(n.x) > 0.5:
		return wall_col(p, n).lerp(Plan.DEEP, 0.6)
	return wall_col(p, n).lerp(Plan.DEEP, 0.3)


func _door_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.DEEP.lerp(wall_col(p, n), 0.35)


## A solid with one face turned into a dark recess (the face whose normal is `dark`).
func _split_col(p: Vector3, n: Vector3, dark: Vector3) -> Color:
	if n.dot(dark) > 0.5:
		return wall_col(p, n).lerp(Plan.DEEP, 0.65)
	return wall_col(p, n)


func _num_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(NUM_STONE, p, n, _lift)


## The roost's cell webs: the front is wall, every face inside a cell is deep.
func _web_col(p: Vector3, n: Vector3) -> Color:
	if n.z > 0.5:
		return wall_col(p, n)
	return wall_col(p, n).lerp(Plan.DEEP, 0.75)


func _mark_col(_p: Vector3, _n: Vector3) -> Color:
	return PAD_MARK


# ===========================================================================================
# the six sheds: one design (south door in a stepped reveal, numeral, buttresses, monitor),
# varied by content

func _shed(i: int) -> void:
	var kind: String = ["plain", "plain", "dead", "bonded", "cold", "repair"][i]
	var x0: float = P.SHED_X0S[i]
	var x1: float = x0 + P.SHED_W
	var xc := (x0 + x1) * 0.5
	var d0: float = P.SHED_D[0]
	var d1: float = P.SHED_D[1]
	var y := P.deck_y()
	var y3 := P.layer_y(P.L3)
	var s := P.SINK
	var bx0 := x0 + SHED_IN
	var bx1 := x1 - SHED_IN
	var df := d0 + FRONT_T                # the door plane (the body's front)
	var dm := d0 + FRONT_T * 0.5          # the step between the outer and the inner reveal
	var dw := d0 + 0.5                    # the front wall's face (the corner blocks stand 0.5 proud)
	var dn := d1 - SHED_IN                # the body's north face
	var hw := DOOR_W * 0.5
	var ow := hw + REVEAL
	var yd := y + DOOR_H
	var yo := yd + REVEAL
	var frame := Callable(self, "_frame_col")
	var reveal := Callable(self, "_reveal_col")

	# --- the body (S6: open in front, a bay RECESS deep behind the door)
	if kind == "repair":
		var dr := df + RECESS
		var bw := hw + 0.3                 # the bay a step wider than the door
		box(bx0, xc - bw, y - s, y3, df - s, dr + s, Callable(self, "_split_col").bind(Kit.N_EAST))
		box(xc + bw, bx1, y - s, y3, df - s, dr + s, Callable(self, "_split_col").bind(Kit.N_WEST))
		box(xc - bw - s, xc + bw + s, yd + 0.3, y3, df - s, dr + s, wall)
		box(bx0, bx1, y - s, y3, dr, dn, Callable(self, "_split_col").bind(Kit.N_SOUTH))
	else:
		box(bx0, bx1, y - s, y3, df - 0.5, dn, wall)
		# the closed door slab, set back behind the two steps, two dark joints
		box(xc - hw - s, xc + hw + s, y - s, yd + s, df - 1.0, df + s, Callable(self, "_door_col"))
		for t in [-hw / 3.0, hw / 3.0]:
			_qd(df - 1.04, -1.0, xc + t - 0.3, xc + t + 0.3, y, yd, Plan.DEEP)

	# --- the south frame: outer step (with the door opening + reveal) and the inner step
	box(bx0 + CORNER - SHED_IN - s, xc - ow, y - s, y3, dw, dm + s, frame)
	box(xc + ow, bx1 - CORNER + SHED_IN + s, y - s, y3, dw, dm + s, frame)
	box(xc - ow - s, xc + ow + s, yo, y3, dw, dm + s, frame)
	box(xc - ow, xc - hw, y - s, yd + s, dm, df + s, reveal)
	box(xc + hw, xc + ow, y - s, yd + s, dm, df + s, reveal)
	box(xc - ow, xc + ow, yd, yo + s, dm, df + s, reveal)

	# --- corner blocks (above the eave a little), with the lighter edge strips
	var yc := y3 + CORNER_UP
	for cx in [[x0, x0 + CORNER], [x1 - CORNER, x1]]:
		box(cx[0], cx[1], y - s, yc, d0, d0 + CORNER, pier_sh)
		box(cx[0], cx[1], y - s, yc, d1 - CORNER, d1, pier_sh)
	c = Vector2(xc, (d0 + d1) * 0.5)
	corner_edges(P.SHED_W * 0.5, (d1 - d0) * 0.5, y, yc)

	# --- buttresses along the long sides (S4: wider, no setback), edge strips on their fronts
	var heavy := kind == "bonded"
	var pw := 10.0 if heavy else 6.0
	var y_step := y + 40.0
	var y_pt := y3 - 6.0
	var step := (d1 - d0 - 8.0) / float(BUTT_N + 1)
	var bdc: Array = []
	for k in range(1, BUTT_N + 1):
		var dk := d0 + 4.0 + step * float(k)
		bdc.append(dk)
		for side: float in [-1.0, 1.0]:
			var xo: float = x0 if side < 0.0 else x1          # the pier front
			var xi: float = bx0 if side < 0.0 else bx1        # the wall
			var xa := minf(xo, xi - side * s)
			var xb := maxf(xo, xi - side * s)
			if heavy:
				box(xa, xb, y - s, y_pt, dk - pw * 0.5, dk + pw * 0.5, pier_sh)
				_strips_x(xo, side, dk - pw * 0.5, dk + pw * 0.5, y, y_pt)
			else:
				box(xa, xb, y - s, y_step, dk - pw * 0.5, dk + pw * 0.5, pier_sh)
				var xo2 := xo - side * 1.5
				box(minf(xo2, xi - side * s), maxf(xo2, xi - side * s), y_step - s, y_pt, dk - pw * 0.5, dk + pw * 0.5, pier_sh)
				_strips_x(xo, side, dk - pw * 0.5, dk + pw * 0.5, y, y_step)
				_strips_x(xo2, side, dk - pw * 0.5, dk + pw * 0.5, y_step, y_pt)
	# the north end: one pier on the axis
	box(xc - 4.0, xc + 4.0, y - s, y_pt, dn - s, d1, pier_sh)
	_strips_d(d1, 1.0, xc - 4.0, xc + 4.0, y, y_pt)

	# --- the raised monitor strip along the roof (flush with the front wall)
	box(xc - MON_W * 0.5, xc + MON_W * 0.5, y3 - s, y3 + MON_H, dw, dn - 6.0, wall)

	# --- the numeral above the door (lit on S3 and S6 only)
	_numeral(str(i + 1), xc, yo + 2.0, dw, kind == "dead" or kind == "repair")

	# --- content
	match kind:
		"dead":
			_dead_letter_slits(bx0, bx1, x1, d0, bdc, step, y, y3)
		"bonded":
			# a heavier battered base along the long sides and the north end (the door stays clear)
			var yb := y + 24.0
			frustum2([x0, x0 + SHED_IN + 2.0, d0 + CORNER - s, d1 - CORNER + s],
				[bx0 - 0.01, x0 + SHED_IN + 2.0, d0 + CORNER - s, d1 - CORNER + s], y - s, yb)
			frustum2([x1 - SHED_IN - 2.0, x1, d0 + CORNER - s, d1 - CORNER + s],
				[x1 - SHED_IN - 2.0, bx1 + 0.01, d0 + CORNER - s, d1 - CORNER + s], y - s, yb)
			frustum2([x0 + CORNER - s, x1 - CORNER + s, dn - 2.0, d1],
				[x0 + CORNER - s, x1 - CORNER + s, dn - 2.0, dn + 0.01], y - s, yb)
		"cold":
			# a row of large plain cooling fins standing across the roof, well apart
			for k in 5:
				var dk := d0 + 32.0 + 39.0 * float(k)
				box(x0 + 8.0, x1 - 8.0, y3 - s, y3 + 26.0, dk - 1.5, dk + 1.5, pier_sh)
		"repair":
			_repair_bay(xc, hw, ow, d0, dw, dm, df, df + RECESS, y, yd)
	c = Vector2.ZERO


## Lighter edge strips on a pier front on the plane x = xf (facing side), d0..d1: thin closed
## boxes standing EDGE_O proud, 2 cm in from the pier's edges (so no face shares a plane and
## no back face peeks out at the corner).
func _strips_x(xf: float, side: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "edge_col")
	var xa := minf(xf - side * 0.1, xf + side * EDGE_O)
	var xb := maxf(xf - side * 0.1, xf + side * EDGE_O)
	box(xa, xb, y0, y1, d0 + 0.02, d0 + EDGE_W, sh)
	box(xa, xb, y0, y1, d1 - EDGE_W, d1 - 0.02, sh)


func _strips_d(df: float, side: float, x0: float, x1: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "edge_col")
	var da := minf(df - side * 0.1, df + side * EDGE_O)
	var db := maxf(df - side * 0.1, df + side * EDGE_O)
	box(x0 + 0.02, x0 + EDGE_W, y0, y1, da, db, sh)
	box(x1 - EDGE_W, x1 - 0.02, y0, y1, da, db, sh)


## A shed numeral standing on the front wall (plane d = dw, facing south), baseline y0.
func _numeral(ch: String, xc: float, y0: float, dw: float, lit: bool) -> void:
	var z := -(dw - 0.02)
	var anchor := Vector3(xc, y0, z)
	if not lit:
		Letters.emit(b, ch, anchor, Kit.N_SOUTH, NUM_H, Callable(self, "_num_col"), {"depth": 0.6, "side": pier_sh})
		return
	var hot := {"all": Plan.LIT_HOT, "light": 0.0, "fog": 0.3}
	var side := {"all": Plan.LIT, "light": 0.0, "fog": 0.3}
	Letters.emit(b, ch, anchor, Kit.N_SOUTH, NUM_H, hot, {"depth": 0.5, "side": side})
	var srcs := [_seg(Vector3(xc, y0 + 2.0, z + 1.2), Vector3(xc, y0 + NUM_H - 2.0, z + 1.2), 12.0, 0.7)]
	_spill(Vector3(xc - 16.0, y0 - 7.0, -dw), Vector3(32.0, 0, 0), Vector3(0, NUM_H + 13.0, 0), Kit.N_SOUTH, srcs)


## S3, the dead-letter office: a tall narrow dark slit in every bay of both long sides; one lit
## (east side, second bay from the door), with its warm falloff on the wall, the flanking
## buttresses and the alley floor.
func _dead_letter_slits(bx0: float, bx1: float, x1: float, d0: float, bdc: Array, step: float, y: float, y3: float) -> void:
	var glass := Callable(self, "glass_col")
	var ya := y + 10.0
	var yb := y3 - 10.0
	var w := 2.4
	var centres: Array = []
	var first := d0 + CORNER + (float(bdc[0]) - 3.0 - d0 - CORNER) * 0.5
	centres.append(first)
	for k in bdc.size():
		centres.append(float(bdc[k]) + step * 0.5)
	centres[centres.size() - 1] = float(bdc[bdc.size() - 1]) + 3.0 + (P.SHED_D[1] - CORNER - float(bdc[bdc.size() - 1]) - 3.0) * 0.5
	for k in centres.size():
		var dc: float = centres[k]
		_qx(bx0 - 0.05, -1.0, dc - w * 0.5, dc + w * 0.5, ya, yb, glass)
		if k == 1:
			continue
		_qx(bx1 + 0.05, 1.0, dc - w * 0.5, dc + w * 0.5, ya, yb, glass)
	# the lit one
	var dl: float = centres[1]
	var p0 := Vector3(bx1, 0, -(dl + w * 0.5))
	var p1 := Vector3(bx1, 0, -(dl - w * 0.5))
	_glass(p0, p1, ya, yb, Kit.N_EAST, Plan.LIT, 0.95, 6)
	var srcs := [_seg(Vector3(bx1 + 0.6, ya + 1.0, -dl), Vector3(bx1 + 0.6, yb - 1.0, -dl), 13.0, 1.0)]
	var d_lo: float = float(bdc[0]) + 3.0
	var d_hi: float = float(bdc[1]) - 3.0
	# the wall between the two buttresses
	_spill(Vector3(bx1, ya - 6.0, -d_lo), Vector3(0, 0, -(d_hi - d_lo)), Vector3(0, yb - ya + 9.0, 0), Kit.N_EAST, srcs)
	# the buttress sides facing the slit (lower part full depth, upper part behind the setback)
	_spill(Vector3(bx1, y, -d_lo), Vector3(x1 - bx1, 0, 0), Vector3(0, 40.0, 0), Kit.N_NORTH, srcs)
	_spill(Vector3(bx1, y + 40.0, -d_lo), Vector3(x1 - 1.5 - bx1, 0, 0), Vector3(0, y3 - 46.0 - y, 0), Kit.N_NORTH, srcs)
	_spill(Vector3(bx1, y, -d_hi), Vector3(x1 - bx1, 0, 0), Vector3(0, 40.0, 0), Kit.N_SOUTH, srcs)
	_spill(Vector3(bx1, y + 40.0, -d_hi), Vector3(x1 - 1.5 - bx1, 0, 0), Vector3(0, y3 - 46.0 - y, 0), Kit.N_SOUTH, srcs)
	# the alley floor in front
	_spill(Vector3(bx1, y, -(dl - 16.0)), Vector3(18.0, 0, 0), Vector3(0, 0, -32.0), Kit.N_UP, srcs, 0.8)


## S6, the repair shop: its door stands open, a deep dark bay with one lit slot at the back; warm
## spill on the bay floor (out onto the apron), the bay walls, the reveals and the soffit.
func _repair_bay(xc: float, hw: float, ow: float, d0: float, dw: float, dm: float, df: float, dr: float, y: float, yd: float) -> void:
	var zr := -dr
	_glass(Vector3(xc - 2.0, 0, zr), Vector3(xc + 2.0, 0, zr), y + 0.5, y + 24.0, Kit.N_SOUTH, Plan.LIT_HOT, 1.0, 4)
	var srcs := [
		_seg(Vector3(xc, y + 1.0, zr + 0.6), Vector3(xc, y + 23.0, zr + 0.6), 24.0, 1.4),
		_seg(Vector3(xc - 10.0, y + 2.0, zr + 1.0), Vector3(xc + 10.0, y + 2.0, zr + 1.0), 48.0, 0.3),
	]
	# the bay floor, out past the front onto the apron under the spine
	_spill(Vector3(xc - ow, y, zr), Vector3(2.0 * ow, 0, 0), Vector3(0, 0, dr - (d0 - 14.0)), Kit.N_UP, srcs)
	# the back wall round the slot
	_spill(Vector3(xc - hw, y, zr), Vector3(2.0 * hw, 0, 0), Vector3(0, DOOR_H, 0), Kit.N_SOUTH, srcs, 0.8)
	# the bay walls, the inner reveal, the outer reveal (each side)
	for side: float in [-1.0, 1.0]:
		var nx := Vector3(-side, 0, 0)
		_spill(Vector3(xc + side * (hw + 0.3), y, zr), Vector3(0, 0, dr - df), Vector3(0, DOOR_H + 0.3, 0), nx, srcs)
		_spill(Vector3(xc + side * hw, y, -df), Vector3(0, 0, df - dm), Vector3(0, DOOR_H, 0), nx, srcs)
		_spill(Vector3(xc + side * ow, y, -dm), Vector3(0, 0, dm - dw), Vector3(0, DOOR_H + REVEAL, 0), nx, srcs, 0.8)
	# the soffit over the bay
	_spill(Vector3(xc - hw, yd, zr), Vector3(2.0 * hw, 0, 0), Vector3(0, 0, dr - dm), Kit.N_DOWN, srcs, 0.5)
	# the inner step's lintel front and the outer front round the opening, faintly
	_spill(Vector3(xc - ow, yd, -dm), Vector3(2.0 * ow, 0, 0), Vector3(0, REVEAL, 0), Kit.N_SOUTH, srcs, 0.7)
	_spill(Vector3(xc - ow - 8.0, y, -dw), Vector3(8.0, 0, 0), Vector3(0, DOOR_H + REVEAL, 0), Kit.N_SOUTH, srcs, 0.7)
	_spill(Vector3(xc + ow, y, -dw), Vector3(8.0, 0, 0), Vector3(0, DOOR_H + REVEAL, 0), Kit.N_SOUTH, srcs, 0.7)


# ===========================================================================================
# the conveyor spine: paired legs, slit groups (one lit), branches to the sheds and the hall

const SPINE_SLITS_N := [-470.0, -262.0, -52.0, 92.0]   ## group centres on the north face (dark)
const SPINE_SLITS_S := [-385.0, -110.0, 195.0]         ## on the south face; the last one lit
const SLIT_W := 1.6
const SLIT_PITCH := 4.0

func _spine() -> void:
	var sp: Array = P.SPINE
	var y := P.deck_y()
	var y3 := P.layer_y(P.L3)
	var yt := y3 + P.SPINE_H
	var s := P.SINK
	var sd0: float = sp[2]
	var sd1: float = sp[3]
	rbox(sp, y3, yt)
	box(float(sp[0]) + 6.0, float(sp[1]) - 6.0, yt - s, yt + 3.0, sd0 + 5.0, sd1 - 5.0, wall)   # a flat roof strip
	c = Vector2((float(sp[0]) + float(sp[1])) * 0.5, (sd0 + sd1) * 0.5)
	corner_edges((float(sp[1]) - float(sp[0])) * 0.5, (sd1 - sd0) * 0.5, y3, yt)
	# paired legs under a cross-head
	var lw := P.SPINE_LEG_W * 0.5
	for x: float in P.SPINE_LEG_XS:
		box(x - 3.0, x + 3.0, y - s, y3 - 7.0, sd0 + 1.0, sd0 + 7.0, pier_sh)
		box(x - 3.0, x + 3.0, y - s, y3 - 7.0, sd1 - 7.0, sd1 - 1.0, pier_sh)
		box(x - lw, x + lw, y3 - 8.0, y3 + s, sd0 - 1.0, sd1 + 1.0, pier_sh)
		_strips_d(sd0 + 1.0, -1.0, x - 3.0, x + 3.0, y, y3 - 8.0)
		_strips_d(sd1 - 1.0, 1.0, x - 3.0, x + 3.0, y, y3 - 8.0)
	# slit groups: four tall narrow slits each
	var glass := Callable(self, "glass_col")
	var ya := y3 + 3.0
	var yb := yt - 4.0
	for xg: float in SPINE_SLITS_N:
		for k in 4:
			var xs := xg + (float(k) - 1.5) * SLIT_PITCH
			_qd(sd1 + 0.05, 1.0, xs - SLIT_W * 0.5, xs + SLIT_W * 0.5, ya, yb, glass)
	for gi in SPINE_SLITS_S.size():
		var xg: float = SPINE_SLITS_S[gi]
		var lit := gi == SPINE_SLITS_S.size() - 1
		for k in 4:
			var xs := xg + (float(k) - 1.5) * SLIT_PITCH
			if lit:
				_glass(Vector3(xs - SLIT_W * 0.5, 0, -sd0), Vector3(xs + SLIT_W * 0.5, 0, -sd0), ya, yb, Kit.N_SOUTH, Plan.LIT, 0.9, 2)
			else:
				_qd(sd0 - 0.05, -1.0, xs - SLIT_W * 0.5, xs + SLIT_W * 0.5, ya, yb, glass)
		if lit:
			var srcs: Array = []
			for k in 4:
				var xs := xg + (float(k) - 1.5) * SLIT_PITCH
				srcs.append(_seg(Vector3(xs, ya + 1.0, -sd0 + 0.6), Vector3(xs, yb - 1.0, -sd0 + 0.6), 6.0, 0.8))
			_spill(Vector3(xg - 16.0, y3, -sd0), Vector3(32.0, 0, 0), Vector3(0, P.SPINE_H, 0), Kit.N_SOUTH, srcs)
	# branches to the sheds: inclined closed boxes from the spine down into each shed's front wall
	var dw: float = float(P.SHED_D[0]) + 0.5
	for x0: float in P.SHED_X0S:
		_ramp_d(x0 + 25.0, x0 + 45.0, sd1 - s, dw + 1.5, y3 + 3.0, y3 + 17.0, y3 - 6.0, y3 + 8.0)
	# branches to the hall's north face (they end at its wall plane, HALL[3])
	for xb: float in P.SPINE_HALL_BRANCH_XS:
		box(xb - 10.0, xb + 10.0, y3 + 2.0, yt - 2.0, float(P.HALL[3]) - s, sd0 + s, wall)


# ===========================================================================================
# the sorting towers: corner piers, flutes, two telescoping tiers, one lit slot each;
# inclined galleries to the spine (one leg each) and the link to the hall's east end

const TIER_Y := 40.0                   ## the shaft stops this far below L5; two tiers above it

func _towers() -> void:
	var y := P.deck_y()
	var y3 := P.layer_y(P.L3)
	var yt := P.layer_y(P.L5)
	var s := P.SINK
	for r: Array in P.SORT_TOWERS:
		_tower(r, y, yt)
	# galleries to the spine: inclined, one plain leg each
	var sd0: float = P.SPINE[2]
	for g: Array in P.TOWER_GALLERIES:
		var gx0: float = g[0]
		var gx1: float = g[1]
		var ga: float = float(g[2]) - 3.0     # into the tower's core
		var gb: float = sd0 + s
		var ya0 := y3 + 28.0
		var yb0 := y3 + 2.0
		_ramp_d(gx0, gx1, ga, gb, ya0, ya0 + P.GALLERY_H, yb0, yb0 + P.GALLERY_H)
		var dl := (ga + gb) * 0.5
		var xl := (gx0 + gx1) * 0.5
		var y_under := lerpf(ya0, yb0, (dl + 4.0 - ga) / (gb - ga))   # the lowest underside over the leg
		box(xl - 4.0, xl + 4.0, y - s, y_under + 4.0, dl - 4.0, dl + 4.0, pier_sh)
		_strips_d(dl - 4.0, -1.0, xl - 4.0, xl + 4.0, y, y_under - 1.0)
	# the hall link: from the hall's east end up to T1, above the east door (door top L2 + 90)
	var hl: Array = P.HALL_LINK
	var yl := y + P.HALL_LINK_Y
	_ramp_x(float(hl[0]) - s, float(hl[1]) + 3.0, hl[2], hl[3], yl, yl + P.GALLERY_H, yl + 6.0, yl + 6.0 + P.GALLERY_H)


func _tower(r: Array, y: float, yt: float) -> void:
	var s := P.SINK
	var x0: float = r[0]
	var x1: float = r[1]
	var d0: float = r[2]
	var d1: float = r[3]
	var xc := (x0 + x1) * 0.5
	var h := (x1 - x0) * 0.5
	var ysh := yt - TIER_Y
	var cp := 10.0
	c = Vector2(xc, (d0 + d1) * 0.5)
	# core, corner piers, the lighter corner strips
	box(x0 + 2.0, x1 - 2.0, y - s, ysh, d0 + 2.0, d1 - 2.0, wall)
	for cx in [[x0, x0 + cp], [x1 - cp, x1]]:
		for cd in [[d0, d0 + cp], [d1 - cp, d1]]:
			box(cx[0], cx[1], y - s, ysh + 6.0, cd[0], cd[1], pier_sh)
	corner_edges(h, h, y, ysh + 6.0)
	# two broad flutes a face, a channel between them on the axis
	var fsh := Callable(self, "flute_col")
	for face in 4:
		for t in [[-11.0, -5.0], [5.0, 11.0]]:
			face_box(face, t[0], t[1], h - 2.0 - 0.2, h - 0.3, y + 8.0, ysh - 8.0, fsh)
	# two telescoping flat tiers
	box(x0 + 8.0, x1 - 8.0, ysh - s, ysh + 22.0, d0 + 8.0, d1 - 8.0, wall)
	box(x0 + 15.0, x1 - 15.0, ysh + 22.0 - s, yt, d0 + 15.0, d1 - 15.0, wall)
	c = Vector2(xc, (d0 + d1) * 0.5)
	corner_edges(h - 8.0, h - 8.0, ysh, ysh + 22.0)
	# ONE tall lit slot, high on the south face in the axis channel, with its falloff on the
	# channel floor and the flute sides
	var dfc := d0 + 2.0
	var ya := ysh - 50.0
	var yb := ysh - 10.0
	_glass(Vector3(xc - 1.5, 0, -dfc), Vector3(xc + 1.5, 0, -dfc), ya, yb, Kit.N_SOUTH, Plan.LIT, 1.0, 5)
	var srcs := [_seg(Vector3(xc, ya + 1.0, -dfc + 0.5), Vector3(xc, yb - 1.0, -dfc + 0.5), 7.0, 1.0)]
	_spill(Vector3(xc - 5.0, ya - 8.0, -dfc), Vector3(10.0, 0, 0), Vector3(0, yb - ya + 12.0, 0), Kit.N_SOUTH, srcs)
	_spill(Vector3(xc - 5.0, ya - 8.0, -dfc), Vector3(0, 0, 1.7), Vector3(0, yb - ya + 12.0, 0), Kit.N_EAST, srcs)
	_spill(Vector3(xc + 5.0, ya - 8.0, -dfc), Vector3(0, 0, 1.7), Vector3(0, yb - ya + 12.0, 0), Kit.N_WEST, srcs)
	b.glow(Vector3(xc, (ya + yb) * 0.5, -dfc + 2.0), 9.0, Plan.LIT, 0.18, 2.4, 1.0, 0.5, 1.6)


# ===========================================================================================
# the drone roost: a honeycomb of deep launch cells on the south face, piered plain faces,
# a flat landing roof with a painted pad ring and a low parapet

const CELL := 8.0                      ## cell opening (eight-sided: a square with chamfered corners)
const CELL_CH := 2.3                   ## the chamfer
const CELL_PITCH := 10.5               ## cell + web
const CELL_ROWS := 17
const CELL_Y0 := 40.0                  ## the first web above the deck (a solid base below)
const CELL_DEPTH := 7.0
const GLOW_CELLS := [[4, 2], [9, 5], [13, 3]]   ## [row, index in the row]: the three dim cells
const PARAPET_H := 1.3
const PARAPET_T := 0.6

func _roost() -> void:
	var r: Array = P.ROOST
	var x0: float = r[0]
	var x1: float = r[1]
	var d0: float = r[2]
	var d1: float = r[3]
	var xc := (x0 + x1) * 0.5
	var dc := (d0 + d1) * 0.5
	var y := P.deck_y()
	var yt := P.layer_y(P.L5)
	var yr := yt - PARAPET_H             # the roof (the parapet tops are at L5)
	var s := P.SINK
	var cp := 12.0
	var dwf := d0 + 1.0                  # the web front (the corner piers stand 1 m proud)
	var dbk := dwf + CELL_DEPTH          # the cell backs = the body's south face
	# the body: its south face is the dark back of every cell
	box(x0 + 2.0, x1 - 2.0, y - s, yr, dbk, d1 - 2.0, Callable(self, "_split_col").bind(Kit.N_SOUTH))
	# corner piers, full height, with edge strips
	for cx in [[x0, x0 + cp], [x1 - cp, x1]]:
		for cd in [[d0, d0 + cp], [d1 - cp, d1]]:
			box(cx[0], cx[1], y - s, yr, cd[0], cd[1], pier_sh)
	c = Vector2(xc, dc)
	corner_edges((x1 - x0) * 0.5, (d1 - d0) * 0.5, y, yr)
	# plain faces: two giant piers on the east, west and north faces
	var span := (d1 - d0) - 2.0 * cp
	var y_p := yr - 14.0
	for k in [1, 2]:
		var dk := d0 + cp + span * float(k) / 3.0
		box(x0, x0 + 2.0 + s, y - s, y_p, dk - 4.0, dk + 4.0, pier_sh)
		box(x1 - 2.0 - s, x1, y - s, y_p, dk - 4.0, dk + 4.0, pier_sh)
		_strips_x(x0, -1.0, dk - 4.0, dk + 4.0, y, y_p)
		_strips_x(x1, 1.0, dk - 4.0, dk + 4.0, y, y_p)
		var xk := x0 + cp + ((x1 - x0) - 2.0 * cp) * float(k) / 3.0
		box(xk - 4.0, xk + 4.0, y - s, y_p, d1 - 2.0 - s, d1, pier_sh)
		_strips_d(d1, 1.0, xk - 4.0, xk + 4.0, y, y_p)
	# the honeycomb: rows of square cells, every other row shifted half a pitch
	var fx0 := x0 + cp - s
	var fx1 := x1 - cp + s
	var web := Callable(self, "_web_col")
	var yc0 := y + CELL_Y0
	var webt := CELL_PITCH - CELL
	box(fx0, fx1, y - s, yc0 + webt, dwf, dbk + s, web)               # the solid base and first web
	for row in CELL_ROWS:
		var ya := yc0 + webt + CELL_PITCH * float(row)                 # cell bottom
		var yb := ya + CELL
		var xs: Array = _cell_xs(row, xc)
		var edge := fx0
		for k in xs.size():
			var cx: float = xs[k]
			box(edge, cx - CELL * 0.5, ya - s, yb + s, dwf, dbk + s, web)
			edge = cx + CELL * 0.5
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					_chamfer(cx - sx * CELL * 0.5, (ya + yb) * 0.5 - sy * CELL * 0.5, sx, sy, dwf, dbk + s, web)
			for g: Array in GLOW_CELLS:
				if int(g[0]) == row and int(g[1]) == k:
					_glow_cell(cx, ya, dwf, dbk)
		box(edge, fx1, ya - s, yb + s, dwf, dbk + s, web)
		var top := yr if row == CELL_ROWS - 1 else yb + webt
		box(fx0, fx1, yb, top, dwf, dbk + s, web)                      # the web above the row
	# the roof: a low parapet round the edge, a painted pad ring and landing axis
	var pt := PARAPET_T
	var rx0 := x0 + 2.0
	var rx1 := x1 - 2.0
	var rd0 := dwf
	var rd1 := d1 - 2.0
	box(rx0, rx1, yr - s, yt, rd0, rd0 + pt, wall)
	box(rx0, rx1, yr - s, yt, rd1 - pt, rd1, wall)
	box(rx0, rx0 + pt, yr - s, yt, rd0 + pt - 0.2, rd1 - pt + 0.2, wall)
	box(rx1 - pt, rx1, yr - s, yt, rd0 + pt - 0.2, rd1 - pt + 0.2, wall)
	_pad_mark(Vector3(xc, yr + 0.05, -dc), 26.0, 1.6)


## The x centres of the cells in a row (even rows 8 cells, odd rows 7, shifted half a pitch).
func _cell_xs(row: int, xc: float) -> Array:
	var out: Array = []
	if row % 2 == 0:
		for k in 8:
			out.append(xc + CELL_PITCH * (float(k) - 3.5))
	else:
		for k in 7:
			out.append(xc + CELL_PITCH * (float(k) - 3.0))
	return out


## One chamfered corner of a cell: a triangular prism along d (d0..d1) in the corner (px, py);
## sx, sy point into the cell. Only its front and its slanted face are drawn: the two legs lie
## against the webs.
func _chamfer(px: float, py: float, sx: float, sy: float, d0: float, d1: float, sh) -> void:
	var ax := px + sx * CELL_CH
	var ey := py + sy * CELL_CH
	b.tri(Vector3(px, py, -d0), Vector3(ax, py, -d0), Vector3(px, ey, -d0), sh, Kit.N_SOUTH)
	b.quad(Vector3(ax, py, -d0), Vector3(px, ey, -d0), Vector3(px, ey, -d1), Vector3(ax, py, -d1), sh,
		Vector3(sx, sy, 0).normalized())


## A dim warm glow deep in one cell, its light on the cell's floor, ceiling and sides.
func _glow_cell(cx: float, ya: float, dwf: float, dbk: float) -> void:
	var hc := CELL * 0.5
	var zb := -dbk
	_glass(Vector3(cx - hc, 0, zb), Vector3(cx + hc, 0, zb), ya, ya + CELL, Kit.N_SOUTH, CELL_GLOW, 0.3, 1)
	var srcs := [Paint.point(Vector3(cx, ya + CELL * 0.35, zb + 0.8), 9.0, 0.9, LAMP)]
	var dep := Vector3(0, 0, dbk - dwf)
	_spill(Vector3(cx - hc, ya, zb), Vector3(CELL, 0, 0), dep, Kit.N_UP, srcs)
	_spill(Vector3(cx - hc, ya + CELL, zb), Vector3(CELL, 0, 0), dep, Kit.N_DOWN, srcs, 0.6)
	_spill(Vector3(cx - hc, ya, zb), dep, Vector3(0, CELL, 0), Kit.N_EAST, srcs)
	_spill(Vector3(cx + hc, ya, zb), dep, Vector3(0, CELL, 0), Kit.N_WEST, srcs)


## The painted pad marking on the roost's roof: an octagonal ring and a landing axis (flat quads).
func _pad_mark(ctr: Vector3, rad: float, w: float) -> void:
	var sh := Callable(self, "_mark_col")
	var ro := rad / cos(PI / 8.0)
	var ri := (rad - w) / cos(PI / 8.0)
	for k in 8:
		var a0 := PI / 8.0 + TAU * float(k) / 8.0
		var a1 := a0 + TAU / 8.0
		var o0 := ctr + Vector3(cos(a0) * ro, 0, sin(a0) * ro)
		var o1 := ctr + Vector3(cos(a1) * ro, 0, sin(a1) * ro)
		var i1 := ctr + Vector3(cos(a1) * ri, 0, sin(a1) * ri)
		var i0 := ctr + Vector3(cos(a0) * ri, 0, sin(a0) * ri)
		b.quad(o0, o1, i1, i0, sh, Kit.N_UP)
	var la := rad - w - 4.0
	b.quad(ctr + Vector3(-w * 0.5, 0, -la), ctr + Vector3(w * 0.5, 0, -la), ctr + Vector3(w * 0.5, 0, la),
		ctr + Vector3(-w * 0.5, 0, la), sh, Kit.N_UP)


# ===========================================================================================
# the substation: a plain block, transformer fins on its east and west faces, three stepped
# eight-sided insulator stacks on the roof. Nothing lit.

const FIN_DEEP := 8.0                  ## how far the fins stand out (the body is inset by this)
const STACKS_X := [495.0, 515.0, 535.0]
const STACKS_D := 390.0

func _substation() -> void:
	var r: Array = P.SUBSTATION
	var x0: float = r[0]
	var x1: float = r[1]
	var d0: float = r[2]
	var d1: float = r[3]
	var y := P.deck_y()
	var yt := y + P.SUBSTATION_H
	var s := P.SINK
	var bx0 := x0 + FIN_DEEP
	var bx1 := x1 - FIN_DEEP
	box(bx0, bx1, y - s, yt - 5.0, d0, d1, wall)
	box(bx0 + 2.0, bx1 - 2.0, yt - 5.0 - s, yt, d0 + 2.0, d1 - 2.0, wall)
	c = Vector2((bx0 + bx1) * 0.5, (d0 + d1) * 0.5)
	corner_edges((bx1 - bx0) * 0.5, (d1 - d0) * 0.5, y, yt - 5.0)
	# transformer fins: four big flat slabs a side, 2.5 m thick, 8 m out, 38 m tall, 15 m apart
	for k in 4:
		var dk := d0 + 12.5 + 15.0 * float(k)
		box(x0, bx0 + s, y + 2.0, yt - 10.0, dk - 1.25, dk + 1.25, pier_sh)
		box(bx1 - s, x1, y + 2.0, yt - 10.0, dk - 1.25, dk + 1.25, pier_sh)
		_strips_x(x0, -1.0, dk - 1.25, dk + 1.25, y + 2.0, yt - 10.0)
		_strips_x(x1, 1.0, dk - 1.25, dk + 1.25, y + 2.0, yt - 10.0)
	# three insulator stacks: stepped octagonal columns with flat tops
	for sx: float in STACKS_X:
		c = Vector2(sx, STACKS_D)
		var steps := [[5.5, yt - s, yt + 6.0], [4.0, yt + 5.0, yt + 20.0], [2.8, yt + 19.0, yt + 32.0]]
		for st: Array in steps:
			var hr: float = st[0]
			prism(chamfered(hr, hr * 0.29), st[1], st[2], pier_sh)
