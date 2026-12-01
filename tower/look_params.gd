extends RefCounted
## Look of scene "tower" (user decision 2026-12-01: "remove the fog / haze in front of the building"):
## NO fog on the geometry by default. No base distance fog, no below-the-viewer haze, no haze
## banks, no veil, no depth flats, and fog_max 0, so whatever colour a region writes is the colour
## on screen at every distance (scripts/look.gd hands this FOG to Builder.fog_params, so the
## builder's fogged() / unfog() agree: no fog there either, and the colour-alpha fog weights of
## the kits have nothing to scale).
## The sky stays: tower/shaders/sky.gdshader (the reference's saturated red with dark streaks high
## up, falling through grey-mauve to a teal haze band at the horizon), set by tower/haze.gd.
## Preview of the open world's city haze: game arg --tw-fog=1, or key F in tower/fly_cam.gd
## (tower/haze.gd switches the fog globals to the open world's values and back).

const FOG := {
	"color_low": "#3c5764",
	"color_high": "#3c5764",
	"color_y0": -300.0,
	"color_y1": 300.0,
	"density": 0.0,
	"start": 25.0,
	"hdensity": 0.0,
	"href": 0.0,
	"hfalloff": 60.0,
	"max": 0.0,
	"bank0": Vector4.ZERO,
	"bank1": Vector4.ZERO,
	"below": Vector4.ZERO,
	"dquant": 0.0,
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

const BACKGROUND := "#4f5c64"

## Sky (tower/shaders/sky.gdshader), sRGB. Sampled from tower/reference/concept_exterior.png
## (camera at the terrace, horizon at v ~440: elevation ~ atan((440 - v) / 1000)).
## haze: the teal-grey band at the horizon (#525d65 .. #5b676f just above the cloud sea).
## below / below_low: everything below the horizon is a flat light BACKDROP (not fog: nothing tints
## the building), the reference's cloud-sea value at the horizon, a little darker straight down;
## the backdrop slab at ground_y() (tower/regions/env.gd) uses the same ramp, so its edge never
## shows and the tower reads as a dark silhouette from crown to foot.
const SKY := {
	"haze": "#4f5c64",
	"haze_density": 0.00018,   ## x SKY_BASE_HEIGHT: optical depth at the zenith (melts the last 1-2 deg)
	"below": "#5f6f79",
	"below_low": "#4d5b64",
	"streak_high": "#5c3735",
	"streak_mid": "#633d3a",
	"streak_low": "#5a4443",
}
const SKY_BASE_HEIGHT := 60.0

## The backdrop slab at ground_y() (tower/regions/env.gd): the below-horizon ramp by the angle it
## is seen at from BACKDROP_EYE m above it (the root's foot stands on it).
const BACKDROP_EYE := 900.0
