extends RefCounted
## Look of the casino (format: scripts/look_params.gd). No engine fog at all (density 0):
## every surface carries its final painted color, and the hall's haze is painted too (lighter
## far layers, veils). POST = the city's filter, unchanged, so it is the same painting.

const FOG := {
	"color_low": "#3c5764",
	"color_high": "#3c5764",
	"color_y0": -60.0,
	"color_y1": 220.0,
	"density": 0.0,
	"start": 25.0,
	"hdensity": 0.0,
	"href": 0.0,
	"hfalloff": 60.0,
	"max": 0.97,
}

const POST := {
	"blur_px": 0.45,
	"lift": Vector3(0.0, 0.0, 0.0),
	"gamma_rgb": Vector3(1.0, 1.0, 1.0),
	"gain": Vector3(1.0, 1.0, 1.0),
	"saturation": 1.0,
	"contrast": 1.0,
	"pivot": 0.25,
	"grain": 0.0,
	"grain_scale": 1.0,
	"mottle": 0.0,
	"mottle_scale": 90.0,
	"vignette": 0.0,
	"vignette_power": 2.2,
}

const BACKGROUND := "#0b1014"
