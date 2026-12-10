extends Node3D

const SCREEN_SCRIPT = preload("res://scripts/deep_sea_radar_screen.gd")
const RADAR_RANGE := 240.0

var _boat: Node3D
var _landmarks: Node3D
var _sound_manager: Node
var _screen: Control
var _sweep_time := 0.0

func _ready() -> void:
	_boat = get_parent() as Node3D
	_landmarks = _boat.get_parent().get_node_or_null("OceanLandmarks") as Node3D
	_sound_manager = get_node_or_null("/root/SoundManager")
	if _landmarks == null:
		push_error("DeepSeaRadar requires an OceanLandmarks node beside the boat")
		set_process(false)
		return
	if _sound_manager == null or not _sound_manager.has_method("set_radar_signal"):
		push_error("DeepSeaRadar requires SoundManager.set_radar_signal")
		set_process(false)
		return
	_create_radar_model()

func _process(delta: float) -> void:
	if not visible or _screen == null:
		_sound_manager.call("set_radar_signal", -1.0, false)
		return
	_sweep_time = fposmod(_sweep_time + delta * 1.8, TAU)
	var target: Vector3 = _landmarks.call("get_abyss_site")
	var direction := target - _boat.global_position
	direction.y = 0.0
	var distance := direction.length()
	var local_direction := _boat.global_basis.inverse() * direction.normalized()
	var abyss_unlocked := bool(_landmarks.get("abyss_unlocked"))
	_screen.call("set_target", Vector2(local_direction.x, local_direction.z), distance, abyss_unlocked, _sweep_time)
	_sound_manager.call("set_radar_signal", distance, true)

func _create_radar_model() -> void:
	var housing_material := StandardMaterial3D.new()
	housing_material.albedo_color = Color(0.035, 0.05, 0.052)
	housing_material.metallic = 0.52
	housing_material.roughness = 0.38

	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.11, 0.15, 0.14)
	trim_material.metallic = 0.72
	trim_material.roughness = 0.28

	_add_box("RadarBase", Vector3(0.34, 0.08, 0.3), Vector3(0.0, 0.035, 0.0), housing_material)
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 0.085
	pedestal.bottom_radius = 0.11
	pedestal.height = 0.16
	pedestal.radial_segments = 10
	_add_mesh("RadarPedestal", pedestal, Vector3(0.0, 0.15, 0.0), trim_material)

	_add_box("RadarConsole", Vector3(0.32, 0.11, 0.22), Vector3(0.0, 0.29, -0.035), housing_material)
	var bezel := TorusMesh.new()
	bezel.inner_radius = 0.115
	bezel.outer_radius = 0.145
	bezel.rings = 6
	bezel.ring_segments = 24
	_add_mesh("RadarBezel", bezel, Vector3(0.0, 0.31, 0.105), trim_material, Vector3(PI / 2.0, 0.0, 0.0))

	var viewport := SubViewport.new()
	viewport.name = "RadarViewport"
	viewport.size = Vector2i(192, 192)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var screen := Control.new()
	screen.name = "RadarDisplay"
	screen.set_script(SCREEN_SCRIPT)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(screen)
	_screen = screen

	var display_mesh := PlaneMesh.new()
	display_mesh.size = Vector2(0.25, 0.25)
	var display_material := StandardMaterial3D.new()
	display_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display_material.albedo_texture = viewport.get_texture()
	display_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	display_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	display_material.emission_enabled = true
	display_material.emission = Color(0.65, 1.0, 0.78)
	display_material.emission_energy_multiplier = 0.38
	_add_mesh("RadarScreen", display_mesh, Vector3(0.0, 0.31, 0.108), display_material, Vector3(PI / 2.0, 0.0, 0.0))

	var toggle_material := StandardMaterial3D.new()
	toggle_material.albedo_color = Color(0.19, 0.23, 0.2)
	toggle_material.metallic = 0.65
	toggle_material.roughness = 0.3
	var toggle := CylinderMesh.new()
	toggle.top_radius = 0.025
	toggle.bottom_radius = 0.035
	toggle.height = 0.07
	toggle.radial_segments = 8
	_add_mesh("PowerToggle", toggle, Vector3(0.12, 0.38, -0.035), toggle_material)

func _add_box(mesh_name: String, box_size: Vector3, mesh_position: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = box_size
	_add_mesh(mesh_name, box, mesh_position, material)

func _add_mesh(
	mesh_name: String,
	mesh_resource: Mesh,
	mesh_position: Vector3,
	material: Material,
	mesh_rotation: Vector3 = Vector3.ZERO
) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = mesh_name
	mesh_instance.mesh = mesh_resource
	mesh_instance.material_override = material
	mesh_instance.position = mesh_position
	mesh_instance.rotation = mesh_rotation
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
