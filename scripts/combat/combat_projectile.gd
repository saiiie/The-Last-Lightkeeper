extends Node2D

const WORLD_MASK := 1
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const IMPACT := preload("res://assets/effects/FX-Projectile-Impact.png")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const IMPACT_SOUND := preload("res://assets/audio/Combat-Impact.wav")

@export var speed: float = 560.0
@export var lifetime: float = 1.5
@export var damage: int = 12
@export_flags_2d_physics var target_mask: int = 1 << 2
@export var lantern_muzzle_flash := false
@export var impact_art: Texture2D = IMPACT
@export var impact_frames := 5
@export var impact_pivot := Vector2(72, 72)
## Played instead of the generic impact when this projectile hits Aren.
@export var hit_sound: AudioStream

var _direction: Vector2
var _source: RID
var _time_left: float
@onready var _visual: Sprite2D = $Visual


func launch(origin: Vector2, direction: Vector2, source: RID) -> void:
	global_position = origin
	_direction = direction
	_source = source
	_time_left = lifetime
	global_rotation = direction.angle()
	if lantern_muzzle_flash:
		STRIP_EFFECT.spawn(get_parent(), IMPACT, 5, Vector2(72, 72),
			origin, 32.0, 0.0, 2, 2.0)


func _physics_process(delta: float) -> void:
	var end := global_position + _direction * speed * minf(delta, _time_left)
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WORLD_MASK | target_mask, [_source])
	query.collide_with_areas = true
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Node = null
		if hit.collider.collision_layer & target_mask:
			target = hit.collider
			if target.is_in_group("enemy_hurtbox"):
				target = target.get_parent()
		var hits_aren := target != null and hit_sound != null and target.has_method("take_enemy_hit")
		_play_impact(hit.position, not hits_aren)
		if hits_aren:
			target.take_enemy_hit(damage, hit_sound)
		elif target != null:
			if target.has_method("receive_light_shot") and target_mask & 4:
				target.receive_light_shot(damage)
			elif target.has_method("take_damage"):
				target.take_damage(damage)
		queue_free()
		return
	global_position = end
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()


func _play_impact(contact: Vector2, with_sound := true) -> void:
	if with_sound:
		SOUND_EFFECT.play(self, IMPACT_SOUND, contact)
	var container := get_parent() as Node2D
	if top_level and container is CharacterBody2D:
		container = container.get_parent() as Node2D
	var effect := STRIP_EFFECT.spawn(container, impact_art, impact_frames, impact_pivot, contact,
		20.0, 0.0, 1, _visual.scale.x * 3.0)
	effect.texture_filter = _visual.texture_filter
