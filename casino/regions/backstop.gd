extends RefCounted
## BACKSTOP: a huge dark shell around the whole hall (walls far outside the real ones, a
## ceiling, a slab under the floor), so the frame never shows the bare background wherever the
## rail camera looks. The real walls, floor and ceiling are built inside it by their owners.

const K = preload("res://casino/regions/kit.gd")

const X0 := -110.0
const X1 := 90.0
const Z_NEAR := 14.0      ## behind the entry camera
const D_FAR := 420.0
const Y0 := -0.06         ## just under the real floor (y = 0)
const Y1 := 80.0


func build(b) -> void:
	K.begin(b)
	var wall: Dictionary = K.SG(K.BLACK, K.DARK, 40.0, 0.0)
	# faces point INTO the hall
	b.quad(Vector3(X0, Y0, -D_FAR), Vector3(X1, Y0, -D_FAR), Vector3(X1, Y1, -D_FAR), Vector3(X0, Y1, -D_FAR), wall, Vector3(0, 0, 1))
	b.quad(Vector3(X0, Y0, Z_NEAR), Vector3(X0, Y0, -D_FAR), Vector3(X0, Y1, -D_FAR), Vector3(X0, Y1, Z_NEAR), wall, Vector3(1, 0, 0))
	b.quad(Vector3(X1, Y0, Z_NEAR), Vector3(X1, Y0, -D_FAR), Vector3(X1, Y1, -D_FAR), Vector3(X1, Y1, Z_NEAR), wall, Vector3(-1, 0, 0))
	b.quad(Vector3(X0, Y0, Z_NEAR), Vector3(X1, Y0, Z_NEAR), Vector3(X1, Y1, Z_NEAR), Vector3(X0, Y1, Z_NEAR), wall, Vector3(0, 0, -1))
	b.quad(Vector3(X0, Y1, Z_NEAR), Vector3(X1, Y1, Z_NEAR), Vector3(X1, Y1, -D_FAR), Vector3(X0, Y1, -D_FAR), K.S(K.BLACK), Vector3(0, -1, 0))
	b.quad(Vector3(X0, Y0, Z_NEAR), Vector3(X1, Y0, Z_NEAR), Vector3(X1, Y0, -D_FAR), Vector3(X0, Y0, -D_FAR), K.S(K.DARK), Vector3(0, 1, 0))
