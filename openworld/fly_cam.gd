extends Node
## MINIMAL free-fly camera rig for the open world (package 0; the "Camera" package replaces it).
## Mouse looks (captured), W A S D move, Q / E down / up, Shift x3, Tab toggles mouse capture.
## Starts at eye height on the mid level at the origin, looking east along the main canyon.
## In shot mode it only sets the start pose.

const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://openworld/plan.gd")

const SPEED := 30.0
const FAST := 3.0
const SENS := 0.0022

var look
var camera: Camera3D
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0


func setup(p_look, _cfg, _opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 55.0
	camera.frustum_offset = Vector2.ZERO
	pos = Vector3(0.0, Plan.EYE, 0.0)
	yaw = -PI * 0.5   # forward = +x (east)
	pitch = 0.0
	_apply()
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if camera == null or Sim.shot_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB:
		var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if cap else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * SENS
		pitch = clampf(pitch - event.relative.y * SENS, -1.55, 1.55)


func _process(delta: float) -> void:
	if camera == null or Sim.shot_mode:
		return
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move -= basis.z
	if Input.is_physical_key_pressed(KEY_S): move += basis.z
	if Input.is_physical_key_pressed(KEY_A): move -= basis.x
	if Input.is_physical_key_pressed(KEY_D): move += basis.x
	if Input.is_physical_key_pressed(KEY_E): move += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q): move -= Vector3.UP
	var speed: float = SPEED * (FAST if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	if move.length() > 0.01:
		pos += move.normalized() * speed * delta
	_apply()


func _apply() -> void:
	camera.global_position = pos
	camera.rotation = Vector3(pitch, yaw, 0.0)
