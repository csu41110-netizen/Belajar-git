extends CanvasLayer

const CrosshairScript = preload("res://scripts/Crosshair.gd")

var root_control: Control
var health_bar: ProgressBar
var health_label: Label
var ammo_label: Label
var objective_label: Label
var message_label: Label
var crosshair: Control
var message_time: float = 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel = PanelContainer.new()
	panel.position = Vector2(24, 24)
	root_control.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var health_row = HBoxContainer.new()
	health_row.add_child(_make_icon("res://assets/icons/health.svg"))
	health_row.add_child(_make_label("KESEHATAN", 18))
	box.add_child(health_row)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(260, 18)
	health_bar.max_value = 100
	health_bar.value = 100
	health_bar.show_percentage = false
	box.add_child(health_bar)
	health_label = _make_label("100", 16)
	box.add_child(health_label)
	var ammo_row = HBoxContainer.new()
	ammo_row.add_child(_make_icon("res://assets/icons/ammo.svg"))
	ammo_row.add_child(_make_label("AMUNISI", 18))
	box.add_child(ammo_row)
	ammo_label = _make_label("12 / 48", 22)
	box.add_child(ammo_label)
	var objective_row = HBoxContainer.new()
	objective_row.add_child(_make_icon("res://assets/icons/objective.svg"))
	objective_row.add_child(_make_label("OBJEKTIF", 18))
	box.add_child(objective_row)
	objective_label = _make_label("Musuh tersisa: 8", 18)
	box.add_child(objective_label)
	message_label = Label.new()
	root_control.add_child(message_label)
	message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 32)
	message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65))
	message_label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.05))
	message_label.add_theme_constant_override("outline_size", 6)
	crosshair = CrosshairScript.new()
	crosshair.size = Vector2(40, 40)
	root_control.add_child(crosshair)

func _process(delta: float) -> void:
	if message_time > 0.0:
		message_time -= delta
		if message_time <= 0.0:
			message_label.text = ""
	crosshair.position = (get_viewport().get_visible_rect().size - crosshair.size) * 0.5

func set_health(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = str(current)

func set_ammo(current: int, reserve: int) -> void:
	ammo_label.text = "%d / %d" % [current, reserve]

func set_objective(text: String) -> void:
	objective_label.text = text

func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_time = duration

func set_crosshair_visible(value: bool) -> void:
	crosshair.visible = value

func _make_icon(path: String) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture = load(path)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon

func _make_label(text: String, font_size: int) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.88))
	return label
