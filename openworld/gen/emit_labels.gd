extends RefCounted
## Label3D lot names: flat on the four faces of every footprint, 12 m above each level's deck,
## and flat on the roof (north up); plazas get one label on the ground. All labels hang under one
## Node3D "labels" in the group "openworld_labels" (toggled elsewhere). Not fogged on purpose, but
## limited to 600 m with a fade so they never shine through distant haze.

const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")

const ABOVE_DECK := 12.0
const PROUD := 0.3
const SUB_DROP := 9.0          # second line (district) below the lot name
const COL := Color("#c6cfcf")

static var count := 0


static func emit(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var holder := Node3D.new()
	holder.name = "labels"
	holder.add_to_group("openworld_labels")
	holder.visible = bool(Plan.tune["labels"])
	root.add_child(holder)
	count = 0
	for spec: Dictionary in ctx["specs"]:
		var name: String = spec.get("name", "")
		var district: String = spec.get("district", "")
		if String(spec.get("type", "")) == "plaza" or (spec.get("solids", []) as Array).is_empty():
			var lot := Plan.lot_rect(int(spec["c"]), int(spec["r"]))
			var cc := lot.get_center()
			_flat(holder, name, district, Vector3(cc.x, Plan.level_y(0) + PROUD, -cc.y))
			continue
		# faces, one set per level
		for li in 3:
			var y := Plan.level_y(li) + ABOVE_DECK
			for fp: Rect2 in Massing.footprint_at(spec, y):
				var c := fp.get_center()
				_wall(holder, name, district, Vector3(c.x, y, -fp.position.y + PROUD), 0.0)        # south face
				_wall(holder, name, district, Vector3(c.x, y, -fp.end.y - PROUD), PI)             # north face
				_wall(holder, name, district, Vector3(fp.end.x + PROUD, y, -c.y), PI * 0.5)       # east face
				_wall(holder, name, district, Vector3(fp.position.x - PROUD, y, -c.y), -PI * 0.5) # west face
		# roof: centre of the highest solid
		var top := Massing.top_of(spec)
		for s in spec["solids"]:
			if is_equal_approx(float(s["y1"]), top):
				var cx := (float(s["x0"]) + float(s["x1"])) * 0.5
				var cd := (float(s["d0"]) + float(s["d1"])) * 0.5
				_flat(holder, name, district, Vector3(cx, top + PROUD, -cd))
				break
	print("[labels] %d Label3D" % count)


## Upright on a wall; rot_y turns the label's front (+z) to the face's outward normal.
static func _wall(holder: Node3D, name: String, district: String, pos: Vector3, rot_y: float) -> void:
	var basis := Basis(Vector3.UP, rot_y)
	_label(holder, name, 128, pos, basis)
	if district != "":
		_label(holder, district, 64, pos + basis * Vector3(0, -SUB_DROP, 0), basis)


## Lying flat, readable from above with north (-z) up.
static func _flat(holder: Node3D, name: String, district: String, pos: Vector3) -> void:
	var basis := Basis(Vector3.RIGHT, -PI * 0.5)
	_label(holder, name, 128, pos, basis)
	if district != "":
		# "below" the name on the page = further south = +z
		_label(holder, district, 64, pos + Vector3(0, 0, SUB_DROP), basis)


static func _label(holder: Node3D, text: String, size: int, pos: Vector3, basis: Basis) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.09
	l.outline_size = 8
	l.double_sided = false
	l.modulate = COL
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.visibility_range_end = 600.0
	l.visibility_range_end_margin = 100.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.transform = Transform3D(basis, pos)
	holder.add_child(l)
	count += 1
