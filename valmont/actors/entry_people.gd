extends Node3D
## Guests ARRIVING at VALMONT's entrance (valmont/plan.gd, part "life"): couples on the doorstep
## (Plan.doorstep() at Plan.entry_y()) walking up to the lit entrance glass (Plan.glass_foot("entry")),
## from the game's own rig, as dark silhouettes with a warm rim from the doors behind them (as
## press/actors/entry_people.gd). Most pairs are posed mid-step and baked (terrace_people.gd
## Baker: one mesh per light group, nothing per frame); one couple really walks up to the door and
## back (npc_walker.gd). A free 3 m lane stays in front of the doors' centre; the plan's
## ENTRY_PYLONS (if the base declares them) are kept clear.
## Also two workers on the works part's service dock (WORKS_DOCK, when the plan has it).
## Everything in this node's local frame (x, y, z = -d). --no-figures skips them.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://valmont/plan.gd")
const People = preload("res://valmont/actors/terrace_people.gd")

const SEED := 1929
const WALL_CLEAR := 2.5         ## from the podium face (the glass): Plan.FURNITURE_WALL
## from the doorstep's outer edges: its parapet (base part) plus the plan's furniture zone
const EDGE_CLEAR := Plan.PARAPET_T + Plan.FURNITURE_EDGE

## Couples: [x, d offset from the doorstep's south edge (fraction 0..1 of its usable depth)]
## the dock workers: plain dark work clothes, bare-headed (the rig has no cap)
const WORKER := {"coat": "#1f282c", "trousers": "#1a2024", "shoes": "#0c0b0a", "skin": "#4a382c",
	"hand": "#4a382c", "hair": "#120e0c", "hat_on": false, "detail": 1}

var _baker


## The building turned (the open world, also at run time): the world-space key directions follow.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and _baker != null:
		_baker._apply_keys(self)


## Two workers on the works part's service dock (plan WORKS_DOCK, floor layer_y(0)), when the plan
## has it: one beside the lift door (WORKS_DOCK_DOOR kept clear), one at the parapet looking out;
## their light is the dock lamp (WORKS_DOCK_LAMP). Returns how many were placed.
func _dock_workers(baker) -> int:
	var cm: Dictionary = People.plan_constants()
	if not cm.has("WORKS_DOCK"):
		return 0
	var r: Array = cm["WORKS_DOCK"]
	var door: Array = cm.get("WORKS_DOCK_DOOR", [r[0], r[0], 0.0, 0.0])
	var y0: float = Plan.layer_y(Plan.DOCK_LAYER)
	var lamp_c: Vector3 = cm.get("WORKS_DOCK_LAMP", Vector3(0.5 * (float(r[0]) + float(r[1])), 6.0, 0.5 * (float(r[2]) + float(r[3]))))
	var lamp := Vector3(lamp_c.x, y0 + lamp_c.y, -lamp_c.z)
	var east: bool = float(r[0]) >= 0.0
	var out: float = 1.0 if east else -1.0
	var wall_x: float = float(r[0]) if east else float(r[1])
	var outer_x: float = float(r[1]) if east else float(r[0])
	# beside the door, just past its clear zone, facing out over the dock
	var p1 := Vector2(wall_x + out * 0.9, float(door[3]) + 0.8)
	# at the parapet, near the dock's outer edge, looking out
	var p2 := Vector2(outer_x - out * 0.55, float(door[2]) - 1.6)
	var placed := 0
	for pw in [[p1, out * 0.5 * PI + 0.4, "stance"], [p2, out * 0.5 * PI - 0.2, "behind"]]:
		var p: Vector2 = pw[0]
		if p.y < float(r[2]) + People.R_FIG or p.y > float(r[3]) - People.R_FIG:
			continue
		var feet := Vector3(p.x, y0, -p.y)
		var key := (lamp - (feet + Vector3(0, 1.35, 0))).normalized()
		var amount: float = clampf(1.0 / (1.0 + pow(lamp.distance_to(feet) / 6.0, 2.0)), People.RIM_MIN, 1.0)
		baker.add_cfg("worker", WORKER, pw[2], feet, float(pw[1]), 1.0, key, amount)
		placed += 1
	return placed


## (the pair at x -5.2 stands back from the gate's lane, Plan.DOORSTEP_GATE: > 3.5 m from the edge)
const PAIRS := [[-15.5, 0.2], [-9.0, 0.7], [-5.2, 0.3], [4.6, 0.55], [9.8, 0.1]]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var baker = People.Baker.new(world)
	var st: Array = Plan.doorstep()
	var g: Vector3 = Plan.glass_foot("entry")
	var y: float = Plan.entry_y()
	var d_lo: float = float(st[2]) + EDGE_CLEAR
	var d_hi: float = float(st[3]) - WALL_CLEAR
	var x_lim: float = float(st[1]) - EDGE_CLEAR
	var pylons: Array = People.furniture("entry")
	var door := Vector2(g.x, -g.z)
	var n := 0
	for pr in PAIRS:
		var c := Vector2(float(pr[0]), lerpf(d_lo, d_hi, float(pr[1])))
		var yaw: float = People._face(c, door + Vector2(0.0, 2.0))
		var across := Vector2(cos(yaw), -sin(yaw))     # the pair's right-left axis in (x, d)
		var stride: String = "stride" if rng.randf() < 0.5 else "stride_b"
		var man: String = People.MEN[rng.randi() % People.MEN.size()]
		var woman: String = People.WOMEN[rng.randi() % 2]
		var members := [[man, c + across * 0.31], [woman, c - across * 0.31]]
		if rng.randf() < 0.5:
			members = [[man, c - across * 0.31], [woman, c + across * 0.31]]
		var ok := true
		for mb in members:
			var p: Vector2 = mb[1]
			if absf(p.x - g.x) < People.LANE + People.R_FIG or absf(p.x) > x_lim or p.y < d_lo or p.y > d_hi:
				ok = false
			for f in pylons:
				if p.distance_to(Vector2(f.x, f.y)) < f.z + People.R_FIG:
					ok = false
		if not ok:
			continue
		for mb in members:
			var p2: Vector2 = mb[1]
			var feet := Vector3(p2.x, y, -p2.y)
			var lk: Array = People.light_key("entry", feet)
			baker.add(mb[0], stride if mb[0] == man else ("stride_b" if stride == "stride" else "stride"), feet,
				yaw + rng.randf_range(-0.08, 0.08), float(People.SCALE[mb[0]]), lk[0], lk[1])
			n += 1
	# one couple that really walks up to the door (west of the lane) and back out
	var wx: float = g.x - (People.LANE + 2.6)
	for k in 2:
		var off: float = -0.31 if k == 0 else 0.31
		var path := PackedVector3Array([Vector3(wx + off, y, -d_lo), Vector3(wx + off - 0.6, y, -d_hi)])
		var look: String = "man" if k == 0 else "woman"
		var lk2: Array = People.light_key("entry", (path[0] + path[1]) * 0.5)
		baker.walker(self, look, path, 0.25, lk2[0], lk2[1], 0.1 + 0.03 * k)
		n += 1
	n += _dock_workers(baker)
	var crowd := Node3D.new()
	crowd.name = "arrivals"
	add_child(crowd)
	baker.commit(crowd)
	baker.apply_keys_deferred(self)
	set_notify_transform(true)
	_baker = baker
	print("[entry_people] %d guests at the entrance (y %.1f): %d baked in %d meshes, %d walking" % [n, y, baker.n_figs - baker.n_walkers, baker.groups.size(), baker.n_walkers])
