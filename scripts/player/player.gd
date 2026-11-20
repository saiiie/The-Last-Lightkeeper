extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal shards_changed(count: int)
signal pulse_cooldown_changed(remaining: float, total: float)

const LIGHT_PROJECTILE := preload("res://scenes/projectiles/light_projectile.tscn")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const CHARACTER_ART := preload("res://scripts/visuals/character_art.gd")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const SLASH_SOUND := preload("res://assets/audio/Aren-Slash.wav")
const LIGHT_SHOT_SOUND := preload("res://assets/audio/Aren-Light-Shot.wav")
const PULSE_SOUND := preload("res://assets/audio/Aren-Lantern-Pulse.wav")
const HURT_SOUND := preload("res://assets/audio/Aren-Hurt.wav")
const IMPACT_SOUND := preload("res://assets/audio/Combat-Impact.wav")
const MELEE_SLASH := preload("res://assets/effects/FX-Melee-Slash.png")
const HIT_FLASH := preload("res://assets/effects/FX-Hit.png")
const PULSE_TEXTURE := preload("res://assets/effects/FX-Lantern-Pulse.png")
const LANTERN_ANCHORS := {
	"Down": Vector2(89, 76), "Left": Vector2(50, 68),
	"Right": Vector2(144, 70), "Up": Vector2(133, 52),
}
const ATTACK_MASK := (1 << 0) | (1 << 2)
const MELEE_REACH := 65.0
const SLASH_ART_REACH := 198.0
const MELEE_COOLDOWN := 0.35
const RANGED_COOLDOWN := 0.55
const PULSE_RADIUS := 110.0
const PULSE_ART_DIAMETER := 660.0
const PULSE_COOLDOWN := 6.0
const PULSE_STUN_SECONDS := 0.65
const PULSE_KNOCKBACK_SPEED := 240.0
const PULSE_FLASH_SECONDS := 0.3
const ENEMY_MASK := 1 << 2

@export var move_speed: float = 230.0
@export_range(1, 1000) var max_health: int = 100

@onready var current_health: int = max_health

var shards: int = 0
var pulse_cooldown_remaining: float = 0.0
var pulse_cooldown_total: float = PULSE_COOLDOWN
var _controls_enabled: bool = true
var _melee_remaining: float = 0.0
var _ranged_remaining: float = 0.0
@onready var _art: CHARACTER_ART = $Visual
@onready var _pulse_ring: Sprite2D = $PulseRing


func _ready() -> void:
	_pulse_ring.texture = PULSE_TEXTURE


func _physics_process(delta: float) -> void:
	_melee_remaining = maxf(0.0, _melee_remaining - delta)
	_ranged_remaining = maxf(0.0, _ranged_remaining - delta)
	if pulse_cooldown_remaining > 0.0:
		pulse_cooldown_remaining = maxf(0.0, pulse_cooldown_remaining - delta)
		pulse_cooldown_changed.emit(pulse_cooldown_remaining, pulse_cooldown_total)
	if not _controls_enabled or current_health <= 0:
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()
	var aim := global_position.direction_to(get_global_mouse_position())
	_art.locomote(velocity, direction)
	if Input.is_action_just_pressed("lantern_pulse") and pulse_cooldown_remaining <= 0.0:
		_cast_pulse(aim)
	_try_attacks(aim, Input.is_action_just_pressed("melee_attack"), Input.is_action_just_pressed("ranged_attack"))


func _cast_pulse(aim := Vector2.ZERO) -> void:
	pulse_cooldown_remaining = pulse_cooldown_total
	pulse_cooldown_changed.emit(pulse_cooldown_remaining, pulse_cooldown_total)
	SOUND_EFFECT.play(self, PULSE_SOUND, global_position)

	_pulse_ring.global_position = global_position
	_pulse_ring.modulate.a = 1.0
	var full_scale := Vector2.ONE * (2.0 * PULSE_RADIUS / PULSE_ART_DIAMETER)
	_pulse_ring.scale = full_scale * 0.36
	_pulse_ring.show()
	_art.play_action("Pulse", aim, 1)
	var fade := create_tween().set_parallel()
	fade.tween_property(_pulse_ring, "modulate:a", 0.0, PULSE_FLASH_SECONDS)
	fade.tween_property(_pulse_ring, "scale", full_scale, PULSE_FLASH_SECONDS * 0.7)
	fade.chain().tween_callback(_pulse_ring.hide)

	var circle := CircleShape2D.new()
	circle.radius = PULSE_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform.origin = global_position
	query.collision_mask = ENEMY_MASK
	query.collide_with_areas = true

	var affected: Dictionary = {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var enemy := hit.collider as Node2D
		if not is_instance_valid(enemy) or enemy in affected or not enemy.has_method("apply_lantern_pulse"):
			continue
		affected[enemy] = true
		var knockback := global_position.direction_to(enemy.global_position) * PULSE_KNOCKBACK_SPEED
		enemy.apply_lantern_pulse(PULSE_STUN_SECONDS, knockback)


func _try_attacks(aim: Vector2, melee_pressed: bool, ranged_pressed: bool) -> void:
	if aim.is_zero_approx():
		return
	var melee_started := melee_pressed and _melee_remaining <= 0.0
	if melee_started:
		_melee_remaining = MELEE_COOLDOWN
		_melee_attack(aim)
	if ranged_pressed and _ranged_remaining <= 0.0:
		_ranged_remaining = RANGED_COOLDOWN
		if not melee_started:
			_art.play_action("Ranged", aim, 2)
		var anchor: Vector2 = LANTERN_ANCHORS[CHARACTER_ART.facing(aim)]
		var launch_offset := _art.to_global(anchor + _art.offset) - global_position
		var projectile := LIGHT_PROJECTILE.instantiate()
		get_parent().add_child(projectile)
		projectile.launch(global_position, aim, get_rid(), null, launch_offset)
		SOUND_EFFECT.play(self, LIGHT_SHOT_SOUND, global_position + launch_offset)


func _melee_attack(aim: Vector2) -> void:
	_art.play_action("Melee", aim, 3)
	SOUND_EFFECT.play(self, SLASH_SOUND, global_position)
	var end := global_position + aim * MELEE_REACH
	var query := PhysicsRayQueryParameters2D.create(global_position, end, ATTACK_MASK, [get_rid()])
	query.collide_with_areas = true
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var reach := MELEE_REACH
	if not hit.is_empty():
		end = hit.position
		SOUND_EFFECT.play(self, IMPACT_SOUND, end)
		reach = global_position.distance_to(end)
		if hit.collider.get_collision_layer_value(3) and hit.collider.has_method("take_damage"):
			hit.collider.take_damage(20)
		var target_height := 0.0 if hit.collider.is_in_group("hovering") else 18.0
		STRIP_EFFECT.spawn(get_parent(), HIT_FLASH, 5, Vector2(60, 60),
			end + Vector2.UP * target_height, 20.0, 0.0, 1, _art.size_multiplier)
	STRIP_EFFECT.spawn(get_parent(), MELEE_SLASH, 5, Vector2(96, 120),
		global_position + Vector2.UP * 29.0, 24.0, aim.angle(), 1, 3.0 * reach / SLASH_ART_REACH)


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	SOUND_EFFECT.play(self, HURT_SOUND, global_position)
	var lethal := current_health == 0
	if lethal:
		set_controls_enabled(false)
		# Defeat freezes the world, but Aren's final clip still needs to settle.
		_art.process_mode = Node.PROCESS_MODE_ALWAYS
		_art.play_action("Defeat", Vector2.ZERO, 0, true)
	else:
		_art.flash_damage()
		_art.play_action("Hurt")
	health_changed.emit(current_health, max_health)
	if lethal:
		died.emit()


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	shards_changed.emit(shards)


func spend_shards(amount: int) -> bool:
	if amount <= 0 or amount > shards:
		return false
	shards -= amount
	shards_changed.emit(shards)
	return true


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO
