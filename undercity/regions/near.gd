extends RefCounted
## NEAR: the black frame of the view, 13-15 m from the camera.
##   * left pier  (u < 232) and right pier (u > 1440): monumental slabs out of the top of the
##     frame, frontal faces #0f161c (the painting's near "black"), a narrow lit side face toward
##     the canyon (#15222a / #18252d, like the city's left building and right edge fin).
##   * the foreground wall: a low parapet across the whole bottom (v > 650) - we look over it
##     at the street, never down onto a deck. Its top carries a thin snow line.
## Colors are final (fog 0); nothing up close is lit by lamps.

const B = preload("res://scripts/builder.gd")
const Deco = preload("res://undercity/regions/deco.gd")

const FRONT := "#0f161c"
const FRONT_DEEP := "#0d141a"
const SIDE_L := "#16232b"      # left pier +X face (faces the canyon)
const SIDE_R := "#15282f"      # right pier -X face, the city's teal fin
const WALL := "#10171d"
const SNOW_CAP := "#56686e"


static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


func build(b) -> void:
	_left_pier(b)
	_right_pier(b)
	_wall(b)
	# dead window pairs (the city's left building construction, unlit: nobody lives down here)
	Deco.bay_stack(b, 110.0, 158.0, 200.0, 170.0, 250.0, 2, 13.0, 10.0, 8.0, 3, 0.0)
	Deco.bay_stack(b, 1478.0, 1520.0, 352.0, 102.0, 150.0, 3, 13.2, 8.0, 7.0, 2, 0.0)


## frontal slab whose face covers px u0..u1 (v from far above to far below) at depth d, with
## its side face toward the vanishing point running back to depth d1
func _slab(b, u0: float, u1: float, d: float, d1: float, front, side) -> void:
	var a: Vector3 = B.P(u0, 1400, d)
	var c: Vector3 = B.P(u1, -900, d)
	b.box_d(a.x, c.x, a.y, c.y, d, d1, {"all": front, "front": front, "left": side, "right": side, "fog": 0.0, "light": 0.0})


func _left_pier(b) -> void:
	# main slab, lit +X face 232 -> ~258 px
	_slab(b, -900, 232, 13.0, 14.0, FRONT, SIDE_L)
	# a stepped base at its foot (setback), slightly lighter front
	_slab_px(b, -900, 262, 520, 12.4, 13.2, "#111a20", "#1a2830")


func _right_pier(b) -> void:
	_slab(b, 1440, 2600, 13.2, 13.8, FRONT, SIDE_R)
	# recessed dark panel + a thin fin (art-deco verticals)
	_slab(b, 1530, 1600, 13.15, 13.3, FRONT_DEEP, FRONT_DEEP)


## frontal block covering px u0..u1, from row v_top down past the frame, depth d..d1
func _slab_px(b, u0: float, u1: float, v_top: float, d: float, d1: float, front, side) -> void:
	var a: Vector3 = B.P(u0, 1400, d)
	var c: Vector3 = B.P(u1, v_top, d)
	b.box_d(a.x, c.x, a.y, c.y, d, d1, {"all": front, "front": front, "left": side, "right": side, "top": SNOW_CAP, "fog": 0.0, "light": 0.0})


func _wall(b) -> void:
	# parapet: front face top at v 652 (d 14.5), 0.22 m thick -> its snowy top shows as ~3 px line
	var d0 := 14.5
	var d1 := 14.72
	var top: Vector3 = B.P(0, 652, d0)
	b.box_d(-60.0, 60.0, -3.0, top.y, d0, d1, {"all": WALL, "front": WALL, "top": SNOW_CAP, "fog": 0.0, "light": 0.0})
