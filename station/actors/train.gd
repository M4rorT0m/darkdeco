extends "res://scripts/actors/train.gd"
## The game's own train (scene 1's streamliner, scripts/actors/train.gd) in scene "station": a thin
## adapter that builds the very same train (build_train(): locomotive, coaches, lit windows) and
## only replaces where it stands and how it moves. Nothing of the train is modelled here.
##
## Placement: on the SOUTH track (station/plan.gd TRACK_DS[0]) at the deck, running WEST (toward
## -x), so its lit window side (the near side, local -Z) faces the station's front (south).
## Local frame of the train (scripts/actors/train.gd): +X forward, +Y up from the rail top, the
## nose tip at x = 0, the train extends to -x (length `length`).
## Game args:
##   --train-x=<m>   the nose stands at world x = m (deterministic shots), e.g. -50 in the hall,
##                   -62 just out of the west mouth
##   --no-train      no train at all (also the inside check's frames when wanted)
##   (none)          it runs on its own: pulls in from the east stub, stands in the hall, leaves
##                   over the west stub, a short pause, again (period CYCLE s, from Sim.t).
## The original's SpotLight (an engine light) is not used here: the headlight is a painted lens
## and halo on the nose only.

const S = preload("res://station/plan.gd")

const T_IN := 7.0         ## s pulling in (eases to a stop)
const T_STAND := 9.0      ## s standing in the hall
const T_OUT := 7.0        ## s pulling out (eases from a stop)
const T_GONE := 3.0       ## s with no train on the stubs

var fixed_x := NAN
var x_in := 0.0
var x_stand := 0.0
var x_out := 0.0


func setup(world, opts) -> void:
	if opts.has("no-train"):
		return
	fr = Via.frame()
	s_tip0 = Via.fs_at_u(fr, NOSE_TIP_U, W_C)
	xf0 = pose_at(0.0)
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	body.transform = xf0
	b = world.new_builder(body, "train")
	b.view_origin = Vector3(0.0, 3.0, -1000.0)   # the near side (local -Z)
	build_train()
	b.commit()
	b = null
	_headlight(world)
	# the run: the whole train on the deck from stub end to stub end, standing centred in the hall
	x_in = S.STUB_X - length
	x_out = -S.STUB_X
	x_stand = clampf(-length * 0.5, x_out, x_in)
	if opts.has("train-x"):
		fixed_x = float(opts["train-x"])
	print("[station train] length %.1f m, run x %.1f .. %.1f, stand %.1f%s" % [length, x_in, x_out, x_stand,
		"" if is_nan(fixed_x) else ", fixed at %.1f" % fixed_x])
	_update()


func pose_at(x_nose: float) -> Transform3D:
	var bas := Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1))
	return Transform3D(bas, Vector3(x_nose, S.deck_y() + S.RAIL_TOP, -float(S.TRACK_DS[0])))


## Nose x at time t, or NAN while no train is out.
func x_at(t: float) -> float:
	var tau := fposmod(t, T_IN + T_STAND + T_OUT + T_GONE)
	if tau < T_IN:
		var k := tau / T_IN
		return lerpf(x_in, x_stand, 1.0 - (1.0 - k) * (1.0 - k))
	tau -= T_IN
	if tau < T_STAND:
		return x_stand
	tau -= T_STAND
	if tau < T_OUT:
		var k2 := tau / T_OUT
		return lerpf(x_stand, x_out, k2 * k2)
	return NAN


func _update() -> void:
	if body == null:
		return
	var x: float = fixed_x if not is_nan(fixed_x) else x_at(Sim.t)
	body.visible = not is_nan(x)
	if body.visible:
		body.transform = pose_at(x)


## A painted headlight: a small warm lens and halo on the nose, facing forward (local +X).
func _headlight(world) -> void:
	glow_node = Node3D.new()
	glow_node.name = "Headlight"
	body.add_child(glow_node)
	# local +Z of this node = the train's forward (+X): the halo quads face forward
	glow_node.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-0.45, 3.2, 0.0))
	var g = world.new_builder(glow_node, "train_headlight")
	g.view_origin = Vector3(0, 0, 1000)
	var lens := PackedVector3Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		lens.append(Vector3(cos(a) * 0.31, sin(a) * 0.47, 0.0))
	g.poly(lens, {"all": "#ffe7bd", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	g.glow(Vector3.ZERO, 1.2, "#ffcf8f", 0.5, 2.4, 0.5, 0.9, 1.05)
	g.glow(Vector3.ZERO, 0.5, "#fff0d0", 0.9, 1.6, 0.3, 0.8, 1.1)
	g.commit()
