extends RefCounted
## Shared metre-space layout. d means -world.z; these are design extensions of city.
const RAIL_ORIGIN := Vector3(-24.39130434782609, 0.0, -95.65217391304348)
const RAIL_DIR := Vector3(0.8322828161218685, 0.0, -0.5543512550614927)
const RAIL_ACROSS := Vector3(-0.5543512550614927, 0.0, -0.8322828161218685)
const BANK_NEAR_W := -29.0
const BANK_PATH_OUTER_W := -23.0
const BANK_FAR_W := 61.0
const MAIN_X_EDGE := 14.77
const MAIN_X_WALL := 23.8
const LEFT_X_WALL := -14.4
const LEFT_X_EDGE := -9.8

static func bank_depth(x: float, w: float = BANK_NEAR_W) -> float:
	return 111.89827429609446 + 0.6660611565243717 * x + w / RAIL_DIR.x

static func point_on_bank(x: float, w: float = BANK_NEAR_W, y: float = 0.0) -> Vector3:
	return Vector3(x, y, -bank_depth(x, w))

static func bank_point(s: float, w: float, y: float = 0.0) -> Vector3:
	return RAIL_ORIGIN + RAIL_DIR * s + RAIL_ACROSS * w + Vector3.UP * y
