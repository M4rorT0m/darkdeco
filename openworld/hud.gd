extends CanvasLayer
## Open-world fly camera HUD: a small translucent panel in the top-left corner (above the PostFX
## layer, below the scene-switch fade). Created and fed by openworld/fly_cam.gd every frame via
## refresh(state). It never blocks the mouse. In walk mode (openworld/walk/rig.gd) it shows only a
## one-line key hint (show_hint).
##
## state = {
##   "pos": Vector3, "speed": float (preset m/s), "speed_label": String, "fast": bool (Shift),
##   "style": bool (style lens), "sel": int, "items": [[label, value_text], ...],
##   "rebuilding": bool, "build_ms": int, "labels": bool, "decor": int (0 show / 1 hide / 2 highlight),
## }

const Plan = preload("res://openworld/plan.gd")

const TEXT := Color("#b9c7c9")
const KEYS := "WASD move  E/Q up/down  Shift x3  wheel speed  T/B top/lowest layer  PgUp/PgDn layer  G ground  H home
V lens  L names  K decor  arrows tune  R reset  U rebuild buildings  Tab/RMB mouse  F3 hud  F walk  M scenes"
const DECOR := ["shown", "hidden", "highlighted"]

var _label: Label
var _panel: PanelContainer


func _init() -> void:
	name = "FlyHud"
	layer = 105
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(12, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.05, 0.78)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Menlo", "DejaVu Sans Mono", "Courier New", "monospace"])
	_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", TEXT)
	_panel.add_child(_label)


func refresh(st: Dictionary) -> void:
	if not visible:
		return
	var p: Vector3 = st.get("pos", Vector3.ZERO)
	var x := p.x
	var d := -p.z + 0.0   # no "-0.0"
	var y := p.y
	var lines: PackedStringArray = PackedStringArray()

	# position in lot terms
	var lot := Plan.lot_at(x, d)
	var where := ""
	if lot.x >= 0:
		where = Plan.lot_name(lot.x, lot.y)
		var dist := Plan.district_of(lot.x, lot.y)
		if dist != "":
			where += "  (" + dist + ")"
	elif Plan.city_rect().has_point(Vector2(x, d)):
		where = "canyon"
	else:
		where = "outside"
	lines.append("x %8.1f   d %8.1f   y %7.1f   %s" % [x, d, y, where])

	# layer, zone, ground, cloud deck, haze bank
	var li := Plan.layer_at(y)
	var above := y - Plan.layer_y(li)
	var b0: Vector4 = Plan.bank(0)
	var deck_top := b0.x + float(Plan.tune["cloud_height"])
	var bank_txt := "clear air"
	for i in 2:
		var bk: Vector4 = Plan.bank(i)
		if absf(y - bk.x) < bk.y:
			bank_txt = "INSIDE %s" % ["the deep cloud bank", "the upper veil"][i]
	lines.append("%s %s %+.1f m   (layer gap %d m)   ground %+.0f m   cloud deck %s   %s" % [
		Plan.layer_label(li), Plan.zone_name(Plan.zone_of(li)), above, int(Plan.tune["layer_gap"]),
		y - Plan.ground_y(), ("%.0f m below" % (y - deck_top)) if y > deck_top else "above you", bank_txt])

	# speed and what it means at this scale
	var v: float = float(st.get("speed", 1.0))
	var fast: bool = st.get("fast", false)
	var ve := v * (3.0 if fast else 1.0)
	var city_w := Plan.city_rect().size.x
	lines.append("speed %s %.1f m/s (%.0f km/h)%s   lot %.0f m: %s   city %.0f m: %s" % [
		String(st.get("speed_label", "")), ve, ve * 3.6, "  Shift x3" if fast else "",
		Plan.LOT, _dur(Plan.LOT / ve), city_w, _dur(city_w / ve)])

	lines.append("lens %s   lot names %s   decoration %s" % [
		("STYLE (shift lens %+.2f)" % float(st.get("lens_shift", 0.0))) if st.get("style", false) else "free perspective 55 deg (debug)",
		"on" if st.get("labels", true) else "off", DECOR[clampi(int(st.get("decor", 0)), 0, 2)]])

	# tuning
	var items: Array = st.get("items", [])
	var sel: int = st.get("sel", 0)
	var head := "tuning   last rebuild %d ms" % int(st.get("build_ms", 0))
	if st.get("rebuilding", false):
		head += "   REBUILDING..."
	lines.append(head)
	for i in items.size():
		lines.append("%s %-16s %s" % [">" if i == sel else " ", String(items[i][0]), String(items[i][1])])

	var note := String(Engine.get_meta("ow_buildings_note", ""))   # openworld/lots/buildings/building.gd
	if note != "":
		lines.append("buildings: " + note)
	lines.append(KEYS)
	_label.text = "\n".join(lines)


## Walk mode (openworld/walk/rig.gd): only a slim one-line key hint.
func show_hint(text: String) -> void:
	_label.text = text
	_panel.reset_size()


static func _dur(s: float) -> String:
	if s < 60.0:
		return "%.1f s" % s
	return "%d min %02d s" % [int(s) / 60, int(s) % 60]
