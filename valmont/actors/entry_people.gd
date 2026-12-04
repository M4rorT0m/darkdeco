extends Node3D
## Guests ARRIVING at VALMONT's entrance (valmont/plan.gd, part "life"): couples on the doorstep
## (Plan.doorstep() at Plan.entry_y()) walking up to the lit entrance glass (Plan.glass_foot("entry")),
## from the game's own rig, as dark silhouettes with a warm rim from the doors behind them (as
## press/actors/entry_people.gd). Most pairs are posed mid-step and baked (terrace_people.gd
## Baker: one mesh per light group, nothing per frame); one couple really walks up to the door and
## back (npc_walker.gd). A free 3 m lane stays in front of the doors' centre; the plan's
## ENTRY_PYLONS (if the base declares them) are kept clear.
## Everything in this node's local frame (x, y, z = -d). --no-figures skips them.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://valmont/plan.gd")
const People = preload("res://valmont/actors/terrace_people.gd")

const SEED := 1929
const WALL_CLEAR := 2.5         ## from the podium face (the glass): Plan.FURNITURE_WALL
## from the doorstep's outer edges: its parapet (base part) plus the plan's furniture zone
const EDGE_CLEAR := Plan.PARAPET_T + Plan.FURNITURE_EDGE

## Couples: [x, d offset from the doorstep's south edge (fraction 0..1 of its usable depth)]
const PAIRS := [[-15.5, 0.2], [-9.0, 0.7], [-5.2, 0.15], [4.6, 0.55], [9.8, 0.1]]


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
	var crowd := Node3D.new()
	crowd.name = "arrivals"
	add_child(crowd)
	baker.commit(crowd)
	baker.apply_keys_deferred(self)
	print("[entry_people] %d guests at the entrance (y %.1f): %d baked in %d meshes, %d walking" % [n, y, baker.n_figs - baker.n_walkers, baker.groups.size(), baker.n_walkers])
