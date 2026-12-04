extends Node3D
## THE PLAZA's figures: a few passers-by on the square (L2), and on the flight deck (L4) valets
## and guests by the parked cars, from the game's own
## rig (scripts/actors/person_rig.gd), dark evening clothes, faceless, rim-lit by the nearest
## light. Built with VALMONT's baker (valmont/actors/terrace_people.gd, class Baker: each standing
## figure is posed once and merged into one mesh per light group; strollers are live walkers with
## the rig's mocap gait), so the plaza's guests are the same people as VALMONT's party.
## Positions: hand-placed (x, d) clear of the plan's keep-outs (plaza/plan.gd BASIN, LAMPS,
## BENCHES, KIOSK, CLOCK, PARKED cars). --no-figures skips them.
## Placed in this node's local frame (x, y, z = -d); the keys follow the building's turn.

const Plan = preload("res://plaza/plan.gd")
const TP = preload("res://valmont/actors/terrace_people.gd")

## standing: [level "p" (the plaza, L2) | "d" (the flight deck, L4), look, pose, x, d, face toward (x, d)]
const STANDING := [
	# on the plaza: at the kiosk, the clock, a bench, the basin, the lift door, the lit hangar bay
	["p", "man", "stance", -36.6, -30.6, [-38.5, -30.2]], ["p", "woman", "stance_b", -36.4, -28.9, [-38.5, -29.3]],
	["p", "woman_b", "stance", 38.4, -4.4, [40.0, -6.0]],
	["p", "man_b", "stance", 13.0, -9.6, [14.0, -11.5]],
	["p", "man_bare", "behind", 15.0, -32.4, [15.0, -24.0]],
	["p", "man", "talk", -25.6, 13.8, [-27.4, 12.9]], ["p", "woman", "talk", -27.4, 12.9, [-25.6, 13.8]],
	["p", "man_b", "stance_b", -26.5, -3.0, [-35.0, -2.0]],
	# on the deck: a valet by the car across the west bay, a couple walking off from theirs, a valet
	# waiting at the pad for the car coming down
	["d", "man", "stance_b", -46.0, 33.0, [-50.0, 38.0]],
	["d", "woman", "stance", -30.0, 43.6, [-36.0, 47.0]], ["d", "man_b", "talk", -31.2, 45.2, [-30.0, 43.6]],
	["d", "man_bare", "stance", -33.8, 1.0, [-43.0, 5.0]],
]
## strollers: [level, look, path [[x, d], ...], start fraction]
const STROLLERS := [
	["p", "man", [[-14.0, -52.0], [50.0, -52.0]], 0.3],
	["p", "woman_b", [[46.0, -40.0], [46.0, 40.0]], 0.6],
	["p", "man_b", [[-20.0, 4.0], [-20.0, -50.0]], 0.15],
	["d", "woman", [[-70.0, 1.0], [-44.0, 1.0], [-44.0, 43.0], [-3.0, 43.0], [-3.0, 80.0]], 0.45],
]

var world
var baker


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		return
	var t0 := Time.get_ticks_msec()
	baker = TP.Baker.new(world)
	for s in STANDING:
		var y := _level_y(String(s[0]))
		var p := Vector2(float(s[3]), float(s[4]))
		var q := Vector2(float(s[5][0]), float(s[5][1]))
		var feet := Vector3(p.x, y, -p.y)
		var lk := light_key(feet)
		baker.add(String(s[1]), String(s[2]), feet, atan2(q.x - p.x, -(q.y - p.y)), float(TP.SCALE[s[1]]), lk[0], lk[1])
	var crowd := Node3D.new()
	crowd.name = "crowd"
	add_child(crowd)
	baker.commit(crowd)
	for w in STROLLERS:
		var y := _level_y(String(w[0]))
		var path := PackedVector3Array()
		for q in w[2]:
			path.append(Vector3(float(q[0]), y, -float(q[1])))
		var lk := light_key((path[0] + path[path.size() - 1]) * 0.5)
		baker.walker(self, String(w[1]), path, float(w[3]), lk[0], lk[1], float(w[3]) * 3.0)
	baker.apply_keys_deferred(self)
	set_notify_transform(true)
	print("[square_people] %d figures on THE PLAZA and its flight deck in %d ms" % [baker.n_figs, Time.get_ticks_msec() - t0])

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and baker != null:
		baker._apply_keys(self)


static func _level_y(lv: String) -> float:
	return Plan.deck_y() if lv == "d" else Plan.plaza_y()


## The rim light at a figure's feet: [key direction (this node's frame), amount], from the nearest
## street lamp, the kiosk, the lit hangar bay or the lift door (plaza), or the deck's marker lamps.
static func light_key(feet: Vector3) -> Array:
	var cands: Array = []
	var yp := Plan.plaza_y()
	var yd := Plan.deck_y()
	if absf(feet.y - yd) < 5.0:
		for m in Plan.MARKERS:
			cands.append([Vector3((float(m[0]) + float(m[2])) * 0.5, yd + 0.3, -(float(m[1]) + float(m[3])) * 0.5), 8.0])
		cands.append([Vector3(-27.5, yd + 2.0, -float(Plan.LIFT[3]) - 0.5), 8.0])
	else:
		for l in Plan.LAMPS:
			cands.append([Vector3(float(l[0]), yp + Plan.LAMP_H - 0.8, -float(l[1])), 9.0])
		cands.append([Vector3(float(Plan.KIOSK[0]) + 2.5, yp + 1.7, -float(Plan.KIOSK[1])), 6.0])
		cands.append([Vector3(-33.0, yp + 18.0, 2.0), 14.0])
		cands.append([Vector3(-27.5, yp + 2.0, -float(Plan.LIFT[2]) + 0.5), 7.0])
	var best := 0.0
	var key := Vector3(0, 0.5, 1).normalized()
	for c in cands:
		var src: Vector3 = c[0]
		var dist := Vector2(src.x - feet.x, src.z - feet.z).length()
		var amt := 1.0 / (1.0 + pow(dist / float(c[1]), 2.0))
		if amt > best:
			best = amt
			key = (src - (feet + Vector3(0, 1.35, 0))).normalized()
	return [key, clampf(best, TP.RIM_MIN, 1.0)]
