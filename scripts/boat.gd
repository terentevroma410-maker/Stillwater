extends CharacterBody3D

@export var pitch_amplitude: float = 0.035
@export var roll_amplitude: float = 0.055
@export var bob_amplitude: float = 0.04
@export var wave_speed: float = 0.65
@export var sail_speed: float = 5.0
@export var turn_speed: float = 0.7
@export var sail_acceleration: float = 5.0

@onready var lantern: OmniLight3D = $LanternLight
@onready var boat_head: Node3D = $Head

var _base_position: Vector3
var _base_rotation: Vector3
var _time: float = 0.0
var _bite_reaction: float = 0.0
var _horror_intensity: float = 0.0
var _target_horror_intensity: float = 0.0
var _reeling_stress: float = 0.0
var _impact_timer: float = 0.0
var _lantern_off_timer: float = 0.0
var _finale_lantern_off := false
var _finale_reeling := false
var _docked := false

func _ready() -> void:
	_base_position = position
	_base_rotation = rotation

func trigger_bite_reaction() -> void:
	_bite_reaction = 0.32

func set_horror_intensity(value: float) -> void:
	_target_horror_intensity = clampf(value, 0.0, 1.0)

func set_reeling_stress(value: float) -> void:
	_reeling_stress = clampf(value, 0.0, 1.0)

func set_finale_reeling(active: bool) -> void:
	_finale_reeling = active

func extinguish_lantern() -> void:
	_finale_lantern_off = true
	lantern.light_energy = 0.0

func trigger_horror_impact() -> void:
	_impact_timer = 1.6
	_lantern_off_timer = 2.0
	_bite_reaction = 0.8

func set_docked(docked: bool) -> void:
	_docked = docked
	if docked:
		velocity = Vector3.ZERO

func _process(delta: float) -> void:
	_time += delta * wave_speed
	_impact_timer = maxf(_impact_timer - delta, 0.0)
	_lantern_off_timer = maxf(_lantern_off_timer - delta, 0.0)
	_horror_intensity = move_toward(_horror_intensity, _target_horror_intensity, delta * 0.35)
	var impact_strength := clampf(_impact_timer / 0.6, 0.0, 1.0)
	var reeling_motion_scale := 4.0 if _finale_reeling else 1.0
	var stress_pitch := sin(_time * 31.0) * _reeling_stress * 0.014 * reeling_motion_scale
	var stress_roll := cos(_time * 37.0) * _reeling_stress * 0.018 * reeling_motion_scale
	var impact_pitch := sin(_time * 29.0) * impact_strength * 0.16
	var impact_roll := sin(_time * 22.0) * impact_strength * 0.64
	position.y = _base_position.y + sin(_time * 1.1) * bob_amplitude + sin(_time * 28.0) * _reeling_stress * 0.018 * reeling_motion_scale + sin(_time * 23.0) * impact_strength * 0.11
	rotation.x = _base_rotation.x + sin(_time * 0.8) * pitch_amplitude + stress_pitch + impact_pitch + sin(_bite_reaction * 95.0) * _bite_reaction * 0.08
	rotation.z = _base_rotation.z + sin(_time) * roll_amplitude + stress_roll + impact_roll + cos(_bite_reaction * 80.0) * _bite_reaction * 0.09
	_bite_reaction = move_toward(_bite_reaction, 0.0, delta * 1.8)
	if _finale_lantern_off or _lantern_off_timer > 0.0:
		lantern.light_energy = 0.0
	else:
		var flicker_strength := 0.055 + _horror_intensity * 0.34
		var base_energy := 0.82 * (1.0 - _horror_intensity * 0.52)
		lantern.light_energy = maxf(base_energy + sin(_time * 13.0) * flicker_strength + sin(_time * 21.7) * flicker_strength * 0.58, 0.04)

func _physics_process(delta: float) -> void:
	_update_sailing(delta)

func _update_sailing(delta: float) -> void:
	var basket_panel := get_node_or_null("../FishingUI/Root/BasketPanel") as Control
	if get_tree().paused or _docked or (basket_panel != null and basket_panel.visible):
		velocity.x = move_toward(velocity.x, 0.0, sail_acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, sail_acceleration * delta)
		move_and_slide()
		return
	var turn_input := 0.0
	if Input.is_action_pressed("move_right"):
		turn_input += 1.0
	if Input.is_action_pressed("move_left"):
		turn_input -= 1.0
	rotate_y(-turn_input * turn_speed * delta)

	var throttle := 0.0
	if Input.is_action_pressed("move_forward"):
		throttle += 1.0
	if Input.is_action_pressed("move_backward"):
		throttle -= 1.0
	var forward := -global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var target_velocity := forward * throttle * sail_speed
	var acceleration := sail_acceleration if absf(throttle) > 0.0 else sail_acceleration * 0.7
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	move_and_slide()
	if is_on_wall():
		var collision := get_last_slide_collision()
		if collision != null:
			velocity = velocity.slide(collision.get_normal()) * 0.45
