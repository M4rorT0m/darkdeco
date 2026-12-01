extends RefCounted
## THE PLAN of the open world (statics only). Other scripts preload this; do not instantiate.
##
## Axes: x east, d = depth NORTH, world z = -d, y up. The city is centred on the origin.
## Grid of COLS x ROWS lots of LOT m, side canyons SIDE m, one main canyon MAIN m running
## east-west between row index MAIN_AFTER_ROW - 1 and MAIN_AFTER_ROW (rows "3" and "4").
## Lot names: column letter A..H (west to east) + row number 1..6 (north to south).
## Levels: level_y(i) = (i - 1) * gap: 0 ground (-gap), 1 mid (0), 2 top (+gap).

const LOT := 120.0
const SIDE := 30.0          # side canyon width
const MAIN := 90.0          # main canyon width, runs east-west
const COLS := 8             # A..H, west to east
const ROWS := 6             # 1..6, NORTH to south (row index 0 = row "1" = northmost)
const MAIN_AFTER_ROW := 3   # the main canyon lies between row index 2 and 3
const EYE := 1.7
const OUTER_RINGS := 3
## The spawn stands on a guaranteed bridge across the main canyon between D3 and D4 (it exists
## at the mid and the top level): the centre of column D, the middle of the main canyon.
const SPAWN_X := -75.0
const SPAWN_D := 0.0
const SPAWN_BRIDGE_W := 6.0
const DISTRICTS := {        # level index: 0 ground, 1 mid, 2 top
	"Kreuzung": {"lots": ["D3", "E3", "D4", "E4"], "levels": [0, 1]},
	"Kasino": {"lots": ["G1"], "levels": [1, 2]},
	"Mordhaus": {"lots": ["B2"], "levels": [1]},
	"Maschinenhalle": {"lots": ["B5", "C5"], "levels": [0]},
	"Hangar": {"lots": ["G4"], "levels": [0, 1, 2]},
}

const PITCH := LOT + SIDE                                    # 150
const X0 := -(COLS * LOT + (COLS - 1) * SIDE) * 0.5           # -585 (west edge)
const D_TOP := (ROWS * LOT + (ROWS - 2) * SIDE + MAIN) * 0.5  # 465 (north edge)
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

## Live tuning values. Command line: --ow-gap=200, --ow-seed=3, --ow-labels=0, ...
## Clouds (gen/clouds.gd), one translucent deck per haze bank, placed by bank(i): --ow-clouds=0
## turns the cloud pass off, cloud_cover 0..1 (share of the deck that is cloud, the rest are gaps),
## cloud_height = how far the billows rise above the bank centre (m), cloud_scale = big lobe size
## (m), cloud_density = extinction per m inside the cloud (opacity), --ow-perf prints the GPU time.
static var tune := {"gap": 280.0, "bank_density": 0.009, "bank_half": 55.0, "bank_soft": 40.0, "base_density": 0.0007, "seed": 1, "labels": true,
		"clouds": true, "cloud_cover": 0.55, "cloud_height": 45.0, "cloud_scale": 260.0, "cloud_density": 0.02, "perf": false}
static var _inited := false


## Once per process: apply --ow-<key>=<value> overrides from the command line.
static func init_once() -> void:
	if _inited:
		return
	_inited = true
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--ow-"):
			continue
		var kv := a.substr(5).split("=", true, 1)
		var k: String = kv[0]
		var v: String = kv[1] if kv.size() > 1 else "1"
		if not tune.has(k):
			push_warning("[plan] unknown tuning key --ow-%s" % k)
			continue
		match typeof(tune[k]):
			TYPE_BOOL:
				tune[k] = not (v.to_lower() in ["0", "false", "off", "no"])
			TYPE_INT:
				tune[k] = int(v)
			_:
				tune[k] = float(v)
	print("[plan] tune ", tune)


## (x, d) extent of the 8 x 6 grid: x -585..585, d -465..465.
static func city_rect() -> Rect2:
	var w := COLS * LOT + (COLS - 1) * SIDE
	var h := ROWS * LOT + (ROWS - 2) * SIDE + MAIN
	return Rect2(X0, -D_TOP, w, h)


## position = (x_min, d_min), size = (LOT, LOT). Valid outside the grid too (same pitch;
## rows north of 0 and south of ROWS-1 continue without a second main canyon).
static func lot_rect(c: int, r: int) -> Rect2:
	var x_min := X0 + c * PITCH
	var d_max := D_TOP - r * PITCH
	if r >= MAIN_AFTER_ROW:
		d_max -= MAIN - SIDE
	return Rect2(x_min, d_max - LOT, LOT, LOT)


## "D3"; "" outside the grid.
static func lot_name(c: int, r: int) -> String:
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return ""
	return LETTERS[c] + str(r + 1)


## (c, r) of the grid lot containing the point, (-1, -1) in a canyon or outside the grid.
static func lot_at(x: float, d: float) -> Vector2i:
	var c := int(floor((x - X0) / PITCH))
	var r: int
	var split := D_TOP - MAIN_AFTER_ROW * PITCH + SIDE   # north edge of the main canyon (45)
	if d >= split - MAIN * 0.5:   # north half
		r = int(floor((D_TOP - d) / PITCH))
	else:
		r = MAIN_AFTER_ROW + int(floor((split - MAIN - d) / PITCH))
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return Vector2i(-1, -1)
	if lot_rect(c, r).has_point(Vector2(x, d)):
		return Vector2i(c, r)
	return Vector2i(-1, -1)


## District name of a grid lot, "" if none.
static func district_of(c: int, r: int) -> String:
	var n := lot_name(c, r)
	if n == "":
		return ""
	for k in DISTRICTS:
		if (DISTRICTS[k]["lots"] as Array).has(n):
			return k
	return ""


## Walkable level indices of the lot's district, [] if none.
static func district_levels(c: int, r: int) -> Array:
	var k := district_of(c, r)
	if k == "":
		return []
	return (DISTRICTS[k]["levels"] as Array).duplicate()


## (i - 1) * gap: ground -gap, mid 0, top +gap.
static func level_y(i: int) -> float:
	return (i - 1) * float(tune["gap"])


## Index (0..2) of the level nearest to height y.
static func level_at(y: float) -> int:
	return clampi(int(round(y / float(tune["gap"]))) + 1, 0, 2)


static func level_name(i: int) -> String:
	return ["ground", "mid", "top"][clampi(i, 0, 2)]


## Haze bank i (0: between ground and mid, 1: between mid and top):
## (y_centre, half thickness, density per m, soft edge).
static func bank(i: int) -> Vector4:
	var g := float(tune["gap"])
	return Vector4((i - 0.5) * g, float(tune["bank_half"]), float(tune["bank_density"]), float(tune["bank_soft"]))


## Stable non-negative hash of tune.seed and the lot (also for lots outside the grid).
static func lot_seed(c: int, r: int) -> int:
	var h: int = int(tune["seed"]) * 0x9E3779B1 + c * 0x85EBCA6B + r * 0xC2B2AE35
	h = (h ^ (h >> 16)) * 0x7FEB352D
	h = (h ^ (h >> 15)) * 0x846CA68B
	h = h ^ (h >> 16)
	return h & 0x7FFFFFFF
