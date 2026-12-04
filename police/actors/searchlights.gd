extends Node3D
## THE WATCH's two searchlights (scene "police"): a slow beam from each emplacement on the head's
## roof (top.gd builds the blocks and their lit lenses; Plan.TOP_LAMPS). Painted light only: each
## beam is two crossed long narrow blades of additive warm glow (the glow material of
## scripts/builder.gd glow_poly, LIT_HOT at a very low alpha), brightest on its axis at the lens and
## fading to nothing along its length and toward its edges. No engine lights, no volumetrics.
## The two sweep slowly and out of step: beam 0 (south-west emplacement) mostly DOWN into the
## canyons, beam 1 (north-east) flatter and wider over the city. The pose is a pure function of
## Sim.t, so a --shot-time render shows that moment exactly. The scene's --no-actors skips it.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://police/plan.gd")
const Sim = preload("res://scripts/sim.gd")

const LENGTH := 420.0          ## how far a beam reaches before it has faded to nothing
const W0 := 3.0                ## half width at the lens ...
const W1 := 26.0               ## ... and at its far end
const A0 := 0.16               ## glow strength on the axis at the lens
const A_MID := 0.05            ## ... a third of the way out
## per beam: [base yaw (rad, 0 = the beam points north, PI = south), sweep half-angle (rad),
## period (s), pitch down (rad) mean, pitch swing (rad), phase (rad)]
const BEAMS := [
	[PI, 0.85, 37.0, 0.42, 0.10, 1.3],
	[0.0, 1.10, 53.0, 0.16, 0.05, 2.1],
]

var pivots: Array = []


func setup(world, _opts: Dictionary) -> void:
	for i in Plan.TOP_LAMPS.size():
		var L: Array = Plan.TOP_LAMPS[i]
		var f: int = L[2]
		var out := _face_n(f)
		var lens := Vector3(float(L[0]), Plan.top_head_y1() + Plan.TOP_LAMP_H * 0.45, -float(L[1])) + out * (Plan.TOP_LAMP_HALF + 0.3)
		var pivot := Node3D.new()
		pivot.position = lens
		add_child(pivot)
		var b = world.new_builder(pivot, "searchlight_%d" % i)
		b.fog = 1.0
		_beam(b)
		b.commit()
		pivots.append(pivot)
	_update()
	print("[searchlights] %d beams sweeping" % pivots.size())


static func _face_n(f: int) -> Vector3:
	match f:
		0: return Vector3(0, 0, 1)
		1: return Vector3(1, 0, 0)
		2: return Vector3(0, 0, -1)
	return Vector3(-1, 0, 0)


## One beam in the pivot's space, along -z: two crossed blades (one flat, one upright), each as
## two strips from its bright axis out to its clear edges.
func _beam(b) -> void:
	var hot := Plan.LIT_HOT
	var c0 := Color(hot.r, hot.g, hot.b, A0)
	var cm := Color(hot.r, hot.g, hot.b, A_MID)
	var clear := Color(hot.r, hot.g, hot.b, 0.0)
	var z_m := -LENGTH * 0.33
	var w_m := lerpf(W0, W1, 0.33)
	for side in [Vector3(1, 0, 0), Vector3(0, 1, 0)]:
		b.view_origin = Vector3(0, 0, 0) + side.cross(Vector3(0, 0, 1)) * 1000.0
		for s in [-1.0, 1.0]:
			var e0: Vector3 = side * W0 * s
			var em: Vector3 = side * w_m * s + Vector3(0, 0, z_m)
			var e1: Vector3 = side * W1 * s + Vector3(0, 0, -LENGTH)
			var a0 := Vector3.ZERO
			var am := Vector3(0, 0, z_m)
			var a1 := Vector3(0, 0, -LENGTH)
			# lens .. a third out, then a third out .. the end (clear)
			b.glow_poly(PackedVector3Array([a0, e0, em, am]), [c0, clear, clear, cm], 1.0, 1.0)
			b.glow_poly(PackedVector3Array([am, em, e1, a1]), [cm, clear, clear, clear], 1.0, 1.0)


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	for i in pivots.size():
		var bm: Array = BEAMS[i % BEAMS.size()]
		var t := Sim.t * TAU / float(bm[2]) + float(bm[5])
		var yaw := float(bm[0]) + float(bm[1]) * sin(t)
		var pitch := float(bm[3]) + float(bm[4]) * sin(t * 1.7 + 0.6)
		(pivots[i] as Node3D).basis = Basis.from_euler(Vector3(-pitch, yaw, 0.0))
