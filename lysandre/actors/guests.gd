extends Node3D
## Use the same evening clothes, mocap and warm rim as the party at VALMONT.
const P = preload("res://lysandre/plan.gd")
const People = preload("res://valmont/actors/terrace_people.gd")

var baker


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	baker = People.Baker.new(world)
	var y := P.entry_y()
	_place(y, Vector3(0, y + 3, P.HOUSE_Z), [
		["man","behind", -5.15, 35, 0.21], ["man","behind", 5.15, 35, -0.21],
		["woman","stance", 3.85, 42, 1.23], ["man_b","stance", 4.98, 42.4, -1.88],
		["man","stride", -6.6, 47, -0.8], ["woman_b","stride_b", -7.35, 46.6, -0.8]])
	for i in 2:
		var x := -2.7 - 0.73 * i
		var path := PackedVector3Array([Vector3(x, y, 49), Vector3(x + 0.5, y, 34.4)])
		baker.walker(self, "man" if i == 0 else "woman", path, 0.53, Vector3(0.2, 0.28, -1).normalized(), 0.89, 0.1 + i * 0.06)
	y = P.garden_y()
	_place(y, Vector3(0, y + 3, 0), [
		["woman","stance", 5.5, 3, 1.26], ["man_b","stance", 6.8, 3.45, -1.82],
		["man_bare","behind", -6.7, -1, 1.4], ["woman_b","stance", -6.8, -1.98, 0.28]])
	y = P.layer_y(1)
	_place(y, Vector3(0, y + 2.5, 46.5), [
		["man_bare","stance", -1.6, 48.5, 0.7], ["man","stride", 1.2, 50.1, -2.2]])
	baker.commit(self)
	baker.apply_keys_deferred(self)
	set_notify_transform(true)


func _place(y: float, light: Vector3, group: Array) -> void:
	for guest in group:
		var feet := Vector3(guest[2], y, guest[3])
		var key := (light - feet - Vector3.UP * 1.4).normalized()
		baker.add(guest[0], guest[1], feet, guest[4], People.SCALE[guest[0]], key, 0.92)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and baker != null:
		baker._apply_keys(self)
