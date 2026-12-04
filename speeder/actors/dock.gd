extends Node3D
## One fixed practice berth. World coordinates are shared with the flight controller.
## The berth is beside the platform, facing -X, with the driver's side toward +Z.
const Letters = preload("res://press/letters.gd")
const BERTH := Vector3(0.0, 4.0, 0.0)
const DECK_Y := 4.38
const EXIT := Vector3(1.17, DECK_Y, 2.2)
const DECK_MIN := Vector3(-4.0, 3.92, 1.65)
const DECK_MAX := Vector3(5.0, DECK_Y, 7.0)
const GATE_MIN_X := 0.2
const GATE_MAX_X := 2.2
const RAIL_HEIGHT := 1.10
const FRONT_RAIL_Z := 1.70
const DEEP := Color("#10181d")
const WALL := Color("#1e2c32")
const EDGE := Color("#506870")
const RAIL := Color("#132027")
const AMBER := Color("#d08e4d")
const HOT := Color("#f6c27a")

var gate: Node3D
var gate_body: StaticBody3D
var berthed := false
var _rail_posts: Dictionary = {}


func setup(world, opts: Dictionary) -> void:
	add_to_group("speeder_dock")
	# Preserve the empty workshop for the existing explicit inspection camera.
	if opts.has("inspect") or opts.has("pose") or opts.has("free") or opts.has("no-dock"):
		return
	var b = world.new_builder(self, "speeder_dock")
	b.light = 0.0
	b.fog = 0.0
	# A broad solid deck and two inset underside steps, with no dangling decoration.
	b.box(DECK_MIN, DECK_MAX, _stone)
	b.solid_between(DECK_MIN, DECK_MAX)
	var lower_min := Vector3(-3.65, 3.55, 2.0)
	var lower_max := Vector3(4.65, 3.94, 6.65)
	b.box(lower_min, lower_max, _stone)
	b.solid_between(lower_min, lower_max)
	b.box(Vector3(-3.15, 3.35, 2.5), Vector3(4.15, 3.57, 6.15), DEEP)
	b.solid_between(Vector3(-3.15, 3.35, 2.5), Vector3(4.15, 3.57, 6.15))
	# One restrained lip makes the deck edge legible while the top stays dark.
	b.box(Vector3(-4.0, DECK_Y - 0.06, 1.65), Vector3(5.0, DECK_Y - 0.02, 1.68), EDGE)
	# Rails join at all four corners. Only the boarding gate interrupts this loop.
	var a := Vector3(-3.95, DECK_Y, FRONT_RAIL_Z)
	var c := Vector3(4.95, DECK_Y, FRONT_RAIL_Z)
	var d := Vector3(4.95, DECK_Y, 6.95)
	var e := Vector3(-3.95, DECK_Y, 6.95)
	_rail(b, a, Vector3(GATE_MIN_X, DECK_Y, FRONT_RAIL_Z))
	_rail(b, Vector3(GATE_MAX_X, DECK_Y, FRONT_RAIL_Z), c)
	_rail(b, c, d)
	_rail(b, d, e)
	_rail(b, e, a)
	_direction_marker(b)
	_sign(b)
	b.commit()
	_build_gate(world)
	set_berthed(false)
	if opts.has("inside-check"):
		load("res://tower/regions/env.gd")._inside_check(self)


func set_berthed(on: bool) -> void:
	berthed = on
	if is_instance_valid(gate):
		gate.visible = not on
	if is_instance_valid(gate_body):
		gate_body.collision_layer = 0 if on else 1
		gate_body.collision_mask = 0


func _build_gate(world) -> void:
	gate = Node3D.new()
	gate.name = "BoardingGate"
	add_child(gate)
	var b = world.new_builder(gate, "speeder_dock_gate")
	b.light = 0.0
	b.fog = 0.0
	var a := Vector3(GATE_MIN_X, DECK_Y, FRONT_RAIL_Z)
	var z := Vector3(GATE_MAX_X, DECK_Y, FRONT_RAIL_Z)
	# The gate shares the rail's exact top and mid bars; the jambs stay on the deck.
	for height in [0.52, RAIL_HEIGHT - 0.045]:
		b.beam(a + Vector3.UP * height, z + Vector3.UP * height, 0.10, 0.09, RAIL)
	b.beam((a + z) * 0.5 + Vector3.UP * 0.08,
		(a + z) * 0.5 + Vector3.UP * RAIL_HEIGHT, 0.07, 0.07, RAIL)
	gate_body = b.solid_between(a + Vector3(0.0, 0.0, -0.05),
		z + Vector3(0.0, RAIL_HEIGHT, 0.05))
	gate_body.name = "GateBarrier"
	b.commit()


func _rail(b, a: Vector3, z: Vector3) -> void:
	for height in [0.52, RAIL_HEIGHT - 0.045]:
		b.beam(a + Vector3.UP * height, z + Vector3.UP * height, 0.10, 0.09, RAIL)
	var count := maxi(1, int(ceil(a.distance_to(z) / 1.5)))
	for i in count + 1:
		var p := a.lerp(z, float(i) / count)
		if _rail_posts.has(p):
			continue
		_rail_posts[p] = true
		b.box(p + Vector3(-0.05, 0.0, -0.05), p + Vector3(0.05, RAIL_HEIGHT, 0.05), RAIL)
	# The invisible barrier occupies the same edge and height as the visible rail.
	b.solid_between(a.min(z) + Vector3(-0.05, 0.0, -0.05),
		a.max(z) + Vector3(0.05, RAIL_HEIGHT, 0.05))


func _direction_marker(b) -> void:
	# A small recessed light arrow points along the berth's -X approach direction.
	# Its wider dim surround paints the immediate deck, rather than casting a light.
	for glow in [true, false]:
		var pad := 0.055 if glow else 0.0
		var y := DECK_Y + (0.002 if glow else 0.004)
		var col := Color("#5d4734") if glow else AMBER
		b.box(Vector3(-2.20, y, 2.44 - pad), Vector3(-0.9 + pad, y + 0.003, 2.56 + pad), col)
		b.prism_y(PackedVector2Array([
			Vector2(-2.8 - pad, -2.5), Vector2(-2.1 + pad, -2.15 + pad),
			Vector2(-2.1 + pad, -2.85 - pad)]), y, y + 0.003, col)


func _sign(b) -> void:
	# A single sign on the far boundary leaves the walking area unobstructed.
	for x in [-2.0, 3.0]:
		var lo := Vector3(x - 0.07, DECK_Y, 6.86)
		var hi := Vector3(x + 0.07, DECK_Y + 2.16, 7.0)
		b.box(lo, hi, RAIL)
		b.solid_between(lo, hi)
	var lo := Vector3(-2.10, DECK_Y + 1.42, 6.86)
	var hi := Vector3(3.10, DECK_Y + 2.16, 7.0)
	b.box(lo, hi, WALL)
	b.solid_between(lo, hi)
	# Painted warm falloff around the sign's illuminated lettering.
	for i in 12:
		var y0 := lerpf(DECK_Y + 1.46, DECK_Y + 2.12, float(i) / 12.0)
		var y1 := lerpf(DECK_Y + 1.46, DECK_Y + 2.12, float(i + 1) / 12.0)
		var weight := 1.0 - absf((float(i) + 0.5) / 6.0 - 1.0)
		b.box(Vector3(-1.98, y0, 6.855), Vector3(2.98, y1, 6.859),
			WALL.lerp(Color("#6d5136"), weight * 0.65))
	Letters.emit(b, "TESTSTEG / 01", Vector3(0.5, DECK_Y + 1.61, 6.85),
		Vector3.FORWARD, 0.33, HOT, {"depth": 0.006, "side": AMBER})


func _stone(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP if n.y < 0.0 else Color("#19272d")
	var lift := clampf((p.y - 3.35) / (DECK_Y - 3.35), 0.0, 1.0)
	var base := WALL if absf(n.z) > 0.5 else Color("#223238")
	return DEEP.lerp(base, 0.55 + lift * 0.45)
