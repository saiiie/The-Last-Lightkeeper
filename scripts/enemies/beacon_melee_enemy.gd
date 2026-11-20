extends "res://scripts/enemies/enemy_base.gd"

const THORNBOUND_STRIKE := preload("res://assets/audio/Thornbound-Strike.wav")
const BRUTE_STRIKE := preload("res://assets/audio/Brute-Strike.wav")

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
		velocity = offset.normalized() * minf(move_speed, (distance - attack_range) / delta)
		move_and_slide()
	elif _attack_remaining <= 0.0:
		_attack_remaining = attack_interval
		var is_brute := _art.art == "hush-brute"
		_art.play_action("Strike", offset, 4 if is_brute else 3)
		SOUND_EFFECT.play(self, BRUTE_STRIKE if is_brute else THORNBOUND_STRIKE, global_position)
		attack_target.take_damage(attack_damage)
