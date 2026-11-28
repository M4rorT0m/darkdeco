extends RefCounted
## Look of the rooftops scene (same format as scripts/look_params.gd).
##
## The haze stays TEAL like the city's (#3c5764): the red belongs to the sky only. Up here the
## camera is high above the city, so a height fog thickens the haze below y ~ -70 (the deep
## streets dissolve) while things at our level only lose a little contrast with distance.
## Teal haze + red sky (complementary) is the look. POST is the city's filter unchanged.
##   fog amount (planning, tools in the art-lead scratch): d 100 y 0 -> 0.14, d 200 y -40 ->
##   0.32, d 500 y 0 -> 0.55, d 1000 -> 0.80, deep streets (y -150, d 600) -> 0.96.

const FOG := {
	"color_low": "#2a4250",
	"color_high": "#3a5563",
	"color_y0": -260.0,
	"color_y1": 40.0,
	"density": 0.0011,
	"start": 6.0,
	"hdensity": 0.0025,
	"href": -70.0,
	"hfalloff": 45.0,
	"max": 0.985,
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

## never visible (the sky backdrop covers the whole frame); the deep top of the sky
const BACKGROUND := "#3a1418"
