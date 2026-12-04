extends CharacterBody2D

signal died(world_position: Vector2)

const HEALTH_BAR := preload("res://scripts/ui/enemy_health_bar.gd")
const CHARACTER_ART := preload("res://scripts/visuals/character_art.gd")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const GROUND_IMPACT := preload("res://assets/effects/Ground-Impact.png")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const TARGET_RELEASE_MARGIN := 60.0
const POTION_RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")

@export var health_bar_height := 125.0
@export var max_health: int = 35
@export_range(0.0, 1000.0, 1.0) var player_detection_range := 300.0

@onready var current_health: int = max_health
@onready var _art: CHARACTER_ART = $Visual

var _health_bar: HEALTH_BAR
var _player: Node2D
var _target: Node2D
var _stun_remaining: float = 0.0
var _knockback_velocity := Vector2.ZERO
var _encounter_bounds := Rect2()
var _spawn_position := Vector2.ZERO
var _dizzy_remaining := 0.0
var _bramble_remaining := 0.0
var _dizzy_stars := Sprite2D.new()


func _ready() -> void:
	_health_bar = HEALTH_BAR.new()
	_health_bar.position.y = -health_bar_height
	_health_bar.z_index = 6
	add_child(_health_bar)
	_health_bar.set_health(current_health, max_health)
	_dizzy_stars.texture = POTION_RECIPES.RECIPES[POTION_RECIPES.Kind.SPEED].effect
	_dizzy_stars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dizzy_stars.position = Vector2(0, -health_bar_height + 24)
	_dizzy_stars.z_index = 5
	_dizzy_stars.hide()
	add_child(_dizzy_stars)


func set_target(player: Node2D) -> void:
	_player = player
	_target = null


func stay_in_encounter(bounds: Rect2) -> void:
	_encounter_bounds = bounds
	_spawn_position = global_position


func _keep_inside_encounter() -> void:
	if _encounter_bounds.has_area():
		global_position = global_position.clamp(_encounter_bounds.position, _encounter_bounds.end)


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	_health_bar.set_health(current_health, max_health)
	if current_health == 0:
		set_physics_process(false)
		var death_position := global_position
		var strip := _art.death_strip()
		var effect := STRIP_EFFECT.spawn(get_parent(), strip,
			floori(float(strip.get_width()) / strip.get_height()),
			-_art.offset, death_position, _art.death_fps(), 0.0, 0, _art.size_multiplier)
		effect.texture_filter = _art.texture_filter
		queue_free()
		died.emit(death_position)
	else:
		_art.flash_damage()


func apply_lantern_pulse(stun_seconds: float, knockback: Vector2) -> void:
	if current_health <= 0 or stun_seconds <= 0.0:
		return
	_stun_remaining = maxf(_stun_remaining, stun_seconds)
	_knockback_velocity = knockback


func apply_potion_impact(kind: int) -> void:
	if current_health <= 0:
		return
	match kind:
		POTION_RECIPES.Kind.LANTERN:
			apply_lantern_pulse(0.42, Vector2.ZERO)
			_art.flash_damage()
		POTION_RECIPES.Kind.BRAMBLE:
			_bramble_remaining = 0.28
		POTION_RECIPES.Kind.SPEED:
			_dizzy_remaining = 1.15
			apply_lantern_pulse(_dizzy_remaining, Vector2.ZERO)
			_dizzy_stars.show()


func movement_factor() -> float:
	return 0.52 if _bramble_remaining > 0.0 else 1.0


func _physics_process(delta: float) -> void:
	_bramble_remaining = maxf(0.0, _bramble_remaining - delta)
	_dizzy_remaining = maxf(0.0, _dizzy_remaining - delta)
	_dizzy_stars.visible = _dizzy_remaining > 0.0
	if _dizzy_stars.visible:
		_dizzy_stars.position.x = sin(_dizzy_remaining * 10.0) * 11.0
		_dizzy_stars.rotation = sin(_dizzy_remaining * 8.0) * 0.14
	if _stun_remaining > 0.0:
		velocity = _knockback_velocity
		if _dizzy_remaining > 0.0:
			velocity += Vector2(sin(_dizzy_remaining * 11.0), cos(_dizzy_remaining * 8.0)) * 45.0
		move_and_slide()
		_keep_inside_encounter()
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
		_stun_remaining = maxf(0.0, _stun_remaining - delta)
		_art.set_stunned(_dizzy_remaining == 0.0)
		_art.locomote(Vector2.ZERO, Vector2.ZERO)
		return
	_art.set_stunned(false)
	_target = _select_target()
	_update_behavior(delta, _target)
	if _encounter_bounds.has_area() and _target == null and not _has_committed_ground_attack():
		var home := _spawn_position - global_position
		velocity = home.limit_length(90.0 * movement_factor() * delta) / delta
		move_and_slide()
	_keep_inside_encounter()
	var look := global_position.direction_to(_target.global_position) if is_instance_valid(_target) else velocity
	_art.locomote(velocity, look)


func _select_target() -> Node2D:
	if _encounter_bounds.has_area() and (not is_instance_valid(_player)
			or not _encounter_bounds.has_point(_player.global_position)):
		return null
	if player_detection_range > 0.0 and _can_damage(_player) and _player.get("current_health") != 0:
		var detection_range := player_detection_range
		if _target == _player:
			detection_range += TARGET_RELEASE_MARGIN
		if global_position.distance_squared_to(_player.global_position) <= detection_range ** 2:
			return _player
	return null


func _can_damage(target: Node2D) -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion() and target.has_method("take_damage")


func _update_behavior(_delta: float, _attack_target: Node2D) -> void:
	pass


func _has_committed_ground_attack() -> bool:
	return false


func _show_ground_impact(center: Vector2, radius: float) -> void:
	var mark := Sprite2D.new()
	mark.texture = GROUND_IMPACT
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.z_index = -1
	mark.scale = Vector2.ONE * (radius * 2.0 / GROUND_IMPACT.get_width())
	get_parent().add_child(mark)
	mark.global_position = center
	var fade := mark.create_tween()
	fade.tween_interval(1.55)
	fade.tween_property(mark, "modulate:a", 0.0, 0.45)
	fade.tween_callback(mark.queue_free)


## Damages target; Aren also hears this enemy's own blow land.
func _strike(target: Node, amount: int, hit_sound: AudioStream) -> void:
	if target.has_method("take_enemy_hit"):
		target.take_enemy_hit(amount, hit_sound)
	else:
		target.take_damage(amount)
