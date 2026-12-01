extends RefCounted
## Look of the open world: city haze colour, thin base fog, old exponential height term OFF
## (hdensity 0: with the scene-1 value the deep layers would be opaque).
## The haze banks are set separately by openworld/gen/haze.gd.

const FOG := {
	"color_low": "#3c5764",
	"color_high": "#3c5764",
	"color_y0": -300.0,
	"color_y1": 300.0,
	"density": 0.0007,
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

## Sky (openworld/shaders/sky.gdshader via gen/haze.gd): virtual thickness in m of the thin base
## haze the sky is seen through (optical depth base_density * this / sin(elevation)), so the
## horizon melts into the fog colour the far geometry fades to.
const SKY_BASE_HEIGHT := 60.0

## Cloud decks (openworld/shaders/clouds.gdshader via gen/haze.gd), sRGB. top: lit upper lobes,
## fold: creases and shadowed sides, under: the underside seen from below. light: the soft
## painterly light direction (toward the light, normalised in haze.gd), half: the decks' own half
## thickness (m; the fog bank round the deep deck is thicker). Opacity, cover and size are live
## tuning values (Plan.tune cloud_*).
const CLOUDS := {
	"half": 45.0,
	"top": "#7d7b7a",
	"fold": "#3d4c56",
	"under": "#46535e",
	"light": Vector3(0.6, 0.32, -0.3),
}

## Sky streaks (openworld/shaders/sky.gdshader), sRGB: high (near the zenith), mid, low.
const STREAKS := ["#5c393d", "#603d41", "#634449"]
