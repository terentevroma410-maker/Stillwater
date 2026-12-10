extends CharacterBody3D

const WALK_SPEED := 3.2
const WALK_ACCELERATION := 18.0
const GRAVITY := 22.0
const RESPAWN_HEIGHT := -4.0

var _head: Node3D
var _camera: Camera3D
var _basket_panel: Control
var _spawn_position := Vector3.ZERO

func configure(spawn_position: Vector3, basket_panel: Control) -> void:
	_spawn_position = spawn_position
	_basket_panel = basket_panel
	global_position = spawn_position

	_head = Node3D.new()
	_head.name = "Head"
	_head.position.y = 1.55

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = 76.0
	_head.add_child(_camera)

	var inspect_ray := RayCast3D.new()
	inspect_ray.name = "CatchInspectRay"
	inspect_ray.target_position = Vector3(0.0, 0.0, -4.0)
	inspect_ray.collision_mask = 2
	inspect_ray.collide_with_areas = true
	inspect_ray.collide_with_bodies = false
	_head.add_child(inspect_ray)
	_head.set_script(load("res://scripts/player_look.gd"))
	add_child(_head)

	var collision := CollisionShape3D.new()
	collision.name = "PlayerCollision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = capsule.height * 0.5
	add_child(collision)

func activate() -> Camera3D:
	if not is_instance_valid(_camera) or not is_instance_valid(_head):
		push_error("Shore player has not been configured")
		return null
	_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return _camera

func set_facing(direction: Vector3) -> void:
	if direction.length_squared() <= 0.001:
		return
	_head.look_at(_head.global_position + direction.normalized(), Vector3.UP)

func get_camera() -> Camera3D:
	return _camera

func _physics_process(delta: float) -> void:
	if get_tree().paused or (_basket_panel != null and _basket_panel.visible):
		velocity.x = move_toward(velocity.x, 0.0, WALK_ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, WALK_ACCELERATION * delta)
	else:
		var input_direction := Vector2.ZERO
		if Input.is_action_pressed("move_right"):
			input_direction.x += 1.0
		if Input.is_action_pressed("move_left"):
			input_direction.x -= 1.0
		if Input.is_action_pressed("move_forward"):
			input_direction.y += 1.0
		if Input.is_action_pressed("move_backward"):
			input_direction.y -= 1.0
		input_direction = input_direction.normalized()
		var forward := -_head.global_basis.z
		var right := _head.global_basis.x
		var move_direction := (right * input_direction.x + forward * input_direction.y).normalized()
		var target_velocity := move_direction * WALK_SPEED
		velocity.x = move_toward(velocity.x, target_velocity.x, WALK_ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, WALK_ACCELERATION * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(velocity.y, 0.0)
	move_and_slide()
	if global_position.y < RESPAWN_HEIGHT:
		global_position = _spawn_position
		velocity = Vector3.ZERO
