extends "res://speeder/camera.gd"
## The street plan and compass belong to the quarter, in all three play views.
const Navigation = preload("res://lantern/navigation.gd")
var navigation: Navigation


func setup(look, cfg, opts: Dictionary) -> void:
	super.setup(look, cfg, opts)
	if hud == null:
		return
	var grid := get_tree().get_first_node_in_group("lantern_grid") as Node3D
	if grid != null:
		grid.visible = hud.visible
		hud.visibility_changed.connect(func(): grid.visible = hud.visible)
	navigation = Navigation.new()
	hud.add_child(navigation)
	navigation.setup(get_parent().world)
	_connect_menu.call_deferred()
	_update_hud()


func _connect_menu() -> void:
	# main creates the menu after the camera. Release our pause and restore
	# the mouse before the menu takes ownership of them for a scene change.
	var menu: CanvasLayer = get_parent().menu
	menu.visibility_changed.connect(navigation.close_plan)


func _update_hud() -> void:
	super._update_hud()
	if navigation != null and hud.visible:
		var actor: Node3D = vehicle.pilot.walker if vehicle.is_walking() else vehicle
		navigation.track(actor.global_position, -camera.global_basis.z)
