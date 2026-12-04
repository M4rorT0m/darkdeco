extends Node3D
## VALMONT's two searchlights (valmont/plan.gd SEARCHLIGHTS, on the roofs of the grand terrace's
## colonnades at Plan.searchlight_y()),
## as at a 1920s premiere: a small dark drum on a short yoke (a few closed flat-shaded solids,
## about 2 m) and one long PAINTED beam sweeping slowly across the sky. The beam is a narrow
## additive cone (the builder's glow material): about 1.5 m wide at the lamp and some 30 m at its
## far end, a bright core fading to nothing at both edges (five columns across), and fading along
## its BEAM_LEN; pale warm amber (Plan.LIT_HOT), faint, so the building stays the brightest thing.
## Two crossed strips, so it reads from every side. No engine lights. The two sweep out of phase
## (periods PERIOD), always leaning AWAY from the tower (outward and back, to the north): they
## sweep through the sky left and right of the building and behind it, never across its front.
## Built once; per frame only two yaw / tilt rotations follow Sim.t (so a --time render is exact).
## Everything in this node's local frame (x, y, z = -d). --no-searchlights skips them.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://valmont/plan.gd")
const Sim = preload("res://scripts/sim.gd")

const BEAM_LEN := 520.0
const BEAM_W0 := 0.75          ## half width at the lens
const BEAM_W1 := 16.0          ## half width at the far end
const BEAM_A := 0.11            ## strength of the core at the lens (additive)
const BEAM_SEGS := 14
const BEAM_FADE := 0.85        ## exponent of the fade along the beam
const PERIOD := [26.0, 22.0]   ## seconds per sweep, per lamp
const PHASE := [0.0, 2.6]
## aim, as leans from straight up (deg): outward (away from the building's axis) as a mean plus
## a swing, and toward the north (behind the building, seen from the front) likewise
const LEAN_OUT := 24.0
const LEAN_OUT_SWING := 8.0
const LEAN_N := 32.0
const LEAN_N_SWING := 8.0
## the profile across the beam: [position (-1 .. 1 of the half width), strength]
const PROFILE := [[-1.0, 0.0], [-0.55, 0.55], [0.0, 1.0], [0.55, 0.55], [1.0, 0.0]]

const DRUM_R := 0.55
const DRUM_L := 1.3
const PIVOT_H := 1.25          ## the tilt axis above the floor

const DARK := Color("#182227")
const DARK_X := Color("#1c272c")

var lamps: Array = []          ## [yaw node, tilt node, index]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-searchlights"):
		return
	var y: float = Plan.searchlight_y()   # on the colonnades' roofs
	var i := 0
	for s in Plan.SEARCHLIGHTS:
		var base := Node3D.new()
		base.name = "searchlight_%d" % i
		base.position = Vector3(s.x, y, -s.y)
		add_child(base)
		_build_base(world, base)
		var yaw := Node3D.new()
		yaw.name = "yaw"
		base.add_child(yaw)
		_build_yoke(world, yaw)
		var tilt := Node3D.new()
		tilt.name = "tilt"
		tilt.position = Vector3(0.0, PIVOT_H, 0.0)
		yaw.add_child(tilt)
		_build_drum(world, tilt)
		_build_beam(world, tilt)
		lamps.append([yaw, tilt, i])
		i += 1
	_aim()
	print("[searchlights] %d searchlights, beams %.0f m, sweeps %s s" % [lamps.size(), BEAM_LEN, str(PERIOD)])


func _process(_delta: float) -> void:
	_aim()


## The aim of lamp i (standing at x) at time t: [azimuth (rad, right of north), elevation (rad)].
## Always outward (the west lamp to the west, the east lamp to the east) and toward the north.
static func aim_at(i: int, x: float, t: float) -> Vector2:
	var w: float = TAU * t / float(PERIOD[i % PERIOD.size()]) + float(PHASE[i % PHASE.size()])
	var out: float = -1.0 if x < 0.0 else 1.0
	var lx: float = deg_to_rad(out * (LEAN_OUT + LEAN_OUT_SWING * sin(w)))
	var ln: float = deg_to_rad(LEAN_N + LEAN_N_SWING * sin(0.7 * w + 1.3 * float(i)))
	var d := Vector3(tan(lx), 1.0, -tan(ln)).normalized()
	return Vector2(atan2(d.x, -d.z), asin(d.y))


func _aim() -> void:
	for l in lamps:
		var yaw: Node3D = l[0]
		var tilt: Node3D = l[1]
		var a := aim_at(int(l[2]), yaw.get_parent().position.x, Sim.t)
		# yaw: the node's +Z turned to the horizontal aim (north = -Z, so azimuth az -> PI - az)
		yaw.rotation.y = PI - a.x
		# tilt: the drum's +Y axis leans from straight up toward +Z by (90 deg - elevation)
		tilt.rotation.x = PI * 0.5 - a.y


# ---- geometry ----------------------------------------------------------------------------------

## A closed upright prism of n sides, radius r, from y0 to y1 (round x, z = 0).
static func _cyl(b, r: float, y0: float, y1: float, n: int, side, cap_lo, cap_hi, off: Vector3 = Vector3.ZERO) -> void:
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for k in n:
		var a: float = TAU * float(k) / float(n)
		lo.append(off + Vector3(r * sin(a), y0, r * cos(a)))
		hi.append(off + Vector3(r * sin(a), y1, r * cos(a)))
	b.loft(lo, hi, side, false)
	b.poly(lo, cap_lo, Vector3(0, -1, 0))
	b.poly(hi, cap_hi, Vector3(0, 1, 0))


## A closed box from a to b (axis aligned), sides by facing, top and bottom DEEP.
static func _box(b, a: Vector3, c: Vector3) -> void:
	b.box(a, c, func(_p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return Plan.DEEP
		return DARK_X if absf(n.x) > 0.5 else DARK)


func _builder(world, node: Node3D):
	var b = world.new_builder(node, "searchlight")
	b.light = 0.0
	return b


## The fixed foot: a low round plinth.
func _build_base(world, node: Node3D) -> void:
	var b = _builder(world, node)
	_cyl(b, 0.85, 0.0, 0.22, 16, DARK, Plan.DEEP, Plan.DEEP)
	b.commit()


## The turning yoke: a turntable and two upright cheeks carrying the drum's tilt axis.
func _build_yoke(world, node: Node3D) -> void:
	var b = _builder(world, node)
	_cyl(b, 0.62, 0.22, 0.42, 16, DARK_X, Plan.DEEP, Plan.DEEP)
	for sx in [-1.0, 1.0]:
		var x0: float = sx * (DRUM_R + 0.06)
		var x1: float = sx * (DRUM_R + 0.2)
		_box(b, Vector3(minf(x0, x1), 0.42, -0.2), Vector3(maxf(x0, x1), PIVOT_H + 0.2, 0.2))
	b.commit()


## The drum, along its +Y (the beam axis), centred on the tilt axis; the lens at the top end lit,
## a thin dark rim proud of it; a small crossed glow at the lens.
func _build_drum(world, node: Node3D) -> void:
	var b = _builder(world, node)
	var h: float = DRUM_L * 0.5
	_cyl(b, DRUM_R, -h, h, 18, DARK, Plan.DEEP, Color(Plan.LIT_HOT))
	# the rim ring round the lens (a thin closed band, proud of the drum)
	_cyl(b, DRUM_R + 0.05, h - 0.12, h + 0.04, 18, DARK_X, Plan.DEEP, Plan.DEEP)
	# the lens: a lit disc a hair above the rim's top
	_cyl(b, DRUM_R - 0.06, h + 0.04, h + 0.06, 18, Color(Plan.LIT_HOT), Plan.DEEP, Color(Plan.LIT_HOT))
	# a ventilation cap at the back
	_cyl(b, DRUM_R * 0.6, -h - 0.25, -h, 12, DARK_X, Plan.DEEP, Plan.DEEP)
	b.commit()


## The beam: two crossed strips along +Y from the lens, each PROFILE columns across (clear at both
## edges, the strength on the middle line), widening from BEAM_W0 to BEAM_W1 and fading along it.
func _build_beam(world, node: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "beam"
	node.add_child(holder)
	var b = world.new_builder(holder, "searchlight_beam")
	var y0: float = DRUM_L * 0.5 + 0.07
	var hot := Color(Plan.LIT_HOT)
	for plane in 2:
		var across := Vector3(1, 0, 0) if plane == 0 else Vector3(0, 0, 1)
		for k in BEAM_SEGS:
			# segments shorter near the lamp, where the beam changes fastest
			var s0: float = pow(float(k) / float(BEAM_SEGS), 2.0)
			var s1: float = pow(float(k + 1) / float(BEAM_SEGS), 2.0)
			var ya: float = y0 + BEAM_LEN * s0
			var yb: float = y0 + BEAM_LEN * s1
			var wa: float = lerpf(BEAM_W0, BEAM_W1, s0)
			var wb: float = lerpf(BEAM_W0, BEAM_W1, s1)
			# the core fades along the beam; widening spreads the same light thinner
			var aa: float = BEAM_A * pow(1.0 - s0, BEAM_FADE) * pow(BEAM_W0 * 4.0 / (wa + BEAM_W0 * 3.0), 0.3)
			var ab: float = BEAM_A * pow(1.0 - s1, BEAM_FADE) * pow(BEAM_W0 * 4.0 / (wb + BEAM_W0 * 3.0), 0.3)
			for c in PROFILE.size() - 1:
				var u0: float = PROFILE[c][0]
				var u1: float = PROFILE[c + 1][0]
				var k0: float = PROFILE[c][1]
				var k1: float = PROFILE[c + 1][1]
				var pts := PackedVector3Array([
					across * (u0 * wa) + Vector3(0, ya, 0), across * (u1 * wa) + Vector3(0, ya, 0),
					across * (u1 * wb) + Vector3(0, yb, 0), across * (u0 * wb) + Vector3(0, yb, 0)])
				b.glow_poly(pts, [Color(hot.r, hot.g, hot.b, aa * k0), Color(hot.r, hot.g, hot.b, aa * k1),
					Color(hot.r, hot.g, hot.b, ab * k1), Color(hot.r, hot.g, hot.b, ab * k0)], 1.0, 1.0)
	b.commit()
	# a small soft glow at the lens, crossed so it shows from the side too
	for k in 2:
		var hn := Node3D.new()
		hn.name = "lens_glow_%d" % k
		hn.position = Vector3(0.0, y0 + 0.2, 0.0)
		hn.rotation = Vector3(0.0, PI * 0.5 * float(k), 0.0)
		node.add_child(hn)
		var hb = world.new_builder(hn, "searchlight_glow")
		hb.glow(Vector3.ZERO, 2.2, hot, 0.55, 2.2)
		hb.commit()
