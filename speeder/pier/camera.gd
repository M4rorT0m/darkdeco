extends "res://speeder/camera.gd"
## Hold B to inspect the two intakes under power. Keep normal mouse steering,
## free look and the selected V view intact when returning to the chase camera.

func _front_view() -> bool:
	return is_instance_valid(vehicle) and not vehicle.is_walking() and not free_look \
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_B)


func is_cockpit_view() -> bool:
	return not _front_view() and super.is_cockpit_view()


func _update_hud() -> void:
	super._update_hud()
	if _front_view() and is_instance_valid(hud):
		hud.waypoint(Vector2.ZERO, "", false)


func _update_view(delta: float, snap := false) -> void:
	super._update_view(delta, snap)
	if not _front_view():
		return
	var frame: Transform3D = vehicle.assembly.global_transform
	var target := frame * Vector3(-3.1, 0.67, 0.0)
	var desired := frame * Vector3(-7.65, 1.60, 0.0)
	var eye := _clear_camera(target, desired)
	if eye.distance_to(target) < 2.0:
		return
	camera.global_position = eye
	camera.global_basis = frame.basis * Basis(Vector3.UP, -PI / 2.0)
	var offset := camera.to_local(target)
	camera.frustum_offset = Vector2(offset.x, offset.y) * camera.near / -offset.z
