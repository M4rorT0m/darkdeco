extends RefCounted
## NAV: invisible colliders. The floor (y = FLOOR) between the view line where the feet leave
## the frame (d 3.75) and the back wall (d 7.7), bounded left / right by the view rays at
## u 175 / 1510 (the doorway jambs). The table, the chair and the body are obstacles.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")
const Furn = preload("res://interior/regions/furniture.gd")

const D_NEAR := 3.75
const D_FAR := 7.65


func build(b) -> void:
	b.solid_box(B.Wd(0.0, K.FLOOR - 0.25, 6.0), Vector3(30.0, 0.5, 16.0))
	b.solid_box(B.Wd(0.0, K.FLOOR + 1.5, D_NEAR - 0.5), Vector3(30.0, 3.0, 1.0))
	b.solid_box(B.Wd(0.0, K.FLOOR + 1.5, D_FAR + 0.5), Vector3(30.0, 3.0, 1.0))
	_wall_ray(b, 175.0, -1.0)
	_wall_ray(b, 1510.0, 1.0)
	b.solid_box(B.Wd(K.TABLE.x, K.FLOOR + 0.5, -K.TABLE.z), Vector3(0.9, 1.0, 0.9))
	b.solid_box(B.Wd(Furn.CHAIR_X, K.FLOOR + 0.5, Furn.CHAIR_D + 0.21), Vector3(0.5, 1.0, 0.5))
	b.solid_box(B.Wd((K.BODY_HEAD_X + K.BODY_FEET_X) * 0.5, K.FLOOR + 0.3, K.BODY_D), Vector3(K.BODY_FEET_X - K.BODY_HEAD_X + 0.3, 0.6, 0.55))


## a wall along the view ray through column u, on the outside (side = -1 left, +1 right)
func _wall_ray(b, u: float, side: float) -> void:
	var k: float = (u - B.U0) / B.F
	var d0 := D_NEAR - 2.0
	var d1 := D_FAR + 2.0
	var a := Vector3(k * d0, K.FLOOR, -d0)
	var c := Vector3(k * d1, K.FLOOR, -d1)
	var dirv: Vector3 = (c - a).normalized()
	var out := Vector3(-dirv.z, 0, dirv.x) * side
	if out.x * side < 0.0:
		out = -out
	var center: Vector3 = (a + c) * 0.5 + out * 0.5 + Vector3(0, 1.5, 0)
	var basis := Basis(Vector3.UP, atan2(dirv.x, dirv.z))
	b.solid_box(center, Vector3(1.0, 3.0, a.distance_to(c)), basis)
