extends "res://scripts/actors/train.gd"
## The game's own train (scene 1's streamliner, scripts/actors/train.gd) inside the station hall:
## a thin adapter in the manner of station/actors/train.gd (read it): it builds the very same
## train (build_train()) and only replaces where it stands and how it moves.
## This file: the train on the NORTH track (nearer the glass wall), running WEST: it pulls in
## from the east tunnel, stands in the hall in front of the glowing glass (a dark silhouette),
## and leaves through the west tunnel; a pause; again (period CYCLE, from Sim.t). Its lit
## windows are on its near side (local -Z), which faces south, into the hall.
## station_hall/actors/train2.gd is the second train: it passes on the SOUTH track now and then
## without stopping.
## Game args:
##   --train-x=<m>     this train's nose stands at world x = m (deterministic shots); the stand
##                     position is -length / 2 (about -30: centred in the hall)
##   --train2-x=<m>    the same for the passing train (e.g. 40)
##   --no-train        no trains at all
## The original's SpotLight (an engine light) is not used: the headlight is a painted lens and
## a halo on the nose.

const Plan = preload("res://station_hall/plan.gd")

const STUB_X := 215.0     ## the deck runs out to here (floor.gd)
const T_IN := 14.0        ## s pulling in (eases to a stop)
const T_STAND := 24.0     ## s standing in the hall
const T_OUT := 12.0       ## s pulling out (eases from a stop)
const T_GONE := 10.0      ## s away (train2: the rest of its cycle)

var track := 1            ## index into Plan.TRACK_DS
var dir := -1.0           ## -1 runs west, +1 runs east
var arg := "train-x"
var phase := 0.0          ## s added to Sim.t
var stops := true         ## false: passes through at speed (train2)
var gone := T_GONE        ## s away per cycle
var cycle := T_IN + T_STAND + T_OUT + T_GONE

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
	b.fog = 0.0
	build_train()
	b.commit()
	b = null
	_headlight(world)
	x_in = -dir * (STUB_X - length)
	x_out = dir * STUB_X
	x_stand = dir * length * 0.5
	if opts.has(arg):
		fixed_x = float(opts[arg])
	print("[station_hall train] track %d, length %.1f m, run x %.1f .. %.1f, stand %.1f%s" % [track, length, x_in, x_out, x_stand,
		"" if is_nan(fixed_x) else ", fixed at %.1f" % fixed_x])
	_update()


func pose_at(x_nose: float) -> Transform3D:
	var fwd := Vector3(dir, 0, 0)
	var bas := Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP))
	return Transform3D(bas, Vector3(x_nose, Plan.RAIL_Y, -float(Plan.TRACK_DS[track])))


## The train's paint, darkened toward the hall's near-black so it reads as a silhouette against
## the glass (the lit windows, warm, keep their colour).
func col(target) -> Callable:
	var f: Callable = super.col(target)
	return func(p: Vector3, n: Vector3) -> Color:
		var c: Color = f.call(p, n)
		if c.r - c.b > 0.12:
			return c
		return c.lerp(Color("#0f171c"), 0.62)


## nose x at time t, or NAN while this train is away
func x_at(t: float) -> float:
	var tau := fposmod(t + phase, cycle)
	if not stops:
		# a steady pass from stub end to stub end, then away
		var t_run: float = cycle - gone
		if tau < t_run:
			return lerpf(x_in, x_out, tau / t_run)
		return NAN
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


## a painted headlight: a small warm lens and a halo on the nose, facing forward (local +X)
func _headlight(world) -> void:
	glow_node = Node3D.new()
	glow_node.name = "Headlight"
	body.add_child(glow_node)
	glow_node.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-0.45, 3.2, 0.0))
	var g = world.new_builder(glow_node, "train_headlight")
	g.view_origin = Vector3(0, 0, 1000)
	g.fog = 0.0
	var lens := PackedVector3Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		lens.append(Vector3(cos(a) * 0.31, sin(a) * 0.47, 0.0))
	g.poly(lens, {"all": "#ffe7bd", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	g.glow(Vector3.ZERO, 1.2, "#ffcf8f", 0.5, 2.4, 0.0, 0.9, 1.05)
	g.glow(Vector3.ZERO, 0.5, "#fff0d0", 0.9, 1.6, 0.0, 0.8, 1.1)
	g.commit()
