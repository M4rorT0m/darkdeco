extends MeshInstance3D
## Cloud decks of the open world: ONE full-screen pass (openworld/shaders/clouds.gdshader) that
## raymarches both cloud decks (one per haze bank, Plan.bank(i)) against the depth buffer.
## Created once by openworld/gen/haze.gd (Haze.apply), which afterwards only updates parameters
## through configure(). Every frame this node feeds the drift clock (Sim.t, frozen in shots) to
## the cloud shader and the sky shader (sky streaks).
##
## The lobe texture is a periodic Worley field (R: F1 distance, G: random value of the nearest
## cell, used as the lobe's height) computed here synchronously, once per process, so the very first rendered frame already has it (no async NoiseTexture).
##
## --ow-perf: measure the viewport's GPU render time and print the mean of frames 30..39.

const Sim = preload("res://scripts/sim.gd")
const SHADER := "res://openworld/shaders/clouds.gdshader"
const TEX_RES := 128          ## texels per tile side
const CELLS := 6              ## Worley cells per tile side (one cell = one big lobe)

static var _cell_tex: ImageTexture

var mat: ShaderMaterial
var sky_mat: ShaderMaterial
var perf := false
var _frame := 0
var _perf_sum := 0.0
var _perf_n := 0


func _init() -> void:
	name = "Clouds"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	mat = ShaderMaterial.new()
	mat.shader = load(SHADER)
	# drawn after every other transparent (labels, glows), so it fogs them by the depth buffer
	mat.render_priority = Material.RENDER_PRIORITY_MAX
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	if _cell_tex == null:
		_cell_tex = _make_cells(TEX_RES, CELLS, 7)
	mat.set_shader_parameter("cell_tex", _cell_tex)
	mat.set_shader_parameter("cells_per_tile", float(CELLS))
	mat.set_shader_parameter("tex_res", float(TEX_RES))


func _ready() -> void:
	if perf:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(_delta: float) -> void:
	mat.set_shader_parameter("drift_time", Sim.t)
	if sky_mat != null:
		sky_mat.set_shader_parameter("drift_time", Sim.t)
	if perf:
		_frame += 1
		if _frame >= 30 and _frame < 40:
			_perf_sum += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
			_perf_n += 1
		if _frame == 40:
			print("[clouds] gpu frame %.2f ms (mean of %d frames, clouds %s)" % [
				_perf_sum / maxf(_perf_n, 1.0), _perf_n, "on" if visible else "off"])


## p: Dictionary of shader parameter name -> value.
func configure(p: Dictionary) -> void:
	for k in p:
		mat.set_shader_parameter(k, p[k])


## Periodic Worley on a res x res tile of cells x cells cells: R = F1 distance (cell units, ~0..1),
## G = random 0..1 of the nearest cell.
static func _make_cells(res: int, cells: int, seed: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pts := PackedVector2Array()
	var vals := PackedFloat32Array()
	pts.resize(cells * cells)
	vals.resize(cells * cells)
	for j in cells:
		for i in cells:
			pts[j * cells + i] = Vector2(i + rng.randf_range(0.15, 0.85), j + rng.randf_range(0.15, 0.85))
			vals[j * cells + i] = rng.randf()
	var data := PackedFloat32Array()
	data.resize(res * res * 2)
	var k := float(cells) / float(res)
	for y in res:
		var py := (y + 0.5) * k
		var cy := int(py)
		for x in res:
			var px := (x + 0.5) * k
			var cx := int(px)
			var best := 9.0
			var best_v := 0.0
			for dj in range(-1, 2):
				var jj := cy + dj
				var wy := posmod(jj, cells)
				var oy := float(jj - wy)
				for di in range(-1, 2):
					var ii := cx + di
					var wx := posmod(ii, cells)
					var q: Vector2 = pts[wy * cells + wx]
					var dx := q.x + float(ii - wx) - px
					var dy := q.y + oy - py
					var dd := dx * dx + dy * dy
					if dd < best:
						best = dd
						best_v = vals[wy * cells + wx]
			data[(y * res + x) * 2] = sqrt(best)
			data[(y * res + x) * 2 + 1] = best_v
	var img := Image.create_from_data(res, res, false, Image.FORMAT_RGF, data.to_byte_array())
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
