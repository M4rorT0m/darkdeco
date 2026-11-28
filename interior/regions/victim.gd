extends RefCounted
## VICTIM (static props): the knife in her chest and the blood on the floorboards. The body
## itself is the game's own figure (scripts/actors/person_rig.gd) laid on its back
## (interior/actors/people.gd). Flat shapes: a black handle with a steel bolster catching the
## lamp, a hard-edged dark-red pool spreading toward us across the boards.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

## chest point (where the blade enters), measured on the laid-down rig
const CHEST := Vector3(K.BODY_FEET_X - 1.2, K.FLOOR + 0.30, -K.BODY_D + 0.03)


func build(b) -> void:
	_blood(b)
	_dress(b)
	_knife(b)


func _blood(b) -> void:
	var y := K.FLOOR + 0.005
	# a dark pool spreading from under her side toward us: a smooth blob of a few lobes
	var c := Vector3(CHEST.x - 0.08, y, CHEST.z + 0.14)
	var pts := PackedVector3Array()
	var n := 40
	for i in n:
		var a: float = TAU * float(i) / n
		var r: float = 1.0 + 0.16 * sin(3.0 * a + 0.7) + 0.08 * sin(5.0 * a + 2.1)
		pts.append(c + Vector3(cos(a) * 0.55 * r, 0.0, sin(a) * 0.26 * r))
	b.poly(pts, K.S("#380e0e"), Vector3.UP)
	# glossy rim: the lamp's reflection, a thin crescent on the far edge
	var hl := PackedVector3Array()
	for i in 13:
		var a2: float = PI + PI * float(i) / 12.0
		hl.append(c + Vector3(cos(a2) * 0.3, 0.001, sin(a2) * 0.12))
	for i in range(12, -1, -1):
		var a3: float = PI + PI * float(i) / 12.0
		hl.append(c + Vector3(cos(a3) * 0.27, 0.001, sin(a3) * 0.1))
	b.poly(hl, K.S("#4d1715"), Vector3.UP)


## the wound: a small dark stain on the bodice where the blade goes in (frontal, a hair in
## front of the body's near side, px at d 4.42)
const D_DET := 4.42


func _dress(b) -> void:
	b.poly_px([Vector2(737, 760), Vector2(747, 758), Vector2(757, 760), Vector2(759, 768), Vector2(752, 775),
		Vector2(742, 774), Vector2(736, 768)], D_DET, K.S("#3a1012"))


func _knife(b) -> void:
	var c := CHEST
	var d: float = -c.z
	var tilt := 0.0
	var y_bl: float = c.y + 0.075     # the visible blade ends at the bolster
	var y_top: float = c.y + 0.30
	var k := func(y: float) -> float: return tilt * (y - c.y) / (y_top - c.y)
	# blade: a bright steel wedge going into her chest, a dark spine line
	b.poly(PackedVector3Array([B.Wd(c.x - 0.006, c.y - 0.03, d), B.Wd(c.x + 0.02, c.y - 0.03, d),
		B.Wd(c.x + 0.024 + k.call(y_bl), y_bl, d), B.Wd(c.x - 0.02 + k.call(y_bl), y_bl, d)]), K.S("#c7d1d2"), Vector3(0, 0, 1))
	b.poly(PackedVector3Array([B.Wd(c.x - 0.006, c.y - 0.03, d - 0.001), B.Wd(c.x - 0.0, c.y - 0.03, d - 0.001),
		B.Wd(c.x - 0.013 + k.call(y_bl), y_bl, d - 0.001), B.Wd(c.x - 0.02 + k.call(y_bl), y_bl, d - 0.001)]), K.S("#6b7778"), Vector3(0, 0, 1))
	# bolster (steel, catching the lamp)
	var y_b1: float = y_bl + 0.025
	b.poly(PackedVector3Array([B.Wd(c.x - 0.04 + k.call(y_bl), y_bl, d - 0.002), B.Wd(c.x + 0.045 + k.call(y_bl), y_bl, d - 0.002),
		B.Wd(c.x + 0.045 + k.call(y_b1), y_b1, d - 0.002), B.Wd(c.x - 0.04 + k.call(y_b1), y_b1, d - 0.002)]), K.S("#aab7b8"), Vector3(0, 0, 1))
	# handle: black, a lit right edge, a steel cap
	b.poly(PackedVector3Array([B.Wd(c.x - 0.022 + k.call(y_b1), y_b1, d), B.Wd(c.x + 0.026 + k.call(y_b1), y_b1, d),
		B.Wd(c.x + 0.024 + tilt, y_top, d), B.Wd(c.x - 0.02 + tilt, y_top, d)]), K.S("#0f0b09"), Vector3(0, 0, 1))
	b.poly(PackedVector3Array([B.Wd(c.x + 0.012 + k.call(y_b1), y_b1, d - 0.001), B.Wd(c.x + 0.026 + k.call(y_b1), y_b1, d - 0.001),
		B.Wd(c.x + 0.024 + tilt, y_top - 0.006, d - 0.001), B.Wd(c.x + 0.011 + tilt, y_top - 0.006, d - 0.001)]), K.S("#4a3322"), Vector3(0, 0, 1))
	b.rect_d(c.x - 0.022 + tilt, c.x + 0.026 + tilt, y_top - 0.012, y_top + 0.006, d - 0.004, K.S("#b9c6c6"))
