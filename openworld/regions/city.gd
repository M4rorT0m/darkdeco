extends RefCounted
## Thin region: creates the city generator (openworld/gen/city_gen.gd) under the region node.
## world.gd does not pass the game args to regions, so they are parsed here the same way as
## main.gd does (--k=v -> {"k": "v"}, a bare --k -> "1"). The region's own builder stays empty.

const CityGen = preload("res://openworld/gen/city_gen.gd")


func build(b) -> void:
	var gen = CityGen.new()
	gen.name = "CityGen"
	b.root.add_child(gen)
	gen.setup(b.mats, b.registry, parse_args())


static func parse_args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return d
