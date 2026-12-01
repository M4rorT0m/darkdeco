extends RefCounted
## Decoration-only buildings (never walkable): everything goes into ctx.decor (see gen/city_gen.gd),
## which the player can show, hide or highlight (Plan.tune.decor).
##  * gen/backdrop_depth.gd: depth dressing inside the grid (bases, ribs, window columns,
##    free-standing towers, viaducts and crossings below and between the layers),
##  * gen/backdrop_outer.gd: the outer city, six rings of lots around the grid,
##  * gen/backdrop_far.gd:   the far skyline, three rings of big silhouettes 1.5-4.5 km out.

const Depth = preload("res://openworld/gen/backdrop_depth.gd")
const Outer = preload("res://openworld/gen/backdrop_outer.gd")
const Far = preload("res://openworld/gen/backdrop_far.gd")
const DK = preload("res://openworld/gen/deco_kit.gd")


static func emit(ctx: Dictionary) -> void:
	var b = ctx["decor"]
	var t0 := Time.get_ticks_usec()
	DK.begin()
	Depth.emit(ctx)
	var t1 := Time.get_ticks_usec()
	var v1: int = DK.pending()
	var w1: int = (b.win.size() + DK.pending_win())
	Outer.emit(ctx)
	var t2 := Time.get_ticks_usec()
	var v2: int = DK.pending()
	var w2: int = (b.win.size() + DK.pending_win())
	Far.emit(ctx)
	var v3: int = DK.pending()
	DK.flush(b)
	var t3 := Time.get_ticks_usec()
	print("[backdrop] depth %d ms (%d verts, %d win verts) %s | outer %d ms (%d, %d) %s | far %d ms (%d, %d) %s" % [
		_ms(t0, t1), v1, w1, str(Depth.stats), _ms(t1, t2), v2 - v1, w2 - w1, str(Outer.stats),
		_ms(t2, t3), v3 - v2, (b.win.size() + DK.pending_win()) - w2, str(Far.stats)])


static func _ms(a: int, b: int) -> int:
	return roundi(float(b - a) / 1000.0)
