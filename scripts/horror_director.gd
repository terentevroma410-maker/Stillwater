extends Node

const FOG_START_DISTANCE := 30.0
const FOG_END_DISTANCE := 10.0
const FINALE_FOG_DISTANCE := 6.0
const HORROR_CATCHES_TO_MAX := 20.0
const FINALE_CATCH_THRESHOLD := 20
const MONSTER_MIN_RADIUS := 8.0
const MONSTER_MAX_RADIUS := 15.0
const MONSTER_BASE_SCALE := 8.0
const LEVIATHAN_SCALE := 18.0
const BARRACUDA_TEXTURE := preload("res://assets/fishers/textures/Barracuda.png")
const BARRACUDA_SCENE_PATH := "res://assets/fishers/FBX/Barracuda.fbx"
const BARRACUDA_SCENE := preload("res://assets/fishers/FBX/Barracuda.fbx")
const LEVIATHAN_RISE_DURATION := 2.4
const LANTERN_CATCH_THRESHOLD := 6

@onready var main := get_parent()
@onready var boat: Node3D = main.get_node("Boat")
@onready var world_environment: WorldEnvironment = main.get_node("WorldEnvironment")
@onready var lantern_light: OmniLight3D = boat.get_node("LanternLight")
@onready var basket_light: OmniLight3D = boat.get_node("FishBasket/BasketLight")

var _environment: Environment
var _monster: Node3D
var _monster_model: Node3D
var _caught_count := 0
var _target_fog_distance := FOG_START_DISTANCE
var _monster_timer := 6.0
var _monster_visible_time := 0.0
var _monster_angle := 0.0
var _monster_radius := 11.0
var _monster_active := false
var _finale_started := false
var _abyss_unlocked := false
var _leviathan_revealing := false
var _leviathan_time := 0.0
var _leviathan_start := Vector3.ZERO
var _leviathan_end := Vector3.ZERO
var _leviathan_material: StandardMaterial3D
var _lantern_light_energy := 0.0
var _basket_light_energy := 0.0
var lantern_lit := true
var _lantern_hint_label: Label
var _locale_manager: Variant

func _ready() -> void:
	_lantern_light_energy = lantern_light.light_energy
	_basket_light_energy = basket_light.light_energy
	_environment = world_environment.environment
	if _environment == null:
		push_error("HorrorDirector requires a WorldEnvironment resource")
		return
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 0.0
	_environment.fog_depth_end = FOG_START_DISTANCE
	if OS.has_feature("web"):
		_environment.volumetric_fog_enabled = false
		_environment.glow_enabled = false
		var moonlight := main.get_node_or_null("Moonlight") as DirectionalLight3D
		if moonlight != null:
			moonlight.shadow_enabled = false
		var web_lantern_light := boat.get_node_or_null("LanternLight") as OmniLight3D
		if web_lantern_light != null:
			web_lantern_light.shadow_enabled = false
	_create_sea_monster()
	var fishing_controller: Node = boat.get_node("FishingController")
	fishing_controller.fish_caught.connect(_on_fish_caught)
	fishing_controller.finale_started.connect(begin_finale)
	fishing_controller.leviathan_revealed.connect(reveal_leviathan)
	_locale_manager = get_node("/root/LocaleManager")
	_create_lantern_hint()

func _process(delta: float) -> void:
	_update_lantern_interaction(delta)
	if _environment == null:
		return
	var fog_change_speed := 7.0 if _finale_started else 2.4
	_environment.fog_depth_end = move_toward(_environment.fog_depth_end, _target_fog_distance, delta * fog_change_speed)
	if _leviathan_revealing:
		_update_leviathan(delta)
		return
	if _finale_started:
		return
	if not _abyss_unlocked:
		return
	if _monster_active:
		_update_monster(delta)
	else:
		_monster_timer -= delta
		if _monster_timer <= 0.0:
			_show_monster()

func _create_sea_monster() -> void:
	_monster = Node3D.new()
	_monster.name = "SeaMonster"
	var packed_model: PackedScene = BARRACUDA_SCENE
	_monster_model = packed_model.instantiate() as Node3D
	if _monster_model == null:
		push_error("Leviathan fallback must have a Node3D root: %s" % BARRACUDA_SCENE_PATH)
		return
	_monster.add_child(_monster_model)
	_normalize_monster_model(_monster_model)
	_apply_leviathan_material(_monster_model)
	_monster.scale = Vector3.ONE * MONSTER_BASE_SCALE
	_monster.visible = false
	main.add_child.call_deferred(_monster)

func _normalize_monster_model(model_root: Node3D) -> void:
	var bounds := _get_monster_bounds(model_root, Transform3D.IDENTITY)
	if bounds.size == Vector3.ZERO:
		push_error("Leviathan model has no mesh geometry: %s" % BARRACUDA_SCENE_PATH)
		return
	var longest_axis := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	model_root.scale *= 0.8 / longest_axis

func _get_monster_bounds(node: Node, parent_transform: Transform3D) -> AABB:
	var node_transform := parent_transform
	if node is Node3D:
		node_transform = parent_transform * (node as Node3D).transform
	var result := AABB()
	var has_bounds := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result = (node as MeshInstance3D).get_aabb() * node_transform
		has_bounds = true
	for child in node.get_children():
		var child_bounds := _get_monster_bounds(child, node_transform)
		if child_bounds.size == Vector3.ZERO:
			continue
		if has_bounds:
			result = result.merge(child_bounds)
		else:
			result = child_bounds
			has_bounds = true
	return result

func _apply_leviathan_material(root: Node) -> void:
	var texture: Texture2D = BARRACUDA_TEXTURE
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	_leviathan_material = StandardMaterial3D.new()
	_leviathan_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_leviathan_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_leviathan_material.albedo_color = Color("#05070a")
	_leviathan_material.albedo_texture = texture
	_leviathan_material.roughness = 0.18
	_leviathan_material.metallic_specular = 0.8
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			mesh_instance.set_surface_override_material(surface_index, _leviathan_material)

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, result)

func _on_fish_caught(count: int) -> void:
	_caught_count = count
	var fear_ratio := clampf(float(_caught_count) / HORROR_CATCHES_TO_MAX, 0.0, 1.0)
	_target_fog_distance = lerpf(FOG_START_DISTANCE, FOG_END_DISTANCE, fear_ratio)
	boat.call("set_horror_intensity", fear_ratio)
	_monster_timer = minf(_monster_timer, randf_range(1.0, 4.0))
	_try_extinguish_lantern()

func begin_finale() -> void:
	if not _abyss_unlocked:
		push_error("Cannot begin the finale before reaching the Abyss Island")
		return
	if _caught_count < FINALE_CATCH_THRESHOLD:
		push_error("Cannot begin the finale before %d fish have been caught" % FINALE_CATCH_THRESHOLD)
		return
	if _finale_started:
		return
	_finale_started = true
	_monster_active = false
	_monster.visible = false
	_target_fog_distance = FINALE_FOG_DISTANCE
	boat.call("set_horror_intensity", 1.0)

func unlock_abyss() -> void:
	_abyss_unlocked = true
	_monster_timer = minf(_monster_timer, 6.0)

func reveal_leviathan() -> void:
	if not _finale_started or not is_instance_valid(_monster):
		push_error("Cannot reveal Leviathan before the finale is initialized")
		return
	_leviathan_revealing = true
	_leviathan_time = 0.0
	_monster.visible = true
	var forward := -boat.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	_leviathan_start = boat.global_position + forward * 5.0 + Vector3.UP * -3.0
	_leviathan_end = boat.global_position + forward * 2.8 + Vector3.UP * 1.6
	_monster.global_position = _leviathan_start
	_monster.scale = Vector3.ONE * LEVIATHAN_SCALE * 0.12
	_monster.rotation.y = atan2(forward.x, forward.z)
	_leviathan_material.albedo_color.a = 0.0
	get_node("/root/SoundManager").call("play_monster_roar")
	boat.call("extinguish_lantern")
	boat.call("trigger_horror_impact")

func _update_leviathan(delta: float) -> void:
	_leviathan_time += delta
	var progress := clampf(_leviathan_time / LEVIATHAN_RISE_DURATION, 0.0, 1.0)
	var eased := progress * progress * (3.0 - 2.0 * progress)
	_monster.global_position = _leviathan_start.lerp(_leviathan_end, eased)
	_monster.scale = Vector3.ONE * LEVIATHAN_SCALE * lerpf(0.12, 1.0, eased)
	_leviathan_material.albedo_color.a = smoothstep(0.0, 0.28, progress)
	if progress >= 1.0:
		_leviathan_revealing = false

func _show_monster() -> void:
	_monster_active = true
	_monster.visible = true
	_monster_angle = randf_range(0.0, TAU)
	_monster_radius = randf_range(MONSTER_MIN_RADIUS, MONSTER_MAX_RADIUS)
	_monster_visible_time = randf_range(10.0, 16.0)
	_try_extinguish_lantern()

func _update_monster(delta: float) -> void:
	_monster_visible_time -= delta
	_monster_angle += delta * 0.11
	var offset := Vector3(cos(_monster_angle) * _monster_radius, -1.15, sin(_monster_angle) * _monster_radius)
	_monster.global_position = boat.global_position + offset
	_monster.rotation.y = -_monster_angle + PI * 0.5
	var fade := clampf(_monster_visible_time / 2.0, 0.0, 1.0)
	_leviathan_material.albedo_color.a = fade
	if _monster_visible_time <= 0.0:
		_monster.visible = false
		_monster_active = false
		_monster_timer = randf_range(18.0, maxf(24.0, 52.0 - float(_caught_count) * 1.2))

func _create_lantern_hint() -> void:
	var root := main.get_node_or_null("FishingUI/Root") as Control
	if root == null:
		push_error("Lantern hint requires the FishingUI/Root control node")
		return
	_lantern_hint_label = Label.new()
	_lantern_hint_label.name = "LanternHint"
	_lantern_hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_lantern_hint_label.position = Vector2(-300.0, -48.0)
	_lantern_hint_label.size = Vector2(600.0, 32.0)
	_lantern_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lantern_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lantern_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_hint_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))
	_lantern_hint_label.add_theme_font_size_override("font_size", 18)
	_lantern_hint_label.text = ""
	_lantern_hint_label.modulate.a = 0.0
	_lantern_hint_label.visible = false
	root.add_child(_lantern_hint_label)

func is_lantern_lit() -> bool:
	return lantern_lit

func is_danger_active() -> bool:
	return _monster_active or _finale_started

func _update_lantern_interaction(delta: float) -> void:
	if _lantern_hint_label == null:
		return
	var should_show_hint := not lantern_lit
	if should_show_hint and _locale_manager != null:
		_lantern_hint_label.text = String(_locale_manager.call("tr_key", "relight_lantern"))
	var target_alpha := 1.0 if should_show_hint else 0.0
	_lantern_hint_label.modulate.a = move_toward(_lantern_hint_label.modulate.a, target_alpha, delta * 5.0)
	_lantern_hint_label.visible = _lantern_hint_label.modulate.a > 0.01

func _try_extinguish_lantern() -> void:
	if not lantern_lit:
		return
	if _caught_count < LANTERN_CATCH_THRESHOLD:
		return
	_set_lantern_lit(false)

func _set_lantern_lit(lit: bool) -> void:
	lantern_lit = lit
	if not is_instance_valid(lantern_light):
		return
	lantern_light.visible = lit
	lantern_light.light_energy = _lantern_light_energy if lit else 0.0
	basket_light.visible = lit
	basket_light.light_energy = _basket_light_energy if lit else 0.0

func _relight_lantern() -> void:
	_set_lantern_lit(true)
	var sound_manager := get_node_or_null("/root/SoundManager")
	if sound_manager != null:
		sound_manager.call("play_splash")

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("relight_lantern") or event.is_echo():
		return
	if lantern_lit:
		return
	_relight_lantern()
	get_viewport().set_input_as_handled()
