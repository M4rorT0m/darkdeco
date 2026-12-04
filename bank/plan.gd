extends RefCounted
## AUREL RESERVE — a public bank and airborne bullion depot.
## DESIGN: a broad, softly faceted stack, with two occupied setbacks and a six-column
## Roman temple on the roof. The 82 m temple stays almost as wide as the upper body;
## its ridge is below L6, well below the city's high towers. No mast or narrow pinnacle.
## Signatures: temple pediment with a balance emblem, AUREL / RESERVE lettering,
## monumental public doorway at L3, sheltered value-transport dock at L4 (east).
## Parts: foundation ground..L1; body L1..L5; terraces at L3/L4; temple L5..ridge.
## Lit: the temple's recessed doors, public portal, air dock and a handful of tall
## window groups. Stone, roof planes and unused glazing stay dark. No engine lights.
## Axes: x east, z south; depth d = -z. All heights follow the open-world layer stack.
const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const EDGE := Color("#6f8b93")
const GLASS := Color("#111c22")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const HALF_FOOT := 58.0
const FOOT_DEPTH := 50.0
const HALF_A := 56.0
const DEPTH_A := 48.0
const HALF_B := 50.0
const DEPTH_B := 40.0
const HALF_C := 43.0
const DEPTH_C := 33.0
const TEMPLE_HALF := 40.0
const TEMPLE_DEPTH := 26.0
const COLUMN_X := [-32.5, -19.5, -6.5, 6.5, 19.5, 32.5]
const PUBLIC_HALF := 48.0
const PUBLIC_OUT := 56.0
const DOCK_OUT := 64.0
const DOCK_Z0 := -15.0
const DOCK_Z1 := 13.0

static func ground_y() -> float:
	return OpenPlan.ground_y()

static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)

static func entry_y() -> float:
	return layer_y(2)

static func dock_y() -> float:
	return layer_y(3)

static func top_y0() -> float:
	return layer_y(4)

static func temple_floor() -> float:
	return top_y0() + 3.0

static func entablature_y() -> float:
	return temple_floor() + 32.0

static func roof_y() -> float:
	return entablature_y() + 9.0

static func ridge_y() -> float:
	return roof_y() + 17.0

static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [top_y0(), 0.7], [ridge_y(), 0.9]]

static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)

static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL

static func tiers() -> Array:
	return [[layer_y(0), entry_y(), HALF_A, DEPTH_A, 11.0],
		[entry_y(), dock_y(), HALF_B, DEPTH_B, 9.0],
		[dock_y(), top_y0(), HALF_C, DEPTH_C, 8.0]]

static func figures() -> Array:
	return [Vector3(-6, entry_y(), 45), Vector3(3, entry_y(), 48),
		Vector3(5, entry_y(), 48.5), Vector3(48, dock_y(), -7),
		Vector3(-12, temple_floor(), 27.5), Vector3(13, temple_floor(), 28)]
