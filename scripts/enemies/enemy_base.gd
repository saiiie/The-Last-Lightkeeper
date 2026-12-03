extends CharacterBody2D

signal died(world_position: Vector2)

const HEALTH_BAR := preload("res://scripts/ui/enemy_health_bar.gd")
const CHARACTER_ART := preload("res://scripts/visuals/character_art.gd")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const TARGET_RELEASE_MARGIN := 60.0

@export var health_bar_height := 125.0
@export var max_health: int = 35
@export_range(0.0, 1000.0, 1.0) var player_detection_range := 300.0

@onready var current_health: int = max_health
@onready var _art: CHARACTER_ART = $Visual

var _health_bar := HEALTH_BAR.new()
var _player: Node2D
var _beacon: Node2D
var _target: Node2D
var _stun_remaining: float = 0.0
var _knockback_velocity := Vector2.ZERO


func _ready() -> void:
	_health_bar.position.y = -health_bar_height
	_health_bar.z_index = 6
	add_child(_health_bar)
	_health_bar.set_health(current_health, max_health)


func set_targets(player: Node2D, beacon: Node2D) -> void:
	_player = player
	_beacon = beacon
	_target = null


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	_health_bar.set_health(current_health, max_health)
	if current_health == 0:
		set_physics_process(false)
		var death_position := global_position
		var strip := _art.death_strip()
		STRIP_EFFECT.spawn(get_parent(), strip,
			floori(float(strip.get_width()) / strip.get_height()),
			-_art.offset, death_position, _art.death_fps(), 0.0, 0, _art.size_multiplier)
		queue_free()
		died.emit(death_position)
	else:
		_art.flash_damage()


func apply_lantern_pulse(stun_seconds: float, knockback: Vector2) -> void:
	if current_health <= 0 or stun_seconds <= 0.0:
		return
	_stun_remaining = maxf(_stun_remaining, stun_seconds)
	_knockback_velocity = knockback


func _physics_process(delta: float) -> void:
	if _stun_remaining > 0.0:
		velocity = _knockback_velocity
		move_and_slide()
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
		_stun_remaining = maxf(0.0, _stun_remaining - delta)
		_art.set_stunned(true)
		_art.locomote(Vector2.ZERO, Vector2.ZERO)
		return
	_art.set_stunned(false)
	_target = _select_target()
	_update_behavior(delta, _target)
	var look := global_position.direction_to(_target.global_position) if is_instance_valid(_target) else velocity
	_art.locomote(velocity, look)


func _select_target() -> Node2D:
	if player_detection_range > 0.0 and _can_damage(_player) and _player.get("current_health") != 0:
		var detection_range := player_detection_range
		if _target == _player:
			detection_range += TARGET_RELEASE_MARGIN
		if global_position.distance_squared_to(_player.global_position) <= detection_range ** 2:
			return _player
	return _beacon if _can_damage(_beacon) else null


func _can_damage(target: Node2D) -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion() and target.has_method("take_damage")


func _update_behavior(_delta: float, _attack_target: Node2D) -> void:
	pass
