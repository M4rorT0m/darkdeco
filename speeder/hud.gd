extends CanvasLayer
## Readable flight information; context actions stay separate from the key reference.

const INK := Color("#c5d0cf")
const MUTED := Color("#8da6ad")
const AMBER := Color("#f6c27a")
var _status: Label
var _telemetry: Label
var _prompt: Label
var _keys: Label
var _marker: Label
var _keys_panel: PanelContainer
var _prompt_panel: PanelContainer


func _init() -> void:
	name = "FlightHud"
	layer = 105
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var status_panel := _panel(root)
	status_panel.position = Vector2(22, 22)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 5)
	status_panel.add_child(info)
	_label(info, "SPEEDER / PROBEFLUG", 12, MUTED)
	_status = _label(info, "ANGELEGT", 21, INK)
	_telemetry = _label(info, "", 15, MUTED)
	var keys_panel := _panel(root)
	_keys_panel = keys_panel
	keys_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	keys_panel.position = Vector2(22, -124)
	_keys = _label(keys_panel, "", 14, INK)
	_keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_keys.custom_minimum_size.x = 880.0
	var prompt_panel := _panel(root)
	_prompt_panel = prompt_panel
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -370
	prompt_panel.offset_right = 370
	prompt_panel.offset_top = -188
	prompt_panel.offset_bottom = -144
	_prompt = _label(prompt_panel, "", 18, AMBER)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker = _label(root, "", 15, AMBER)
	_marker.size = Vector2(360, 30)
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.add_theme_color_override("font_shadow_color", Color("#10181d"))
	_marker.add_theme_constant_override("shadow_outline_size", 4)


func refresh(status: String, prompt: String, speed: float, height: float, walking: bool, captured: bool, limit_kmh: float, cockpit := false, looking := false, upright := false) -> void:
	_keys.custom_minimum_size.x = minf(880.0, get_viewport().get_visible_rect().size.x - 74.0)
	_status.text = status
	_telemetry.text = "ZU FUSS" if walking else "%.0f km/h   ·   Limit %.0f km/h   ·   Höhe %.1f m" % [speed * 3.6, limit_kmh, height]
	_prompt.text = ("UMSICHT · Rechtsklick loslassen, um wieder zu lenken" if looking else prompt) if captured else "TAB · Steuerung fortsetzen"
	# Keep the real instruments and yoke clear in the driver's view.
	var width := get_viewport().get_visible_rect().size.x
	if cockpit:
		_keys.custom_minimum_size.x = minf(384.0, width - 74.0)
		_keys_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_keys_panel.offset_left = -_keys.custom_minimum_size.x - 54.0
		_keys_panel.offset_right = -22.0
		_keys_panel.offset_top = 22.0
		_keys_panel.offset_bottom = 130.0
		_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_prompt_panel.offset_top = 144.0
		_prompt_panel.offset_bottom = 188.0
	else:
		_keys_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_keys_panel.offset_left = 22.0
		_keys_panel.offset_right = _keys.custom_minimum_size.x + 54.0
		_keys_panel.offset_top = -124.0
		_keys_panel.offset_bottom = -22.0
		_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_prompt_panel.offset_top = -188.0
		_prompt_panel.offset_bottom = -144.0
	var prompt_width := minf(740.0, width - 44.0)
	_prompt_panel.offset_left = -prompt_width * 0.5
	_prompt_panel.offset_right = prompt_width * 0.5
	if walking:
		_keys.text = "WASD gehen · Shift laufen · Maus umsehen · F einsteigen\nR zurück zum Start · Tab / rechte Maustaste Maus lösen · F3 Hinweise · M Szenen"
	elif cockpit:
		_keys.text = "W/S Schub · A/D Rollen · Q/E Höhe\nRechtsklick halten: Umsicht · Mausrad Tempo\nV Außenansicht · F Anlegen · Leertaste Bremse\nTab Maus lösen · F3 Hinweise · M Szenen"
	else:
		_keys.text = "W Schub · S bremsen / zurück · A/D rollen · ←/→ seitlich · Q/E sinken / steigen\nRechtsklick halten: Umsicht · Mausrad Tempolimit · Leertaste anhalten · F anlegen\nV Cockpit · L Licht · R Start · Tab Maus lösen · F3 Hinweise · M Szenen"
	if upright and not walking:
		_keys.text = _keys.text.replace("A/D Rollen", "A/D Rollen · Steuerpause: aufrichten").replace("A/D rollen", "A/D rollen · Steuerpause: aufrichten")


func waypoint(screen: Vector2, text: String, show: bool) -> void:
	_marker.visible = show
	_marker.text = text
	var half_width := _marker.size.x * 0.5
	var x := clampf(screen.x, half_width + 20.0, get_viewport().get_visible_rect().size.x - half_width - 20.0)
	_marker.position = Vector2(x, screen.y) - Vector2(half_width, 15)


func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.025, 0.04, 0.05, 0.88)
	box.content_margin_left = 15
	box.content_margin_right = 15
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	box.border_width_left = 2
	box.border_color = Color("#526b72")
	p.add_theme_stylebox_override("panel", box)
	parent.add_child(p)
	return p


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial", "DejaVu Sans", "sans-serif"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.text = text
	parent.add_child(label)
	return label
