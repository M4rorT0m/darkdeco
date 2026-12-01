extends Node3D
## The moving news ticker of THE COURIER: the lit dots of front.gd's headline loop (TICK_LOOP)
## scroll slowly round the band, one dot column every STEP seconds, continuous across the four
## faces (south -> east -> north -> west, the text moving left as you read it).
## front.gd draws the housing, the panel and every dot in its unlit tone, plus a STATIC copy of the
## lit dots in its own mesh (material meta "press_ticker_static"); this actor hides that copy and
## draws the lit dots itself, one MultiMesh per face (the dot quad and its material come from a
## DecoBuilder, so the colour is the same painted LIT_HOT). Without this actor the static text
## stays. --no-ticker-scroll keeps it static.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.

const Plan = preload("res://press/plan.gd")
const Front = preload("res://press/regions/front.gd")
const Letters = preload("res://press/letters.gd")
const Sim = preload("res://scripts/sim.gd")

const STEP := 0.16           ## seconds per dot column (about 0.8 s per character, 3 m/s)

var faces: Array = []        ## [MultiMesh, layout entry]
var offset := -1
var cols_total := 1


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-ticker-scroll"):
		return
	cols_total = Front.tick_loop_cols()
	# one dot quad (facing +z, centred) built with the scene's painted surface material
	var holder := Node3D.new()
	add_child(holder)
	var b = world.new_builder(holder, "ticker_dot")
	b.light = 0.0
	b.fog = 1.0
	var hd := Front.TICK_PITCH * Front.TICK_DOT * 0.5
	b.quad(Vector3(-hd, -hd, 0), Vector3(hd, -hd, 0), Vector3(hd, hd, 0), Vector3(-hd, hd, 0), Plan.LIT_HOT, Vector3(0, 0, 1))
	b.commit()
	var mi: MeshInstance3D = null
	for c in holder.get_children():
		if c is MeshInstance3D:
			mi = c
	if mi == null:
		push_warning("[ticker] no dot mesh")
		return
	var mesh: Mesh = mi.mesh
	var mat: Material = mi.material_override
	holder.queue_free()
	for fl in Front.tick_layout():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = int(fl[3]) * 7
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		faces.append([mm, fl])
	_hide_static.call_deferred()
	offset = posmod(int(floor(Sim.t / STEP)), cols_total)
	_update()
	print("[ticker] scrolling %d columns round the band (%.2f s per column)" % [cols_total, STEP])


## Hide front.gd's static lit dots (they are replaced by the moving ones).
func _hide_static() -> void:
	var stack: Array = [get_tree().root]
	var n_hidden := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var m := (n as MeshInstance3D).material_override
			if m != null and m.has_meta("press_ticker_static"):
				(n as MeshInstance3D).visible = false
				n_hidden += 1
		for c in n.get_children():
			stack.append(c)
	if n_hidden == 0:
		push_warning("[ticker] static ticker dots not found")


## The offset follows the simulation clock (Sim.t), so a --time render shows that moment exactly.
func _process(_delta: float) -> void:
	if faces.is_empty():
		return
	var o := posmod(int(floor(Sim.t / STEP)), cols_total)
	if o != offset:
		offset = o
		_update()


func _update() -> void:
	for fe in faces:
		var mm: MultiMesh = fe[0]
		var fl: Array = fe[1]
		var org: Vector3 = fl[0]
		var rt: Vector3 = fl[1]
		var nn: Vector3 = fl[2]
		var nc: int = fl[3]
		var g0: int = fl[4]
		var basis := Basis(rt, Vector3.UP, nn)
		var k := 0
		for c in nc:
			var g := posmod(g0 + c + offset, cols_total)
			for r in 7:
				if Letters.dot_on(Front.TICK_LOOP, g, r):
					var p := org + rt * (float(c) * Front.TICK_PITCH) + Vector3.UP * (float(6 - r) * Front.TICK_PITCH) + nn * 0.06
					mm.set_instance_transform(k, Transform3D(basis, p))
					k += 1
		mm.visible_instance_count = k
