extends Node3D
## The departure board's MOVING LINE: the bottom line of the board (regions/signs.gd) scrolls a
## notice slowly to the left, one dot column every STEP seconds (as press/actors/ticker.gd, the
## game's moving text). The unlit dots of the line are drawn here too, so the line is complete
## with or without motion. Rebuilt when the column offset changes (a few hundred quads).
## --no-board-scroll keeps it still.

const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://station_hall/plan.gd")
const Signs = preload("res://station_hall/regions/signs.gd")
const Letters = preload("res://press/letters.gd")

const TEXT := "PLEASE STAND BACK FROM THE PLATFORM EDGE  *  21:40 CENTRAL NOW BOARDING ON PLATFORM 2  *  "
const STEP := 0.14

var world
var holder: Node3D
var offset := -1
var still := false
var cols_total := 1


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	still = opts.has("no-board-scroll")
	cols_total = TEXT.length() * 6
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var o: int = 0 if still else int(floor(Sim.t / STEP)) % cols_total
	if o == offset:
		return
	offset = o
	if holder != null:
		holder.queue_free()
	holder = Node3D.new()
	holder.name = "Line"
	add_child(holder)
	var b = world.new_builder(holder, "board_line")
	b.fog = 0.0
	b.light = 0.0
	var xf: float = Signs.board_face_x() + 0.01
	var y0: float = Signs.board_line_y(Signs.LINES.size())
	var d0: float = Signs.board_left_d()
	var p: float = Signs.PITCH
	var hd: float = 0.72 * p * 0.5
	var on := {"all": Signs.DOT_ON, "fog": 0.0, "light": 0.0}
	var off := {"all": Signs.DOT_OFF, "fog": 0.0, "light": 0.0}
	var n := Vector3(1, 0, 0)
	for c in Signs.board_cols():
		var tc: int = (c + offset) % cols_total
		for r in 7:
			var lit: bool = Letters.dot_on(TEXT, tc, r)
			var dd: float = d0 + (float(c) + 0.5) * p
			var yy: float = y0 + (6.0 - float(r)) * p
			var q := Vector3(xf, yy, -dd)
			b.quad(q + Vector3(0, -hd, hd), q + Vector3(0, -hd, -hd), q + Vector3(0, hd, -hd), q + Vector3(0, hd, hd), on if lit else off, n)
	b.commit()
