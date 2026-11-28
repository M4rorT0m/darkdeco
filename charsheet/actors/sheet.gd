extends Node3D
## The character sheet's figures: the game's own rig (scripts/actors/person_rig.gd) with the
## detective's colours, as a turnaround row on y = 0, z = 0, 0.95 m apart:
##   front, 3/4, profile (facing screen-right), back, walking (profile), walking away
## Options (after `--`):
##   --sheet-detail=N     rig detail level (0 = the plain figure, 1 = painted light, 2 = +
##                        tailoring, 3 = + shaped head and hair); default 3
##   --sheet-brim=K       hat brim scale (default: the detective's)
##   --sheet-hat=0        hat off
##   --sheet-coat=#hex    coat colour (default the game's near-black #16191c)
##   --sheet-key=x,y,z    key light direction (toward the light)
##   --sheet-skin=#hex    skin colour

const PersonRig = preload("res://scripts/actors/person_rig.gd")

const SPACING := 0.85
const YAWS := [0.0, 40.0, 90.0, 180.0, 90.0, 180.0]


func setup(world, opts: Dictionary) -> void:
	var detail := int(opts.get("sheet-detail", "3"))
	var hat_on := String(opts.get("sheet-hat", "1")) != "0"
	for i in YAWS.size():
		var cfg := {
			"coat": String(opts.get("sheet-coat", "#16191c")), "hat": "#18140f",
			"skin": String(opts.get("sheet-skin", "#8a7466")), "hand": "#826d60", "hair": "#241a14",
			"trousers": "#1a1512", "shoes": "#120d0a",
			"sweater": "#1b1a1e", "shirt": "#8d8a84", "tie": "#4d1b1d",
			"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
			"stride": 0.92, "arm_swing": 9.0, "lean": 1.0, "toe_off": 20.0,
			"detail": detail, "hat_on": hat_on,
			"brim_scale": float(opts.get("sheet-brim", str(PersonRig.DETECTIVE["brim_scale"]))),
		}
		cfg["key"] = Vector3(0.78, 0.42, 0.46)
		if opts.has("sheet-key"):
			var k: Array = Array(String(opts["sheet-key"]).split(",")).map(func(s): return float(s))
			cfg["key"] = Vector3(k[0], k[1], k[2])
		var rig: Node3D = PersonRig.new()
		rig.name = "Rig%d" % i
		rig.setup(world, cfg)
		if i >= 4:
			rig.pose_walk(0.5, 1.0, 1.0)
		else:
			rig.pose_walk(0.0, 0.0, 0.0)
		var holder := Node3D.new()
		holder.name = "Figure%d" % i
		holder.position = Vector3((float(i) - 2.5) * SPACING, 0.0, 0.0)
		holder.rotation = Vector3(0.0, deg_to_rad(float(YAWS[i])), 0.0)
		holder.add_child(rig)
		add_child(holder)
