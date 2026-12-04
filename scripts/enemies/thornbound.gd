extends "res://scripts/enemies/enemy_base.gd"

const THORNBOUND_STRIKE := preload("res://assets/audio/Thornbound-Strike.wav")
const HIT_SOUND := preload("res://assets/audio/Thornbound-Hit.wav")

@export var move_speed: float = 105.0
@export var attack_range: float = 46.0
@export var attack_interval: float = 1.0
@export var attack_damage: int = 8

var _attack_remaining: float = 0.0


func _update_behavior(delta: float, attack_target: Node2D) -> void:
	velocity = Vector2.ZERO
	if attack_target == null:
		return

	_attack_remaining = maxf(0.0, _attack_remaining - delta)
	var offset := attack_target.global_position - global_position
	var distance := offset.length()
	if distance > attack_range + 0.01:
		velocity = offset.normalized() * minf(move_speed * movement_factor(), (distance - attack_range) / delta)
		move_and_slide()
	elif _attack_remaining <= 0.0:
		_attack_remaining = attack_interval
		_art.play_action("Strike", offset, 2)
		SOUND_EFFECT.play(self, THORNBOUND_STRIKE, global_position)
		_strike(attack_target, attack_damage, HIT_SOUND)
