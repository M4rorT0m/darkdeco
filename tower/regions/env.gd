extends RefCounted
## Environment of scene "tower": the sky (tower/haze.gd, tower/shaders/sky.gdshader; NO fog on the
## geometry by default, see tower/look_params.gd) and a flat light BACKDROP slab at ground_y() that
## reaches the horizon: the reference's cloud-sea value, a little darker where it is seen steeply
## (the same ramp as the sky below the horizon, so its far edge never shows). The root's foot
## stands on it, and the tower reads as a dark silhouette against it from crown to foot. It is a
## backdrop, not fog: nothing tints the building. Nothing else: no city, no decks, no buildings.
## Game args: --tw-fog=1 previews the open world's city haze (key F in the fly camera); the open
## world's --ow-<key>=<value> tuning (openworld/plan.gd tune: depth, layer gap, haze) applies too.

const OpenPlan = preload("res://openworld/plan.gd")
const TowerHaze = preload("res://tower/haze.gd")
const LookParams = preload("res://tower/look_params.gd")

const GROUND_R := 19000.0   ## inside the camera's far plane (20 km)
const RINGS := [0.0, 60.0, 150.0, 300.0, 600.0, 1000.0, 1800.0, 3500.0, 7000.0, 19000.0]
const SEGS := 48


func build(b) -> void:
	OpenPlan.init_once()
	var gy := OpenPlan.ground_y()
	b.fog = 0.0
	var sh := func(p: Vector3, _n: Vector3) -> Color: return backdrop_col(Vector2(p.x, p.z).length())
	for i in RINGS.size() - 1:
		var r0: float = RINGS[i]
		var r1: float = RINGS[i + 1]
		for k in SEGS:
			var a0 := TAU * float(k) / SEGS
			var a1 := TAU * float(k + 1) / SEGS
			var p00 := Vector3(cos(a0) * r0, gy, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, gy, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, gy, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, gy, sin(a1) * r1)
			if i == 0:
				b.tri(p00, p10, p11, sh, Vector3.UP)
			else:
				b.quad(p00, p10, p11, p01, sh, Vector3.UP)
	b.fog = 1.0
	var opts := parse_args()
	TowerHaze.init_from_args(opts)
	TowerHaze.apply(b.root, opts)
	# --inside-check: once every region is built (next frame), give each opaque mesh of the
	# whole world a magenta back-face twin, so open shells and inside-out faces show magenta.
	if opts.has("inside-check") and b.root.is_inside_tree():
		var world: Node = b.root.get_parent()
		b.root.get_tree().process_frame.connect(func(): _inside_check(world), CONNECT_ONE_SHOT)


static func _inside_check(world: Node) -> void:
	if world == null or not is_instance_valid(world):
		return
	var sh := Shader.new()
	# a tiny depth push away from the camera (reverse z), so back faces never win depth ties on
	# silhouette edges they share with front faces (as in openworld/gen/city_gen.gd)
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid vertex() { POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z -= 2e-6 * POSITION.w; }\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var n := 0
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not (String(mi.name) in ["surfaces", "windows"]):
			continue
		var twin := MeshInstance3D.new()
		twin.name = "inside_check"
		twin.mesh = mi.mesh
		twin.material_override = mat
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(twin)
		n += 1
	print("[tower] inside check on %d meshes" % n)


## The backdrop's colour at distance r from the tower axis: the sky's below-horizon ramp at the
## angle the point is seen at from LookParams.BACKDROP_EYE above the slab.
static func backdrop_col(r: float) -> Color:
	var el := rad_to_deg(atan2(float(LookParams.BACKDROP_EYE), maxf(r, 1.0)))
	var t := smoothstep(0.0, 60.0, el)
	return Color(LookParams.SKY["below"]).lerp(Color(LookParams.SKY["below_low"]), t)


static func parse_args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return d
