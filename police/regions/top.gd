extends RefCounted
## Scene "police", part "top": top_y0() .. apex_y(): neck, splay, THE WATCH, radio block, fins.
## FIRST MASSING ONLY (the lead's start file). The part's owner replaces this header with the
## part's design (FORM, LIGHT, KEEP-OUTS) and builds it out; see police/plan.gd PARTS.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	k = PKit.new(b)
	var n := Plan.HALF_NECK
	var h := Plan.HALF_HEAD
	var ys := Plan.splay_y0()
	var yh := Plan.head_y0()
	k.box_edged(-n, n, Plan.top_y0(), ys, -n, n)
	# the splayed soffit: four sloping faces from the neck out to the head (it looks down: DEEP)
	for s in 4:
		var a := float(s) * PI * 0.5
		var ux := Vector3(cos(a), 0.0, sin(a))          # along the face
		var out := Vector3(-sin(a), 0.0, cos(a))        # outward
		var p0 := out * n - ux * n + Vector3(0, ys, 0)
		var p1 := out * n + ux * n + Vector3(0, ys, 0)
		var p2 := out * h + ux * h + Vector3(0, yh, 0)
		var p3 := out * h - ux * h + Vector3(0, yh, 0)
		b.quad(p0, p1, p2, p3, Plan.DEEP, (out * (yh - ys) + Vector3(0, -(h - n), 0)).normalized())
	k.box_edged(-h, h, yh, Plan.head_y1(), -h, h)
	var r := Plan.HALF_RADIO
	k.box_edged(-r, r, Plan.head_y1(), Plan.radio_y1(), -r, r)
	for fx in [-12.0, 0.0, 12.0]:
		k.box(fx - 1.5, fx + 1.5, Plan.radio_y1(), Plan.apex_y() - absf(fx) * 1.2, -9.0, 9.0, k.pier())
