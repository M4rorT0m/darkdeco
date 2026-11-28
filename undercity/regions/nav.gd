extends RefCounted
## NAV: invisible colliders. The walkable street is y = 0 between the foreground wall's view
## line (feet stay visible: d >= 25) and the tower line (d <= 45; the machine front at 46.5),
## bounded left / right by the view rays at u 300 and u 1385 (the near piers hide the rest).

const B = preload("res://scripts/builder.gd")

const D_NEAR := 25.0
const D_FAR := 44.6
const U_L := 300.0
const U_R := 1385.0


func build(b) -> void:
	b.solid_box(B.Wd(10.0, -0.25, 40.0), Vector3(120.0, 0.5, 60.0))   # floor
	_wall_d(b, D_NEAR - 0.5)
	_wall_d(b, D_FAR + 0.5)
	_wall_ray(b, U_L, -1.0)
	_wall_ray(b, U_R, 1.0)


func _wall_d(b, d: float) -> void:
	b.solid_box(B.Wd(10.0, 1.5, d), Vector3(120.0, 3.0, 1.0))


## a wall along the view ray through column u, on the outside (side = -1 left, +1 right)
func _wall_ray(b, u: float, side: float) -> void:
	var k: float = (u - B.U0) / B.F
	var d0 := D_NEAR - 2.0
	var d1 := D_FAR + 2.0
	var a := Vector3(k * d0, 0, -d0)
	var c := Vector3(k * d1, 0, -d1)
	var dirv: Vector3 = (c - a).normalized()
	var out := Vector3(-dirv.z, 0, dirv.x) * side
	if out.x * side < 0.0:
		out = -out
	var center: Vector3 = (a + c) * 0.5 + out * 0.5 + Vector3(0, 1.5, 0)
	var basis := Basis(Vector3.UP, atan2(dirv.x, dirv.z))
	b.solid_box(center, Vector3(1.0, 3.0, a.distance_to(c)), basis)
