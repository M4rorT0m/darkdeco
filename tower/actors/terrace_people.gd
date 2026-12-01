extends Node3D
## Four static figures on the casino terrace (tower/regions/portal.gd), for scale, from the game's
## own rig (scripts/actors/person_rig.gd, 1.84 m to the hat top), as in the reference picture:
## a woman in a long dress and a man in coat and hat at the door, two men in hats at the rail.
## The long dress is the rig's coat with the trousers in the dress colour (wide legs: the skirt
## reads down to the floor). Static: built once, posed standing, no walkers.
##
## LIGHT: the figures stand in the tier's painted light (portal.gd light_sources(), the model in
## tower/light.gd). Each gets the rig's painted key light (detail 1, cfg "key") aimed at the glass,
## in its own copy of the people material: the side facing the light catches a thin warm rim (a
## high terminator, a warm lit_add scaled by the light at the figure), the rest stays a crisp dark
## silhouette. Their long shadows are painted on the floor, away from the glass (overlay polys,
## clipped to the walkable floor), as strong as the light they stand in.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://tower/plan.gd")
const Portal = preload("res://tower/regions/portal.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Light = preload("res://tower/light.gd")

const MAN := {"coat": "#15181b", "hat": "#101112", "skin": "#2a2522", "hand": "#2a2522", "hair": "#0e0c0b",
	"trousers": "#121417", "shoes": "#0c0b0a", "hat_on": true}
const WOMAN := {"coat": "#17141a", "trousers": "#17141a", "shoes": "#0c0b0a", "skin": "#3a312c", "hand": "#3a312c",
	"hair": "#0d0a09", "hat_on": false, "legs_w": 1.0, "torso_w": 0.86, "torso_f": 0.92,
	"hem_front": 0.24, "hem_back": 0.26, "hem_side": 0.27}

## rim: the terminator (N.L) above which a surface counts as lit (high = thin rim), the rim's
## colour (sRGB, added) at full light, a floor so a figure in dim light still keeps a hairline
const RIM_EDGE := 0.42
const RIM_ADD := Color("#c8803c")
const RIM_MIN := 0.12
const SHADOW_SIDE := 0.9         ## the unlit side: barely darker than the base (a silhouette)
## painted floor shadow: colour, opacity at the feet (x the light there), lamp height for its length
const SHADOW_COL := Color("#141a1b")
const SHADOW_A := 0.85
const LAMP_H := 3.0
const SHADOW_MAX := 6.0

var world


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		return
	var y := Plan.terrace_y()
	var e := Plan.HALF_CASINO - Portal.REVEAL       # core plane; the south face's o -> z = e + o
	var h := Plan.HALF_CASINO                         # the face plane (z)
	var r := Plan.TERRACE_R - 1.0                     # the rail men stand just inside the rail
	var placements := [
		# [cfg, feet, yaw (model faces +Z at 0)]
		[WOMAN, Vector3(-1.55, y, e + 1.9), 0.75],
		[MAN, Vector3(1.35, y, e + 2.1), -0.25],
		[MAN, Vector3(r * cos(0.80), y, h + r * sin(0.80)), -1.25],
		[MAN, Vector3((r + 0.1) * cos(0.66), y, h + (r + 0.1) * sin(0.66)), -1.05],
	]
	var srcs: Array = Portal.new().light_sources()
	# the glass' foot centre (front face): where the light comes from, for the key and shadows
	var glass := Vector3(0.0, y + Plan.GLASS_H * 0.4, e + Portal.GLASS_O)
	var shadows := Node3D.new()
	shadows.name = "terrace_shadows"
	add_child(shadows)
	var sb = world.new_builder(shadows, "terrace_shadows")
	var i := 0
	for p in placements:
		var feet: Vector3 = p[1]
		var chest := feet + Vector3(0.0, 1.3, 0.0)
		var key := (glass - chest).normalized()
		var k := clampf(Light.k_at(srcs, chest, key, 0.0), 0.0, 1.0)
		var cfg: Dictionary = (p[0] as Dictionary).duplicate()
		cfg["detail"] = 1
		cfg["key"] = key
		var rig: Node3D = PersonRig.new()
		rig.name = "terrace_figure_%d" % i
		# its own people material (the rig takes world.mats["person"]): the key and rim are per
		# figure, and the scene's other people keep theirs
		var had: bool = world.mats.has("person")
		var saved = world.mats.get("person")
		world.mats["person"] = _rim_material(clampf(RIM_MIN + k, 0.0, 1.0))
		rig.setup(world, cfg)
		if had:
			world.mats["person"] = saved
		else:
			world.mats.erase("person")
		rig.position = feet
		rig.rotation.y = float(p[2])
		add_child(rig)
		_shadow(sb, feet, glass, k)
		i += 1
	sb.commit()
	print("[terrace_people] %d figures on the casino terrace (y %.1f)" % [i, y])


func _rim_material(amount: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/deco_person.gdshader")
	m.set_shader_parameter("key_edge", RIM_EDGE)
	m.set_shader_parameter("shadow_mul", Vector3(SHADOW_SIDE, SHADOW_SIDE, SHADOW_SIDE))
	m.set_shader_parameter("lit_mul", Vector3(1.0, 1.0, 1.0))
	m.set_shader_parameter("lit_add", Vector3(RIM_ADD.r, RIM_ADD.g, RIM_ADD.b) * amount)
	return m


## The figure's long shadow on the floor: from the feet straight away from the glass, its length
## from the lamp height (similar triangles), clipped to the walkable floor (the recess in front of
## the doors and the half-round terrace). Opacity: the light at the feet, fading to the tip.
func _shadow(sb, feet: Vector3, glass: Vector3, k: float) -> void:
	if k < 0.03:
		return
	var away := Vector2(feet.x - glass.x, feet.z - glass.z)
	var dist := away.length()
	if dist < 0.1:
		return
	away /= dist
	var side := Vector2(-away.y, away.x)
	var ln := minf(SHADOW_MAX, 1.84 * dist / maxf(LAMP_H - 1.84, 0.5))
	var f2 := Vector2(feet.x, feet.z)
	var poly := PackedVector2Array([f2 + side * 0.2, f2 + away * ln + side * 0.3, f2 + away * ln - side * 0.3, f2 - side * 0.2])
	var parts := Geometry2D.intersect_polygons(poly, _floor_poly())
	var y := feet.y + 0.05
	var a0 := SHADOW_A * clampf(k * 1.6, 0.0, 1.0)
	for part: PackedVector2Array in parts:
		var pts := PackedVector3Array()
		var cols: Array = []
		for q in part:
			pts.append(Vector3(q.x, y, q.y))
			var t := clampf((q - f2).dot(away) / ln, 0.0, 1.0)
			cols.append(Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, a0 * (1.0 - t) * (1.0 - 0.5 * t)))
		sb.overlay_poly(pts, cols, 1.0, 0.45)


## The walkable floor in plan (x, z): the recess before the doors (inside the innermost reveals
## that reach the floor) and the half-round terrace.
func _floor_poly() -> PackedVector2Array:
	var h := Plan.HALF_CASINO
	var e := h - Portal.REVEAL
	var tr := Plan.TERRACE_R - 0.1
	var poly := PackedVector2Array([Vector2(-Plan.GLASS_W * 0.5, e + 0.1), Vector2(Plan.GLASS_W * 0.5, e + 0.1)])
	var n := 32
	for i in n + 1:
		var ph := PI * float(i) / float(n)
		poly.append(Vector2(tr * cos(ph), h + tr * sin(ph)))
	return poly
