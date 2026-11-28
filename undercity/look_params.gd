extends RefCounted
## Look of the undercity (format: scripts/look_params.gd). The city's teal haze, but we are at
## the bottom of the canyon: the mist is denser and LIGHTER low down (the painting's chasm
## haze brightens toward the bottom, #283b49 -> #3a5461) and darker high up, so the feet of
## the towers stand black against a glowing floor of mist. POST = the city's filter.

const FOG := {
	"color_low": "#47646f",
	"color_high": "#0b1217",
	"color_y0": -10.0,
	"color_y1": 230.0,
	"density": 0.0024,
	"start": 6.0,
	"hdensity": 0.0035,
	"href": 0.0,
	"hfalloff": 22.0,
	"max": 0.975,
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

const BACKGROUND := "#3a5461"
