extends RefCounted
## Studio backdrop of the character sheet: a flat wall behind the figures and a floor band
## below their feet (the figures stand on y = 0 at z = 0, the sheet camera looks down -Z).


func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	var wall := "#1b2024"
	var floor_c := "#12161a"
	b.quad(Vector3(-30, 0, -2), Vector3(30, 0, -2), Vector3(30, 12, -2), Vector3(-30, 12, -2), wall, Vector3(0, 0, 1))
	b.quad(Vector3(-30, -6, -2), Vector3(30, -6, -2), Vector3(30, 0, -2), Vector3(-30, 0, -2), floor_c, Vector3(0, 0, 1))
