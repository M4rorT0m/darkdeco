extends RefCounted
## Four smaller versions of the original speeder's exposed engine, under the fenders.
## The familiar open throat, fan, centre bullet, casing bands and ribs are reused intact.
const Nacelle = preload("res://speeder/engine.gd")


static func build(world, geometry: Node3D, rear_x: float, tourer := false) -> void:
	var mounts = world.new_builder(geometry, "turbine_mounts")
	mounts.light = 0.0
	mounts.fog = 0.0
	for side: float in [-1.0, 1.0]:
		for aft: bool in [false, true]:
			var engine := Node3D.new()
			engine.name = "%sTurbine%s" % ["Rear" if aft else "Front", "Right" if side > 0 else "Left"]
			geometry.add_child(engine)
			# Intake projects beyond the swept cover; lower casing remains exposed in profile.
			var inlet := Vector3(rear_x if aft else -4.23, 0.62, side * 1.27)
			engine.scale = Vector3(0.78 if tourer else 0.72, 0.70, 0.70)
			engine.position = inlet - Vector3(-3.38, Nacelle.HEIGHT, 0) * engine.scale
			var b = world.new_builder(engine, "coachwork_turbine")
			b.light = 0.0
			b.fog = 0.0
			Nacelle.build(b, 0.0)
			b.commit()
			for along: float in [0.55, 1.20]:
				mounts.beam(inlet + Vector3(along, 0.27, 0),
					Vector3(inlet.x + along, 1.02 if tourer else 1.14, inlet.z),
					0.11, 0.11, "#29414b")
	mounts.commit()
