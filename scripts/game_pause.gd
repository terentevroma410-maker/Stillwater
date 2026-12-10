extends Node3D

const MENU_SCENE := "res://scenes/main_menu.tscn"
const SETTINGS_SCENE := preload("res://scenes/settings_panel.tscn")

var locale_manager: Variant
var _overlay: Control
var _panel: Control
var _title: Label
var _buttons: Array[Button] = []
var _settings_panel: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	locale_manager = get_node("/root/LocaleManager")
	_build_pause_ui()
	locale_manager.language_changed.connect(_refresh_text)
	_refresh_text(locale_manager.language_code)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") and not event.is_echo():
		if _settings_panel.visible:
			_settings_panel.visible = false
			_overlay.visible = true
			get_viewport().set_input_as_handled()
		elif get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()

func _build_pause_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.01, 0.016, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	_panel = VBoxContainer.new()
	_panel.custom_minimum_size = Vector2(380, 0)
	_panel.add_theme_constant_override("separation", 12)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 38)
	_title.add_theme_color_override("font_color", Color(0.72, 0.75, 0.76))
	_panel.add_child(_title)
	for key in ["continue", "settings", "main_menu"]:
		var button := Button.new()
		button.set_meta("locale_key", key)
		button.custom_minimum_size.y = 52
		button.flat = true
		button.add_theme_font_size_override("font_size", 22)
		button.add_theme_color_override("font_color", Color(0.68, 0.71, 0.72))
		button.add_theme_color_override("font_hover_color", Color(0.9, 0.92, 0.92))
		_panel.add_child(button)
		_buttons.append(button)
		button.pressed.connect(_on_pause_action.bind(key))
	_overlay.visible = false
	_settings_panel = SETTINGS_SCENE.instantiate()
	_settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_settings_panel)
	_settings_panel.hide()
	_settings_panel.closed.connect(_on_settings_closed)

func _pause_game() -> void:
	get_tree().paused = true
	_overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_game() -> void:
	get_tree().paused = false
	_overlay.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_pause_action(key: String) -> void:
	match key:
		"continue":
			_resume_game()
		"settings":
			_overlay.visible = false
			_settings_panel.visible = true
		"main_menu":
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			var error := get_tree().change_scene_to_file(MENU_SCENE)
			if error != OK:
				push_error("Unable to open the main menu: %s" % error_string(error))

func _on_settings_closed() -> void:
	if get_tree().paused:
		_overlay.visible = true

func _refresh_text(_language_code: String) -> void:
	if not is_instance_valid(_title):
		return
	_title.text = locale_manager.tr_key("settings")
	for button in _buttons:
		button.text = locale_manager.tr_key(String(button.get_meta("locale_key")))
