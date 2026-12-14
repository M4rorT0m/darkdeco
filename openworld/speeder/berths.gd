extends Node3D
## Landable positions on the city's existing platforms, never invented floating pads.
## Generated berths come from the same layout that builds the visible deck meshes. The three
## hand-built entries use their installed building transforms and their source plans.
## A berth is on top of its deck, so docking rises over the existing railing before descending.
## Approach direction is unrestricted. Wide decks retain heading; narrow docks align only
## when the long hull would otherwise extend through an edge or leave no safe exit beside it.

const Plan = preload("res://openworld/plan.gd")
const Decks = preload("res://openworld/gen/emit_decks.gd")
const Kit = preload("res://openworld/gen/place_kit.gd")
const Store = preload("res://station/plan.gd")
const Casino = preload("res://tower/plan.gd")
const Press = preload("res://press/plan.gd")
const PressHall = preload("res://press/regions/hall.gd")
const Model = preload("res://speeder/model.gd")
const HOVER_HEIGHT := 0.72 * Model.SCALE
const HOME_ID := "meridian_plaza"
## --yard-start makes the Mail Yard's visitor pad the home (start and R reset).
const YARD_ID := "mailyard_pad"
const YARD_PAD := Vector2(480.0, -20.0)   ## = mailyard/plan.gd PAD_C (x, d)
const YARD_PAD_HALF := 14.0               ## a square inside the 40 m octagon
const YARD_PAD_UP := 0.5                  ## = mailyard/plan.gd PAD_H
const HULL_MIN_X := -2.95
const HULL_MAX_X := 3.65
const HULL_HALF_Z := 1.25
const EDGE_MARGIN := 0.35
const EXIT_SIDE := 2.15

signal rebuilt
var berths: Array[Dictionary] = []
var city: Node3D
var _poll := 0.0
var _fingerprint := ""
var _home_id := HOME_ID
var _atlas_height := 0.0
var original_pad: Dictionary = {}


func pair_at_meridian(atlas_height: float) -> void:
	_atlas_height = atlas_height
	_place_pair()


func _place_pair() -> void:
	original_pad.clear()
	var pad := by_id(HOME_ID)
	if _atlas_height <= 0.0 or pad.is_empty():
		return
	# Keep the original in its existing spot. The Atlas sits one bay over
	# on the same plaza, slightly angled to clear the bench on departure.
	original_pad = pad.duplicate()
	original_pad["ground"] = true
	var store := _building("store")
	var local := store.to_local(pad.position)
	local.x -= 6.7
	local.z -= 1.25
	pad.position = store.to_global(local)
	pad.position.y = float(pad.deck_y) + _atlas_height
	pad.heading = -0.36
	# Leave room between the driver and the Atlas's wider rear fairing.
	pad.exit_side = 3.16
	pad.exit = exit_points(pad, pad.heading)[0]


func setup(_world, _opts: Dictionary) -> void:
	add_to_group("speeder_berths")
	if _opts.has("yard-start"):
		_home_id = YARD_ID
	city = get_tree().get_first_node_in_group("openworld_city") as Node3D
	if city == null:
		return
	if not city.rebuilt.is_connected(rebuild):
		city.rebuilt.connect(rebuild)
	rebuild()


func _process(delta: float) -> void:
	# Building hot reload does not rebuild the generated city, but replaces its content node.
	# Follow that replacement too; missing/disabled buildings never leave phantom destinations.
	_poll += delta
	if _poll < 0.75 or not is_instance_valid(city):
		return
	_poll = 0.0
	if _building_fingerprint() != _fingerprint:
		rebuild()


func rebuild() -> void:
	berths.clear()
	if not is_instance_valid(city):
		return
	var store := _building("store")
	if store != null:
		var y := Store.store_y()
		# The broad forecourt at the head of THE BRIDGE's central opening. Off the main
		# entrance axis, clear of the bench at(-23,82), lanterns and kiosk in station/plan.gd.
		var point := store.to_global(Vector3(-18.0, y + HOVER_HEIGHT, 76.0))
		var normal := (store.global_basis * Vector3.BACK).normalized()
		var rectangle := _world_rect(store, Rect2(-Store.PLAZA_HX, Store.WALK_OUT,
			2.0 * Store.PLAZA_HX, Store.PLAZA_OUT - Store.WALK_OUT))
		_add(HOME_ID, "MERIDIAN · Vorplatz", point, 0.0, normal, rectangle, point.y - HOVER_HEIGHT,
			"station/regions/plaza.gd")
	var casino := _building("casino")
	if casino != null:
		var y := Casino.dock_y()
		var wall := Casino.HALF_SHAFT_A
		var point := casino.to_global(Vector3(wall + 6.5, y + HOVER_HEIGHT, 0.0))
		var rectangle := _world_rect(casino, Rect2(wall, -Casino.DOCK_W * 0.5,
			Casino.DOCK_OUT, Casino.DOCK_W))
		var normal := (casino.global_basis * Vector3.RIGHT).normalized()
		_add("casino_service", "CASINO · Ladesteg", point, casino.global_rotation.y, normal,
			rectangle, point.y - HOVER_HEIGHT, "tower/regions/dock.gd")
	var press := _building("press")
	if press != null:
		var y := Press.dock_y()
		# hall.gd's east dock starts at PF=HALF_HALL+PIER_OUT, not at the root wall.
		var wall := Press.HALF_HALL + PressHall.PIER_OUT
		var point := press.to_global(Vector3(wall + 5.5, y + HOVER_HEIGHT, 0.0))
		var rectangle := _world_rect(press, Rect2(wall, -Press.DOCK_W * 0.5,
			Press.DOCK_OUT, Press.DOCK_W))
		var normal := (press.global_basis * Vector3.RIGHT).normalized()
		_add("courier_service", "THE COURIER · Ladesteg", point, press.global_rotation.y, normal,
			rectangle, point.y - HOVER_HEIGHT, "press/regions/hall.gd")
	var yard := _building("mailyard")
	if yard != null:
		var y := Plan.layer_y(1) + YARD_PAD_UP   # the yard's deck is L2 (mailyard/plan.gd deck_y)
		var point := yard.to_global(Vector3(YARD_PAD.x, y + HOVER_HEIGHT, -YARD_PAD.y))
		var rectangle := _world_rect(yard, Rect2(YARD_PAD.x - YARD_PAD_HALF, -YARD_PAD.y - YARD_PAD_HALF,
			2.0 * YARD_PAD_HALF, 2.0 * YARD_PAD_HALF))
		var normal := (yard.global_basis * Vector3.BACK).normalized()
		# nose toward the HQ (north-north-west of the pad): forward = (-sin h, 0, -cos h)
		_add(YARD_ID, "MAIL YARD · Besucherplatz", point, yard.global_rotation.y + 0.38, normal, rectangle, point.y - HOVER_HEIGHT,
			"mailyard/regions/hq.gd")
	for dock: Dictionary in Decks.layout.get("docks", []):
		var rect: Rect2 = dock["rect"]  # generator plan uses (x, north-depth), world z=-depth
		var centre := rect.get_center()
		var y := float(dock["y"])
		var point := city.to_global(Vector3(centre.x, y + HOVER_HEIGHT, -centre.y))
		var world_rect := _world_rect(city, Rect2(rect.position.x, -rect.end.y, rect.size.x, rect.size.y))
		var face := int(dock["f"])
		var normal := (city.global_basis * Kit.odir(face)).normalized()
		var heading := PI / 2.0 if face <= 1 else 0.0
		heading += city.global_rotation.y
		var key: Vector2i = dock["key"]
		var lot := Plan.lot_name(key.x, key.y)
		var layer := int(dock["li"])
		_add("district_%s_L%d" % [lot, layer + 1], "%s · Ladesteg L%d" % [lot, layer + 1],
			point, heading, normal, world_rect, point.y - HOVER_HEIGHT, "openworld/gen/emit_decks.gd")
	_place_pair()
	_fingerprint = _building_fingerprint()
	print("[speeder berths] %d existing platforms registered" % berths.size())
	rebuilt.emit()


func home() -> Dictionary:
	var result := by_id(_home_id)
	if result.is_empty():
		result = by_id(HOME_ID)
	return result if not result.is_empty() else (berths[0] if not berths.is_empty() else {})


func by_id(id: String) -> Dictionary:
	for berth: Dictionary in berths:
		if String(berth["id"]) == id:
			return berth
	return {}


func nearest(at: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var distance := INF
	for berth: Dictionary in berths:
		var d := at.distance_squared_to(berth["position"])
		if d < distance:
			distance = d
			best = berth
	return best


func fit_heading(berth: Dictionary, incoming: float) -> float:
	if hull_fits(berth, incoming) and not exit_points(berth, incoming).is_empty():
		return incoming
	var parallel := float(berth["heading"])
	var opposite := wrapf(parallel + PI, -PI, PI)
	return parallel if absf(wrapf(parallel - incoming, -PI, PI)) <= absf(wrapf(opposite - incoming, -PI, PI)) else opposite


func hull_fits(berth: Dictionary, heading: float) -> bool:
	var rect: Rect2 = (berth["deck_rect"] as Rect2).grow(-EDGE_MARGIN)
	var origin: Vector3 = berth["position"]
	var basis := Basis(Vector3.UP, heading - PI / 2.0)
	for x in [HULL_MIN_X, HULL_MAX_X]:
		for z in [-HULL_HALF_Z, HULL_HALF_Z]:
			var p := origin + basis * Vector3(x, 0.0, z)
			if not rect.has_point(Vector2(p.x, p.z)):
				return false
	return true


func exit_points(berth: Dictionary, heading: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rect: Rect2 = (berth["deck_rect"] as Rect2).grow(-EDGE_MARGIN)
	var origin: Vector3 = berth["position"]
	var basis := Basis(Vector3.UP, heading - PI / 2.0)
	# Prefer the driver's side, then passenger side. Keep the candidate within the real deck.
	for side in [1.0, -1.0]:
		for distance in [float(berth.get("exit_side", EXIT_SIDE)), EXIT_SIDE if berth.has("exit_side") else 1.95]:
			var p := origin + basis * Vector3(1.17, 0.0, side * distance)
			p.y = float(berth["deck_y"])
			if rect.has_point(Vector2(p.x, p.z)):
				out.append(p)
	return out


func _add(id: String, label: String, point: Vector3, heading: float, normal: Vector3,
		deck_rect: Rect2, deck_y: float, source: String) -> void:
	var berth := {"id": id, "label": label, "position": point, "heading": heading,
		"normal": normal, "depart": normal * 10.0 + Vector3.UP * 4.0,
		"deck_rect": deck_rect, "deck_y": deck_y, "source": source}
	var exits := exit_points(berth, heading)
	if exits.is_empty():
		push_warning("[speeder berths] no supported exit at " + id)
		return
	berth["exit"] = exits[0]
	berths.append(berth)


func _building(bname: String) -> Node3D:
	var handbuilt := city.get_node_or_null("handbuilt")
	if handbuilt == null:
		return null
	return handbuilt.get_node_or_null(NodePath(bname)) as Node3D


func _building_fingerprint() -> String:
	var value := ""
	for bname in ["store", "casino", "press", "mailyard"]:
		var building := _building(bname)
		if building == null:
			value += bname + ":none;"
		else:
			var content = building.get("content")
			value += "%s:%s:%s;" % [bname, str(content.get_instance_id() if is_instance_valid(content) else 0), str(building.global_transform)]
	return value


static func _world_rect(node: Node3D, rectangle: Rect2) -> Rect2:
	var result := Rect2()
	var first := true
	for x in [rectangle.position.x, rectangle.end.x]:
		for z in [rectangle.position.y, rectangle.end.y]:
			var p := node.to_global(Vector3(x, 0.0, z))
			if first:
				result = Rect2(Vector2(p.x, p.z), Vector2.ZERO)
				first = false
			else:
				result = result.expand(Vector2(p.x, p.z))
	return result
