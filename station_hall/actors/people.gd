extends Node3D
## PEOPLE of the station hall: the game's own figures only (scripts/actors/person_rig.gd), at the
## rig's true scale, dark coats and hats, faceless, seen as silhouettes against the glass wall's
## light with a warm painted key from it (the rig's two-tone shading, cfg "key").
##   * the player: the detective (the city's cfg through PersonRig.detective_look, as in the
##     casino), on the south platform at Plan.START, heading west; --player-test drives him.
##   * waiting figures: two near the south platform's edge looking toward the track, one on the
##     north platform against the glass, one seated on a bench;
##   * two walking: one along the south platform, one along the north platform (back and forth,
##     a short pause and a turn at each end).
## No engine light, no fog: the colours are final.

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")
const Plan = preload("res://station_hall/plan.gd")

## the painted key: toward the glass wall (north) and a little up
const KEY := Vector3(0.15, 0.35, -1.0)
## [name, feet (x, d), facing yaw deg (0 = the model's +Z = south; 180 = north), coat, hat]
const WAITING := [
	["WaitEdge1", Vector2(6.5, -9.5), 160.0, "#10181e", "#0e151a"],
	["WaitEdge2", Vector2(-3.5, -10.5), 200.0, "#121a20", "#10171c"],
	["WaitNorth", Vector2(-20.0, 15.5), 20.0, "#0f171c", "#0d1418"],
]
const SEATED := [["Seated", Vector2(0.0, -40.0), 180.0, "#11191f", "#0f161b"]]
## walkers: [name, d, x0, x1, speed m/s, time offset s]
const WALKERS := [["WalkerSouth", -30.0, -12.0, 26.0, 1.15, 18.0], ["WalkerNorth", 14.0, -28.0, 2.0, 1.05, 11.0]]
const TURN := 2.2             ## s standing and turning at each end of a walk

var world
var player: CharacterBody3D
var waiting: Array = []       ## [rig, t offset]
var seated: Array = []
var walkers: Array = []       ## [holder, rig, row]


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_make_player(String(opts.get("player-test", "")))
	var i := 0
	for w in WAITING:
		var rig := _npc(w[0], w[1], w[2], w[3], w[4])
		waiting.append([rig, 1.7 * i])
		i += 1
	for s in SEATED:
		var cfg := _cfg(s[3], s[4])
		cfg["seat_h"] = 0.40
		cfg["lean"] = 6.0
		cfg["head_pitch"] = 14.0
		var rig := _rig_at(s[0], s[1], s[2], cfg)
		seated.append([rig, 2.3])
	for w in WALKERS:
		var cfg2 := _cfg("#10181e", "#0e151a")
		cfg2["stride"] = 0.85
		cfg2["arm_swing"] = 10.0
		var holder := Node3D.new()
		holder.name = w[0]
		var rig2 := _new_rig(cfg2)
		holder.add_child(rig2)
		add_child(holder)
		walkers.append([holder, rig2, w])
	_pose_npcs(Sim.t)


func _process(_delta: float) -> void:
	_pose_npcs(Sim.t)


func _cfg(coat: String, hat: String) -> Dictionary:
	return {"coat": coat, "hat": hat, "skin": "#1e2329", "hand": "#1b2026", "hair": "#11181d",
		"trousers": "#0e151a", "shoes": "#0b1014",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"detail": 1, "key": KEY.normalized()}


func _new_rig(cfg: Dictionary) -> Node3D:
	var r: Node3D = PersonRig.new()
	r.name = "Rig"
	r.setup(world, cfg)
	return r


func _rig_at(nm: String, feet: Vector2, yaw_deg: float, cfg: Dictionary) -> Node3D:
	var holder := Node3D.new()
	holder.name = nm
	var rig := _new_rig(cfg)
	holder.add_child(rig)
	holder.position = Vector3(feet.x, 0.0, -feet.y)
	holder.rotation = Vector3(0.0, deg_to_rad(yaw_deg), 0.0)
	add_child(holder)
	return rig


func _npc(nm: String, feet: Vector2, yaw_deg: float, coat: String, hat: String) -> Node3D:
	return _rig_at(nm, feet, yaw_deg, _cfg(coat, hat))


func _make_player(test_script: String) -> void:
	# the casino's player cfg (casino/actors/people.gd): one near-black silhouette, the city's
	# shoes, sweater and tie; here with the painted key toward the glass wall
	var cfg := PersonRig.detective_look({
		"coat": "#10191f", "hat": "#0e1519", "skin": "#1b2127", "hand": "#171d23", "hair": "#0f151a",
		"trousers": "#0b1115", "shoes": "#120d0a",
		"sweater": "#35242a", "shirt": "#2b3138", "tie": "#4d1b1d",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"stride": 0.92, "arm_swing": 9.0, "lean": 3.0, "toe_off": 20.0, "head_pitch": 16.0,
		"key": KEY.normalized(),
	})
	var rig := _new_rig(cfg)
	player = PlayerScript.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92
	# the model faces +Z at yaw 0; he looks west along the platform (toward -x)
	player.setup_player(rig, {"pos": Plan.START, "yaw": atan2(-1.0, 0.0), "phase": 0.5}, test_script)


func _pose_npcs(t: float) -> void:
	for w in waiting:
		var rig: Node3D = w[0]
		var tt: float = t + float(w[1])
		rig.pose_walk(0.25, 0.0, 0.0, {"breath": sin(TAU * tt / 4.8)})
		rig.neck.rotation = Vector3(deg_to_rad(6.0), deg_to_rad(12.0 * sin(TAU * tt / 19.0)), 0.0)
	for s in seated:
		(s[0] as Node3D).pose_sit(t + float(s[1]))
	for w in walkers:
		_pose_walker(w[0], w[1], w[2], t)


## back and forth along x at depth d: walk, stand and turn, walk back, stand and turn
func _pose_walker(holder: Node3D, rig: Node3D, row: Array, t: float) -> void:
	var d: float = row[1]
	var x0: float = row[2]
	var x1: float = row[3]
	var v: float = row[4]
	var leg: float = (x1 - x0) / v
	var cyc: float = 2.0 * (leg + TURN)
	var u: float = fposmod(t + float(row[5]), cyc)
	var x: float
	var yaw: float
	var moving := true
	if u < leg:
		x = lerpf(x1, x0, u / leg)
		yaw = -PI * 0.5
	elif u < leg + TURN:
		x = x0
		yaw = lerpf(-PI * 0.5, PI * 0.5, smoothstep(0.0, 1.0, (u - leg) / TURN))
		moving = false
	elif u < 2.0 * leg + TURN:
		x = lerpf(x0, x1, (u - leg - TURN) / leg)
		yaw = PI * 0.5
	else:
		x = x1
		yaw = lerpf(PI * 0.5, PI * 1.5, smoothstep(0.0, 1.0, (u - 2.0 * leg - TURN) / TURN))
		moving = false
	holder.position = Vector3(x, 0.0, -d)
	holder.rotation = Vector3(0.0, yaw, 0.0)
	var stride: float = float(rig.cfg.get("stride", 1.0))
	if moving:
		rig.pose_walk(fposmod(v * t / stride, 1.0), 1.0, 0.6)
	else:
		rig.pose_walk(0.25, 0.0, 0.0, {"breath": sin(TAU * t / 4.6)})
