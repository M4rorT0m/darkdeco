extends "res://station/kit.gd"
## Part "top" of scene "station": top_y0() (L6) .. cap_y1(), a simple stepped top on the body's
## roof: a setback tier up to L7 with corner piers and a few shallow ribs, then a low cap. No mast,
## no crown show, no light. Plan: station/plan.gd.

const RIB_T := [-14.0, 14.0]
const RIB_W := 3.0
const CORNER_W := 5.0
const PARAPET_H := 3.0


func build(p_b) -> void:
	start(p_b, 9901)
	var y0 := S.top_y0()
	var y1 := S.cap_y0()
	var y2 := S.cap_y1()
	var ht := S.HALF_TIER
	var core_t := ht - 1.2
	c = Vector2.ZERO
	var wsh := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	# the setback tier: core, corner piers, ribs
	block(core_t, core_t, y0, y1 - PARAPET_H, wsh)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = ht - CORNER_W if sx > 0 else -ht
			var d0: float = ht - CORNER_W if sd > 0 else -ht
			box(x0, x0 + CORNER_W, y0, y1, d0, d0 + CORNER_W, psh)
	corner_edges(ht, ht, y0, y1)
	for face in 4:
		for t in RIB_T:
			pier(face, t - RIB_W * 0.5, t + RIB_W * 0.5, core_t, ht - 0.4, y0, y1 - PARAPET_H)
	# a plain parapet band closing the tier
	block(ht - 0.5, ht - 0.5, y1 - PARAPET_H, y1, Callable(self, "band_col"))
	# the cap
	var hc := S.HALF_CAP
	block(hc, hc, y1, y2, wsh)
	corner_edges(hc, hc, y1, y2)
	block(hc - 6.0, hc - 6.0, y2, y2 + 4.0, Callable(self, "band_col"))
