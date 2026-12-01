extends RefCounted
## Fast emitters and the palette of the open world. Plain Color shades only (fog weight is
## then the builder's default b.fog = 1.0, lamp receptivity b.light).
## Axes: x east, d depth north (world z = -d), y up.

## Tower walls are the painting's near slabs (style bible section 4, layer 0): nearly black
## before fog; the aerial perspective (look_params.gd FOG) lifts them to the painting's layer
## values with distance. The lighter strips are the pilaster fronts (backdrop_depth.gd facades).
const MASS := Color("#0b1116")      # faces looking north/south (+-d)
const MASS_X := Color("#0d151a")    # faces looking east/west (+-x), a step lighter
const ROOF := Color("#0b1116")
const DECK_TOP := Color("#5a6465")
const FASCIA := Color("#0e171b")
const RAIL := Color("#132129")
const GROUND := Color("#1b262c")
const WARM := Color("#d08e4d")

const N_NORTH := Vector3(0, 0, -1)   # +d
const N_SOUTH := Vector3(0, 0, 1)    # -d
const N_EAST := Vector3(1, 0, 0)
const N_WEST := Vector3(-1, 0, 0)
const N_UP := Vector3(0, 1, 0)
const N_DOWN := Vector3(0, -1, 0)


## A closed axis-aligned box as six quads with explicit outward normals. col = +-d faces,
## x_col = +-x faces (null = col), top_col = top face (null = ROOF), bottom face only if `bottom`.
static func box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, col: Color, top_col = null, x_col = null, bottom := false) -> void:
	var xc: Color = col if x_col == null else x_col
	var tc: Color = ROOF if top_col == null else top_col
	var z0 := -d0
	var z1 := -d1
	# north face (d1) and south face (d0)
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, N_NORTH)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), col, N_SOUTH)
	# east (x1) and west (x0)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), xc, N_EAST)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), xc, N_WEST)
	# top
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), tc, N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), tc, N_DOWN)
