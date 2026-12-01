extends RefCounted
## Label3D lot names: flat on the facade just above every WALKWAY RUN (gen/emit_decks.gd layout:
## one per run, "D3" with the layer "L4" as a smaller second line; district lots "D3 Kreuzung" /
## "L4"), placed along the run clear of its stairs, doorways, lifts and shops; one flat on the roof
## (north up); plazas get one on the ground. All labels hang under one Node3D "labels" in the group
## "openworld_labels" (toggled elsewhere). Not fogged on purpose, but limited to 600 m with a fade
## so they never shine through distant haze. If two labels per run would exceed MAX_NODES, the
## two lines share one Label3D.

const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")
const PK = preload("res://openworld/gen/place_kit.gd")

const ABOVE_DECK := 9.0        # centre of the name line above the deck
const PROUD := 0.3
const SUB_DROP := 5.5          # second line (layer) below the name
const NAME_PX := 80
const SUB_PX := 44
const PIXEL := 0.09
const CHAR_W := 0.6            # rough glyph width in em
const MAX_NODES := 1000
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
	# collect first: [kind, text, sub, pos, basis]
	var walls: Array = []
	var flats: Array = []
	# the walkway runs of the deck layout (emitted just before the labels)
	var lay: Dictionary = EmitDecks.layout
	if lay.is_empty():
		lay = EmitDecks.plan_layout(ctx["specs"])
	var runs_by := {}
	for rn in lay["runs"]:
		var nm := String(rn["name"])
		if not runs_by.has(nm):
			runs_by[nm] = []
		runs_by[nm].append(rn)
	for spec: Dictionary in ctx["specs"]:
		if String(spec.get("type", "")) == "handbuilt":
			continue   # the hand-built lot brings its own signs
		var name: String = spec.get("name", "")
		var district: String = spec.get("district", "")
		var title := name if district == "" else "%s %s" % [name, district]
		if String(spec.get("type", "")) == "plaza" or (spec.get("solids", []) as Array).is_empty():
			var lot := Plan.lot_rect(int(spec["c"]), int(spec["r"]))
			var cc := lot.get_center()
			flats.append([name, district, Vector3(cc.x, Plan.ground_y() + PROUD, -cc.y)])
			continue
		var w := float(title.length()) * CHAR_W * NAME_PX * PIXEL
		for rn in runs_by.get(name, []):
			var y := float(rn["y"]) + ABOVE_DECK
			# keep off the shop front and the cantilever over the run too
			var extra: Array = []
			if not is_nan(float(rn["shop"])):
				extra.append(Vector2(float(rn["shop"]) - 7.0, float(rn["shop"]) + 3.0))
			if not (rn["canti"] as Array).is_empty():
				extra.append(Vector2(float(rn["canti"][0]), float(rn["canti"][1])))
			# ... and between the pier columns of the walkway above that stand on this one
			var cs: Array = EmitDecks.cols.get(EmitDecks.col_key(int(rn["f"]), float(rn["e"]), float(rn["y"])), [])
			for cv: Vector2 in cs:
				extra.append(Vector2(cv.x - cv.y - 0.3, cv.x + cv.y + 0.3))
			var t := EmitDecks.run_spot(rn, w, extra)
			if is_nan(t):
				t = EmitDecks.run_spot(rn, minf(w, 24.0), extra)
			if is_nan(t):
				t = (maxf(float(rn["a"]), float(rn["lo"])) + minf(float(rn["b"]), float(rn["hi"]))) * 0.5
			# on the OUTERMOST plane at the label's height (a stepped wall, a facade pier or, where
			# there is no room between them, a walkway column may stand out past the run's face
			# there), PROUD in front of it
			var out := _out_of(spec, int(rn["f"]), float(rn["e"]), t - w * 0.5, t + w * 0.5,
				float(rn["y"]) + ABOVE_DECK - SUB_DROP - 2.5, float(rn["y"]) + ABOVE_DECK + 3.5)
			for cv: Vector2 in cs:
				if absf(cv.x - t) < w * 0.5 + cv.y:
					out = maxf(out, PK.PIER_O)
			var e := float(rn["e"]) + out * (1.0 if int(rn["f"]) % 2 == 0 else -1.0)
			var pos: Vector3
			var rot := 0.0
			match int(rn["f"]):
				0:
					pos = Vector3(t, y, -e - PROUD)
					rot = PI
				1:
					pos = Vector3(t, y, -e + PROUD)
					rot = 0.0
				2:
					pos = Vector3(e + PROUD, y, -t)
					rot = PI * 0.5
				_:
					pos = Vector3(e - PROUD, y, -t)
					rot = -PI * 0.5
			walls.append([title, Plan.layer_label(int(rn["li"])), pos, rot])
		# roof: centre of the highest solid
		var top := Massing.top_of(spec)
		for s in spec["solids"]:
			if is_equal_approx(float(s["y1"]), top):
				var cx := (float(s["x0"]) + float(s["x1"])) * 0.5
				var cd := (float(s["d0"]) + float(s["d1"])) * 0.5
				flats.append([name, district, Vector3(cx, top + PROUD, -cd)])
				break
	var two := walls.size() * 2 + flats.size() * 2 <= MAX_NODES
	for it in walls:
		_wall(holder, it[0], it[1], it[2], it[3], two)
	for it in flats:
		_flat(holder, it[0], it[1], it[2])
	print("[labels] %d Label3D (%d facade spots, %s)" % [count, walls.size(), "two lines" if two else "one node per spot"])


## How far (m, >= 0) the spec's walls and facade piers stand out past plane e of face f within
## along-range t0..t1 and y0..y1 (only parts that start behind the plane: the wall, not a mass in
## front of the walkway).
static func _out_of(spec: Dictionary, f: int, e: float, t0: float, t1: float, y0: float, y1: float) -> float:
	var best := 0.0
	for s in spec["solids"]:
		if float(s["y1"]) <= y0 or float(s["y0"]) >= y1:
			continue
		var a0: float = float(s["x0"]) if f <= 1 else float(s["d0"])
		var a1: float = float(s["x1"]) if f <= 1 else float(s["d1"])
		if a1 <= t0 or a0 >= t1:
			continue
		var o: float
		var back: float
		match f:
			0:
				o = float(s["d1"]) - e
				back = float(s["d0"]) - e
			1:
				o = e - float(s["d0"])
				back = e - float(s["d1"])
			2:
				o = float(s["x1"]) - e
				back = float(s["x0"]) - e
			_:
				o = e - float(s["x0"])
				back = e - float(s["x1"])
		if back < 0.5:
			best = maxf(best, o)
	for p in DK.piers.get(Vector2i(int(spec["c"]), int(spec["r"])), []):
		if int(p[0]) != f or float(p[5]) <= y0 or float(p[4]) >= y1 or float(p[3]) <= t0 or float(p[2]) >= t1:
			continue
		var pl: float = float(p[1])
		best = maxf(best, (pl + float(p[6]) - e) if f % 2 == 0 else (e - (pl - float(p[6]))))
	return best


## Upright on a wall; rot_y turns the label's front (+z) to the face's outward normal.
static func _wall(holder: Node3D, title: String, sub: String, pos: Vector3, rot_y: float, two: bool) -> void:
	var basis := Basis(Vector3.UP, rot_y)
	if two:
		_label(holder, title, NAME_PX, pos, basis)
		_label(holder, sub, SUB_PX, pos + basis * Vector3(0, -SUB_DROP, 0), basis)
	else:
		_label(holder, title + "\n" + sub, NAME_PX, pos + Vector3(0, -SUB_DROP * 0.5, 0), basis)


## Lying flat, readable from above with north (-z) up.
static func _flat(holder: Node3D, name: String, district: String, pos: Vector3) -> void:
	var basis := Basis(Vector3.RIGHT, -PI * 0.5)
	_label(holder, name, 128, pos, basis)
	if district != "":
		# "below" the name on the page = further south = +z
		_label(holder, district, 64, pos + Vector3(0, 0, 9.0), basis)


static func _label(holder: Node3D, text: String, size: int, pos: Vector3, basis: Basis) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = PIXEL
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
