extends RefCounted
## Haze: base fog density, haze banks and the sky. Stub: only the base density; the "Haze"
## package adds the bank globals and installs the sky.

const Plan = preload("res://openworld/plan.gd")


static func apply(_host: Node, _opts: Dictionary) -> void:
	RenderingServer.global_shader_parameter_set("fog_density", float(Plan.tune["base_density"]))
