extends "res://scripts/enemies/enemy_base.gd"

const BOLT := preload("res://scenes/projectiles/cinder_bolt.tscn")
const BOLT_SOUND := preload("res://assets/audio/Cinder-Bolt.wav")
const SLAM_SOUND := preload("res://assets/audio/Brute-Strike.wav")
const GOLEM_HIT_SOUND := preload("res://assets/audio/Golem-Hit.wav")
const ATTACK_WARNING := preload("res://scripts/visuals/attack_warning.gd")
const SLAM_RADIUS := 112.0
const MOTH_RANGE := 270.0
const GOLEM_RANGE := 88.0

@export var flying := false

var _cooldown := 0.6
var _windup := 0.0
var _aim := Vector2.RIGHT
var _impact := Vector2.ZERO


func _update_behavior(delta: float, target: Node2D) -> void:
	queue_redraw()
	velocity = Vector2.ZERO
	if _windup > 0.0:
		if flying and target == null:
			_art.reset_pose()
			_windup = 0.0
			return
		_windup -= delta
		if _windup <= 0.0:
			_release_attack()
		return
	if target == null:
		return

	_cooldown = maxf(0.0, _cooldown - delta)
	var offset := target.global_position - global_position
	var distance := offset.length()
	var attack_range := MOTH_RANGE if flying else GOLEM_RANGE
	var minimum_range := 165.0 if flying else 0.0
	var range_error := distance - clampf(distance, minimum_range, attack_range)
	if absf(range_error) > 0.01:
		var speed := (115.0 if flying else 65.0) * movement_factor()
		velocity = offset.normalized() * clampf(range_error / delta, -speed, speed)
		move_and_slide()
	elif _cooldown == 0.0:
		_aim = offset.normalized() if distance > 0.01 else Vector2.RIGHT
		_impact = global_position + _aim * GOLEM_RANGE
		_windup = 0.75 if flying else 0.95
		_art.pose_action("Fire" if flying else "Strike", _aim, 1)


func apply_lantern_pulse(stun_seconds: float, knockback: Vector2) -> void:
	super.apply_lantern_pulse(stun_seconds, knockback)
	if stun_seconds > 0.0:
		if _windup > 0.0:
			_art.reset_pose()
		_windup = 0.0
		_cooldown = 0.45
		queue_redraw()


func _has_committed_ground_attack() -> bool:
	return not flying and _windup > 0.0


func _release_attack() -> void:
	_cooldown = 1.35 if flying else 1.65
	_art.play_action("Fire" if flying else "Strike", _aim, 2)
	if flying:
		SOUND_EFFECT.play(self, BOLT_SOUND, global_position)
		var bolt := BOLT.instantiate()
		get_parent().add_child(bolt)
		bolt.launch(global_position, _aim, get_rid())
	else:
		SOUND_EFFECT.play(self, SLAM_SOUND, _impact)
		_show_ground_impact(_impact, SLAM_RADIUS)
		if _can_damage(_player) and _player.global_position.distance_squared_to(_impact) <= SLAM_RADIUS ** 2:
			_strike(_player, 20, GOLEM_HIT_SOUND)


func _draw() -> void:
	if flying or _windup <= 0.0:
		return
	var center := to_local(_impact)
	ATTACK_WARNING.arc(self, center, SLAM_RADIUS, 0.0, TAU)
