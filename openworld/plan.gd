extends RefCounted
## THE PLAN of the open world (statics only). Other scripts preload this; do not instantiate.
##
## Axes: x east, d = depth NORTH, world z = -d, y up. The city is centred on the origin.
## Grid of COLS x ROWS lots of LOT m, side canyons SIDE m, one main canyon MAIN m running
## east-west between row index MAIN_AFTER_ROW - 1 and MAIN_AFTER_ROW (rows "3" and "4").
## Lot names: column letter A..H (west to east) + row number 1..6 (north to south).
## LAYERS (the vertical model): ONE tall stack of LAYER_COUNT walkable layers. layer_y(0) = 0;
## the gap above layer i is LAYER_STEPS[i] * tune.layer_gap (uneven on purpose). Below layer 0
## the towers run down tune.depth metres to the ground (ground_y()); a cloud deck (bank 0) far
## down hides where the city ends. Above the top layer the crowns rise into a thin veil (bank 1).
## Thirds of the stack are the zones: 0 lower, 1 middle, 2 top.
## The old three-level functions (level_y / level_at / level_name / district_levels, tune.gap)
## are SHIMS kept only until every consumer uses layers; do not use them in new code.

const LOT := 120.0
const SIDE := 30.0          # side canyon width
const MAIN := 90.0          # main canyon width, runs east-west
const COLS := 8             # A..H, west to east
const ROWS := 6             # 1..6, NORTH to south (row index 0 = row "1" = northmost)
const MAIN_AFTER_ROW := 3   # the main canyon lies between row index 2 and 3
const EYE := 1.7
const OUTER_RINGS := 3
const LAYER_COUNT := 8
const LAYER_STEPS := [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # gap above layer i, x tune.layer_gap
const SPAWN_LAYER := 3
## The spawn stands on a guaranteed bridge across the main canyon between D3 and D4 (it exists
## at SPAWN_LAYER and at the top layer): the centre of column D, the middle of the main canyon.
const SPAWN_X := -75.0
const SPAWN_D := 0.0
const SPAWN_BRIDGE_W := 6.0
const DISTRICTS := {        # "layers": walkable layer indices 0..LAYER_COUNT-1 ("levels" = old shim)
	"Kreuzung": {"lots": ["D3", "E3", "D4", "E4"], "layers": [2, 3, 4], "levels": [0, 1]},
	"Kasino": {"lots": ["G1"], "layers": [6, 7], "levels": [1, 2]},
	"Mordhaus": {"lots": ["B2"], "layers": [4], "levels": [1]},
	"Maschinenhalle": {"lots": ["B5", "C5"], "layers": [0, 1], "levels": [0]},
	"Hangar": {"lots": ["G4"], "layers": [1, 4, 7], "levels": [0, 1, 2]},
}

const PITCH := LOT + SIDE                                    # 150
const X0 := -(COLS * LOT + (COLS - 1) * SIDE) * 0.5           # -585 (west edge)
const D_TOP := (ROWS * LOT + (ROWS - 2) * SIDE + MAIN) * 0.5  # 465 (north edge)
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

## layer_gap = base spacing of the walkable layers (m), depth = how far the towers run down
## below layer 0 to the ground, veil_up = how far above the top layer the upper veil sits,
## decor = 0 show / 1 hide / 2 highlight the decoration-only buildings. "gap" is a dead shim.
## Live tuning values. Command line: --ow-gap=200, --ow-seed=3, --ow-labels=0, ...
## Clouds (gen/clouds.gd), one translucent deck per haze bank, placed by bank(i): --ow-clouds=0
## turns the cloud pass off, cloud_cover 0..1 (share of the deck that is cloud, the rest are gaps),
## cloud_height = how far the billows rise above the bank centre (m), cloud_scale = big lobe size
## (m), cloud_density = extinction per m inside the cloud (opacity), --ow-perf prints the GPU time.
static var tune := {"layer_gap": 80.0, "depth": 450.0, "veil_up": 180.0, "decor": 0, "gap": 280.0, "bank_density": 0.009, "bank_half": 55.0, "bank_soft": 40.0, "base_density": 0.0007, "seed": 1, "labels": true,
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


## Height of walkable layer i (0..LAYER_COUNT-1). Layer 0 is at y 0.
static func layer_y(i: int) -> float:
	var g := float(tune["layer_gap"])
	var y := 0.0
	for k in clampi(i, 0, LAYER_COUNT - 1):
		y += float(LAYER_STEPS[k]) * g
	return y


## Index of the layer nearest to height y.
static func layer_at(y: float) -> int:
	var best := 0
	var bd := INF
	for i in LAYER_COUNT:
		var dd := absf(layer_y(i) - y)
		if dd < bd:
			bd = dd
			best = i
	return best


## "L1" .. "L8" (1-based for people).
static func layer_label(i: int) -> String:
	return "L%d" % (clampi(i, 0, LAYER_COUNT - 1) + 1)


## Third of the stack a layer belongs to: 0 lower, 1 middle, 2 top.
static func zone_of(i: int) -> int:
	return clampi(int(floor(float(clampi(i, 0, LAYER_COUNT - 1)) * 3.0 / float(LAYER_COUNT))), 0, 2)


static func zone_name(z: int) -> String:
	return ["lower", "middle", "top"][clampi(z, 0, 2)]


static func top_y() -> float:
	return layer_y(LAYER_COUNT - 1)


## The ground, tune.depth below layer 0. Never meant to be seen from the layers.
static func ground_y() -> float:
	return -float(tune["depth"])


## Walkable layer indices of the lot's district, [] if none.
static func district_layers(c: int, r: int) -> Array:
	var k := district_of(c, r)
	if k == "":
		return []
	return (DISTRICTS[k]["layers"] as Array).duplicate()


## Cloud / haze bank i: (y_centre, half thickness, density per m, soft edge).
## 0 = the deep cloud deck two thirds of the way down to the ground (it hides the end),
## 1 = the thin veil above the top layer.
static func bank(i: int) -> Vector4:
	var half := float(tune["bank_half"])
	var dens := float(tune["bank_density"])
	var soft := float(tune["bank_soft"])
	if i <= 0:
		return Vector4(ground_y() * 0.67, half, dens, soft)
	return Vector4(top_y() + float(tune["veil_up"]), half * 0.7, dens * 0.5, minf(soft, half * 0.7))


# --- SHIMS for the old three-level model (remove once nothing calls them) -----------------

## shim: 0 = ground, 1 = the spawn layer, 2 = the top layer.
static func level_y(i: int) -> float:
	if i <= 0:
		return ground_y()
	if i == 1:
		return layer_y(SPAWN_LAYER)
	return top_y()


## shim: nearest of the three shim levels.
static func level_at(y: float) -> int:
	var best := 0
	var bd := INF
	for i in 3:
		var dd := absf(level_y(i) - y)
		if dd < bd:
			bd = dd
			best = i
	return best


static func level_name(i: int) -> String:
	return ["ground", "mid", "top"][clampi(i, 0, 2)]


## Stable non-negative hash of tune.seed and the lot (also for lots outside the grid).
static func lot_seed(c: int, r: int) -> int:
	var h: int = int(tune["seed"]) * 0x9E3779B1 + c * 0x85EBCA6B + r * 0xC2B2AE35
	h = (h ^ (h >> 16)) * 0x7FEB352D
	h = (h ^ (h >> 15)) * 0x846CA68B
	h = h ^ (h >> 16)
	return h & 0x7FFFFFFF
