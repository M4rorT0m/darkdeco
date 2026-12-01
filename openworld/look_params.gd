extends RefCounted
## Look of the open world: city haze colour, thin base fog, old exponential height term OFF
## (hdensity 0: with the scene-1 value the ground level at y = -280 would be opaque).
## The haze banks are set separately by openworld/gen/haze.gd.

const FOG := {
	"color_low": "#3c5764",
	"color_high": "#3c5764",
	"color_y0": -300.0,
	"color_y1": 300.0,
	"density": 0.001,
	"start": 8.0,
	"hdensity": 0.0,
	"href": 0.0,
	"hfalloff": 60.0,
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

const BACKGROUND := "#3c5764"
