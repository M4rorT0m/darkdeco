extends "res://cornertest/regions/chasm.gd"
## Drop-in experiment: only the NEAR-canyon part of cornertest's chasm region, so the real open-world
## map supplies everything behind the place. mode (set before build):
##   "b"    the measured towers scene 1 shows below / through the left bridge's arch (area B)
##   "deep" the low towers deep in the canyon (new towers, hidden from the scene 1 camera)
##   "b+deep" both
## Area A (the far towers seen through the viaduct arches) and the west / east / south fields are
## left out: in the open world they would stand inside the main canyon and the lots beyond it.

var mode := "b"


func build(builder) -> void:
	b = builder
	if mode.contains("b"):
		_b_left()
		_b_lower_left()
		_b_middle()
		_b_right()
		_b_slits()
		_place_slits()
	if mode.contains("deep"):
		_field_deep()
	print("[dropin] chasm_near mode '%s': %d measured boxes, %d new towers" % [mode, _boxes.size(), _new.size()])
