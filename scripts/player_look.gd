extends Node3D

@export var mouse_sensitivity: float = 0.0025
@export var vertical_limit_degrees: float = 75.0

@onready var player_camera: Camera3D = $PlayerCamera

var locale_manager: Variant
var _camera_pitch: float = 0.0
var _look_enabled := true

func _ready() -> void:
	locale_manager = get_node("/root/LocaleManager")
	mouse_sensitivity = locale_manager.mouse_sensitivity
	locale_manager.settings_changed.connect(_on_settings_changed)
	if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://scenes/main_menu.tscn":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_settings_changed() -> void:
	mouse_sensitivity = locale_manager.mouse_sensitivity

func set_look_enabled(enabled: bool) -> void:
	_look_enabled = enabled

func _unhandled_input(event: InputEvent) -> void:
	if not _look_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_camera_pitch = clampf(
			_camera_pitch - event.relative.y * mouse_sensitivity,
			-deg_to_rad(vertical_limit_degrees),
			deg_to_rad(vertical_limit_degrees)
		)
		player_camera.rotation.x = _camera_pitch
	elif event.is_action_pressed("fishing_action") and not get_tree().paused:
		var basket_panel := get_tree().current_scene.find_child("BasketPanel", true, false) as Control
		if basket_panel != null and basket_panel.visible:
			return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
