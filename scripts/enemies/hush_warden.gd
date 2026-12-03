extends "res://scripts/enemies/enemy_base.gd"

signal health_changed(current: int, maximum: int)

const BOLT := preload("res://scenes/projectiles/cinder_bolt.tscn")
const VOLLEY_SOUND := preload("res://assets/audio/Warden-Volley.wav")
const WARNING_SOUND := preload("res://assets/audio/Warden-Slam-Warning.wav")
const SLAM_SOUND := preload("res://assets/audio/Warden-Slam.wav")
const ATTACK_RANGE := 250.0
const SLAM_RADIUS := 90.0
const SLAM_ART_DIAMETER := 540.0
const WARNING_SECONDS := 1.0
const SLAM_DAMAGE := 18
const WARNING_RING := preload("res://assets/effects/FX-Warden-Slam-Warning.png")
const SLAM_IMPACT := preload("res://assets/effects/FX-Warden-Slam-Impact.png")

var _delay := 0.65
signal attack_started(slam: bool)

var _slam_next := false
var _slam_direction := Vector2.DOWN
@onready var _warning: Polygon2D = $SlamWarning
@onready var _fill: Polygon2D = $SlamWarning/Fill
@onready var _rim: Sprite2D = $SlamWarning/Rim


func _ready() -> void:
	super._ready()
	var circle := PackedVector2Array()
	for index in 64:
		circle.append(Vector2.from_angle(TAU * index / 64.0) * SLAM_RADIUS)
	_warning.polygon = circle
	_fill.polygon = circle
	_rim.texture = WARNING_RING
	_rim.scale = Vector2.ONE * (2.0 * SLAM_RADIUS / SLAM_ART_DIAMETER)


func take_damage(amount: int) -> void:
	var previous := current_health
	super.take_damage(amount)
	if current_health != previous:
		health_changed.emit(current_health, max_health)


func _update_behavior(delta: float, attack_target: Node2D) -> void:
	velocity = Vector2.ZERO
	if attack_target == null:
		if _warning.visible:
			_art.play_action("Slam", _slam_direction, 8)
		_warning.hide()
		return
	_delay = maxf(0.0, _delay - delta)
	if _warning.visible:
		if _delay <= 0.0:
			var center := _warning.global_position
			_warning.hide()
			_art.play_action("Slam", _slam_direction, 6)
			SOUND_EFFECT.play(self, SLAM_SOUND, center)
			STRIP_EFFECT.spawn(get_parent(), SLAM_IMPACT, 7, Vector2(288, 288), center,
				16.0, 0.0, _warning.z_index, _rim.scale.x * 3.0)
			for target in [_beacon, _player]:
				if _can_damage(target) and center.distance_to(target.global_position) <= SLAM_RADIUS:
					target.take_damage(SLAM_DAMAGE)
			_delay = 2.0
		else:
			var elapsed := WARNING_SECONDS - _delay
			var pose := 5 if elapsed >= 0.92 else mini(4, 1 + int(elapsed / 0.08))
			_art.pose_action("Slam", _slam_direction, pose)
			_fill.scale = Vector2.ONE * (elapsed / WARNING_SECONDS)
		return

	var offset := attack_target.global_position - global_position
	if offset.length() > ATTACK_RANGE + 0.01:
		velocity = offset.normalized() * minf(80.0, (offset.length() - ATTACK_RANGE) / delta)
		move_and_slide()
		return
	if _delay > 0.0:
		return
	if _slam_next:
		_slam_direction = offset.normalized()
		_warning.global_position = attack_target.global_position
		_fill.scale = Vector2.ZERO
		_warning.show()
		SOUND_EFFECT.play(self, WARNING_SOUND, _warning.global_position)
		_delay = WARNING_SECONDS
		_art.pose_action("Slam", _slam_direction, 1)
	else:
		var aim := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
		_art.play_action("Volley", aim, 4)
		var launch_offset := Vector2(aim.x * 12.0, -53.0) * _art.size_multiplier
		SOUND_EFFECT.play(self, VOLLEY_SOUND, global_position + launch_offset)
		for angle in [-15.0, 0.0, 15.0]:
			var bolt := BOLT.instantiate()
			bolt.top_level = true
			add_child(bolt)
			bolt.launch(global_position, aim.rotated(deg_to_rad(angle)), get_rid(), _beacon,
				launch_offset)
		_delay = 1.5
	attack_started.emit(_slam_next)
	_slam_next = not _slam_next
