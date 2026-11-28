extends Node3D
## PEOPLE of the casino: the game's own figures (scripts/actors/person_rig.gd), never new ones,
## all at the rig's true scale (1.84 m to the hat top).
##   * the player: the same detective as in the city (same cfg, colors, gait), at the spot
##     where he stands in the concept, walking away from the camera toward the poker table.
##     His shadow moves with him: one flat soft dark shape on the floor, thrown away from the
##     chandelier (at his start: toward the lower left of the entry frame, about as long as he
##     is tall); it shortens and fades as he walks into the light at the dais.
##   * the gambler: at the third slot machine (the hall end of the row), facing it, his right
##     hand up at the lever; every few seconds he pulls it.
##   * two watchers at the far balcony railings (concept: left (616, 355), 46 px; right
##     (1307, 385), 33 px), facing the hall with their hands on the rail. Dark silhouettes,
##     a little lighter and bluer with distance, as the concept paints them.
## The hall has no engine fog and no lamps (all light is painted), so the "as seen" colors are
## used directly and the figures read as flat graphic silhouettes.
##   --player-test=SCRIPT   drive the player in shot mode (see scripts/actors/player.gd)

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")
const K = preload("res://casino/regions/kit.gd")
const Slots = preload("res://casino/regions/slots.gd")

## the machine the gambler plays (index into Slots.frames(): 2 = the third, at the hall end)
const GAMBLER_SLOT := 2
## where he stands in the machine's frame: a little toward the lever side, in front of the shelf
const GAMBLER_A := 0.12
const GAMBLER_S := -0.46
## balcony figures: feet (the floors are built by the left / arch owners)
## left: the concept's figure stands at column 616 (not 584 as DESIGN.md lists it), 46 px tall,
## feet at row 355. The left owner's gallery floor is y 6.9 between x -20.6 and its rail at
## x -18.1 (left_wall.gd GX / GE): 0.45 m behind that rail, column 616 is depth 106.7.
const WATCHER_L := Vector3(-18.55, 6.9, -106.7)
## right: pinned (DESIGN.md), concept (1307, 385), on the arch owner's balcony (front edge d 141)
const WATCHER_R := Vector3(13.0, 6.65, -141.8)

## the detective's shadow: world length = SHADOW_K x his distance from the chandelier's foot
## (3.8 m at his start, 187 px in the entry frame), gone inside SHADOW_NEAR
const SHADOW_K := 0.17
const SHADOW_MAX := 4.2
const SHADOW_NEAR := 6.5      ## m from the dais center: no shadow (the dais foot is at 5.9)
const SHADOW_FULL := 14.0     ## m: full strength from here on
const SHADOW_ALPHA := 0.78
const SHADOW_COL := Color("#0c1319")
const SHADOW_Y := 0.02        ## above the floor's inlay (0.004) and the mirror's gloss (0.008)
## The mirror's gloss layers are drawn after the builder's overlays whatever their height
## (render priority 3 and 4 in reflection.gd), so the shadow has a material of its own that is
## drawn last: the overlay shader's look (final sRGB color, alpha) plus one opacity.
const SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float opacity = 1.0;
vec3 s2l(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void fragment() {
	ALBEDO = s2l(COLOR.rgb);
	ALPHA = COLOR.a * opacity;
}
"""

var world
var player: CharacterBody3D
var shadow: MeshInstance3D
var shadow_mat: ShaderMaterial
var gambler: Node3D
var gambler_rig: Node3D
var watchers: Array = []        ## [[rig, time offset], ...]


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_make_player(String(opts.get("player-test", "")))
	_make_shadow()
	_make_gambler()
	# the far figures sit in the haze of the far zone: lighter, bluer silhouettes
	_make_watcher("WatcherLeft", WATCHER_L, {"coat": "#131e26", "hat": "#162028", "skin": "#1e2329", "hair": "#141d24",
		"trousers": "#121c24", "shoes": "#101920"}, 0.0)
	_make_watcher("WatcherRight", WATCHER_R, {"coat": "#18232a", "hat": "#19242b", "skin": "#1e262d", "hair": "#18222a",
		"trousers": "#17212a", "shoes": "#151f27"}, 3.1)
	_pose_npcs(Sim.t)


func _process(_delta: float) -> void:
	_pose_npcs(Sim.t)
	_place_shadow()


func _new_rig(cfg: Dictionary, scl: float) -> Node3D:
	var r: Node3D = PersonRig.new()
	r.name = "Rig"
	r.setup(world, cfg)
	r.scale = Vector3.ONE * scl
	return r


func _flat(cfg: Dictionary) -> Dictionary:
	for k in ["rx_coat", "rx_hat", "rx_skin", "rx_legs", "fog"]:
		cfg[k] = 0.0
	return cfg


func _make_player(test_script: String) -> void:
	# the city's player cfg (scripts/actors/people.gd _make_player); no fog, no lamp light.
	# In this hall he is seen from behind against the light: one near-black silhouette like
	# the concept's figure (coat (550, 690) #111920, hat (562, 580) #0e1519), so the coat takes
	# the concept's tone, the hat and trousers its blue-black ((562, 580) #0e1519, (556, 722)
	# #0b1115), the skin, hands and hair are dark too, and the shirt is dimmed because its
	# collar showed as a pale fleck at the back of the neck. Shoes, sweater and tie are the city's.
	var cfg := {
		"coat": "#10191f", "hat": "#0e1519", "skin": "#1b2127", "hand": "#171d23", "hair": "#0f151a",
		"trousers": "#0b1115", "shoes": "#120d0a",
		"sweater": "#35242a", "shirt": "#2b3138", "tie": "#4d1b1d",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"stride": 0.92, "arm_swing": 9.0, "lean": 3.0, "toe_off": 20.0, "head_pitch": 16.0,
	}
	var rig := _new_rig(cfg, 1.0)
	player = PlayerScript.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92
	# the model faces +Z at yaw 0; he walks away from the camera, toward the table (x 0, d 44)
	var to_table := Vector3(0.0, 0.0, -(K.D_DAIS - 5.0)) - K.WALKER
	player.setup_player(rig, {"pos": K.WALKER, "yaw": atan2(to_table.x, to_table.z), "phase": 0.5}, test_script)


# =====================================================================================
# the detective's shadow
# =====================================================================================

## The shape, in its own frame: it starts at the feet (origin) and runs 1 unit along +Z, a
## wedge that widens away from him (concept: narrow at the heels, about 1 m wide at its end).
## Darkest at the feet, dying away at the tip; the outer quarter of its width is a soft edge.
func _make_shadow() -> void:
	var prof := [[0.0, 0.10, 1.0], [0.12, 0.18, 1.0], [0.4, 0.29, 0.95], [0.7, 0.40, 0.75], [0.88, 0.45, 0.4], [1.0, 0.48, 0.0]]   # [t, half width m, alpha]
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in range(prof.size() - 1):
		var a: Array = prof[i]
		var c: Array = prof[i + 1]
		# across: edge (alpha 0) | core | core | edge
		var xa := [-1.0, -0.72, 0.72, 1.0]
		var al := [0.0, 1.0, 1.0, 0.0]
		for j in 3:
			var p00 := Vector3(float(a[1]) * xa[j], 0.0, a[0])
			var p01 := Vector3(float(a[1]) * xa[j + 1], 0.0, a[0])
			var p10 := Vector3(float(c[1]) * xa[j], 0.0, c[0])
			var p11 := Vector3(float(c[1]) * xa[j + 1], 0.0, c[0])
			var c00 := Color(SHADOW_COL, float(a[2]) * al[j])
			var c01 := Color(SHADOW_COL, float(a[2]) * al[j + 1])
			var c10 := Color(SHADOW_COL, float(c[2]) * al[j])
			var c11 := Color(SHADOW_COL, float(c[2]) * al[j + 1])
			verts.append_array(PackedVector3Array([p00, p01, p11, p00, p11, p10]))
			cols.append_array(PackedColorArray([c00, c01, c11, c00, c11, c10]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = SHADOW_SHADER
	shadow_mat = ShaderMaterial.new()
	shadow_mat.shader = sh
	shadow_mat.render_priority = 6
	shadow = MeshInstance3D.new()
	shadow.name = "PlayerShadow"
	shadow.mesh = mesh
	shadow.material_override = shadow_mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the mirror must not see it (it would mirror a dark shape into the floor a second time):
	# the layer of the mirror's own gloss, which the mirror cameras leave out (reflection.gd)
	shadow.layers = 1 << 19
	add_child(shadow)
	_place_shadow()


## under his feet, pointing away from the chandelier (the hall's axis at the dais)
func _place_shadow() -> void:
	if shadow == null or player == null:
		return
	var p: Vector3 = player.global_position
	var away := Vector3(p.x, 0.0, p.z + K.D_DAIS)
	var dist: float = away.length()
	var k: float = smoothstep(SHADOW_NEAR, SHADOW_FULL, dist)
	shadow.visible = k > 0.003
	if not shadow.visible:
		return
	var dirv: Vector3 = away / dist
	var side := Vector3(dirv.z, 0.0, -dirv.x)
	var length: float = minf(SHADOW_K * dist, SHADOW_MAX)
	# a shorter shadow is a little narrower too
	var wide: float = lerpf(0.7, 1.0, length / SHADOW_MAX)
	shadow.global_transform = Transform3D(Basis(side * wide, Vector3.UP, dirv * length), Vector3(p.x, p.y + SHADOW_Y, p.z) + dirv * 0.05)
	shadow_mat.set_shader_parameter("opacity", SHADOW_ALPHA * k)


# =====================================================================================
# the gambler at the slot machines
# =====================================================================================

## his feet (world) and the direction he faces (into the machine)
static func gambler_spot() -> Array:
	var m: Dictionary = Slots.frames()[GAMBLER_SLOT]
	return [Slots.lp(m, GAMBLER_A, 0.0, GAMBLER_S), -(m.n as Vector3)]


func _make_gambler() -> void:
	# a dark walker like the city's (scripts/actors/people.gd npc1); the hand that holds the
	# lever catches a little of the machines' amber
	var cfg := _flat({
		"coat": "#10181e", "hat": "#0e161c", "skin": "#2b2622", "hand": "#4a3526", "hair": "#0e1418",
		"trousers": "#0f161b", "shoes": "#0b1014",
		"lean": 2.0, "head_pitch": 10.0, "hem_back": 0.2,
	})
	gambler_rig = _new_rig(cfg, 1.0)
	gambler = Node3D.new()
	gambler.name = "Gambler"
	gambler.add_child(gambler_rig)
	var spot: Array = gambler_spot()
	var f: Vector3 = spot[1]
	gambler.position = spot[0]
	gambler.rotation = Vector3(0.0, atan2(f.x, f.z), 0.0)
	add_child(gambler)


## standing at the machine: the right arm (the camera's side) is up at the lever and pulls it
## down every 6 s, the left hand rests on the button shelf
func _pose_gambler(t: float) -> void:
	var breath: float = sin(TAU * t / 4.6)
	gambler_rig.pose_walk(0.25, 0.0, 0.0, {"breath": breath})
	var u: float = fposmod(t + 4.2, 6.0)
	var pull: float = smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.55, 1.5, u))
	gambler_rig._set_arm(0, deg_to_rad(lerpf(98.0, 62.0, pull)), deg_to_rad(lerpf(24.0, 38.0, pull)), deg_to_rad(7.0))
	gambler_rig._set_arm(1, deg_to_rad(38.0), deg_to_rad(52.0), deg_to_rad(3.0))
	gambler_rig.neck.rotation = Vector3(deg_to_rad(8.0 + 4.0 * pull), deg_to_rad(-6.0), 0.0)


# =====================================================================================
# the watchers on the far balconies
# =====================================================================================

func _make_watcher(nm: String, feet: Vector3, colors: Dictionary, t_off: float) -> void:
	var cfg: Dictionary = _flat(colors)
	cfg["lean"] = 3.0
	var rig := _new_rig(cfg, 1.0)
	var holder := Node3D.new()
	holder.name = nm
	holder.add_child(rig)
	holder.position = feet
	# he looks down into the hall, at the table
	var to: Vector3 = Vector3(0.0, 0.0, -K.D_DAIS) - feet
	holder.rotation = Vector3(0.0, atan2(to.x, to.z), 0.0)
	add_child(holder)
	watchers.append([rig, t_off])


## standing still at the railing, both hands on the rail; breathing, a slow turn of the head
func _pose_watcher(rig: Node3D, t: float) -> void:
	rig.pose_walk(0.25, 0.0, 0.0, {"breath": sin(TAU * t / 5.0)})
	for i in 2:
		rig._set_arm(i, deg_to_rad(30.0), deg_to_rad(46.0), deg_to_rad(5.0))
	rig.neck.rotation = Vector3(deg_to_rad(9.0), deg_to_rad(10.0 * sin(TAU * t / 17.0)), 0.0)


func _pose_npcs(t: float) -> void:
	if gambler_rig != null:
		_pose_gambler(t)
	for w in watchers:
		_pose_watcher(w[0], t + float(w[1]))
