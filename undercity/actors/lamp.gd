extends Node3D
## LAMP: the one bulb still burning down here - a bare bulb on a bracket on R2's big flat wall,
## right of the old portal. It paints a soft warm wash on that wall and a faint pool on the
## snow in front of it (no real light: flat style). It breathes slowly and now and then sags
## and recovers - always smooth, never a hard on/off (pure function of Sim.t).

const Sim = preload("res://scripts/sim.gd")
const B = preload("res://scripts/builder.gd")
const GLOW_DIM := preload("res://undercity/shaders/glow_dim.gdshader")

const BULB_PX := Vector2(1262.0, 404.0)
const D := 51.6          # R2's face is at d 52; the bracket holds the bulb 0.4 m off it

var _mat: ShaderMaterial


func setup(world, _opts: Dictionary) -> void:
	var p: Vector3 = B.P(BULB_PX.x, BULB_PX.y, D)
	# bracket (static, always visible)
	var still := Node3D.new()
	still.name = "Bracket"
	add_child(still)
	var bs = world.new_builder(still, "lamp_bracket")
	var sh := {"all": "#0b1115", "fog": 0.45, "light": 0.0}
	bs.beam(p + Vector3(0.0, 0.55, -0.38), p + Vector3(0.0, 0.55, 0.0), 0.06, 0.06, sh)
	bs.beam(p + Vector3(0.0, 0.55, 0.0), p + Vector3(0.0, 0.12, 0.0), 0.04, 0.04, sh)
	bs.commit()
	# the burning part: bulb, wall wash (on the wall plane), pool on the snow
	var on := Node3D.new()
	on.name = "Bulb"
	add_child(on)
	var bb = world.new_builder(on, "lamp_bulb")
	bb.glow(p, 0.16, "#ffd7a0", 0.9, 2.0, 0.3)
	bb.glow(p, 0.7, "#d88d49", 0.25, 2.4, 0.4)
	bb.glow(Vector3(p.x, p.y - 0.6, -51.97), 2.6, "#b87444", 0.16, 1.8, 0.5, 1.0, 1.5)
	var c := Vector3(p.x, 0.03, -48.6)
	var col := Color("#b97c52")
	for i in 20:
		var a0: float = TAU * i / 20.0
		var a1: float = TAU * (i + 1) / 20.0
		bb.glow_poly(PackedVector3Array([c, c + Vector3(cos(a0) * 2.4, 0, sin(a0) * 1.3), c + Vector3(cos(a1) * 2.4, 0, sin(a1) * 1.3)]),
			[Color(col, 0.16), Color(col, 0.0), Color(col, 0.0)], 0.6, 0.5)
	bb.commit()
	_mat = ShaderMaterial.new()
	_mat.shader = GLOW_DIM
	for n in on.find_children("*", "MeshInstance3D", true, false):
		n.material_override = _mat
	_process(0.0)


static func _smooth_dip(t: float, at: float, width: float) -> float:
	var x: float = absf(t - at) / width
	return 0.0 if x >= 1.0 else (1.0 - x * x) * (1.0 - x * x)


## slow breathing + every ~9 s a soft sag (sometimes a double one), all continuous
static func level(t: float) -> float:
	var k: float = 0.9 + 0.05 * sin(t * 1.3) + 0.03 * sin(t * 3.7 + 1.0)
	var cyc: float = fmod(t, 9.3)
	k -= 0.55 * _smooth_dip(cyc, 6.2, 0.35)
	k -= 0.4 * _smooth_dip(cyc, 6.9, 0.25)
	return clampf(k, 0.2, 1.0)


func _process(_delta: float) -> void:
	_mat.set_shader_parameter("dim", level(Sim.t))
