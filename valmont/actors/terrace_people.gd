extends Node3D
## THE PARTY on VALMONT's terraces (valmont/plan.gd, part "life"): guests from the game's own rig
## (scripts/actors/person_rig.gd) on the grand terrace's court (L4: round the fountain and under
## the two colonnades), block B's side balconies (L5), the upper terrace (L6), the gargoyle ledge
## (L7) and the roof (L8), where THE HOST stands alone at the south parapet. Positions come
## from the plan only: Plan.terraces() (the south strip is the party floor), Plan.glass_foot()
## (the lit glass behind the guests, with a free 3 m lane in front of it), the keep-outs round
## Plan.terrace_lamps(), Plan.SEARCHLIGHTS, FURNITURE_EDGE / FURNITURE_WALL, and any furniture
## constants the other parts add (ENTRY_PYLONS, GRAND_FURNITURE, UPPER_FURNITURE). A seeded
## RandomNumberGenerator places loose groups, so every run gives the same party.
##
## WHAT MOVES: standing guests are posed once and BAKED (below); two or three couples dance on
## each big terrace (a baked couple turning slowly on the spot, Sim.t), and a few strollers walk
## short promenades (scripts/actors/npc_walker.gd with the rig's mocap gait). Nothing else runs
## per frame.
##
## COST: one live rig is ~30 nodes and ~16 draw calls (one mesh per joint) and re-lofts its coat
## skirt on every pose call. So every STANDING guest is posed with the rig, its meshes read back
## and merged (vertex positions, normals, colours, the rig's paint normals) into one mesh per
## light group: a whole terrace is a handful of MeshInstance3D with no per-frame work. Each
## (look, pose) pair is built with the rig only once and copied for every guest wearing it.
##
## LIGHT: the rig's painted two-tone light (detail 1, shaders/deco_person.gdshader) as a warm RIM
## from the lit glass behind the guests: a high terminator, the lit tone warmed, the rest a dark
## silhouette. The key is per guest (toward the nearest point of its glass), grouped into bins so
## guests share materials. key_dir is a WORLD direction: the keys are kept in this node's frame
## and turned by its global basis once it is in the tree (the open world turns the building).
## Everything is placed in this node's local frame (x, y, z = -d), as the plan gives it.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://valmont/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const NpcWalker = preload("res://scripts/actors/npc_walker.gd")
const Sim = preload("res://scripts/sim.gd")

const SEED := 1927

## The looks: dark evening clothes, faceless. "woman" is the rig's coat with the trousers in the
## dress colour (wide legs: the skirt reads to the floor), hat off (as tower/actors/terrace_people.gd).
const LOOKS := {
	"man": {"coat": "#15181b", "hat": "#101112", "skin": "#2a2522", "hand": "#2a2522", "hair": "#0e0c0b",
		"trousers": "#121417", "shoes": "#0c0b0a", "hat_on": true, "detail": 1},
	"man_b": {"coat": "#1b1f22", "hat": "#131416", "skin": "#2e2824", "hand": "#2e2824", "hair": "#0e0c0b",
		"trousers": "#15181b", "shoes": "#0c0b0a", "hat_on": true, "detail": 1, "torso_w": 1.07, "torso_f": 1.1},
	"man_bare": {"coat": "#14171a", "skin": "#2c2622", "hand": "#2c2622", "hair": "#0d0b0a",
		"trousers": "#111316", "shoes": "#0c0b0a", "hat_on": false, "detail": 1, "hair_y": 0.1},
	"woman": {"coat": "#161619", "trousers": "#161619", "shoes": "#0c0b0a", "skin": "#3a312c", "hand": "#3a312c",
		"hair": "#0d0a09", "hat_on": false, "legs_w": 1.0, "torso_w": 0.86, "torso_f": 0.92,
		"hem_front": 0.24, "hem_back": 0.26, "hem_side": 0.27, "detail": 1},
	"woman_b": {"coat": "#121619", "trousers": "#121619", "shoes": "#0c0b0a", "skin": "#362e29", "hand": "#362e29",
		"hair": "#0b0908", "hat_on": false, "legs_w": 1.0, "torso_w": 0.84, "torso_f": 0.9,
		"hem_front": 0.25, "hem_back": 0.28, "hem_side": 0.28, "detail": 1, "hair_y": 0.09},
}
const SCALE := {"man": 1.0, "man_b": 1.02, "man_bare": 0.99, "woman": 0.93, "woman_b": 0.95}
const MEN := ["man", "man", "man_b", "man_bare"]
const WOMEN := ["woman", "woman_b"]

## the rim: lit tone = colour x lit_mul + lit_add (lerped in by the light at the guest), shadow
## tone = colour x SHADOW_MUL; RIM_EDGE = the terminator (high = a thin rim)
const RIM_EDGE := 0.7
const RIM_MUL := Vector3(1.75, 1.4, 1.06)
const RIM_ADD := Vector3(0.19, 0.095, 0.022)
const SHADOW_MUL := Vector3(0.84, 0.86, 0.88)
const RIM_MIN := 0.12

const R_FIG := 0.33            ## a guest's footprint radius
const GAP := 0.72              ## the least distance between two guests' feet
const LANE := 1.5              ## half the free lane in front of the glass (the plan's 3 m)
const LAMP_CLEAR := 1.5
const LIGHT_CLEAR := 3.0       ## round each searchlight
const HOST_BACK := 2.4         ## the host's feet in from the roof parapet's inner face

var world
var baker
var dancers: Array = []        ## [node, centre, phase, turn rate (rad/s)]
var occupied: Array = []       ## Vector3(x, d, r): feet discs and reserved paths
var rng := RandomNumberGenerator.new()
var counts := {}


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		set_process(false)
		return
	var t0 := Time.get_ticks_msec()
	rng.seed = SEED
	baker = Baker.new(world)
	if opts.has("life-lineup"):
		_lineup()
	else:
		_grand()
		_upper()
		_ledge()
		_roof()
	var crowd := Node3D.new()
	crowd.name = "crowd"
	add_child(crowd)
	baker.commit(crowd)
	baker.apply_keys_deferred(self)
	set_notify_transform(true)
	set_process(not dancers.is_empty())
	print("[terrace_people] %s; %d baked guests in %d meshes (%d verts), %d dancing couples, %d walkers, %d rig builds, %d ms"
		% [str(counts), baker.n_figs, baker.groups.size(), baker.n_verts, dancers.size(), baker.n_walkers, baker.cache.size(), Time.get_ticks_msec() - t0])


## The building turned (the open world's installer, also at run time): the world-space key
## directions follow.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and baker != null:
		baker._apply_keys(self)


func _process(_delta: float) -> void:
	for dn in dancers:
		var node: Node3D = dn[0]
		var c: Vector3 = dn[1]
		var ph: float = dn[2]
		var w: float = dn[3]
		var t: float = Sim.t
		node.rotation.y = ph + w * t
		# a slow drift round a small circle: the couple waltzes on the spot
		var a: float = ph + 0.35 * w * t
		node.position = c + Vector3(cos(a), 0.0, sin(a)) * 0.3


# =================================================================================================
# The places
# =================================================================================================

## Grand terrace (L4): the big crowd in front of the ballroom glass.
func _grand() -> void:
	occupied = []          # each place has its own floor
	var s := strip("grand")
	var n0: int = baker.n_figs
	var cm := plan_constants()
	var fo: Array = cm.get("GRAND_FOUNTAIN", [0.0, -41.0, 7.0])
	var fc := Vector2(float(fo[0]), float(fo[1]))
	var fr: float = float(fo[2]) + 1.0
	# one couple dancing in front of the ballroom glass, four round the fountain
	_dancers("grand", s, Vector2(-5.2, s["d1"] - 1.6))
	for a in [0.35, 1.25, 2.05, 2.85]:
		_dancers("grand", s, fc + Vector2(cos(a * PI * 0.5 + 0.4), sin(a * PI * 0.5 + 0.4)) * (fr + 3.6))
	# a loose ring of onlookers round the fountain's rim, facing the water
	_ring("grand", s, fc, fr + 0.6, 16)
	# a stream of guests on the axis between the fountain and the ballroom doors (the lane free)
	_stream("grand", s, fc.y + fr + 1.5, float(s["d1"]) - 0.5, 10)
	# leaners at the parapet, midway between the lamps, looking out over the city
	_leaners("grand", s, range(Plan.terrace_lamps("grand").size() - 1), 0.85)
	# strollers: a couple on each half of the party floor (the side and north strips are roofs now)
	_stroll_couple("grand", s, [Vector2(-33.0, s["d0"] + 1.4), Vector2(-14.0, s["d0"] + 1.4)], 0.2)
	_stroll_couple("grand", s, [Vector2(31.0, s["d0"] + 1.4), Vector2(14.0, s["d0"] + 1.4)], 0.65)
	# in the ballroom arch's opening, right against the glass: a few guests as sharp silhouettes
	_alcoves("grand")
	# big talking clusters over the court's middle
	_groups("grand", s, 26, 34.0, 1.2, [3, 3, 4, 4, 5, 5, 6, 2])
	counts["grand"] = baker.n_figs - n0
	# the colonnades: guests under the lit ceilings
	var n1: int = baker.n_figs
	for c in cm.get("FP_COLONNADES", []):
		_colonnade(c, cm.get("COURT_COLUMNS", []), 10)
	counts["colonnades"] = baker.n_figs - n1
	var n2: int = baker.n_figs
	for bal in Plan.side_balconies():
		_balcony(bal)
	counts["balconies"] = baker.n_figs - n2


## Guests on a side balcony of block B (Plan.side_balconies(): [x0, x1, d0, d1, y] free floor),
## lit from the door slot in block B's face behind them (x = the face, d = the balcony's middle);
## the door's 3 m lane left free.
func _balcony(r: Array) -> void:
	var x0: float = float(r[0])
	var x1: float = float(r[1])
	var d0: float = float(r[2])
	var d1: float = float(r[3])
	var y: float = float(r[4])
	var east: bool = x0 > 0.0
	var wall_x: float = x0 if east else x1          # block B's face, the door in it
	var out: float = 1.0 if east else -1.0
	var dc: float = 0.5 * (d0 + d1)
	var door := Vector3(wall_x, y + 2.5, -dc)
	var xm: float = wall_x + out * minf(1.9, 0.5 * (x1 - x0))
	var spots: Array = []
	for side in [-1.0, 1.0]:
		var c := Vector2(xm, dc + side * rng.randf_range(3.6, 5.0))
		spots.append([c + Vector2(0.0, -0.32), c + Vector2(0.15 * out, 0.32)])
	spots.append([Vector2(wall_x + out * (x1 - x0 - 0.9), dc + 2.6)])     # one alone at the rail, looking out
	for grp in spots:
		for i in grp.size():
			var p: Vector2 = grp[i]
			if p.y < d0 + R_FIG or p.y > d1 - R_FIG or absf(p.y - dc) < LANE + R_FIG:
				continue
			var feet := Vector3(p.x, y, -p.y)
			var key := (door - (feet + Vector3(0, 1.35, 0))).normalized()
			var amount: float = clampf(1.0 / (1.0 + pow(Vector2(door.x - feet.x, door.z - feet.z).length() / 6.0, 2.0)), RIM_MIN, 1.0)
			var woman: bool = i == 1
			var look: String = WOMEN[rng.randi() % 2] if woman else MEN[rng.randi() % MEN.size()]
			var yaw: float
			if grp.size() == 1:
				yaw = _face(p, p + Vector2(out, 0.0))
			else:
				yaw = _face(p, grp[1 - i])
			_put_lit("grand", look, "glass" if woman else _pick_pose(false), feet, yaw, key, amount)


## Onlookers in a loose ring of radius r round c, facing it (the lane left free).
func _ring(place: String, s: Dictionary, c: Vector2, r: float, n: int) -> void:
	for i in n:
		var a: float = TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(n)
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r + rng.randf_range(0.0, 1.3))
		if not free_at(place, s, p, R_FIG, true) or p.y < float(s["d0"]):
			continue
		var woman := rng.randf() < 0.5
		var look: String = WOMEN[rng.randi() % 2] if woman else MEN[rng.randi() % MEN.size()]
		_put(place, look, "glass" if rng.randf() < 0.35 else _pick_pose(woman), p, _face(p, c) + rng.randf_range(-0.35, 0.35))


## Guests coming and going on the axis between d_a and d_b, just outside the free lane: posed
## mid-step, toward the doors or back to the court, in twos and alone.
func _stream(place: String, s: Dictionary, d_a: float, d_b: float, n: int) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < 200:
		tries += 1
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector2(side * (LANE + R_FIG + 0.15 + rng.randf() * 2.2), rng.randf_range(d_a, d_b))
		if not free_at(place, s, p, GAP - R_FIG):
			continue
		var north: bool = rng.randf() < 0.6
		var yaw: float = PI if north else 0.0
		var look: String = WOMEN[rng.randi() % 2] if rng.randf() < 0.5 else MEN[rng.randi() % MEN.size()]
		_put(place, look, "stride" if rng.randf() < 0.5 else "stride_b", p, yaw + rng.randf_range(-0.15, 0.15))
		placed += 1
		var q := p + Vector2(side * 0.62, rng.randf_range(-0.15, 0.15))
		if placed < n and rng.randf() < 0.5 and free_at(place, s, q, GAP - R_FIG):
			_put(place, MEN[rng.randi() % MEN.size()] if look.begins_with("woman") else WOMEN[rng.randi() % 2], "stride_b" if rng.randf() < 0.5 else "stride", q, yaw + rng.randf_range(-0.15, 0.15))
			placed += 1


## Guests under one colonnade rect [x0, x1, d0, d1] (the court part's): small groups between the
## columns, a few standing back to a column; lit from the glowing ceiling above (key upward).
## columns: the plan's COURT_COLUMNS foot rectangles [x0, x1, d0, d1] when it has them.
func _colonnade(c: Array, columns: Array, n: int) -> void:
	var e: float = Plan.PARAPET_T + Plan.FURNITURE_EDGE
	var o: Array = Plan.FP_PODIUM
	var x0: float = maxf(float(c[0]), float(o[0]) + e)
	var x1: float = minf(float(c[1]), float(o[1]) - e)
	var d0: float = maxf(float(c[2]), float(o[2]) + e)
	var d1: float = float(c[3]) - 0.6
	var cx: float = 0.5 * (x0 + x1)
	var y: float = Plan.grand_y()
	var mine: Array = []
	for col in columns:
		if col is Array and col.size() >= 4 and float(col[1]) > float(c[0]) and float(col[0]) < float(c[1]) and float(col[3]) > float(c[2]) and float(col[2]) < float(c[3]):
			mine.append(col)
	var ok := func(p: Vector2) -> bool:
		if p.x < x0 + R_FIG or p.x > x1 - R_FIG or p.y < d0 + R_FIG or p.y > d1 - R_FIG:
			return false
		for col in mine:
			if p.x > float(col[0]) - 0.35 - R_FIG and p.x < float(col[1]) + 0.35 + R_FIG and p.y > float(col[2]) - 0.35 - R_FIG and p.y < float(col[3]) + 0.35 + R_FIG:
				return false
		for oc in occupied:
			if p.distance_to(Vector2(oc.x, oc.y)) < oc.z + GAP - R_FIG:
				return false
		return true
	var placed := 0
	# two guests standing back to a column, looking into the hall
	var leaned := 0
	for col in mine:
		if leaned >= 2 or rng.randf() < 0.6:
			continue
		var cc := Vector2(0.5 * (float(col[0]) + float(col[1])), 0.5 * (float(col[2]) + float(col[3])))
		var toward: float = signf(cx - cc.x)
		var p := Vector2((float(col[1]) + 0.4 if toward > 0.0 else float(col[0]) - 0.4), cc.y)
		if ok.call(p):
			_put_lit("grand", MEN[rng.randi() % MEN.size()], "behind", Vector3(p.x, y, -p.y), _face(p, p + Vector2(toward, 0.0)), Vector3(-toward * 0.25, 1.0, 0.1).normalized(), 0.7)
			_reserve(p, GAP - R_FIG)
			leaned += 1
			placed += 1
	var tries := 0
	while placed < n and tries < 300:
		tries += 1
		var k: int = [1, 2, 2, 3, 3][rng.randi() % 5]
		var g := Vector2(rng.randf_range(x0, x1), rng.randf_range(d0, d1))
		var r: float = 0.0 if k == 1 else (0.36 if k == 2 else 0.6)
		var pts: Array = []
		var a0: float = rng.randf() * TAU
		var good := true
		for i in k:
			var p: Vector2 = g + Vector2(cos(a0 + TAU * i / k), sin(a0 + TAU * i / k)) * r
			if not ok.call(p):
				good = false
			for q in pts:
				if p.distance_to(q) < GAP:
					good = false
			pts.append(p)
		if not good:
			continue
		for i in k:
			var p: Vector2 = pts[i]
			var woman := rng.randf() < 0.5
			var look: String = WOMEN[rng.randi() % 2] if woman else MEN[rng.randi() % MEN.size()]
			var yaw: float = _face(p, g) if k > 1 else rng.randf() * TAU
			# light from the ceiling: straight down onto them, a little toward the hall's middle
			var key := Vector3((cx - p.x) * 0.04, 1.0, 0.0).normalized()
			_put_lit("grand", look, _pick_pose(woman), Vector3(p.x, y, -p.y), yaw, key, 0.75)
			_reserve(p, GAP - R_FIG)
		placed += k


## A baked guest with an explicit key light (this node's frame) and amount.
func _put_lit(_place: String, look: String, pose: String, feet: Vector3, yaw: float, key: Vector3, amount: float) -> void:
	baker.add(look, pose, feet, yaw, float(SCALE[look]), key, amount)


func _upper() -> void:
	occupied = []          # each place has its own floor
	var s := strip("upper")
	var n0: int = baker.n_figs
	_dancers("upper", s, Vector2(5.6, s["d1"] - 1.4))
	_leaners("upper", s, [0, 3], 0.8)
	var side: Array = side_walks("upper")
	_stroller("upper", s, [Vector2(side[1][4], -4.0), Vector2(side[1][4], 26.0)], 0.45, "man_b")
	_alcoves("upper")
	_groups("upper", s, 5, 26.0, 1.0)
	counts["upper"] = baker.n_figs - n0


func _ledge() -> void:
	occupied = []          # each place has its own floor
	var s := strip("ledge")
	# the gargoyles' necks take about 3 m of each corner
	s["x0"] = float(s["x0"]) + 3.0
	s["x1"] = float(s["x1"]) - 3.0
	var n0: int = baker.n_figs
	_leaners("ledge", s, [0, 2], 1.0)
	_groups("ledge", s, 2, 20.0, 1.0, [2, 1])
	counts["ledge"] = baker.n_figs - n0


## The roof: THE HOST alone at the middle of the south parapet, looking out over his city, the
## lit pavilion behind him; nobody else on the south strip. A couple on the west walk, beside the
## pavilion's west glass.
func _roof() -> void:
	occupied = []          # each place has its own floor
	var s := strip("roof")
	var hx := 0.0
	for l in lamps_of("roof"):
		if absf((l as Vector2).x - hx) < LAMP_CLEAR + R_FIG:
			hx = (l as Vector2).x + LAMP_CLEAR + R_FIG + 0.4
	# HOST_BACK in from the parapet: from the crown and pent_front views his silhouette stands
	# against the pavilion's lit middle pane, not hidden behind the parapet
	var hd: float = float(s["parapet_d"]) + HOST_BACK
	_put("roof", "man_b", "behind", Vector2(hx, hd), 0.0, 1.04)
	_reserve(Vector2(hx, hd), 6.0)
	var w: Array = side_walks("roof")[0]
	var dm: float = 0.5 * (float(Plan.FP_PENT[2]) + float(Plan.FP_PENT[3])) - 3.0
	var p := Vector2(float(w[4]) + 0.4, dm)
	var q := Vector2(float(w[4]) - 0.3, dm - 0.55)
	_put("roof", "woman", "glass", p, _face(p, q))
	_put("roof", "man", "talk", q, _face(q, p))
	counts["roof"] = 3


## (test, --life-lineup) every pose in a row on the grand terrace, 8 m south of the glass's foot,
## facing south; the dancers as a couple at the end. View: --pose=0,245.6,36,0,0
func _lineup() -> void:
	var poses := ["stand", "stance", "stance_b", "glass", "talk", "behind", "lean", "stride", "stride_b"]
	var d: float = -Plan.glass_foot("grand").z - 8.0
	for i in poses.size():
		var look: String = "man" if i % 2 == 0 else "woman"
		_put("grand", look, poses[i], Vector2(-9.0 + 1.6 * float(i), d), 0.0)
	_dancers("grand", strip("grand"), Vector2(6.5, d))


# =================================================================================================
# Placement
# =================================================================================================

## The party strip of a terrace: the south strip between the parapet (FURNITURE_EDGE in from its
## inner face) and the wall behind (FURNITURE_WALL out from it); d0 south edge, d1 north edge.
static func strip(place: String) -> Dictionary:
	for t in Plan.terraces():
		if t["name"] != place:
			continue
		var o: Array = t["outer"]
		var i: Array = t["inner"]
		var e: float = Plan.PARAPET_T + Plan.FURNITURE_EDGE
		return {"name": place, "y": float(t["y"]), "x0": o[0] + e, "x1": o[1] - e, "d0": o[2] + e,
			"d1": i[2] - Plan.FURNITURE_WALL, "parapet_d": o[2] + Plan.PARAPET_T, "outer": o, "inner": i}
	return {}


## The two side walks [x0, x1, d0, d1, x_mid] (west, east) of a terrace, beside the inner block.
static func side_walks(place: String) -> Array:
	var s := strip(place)
	var o: Array = s["outer"]
	var i: Array = s["inner"]
	var e: float = Plan.PARAPET_T + Plan.FURNITURE_EDGE
	var w := [o[0] + e, i[0] - Plan.FURNITURE_WALL, i[2], o[3] - e]
	var east := [i[1] + Plan.FURNITURE_WALL, o[1] - e, i[2], o[3] - e]
	w.append(0.5 * (w[0] + w[1]))
	east.append(0.5 * (east[0] + east[1]))
	return [w, east]


## Lane centres (x) kept free in front of a place's glass.
static func lanes(place: String) -> Array:
	if place == "upper":
		return [-Plan.LOGGIA_PITCH, 0.0, Plan.LOGGIA_PITCH]
	if place == "ledge":
		return []
	return [Plan.glass_foot(place).x]


## Furniture the other parts declared in the plan (optional constants): discs Vector3(x, d, r).
static func furniture(place: String) -> Array:
	var names := {"entry": "ENTRY_PYLONS", "grand": "GRAND_FURNITURE", "upper": "UPPER_FURNITURE"}
	var out: Array = []
	if not names.has(place):
		return out
	var cm: Dictionary = plan_constants()
	if not cm.has(names[place]):
		return out
	# points may come with half extents in a "<NAME>_HALF" Vector2 (e.g. ENTRY_PYLON_HALF)
	var half := 1.2
	for k in cm:
		if String(k).begins_with(String(names[place]).trim_suffix("S")) and String(k).ends_with("_HALF") and cm[k] is Vector2:
			half = (cm[k] as Vector2).length()
	for f in cm[names[place]]:
		if f is Vector2:
			out.append(Vector3(f.x, f.y, half))
		elif f is Vector3:
			out.append(f)
		elif f is Array and f.size() >= 4:
			# a rectangle [x0, x1, d0, d1]: its enclosing disc
			var c := Vector2(0.5 * (float(f[0]) + float(f[1])), 0.5 * (float(f[2]) + float(f[3])))
			out.append(Vector3(c.x, c.y, 0.5 * Vector2(float(f[1]) - float(f[0]), float(f[3]) - float(f[2])).length()))
	return out


## The lamps that really stand on a terrace: Plan.terrace_lamps(), except that the top part puts
## lamps only on the roof's two south corners and leaves the ledge's corner places to the gargoyles.
static func lamps_of(place: String) -> Array:
	var all: Array = Plan.terrace_lamps(place)
	if place == "roof" and all.size() > 2:
		return [all[0], all[all.size() - 1]]
	if place == "ledge" and all.size() > 2:
		return all.slice(1, all.size() - 1)
	return all


## The plan's constants by name (the other parts may add some while the party is being placed).
static func plan_constants() -> Dictionary:
	return (load("res://valmont/plan.gd") as GDScript).get_script_constant_map()


## The plane (world z) of the lit glass of a place: the body's recessed glass planes when the plan
## declares them (BALLROOM_D, LOGGIA_D), else the wall face Plan.glass_foot() gives.
static func glass_z(place: String) -> float:
	var cm := plan_constants()
	if place == "grand" and cm.has("BALLROOM_D"):
		return -float(cm["BALLROOM_D"])
	if place == "upper" and cm.has("LOGGIA_D"):
		return -float(cm["LOGGIA_D"])
	return Plan.glass_foot(place).z


## Can a guest of radius r stand at (x, d) on a place's party strip? leaning = the parapet
## exception (inside FURNITURE_EDGE).
func free_at(place: String, s: Dictionary, p: Vector2, r: float, leaning: bool = false) -> bool:
	if p.x < float(s["x0"]) + r or p.x > float(s["x1"]) - r or p.y > float(s["d1"]) - r:
		return false
	if not leaning and p.y < float(s["d0"]) + r:
		return false
	for lx in lanes(place):
		if absf(p.x - float(lx)) < LANE + r:
			return false
	return free_of_things(place, p, r)


## Lamps, searchlights, declared furniture and the guests already placed.
func free_of_things(place: String, p: Vector2, r: float) -> bool:
	if place != "entry":
		for l in lamps_of(place):
			if p.distance_to(l) < LAMP_CLEAR + r:
				return false
	if place == "grand":
		for sl in Plan.SEARCHLIGHTS:
			if p.distance_to(sl) < LIGHT_CLEAR + r:
				return false
		var cm := plan_constants()
		# the court's colonnades (their columns: nobody placed under them) and the fountain
		for c in cm.get("FP_COLONNADES", []):
			if p.x > float(c[0]) - 1.0 - r and p.x < float(c[1]) + 1.0 + r and p.y > float(c[2]) - 1.0 - r and p.y < float(c[3]) + 1.0 + r:
				return false
		var fo: Array = cm.get("GRAND_FOUNTAIN", [])
		if fo.size() >= 3 and p.distance_to(Vector2(float(fo[0]), float(fo[1]))) < float(fo[2]) + 1.0 + r:
			return false
	for f in furniture(place):
		if p.distance_to(Vector2(f.x, f.y)) < f.z + r:
			return false
	for o in occupied:
		if p.distance_to(Vector2(o.x, o.y)) < o.z + r:
			return false
	return true


func _reserve(p: Vector2, r: float) -> void:
	occupied.append(Vector3(p.x, p.y, r))


## Yaw (rad) that makes a guest at p face q; the rig faces +Z (south) at 0, world z = -d.
static func _face(p: Vector2, q: Vector2) -> float:
	return atan2(q.x - p.x, -(q.y - p.y))


## One baked guest at (x, d) on a place. scl 0 = the look's own scale.
func _put(place: String, look: String, pose: String, p: Vector2, yaw: float, scl: float = 0.0) -> void:
	var y: float = Plan.glass_foot(place).y if place != "ledge" else Plan.ledge_y()
	var feet := Vector3(p.x, y, -p.y)
	var lk: Array = light_key(place, feet)
	baker.add(look, pose, feet, yaw, scl if scl > 0.0 else float(SCALE[look]), lk[0], lk[1])
	_reserve(p, GAP - R_FIG)


## Guests leaning on the parapet, looking out, midway between lamps i and i + 1.
func _leaners(place: String, s: Dictionary, gaps: Array, chance: float) -> void:
	var lamps: Array = Plan.terrace_lamps(place)    # the full pitch: leaners stand midway between
	for gi in gaps:
		if int(gi) + 1 >= lamps.size():
			continue
		var m: Vector2 = (lamps[gi] + lamps[int(gi) + 1]) * 0.5
		var p := Vector2(m.x, float(s["parapet_d"]) + 0.42)
		if rng.randf() > chance or not free_of_things(place, p, R_FIG):
			continue
		var look: String = MEN[rng.randi() % MEN.size()] if rng.randf() < 0.6 else WOMEN[rng.randi() % 2]
		_put(place, look, "lean", p, rng.randf_range(-0.12, 0.12))
		# now and then a second guest leaning beside the first
		var q := p + Vector2(0.75 * (1.0 if rng.randf() < 0.5 else -1.0), 0.0)
		if rng.randf() < 0.45 and free_of_things(place, q, R_FIG):
			_put(place, WOMEN[rng.randi() % 2] if look.begins_with("man") else MEN[rng.randi() % MEN.size()], "lean", q, rng.randf_range(-0.2, 0.1))


## Loose groups (talking circles of 3-5, couples, a few alone) on a place's party strip.
## n = guests wanted; half_x = how far from the axis most of them stand; near = how strongly
## they gather toward the glass (1 = evenly). sizes = group sizes to draw from.
func _groups(place: String, s: Dictionary, n: int, half_x: float, near: float, sizes: Array = [2, 2, 3, 3, 3, 4, 4, 5, 1]) -> void:
	var placed := 0
	var tries := 0
	var x0: float = s["x0"]
	var x1: float = s["x1"]
	while placed < n and tries < 600:
		tries += 1
		var k: int = mini(int(sizes[rng.randi() % sizes.size()]), n - placed)
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		var ax: float = pow(rng.randf(), 0.85) * half_x
		if rng.randf() < 0.15:
			ax = rng.randf_range(half_x, maxf(half_x, maxf(-x0, x1)))       # a few far out
		var c := Vector2(side * ax, lerpf(float(s["d1"]), float(s["d0"]), pow(rng.randf(), near)))
		var r: float = 0.0 if k == 1 else (0.36 if k == 2 else 0.42 + 0.12 * float(k))
		var a0: float = rng.randf() * TAU
		var pts: Array = []
		var ok := true
		for i in k:
			var a: float = a0 + TAU * float(i) / float(k) + rng.randf_range(-0.25, 0.25)
			var p: Vector2 = c + Vector2(cos(a), sin(a)) * r
			if not free_at(place, s, p, GAP - R_FIG):
				ok = false
				break
			for q in pts:
				if p.distance_to(q) < GAP:
					ok = false
			pts.append(p)
		if not ok:
			continue
		var w_first: bool = rng.randf() < 0.5
		for i in k:
			var p: Vector2 = pts[i]
			var woman: bool = (i % 2 == 0) == w_first
			var look: String = WOMEN[rng.randi() % 2] if woman else MEN[rng.randi() % MEN.size()]
			var yaw: float
			if k == 1:
				# alone: looks toward the glass or out to the city
				yaw = _face(p, Vector2(p.x * 0.6, float(s["d1"]) + 3.0)) if rng.randf() < 0.5 else rng.randf_range(-0.6, 0.6)
			else:
				yaw = _face(p, c) + rng.randf_range(-0.3, 0.3)
			var pose: String = _pick_pose(woman)
			_put(place, look, pose, p, yaw)
		placed += k


func _pick_pose(woman: bool) -> String:
	var r := rng.randf()
	if r < 0.28:
		return "glass"
	if r < 0.45 and not woman:
		return "talk"
	if r < 0.55:
		return "behind" if not woman else "stand"
	if r < 0.78:
		return "stance"
	return "stance_b" if r < 0.9 else "stand"


## A dancing couple at p: one baked mesh (a man leading, a woman following, facing each other),
## turning slowly on the spot.
func _dancers(place: String, s: Dictionary, p: Vector2) -> void:
	if not free_at(place, s, p, 1.0):
		return
	var y: float = Plan.glass_foot(place).y
	var c := Vector3(p.x, y, -p.y)
	var lk: Array = light_key(place, c)
	var man: String = MEN[rng.randi() % 3]
	var woman: String = WOMEN[rng.randi() % 2]
	var entries := [
		[man, "dance_lead", Vector3(0.0, 0.0, -0.21), 0.0, float(SCALE[man])],
		[woman, "dance_follow", Vector3(0.0, 0.0, 0.21), PI, float(SCALE[woman])],
	]
	var node: Node3D = baker.bake_node(entries, lk[0], lk[1])
	node.name = "dancers_%d" % dancers.size()
	node.position = c
	add_child(node)
	dancers.append([node, c, rng.randf() * TAU, (0.55 + 0.25 * rng.randf()) * (1.0 if rng.randf() < 0.5 else -1.0)])
	_reserve(p, 1.0)


## Guests in the floor of the glass's arch openings (the body's ballroom_alcove() /
## loggia_alcoves() when the plan has them): FURNITURE_WALL from the glass, out of the lane, a
## little in from the reveals; pairs where there is room, else one guest.
func _alcoves(place: String) -> void:
	var rects: Array = []
	if place == "grand":
		rects = [Plan.ballroom_alcove()]
	elif place == "upper":
		rects = Plan.loggia_alcoves()
	var y: float = Plan.glass_foot(place).y
	for r in rects:
		var x0: float = float(r[0]) + 0.6
		var x1: float = float(r[1]) - 0.6
		var d0: float = float(r[2]) + R_FIG
		var d1: float = float(r[3]) + 0.1 - Plan.FURNITURE_WALL
		if d1 < d0:
			d1 = d0
		var xc: float = 0.5 * (float(r[0]) + float(r[1]))
		for side in [-1.0, 1.0]:
			# the free floor beside the lane on this side
			var a: float = xc + side * (LANE + R_FIG)
			var b: float = x1 if side > 0.0 else x0
			var room: float = absf(b - a)
			if room < 0.1:
				continue
			var d: float = lerpf(d0, d1, rng.randf_range(0.4, 1.0))
			var p := Vector2(a + side * room * 0.55, d)
			if room > 2.4:
				# a couple, turned to each other, three-quarters to the city
				var q := Vector2(p.x + side * 0.7, d - 0.25)
				if free_of_things(place, p, R_FIG) and free_of_things(place, q, R_FIG):
					_put(place, WOMEN[rng.randi() % 2], "glass", p, _face(p, q) + 0.4 * side)
					_put(place, MEN[rng.randi() % MEN.size()], "talk", q, _face(q, p) - 0.4 * side)
			elif free_of_things(place, p, R_FIG):
				_put(place, MEN[rng.randi() % MEN.size()] if rng.randf() < 0.5 else WOMEN[rng.randi() % 2], "stance", p, rng.randf_range(-0.5, 0.5))


## One stroller walking slowly back and forth along pts (x, d), with pauses at both ends.
func _stroller(place: String, _s: Dictionary, pts: Array, phase: float, look: String, side_off: float = 0.0) -> void:
	var y: float = Plan.glass_foot(place).y
	var path := PackedVector3Array()
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[pts.size() - 1]
	var n := (b - a).normalized()
	var off := Vector2(-n.y, n.x) * side_off
	for q in pts:
		path.append(Vector3(q.x + off.x, y, -(q.y + off.y)))
	var mid: Vector3 = (path[0] + path[path.size() - 1]) * 0.5
	var lk: Array = light_key(place, mid)
	baker.walker(self, look, path, phase, lk[0], lk[1], rng.randf())
	# keep the path free of standing guests
	var L: float = a.distance_to(b)
	var steps: int = maxi(1, int(L / 0.8))
	for i in steps + 1:
		_reserve(a.lerp(b, float(i) / float(steps)) + off, 0.9)


## A couple strolling side by side (two walkers on parallel paths, same timing).
func _stroll_couple(place: String, s: Dictionary, pts: Array, phase: float) -> void:
	_stroller(place, s, pts, phase, MEN[rng.randi() % MEN.size()], -0.3)
	_stroller(place, s, pts, phase, WOMEN[rng.randi() % 2], 0.3)


# =================================================================================================
# Light
# =================================================================================================

## The rim light at a guest's feet: [key direction (this node's frame), amount 0..1]. From the
## nearest point of the place's lit glass at about head height and a little above; the ledge
## (no glass) takes it from the nearest lamp on its parapet, weaker.
static func light_key(place: String, feet: Vector3) -> Array:
	var chest := feet + Vector3(0.0, 1.35, 0.0)
	var src := Vector3.ZERO
	var reach := 10.0
	var top := 1.0
	match place:
		"roof":
			# the pavilion is glazed all round: the nearest of its faces' glass
			var f: Array = Plan.FP_PENT
			var gh: float = Plan.PAV_PITCH + float(Plan.PAV_GLASS[0])
			var cx: float = 0.5 * (f[0] + f[1])
			var cd: float = 0.5 * (f[2] + f[3])
			var fd: float = -feet.z
			if feet.x < f[0] or feet.x > f[1]:
				var sx: float = f[0] if feet.x < f[0] else f[1]
				src = Vector3(sx, feet.y + 4.0, -clampf(fd, cd - gh, cd + gh))
			else:
				src = Vector3(clampf(feet.x, cx - gh, cx + gh), feet.y + 4.0, -float(f[2]))
			reach = 10.0
		"entry", "grand":
			var g: Vector3 = Plan.glass_foot(place)
			var gl: Array = {"entry": Plan.DOOR_GLASS, "grand": Plan.BALLROOM_GLASS}[place]
			src = Vector3(clampf(feet.x, g.x - float(gl[0]), g.x + float(gl[0])), g.y + minf(float(gl[1]) * 0.25, 4.0), glass_z(place))
			reach = {"entry": 14.0, "grand": 26.0}[place]
		"upper":
			var g2: Vector3 = Plan.glass_foot("upper")
			var best := 1e9
			for ax in [-Plan.LOGGIA_PITCH, 0.0, Plan.LOGGIA_PITCH]:
				var xx: float = clampf(feet.x, ax - Plan.LOGGIA_GLASS[0], ax + Plan.LOGGIA_GLASS[0])
				if absf(xx - feet.x) < best:
					best = absf(xx - feet.x)
					src = Vector3(xx, g2.y + 4.0, glass_z("upper"))
			reach = 15.0
		_:
			var best2 := 1e9
			for l in lamps_of(place):
				var lp := Vector3(l.x, feet.y + 3.0, -l.y)
				if lp.distance_to(feet) < best2:
					best2 = lp.distance_to(feet)
					src = lp
			reach = 6.0
			top = 0.45
	var key := (src - chest).normalized()
	var dist := Vector2(src.x - feet.x, src.z - feet.z).length()
	var amount := clampf(top / pow(1.0 + pow(dist / reach, 2.0), 1.0), RIM_MIN, 1.0)
	return [key, amount]


# =================================================================================================
# Poses (the rig's own joints; nothing added to it)
# =================================================================================================

## (the poses live in Baker.apply_pose, the rim material in Baker.rim_material)


# =================================================================================================
# Baker: poses the rig, reads its meshes back and merges guests into one mesh per light group
# =================================================================================================

class Baker:
	var world
	var cache := {}            ## "look|pose" -> parts dictionary (rig-local arrays)
	var groups := {}           ## light bin -> {"mat", "key", "v", "n", "c", "u2", "p"}
	var keyed: Array = []      ## [material, key in the actor's frame]
	var n_figs := 0
	var n_verts := 0
	var n_walkers := 0

	func _init(p_world) -> void:
		world = p_world

	static func rim_material(key: Vector3, amount: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/deco_person.gdshader")
		m.set_shader_parameter("key_dir", key)
		m.set_shader_parameter("key_edge", RIM_EDGE)
		m.set_shader_parameter("shadow_mul", SHADOW_MUL)
		m.set_shader_parameter("lit_mul", Vector3.ONE.lerp(RIM_MUL, amount))
		m.set_shader_parameter("lit_add", RIM_ADD * amount)
		return m

	static func apply_pose(rig, pose: String) -> void:
		var D := PI / 180.0
		match pose:
			"stance":
				rig.pose_walk(0.0, 0.22, 0.0)
			"stance_b":
				rig.pose_walk(0.5, 0.18, 0.0)
			"glass":
				# the right hand raised to the chest, a glass in it (the hand alone reads)
				rig.pose_walk(0.0, 0.12, 0.0)
				rig._set_arm(0, 18.0 * D, 118.0 * D, 10.0 * D)
			"talk":
				# the left forearm up and out in a gesture
				rig.pose_walk(0.5, 0.2, 0.0)
				rig._set_arm(1, 26.0 * D, 84.0 * D, 26.0 * D)
			"behind":
				# hands clasped behind the back
				rig.pose_walk(0.0, 0.0, 0.0)
				rig._set_arm(0, -16.0 * D, 40.0 * D, 4.0 * D)
				rig._set_arm(1, -16.0 * D, 40.0 * D, 4.0 * D)
			"lean":
				# leaning on the parapet, forearms on its cap, looking out
				rig.pose_walk(0.5, 0.25, 0.0)
				rig.torso.rotation.x = 20.0 * D
				rig.neck.rotation.x = -14.0 * D
				rig._set_arm(0, 42.0 * D, 30.0 * D, 8.0 * D)
				rig._set_arm(1, 42.0 * D, 30.0 * D, 8.0 * D)
			"stride":
				# mid-step, arriving
				rig.pose_walk(0.15, 0.75, 0.5)
			"stride_b":
				rig.pose_walk(0.65, 0.75, 0.5)
			"dance_lead":
				# right arm round her waist, left hand holding hers out to the side
				rig.pose_walk(0.0, 0.2, 0.0)
				rig._set_arm(0, 22.0 * D, 68.0 * D, 6.0 * D)
				rig._set_arm(1, 14.0 * D, 72.0 * D, 30.0 * D)
			"dance_follow":
				# left hand on his shoulder, right hand in his
				rig.pose_walk(0.5, 0.2, 0.0)
				rig._set_arm(1, 40.0 * D, 62.0 * D, 10.0 * D)
				rig._set_arm(0, 14.0 * D, 72.0 * D, 30.0 * D)
			_:
				rig.pose_walk(0.0, 0.0, 0.0)

	## The posed rig of a look, as arrays in the rig's own frame (built once per look and pose).
	var extra_looks := {}      ## looks added by add_cfg (e.g. the dock workers)

	func parts(look: String, pose: String) -> Dictionary:
		var id := look + "|" + pose
		if cache.has(id):
			return cache[id]
		var rig: Node3D = PersonRig.new()
		rig.setup(world, ((extra_looks[look] if extra_looks.has(look) else LOOKS[look]) as Dictionary).duplicate())
		apply_pose(rig, pose)
		var out := extract(rig)
		if cache.is_empty():
			var n_nodes := 0
			var n_mi := 0
			var st: Array = [rig]
			while not st.is_empty():
				var nd: Node = st.pop_back()
				n_nodes += 1
				if nd is MeshInstance3D:
					n_mi += 1
				st.append_array(nd.get_children())
			print("[terrace_people] one live rig: %d nodes, %d meshes (draw calls), %d verts; baked guests share one mesh per light group" % [n_nodes, n_mi, (out["v"] as PackedVector3Array).size()])
		rig.free()
		cache[id] = out
		return out

	static func extract(rig: Node3D) -> Dictionary:
		var out := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
			"u2": PackedVector2Array(), "pn": PackedVector3Array(), "pw": PackedFloat32Array()}
		var stack: Array = [rig]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is Node3D and not (node as Node3D).visible:
				continue
			for ch in node.get_children():
				stack.append(ch)
			if not (node is MeshInstance3D) or (node as MeshInstance3D).mesh == null:
				continue
			var mi := node as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var q: Node = mi
			while q != rig and q != null:
				xf = (q as Node3D).transform * xf
				q = q.get_parent()
			var nxf := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
			for si in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(si)
				var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var cc = arr[Mesh.ARRAY_COLOR]
				var uu = arr[Mesh.ARRAY_TEX_UV2]
				var pp = arr[Mesh.ARRAY_CUSTOM0]
				var ii = arr[Mesh.ARRAY_INDEX]
				var pf := PackedFloat32Array()
				if pp is PackedFloat32Array:
					pf = pp
				elif pp is PackedByteArray:
					pf = (pp as PackedByteArray).to_float32_array()
				var cnt: int = vv.size()
				var tv: PackedVector3Array = xf * vv
				var tn: PackedVector3Array = nxf * nn
				var order := PackedInt32Array()
				if ii is PackedInt32Array and (ii as PackedInt32Array).size() > 0:
					order = ii
				else:
					order.resize(cnt)
					for k in cnt:
						order[k] = k
				for k in order:
					out["v"].append(tv[k])
					out["n"].append(tn[k])
					out["c"].append(cc[k] if cc is PackedColorArray and (cc as PackedColorArray).size() == cnt else Color(0.08, 0.08, 0.09, 1.0))
					out["u2"].append(uu[k] if uu is PackedVector2Array and (uu as PackedVector2Array).size() == cnt else Vector2.ZERO)
					if pf.size() == cnt * 4:
						out["pn"].append(nxf * Vector3(pf[k * 4], pf[k * 4 + 1], pf[k * 4 + 2]))
						out["pw"].append(pf[k * 4 + 3])
					else:
						out["pn"].append(Vector3.ZERO)
						out["pw"].append(0.0)
		return out

	## The light bin of a key and amount (guests in one bin share a material and a mesh).
	func group(key: Vector3, amount: float) -> Dictionary:
		var az: int = int(round(rad_to_deg(atan2(key.x, key.z)) / 12.0))
		var el: int = int(round(rad_to_deg(asin(clampf(key.y, -1.0, 1.0))) / 12.0))
		var am: int = int(round(amount * 8.0))
		var id := "%d_%d_%d" % [az, el, am]
		if not groups.has(id):
			var a: float = deg_to_rad(float(az) * 12.0)
			var e: float = deg_to_rad(float(el) * 12.0)
			var k := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
			var m := rim_material(k, float(am) / 8.0)
			keyed.append([m, k])
			groups[id] = {"mat": m, "v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
				"u2": PackedVector2Array(), "p": PackedFloat32Array()}
		return groups[id]

	## Append the parts of (look, pose) placed at feet, turned by yaw and scaled, into g.
	func _append(g: Dictionary, look: String, pose: String, at: Transform3D) -> void:
		var pr := parts(look, pose)
		var rot := Transform3D(at.basis.orthonormalized(), Vector3.ZERO)
		g["v"].append_array(at * (pr["v"] as PackedVector3Array))
		g["n"].append_array(rot * (pr["n"] as PackedVector3Array))
		g["c"].append_array(pr["c"])
		g["u2"].append_array(pr["u2"])
		var pn: PackedVector3Array = rot * (pr["pn"] as PackedVector3Array)
		var pw: PackedFloat32Array = pr["pw"]
		var p: PackedFloat32Array = g["p"]
		var base: int = p.size()
		p.resize(base + pn.size() * 4)
		for k in pn.size():
			p[base + k * 4] = pn[k].x
			p[base + k * 4 + 1] = pn[k].y
			p[base + k * 4 + 2] = pn[k].z
			p[base + k * 4 + 3] = pw[k]
		g["p"] = p
		n_verts += pn.size()

	## A guest in a look of the caller's own (a rig cfg dictionary under a new name).
	func add_cfg(look: String, cfg: Dictionary, pose: String, feet: Vector3, yaw: float, scl: float, key: Vector3, amount: float) -> void:
		extra_looks[look] = cfg
		add(look, pose, feet, yaw, scl, key, amount)

	func add(look: String, pose: String, feet: Vector3, yaw: float, scl: float, key: Vector3, amount: float) -> void:
		_append(group(key, amount), look, pose, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), feet))
		n_figs += 1

	## Several guests [look, pose, offset, yaw, scale] baked into one MeshInstance3D of their own
	## (a dancing couple), round its origin.
	func bake_node(entries: Array, key: Vector3, amount: float) -> MeshInstance3D:
		var m := rim_material(key, amount)
		keyed.append([m, key])
		var g := {"mat": m, "v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
			"u2": PackedVector2Array(), "p": PackedFloat32Array()}
		for e in entries:
			_append(g, e[0], e[1], Transform3D(Basis(Vector3.UP, float(e[3])).scaled(Vector3.ONE * float(e[4])), e[2]))
			n_figs += 1
		return _mesh_instance(g)

	static func _mesh_instance(g: Dictionary) -> MeshInstance3D:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = g["n"]
		arrays[Mesh.ARRAY_COLOR] = g["c"]
		arrays[Mesh.ARRAY_TEX_UV2] = g["u2"]
		arrays[Mesh.ARRAY_CUSTOM0] = g["p"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = g["mat"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return mi

	func commit(parent: Node3D) -> void:
		var i := 0
		for id in groups:
			var g: Dictionary = groups[id]
			if (g["v"] as PackedVector3Array).is_empty():
				continue
			var mi := _mesh_instance(g)
			mi.name = "guests_%d" % i
			parent.add_child(mi)
			i += 1

	## A live walker (the rig with the mocap gait on scripts/actors/npc_walker.gd), its own rim.
	func walker(parent: Node3D, look: String, path: PackedVector3Array, s_frac: float, key: Vector3, amount: float, phase0: float) -> void:
		var cfg: Dictionary = (LOOKS[look] as Dictionary).duplicate()
		cfg["mocap"] = true
		var rig: Node3D = PersonRig.new()
		rig.name = "rig"
		rig.setup(world, cfg)
		var scl: float = float(SCALE[look])
		rig.scale = Vector3.ONE * scl
		var shared = PersonRig.person_material(world)
		var m := rim_material(key, amount)
		keyed.append([m, key])
		var stack: Array = [rig]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).material_override == shared:
				(n as MeshInstance3D).material_override = m
			for ch in n.get_children():
				stack.append(ch)
		var w: Node3D = NpcWalker.new()
		w.name = "walker_%d" % n_walkers
		parent.add_child(w)
		var L := 0.0
		for k in range(1, path.size()):
			L += path[k - 1].distance_to(path[k])
		w.setup_walker(rig, path, s_frac * L, 1.0 if s_frac < 0.5 else -1.0, {
			"speed": 0.85, "accel_t": 1.2, "stride": rig.stride_m(1.0) * scl, "phase0": phase0,
			"pause_end": 5.0, "pause_start": 6.5, "turn_t": 1.6,
		})
		n_walkers += 1
		n_figs += 1

	## key_dir is a world direction: turn the keys by the actor's global basis once it is in the
	## tree (the open world turns the building to its front).
	func apply_keys_deferred(node: Node3D) -> void:
		_apply_keys.call_deferred(node)

	func _apply_keys(node: Node3D) -> void:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
		var b: Basis = node.global_basis.orthonormalized()
		for e in keyed:
			(e[0] as ShaderMaterial).set_shader_parameter("key_dir", b * (e[1] as Vector3))
