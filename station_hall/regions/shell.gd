extends RefCounted
## SHELL: a huge dark box round the whole scene (walls far outside the hall and the tunnels, a
## lid, a slab under everything), so no rail pose ever shows the bare background. The sky
## cards (sky.gd) stand inside it, the hall inside them. Faces point inward.

const K = preload("res://station_hall/regions/kit.gd")

const X0 := -470.0
const X1 := 470.0
const Z0 := -360.0      ## north
const Z1 := 360.0       ## south (beyond the colonnade's sky card)
const Y0 := -320.0
const Y1 := 620.0


func build(b) -> void:
	K.begin(b)
	var c := K.S(K.BLACK)
	b.quad(Vector3(X0, Y0, Z0), Vector3(X1, Y0, Z0), Vector3(X1, Y1, Z0), Vector3(X0, Y1, Z0), c, Vector3(0, 0, 1))
	b.quad(Vector3(X0, Y0, Z1), Vector3(X1, Y0, Z1), Vector3(X1, Y1, Z1), Vector3(X0, Y1, Z1), c, Vector3(0, 0, -1))
	b.quad(Vector3(X0, Y0, Z0), Vector3(X0, Y0, Z1), Vector3(X0, Y1, Z1), Vector3(X0, Y1, Z0), c, Vector3(1, 0, 0))
	b.quad(Vector3(X1, Y0, Z0), Vector3(X1, Y0, Z1), Vector3(X1, Y1, Z1), Vector3(X1, Y1, Z0), c, Vector3(-1, 0, 0))
	b.quad(Vector3(X0, Y1, Z0), Vector3(X1, Y1, Z0), Vector3(X1, Y1, Z1), Vector3(X0, Y1, Z1), c, Vector3(0, -1, 0))
	b.quad(Vector3(X0, Y0, Z0), Vector3(X1, Y0, Z0), Vector3(X1, Y0, Z1), Vector3(X0, Y0, Z1), c, Vector3(0, 1, 0))
