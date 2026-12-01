extends Node3D
## Scale figures: static standing people (the game's rig, scripts/actors/person_rig.gd, about
## 1.84 m to the hat top) as 1.8 m references.
##   - two on the spawn bridge at the spawn layer, the same two on the top-layer bridge;
##   - one per district lot and district layer, on the deck band 2 m outside the south face of
##     the lot's footprint (moved along the face clear of stairs and lift shafts), facing south.
## Positions depend on the layer gap and the seed: rebuilt on the city's `rebuilt` signal.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const CFG := {"coat": "#16191c", "hat_on": true}
const DECK_OUT := 3.0   ## the decks are 4 m wide: stand in their outer half (stairs use the inner)

var world
var _holder: Node3D


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		return
	var city: Node = null
	if is_inside_tree():
		city = get_tree().get_first_node_in_group("openworld_city")
	if city != null and city.has_signal("rebuilt"):
		city.connect("rebuilt", place_figures)
	else:
		print("[figures] no openworld_city (in tree %s): placed once, not updated on rebuilds" % str(is_inside_tree()))
	place_figures()


func place_figures() -> void:
	if _holder != null:
		remove_child(_holder)
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "figures"
	add_child(_holder)
	var n := 0
	for f in _placements():
		_holder.add_child(_figure(f[0], f[1], n))
		n += 1
	print("[figures] %d scale figures (layer gap %d)" % [n, int(Plan.tune["layer_gap"])])


## [[feet position (world), yaw (rad, model faces +Z)], ...]
func _placements() -> Array:
	var out: Array = []
	var sx := Plan.SPAWN_X
	var sz := -Plan.SPAWN_D
	# spawn bridge at the spawn layer and the top layer: one facing south down the bridge, one
	# looking east along the canyon
	for li in [Plan.SPAWN_LAYER, Plan.LAYER_COUNT - 1]:
		var y := Plan.layer_y(li)
		out.append([Vector3(sx + 1.5, y, sz - 3.0), 0.0])
		out.append([Vector3(sx - 1.5, y, sz + 6.0), PI * 0.5])
	# district lots
	for spec in Massing.generate():
		var c: int = spec.get("c", -1)
		var r: int = spec.get("r", -1)
		if Plan.is_handbuilt(c, r):
			continue
		for li in Plan.district_layers(c, r):
			var y := Plan.layer_y(li)
			var fp := _main_footprint(spec, y + 1.0)
			var x: float
			var d: float
			if fp.size == Vector2.ZERO:
				fp = Plan.lot_rect(c, r).grow(-DECK_OUT * 2.0)
				x = fp.get_center().x
			else:
				x = Massing.free_spot(spec, fp, 1, y, y + 2.0, 1.0)
				if is_nan(x):
					x = fp.get_center().x
			d = fp.position.y - DECK_OUT   # south face = smallest d
			out.append([Vector3(x, y, -d), 0.0])   # faces +Z = south, away from the wall
	return out


## The largest footprint rectangle of the spec's solids at height y (zero rect if none).
static func _main_footprint(spec: Dictionary, y: float) -> Rect2:
	var best := Rect2()
	for rc in Massing.footprint_at(spec, y):
		if (rc as Rect2).get_area() > best.get_area():
			best = rc
	return best


func _figure(feet: Vector3, yaw: float, i: int) -> Node3D:
	var r: Node3D = PersonRig.new()
	r.name = "figure_%d" % i
	r.setup(world, CFG.duplicate())
	r.position = feet
	r.rotation.y = yaw
	return r
