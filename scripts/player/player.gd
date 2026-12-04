extends CharacterBody2D

signal ability_used(ability: Ability)

enum Ability { NONE, SWORD, LIGHT_SHOT, PULSE, ALL }

signal health_changed(current: int, maximum: int)
signal died
signal shards_changed(count: int)
signal pulse_cooldown_changed(remaining: float, total: float)
signal lantern_pulsed(origin: Vector2, radius: float, duration: float)
signal light_shot_launched(projectile: Node2D)
signal shot_cooldown_changed(remaining: float, total: float)

const LIGHT_PROJECTILE := preload("res://scenes/projectiles/light_projectile.tscn")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const CHARACTER_ART := preload("res://scripts/visuals/character_art.gd")
const POTION_RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
## The slash recordings are quiet, so they play louder than other effects.
const SLASH_VOLUME_DB := 10.0
const SLASH_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/Aren-Slash-1.wav"),
	preload("res://assets/audio/Aren-Slash-2.wav"),
	preload("res://assets/audio/Aren-Slash-3.wav"),
]
const LIGHT_SHOT_SOUND := preload("res://assets/audio/Aren-Light-Shot.wav")
const PULSE_SOUND := preload("res://assets/audio/Aren-Lantern-Pulse.wav")
const HURT_SOUND := preload("res://assets/audio/Aren-Hurt.wav")
const IMPACT_SOUND := preload("res://assets/audio/Combat-Impact.wav")
## Quiets Aren's own grunt so the attacker's hit sound leads.
const HURT_UNDER_HIT_DB := -6.0
const FOOTSTEPS := preload("res://scripts/combat/footsteps.gd")
## Steps land on the run cycle's two foot-down frames.
const STEP_FRAMES := [0, 2]
const STEP_DB := -32.0
const HIT_FLASH := preload("res://assets/effects/FX-Hit.png")
const PULSE_TEXTURE := preload("res://assets/effects/FX-Lantern-Pulse.png")
const SWORD_ARC := preload("res://assets/effects/FX-Sword-Arc.png")
const LANTERN_ANCHORS := {
	"Down": Vector2(23, 41), "Left": Vector2(20, 40),
	"Right": Vector2(42, 40), "Up": Vector2(40, 39),
}
const POTION_HAND := {
	"Down": [Vector2(-7, -35), Vector2(-25, -52), Vector2(0, -51)],
	"Left": [Vector2(-11, -37), Vector2(23, -54), Vector2(-23, -50)],
	"Right": [Vector2(11, -37), Vector2(-23, -54), Vector2(23, -50)],
	"Up": [Vector2(22, -42), Vector2(26, -53), Vector2(23, -55)],
}
const ATTACK_MASK := (1 << 0) | (1 << 2) | (1 << 5)
const MELEE_REACH := 105.0
const SWING_HALF_ANGLE := PI * 0.15
const SWING_STEPS := 12
const MELEE_COOLDOWN := 0.35
const SHOT_COOLDOWN := 1.0
const PULSE_RADIUS := 220.0
const PULSE_COOLDOWN := 6.0
const PULSE_STUN_SECONDS := 0.65
const PULSE_KNOCKBACK_SPEED := 240.0
const PULSE_FLASH_SECONDS := 0.35
const ENEMY_MASK := 1 << 2

@export var move_speed: float = 230.0
@export_range(1, 1000) var max_health: int = 100

@onready var current_health: int = max_health

var shards: int = 0
var allowed_ability := Ability.ALL
var pulse_cooldown_remaining: float = 0.0
var _hit_sound: AudioStream
var _step_frame := -1
var _footsteps := FOOTSTEPS.new()
var pulse_cooldown_total: float = PULSE_COOLDOWN
var _controls_enabled: bool = true
var _melee_remaining: float = 0.0
var _pulse_fade: Tween
var shot_cooldown_remaining: float = 0.0
@onready var _art: CHARACTER_ART = $Visual
var _last_slash := -1
@onready var _pulse_ring: Sprite2D = $PulseRing
@onready var alchemy = $Alchemy
@onready var _held_potion: Sprite2D = $HeldPotion


func _ready() -> void:
	_pulse_ring.texture = PULSE_TEXTURE


func _physics_process(delta: float) -> void:
	_melee_remaining = maxf(0.0, _melee_remaining - delta)
	if shot_cooldown_remaining > 0.0:
		shot_cooldown_remaining = maxf(0.0, shot_cooldown_remaining - delta)
		shot_cooldown_changed.emit(shot_cooldown_remaining, SHOT_COOLDOWN)
	if pulse_cooldown_remaining > 0.0:
		pulse_cooldown_remaining = maxf(0.0, pulse_cooldown_remaining - delta)
		pulse_cooldown_changed.emit(pulse_cooldown_remaining, pulse_cooldown_total)
	if not _controls_enabled or current_health <= 0:
		return
	alchemy.tick(delta)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed * alchemy.speed_multiplier()
	move_and_slide()
	var cursor := get_global_mouse_position()
	var aim := global_position.direction_to(cursor)
	_art.locomote(velocity, direction)
	if alchemy.handle_controls(cursor):
		return
	if _ability_available(Ability.PULSE) and Input.is_action_just_pressed("lantern_pulse") and pulse_cooldown_remaining <= 0.0:
		_cast_pulse(aim)
		ability_used.emit(Ability.PULSE)
	_try_attacks(aim, Input.is_action_just_pressed("melee_attack"), Input.is_action_just_pressed("ranged_attack"), cursor)


func _ability_available(ability: Ability) -> bool:
	return allowed_ability == Ability.ALL or allowed_ability == ability


func _cast_pulse(aim := Vector2.ZERO) -> void:
	pulse_cooldown_remaining = pulse_cooldown_total
	pulse_cooldown_changed.emit(pulse_cooldown_remaining, pulse_cooldown_total)
	SOUND_EFFECT.play(self, PULSE_SOUND, global_position)

	_pulse_ring.global_position = global_position
	_pulse_ring.modulate = Color.WHITE
	var full_scale := Vector2.ONE * (2.0 * PULSE_RADIUS / PULSE_TEXTURE.get_width())
	_pulse_ring.scale = full_scale * 0.36
	_pulse_ring.show()
	lantern_pulsed.emit(global_position, PULSE_RADIUS, PULSE_FLASH_SECONDS)
	_art.play_action("Pulse", aim, 1)
	_pulse_fade = create_tween()
	_pulse_fade.tween_property(_pulse_ring, "scale", full_scale, 0.09)
	_pulse_fade.tween_interval(0.09)
	_pulse_fade.tween_property(_pulse_ring, "modulate:a", 0.0, PULSE_FLASH_SECONDS - 0.18)
	_pulse_fade.tween_callback(_pulse_ring.hide)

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


func _try_attacks(aim: Vector2, melee_pressed: bool, ranged_pressed: bool, cursor := Vector2.INF) -> void:
	if aim.is_zero_approx():
		return
	var melee_started := melee_pressed and _ability_available(Ability.SWORD) and _melee_remaining <= 0.0
	var ranged_started := ranged_pressed and _ability_available(Ability.LIGHT_SHOT) and shot_cooldown_remaining <= 0.0
	if melee_started:
		_melee_remaining = MELEE_COOLDOWN
		_melee_attack(aim)
		ability_used.emit(Ability.SWORD)
	if ranged_started:
		shot_cooldown_remaining = SHOT_COOLDOWN
		shot_cooldown_changed.emit(shot_cooldown_remaining, SHOT_COOLDOWN)
		if not melee_started:
			_art.play_action("Ranged", aim, 1)
		var anchor: Vector2 = LANTERN_ANCHORS[CHARACTER_ART.facing(aim)]
		var muzzle := _art.to_global(anchor + _art.offset)
		var wall := PhysicsRayQueryParameters2D.create(global_position, muzzle, 1)
		var obstruction := get_world_2d().direct_space_state.intersect_ray(wall)
		if not obstruction.is_empty():
			muzzle = global_position.lerp(obstruction.position, 0.98)
		var target := global_position + aim * 1050.0 if cursor == Vector2.INF else cursor
		var shot_direction := muzzle.direction_to(target)
		var projectile := LIGHT_PROJECTILE.instantiate()
		projectile.damage += alchemy.consume_light_shot_bonus()
		get_parent().add_child(projectile)
		projectile.launch(muzzle, aim if shot_direction.is_zero_approx() else shot_direction, get_rid())
		light_shot_launched.emit(projectile)
		ability_used.emit(Ability.LIGHT_SHOT)
		SOUND_EFFECT.play(self, LIGHT_SHOT_SOUND, muzzle)


func _melee_attack(aim: Vector2) -> void:
	_art.play_action("Melee", aim, 2)
	SOUND_EFFECT.play(self, _next_slash_sound(), global_position, SLASH_VOLUME_DB)
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position, ATTACK_MASK, [get_rid()])
	query.collide_with_areas = true
	query.hit_from_inside = true
	var tagged := {}
	for step in range(SWING_STEPS + 1):
		var angle := lerpf(-SWING_HALF_ANGLE, SWING_HALF_ANGLE, float(step) / SWING_STEPS)
		query.to = global_position + aim.rotated(angle) * MELEE_REACH
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var target: CollisionObject2D = hit.collider
		if target.is_in_group("enemy_hurtbox"):
			target = target.get_parent()
		if tagged.has(target):
			continue
		tagged[target] = true
		_apply_sword_hit(target, hit.position)
	_show_sword_arc(aim.angle())


func _apply_sword_hit(target: CollisionObject2D, contact: Vector2) -> void:
	if target.get_collision_layer_value(3) and target.has_method("take_damage"):
		target.take_damage(20)
	SOUND_EFFECT.play(self, IMPACT_SOUND, contact)
	var target_height := 0.0 if target.is_in_group("hovering") else 14.0
	STRIP_EFFECT.spawn(get_parent(), HIT_FLASH, 5, Vector2(60, 60),
		contact + Vector2.UP * target_height, 20.0, 0.0, 1, _art.size_multiplier)


func _show_sword_arc(angle: float) -> void:
	var arc := Sprite2D.new()
	arc.texture = SWORD_ARC
	arc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arc.scale = Vector2(2, 2)
	var center_distance := MELEE_REACH - SWORD_ARC.get_width()
	arc.position = position + Vector2.RIGHT.rotated(angle) * center_distance
	arc.rotation = angle
	arc.z_index = 1
	get_parent().add_child(arc)
	var fade := arc.create_tween()
	fade.tween_property(arc, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_QUAD)
	fade.tween_callback(arc.queue_free)


## Damage from an enemy, with the sound of that enemy's blow landing.
func take_enemy_hit(amount: int, hit_sound: AudioStream) -> void:
	_hit_sound = hit_sound
	take_damage(amount)
	_hit_sound = null


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - alchemy.reduce_damage(amount))
	if _hit_sound != null:
		SOUND_EFFECT.play(self, _hit_sound, global_position)
		SOUND_EFFECT.play(self, HURT_SOUND, global_position, HURT_UNDER_HIT_DB)
	else:
		SOUND_EFFECT.play(self, HURT_SOUND, global_position)
	var lethal := current_health == 0
	if lethal:
		set_controls_enabled(false)
		_held_potion.hide()
		# Defeat freezes the world, but Aren's final clip still needs to settle.
		_art.process_mode = Node.PROCESS_MODE_ALWAYS
		_art.play_action("Defeat", Vector2.ZERO, 0, true)
	else:
		_art.flash_damage()
		_art.play_action("Hurt")
	health_changed.emit(current_health, max_health)
	if lethal:
		died.emit()


func play_beacon_strike(at: Vector2) -> void:
	_art.play_action("Melee", global_position.direction_to(at), 0)
	SOUND_EFFECT.play(self, _next_slash_sound(), global_position, SLASH_VOLUME_DB)


func restore_at_checkpoint(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	current_health = max_health
	_melee_remaining = 0.0
	shot_cooldown_remaining = 0.0
	pulse_cooldown_remaining = 0.0
	if _pulse_fade != null:
		_pulse_fade.kill()
		_pulse_fade = null
	_pulse_ring.hide()
	_art.process_mode = Node.PROCESS_MODE_INHERIT
	_art.reset_pose()
	health_changed.emit(current_health, max_health)
	shot_cooldown_changed.emit(0.0, SHOT_COOLDOWN)
	pulse_cooldown_changed.emit(0.0, pulse_cooldown_total)


func heal(amount: int) -> bool:
	if amount <= 0 or current_health <= 0 or current_health >= max_health:
		return false
	current_health = mini(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
	return true


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	shards_changed.emit(shards)


func add_herbs(amount: int) -> void:
	alchemy.add_herbs(amount)


func show_potion_pose(clip: String, cursor: Vector2, kind: int, hold := false) -> void:
	var aim := global_position.direction_to(cursor)
	_held_potion.texture = POTION_RECIPES.RECIPES[kind].icon
	if hold:
		_art.pose_action(clip, aim, 0)
	else:
		_art.play_action(clip, aim)


func reset_potion_pose() -> void:
	_art.reset_pose()
	_held_potion.hide()


func _process(_delta: float) -> void:
	var clip := _art._clip
	var pose := _art.frame
	_update_footsteps(clip, pose)
	_held_potion.visible = (_art._action == "Throw" and pose < 2) or (_art._action == "Drink" and pose < 3)
	if not _held_potion.visible:
		return
	var anchors: Array = POTION_HAND[_art._direction]
	var anchor := 0
	if pose > 0:
		anchor = 1 if clip == "Throw" else 2
	_held_potion.position = anchors[anchor]
	_held_potion.scale = Vector2(0.72, 0.72)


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


## Where Aren's lantern is drawn right now, relative to his feet.
func lantern_point() -> Vector2:
	var anchor: Vector2 = LANTERN_ANCHORS[_art._facing]
	return (anchor + _art.offset) * _art.scale


## A random slash sound, never the same one twice in a row.
func _next_slash_sound() -> AudioStream:
	var pick := randi_range(0, SLASH_SOUNDS.size() - (1 if _last_slash < 0 else 2))
	if _last_slash >= 0 and pick >= _last_slash:
		pick += 1
	_last_slash = pick
	return SLASH_SOUNDS[pick]


func _update_footsteps(clip: String, pose: int) -> void:
	var running := clip == "Run" and _art._action.is_empty()
	if not running:
		_step_frame = -1
		return
	if pose == _step_frame:
		return
	_step_frame = pose
	if pose in STEP_FRAMES:
		_footsteps.step(self, STEP_DB)
