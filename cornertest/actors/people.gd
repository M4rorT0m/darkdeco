extends "res://scripts/actors/people.gd"
## Corner test: scene 1's people. The painting draws the two passers-by too big for their depth
## (rigs scaled 1.25 and ~1.45, forced perspective for the one fixed camera). As the camera
## leaves the start frame they ease to their real size, so they are not giants up close; at
## the start pose they are exactly scene 1's.

const GROW_S0 := 3.0     ## m of camera progress where the easing starts ...
const GROW_S1 := 24.0    ## ... and where everybody has their real size

var _scaled: Array = []  ## [rig, painted scale]


## The stairs are a 38.7 degree ramp for the walker's capsule. At their top edge the physics
## reports the first contact about 60 degrees off vertical, steeper than player.gd's 50 degree
## floor limit, so the edge counts as a wall and he never reaches the landing (in scene 1 too).
## Here the limit is raised; real walls are vertical, so nothing else becomes climbable.
func _make_player(test_script: String) -> void:
	super._make_player(test_script)
	if player != null:
		player.floor_max_angle = deg_to_rad(66.0)


func _new_rig(cfg: Dictionary, scl: float) -> Node3D:
	var r: Node3D = super._new_rig(cfg, scl)
	if scl > 1.05:
		_scaled.append([r, scl])
	return r


## The rebuilt junction's gallery is a ramp along the foot of the building (anchor
## "gallery_at_grade"). Its builder publishes the path the stroller should use: [top of the ramp,
## his concept point, foot of the ramp, the strip]. He walks between the top and the foot, at his
## real size (scene 1 scaled him up to fit a painted figure at a nearer depth).
func _make_npc_upper(anchors: Dictionary) -> void:
	var paths: Dictionary = world.registry.get("paths", {})
	if not anchors.has("gallery_at_grade") or not paths.has("upper_walkway"):
		super._make_npc_upper(anchors)
		return
	var pts: PackedVector3Array = paths["upper_walkway"]["points"]
	if pts.size() < 3:
		super._make_npc_upper(anchors)
		return
	var feet: Vector3 = pts[1]
	var cfg := _cfg_colors(_tuned("npc2", {
		"coat": "#11171d", "hat": "#161a20", "skin": "#474a50", "hair": "#101418",
		"trousers": "#11161b", "shoes": "#0d1014",
		"rx_coat": 0.03, "rx_hat": 0.03, "rx_skin": 0.1, "rx_legs": 0.05,
		"stride": 0.6, "arm_swing": 10.0, "lean": 1.0, "toe_off": 20.0,
		"hem_back": 0.18, "hem_front": 0.17, "coat_flare": 0.0, "hem_margin_b": 0.03, "hem_margin_f": 0.04,
		"torso_f": 1.1, "torso_b": 1.1, "torso_w": 1.12,
	}), feet + Vector3(0, 1.0, 0))
	var rig := _new_rig(cfg, 1.0)
	var w: Node3D = NpcWalker.new()
	w.name = "NpcUpper"
	add_child(w)
	var path := PackedVector3Array([pts[0], pts[1], pts[2]])
	w.setup_walker(rig, path, pts[0].distance_to(pts[1]), 1.0, {
		"speed": 1.1, "stride": 0.6, "phase0": 0.5,
		"pause_end": 7.0, "pause_start": 4.0, "turn_sign": 1.0,
	})
	npcs.append(w)


func _process(delta: float) -> void:
	super._process(delta)
	var rail := get_tree().current_scene.get_node_or_null("CameraRig")
	if rail == null or not ("s_cam" in rail):
		return
	var k: float = smoothstep(GROW_S0, GROW_S1, float(rail.s_cam))
	for e in _scaled:
		(e[0] as Node3D).scale = Vector3.ONE * lerpf(float(e[1]), 1.0, k)
