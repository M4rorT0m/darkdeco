extends RefCounted
## Workshop selection survives scene reloads; no global game settings are changed.
const IDS := ["tourer", "streamliner", "original",
	"lido", "fleche", "eclipse", "motte", "regent", "orion",
	"porter", "courier", "cistern", "aerobus"]
const TITLES := ["ATLAS · TOURER", "VELOUR · ROADSTER", "SPEEDSTER · ORIGINAL",
	"LIDO · SPYDER", "FLÈCHE · GRAND PRIX", "ÉCLIPSE · COUPÉ",
	"MOTTE · STADTWAGEN", "REGENT · COUPÉ DE VILLE", "ORION · CRUISER",
	"PORTER · PICKUP", "COURIER · LUFTPOST", "CISTERN · TANKWAGEN", "AEROBUS · SHUTTLE"]
const NOTES := [
	"Lange Haube · offene Fondbank · aufrechte Scheibe",
	"Flacher Zweisitzer · geschwungene Seitenkörper · Bootsheck",
	"Unser bisheriger Speeder · freiliegende Doppelturbinen",
	"Kurzer Bug · niedrige Scheibe · zwei Heckhöcker",
	"Schmaler Kühler · Einzelcockpit · langes Spitzheck",
	"Tropfenform · geteilte Scheiben · silberner Dachgrat",
	"Kurzer Stadtwagen · rundes Stoffdach",
	"Offener Chauffeursplatz · geschlossener Salon",
	"Drei Scheinwerfer · Stromlinienheck mit Mittelflosse",
	"Einzelkabine · offene Pritsche mit Heckklappe",
	"Kurze Haube · hoher gerippter Postkoffer",
	"Langer Tropfentank mit zwei Spannbändern",
	"Panoramafenster · Zielanzeige über der Front",
]
static var selected := 0
static var flight := false
static var initialized := false
static var inspection_view := {}
static var atlas_roof_closed := false


static func save_view(rig) -> void:
	# Save the fly camera's controls, including the style lens's separate vertical
	# shift. A transform alone loses that framing on the next camera update.
	inspection_view = {
		"pos": rig.pos, "yaw": rig.yaw, "pitch": rig.pitch, "style": rig.style,
		"lens_shift": rig.lens_shift, "speed_idx": rig.speed_idx,
	}


static func restore_view(rig) -> void:
	if inspection_view.is_empty():
		return
	rig.pos = inspection_view.pos
	rig.yaw = inspection_view.yaw
	rig.pitch = inspection_view.pitch
	rig.lens_shift = inspection_view.lens_shift
	rig.speed_idx = inspection_view.speed_idx
	rig.set_style(inspection_view.style)  # Rebuilds the projection and applies the pose.


static func options(source: Dictionary) -> Dictionary:
	if not initialized:
		initialized = true
		var requested := IDS.find(String(source.get("variant", "tourer")))
		selected = requested if requested >= 0 else 0
		flight = source.has("flight") or source.has("start-flight") or source.has("start-walking")
	var result := source.duplicate()
	if flight:
		for key in ["inspect", "pose", "free"]:
			result.erase(key)
	else:
		result["inspect"] = "1"
		result.erase("start-flight")
		result.erase("start-walking")
	return result
