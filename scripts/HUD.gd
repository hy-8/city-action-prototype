extends CanvasLayer
## Heads-up display: mission objective, interaction prompt, wanted level,
## clock, and transient hints. Pure text/labels (no images).

var _mission_label: Label
var _prompt_label: Label
var _wanted_label: Label
var _clock_label: Label
var _hint_label: Label
var _hint_timer := 0.0


func _ready() -> void:
	layer = 50

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_mission_label = _make_label(root, "", 24, Color(1, 1, 0.85), Vector2(24, 18),
			HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT)
	_mission_label.add_theme_font_size_override("font_size", 22)

	_prompt_label = _make_label(root, "", 22, Color(0.9, 0.95, 1.0), Vector2(0, 0),
			HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(0, -80)

	_wanted_label = _make_label(root, "", 26, Color(1, 0.85, 0.2), Vector2(24, 56),
			HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT)

	_clock_label = _make_label(root, "", 22, Color(0.9, 0.9, 0.9), Vector2(-24, 18),
			HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT)
	_clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)

	_hint_label = _make_label(root, "", 24, Color(1, 1, 1), Vector2(0, 0),
			HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.set_anchors_preset(Control.PRESET_CENTER)

	World.mission_updated.connect(_on_mission)
	World.prompt_changed.connect(_on_prompt)
	World.wanted_changed.connect(_on_wanted)
	World.time_changed.connect(_on_time)
	World.hint_message.connect(_on_hint)

	_on_wanted(World.wanted_level)
	_on_time(World.time_of_day)
	print("[HUD] ready")


func _process(delta: float) -> void:
	if _hint_timer > 0:
		_hint_timer -= delta
		if _hint_timer <= 0:
			_hint_label.text = ""


func _make_label(parent: Control, text: String, size: int, color: Color,
		pos: Vector2, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.horizontal_alignment = align
	if pos != Vector2.ZERO:
		l.position = pos
	parent.add_child(l)
	return l


func _on_mission(text: String) -> void:
	_mission_label.text = "▶ " + text


func _on_prompt(text: String) -> void:
	_prompt_label.text = text


func _on_wanted(level: int) -> void:
	if level <= 0:
		_wanted_label.text = ""
	else:
		_wanted_label.text = "WANTED " + "*".repeat(level)


func _on_time(hours: float) -> void:
	var h := int(hours) % 24
	var m := int((hours - floor(hours)) * 60.0)
	_clock_label.text = "%02d:%02d" % [h, m]


func _on_hint(text: String) -> void:
	_hint_label.text = text
	_hint_timer = 3.5
