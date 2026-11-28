extends RefCounted
## RIGHT EDGE — the near foreground building on the right of the frame (concept u >= 1399.6,
## full height).  Concept columns (median colors over all rows 0..941):
##   u 1399.6 .. 1488.1   near pier, frontal face            #222e34  (#1f2c32 near the top)
##   u 1488.1 .. 1590.6   recessed dark panel, frontal face  #10171d
##   u 1590.6 .. 1600     thin teal fin = left side face (-X) of the far-right part   #15282f
##   u 1600   .. 1672     far-right part, frontal face       #0f161c
##
## 3D reading: one building whose front steps between d = 14.5 .. 14.8. It hides the near end
## of the main walkway (railing line x 14.77 meets its left silhouette at d ~ 17; the walkway
## slab itself is built on to d = 15 behind it). Its left wall follows the view ray through
## u = 1399.6, i.e. it is seen exactly edge-on from the fixed camera, so the building does not
## spill to the left of u = 1399.6 (shop / walkway / right_upper live there).
## In plan (x, depth) the building occupies x >= K * d with K = (U_LEFT - 530) / 1000.

const U_LEFT := 1399.6        # left silhouette of the building (concept px)
const U_PIER_R := 1488.1      # near pier | dark panel
const U_FIN_R := 1600.0       # teal fin | far-right part (fin's left edge lands at u 1590.3)

const D_PIER := 14.5          # near pier front face (the walkway floor runs to d 15 behind it)
const D_PANEL := 14.78         # recessed dark panel front face (puts the fin edge at u 1590.6)
const D_FAR := 14.65          # far-right part front face (its left side face is the fin)

const Y_BOT := -80.0
const Y_TOP := 120.0
## the building is stacked in horizontal slices so the pier face can carry a vertical drift:
## slice borders at these concept rows (measured on the pier face, d = D_PIER)
const V_LEVELS := [0.0, 260.0, 941.0]

const C_PIER_TOP := "#1f2c32"     # u 1440, v 0..200
const C_PIER := "#222e34"         # u 1440, v 260..941 (#212e34 .. #232f35)
const C_PANEL := "#10171d"        # u 1540, all rows
const C_FIN := "#15282f"          # u 1593..1599, all rows
const C_FAR := "#0f161c"          # u 1630, all rows


func build(b) -> void:
	var prev_light: float = b.light
	b.light = 0.0   # no lamp reaches these faces; keep them exactly at the sampled colors
	_building(b)
	b.light = prev_light


func _building(b) -> void:
	var k: float = (U_LEFT - 530.0) / 1000.0
	var x_pier_l: float = k * D_PIER
	var x_pier_r: float = (U_PIER_R - 530.0) * D_PIER / 1000.0
	var x_fin: float = (U_FIN_R - 530.0) * D_FAR / 1000.0   # far-right part's left face
	var x_end: float = 60.0
	var d_back: float = x_end / k   # where the edge-on left wall reaches x_end
	# plan polygon (x, depth); the dark panel starts hidden behind the pier (u ~ 1470)
	var plan := PackedVector2Array([
		Vector2(x_pier_l, D_PIER),
		Vector2(x_pier_r, D_PIER),
		Vector2(x_pier_r, D_PANEL),
		Vector2(x_fin, D_PANEL),
		Vector2(x_fin, D_FAR),
		Vector2(x_end, D_FAR),
		Vector2(x_end, d_back),
	])
	# world heights of the slice borders (rows measured on the pier face)
	var ys: Array = [Y_TOP]
	for v in V_LEVELS:
		ys.append(5.2 - (float(v) - 440.0) * D_PIER / 1000.0)
	ys.append(Y_BOT)
	for i in range(ys.size() - 1):
		var caps: bool = i == 0 or i == ys.size() - 2
		b.prism_y(plan, float(ys[i + 1]), float(ys[i]), _shade.bind(b), caps)


## Per-vertex color: frontal faces are classified by their depth, the -X face is the fin.
func _shade(p: Vector3, n: Vector3, b) -> Color:
	var d: float = b.depth(p)
	var target: Color
	if n.x < -0.5:
		target = Color(C_FIN)
	elif n.z > 0.5 and absf(d - D_PIER) < 0.01:
		var v: float = b.proj(p).y
		target = Color(C_PIER_TOP).lerp(Color(C_PIER), clampf(v / 260.0, 0.0, 1.0))
	elif n.z > 0.5 and absf(d - D_PANEL) < 0.01:
		target = Color(C_PANEL)
	else:
		target = Color(C_FAR)
	return b.unfog(target, p)
