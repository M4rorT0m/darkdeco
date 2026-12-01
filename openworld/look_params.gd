extends RefCounted
## Look of the open world: city haze colour, the painting's aerial perspective, old exponential
## height term OFF (hdensity 0: it is relative to world y 0, so the deep layers would be opaque).
## The haze banks are set separately by openworld/gen/haze.gd.
##
## AERIAL PERSPECTIVE (docs/STYLE_BIBLE.md section 4): the base fog starts at `start` and is
## tuned so a near-black wall (#0f161c) climbs to the painting's layer values: about 0.08 luma
## within 30 m, 0.13-0.17 at 80-130 m, 0.20-0.26 at 150-330 m, 0.28-0.31 at 500 m+.
## "below" = haze below the VIEWER (fog.gdshaderinc fog_below): (extra density per m at full
## strength, offset below the eye where it starts, ramp length, unused). It makes everything below
## the eye's layer lighter toward the bottom, so looking down any canyon the haze rises from below
## (the painting's canyon floor is the lightest architecture in the frame). scripts/builder.gd
## fog_amount mirrors it, so the hand-built lots pre-compensate against the same fog.
## "dquant" = depth flats (fog.gdshaderinc fog_dquant): the fogged distance is quantised in steps
## of 0.22 in ln(distance), so each flat is 25 % farther and about 5-10/255 lighter than the one in
## front (the painting's layer steps) instead of one smooth ramp; also mirrored by builder.gd.
## Plan.tune base_density / below_* default to these values (live tuning: --ow-base_density=...).

const FOG := {
	"color_low": "#3c5764",
	"color_high": "#3c5764",
	"color_y0": -300.0,
	"color_y1": 300.0,
	"density": 0.002,
	"start": 25.0,
	"hdensity": 0.0,
	"href": 0.0,
	"hfalloff": 60.0,
	"max": 0.7,
	"below": Vector4(0.008, 10.0, 150.0, 0.0),
	"dquant": 0.22,
}

## The sky keeps the old thin base haze (density x SKY_BASE_HEIGHT), so the red notch is not
## eaten by the denser city fog.
const SKY_HAZE_DENSITY := 0.0008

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
