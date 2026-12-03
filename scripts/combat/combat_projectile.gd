extends Node2D

const WORLD_MASK := 1
const BEACON_HIT_RADIUS := 24.0
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const IMPACT := preload("res://assets/effects/FX-Projectile-Impact.png")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const IMPACT_SOUND := preload("res://assets/audio/Combat-Impact.wav")

@export var speed: float = 560.0
@export var lifetime: float = 1.5
@export var damage: int = 12
@export_flags_2d_physics var target_mask: int = 1 << 2
@export var lantern_trail := false

var _direction: Vector2
var _source: RID
var _beacon_target: Node2D
var _time_left: float
var _launch_offset := Vector2.ZERO
var _flight_offset := Vector2.ZERO
@onready var _visual: Sprite2D = $Visual


func launch(origin: Vector2, direction: Vector2, source: RID, beacon_target: Node2D = null,
		visual_offset := Vector2.ZERO) -> void:
	global_position = origin
	_direction = direction
	_source = source
	_beacon_target = beacon_target
	_time_left = lifetime
	global_rotation = direction.angle()
	_launch_offset = visual_offset
	_flight_offset = Vector2(0.0, -20.0) if not lantern_trail and not visual_offset.is_zero_approx() else Vector2.ZERO
	_visual.position = visual_offset.rotated(-global_rotation)
	if lantern_trail:
		STRIP_EFFECT.spawn(get_parent(), IMPACT, 5, Vector2(72, 72),
			origin + visual_offset, 32.0, 0.0, 2, 2.0)


func _physics_process(delta: float) -> void:
	var end := global_position + _direction * speed * minf(delta, _time_left)
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WORLD_MASK | target_mask, [_source])
	query.collide_with_areas = true
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var unobstructed_end: Vector2 = end if hit.is_empty() else hit.position
	var elapsed := lifetime - _time_left
	if _hits_beacon(unobstructed_end, hit.get("collider")):
		var contact := Geometry2D.get_closest_point_to_segment(_beacon_target.global_position,
			global_position, unobstructed_end)
		_play_impact(contact + _visual_offset_at(elapsed + global_position.distance_to(contact) / speed))
		_beacon_target.take_damage(damage)
		queue_free()
		return
	if not hit.is_empty():
		_play_impact(hit.position + _visual_offset_at(
			elapsed + global_position.distance_to(hit.position) / speed))
		if hit.collider.collision_layer & target_mask:
			var target: Node = hit.collider
			if target.is_in_group("enemy_hurtbox"):
				target = target.get_parent()
			if target.has_method("take_practice_hit"):
				target.take_practice_hit(true)
			elif target.has_method("take_damage"):
				target.take_damage(damage)
		queue_free()
		return
	global_position = end
	_time_left -= delta
	if lantern_trail:
		queue_redraw()
	_visual.position = _visual_offset_at(elapsed + delta).rotated(-global_rotation)
	if _time_left <= 0.0:
		queue_free()


func _draw() -> void:
	if not lantern_trail or _visual == null:
		return
	var length := minf(66.0, (lifetime - _time_left) * speed)
	for segment in range(6):
		var portion := float(segment) / 6.0
		var start := _visual.position + Vector2.LEFT * length * portion
		var end := _visual.position + Vector2.LEFT * length * (float(segment + 1) / 6.0)
		draw_line(start, end, Color(0.28, 0.82, 1.0, 0.65 * (1.0 - portion)),
			lerpf(8.0, 1.0, portion), true)
		draw_line(start, end, Color(0.87, 0.98, 1.0, 0.8 * (1.0 - portion)), 2.0, true)


func _visual_offset_at(seconds: float) -> Vector2:
	return _launch_offset.lerp(_flight_offset, minf(seconds / 0.10, 1.0))


func _play_impact(contact: Vector2) -> void:
	SOUND_EFFECT.play(self, IMPACT_SOUND, contact)
	var container := get_parent() as Node2D
	if top_level and container is CharacterBody2D:
		container = container.get_parent() as Node2D
	STRIP_EFFECT.spawn(container, IMPACT, 5, Vector2(72, 72), contact,
		20.0, 0.0, 1, _visual.scale.x * 3.0)


func _hits_beacon(end: Vector2, collider: Node) -> bool:
	if not is_instance_valid(_beacon_target) or _beacon_target.is_queued_for_deletion():
		return false
	if collider != null and (collider == _beacon_target or _beacon_target.is_ancestor_of(collider)):
		return true
	# The beacon API also supports a plain Node2D without a physics shape.
	var closest := Geometry2D.get_closest_point_to_segment(_beacon_target.global_position, global_position, end)
	return closest.distance_squared_to(_beacon_target.global_position) <= BEACON_HIT_RADIUS ** 2
