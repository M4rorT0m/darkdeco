extends Node3D
## The nose of each car faces the retractable rail along the negative-Z edge.
const Letters = preload("res://press/letters.gd")
const Session = preload("res://speeder/variants/session.gd")
const Y := 5.0
const SPACING := 6.6
const HALF_WIDTH := 10.8
const FRONT := -8.0
const BACK := 6.5
const RAIL_H := 1.10
const SIGN_Y := Y + 5.9
const POST := 0.08
const RAIL_Z := FRONT + POST
const GATE_TIME := 0.30
const STONE := Color("#1e2c32")
const DEEP := Color("#10181d")
const RAIL := Color("#111c23")
const SILVER := Color("#59747b")
const AMBER := Color("#f6c27a")

# A single reload request is consumed when the new pier is built. Returning
# from a different scene always respects the original command-line selection.
static var _next_fleet := -1
var fleet := false
var half_width := HALF_WIDTH
var back := BACK
var extra_bays := {}  # workshop index -> X, shared by signs and parking
var _gate := Node3D.new()
var _departing := false
var _amount := 0.0


func setup(world, opts: Dictionary) -> void:
	add_to_group("test_pier_deck")
	fleet = opts.has("pier-fleet") if _next_fleet < 0 else _next_fleet == 1
	_next_fleet = -1
	if fleet:
		var count := Session.IDS.size() - 3
		var per_side := ceili(count * 0.5)
		half_width += per_side * SPACING
		back = 8.0
		for i in count:
			var side := 1.0 if i < per_side else -1.0
			extra_bays[3 + i] = side * (2 + i % per_side) * SPACING
	var b = world.new_builder(self, "test_pier")
	b.light = 0.0
	b.fog = 0.0
	# The slab conceals the whole height of the sliding barrier.
	_block(b, Vector3(-half_width, Y - 1.17, FRONT), Vector3(half_width, Y, back),
		{"all": STONE, "top": "#192a31", "bottom": DEEP, "vmul": [Y - 1.17, Y, 0.55, 1.08]})
	_block(b, Vector3(-half_width + 0.55, Y - 1.52, FRONT + 0.55),
		Vector3(half_width - 0.55, Y - 1.16, back - 0.55), DEEP)
	b.box(Vector3(-half_width, Y - 0.15, FRONT - 0.012), Vector3(half_width, Y - 0.10, FRONT), SILVER)
	_gantry(b)
	_bay(b, SPACING, "VELOUR")
	_bay(b, 0.0, "ATLAS")
	_bay(b, -SPACING, "SPEEDSTER")
	for i in extra_bays:
		_bay(b, extra_bays[i], Session.IDS[i].to_upper())

	# Walk three sides from corner to corner. The two fixed end posts are
	# also the jambs for the flight barrier, which needs no second posts.
	var a := Vector3(-half_width + POST * 0.5, Y, RAIL_Z)
	var c := Vector3(-a.x, Y, a.z)
	var corners := PackedVector3Array([a, Vector3(a.x, Y, back - POST * 0.5),
		Vector3(c.x, Y, back - POST * 0.5), c])
	for i in corners.size() - 1:
		_rail(b, corners[i], corners[i + 1])
	for p in [a, c]:
		b.post(p, RAIL_H, POST, RAIL)
	b.commit()

	_gate.name = "LaunchRail"
	add_child(_gate)
	var moving = world.new_builder(_gate, "launch_rail")
	moving.light = 0.0
	moving.fog = 0.0
	_rail(moving, a, c)
	moving.commit()
	set_physics_process(false)
	if opts.has("inside-check"):
		load("res://tower/regions/env.gd")._inside_check(self)


func toggle_fleet() -> void:
	if _next_fleet < 0:
		_next_fleet = int(not fleet)
		get_tree().reload_current_scene.call_deferred()


func set_departing(active: bool) -> void:
	if _departing != active:
		_departing = active
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	var target := 1.0 if _departing else 0.0
	_amount = move_toward(_amount, target, delta / GATE_TIME)
	# The collider is a child of the rail so it follows its actual height.
	_gate.position.y = -(RAIL_H + 0.025) * smoothstep(0.0, 1.0, _amount)
	if _amount == target:
		set_physics_process(false)


func _block(b, lo: Vector3, hi: Vector3, shade) -> void:
	b.box(lo, hi, shade)
	_barrier(b, lo, hi)


func _barrier(b, lo: Vector3, hi: Vector3) -> void:
	var body: StaticBody3D = b.solid_between(lo, hi)
	body.collision_layer = 8
	body.collision_mask = 0


func _rail(b, a: Vector3, c: Vector3) -> void:
	var top := Vector3.UP * (RAIL_H - 0.035)
	var mid := Vector3.UP * (RAIL_H * 0.48)
	b.beam(a + top, c + top, POST, 0.07, {"all": RAIL, "top": "#3e545d"})
	b.beam(a + mid, c + mid, 0.048, 0.04, RAIL)
	var count := ceili(a.distance_to(c) / 1.80)
	for i in range(1, count):
		b.post(a.lerp(c, float(i) / count), RAIL_H - 0.035, POST * 0.76, RAIL)
	var half := Vector3(POST, 0, POST) * 0.5
	_barrier(b, a.min(c) - half, a.max(c) + half + Vector3.UP * RAIL_H)


func _gantry(b) -> void:
	# Only the rear corners carry the nameplates. The space in between
	# remains clear for the chase camera when boarding and launching.
	for side: float in [-1.0, 1.0]:
		var px := (half_width - 0.22) * side
		_block(b, Vector3(px - 0.22, Y, back - 0.43), Vector3(px + 0.22, SIGN_Y + 1.0, back),
			{"all": STONE, "top": DEEP, "vmul": [Y, SIGN_Y + 1.0, 0.70, 1.35]})
		_block(b, Vector3(px - 0.105, Y, back - 0.49), Vector3(px + 0.105, SIGN_Y + 1.12, back - 0.10),
			{"all": "#304650", "top": DEEP, "vmul": [Y, SIGN_Y + 1.12, 0.52, 1.36]})
	_block(b, Vector3(-half_width + 0.30, SIGN_Y + 0.26, back - 0.12),
		Vector3(half_width - 0.30, SIGN_Y + 0.64, back - 0.018), RAIL)


func _bay(b, x: float, title: String) -> void:
	# Broken corner stripes leave a clear strip across the doors.
	# The flight cylinder extends equally far either way from the roll pivot,
	# even on the short-nose bus with most of its body behind the driver.
	var half_length := 5.70 if fleet else 4.36
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var corner := Vector3(x + side * 2.25, Y + 0.003, 0.4 + end * half_length)
			var along := Vector3(-side, 0, 0)
			var inward := Vector3(0, 0, -end)
			var p := corner + along * 0.35
			var q := corner + inward * 0.35
			var overlap := (q - p).normalized() * 0.014
			b.beam(corner + along * 1.47, p - along * 0.014, 0.065, 0.008, SILVER)
			b.beam(p - overlap, q + overlap, 0.065, 0.008, SILVER)
			b.beam(q - inward * 0.014, corner + inward * 1.8, 0.065, 0.008, SILVER)

	# A narrow warm strip in the break between the forward markings.
	var centre := Vector3(x, Y + 0.004, 0.4 - half_length)
	var spill := Color("#d08e4d", 0.30)
	var edge := Color("#d08e4d", 0.0)
	for direction: float in [-1.0, 1.0]:
		var end := centre + Vector3(0, 0, direction * 0.24)
		b.overlay_poly(PackedVector3Array([centre - Vector3.RIGHT * 0.46, centre + Vector3.RIGHT * 0.46,
			end + Vector3.RIGHT * 0.63, end - Vector3.RIGHT * 0.63]), [spill, spill, edge, edge])
	b.box(centre - Vector3(0.43, 0.006, 0.05), centre + Vector3(0.43, 0.006, 0.05), AMBER)

	var y := SIGN_Y
	var z := back - 0.19
	var h := 0.52
	var style := {"track": 0.27, "depth": 0.012, "side": "#ae7844"}
	var half := Letters.width(title, h, style) * 0.5 + 0.30
	_block(b, Vector3(x - half, y, z - 0.03), Vector3(x + half, y + 0.90, back), DEEP)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var start := Vector3(x + side * half, y + 0.60 - i * 0.15, z + 0.025)
			b.beam(start, start + Vector3(side * (0.72 - i * 0.15), 0, 0), 0.075, 0.06, SILVER)
	# A soft painted band behind the raised capitals.
	for i in 8:
		var bottom := y + 0.05 + i * 0.10
		b.box(Vector3(x - half + 0.04, bottom, z - 0.036),
			Vector3(x + half - 0.04, bottom + 0.10, z - 0.03), _sign_light)
	Letters.emit(b, title, Vector3(x, y + (0.9 - h) * 0.5, z - 0.036), Vector3.FORWARD, h, AMBER, style)


func _sign_light(p: Vector3, _n: Vector3) -> Color:
	var falloff := 1.0 - smoothstep(0.0, 0.4, absf(p.y - (SIGN_Y + 0.45)))
	return STONE.lerp(Color("#554332"), falloff)
