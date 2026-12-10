extends Node3D

signal fish_caught(count: int)
signal finale_started
signal leviathan_revealed

const CAST_DURATION := 0.9
const BITE_WINDOW := 2.0
const CATCH_FLIGHT_DURATION := 1.15
const ENDING_MIN_DISPLAY_TIME := 5.0
const ENDING_AUTO_RETURN_TIME := 8.0
const MAX_BASKET_FISH := 20
const SHALLOW_CATCH_LIMIT := 14
const FINALE_CATCH_THRESHOLD := 20
const SHORE_LANDING_COLLISION_LAYER := 32
const DEEP_SEA_RADAR_COST := 180
const CREDITS_PER_KILOGRAM := 12
const FISH_WEIGHT_RANGES := {
	"Clownfish": Vector2(0.2, 0.6),
	"Perch": Vector2(0.4, 1.5),
	"Rainbow_Trout": Vector2(1.0, 3.5),
	"Carp": Vector2(1.5, 5.0),
	"Salmon": Vector2(2.0, 6.5),
	"Barracuda": Vector2(3.5, 9.0),
	"Catfish": Vector2(4.0, 12.0),
	"Tuna": Vector2(5.0, 15.0)
}
const MUTANT_RESOURCES := [
	{
		"key": "abyssal_angler",
		"type": "mutant",
		"path": "res://assets/fishers/FBX/Catfish.fbx",
		"scene": preload("res://assets/fishers/FBX/Catfish.fbx"),
		"texture": preload("res://assets/fishers/textures/Catfish.png"),
		"weight_range": Vector2(4.0, 9.0),
		"color": Color(0.055, 0.12, 0.10),
		"emission": Color(0.1, 0.7, 0.6),
		"emission_energy": 0.3,
		"roughness": 0.72
	},
	{
		"key": "pale_eel",
		"type": "mutant",
		"path": "res://assets/fishers/FBX/Barracuda.fbx",
		"scene": preload("res://assets/fishers/FBX/Barracuda.fbx"),
		"texture": preload("res://assets/fishers/textures/Barracuda.png"),
		"weight_range": Vector2(2.5, 6.0),
		"color": Color(0.82, 0.85, 0.88),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"roughness": 0.56
	},
	{
		"key": "void_leviathan_spawn",
		"type": "mutant",
		"path": "res://assets/fishers/FBX/Tuna.fbx",
		"scene": preload("res://assets/fishers/FBX/Tuna.fbx"),
		"texture": preload("res://assets/fishers/textures/Tuna.png"),
		"weight_range": Vector2(8.0, 18.0),
		"color": Color(0.12, 0.06, 0.18),
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"roughness": 0.82
	}
]
const ARTIFACT_KEYS := ["rusted_compass", "sunken_logbook"]
const FISH_RESOURCES := [
	{
		"key": "Barracuda",
		"path": "res://assets/fishers/FBX/Barracuda.fbx",
		"scene": preload("res://assets/fishers/FBX/Barracuda.fbx"),
		"texture": preload("res://assets/fishers/textures/Barracuda.png")
	},
	{
		"key": "Carp",
		"path": "res://assets/fishers/FBX/Carp.fbx",
		"scene": preload("res://assets/fishers/FBX/Carp.fbx"),
		"texture": preload("res://assets/fishers/textures/Carp.png")
	},
	{
		"key": "Catfish",
		"path": "res://assets/fishers/FBX/Catfish.fbx",
		"scene": preload("res://assets/fishers/FBX/Catfish.fbx"),
		"texture": preload("res://assets/fishers/textures/Catfish.png")
	},
	{
		"key": "Clownfish",
		"path": "res://assets/fishers/FBX/Clownfish.fbx",
		"scene": preload("res://assets/fishers/FBX/Clownfish.fbx"),
		"texture": preload("res://assets/fishers/textures/Clownfish.png")
	},
	{
		"key": "Perch",
		"path": "res://assets/fishers/FBX/Perch.fbx",
		"scene": preload("res://assets/fishers/FBX/Perch.fbx"),
		"texture": preload("res://assets/fishers/textures/Perch.png")
	},
	{
		"key": "Rainbow_Trout",
		"path": "res://assets/fishers/FBX/Rainbow_Trout.fbx",
		"scene": preload("res://assets/fishers/FBX/Rainbow_Trout.fbx"),
		"texture": preload("res://assets/fishers/textures/Rainbow_Trout.png")
	},
	{
		"key": "Salmon",
		"path": "res://assets/fishers/FBX/Salmon.fbx",
		"scene": preload("res://assets/fishers/FBX/Salmon.fbx"),
		"texture": preload("res://assets/fishers/textures/Salmon.png")
	},
	{
		"key": "Tuna",
		"path": "res://assets/fishers/FBX/Tuna.fbx",
		"scene": preload("res://assets/fishers/FBX/Tuna.fbx"),
		"texture": preload("res://assets/fishers/textures/Tuna.png")
	}
]

enum FishingState { IDLE, CASTING, WAITING, BITING, REELING, RETURNING, CATCH_FLIGHT, ENDING }

@onready var boat: Node3D = get_parent()
@onready var rod_pivot: Node3D = boat.get_node("Head/PlayerCamera/RodPivot")
@onready var rod_tip: Marker3D = boat.get_node("Head/PlayerCamera/RodPivot/RodTip")
@onready var _boat_camera: Camera3D = boat.get_node("Head/PlayerCamera")
@onready var catch_spawn_point: Marker3D = boat.get_node("CatchSpawnPoint")
@onready var fish_basket: Node3D = boat.get_node("FishBasket")
@onready var basket_net: MeshInstance3D = fish_basket.get_node("NetMesh")
@onready var bobber: Node3D = boat.get_parent().get_node("Bobber")
@onready var bobber_line_anchor: Node3D = boat.get_parent().get_node("Bobber/AntennaTip")
@onready var fishing_line: MeshInstance3D = boat.get_parent().get_node("FishingLine")
@onready var tension_bar: ProgressBar = boat.get_parent().get_node("FishingUI/Root/TensionBar")
@onready var inspect_label: Label = boat.get_parent().get_node("FishingUI/Root/CatchInspect")
@onready var crosshair: ColorRect = boat.get_parent().get_node("FishingUI/Root/Crosshair")
@onready var basket_panel: PanelContainer = boat.get_parent().get_node("FishingUI/Root/BasketPanel")
@onready var basket_title: Label = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketTitle")
@onready var basket_rows: VBoxContainer = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketScroll/BasketRows")
@onready var basket_total_label: Label = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketTotalRow/BasketTotalWeight")
@onready var basket_total_value: Label = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketTotalRow/BasketTotalValue")
@onready var basket_best_record_label: Label = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketBestRecord")
@onready var basket_hint_label: Label = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent/BasketCloseHint")
@onready var basket_inspect_area: Area3D = fish_basket.get_node("BasketInspectArea")
@onready var basket_content: VBoxContainer = boat.get_parent().get_node("FishingUI/Root/BasketPanel/BasketContent")
@onready var deep_sea_radar: Node3D = boat.get_node("DeepSeaRadar")

var locale_manager: Variant
var player_camera: Camera3D
var sound_manager: Node
var _horror_director: Node
var _ocean_landmarks: Node
var _abyss_unlocked := false
var _state: FishingState = FishingState.IDLE
var _line_mesh := ImmediateMesh.new()
var _line_material := StandardMaterial3D.new()
var _state_time := 0.0
var _wait_time := 0.0
var _cast_start := Vector3.ZERO
var _cast_target := Vector3.ZERO
var _return_start := Vector3.ZERO
var _reel_progress := 0.0
var aggression := 0.0
var _vignette_material: ShaderMaterial
var _camera_rest_position := Vector3.ZERO
var _camera_shake_time := 0.0
var _rod_rest_transform := Transform3D.IDENTITY
var base_rod_pos := Vector3.ZERO
var base_rod_rot := Vector3.ZERO
var _fish_entries: Array[Dictionary] = []
var _basket_fish: Array[Node3D] = []
var _catch_records: Array[Dictionary] = []
var _current_catch_weight := 0.0
var _caught_fish: Node3D
var _catch_start_center := Vector3.ZERO
var _catch_end_center := Vector3.ZERO
var _catch_local_center := Vector3.ZERO
var _catch_local_bounds := AABB()
var _catch_target_scale := Vector3.ONE
var _catch_tween: Tween
var _basket_panel_tween: Tween
var is_finale := false
var _finale_armed := false
var _total_caught_count := 0
var _ending_overlay: ColorRect
var _ending_label: Label
var _ending_time := 0.0
var _ending_returning := false
var _ending_return_time := 0.0
var _artifact_message_label: Label
var _artifact_message_key := ""
var _artifact_message_time := 0.0
var _basket_credits_label: Label
var _basket_radar_hint: Label
var _basket_sell_button: Button
var _basket_radar_button: Button
var _shore_mode := false
var _shore_player: CharacterBody3D
var _shore_prompt_key := ""

func _ready() -> void:
	locale_manager = get_node("/root/LocaleManager")
	player_camera = _boat_camera
	sound_manager = get_node("/root/SoundManager")
	_horror_director = boat.get_parent().get_node_or_null("HorrorDirector")
	_ocean_landmarks = boat.get_parent().get_node_or_null("OceanLandmarks")
	if _ocean_landmarks != null:
		_abyss_unlocked = bool(_ocean_landmarks.get("abyss_unlocked"))
		if _ocean_landmarks.has_signal("abyss_entered"):
			_ocean_landmarks.connect("abyss_entered", _on_abyss_entered)
		if _abyss_unlocked and _horror_director != null and _horror_director.has_method("unlock_abyss"):
			_horror_director.call("unlock_abyss")
	_create_basket_net()
	rod_pivot.scale = Vector3.ONE * 0.55
	rod_pivot.position = Vector3(0.36, -0.32, -0.55)
	rod_pivot.rotation_degrees = Vector3(180.0, 0.0, -34.0)
	base_rod_pos = rod_pivot.position
	base_rod_rot = rod_pivot.rotation
	_rod_rest_transform = rod_pivot.transform
	_align_rod_tip_to_model()
	aggression = 0.0
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.albedo_color = Color("#17191e")
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)
	_line_mesh.surface_add_vertex(Vector3.ZERO)
	_line_mesh.surface_add_vertex(Vector3.ZERO)
	_line_mesh.surface_end()
	fishing_line.mesh = _line_mesh
	fishing_line.visible = false
	bobber.visible = false
	tension_bar.visible = false
	var inspection_ray := player_camera.get_node("CatchInspectRay") as RayCast3D
	inspection_ray.collision_mask = 2
	inspection_ray.target_position = Vector3(0.0, 0.0, -4.0)
	inspection_ray.collide_with_areas = true
	inspection_ray.collide_with_bodies = false
	basket_inspect_area.set_meta("basket_inspection", true)
	basket_inspect_area.set_meta("fish_basket", true)
	basket_panel.hide()
	basket_panel.modulate.a = 1.0
	_create_basket_actions()
	deep_sea_radar.visible = bool(locale_manager.radar_purchased)
	locale_manager.language_changed.connect(_refresh_basket_panel)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-2.0, -2.0)
	crosshair.size = Vector2(4.0, 4.0)
	crosshair.pivot_offset = Vector2(2.0, 2.0)
	inspect_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_camera_rest_position = player_camera.position
	_create_aggression_vignette()
	inspect_label.position = Vector2(-300.0, -64.0)
	inspect_label.size = Vector2(600.0, 32.0)
	inspect_label.text = ""
	inspect_label.modulate.a = 0.0
	_create_artifact_message()
	_load_fish_entries()

func can_change_shore_mode() -> bool:
	return get_shore_mode_block_reason().is_empty()

func get_shore_mode_block_reason() -> String:
	if get_tree().paused:
		return "the game is paused"
	if basket_panel.visible:
		return "the fish basket is open"
	if _state != FishingState.IDLE:
		return "finish the current fishing action first"
	return ""

func set_shore_mode(active: bool, active_camera: Camera3D) -> bool:
	var blocked_reason := get_shore_mode_block_reason()
	if not blocked_reason.is_empty():
		push_warning("Cannot change shore mode: %s." % blocked_reason)
		return false
	if active and (not is_instance_valid(active_camera) or _shore_mode):
		push_error("Cannot activate shore fishing with an invalid camera or while already ashore")
		return false
	if not active and not _shore_mode:
		return false

	if active:
		_shore_mode = true
		_shore_player = active_camera.get_parent().get_parent() as CharacterBody3D
		rod_pivot.reparent(active_camera, false)
		rod_pivot.position = Vector3(0.36, -0.32, -0.55)
		rod_pivot.rotation_degrees = Vector3(180.0, 0.0, -34.0)
		player_camera = active_camera
		player_camera.make_current()
	else:
		_shore_mode = false
		_shore_player = null
		rod_pivot.reparent(_boat_camera, false)
		rod_pivot.position = base_rod_pos
		rod_pivot.rotation = base_rod_rot
		player_camera = _boat_camera
		player_camera.make_current()
	_shore_prompt_key = ""
	_rod_rest_transform = rod_pivot.transform
	base_rod_pos = rod_pivot.position
	base_rod_rot = rod_pivot.rotation
	_camera_rest_position = player_camera.position
	return true

func set_shore_prompt(message_key: String) -> void:
	_shore_prompt_key = message_key

func _create_basket_net() -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.18, 0.24, 0.2, 0.45)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	const radial_segments := 32
	const vertical_segments := 8
	for level in range(vertical_segments + 1):
		var y := 0.025 + 0.395 * float(level) / float(vertical_segments)
		for segment in range(radial_segments):
			var angle_a := TAU * float(segment) / float(radial_segments)
			var angle_b := TAU * float(segment + 1) / float(radial_segments)
			mesh.surface_add_vertex(_basket_net_point(angle_a, y))
			mesh.surface_add_vertex(_basket_net_point(angle_b, y))
			if level == vertical_segments:
				continue
			var next_y := 0.025 + 0.395 * float(level + 1) / float(vertical_segments)
			mesh.surface_add_vertex(_basket_net_point(angle_a, y))
			mesh.surface_add_vertex(_basket_net_point(angle_b, next_y))
			mesh.surface_add_vertex(_basket_net_point(angle_b, y))
			mesh.surface_add_vertex(_basket_net_point(angle_a, next_y))

	for x_index in range(-7, 8):
		var x := float(x_index) * 0.04
		var z_extent := 0.525 * sqrt(maxf(0.0, 1.0 - pow(x / 0.30, 2.0)))
		mesh.surface_add_vertex(Vector3(x, 0.025, -z_extent))
		mesh.surface_add_vertex(Vector3(x, 0.025, z_extent))
	for z_index in range(-12, 13):
		var z := float(z_index) * 0.04
		var x_extent := 0.30 * sqrt(maxf(0.0, 1.0 - pow(z / 0.525, 2.0)))
		mesh.surface_add_vertex(Vector3(-x_extent, 0.025, z))
		mesh.surface_add_vertex(Vector3(x_extent, 0.025, z))
	mesh.surface_end()
	basket_net.mesh = mesh

func _basket_net_point(angle: float, y: float) -> Vector3:
	return Vector3(0.30 * cos(angle), y, 0.525 * sin(angle))

func _align_rod_tip_to_model() -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(rod_pivot, meshes)
	var pivot_inverse := rod_pivot.global_transform.affine_inverse()
	var model_bounds := AABB()
	var has_bounds := false
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var mesh_bounds := mesh_instance.get_aabb() * (pivot_inverse * mesh_instance.global_transform)
		if not has_bounds:
			model_bounds = mesh_bounds
			has_bounds = true
		else:
			model_bounds = model_bounds.merge(mesh_bounds)
	if not has_bounds:
		push_warning("RodTip could not be aligned because the rod model has no mesh bounds")
		return
	var size := model_bounds.size
	var axis := 0
	if size.y > size.x:
		axis = 1
	if size.z > size[axis]:
		axis = 2
	var endpoint := model_bounds.position + size * 0.5
	var minimum := model_bounds.position[axis]
	var maximum := minimum + size[axis]
	endpoint[axis] = minimum if absf(minimum) > absf(maximum) else maximum
	rod_tip.position = endpoint

func _load_fish_entries() -> void:
	for fish_resource in FISH_RESOURCES:
		var fish_key := String(fish_resource["key"])
		_fish_entries.append({
			"path": String(fish_resource["path"]),
			"scene": fish_resource["scene"],
			"key": fish_key,
			"name": locale_manager.fish_name(fish_key),
			"texture": fish_resource["texture"]
		})

func _select_catch_entry() -> Dictionary:
	var next_catch_count := _total_caught_count + 1
	var roll := randf()
	if _abyss_unlocked and next_catch_count >= 8:
		if roll < 0.35:
			var mutant_entry: Dictionary = MUTANT_RESOURCES[randi_range(0, MUTANT_RESOURCES.size() - 1)]
			return mutant_entry.duplicate()
		if roll < 0.5:
			return _make_artifact_entry()
	elif next_catch_count >= 5 and roll < 0.15:
		return _make_artifact_entry()
	return _fish_entries[randi_range(0, _fish_entries.size() - 1)]

func _on_abyss_entered() -> void:
	if _abyss_unlocked:
		return
	_abyss_unlocked = true
	_show_progression_message("abyss_arrival")
	if _horror_director != null and _horror_director.has_method("unlock_abyss"):
		_horror_director.call("unlock_abyss")

func _show_progression_message(message_key: String) -> void:
	_artifact_message_key = message_key
	_artifact_message_label.text = locale_manager.tr_key(message_key)
	_artifact_message_time = 5.0
	_artifact_message_label.show()

func _make_artifact_entry() -> Dictionary:
	var artifact_key: String = ARTIFACT_KEYS[randi_range(0, ARTIFACT_KEYS.size() - 1)]
	return {
		"key": artifact_key,
		"type": "artifact",
		"weight": 0.5 if artifact_key == "rusted_compass" else 1.2
	}

func _catch_display_name(catch_key: String, catch_type: String) -> String:
	if catch_type == "fish":
		return locale_manager.fish_name(catch_key)
	return locale_manager.tr_key(catch_key)

func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if basket_panel.visible and event.is_action_pressed("pause_game"):
		_set_basket_panel_open(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("basket_inspect"):
		_set_basket_panel_open(not basket_panel.visible)
		get_viewport().set_input_as_handled()

func _set_basket_panel_open(open: bool) -> void:
	if _basket_panel_tween and _basket_panel_tween.is_running():
		_basket_panel_tween.kill()
	if open:
		_refresh_basket_panel(locale_manager.language_code)
		basket_panel.modulate.a = 0.0
		basket_panel.show()
		_basket_panel_tween = create_tween()
		_basket_panel_tween.tween_property(basket_panel, "modulate:a", 1.0, 0.15)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		basket_panel.hide()
		basket_panel.modulate.a = 1.0
		if not get_tree().paused and _state != FishingState.ENDING:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _refresh_basket_panel(_language_code: String) -> void:
	basket_title.text = locale_manager.tr_key("basket_title")
	basket_hint_label.text = "[TAB / E]"
	if _artifact_message_time > 0.0:
		_artifact_message_label.text = locale_manager.tr_key(_artifact_message_key)
	for child in basket_rows.get_children():
		basket_rows.remove_child(child)
		child.queue_free()
	var total_weight := 0.0
	for index in range(_catch_records.size()):
		var record: Dictionary = _catch_records[index]
		var weight := float(record["weight"])
		var catch_key := String(record["catch_key"])
		var catch_type := String(record["catch_type"])
		total_weight += weight
		var row := HBoxContainer.new()
		row.name = "CatchRow_%02d" % (index + 1)
		basket_rows.add_child(row)
		var fish_label := Label.new()
		fish_label.text = "%d. %s" % [index + 1, _catch_display_name(catch_key, catch_type)]
		fish_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_color := Color(0.45, 0.85, 0.75) if catch_type == "mutant" else Color(0.85, 0.68, 0.35) if catch_type == "artifact" else Color("#cfc5b4")
		fish_label.add_theme_color_override("font_color", name_color)
		fish_label.add_theme_font_size_override("font_size", 17)
		row.add_child(fish_label)
		var weight_label := Label.new()
		weight_label.text = "%.1f %s" % [weight, locale_manager.tr_key("kg")]
		weight_label.add_theme_color_override("font_color", Color("#d4883b"))
		weight_label.add_theme_font_size_override("font_size", 17)
		row.add_child(weight_label)
	if _catch_records.is_empty():
		var empty_label := Label.new()
		empty_label.text = locale_manager.tr_key("basket_empty")
		empty_label.add_theme_color_override("font_color", Color("#cfc5b4"))
		empty_label.add_theme_font_size_override("font_size", 17)
		basket_rows.add_child(empty_label)
	basket_total_label.text = locale_manager.tr_key("total_weight")
	basket_total_value.text = "%.1f %s" % [total_weight, locale_manager.tr_key("kg")]
	basket_best_record_label.text = "%s: %.1f %s" % [
		locale_manager.tr_key("best_record"),
		locale_manager.best_weight,
		locale_manager.tr_key("kg")
	]
	var basket_weight := 0.0
	for record in _catch_records:
		basket_weight += float(record["weight"])
	var sale_value := int(round(basket_weight * CREDITS_PER_KILOGRAM))
	_basket_credits_label.text = "%s: %d" % [locale_manager.tr_key("credits"), locale_manager.credit_balance]
	_basket_sell_button.text = "%s — %d %s" % [
		locale_manager.tr_key("sell_catch"),
		sale_value,
		locale_manager.tr_key("credits")
	]
	_basket_sell_button.disabled = _catch_records.is_empty()
	_basket_radar_hint.text = "%s\n%s" % [
		locale_manager.tr_key("radar_name"),
		locale_manager.tr_key("radar_hint")
	]
	if locale_manager.radar_purchased:
		_basket_radar_button.text = locale_manager.tr_key("radar_owned")
		_basket_radar_button.disabled = true
	else:
		_basket_radar_button.text = "%s — %d %s" % [
			locale_manager.tr_key("radar_buy"),
			DEEP_SEA_RADAR_COST,
			locale_manager.tr_key("credits")
		]
		_basket_radar_button.disabled = locale_manager.credit_balance < DEEP_SEA_RADAR_COST
	basket_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	basket_total_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	basket_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	basket_hint_label.modulate.a = 0.5

func _create_basket_actions() -> void:
	basket_panel.custom_minimum_size = Vector2(460.0, 650.0)
	var basket_scroll := basket_content.get_node("BasketScroll") as ScrollContainer
	basket_scroll.custom_minimum_size.y = 250.0

	_basket_credits_label = Label.new()
	_basket_credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	basket_content.add_child(_basket_credits_label)

	_basket_sell_button = Button.new()
	_basket_sell_button.pressed.connect(_sell_basket_catch)
	basket_content.add_child(_basket_sell_button)

	_basket_radar_button = Button.new()
	_basket_radar_button.pressed.connect(_buy_deep_sea_radar)
	basket_content.add_child(_basket_radar_button)

	_basket_radar_hint = Label.new()
	_basket_radar_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_basket_radar_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	basket_content.add_child(_basket_radar_hint)

func _sell_basket_catch() -> void:
	var basket_weight := 0.0
	for record in _catch_records:
		basket_weight += float(record["weight"])
	if basket_weight <= 0.0:
		return
	var sale_value := maxi(int(round(basket_weight * CREDITS_PER_KILOGRAM)), 1)
	locale_manager.add_credits(sale_value)
	for fish in _basket_fish:
		if is_instance_valid(fish):
			fish.queue_free()
	_basket_fish.clear()
	_catch_records.clear()
	_refresh_basket_panel(locale_manager.language_code)

func _buy_deep_sea_radar() -> void:
	if not locale_manager.purchase_deep_sea_radar(DEEP_SEA_RADAR_COST):
		_refresh_basket_panel(locale_manager.language_code)
		return
	deep_sea_radar.visible = true
	_refresh_basket_panel(locale_manager.language_code)

func _unhandled_input(event: InputEvent) -> void:
	if basket_panel.visible:
		return
	if _state == FishingState.ENDING:
		if event.is_action_pressed("fishing_action") and not event.is_echo():
			if _ending_time >= ENDING_MIN_DISPLAY_TIME:
				_begin_ending_return()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("fishing_action") and not event.is_echo():
		match _state:
			FishingState.IDLE:
				_start_cast()
			FishingState.BITING:
				_start_reeling()
			FishingState.REELING:
				var click_reel_amount := 2.5 if is_finale else 5.0
				_reel_progress = minf(_reel_progress + click_reel_amount, 100.0)

func _process(delta: float) -> void:
	_update_fish_inspection(delta)
	if _camera_shake_time > 0.0:
		_camera_shake_time = maxf(_camera_shake_time - delta, 0.0)
		var shake := _camera_shake_time / 2.0
		player_camera.position = _camera_rest_position + Vector3(
			sin(Time.get_ticks_msec() * 0.071) * 0.055 * shake,
			sin(Time.get_ticks_msec() * 0.093) * 0.04 * shake,
			0.0
		)
	elif _state == FishingState.REELING and _is_horror_danger_active():
		player_camera.position = _camera_rest_position + Vector3(
			sin(Time.get_ticks_msec() * 0.071) * 0.012,
			sin(Time.get_ticks_msec() * 0.093) * 0.009,
			0.0
		)
	elif _state == FishingState.REELING and aggression > 0.7:
		var shake := (aggression - 0.7) / 0.3
		player_camera.position = _camera_rest_position + Vector3(
			sin(Time.get_ticks_msec() * 0.071) * 0.008 * shake,
			sin(Time.get_ticks_msec() * 0.093) * 0.006 * shake,
			0.0
		)
	else:
		player_camera.position = _camera_rest_position
	_state_time += delta
	if _artifact_message_time > 0.0:
		_artifact_message_time = maxf(_artifact_message_time - delta, 0.0)
		_artifact_message_label.visible = _artifact_message_time > 0.0
	match _state:
		FishingState.CASTING:
			_update_cast()
		FishingState.WAITING:
			bobber.global_position = Vector3(_cast_target.x, sin(_state_time * 2.8) * 0.015, _cast_target.z)
			_update_line()
			if _state_time >= _wait_time:
				_start_bite()
		FishingState.BITING:
			var plunge_speed := 2.2 if is_finale else 0.65
			var plunge_depth := 1.8 if is_finale else 0.42
			bobber.global_position = Vector3(_cast_target.x, -minf(_state_time * plunge_speed, plunge_depth), _cast_target.z)
			rod_pivot.rotation = _rod_rest_transform.basis.get_euler() + Vector3(sin(_state_time * 48.0) * 0.12, 0.0, cos(_state_time * 53.0) * 0.1)
			_update_line()
			if _state_time >= BITE_WINDOW:
				_finish_and_return()
		FishingState.REELING:
			var reeling_held := Input.is_action_pressed("fishing_action")
			if reeling_held:
				var reel_rate := 17.5 if is_finale else 35.0
				_reel_progress = minf(_reel_progress + delta * reel_rate, 100.0)
				var aggression_rate := 0.44 if _is_lantern_out() else 0.22
				aggression = minf(aggression + delta * aggression_rate, 1.0)
			else:
				aggression = maxf(aggression - delta * 1.0, 0.0)
			_update_reeling_motion(delta, reeling_held)
			sound_manager.set_reeling_sound(reeling_held)
			_update_aggression_feedback(delta)
			if is_finale:
				boat.call("set_reeling_stress", maxf(0.78, aggression))
				sound_manager.set_tension_drone(maxf(0.72, aggression))
			elif aggression >= 1.0:
				_trigger_monster_attack()
				return
			tension_bar.value = _reel_progress
			_update_reeling_bobber()
			_update_line()
			if is_finale and _reel_progress >= 85.0:
				_begin_finale_ending()
			elif _reel_progress >= 100.0:
				_catch_fish()
		FishingState.RETURNING:
			_restore_rod_pose(delta)
			_update_return()
		FishingState.CATCH_FLIGHT:
			pass
		FishingState.ENDING:
			_update_ending(delta)

func _start_cast() -> void:
	if not _abyss_unlocked and _total_caught_count >= SHALLOW_CATCH_LIMIT:
		_show_progression_message("abyss_required")
		return
	var cast_forward := -player_camera.global_basis.z
	cast_forward.y = 0.0
	cast_forward = cast_forward.normalized()
	_cast_start = rod_tip.global_position
	if _shore_mode:
		_cast_target = _shore_player.global_position + cast_forward * randf_range(12.0, 16.0)
		_cast_target.y = 0.0
		if _shore_cast_hits_land(_cast_target):
			_show_progression_message("shore_cast_blocked")
			return
	else:
		_cast_target = boat.global_position + cast_forward * randf_range(8.0, 14.0)
		_cast_target.y = 0.0
	if _finale_armed and _total_caught_count >= FINALE_CATCH_THRESHOLD and _abyss_unlocked:
		is_finale = true
		_finale_armed = false
		finale_started.emit()
	aggression = 0.0
	_update_aggression_feedback(0.0)
	sound_manager.set_reeling_sound(false)
	sound_manager.set_tension_drone(0.72 if is_finale else 0.0)
	tension_bar.visible = false
	bobber.global_position = _cast_start
	bobber.visible = true
	fishing_line.visible = true
	_state = FishingState.CASTING
	_state_time = 0.0

func _update_cast() -> void:
	var progress := clampf(_state_time / CAST_DURATION, 0.0, 1.0)
	var arc := sin(progress * PI) * 2.1
	bobber.global_position = _cast_start.lerp(_cast_target, progress) + Vector3.UP * arc
	_update_line()
	var rod_progress := progress
	rod_pivot.rotation = _rod_rest_transform.basis.get_euler() + Vector3(0.0, 0.0, 0.65 * sin(rod_progress * PI))
	if progress >= 1.0:
		bobber.global_position = _cast_target
		_state = FishingState.WAITING
		_state_time = 0.0
		_wait_time = randf_range(2.0, 3.5) if is_finale else randf_range(3.0, 7.0)
		sound_manager.play_splash()
		rod_pivot.transform = _rod_rest_transform

func _start_bite() -> void:
	sound_manager.play_splash()
	if is_finale:
		sound_manager.play_monster_roar()
	_state = FishingState.BITING
	_state_time = 0.0
	boat.call("trigger_bite_reaction")

func _start_reeling() -> void:
	boat.call("set_finale_reeling", is_finale)
	aggression = 0.0
	_update_aggression_feedback(0.0)
	sound_manager.set_reeling_sound(false)
	_state = FishingState.REELING
	_state_time = 0.0
	_reel_progress = 0.0
	tension_bar.value = 0.0
	tension_bar.visible = true

func _update_reeling_motion(delta: float, reeling_held: bool) -> void:
	var danger_active := _is_horror_danger_active()
	var target_position := base_rod_pos
	var target_rotation := base_rod_rot
	if reeling_held:
		# Плавно поднимаем кончик только вращением по Z.
		target_rotation.z += 0.22
	var recovery_speed := 6.0 if reeling_held else 4.0
	var blend := clampf(delta * recovery_speed, 0.0, 1.0)
	rod_pivot.position = rod_pivot.position.lerp(target_position, blend)
	rod_pivot.rotation = rod_pivot.rotation.lerp(target_rotation, blend)
	if not reeling_held:
		return

	var time_msec := float(Time.get_ticks_msec())
	var tug_pulse := pow(maxf(sin(_state_time * 7.0), 0.0), 8.0)
	var tremor := sin(time_msec * 0.04) * 0.015
	rod_pivot.rotation.z += tremor - tug_pulse * (0.1 if danger_active else 0.035)
	rod_pivot.rotation.z += sin(_state_time * 5.0) * 0.035
	if danger_active:
		rod_pivot.rotation.z += sin(_state_time * 7.0 + PI * 0.5) * tug_pulse * 0.12

func _restore_rod_pose(delta: float) -> void:
	var blend := clampf(delta * 4.0, 0.0, 1.0)
	rod_pivot.position = rod_pivot.position.lerp(base_rod_pos, blend)
	rod_pivot.rotation = rod_pivot.rotation.lerp(base_rod_rot, blend)

func _update_reeling_bobber() -> void:
	var reel_fraction := clampf(_reel_progress / 100.0, 0.0, 1.0)
	var return_position := _cast_target
	if _shore_mode and is_instance_valid(_shore_player):
		return_position = Vector3(
			_shore_player.global_position.x,
			0.0,
			_shore_player.global_position.z
		)
	else:
		return_position = Vector3(boat.global_position.x, 0.0, boat.global_position.z)
	var base_position := _cast_target.lerp(return_position, reel_fraction)
	var side_tug := sin(_state_time * 5.0) * 0.35
	var dive := maxf(sin(_state_time * 3.0), 0.0) * 0.06
	bobber.global_position = base_position + Vector3(side_tug, sin(_state_time * 3.5) * 0.02 - dive, 0.0)

func _is_horror_danger_active() -> bool:
	if is_finale:
		return true
	if _horror_director == null or not _horror_director.has_method("is_danger_active"):
		return false
	return bool(_horror_director.call("is_danger_active"))

func _catch_fish() -> void:
	aggression = 0.0
	_update_aggression_feedback(0.0)
	sound_manager.set_reeling_sound(false)
	sound_manager.play_splash()
	tension_bar.value = 100.0
	tension_bar.visible = false
	if _fish_entries.is_empty():
		_finish_and_return()
		return
	var entry := _select_catch_entry()
	var catch_type := String(entry.get("type", "fish"))
	var catch_model: Node3D
	if catch_type == "artifact":
		catch_model = _create_artifact_model(String(entry["key"]))
	else:
		var fish_scene: PackedScene = entry["scene"]
		catch_model = fish_scene.instantiate() as Node3D
	if catch_model == null:
		push_error("Модель улова должна иметь корневой узел Node3D: %s" % String(entry.get("path", entry["key"])))
		_finish_and_return()
		return
	_caught_fish = Node3D.new()
	_caught_fish.name = "CaughtCatch_%s" % String(entry["key"])
	fish_basket.add_child(_caught_fish)
	var start_local := fish_basket.to_local(bobber.global_position)
	_caught_fish.position = start_local
	_caught_fish.add_child(catch_model)
	_disable_fish_physics(catch_model)
	if catch_type != "artifact":
		_configure_fish_materials(_caught_fish, entry["texture"] as Texture2D)
	if catch_type == "mutant":
		_apply_mutant_material(_caught_fish, entry)
	_catch_local_bounds = _get_fish_bounds(_caught_fish)
	if _catch_local_bounds.size == Vector3.ZERO:
		push_error("В модели улова нет MeshInstance3D с геометрией: %s" % String(entry.get("path", entry["key"])))
		_caught_fish.queue_free()
		_caught_fish = null
		_finish_and_return()
		return
	var catch_key := String(entry["key"])
	var fish_weight: float
	if catch_type == "artifact":
		fish_weight = float(entry["weight"])
	else:
		var weight_range: Vector2 = entry.get("weight_range", FISH_WEIGHT_RANGES.get(catch_key, Vector2(0.8, 5.0)))
		fish_weight = snappedf(randf_range(weight_range.x, weight_range.y), 0.1)
	_caught_fish.set_meta("catch_key", catch_key)
	_caught_fish.set_meta("catch_type", catch_type)
	_caught_fish.set_meta("weight", fish_weight)
	if catch_type == "artifact":
		_show_artifact_message(catch_key)
	var fish_length := maxf(_catch_local_bounds.size.x, maxf(_catch_local_bounds.size.y, _catch_local_bounds.size.z))
	var desired_length := remap(fish_weight, 0.2, 15.0, 0.22, 0.60)
	var normalized_scale := 1.0 / maxf(fish_length, 0.001)
	_catch_target_scale = Vector3.ONE * normalized_scale * desired_length
	_caught_fish.scale = _catch_target_scale
	var fish_bounds := _get_fish_bounds(_caught_fish)
	if fish_bounds.size.x > fish_bounds.size.z:
		catch_model.rotation.y = PI * 0.5
	_catch_local_bounds = _get_fish_bounds(_caught_fish)
	_catch_local_center = _catch_local_bounds.get_center()
	var basket_slot := _basket_fish.size()
	var layer := floori(float(basket_slot) / 6.0)
	var column := basket_slot % 3
	var half_size := _get_fish_bounds_in_basket(_caught_fish).size * 0.5
	var center_x_limit := maxf(0.0, minf(0.25, 0.30 - half_size.x))
	var center_x := clampf((float(column) - 1.0) * 0.07, -center_x_limit, center_x_limit)
	var center_z_limit := maxf(0.0, minf(0.12, 0.525 - half_size.z))
	var center_z := randf_range(-center_z_limit, center_z_limit)
	var center_y := minf(0.03 + half_size.y + float(layer) * 0.015, 0.42 - half_size.y - 0.01)
	var target_center := Vector3(center_x, center_y, center_z)
	var catch_center_offset := _caught_fish.transform.basis * _catch_local_center
	_catch_end_center = target_center - catch_center_offset
	_catch_start_center = start_local - catch_center_offset
	_caught_fish.position = _catch_start_center
	bobber.visible = false
	fishing_line.visible = false
	_total_caught_count += 1
	if _total_caught_count == FINALE_CATCH_THRESHOLD:
		_finale_armed = true
	fish_caught.emit(_total_caught_count)
	_state = FishingState.CATCH_FLIGHT
	_state_time = 0.0
	if _catch_tween and _catch_tween.is_running():
		_catch_tween.kill()
	_catch_tween = create_tween()
	_catch_tween.tween_method(_set_catch_progress, 0.0, 1.0, CATCH_FLIGHT_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_catch_tween.tween_callback(_finish_catch_flight)

func _disable_fish_physics(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	if node is AnimationPlayer:
		var animation_player := node as AnimationPlayer
		animation_player.stop()
		animation_player.queue_free()
		return
	if node is AnimationTree:
		var animation_tree := node as AnimationTree
		animation_tree.active = false
		animation_tree.set_process(false)
		animation_tree.set_physics_process(false)
	if node is RigidBody3D:
		var rigid_body := node as RigidBody3D
		rigid_body.freeze = true
		rigid_body.collision_layer = 0
		rigid_body.collision_mask = 0
		rigid_body.sleeping = true
		rigid_body.set_process(false)
		rigid_body.set_physics_process(false)
	elif node is CharacterBody3D:
		var character_body := node as CharacterBody3D
		character_body.velocity = Vector3.ZERO
		character_body.collision_layer = 0
		character_body.collision_mask = 0
		character_body.set_process(false)
		character_body.set_physics_process(false)
	elif node is CollisionObject3D:
		var collision_object := node as CollisionObject3D
		collision_object.collision_layer = 0
		collision_object.collision_mask = 0
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = true
	elif node is CollisionPolygon3D:
		(node as CollisionPolygon3D).disabled = true
	for child in node.get_children().duplicate():
		_disable_fish_physics(child)

func _configure_fish_materials(fish: Node3D, fallback_texture: Texture2D) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(fish, meshes)
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.get_surface_override_material(surface_index)
			if source_material == null:
				source_material = mesh_instance.mesh.surface_get_material(surface_index)
			var material := StandardMaterial3D.new()
			if source_material is StandardMaterial3D:
				material = (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			if material.albedo_texture == null and fallback_texture != null:
				material.albedo_texture = fallback_texture
			material.albedo_color = Color.WHITE
			material.roughness = 0.4
			material.metallic_specular = 0.7
			mesh_instance.set_surface_override_material(surface_index, material)

func _apply_mutant_material(root: Node3D, entry: Dictionary) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	var mutant_key := String(entry["key"])
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var is_eye_mesh := mutant_key == "pale_eel" and (
			mesh_instance.name.to_lower().contains("eye")
			or mesh_instance.name.to_lower().contains("ocular")
		)
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var is_eye_surface: bool = is_eye_mesh
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.28, 0.015, 0.025) if is_eye_surface else entry["color"]
			material.roughness = 0.28 if is_eye_surface else float(entry["roughness"])
			if is_eye_surface:
				material.emission_enabled = true
				material.emission = Color(0.24, 0.025, 0.035)
				material.emission_energy_multiplier = 0.2
			elif mutant_key == "abyssal_angler":
				material.emission_enabled = true
				material.emission = entry["emission"]
				material.emission_energy_multiplier = float(entry["emission_energy"])
			mesh_instance.set_surface_override_material(surface_index, material)

func _create_artifact_model(artifact_key: String) -> Node3D:
	var root := Node3D.new()
	root.name = artifact_key
	if artifact_key == "rusted_compass":
		var casing := MeshInstance3D.new()
		var casing_mesh := CylinderMesh.new()
		casing_mesh.top_radius = 0.13
		casing_mesh.bottom_radius = 0.13
		casing_mesh.height = 0.035
		casing.mesh = casing_mesh
		casing.material_override = _create_artifact_material(Color(0.28, 0.16, 0.075), 0.86, 0.62)
		root.add_child(casing)
		var needle := MeshInstance3D.new()
		var needle_mesh := BoxMesh.new()
		needle_mesh.size = Vector3(0.018, 0.008, 0.19)
		needle.mesh = needle_mesh
		needle.position.y = 0.024
		needle.material_override = _create_artifact_material(Color(0.58, 0.32, 0.12), 0.72, 0.45)
		root.add_child(needle)
	else:
		var cover := MeshInstance3D.new()
		var cover_mesh := BoxMesh.new()
		cover_mesh.size = Vector3(0.28, 0.045, 0.2)
		cover.mesh = cover_mesh
		cover.material_override = _create_artifact_material(Color(0.2, 0.105, 0.055), 0.92, 0.0)
		root.add_child(cover)
		var pages := MeshInstance3D.new()
		var pages_mesh := BoxMesh.new()
		pages_mesh.size = Vector3(0.24, 0.032, 0.17)
		pages.mesh = pages_mesh
		pages.position.y = 0.036
		pages.material_override = _create_artifact_material(Color(0.48, 0.39, 0.25), 0.94, 0.0)
		root.add_child(pages)
		var spine := MeshInstance3D.new()
		var spine_mesh := BoxMesh.new()
		spine_mesh.size = Vector3(0.035, 0.05, 0.205)
		spine.mesh = spine_mesh
		spine.position.x = -0.13
		spine.material_override = _create_artifact_material(Color(0.15, 0.075, 0.04), 0.9, 0.0)
		root.add_child(spine)
	return root

func _create_artifact_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _create_artifact_message() -> void:
	_artifact_message_label = Label.new()
	_artifact_message_label.name = "ArtifactMessage"
	_artifact_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_artifact_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_artifact_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_artifact_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_artifact_message_label.add_theme_font_size_override("font_size", 24)
	_artifact_message_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	_artifact_message_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.01, 0.9))
	_artifact_message_label.add_theme_constant_override("shadow_offset_x", 2)
	_artifact_message_label.add_theme_constant_override("shadow_offset_y", 2)
	_artifact_message_label.hide()
	boat.get_parent().get_node("FishingUI/Root").add_child(_artifact_message_label)

func _show_artifact_message(artifact_key: String) -> void:
	_artifact_message_key = "artifact_compass_msg" if artifact_key == "rusted_compass" else "artifact_logbook_msg"
	_artifact_message_label.text = locale_manager.tr_key(_artifact_message_key)
	_artifact_message_time = 4.0
	_artifact_message_label.show()

func _get_fish_bounds(fish: Node3D) -> AABB:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(fish, meshes)
	var fish_transform_inverse := fish.global_transform.affine_inverse()
	var result := AABB()
	var has_bounds := false
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var mesh_bounds := mesh_instance.get_aabb()
		var relative_transform := fish_transform_inverse * mesh_instance.global_transform
		mesh_bounds = mesh_bounds * relative_transform
		if not has_bounds:
			result = mesh_bounds
			has_bounds = true
		else:
			result = result.merge(mesh_bounds)
	return result

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, result)

func _set_catch_progress(progress: float) -> void:
	if not is_instance_valid(_caught_fish):
		return
	var eased_progress := progress * progress * (3.0 - 2.0 * progress)
	_caught_fish.scale = _catch_target_scale
	_caught_fish.position = _catch_start_center.lerp(_catch_end_center, eased_progress)
	_caught_fish.position.y += sin(progress * PI) * 1.2

func _finish_catch_flight() -> void:
	if not is_instance_valid(_caught_fish):
		push_error("Пойманная рыба исчезла до завершения анимации")
		_state = FishingState.IDLE
		return
	_caught_fish.scale = _catch_target_scale
	_caught_fish.position = _catch_end_center
	var final_center := fish_basket.to_local(_caught_fish.to_global(_catch_local_center))
	_caught_fish.set_meta("basket_center", final_center)
	_basket_fish.append(_caught_fish)
	_catch_records.append({
		"catch_key": String(_caught_fish.get_meta("catch_key")),
		"catch_type": String(_caught_fish.get_meta("catch_type")),
		"weight": float(_caught_fish.get_meta("weight"))
	})
	_current_catch_weight += float(_caught_fish.get_meta("weight"))
	locale_manager.record_best_weight(_current_catch_weight)
	if _basket_fish.size() > MAX_BASKET_FISH:
		var oldest_fish: Node3D = _basket_fish.pop_front()
		oldest_fish.queue_free()
		_catch_records.pop_front()
	_refresh_basket_panel(locale_manager.language_code)
	_state = FishingState.IDLE
	_state_time = 0.0
	_reel_progress = 0.0
	rod_pivot.transform = _rod_rest_transform
	_caught_fish = null

func _finish_and_return() -> void:
	boat.call("set_finale_reeling", false)
	aggression = 0.0
	sound_manager.set_reeling_sound(false)
	sound_manager.set_tension_drone(0.0)
	_update_aggression_feedback(0.0)
	boat.call("set_reeling_stress", 0.0)
	tension_bar.visible = false
	_return_start = bobber.global_position
	_state = FishingState.RETURNING
	_state_time = 0.0

func _update_return() -> void:
	var return_progress := clampf(_state_time / CAST_DURATION, 0.0, 1.0)
	bobber.global_position = _return_start.lerp(rod_tip.global_position, return_progress)
	_update_line()
	if return_progress >= 1.0:
		bobber.visible = false
		fishing_line.visible = false
		_state = FishingState.IDLE
		_state_time = 0.0
		rod_pivot.transform = _rod_rest_transform

func _get_fish_bounds_in_basket(fish: Node3D) -> AABB:
	var fish_bounds := _get_fish_bounds(fish)
	var relative_transform := fish_basket.global_transform.affine_inverse() * fish.global_transform
	return fish_bounds * relative_transform

func _begin_finale_ending() -> void:
	if _state == FishingState.ENDING:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_state = FishingState.ENDING
	_state_time = 0.0
	_ending_time = 0.0
	_ending_returning = false
	_ending_return_time = 0.0
	tension_bar.visible = false
	bobber.visible = false
	fishing_line.visible = false
	sound_manager.set_reeling_sound(false)
	sound_manager.set_tension_drone(1.0)
	leviathan_revealed.emit()
	_create_ending_overlay()

func _create_ending_overlay() -> void:
	var root := boat.get_parent().get_node("FishingUI/Root") as Control
	_ending_overlay = ColorRect.new()
	_ending_overlay.name = "EndingFade"
	_ending_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_ending_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_overlay.z_index = 200
	root.add_child(_ending_overlay)
	_ending_label = Label.new()
	_ending_label.name = "EndingText"
	_ending_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_ending_label.position = Vector2(-380.0, -56.0)
	_ending_label.size = Vector2(760.0, 112.0)
	_ending_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ending_label.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
	_ending_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_label.text = "%s\n\n%s" % [locale_manager.tr_key("ending_text"), locale_manager.tr_key("ending_catches") % _total_caught_count]
	_ending_label.modulate.a = 0.0
	_ending_overlay.add_child(_ending_label)

func _update_ending(delta: float) -> void:
	if _ending_returning:
		_ending_return_time += delta
		_ending_overlay.color.a = move_toward(_ending_overlay.color.a, 1.0, delta * 2.0)
		_ending_label.modulate.a = _ending_overlay.color.a
		if _ending_return_time >= 0.6:
			var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			if error != OK:
				push_error("Unable to return to the main menu: %s" % error_string(error))
				_ending_return_time = 0.0
		return
	_ending_time += delta
	var fade_progress := clampf(_ending_time / 1.5, 0.0, 1.0)
	_ending_overlay.color.a = fade_progress
	_ending_label.modulate.a = clampf(_ending_time / 1.0, 0.0, 1.0)
	if _ending_time >= ENDING_AUTO_RETURN_TIME:
		_begin_ending_return()

func _begin_ending_return() -> void:
	if _ending_returning:
		return
	_ending_returning = true
	_ending_return_time = 0.0

func _create_aggression_vignette() -> void:
	var vignette := ColorRect.new()
	vignette.name = "AggressionVignette"
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.z_index = 100
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float intensity = 0.0;
void fragment() {
	float edge_distance = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float edge_mask = 1.0 - smoothstep(0.0, 0.34, edge_distance);
	float pulse = 0.82 + 0.18 * sin(TIME * 5.0);
	COLOR = vec4(0.008, 0.012, 0.018, edge_mask * intensity * pulse * 0.88);
}
"""
	_vignette_material = ShaderMaterial.new()
	_vignette_material.shader = shader
	vignette.material = _vignette_material
	boat.get_parent().get_node("FishingUI/Root").add_child(vignette)

func _update_aggression_feedback(_delta: float) -> void:
	var intensity := smoothstep(0.7, 1.0, aggression)
	if _vignette_material != null:
		_vignette_material.set_shader_parameter("intensity", intensity)
	boat.call("set_reeling_stress", intensity)
	sound_manager.set_tension_drone(aggression)

func _trigger_monster_attack() -> void:
	sound_manager.play_monster_roar()
	aggression = 0.0
	_update_aggression_feedback(0.0)
	tension_bar.visible = false
	boat.call("trigger_horror_impact")
	_camera_shake_time = 2.0
	_finish_and_return()

func _update_fish_inspection(delta: float) -> void:
	var target_alpha := 0.0
	var aiming_at_basket := false
	if not _shore_prompt_key.is_empty():
		inspect_label.text = "%s — %s" % [
			locale_manager.get_control_binding_text("shore_interact"),
			locale_manager.tr_key(_shore_prompt_key)
		]
		target_alpha = 1.0
	elif not basket_panel.visible:
		var ray := player_camera.get_node_or_null("CatchInspectRay") as RayCast3D
		if ray != null:
			ray.force_raycast_update()
			if ray.is_colliding():
				var collider := ray.get_collider() as CollisionObject3D
				if collider != null and collider.has_meta("basket_inspection"):
					aiming_at_basket = true
					if not _catch_records.is_empty():
						var latest: Dictionary = _catch_records.back()
						var fish_name: String = _catch_display_name(String(latest["catch_key"]), String(latest["catch_type"]))
						inspect_label.text = "%s — %.1f %s" % [fish_name, float(latest["weight"]), locale_manager.tr_key("kg")]
					else:
						inspect_label.text = locale_manager.tr_key("basket_hint")
					target_alpha = 1.0
	inspect_label.modulate.a = move_toward(inspect_label.modulate.a, target_alpha, delta * 5.0)
	inspect_label.visible = inspect_label.modulate.a > 0.01
	var crosshair_target_scale := Vector2.ONE * (1.3 if aiming_at_basket else 1.0)
	crosshair.scale = crosshair.scale.lerp(crosshair_target_scale, clampf(delta * 8.0, 0.0, 1.0))
	crosshair.modulate = crosshair.modulate.lerp(Color(1.0, 0.82, 0.55, 1.0) if aiming_at_basket else Color.WHITE, clampf(delta * 8.0, 0.0, 1.0))

func _shore_cast_hits_land(target: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_cast_start, target)
	query.collision_mask = 1
	query.collide_with_areas = false
	var boat_collision_object := boat as CollisionObject3D
	var excluded: Array[RID] = []
	if boat_collision_object != null:
		excluded.append(boat_collision_object.get_rid())
	if is_instance_valid(_shore_player):
		excluded.append(_shore_player.get_rid())
	query.exclude = excluded
	var space_state := get_world_3d().direct_space_state
	if not space_state.intersect_ray(query).is_empty():
		return true

	var landing_query := PhysicsRayQueryParameters3D.create(
		target + Vector3.UP * 2.0,
		target + Vector3.DOWN * 2.0
	)
	landing_query.collision_mask = SHORE_LANDING_COLLISION_LAYER
	return not space_state.intersect_ray(landing_query).is_empty()

func _is_lantern_out() -> bool:
	if _horror_director == null:
		return false
	return _horror_director.get("lantern_lit") == false

func _update_line() -> void:
	_line_mesh.clear_surfaces()
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)
	_line_mesh.surface_add_vertex(fishing_line.to_local(rod_tip.global_position))
	_line_mesh.surface_add_vertex(fishing_line.to_local(bobber_line_anchor.global_position))
	_line_mesh.surface_end()
