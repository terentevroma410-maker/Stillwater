extends Node3D

signal abyss_entered

const ROCK_SITES: Array[Vector3] = [
	Vector3(28.0, 0.0, -39.0),
	Vector3(-57.0, 0.0, -39.0),
	Vector3(-96.0, 0.0, -12.0),
	Vector3(-68.0, 0.0, 84.0),
	Vector3(18.0, 0.0, -102.0),
]
const LIGHTHOUSE_SITE := Vector3(18.0, 0.0, -102.0)
const LIGHTHOUSE_BASE_HEIGHT := 6.0
const ABYSS_SITE := Vector3(88.0, 0.0, -168.0)
const ABYSS_ZONE_RADIUS := 52.0
const ROCK_SEGMENTS := 7
const TERRAIN_COLLISION_LAYER := 1
const BOAT_COLLISION_LAYER := 8
const LANDING_COLLISION_LAYER := 32
const SHORE_INTERACT_DISTANCE := 20.0
const BOAT_INTERACT_DISTANCE := 7.5
const MAX_DISEMBARK_SPEED := 0.8

var _noise := FastNoiseLite.new()
var _beacon: SpotLight3D
var _lantern_glow: OmniLight3D
var _abyss_glow: OmniLight3D
var _rock_material: StandardMaterial3D
var _lighthouse_collision_body: StaticBody3D
var _boat: CharacterBody3D
var _fishing_controller: Node
var _shore_player: CharacterBody3D
var _shore_sites: Array[Dictionary] = []
var abyss_unlocked := false
var _time := 0.0

func _ready() -> void:
	_noise.seed = 4172
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.22
	_boat = get_parent().get_node("Boat") as CharacterBody3D
	_create_rock_mesh()
	_create_lighthouse()
	_create_abyss_island()
	_create_shore_landings()
	_fishing_controller = _boat.get_node_or_null("FishingController")
	if _fishing_controller == null:
		push_error("OceanLandmarks requires the boat's FishingController node")

func _process(delta: float) -> void:
	_time += delta
	if not abyss_unlocked:
		var boat_position := Vector2(_boat.global_position.x, _boat.global_position.z)
		var abyss_position := Vector2(ABYSS_SITE.x, ABYSS_SITE.z)
		if boat_position.distance_to(abyss_position) <= ABYSS_ZONE_RADIUS:
			abyss_unlocked = true
			abyss_entered.emit()
	if is_instance_valid(_beacon):
		_beacon.rotate_y(delta * 0.24)
		_beacon.light_energy = 0.2 + sin(_time * 1.1) * 0.025
	if is_instance_valid(_lantern_glow):
		_lantern_glow.light_energy = 0.13 + sin(_time * 1.1) * 0.02
	if is_instance_valid(_abyss_glow):
		_abyss_glow.light_energy = 0.24 + sin(_time * 0.42) * 0.055
	_update_shore_prompt()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("shore_interact") or event.is_echo():
		return
	if _shore_player != null:
		if _shore_player.global_position.distance_to(_boat.global_position) > BOAT_INTERACT_DISTANCE:
			push_warning("Cannot board the boat: move closer to it.")
		else:
			_return_to_boat()
	else:
		_try_disembark()
	get_viewport().set_input_as_handled()

func _try_disembark() -> void:
	if not is_instance_valid(_boat):
		push_error("Cannot disembark: the boat is unavailable.")
		return
	var landing := _get_nearby_landing(_boat.global_position)
	if landing.is_empty():
		push_warning("Cannot disembark: move within %.0f m of a shore landing." % SHORE_INTERACT_DISTANCE)
		return
	if _boat.velocity.length() > MAX_DISEMBARK_SPEED:
		push_warning("Cannot disembark: stop the boat first.")
		return
	if not is_instance_valid(_fishing_controller):
		push_error("Cannot disembark: the fishing controller is unavailable.")
		return
	var blocked_reason := String(_fishing_controller.call("get_shore_mode_block_reason"))
	if not blocked_reason.is_empty():
		push_warning("Cannot disembark: %s." % blocked_reason)
		return
	var safe_spawn := _find_safe_shore_spawn(landing)
	if safe_spawn.is_empty():
		push_warning("Cannot disembark at %s: no safe, walkable ground was found." % landing["label"])
		return
	var spawn_position: Vector3 = safe_spawn["position"]
	_disembark(landing, spawn_position)

func _create_shore_landings() -> void:
	for index in range(ROCK_SITES.size()):
		var label := "Lighthouse" if ROCK_SITES[index] == LIGHTHOUSE_SITE else "Reef%d" % (index + 1)
		_add_shore_landing(label, ROCK_SITES[index], 13.0)
	_add_shore_landing("Abyss", ABYSS_SITE, 31.0)

func _add_shore_landing(label: String, site: Vector3, shore_radius: float) -> void:
	var sea_direction := Vector3(-site.x, 0.0, -site.z).normalized()
	if sea_direction.is_zero_approx():
		sea_direction = Vector3.FORWARD
	var dock_center := site + sea_direction * (shore_radius + 2.0)
	dock_center.y = 0.38
	var landing := StaticBody3D.new()
	landing.name = "%sShoreLanding" % label
	landing.position = dock_center
	landing.rotation.y = atan2(-sea_direction.x, -sea_direction.z)
	landing.collision_layer = LANDING_COLLISION_LAYER
	landing.collision_mask = 0
	add_child(landing)

	var platform_size := Vector3(8.0, 0.76, 14.0)
	var collision := CollisionShape3D.new()
	collision.name = "RockShelfCollision"
	var box := BoxShape3D.new()
	box.size = platform_size
	collision.shape = box
	landing.add_child(collision)
	_shore_sites.append({
		"label": label,
		"site": site,
		"shore_radius": shore_radius,
		"dock_center": dock_center,
		"sea_direction": sea_direction
	})

func _get_nearby_landing(world_position: Vector3) -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := SHORE_INTERACT_DISTANCE
	for site in _shore_sites:
		var dock_center: Vector3 = site["dock_center"]
		var distance := Vector2(world_position.x - dock_center.x, world_position.z - dock_center.z).length()
		if distance < nearest_distance:
			nearest = site
			nearest_distance = distance
	return nearest

func _update_shore_prompt() -> void:
	if _fishing_controller == null or not _fishing_controller.has_method("set_shore_prompt"):
		return
	if _shore_player != null:
		var can_reboard := _shore_player.global_position.distance_to(_boat.global_position) <= BOAT_INTERACT_DISTANCE
		_fishing_controller.call(
			"set_shore_prompt",
			"shore_embark" if can_reboard else ""
		)
		return
	var landing := _get_nearby_landing(_boat.global_position)
	if (
		landing.is_empty()
		or _boat.velocity.length() > MAX_DISEMBARK_SPEED
	):
		_fishing_controller.call("set_shore_prompt", "")
		return
	_fishing_controller.call("set_shore_prompt", "shore_disembark")

func _find_safe_shore_spawn(landing: Dictionary) -> Dictionary:
	var site: Vector3 = landing["site"]
	var shore_radius: float = landing["shore_radius"]
	var direction_to_boat := Vector3(
		_boat.global_position.x - site.x,
		0.0,
		_boat.global_position.z - site.z
	).normalized()
	if direction_to_boat.is_zero_approx():
		direction_to_boat = landing["sea_direction"]

	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = TERRAIN_COLLISION_LAYER
	query.exclude = [_boat.get_rid()]
	var radial_ratios := [0.3, 0.4, 0.5, 0.6, 0.7]
	var angle_offsets := [0.0, -20.0, 20.0, -40.0, 40.0]
	for radial_ratio in radial_ratios:
		for angle_offset in angle_offsets:
			var direction := direction_to_boat.rotated(Vector3.UP, deg_to_rad(angle_offset))
			var candidate := site + direction * shore_radius * radial_ratio
			query.from = Vector3(candidate.x, site.y + 45.0, candidate.z)
			query.to = Vector3(candidate.x, site.y - 20.0, candidate.z)
			var hit := space_state.intersect_ray(query)
			if hit.is_empty():
				continue
			var hit_position: Vector3 = hit["position"]
			var hit_normal: Vector3 = hit["normal"]
			if hit_position.y <= 0.5 or hit_normal.y < 0.65:
				continue
			return {"position": hit_position + Vector3.UP * 0.08}
	return {}

func _disembark(landing: Dictionary, spawn_position: Vector3) -> void:
	if _fishing_controller == null or not _fishing_controller.has_method("set_shore_mode"):
		push_error("Cannot disembark: the fishing controller cannot switch to shore mode.")
		return
	var blocked_reason := String(_fishing_controller.call("get_shore_mode_block_reason"))
	if not blocked_reason.is_empty():
		push_warning("Cannot disembark: %s." % blocked_reason)
		return
	_boat.call("set_docked", true)
	_shore_player = CharacterBody3D.new()
	_shore_player.name = "ShorePlayer"
	_shore_player.collision_layer = 16
	_shore_player.collision_mask = TERRAIN_COLLISION_LAYER | BOAT_COLLISION_LAYER | LANDING_COLLISION_LAYER
	_shore_player.set_script(load("res://scripts/shore_player.gd"))
	add_child(_shore_player)

	var basket_panel := get_node_or_null("../FishingUI/Root/BasketPanel") as Control
	_shore_player.call("configure", spawn_position, basket_panel)
	var site: Vector3 = landing["site"]
	var facing_direction := Vector3(
		_boat.global_position.x - site.x,
		0.0,
		_boat.global_position.z - site.z
	).normalized()
	if facing_direction.is_zero_approx():
		facing_direction = landing["sea_direction"]
	_shore_player.call("set_facing", facing_direction)
	var boat_look := _boat.get_node_or_null("Head")
	if boat_look != null and boat_look.has_method("set_look_enabled"):
		boat_look.call("set_look_enabled", false)
	var shore_camera := _shore_player.call("activate") as Camera3D
	if shore_camera == null:
		_shore_player.queue_free()
		_shore_player = null
		_boat.call("set_docked", false)
		if boat_look != null and boat_look.has_method("set_look_enabled"):
			boat_look.call("set_look_enabled", true)
		push_error("Cannot disembark: the shore player camera could not be activated.")
		return
	if not bool(_fishing_controller.call("set_shore_mode", true, shore_camera)):
		_shore_player.queue_free()
		_shore_player = null
		_boat.call("set_docked", false)
		if boat_look != null and boat_look.has_method("set_look_enabled"):
			boat_look.call("set_look_enabled", true)
		var boat_camera := _boat.get_node_or_null("Head/PlayerCamera") as Camera3D
		if boat_camera != null:
			boat_camera.make_current()
		push_error("Cannot disembark: switching fishing control to the shore player failed.")

func _return_to_boat() -> void:
	if _shore_player == null or _fishing_controller == null:
		return
	var blocked_reason := String(_fishing_controller.call("get_shore_mode_block_reason"))
	if not blocked_reason.is_empty():
		push_warning("Cannot board the boat: %s." % blocked_reason)
		return
	var boat_camera := _boat.get_node_or_null("Head/PlayerCamera") as Camera3D
	if boat_camera == null:
		push_error("Cannot board the boat: the boat camera is unavailable.")
		return
	if not bool(_fishing_controller.call("set_shore_mode", false, boat_camera)):
		push_error("Cannot board the boat: switching fishing control to the boat failed.")
		return
	var boat_look := _boat.get_node_or_null("Head")
	if boat_look != null and boat_look.has_method("set_look_enabled"):
		boat_look.call("set_look_enabled", true)
	_shore_player.queue_free()
	_shore_player = null
	_boat.call("set_docked", false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _create_rock_mesh() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137

	for site_index in range(ROCK_SITES.size()):
		var site := ROCK_SITES[site_index]
		_append_rock(
			surface,
			site,
			Vector2(8.5 + float(site_index % 3), 7.5 + float(site_index % 2)),
			7.5 + float(site_index % 3),
			rng
		)
		for peak_index in range(2):
			var angle := rng.randf_range(0.0, TAU)
			var offset := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(2.0, 4.0)
			var peak_center := site + offset + Vector3.UP * -1.5
			var peak_radius := rng.randf_range(2.7, 3.8)
			_append_rock(
				surface,
				peak_center,
				Vector2(peak_radius, peak_radius * rng.randf_range(0.78, 1.18)),
				rng.randf_range(10.0, 15.0),
				rng
			)

	surface.generate_normals()
	_rock_material = _make_stone_material(
		4172,
		Color(0.095, 0.115, 0.125),
		Color(0.36, 0.39, 0.40)
	)
	_rock_material.metallic = 0.0
	_rock_material.roughness = 0.82
	_rock_material.metallic_specular = 0.22
	_rock_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var rocks := MeshInstance3D.new()
	rocks.name = "RockIslandsAndReefs"
	rocks.mesh = surface.commit()
	_assign_surface_material(rocks, _rock_material)
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(rocks)
	_add_trimesh_collision("RockIslandsAndReefsCollision", rocks.mesh)

func _create_abyss_island() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 56291
	_append_rock(surface, ABYSS_SITE, Vector2(25.0, 29.0), 19.0, rng)
	for fang_index in range(4):
		var angle := TAU * float(fang_index) / 4.0 + 0.35
		var offset := Vector3(cos(angle) * 19.0, 0.0, sin(angle) * 21.0)
		var fang_center := ABYSS_SITE + offset + Vector3.UP * -1.5
		_append_rock(
			surface,
			fang_center,
			Vector2(10.0 + float(fang_index % 2) * 2.0, 9.0),
			31.0 + float(fang_index % 3) * 5.0,
			rng
		)
	surface.generate_normals()

	var abyss_material := _make_stone_material(
		56291,
		Color(0.055, 0.07, 0.085),
		Color(0.25, 0.30, 0.34)
	)
	abyss_material.metallic = 0.0
	abyss_material.roughness = 0.84
	abyss_material.metallic_specular = 0.2
	abyss_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var island := MeshInstance3D.new()
	island.name = "AbyssIslandAndFangs"
	island.mesh = surface.commit()
	_assign_surface_material(island, abyss_material)
	island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(island)
	_add_trimesh_collision("AbyssIslandCollision", island.mesh)

	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(0.035, 0.12, 0.13)
	glow_material.emission_enabled = true
	glow_material.emission = Color(0.025, 0.16, 0.18)
	glow_material.emission_energy_multiplier = 0.38
	glow_material.disable_fog = true
	var glow_mesh := SphereMesh.new()
	glow_mesh.radius = 1.2
	glow_mesh.height = 2.4
	glow_mesh.radial_segments = 8
	glow_mesh.rings = 4
	var glow := MeshInstance3D.new()
	glow.name = "AbyssBeacon"
	glow.mesh = glow_mesh
	_assign_surface_material(glow, glow_material)
	glow.position = ABYSS_SITE + Vector3.UP * 21.0
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	var glow_collision_body := StaticBody3D.new()
	glow_collision_body.name = "AbyssBeaconCollision"
	glow_collision_body.collision_layer = TERRAIN_COLLISION_LAYER
	glow_collision_body.collision_mask = 0
	glow_collision_body.position = glow.position
	add_child(glow_collision_body)
	var glow_collision := CollisionShape3D.new()
	var glow_shape := SphereShape3D.new()
	glow_shape.radius = glow_mesh.radius
	glow_collision.shape = glow_shape
	glow_collision_body.add_child(glow_collision)

	_abyss_glow = OmniLight3D.new()
	_abyss_glow.name = "AbyssGlow"
	_abyss_glow.position = ABYSS_SITE + Vector3.UP * 19.0
	_abyss_glow.light_color = Color(0.12, 0.48, 0.52)
	_abyss_glow.light_energy = 0.24
	_abyss_glow.omni_range = 38.0
	_abyss_glow.shadow_enabled = false
	_abyss_glow.light_volumetric_fog_energy = 0.0
	add_child(_abyss_glow)

func _make_stone_material(seed_value: int, dark_color: Color, light_color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = _make_noise_texture(
		seed_value,
		0.08,
		false,
		dark_color.lightened(0.22),
		light_color.lightened(0.25)
	)
	material.normal_enabled = true
	material.normal_texture = _make_noise_texture(seed_value + 1, 0.12, true)
	material.roughness_texture = _make_noise_texture(
		seed_value + 2,
		0.1,
		false,
		Color(0.58, 0.58, 0.58),
		Color(0.92, 0.92, 0.92)
	)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(0.18, 0.18, 0.18)
	material.vertex_color_use_as_albedo = true
	material.disable_fog = true
	return material

func _make_noise_texture(
	seed_value: int,
	frequency: float,
	as_normal_map: bool = false,
	dark_color: Color = Color.WHITE,
	light_color: Color = Color(0.65, 0.65, 0.65)
) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4

	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.noise = noise
	texture.generate_mipmaps = true
	texture.as_normal_map = as_normal_map
	texture.bump_strength = 2.0
	if not as_normal_map:
		var color_ramp := Gradient.new()
		color_ramp.set_color(0, dark_color)
		color_ramp.set_color(1, light_color)
		texture.color_ramp = color_ramp
	return texture

func _add_trimesh_collision(body_name: String, mesh: Mesh) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = TERRAIN_COLLISION_LAYER
	body.collision_mask = 0
	add_child(body)
	var collision := CollisionShape3D.new()
	collision.name = "TerrainCollision"
	collision.shape = mesh.create_trimesh_shape()
	if collision.shape == null:
		push_error("Failed to create terrain collision shape: %s" % body_name)
		body.queue_free()
		return
	body.add_child(collision)

func _assign_surface_material(mesh_instance: MeshInstance3D, material: Material) -> void:
	if mesh_instance.mesh == null:
		push_error("Cannot assign material to mesh without geometry: %s" % mesh_instance.name)
		return
	var surface_count := mesh_instance.mesh.get_surface_count()
	if surface_count == 0:
		push_error("Cannot assign material to mesh with no surfaces: %s" % mesh_instance.name)
		return
	for surface_index in range(surface_count):
		mesh_instance.set_surface_override_material(surface_index, material)

func _append_rock(
	surface: SurfaceTool,
	center: Vector3,
	radius: Vector2,
	height: float,
	rng: RandomNumberGenerator
) -> void:
	var ring_heights := PackedFloat32Array([-14.0, -5.0, 0.0, height * 0.34, height * 0.72, height])
	var ring_scales := PackedFloat32Array([0.72, 1.0, 0.9, 0.65, 0.36, 0.015])
	var ring_vertices: Array[PackedVector3Array] = []
	var angle_offset := rng.randf_range(0.0, TAU)

	for ring_index in range(ring_heights.size()):
		var vertices := PackedVector3Array()
		for segment_index in range(ROCK_SEGMENTS):
			var angle := angle_offset + TAU * float(segment_index) / float(ROCK_SEGMENTS)
			var direction := Vector3(cos(angle), 0.0, sin(angle))
			var sample := _noise.get_noise_3d(
				center.x + direction.x * radius.x,
				center.y + ring_heights[ring_index],
				center.z + direction.z * radius.y
			)
			var radial_noise := 1.0 + sample * 0.2 + rng.randf_range(-0.09, 0.09)
			var vertical_noise := sample * 1.2 + rng.randf_range(-0.45, 0.45)
			vertices.append(center + Vector3(
				direction.x * radius.x * ring_scales[ring_index] * radial_noise,
				ring_heights[ring_index] + vertical_noise,
				direction.z * radius.y * ring_scales[ring_index] * radial_noise
			))
		ring_vertices.append(vertices)

	for ring_index in range(ring_vertices.size() - 1):
		var lower := ring_vertices[ring_index]
		var upper := ring_vertices[ring_index + 1]
		for segment_index in range(ROCK_SEGMENTS):
			var next_index := (segment_index + 1) % ROCK_SEGMENTS
			_add_triangle(surface, lower[segment_index], upper[segment_index], upper[next_index])
			_add_triangle(surface, lower[segment_index], upper[next_index], lower[next_index])

func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.set_color(_rock_vertex_color(a))
	surface.add_vertex(a)
	surface.set_color(_rock_vertex_color(b))
	surface.add_vertex(b)
	surface.set_color(_rock_vertex_color(c))
	surface.add_vertex(c)

func _rock_vertex_color(vertex: Vector3) -> Color:
	var variation := _noise.get_noise_3d(vertex.x * 0.31, vertex.y * 0.23, vertex.z * 0.31) * 0.12
	var stone_color := Color(0.92 + variation * 0.3, 0.94 + variation * 0.3, 0.96 + variation * 0.3)
	var algae_factor := clampf(1.0 - absf(vertex.y + 0.25) / 2.0, 0.0, 1.0) * 0.7
	var algae_color := Color(0.72 + variation * 0.3, 0.82 + variation * 0.3, 0.66 + variation * 0.3)
	return stone_color.lerp(algae_color, algae_factor)

func _create_lighthouse() -> void:
	_lighthouse_collision_body = StaticBody3D.new()
	_lighthouse_collision_body.name = "LighthouseCollision"
	_lighthouse_collision_body.collision_layer = TERRAIN_COLLISION_LAYER
	_lighthouse_collision_body.collision_mask = 0
	add_child(_lighthouse_collision_body)

	var tower_material := _make_stone_material(
		3601,
		Color(0.13, 0.12, 0.105),
		Color(0.48, 0.43, 0.36)
	)
	tower_material.roughness = 0.78
	tower_material.vertex_color_use_as_albedo = false

	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.9, 0.92, 0.9)
	trim_material.albedo_texture = _make_noise_texture(
		3611,
		0.13,
		false,
		Color(0.15, 0.17, 0.17),
		Color(0.42, 0.45, 0.44)
	)
	trim_material.uv1_triplanar = true
	trim_material.uv1_scale = Vector3(0.18, 0.18, 0.18)
	trim_material.metallic = 0.04
	trim_material.roughness = 0.74
	trim_material.roughness_texture = _make_noise_texture(3610, 0.16, false)
	trim_material.disable_fog = true

	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.13, 0.18, 0.2)
	glass_material.metallic = 0.18
	glass_material.roughness = 0.22
	glass_material.emission_enabled = true
	glass_material.emission = Color(0.3, 0.12, 0.04)
	glass_material.emission_energy_multiplier = 0.3

	var faded_band_material := _make_stone_material(
		3602,
		Color(0.12, 0.055, 0.045),
		Color(0.39, 0.20, 0.15)
	)
	faded_band_material.vertex_color_use_as_albedo = false
	for section_index in range(4):
		var section_bottom := float(section_index) * 3.5
		var section_top := section_bottom + 3.5
		var tower_section := CylinderMesh.new()
		tower_section.bottom_radius = lerpf(1.65, 1.0, section_bottom / 14.0)
		tower_section.top_radius = lerpf(1.65, 1.0, section_top / 14.0)
		tower_section.height = 3.52
		tower_section.radial_segments = 8
		var section_material := tower_material if section_index % 2 == 0 else faded_band_material
		_add_lighthouse_mesh(
			"TowerSection%d" % section_index,
			tower_section,
			Vector3(0.0, section_bottom + 1.75, 0.0),
			section_material
		)

	var balcony := CylinderMesh.new()
	balcony.top_radius = 2.05
	balcony.bottom_radius = 2.05
	balcony.height = 0.3
	balcony.radial_segments = 12
	_add_lighthouse_mesh("Balcony", balcony, Vector3(0.0, 14.15, 0.0), trim_material)

	var railing := TorusMesh.new()
	railing.inner_radius = 1.9
	railing.outer_radius = 2.0
	railing.rings = 6
	railing.ring_segments = 12
	_add_lighthouse_mesh("BalconyRailing", railing, Vector3(0.0, 14.75, 0.0), trim_material)

	var lantern_room := CylinderMesh.new()
	lantern_room.top_radius = 1.35
	lantern_room.bottom_radius = 1.5
	lantern_room.height = 2.2
	lantern_room.radial_segments = 8
	_add_lighthouse_mesh("LanternRoom", lantern_room, Vector3(0.0, 16.0, 0.0), trim_material)

	var roof := CylinderMesh.new()
	roof.top_radius = 0.35
	roof.bottom_radius = 1.65
	roof.height = 0.65
	roof.radial_segments = 8
	_add_lighthouse_mesh("LanternRoomRoof", roof, Vector3(0.0, 17.4, 0.0), tower_material)

	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3(0.58, 0.9, 0.07)
	for window_index in range(4):
		var angle := TAU * float(window_index) / 4.0
		var outward := Vector3(sin(angle), 0.0, cos(angle))
		var window := MeshInstance3D.new()
		window.name = "LanternWindow%d" % window_index
		window.mesh = window_mesh
		_assign_surface_material(window, glass_material)
		window.position = _lighthouse_world_position(Vector3(0.0, 16.0, 0.0) + outward * 1.48)
		window.rotation.y = angle
		window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(window)

	var lens_material := StandardMaterial3D.new()
	lens_material.albedo_color = Color(0.42, 0.2, 0.07)
	lens_material.emission_enabled = true
	lens_material.emission = Color(0.65, 0.27, 0.075)
	lens_material.emission_energy_multiplier = 0.55
	var lens := SphereMesh.new()
	lens.radius = 0.24
	lens.height = 0.48
	lens.radial_segments = 8
	lens.rings = 4
	_add_lighthouse_mesh("DimBeaconLens", lens, Vector3(0.0, 16.0, 1.55), lens_material)

	_beacon = SpotLight3D.new()
	_beacon.name = "RotatingBeacon"
	_beacon.position = _lighthouse_world_position(Vector3(0.0, 16.0, 0.0))
	_beacon.rotation.y = PI
	_beacon.light_color = Color(1.0, 0.62, 0.31)
	_beacon.light_energy = 0.2
	_beacon.spot_range = 72.0
	_beacon.spot_angle = 24.0
	_beacon.shadow_enabled = false
	_beacon.light_volumetric_fog_energy = 0.0
	add_child(_beacon)

	_lantern_glow = OmniLight3D.new()
	_lantern_glow.name = "BeaconGlow"
	_lantern_glow.position = _lighthouse_world_position(Vector3(0.0, 16.0, 0.0))
	_lantern_glow.light_color = Color(1.0, 0.5, 0.2)
	_lantern_glow.light_energy = 0.13
	_lantern_glow.omni_range = 18.0
	_lantern_glow.shadow_enabled = false
	_lantern_glow.light_volumetric_fog_energy = 0.0
	add_child(_lantern_glow)

func get_abyss_site() -> Vector3:
	return ABYSS_SITE

func _add_lighthouse_mesh(
	mesh_name: String,
	mesh_resource: Mesh,
	local_position: Vector3,
	material: Material
) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = mesh_name
	mesh_instance.mesh = mesh_resource
	_assign_surface_material(mesh_instance, material)
	mesh_instance.position = _lighthouse_world_position(local_position)
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	collision.name = "%sCollision" % mesh_name
	collision.shape = mesh_resource.create_convex_shape()
	if collision.shape == null:
		push_error("Failed to create lighthouse collision shape: %s" % mesh_name)
		mesh_instance.queue_free()
		return
	collision.transform = mesh_instance.transform
	_lighthouse_collision_body.add_child(collision)

func _lighthouse_world_position(local_position: Vector3) -> Vector3:
	return LIGHTHOUSE_SITE + Vector3.UP * LIGHTHOUSE_BASE_HEIGHT + local_position
