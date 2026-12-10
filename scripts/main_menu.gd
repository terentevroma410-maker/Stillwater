extends Node3D

const GAME_SCENE := "res://scenes/main.tscn"
const GAME_VERSION := "v0.3"
const SETTINGS_SCENE := preload("res://scenes/settings_panel.tscn")

var locale_manager: Variant
var _menu_buttons: Array[Button] = []
var _title: Label
var _best_record_label: Label
var _settings_panel: Control

func _ready() -> void:
	locale_manager = get_node("/root/LocaleManager")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_optimize_web_background()
	_disable_background_gameplay()
	_build_menu()
	locale_manager.language_changed.connect(_refresh_text)
	_refresh_text(locale_manager.language_code)

func _optimize_web_background() -> void:
	if not OS.has_feature("web"):
		return
	var world_environment := get_node_or_null("OceanBackground/WorldEnvironment") as WorldEnvironment
	if world_environment != null and world_environment.environment != null:
		world_environment.environment.fog_enabled = true
		world_environment.environment.volumetric_fog_enabled = false
		world_environment.environment.glow_enabled = false
	var moonlight := get_node_or_null("OceanBackground/Moonlight") as DirectionalLight3D
	if moonlight != null:
		moonlight.shadow_enabled = false
	var lantern_light := get_node_or_null("OceanBackground/Boat/LanternLight") as OmniLight3D
	if lantern_light != null:
		lantern_light.shadow_enabled = false

func _disable_background_gameplay() -> void:
	var background_root := get_node_or_null("OceanBackground")
	if background_root != null:
		background_root.set_process_unhandled_input(false)
	var head := get_node_or_null("OceanBackground/Boat/Head")
	if head != null:
		head.set_process_unhandled_input(false)
	var fishing_ui := get_node_or_null("OceanBackground/FishingUI")
	if fishing_ui != null:
		fishing_ui.hide()
	var fishing := get_node_or_null("OceanBackground/Boat/FishingController")
	if fishing != null:
		fishing.set_process(false)
		fishing.set_process_unhandled_input(false)

func _build_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.012, 0.02, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(430, 0)
	stack.add_theme_constant_override("separation", 14)
	center.add_child(stack)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(0.72, 0.75, 0.76))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stack.add_child(_title)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 28
	stack.add_child(spacer)
	for key in ["play", "settings", "exit"]:
		var button := Button.new()
		button.set_meta("locale_key", key)
		button.custom_minimum_size = Vector2(360, 56)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.flat = true
		button.add_theme_font_size_override("font_size", 24)
		button.add_theme_color_override("font_color", Color(0.68, 0.71, 0.72))
		button.add_theme_color_override("font_hover_color", Color(0.9, 0.92, 0.92))
		stack.add_child(button)
		_menu_buttons.append(button)
		button.pressed.connect(_on_menu_action.bind(key))
	_best_record_label = Label.new()
	_best_record_label.name = "BestRecord"
	_best_record_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_best_record_label.offset_left = 24.0
	_best_record_label.offset_top = -54.0
	_best_record_label.offset_right = -24.0
	_best_record_label.offset_bottom = -22.0
	_best_record_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_record_label.add_theme_font_size_override("font_size", 16)
	_best_record_label.add_theme_color_override("font_color", Color(0.85, 0.68, 0.35))
	overlay.add_child(_best_record_label)
	var version_label := Label.new()
	version_label.name = "GameVersion"
	version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version_label.offset_left = -92.0
	version_label.offset_top = -30.0
	version_label.offset_right = -18.0
	version_label.offset_bottom = -8.0
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_label.text = GAME_VERSION
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_label.add_theme_font_size_override("font_size", 13)
	version_label.add_theme_color_override("font_color", Color(0.55, 0.59, 0.6))
	overlay.add_child(version_label)
	_settings_panel = SETTINGS_SCENE.instantiate()
	layer.add_child(_settings_panel)
	_settings_panel.hide()
	_settings_panel.closed.connect(_on_settings_closed)
	var fade_in := ColorRect.new()
	fade_in.name = "MenuFadeIn"
	fade_in.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_in.color = Color.BLACK
	fade_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_in.z_index = 100
	layer.add_child(fade_in)
	var fade_tween := create_tween()
	fade_tween.tween_property(fade_in, "color:a", 0.0, 0.8)
	fade_tween.tween_callback(fade_in.queue_free)

func _on_menu_action(key: String) -> void:
	match key:
		"play":
			var error := get_tree().change_scene_to_file(GAME_SCENE)
			if error != OK:
				push_error("Unable to open the game scene: %s" % error_string(error))
		"settings":
			_settings_panel.visible = true
		"exit":
			get_tree().quit()

func _on_settings_closed() -> void:
	pass

func _refresh_text(_language_code: String) -> void:
	_title.text = locale_manager.tr_key("game_title")
	_best_record_label.text = "%s: %.1f %s" % [
		locale_manager.tr_key("best_record"),
		locale_manager.best_weight,
		locale_manager.tr_key("kg")
	]
	for button in _menu_buttons:
		button.text = locale_manager.tr_key(String(button.get_meta("locale_key")))
