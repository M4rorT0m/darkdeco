extends Node3D
## CHAINS: the chains hanging out of the darkness overhead, at several depths. Each one is
## a slow pendulum pivoting far above the frame, pushed by a draught that comes and goes:
## a gentle swing left/right in the picture plane plus a little toward/away from the
## camera, hook trailing. Flat shapes like everything else (a thin dark strip + a hook).
## Pure function of Sim.t (shots at any --time are reproducible).

const Sim = preload("res://scripts/sim.gd")
const B = preload("res://scripts/builder.gd")

## [u px, hook row v px, depth m, phase]
const CHAINS := [
	[742.0, 300.0, 30.2, 0.0],
	[598.0, 352.0, 70.0, 1.7],
	[470.0, 228.0, 130.0, 3.1],
	[1290.0, 210.0, 44.0, 4.4],
	[1012.0, 396.0, 48.6, 2.3],
]
const PIVOT_V := -400.0      ## px row of the (unseen) pivot, far above the frame
const GRAV := 9.8

var _nodes: Array = []       ## [node, pivot (world), omega, phase, amp]


func setup(world, _opts: Dictionary) -> void:
	for ch in CHAINS:
		var u: float = ch[0]
		var v_end: float = ch[1]
		var d: float = ch[2]
		var n := Node3D.new()
		n.name = "Chain"
		add_child(n)
		var b = world.new_builder(n, "chain")
		var fw: float = clampf(0.3 + d / 600.0, 0.0, 1.0)
		var sh := {"all": "#0b1115", "fog": fw, "light": 0.0}
		var w: float = clampf(60.0 / d, 1.0, 2.2)
		b.poly_px([Vector2(u, PIVOT_V), Vector2(u + w, PIVOT_V), Vector2(u + w, v_end), Vector2(u, v_end)], d, sh)
		var hk: float = clampf(300.0 / d, 3.0, 9.0)
		b.poly_px([Vector2(u - hk * 0.2, v_end), Vector2(u + w + hk * 0.2, v_end), Vector2(u + w + hk * 0.2, v_end + hk),
			Vector2(u - hk * 0.6, v_end + hk), Vector2(u - hk * 0.6, v_end + hk * 0.6), Vector2(u - hk * 0.2, v_end + hk * 0.6)], d, sh)
		b.commit()
		var pivot: Vector3 = B.P(u + w * 0.5, PIVOT_V, d)
		var tip: Vector3 = B.P(u + w * 0.5, v_end, d)
		var length: float = maxf(pivot.y - tip.y, 1.0)
		# a real pendulum's pace for its length, a bit quicker (lighter, swaying in a draught)
		var omega: float = sqrt(GRAV / length) * 1.6
		# amplitude: the hook swings up to ~12 px on screen (less when the draught drops)
		var amp: float = clampf(12.0 * d / B.F / length, 0.002, 0.06)
		_nodes.append([n, pivot, omega, float(ch[3]), amp])
	_process(0.0)


## the draught: comes and goes slowly, never quite still
static func wind(t: float) -> float:
	return 0.65 + 0.35 * sin(t * 0.21 + 0.7) * sin(t * 0.13 + 2.1)


func _process(_delta: float) -> void:
	var t: float = Sim.t
	var gust: float = wind(t)
	for e in _nodes:
		var n: Node3D = e[0]
		var pivot: Vector3 = e[1]
		var w: float = e[2]
		var ph: float = e[3]
		var amp: float = e[4] * gust
		# side swing (about the view axis) + a smaller, slower fore/aft swing
		var a_z: float = amp * (sin(w * t + ph) + 0.25 * sin(2.3 * w * t + ph * 1.7))
		var a_x: float = amp * 0.4 * sin(0.8 * w * t + ph + 1.3)
		var basis := Basis(Vector3(0, 0, 1), a_z) * Basis(Vector3(1, 0, 0), a_x)
		n.transform = Transform3D(basis, pivot - basis * pivot)
