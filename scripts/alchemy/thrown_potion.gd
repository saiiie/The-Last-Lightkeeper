extends Node2D

signal enemies_splashed(targets: Array[Node2D])

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const IMPACT_RADIUS := 92.0
const MIST_TIME := 4.0
const ROOT_TIME := 3.0
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
## Indexed by RECIPES.Kind: breaking glass, then a burst that matches the effect.
const SHATTER_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/alchemy/Potion-Shatter-Mend.wav"),
	preload("res://assets/audio/alchemy/Potion-Shatter-Lantern.wav"),
	preload("res://assets/audio/alchemy/Potion-Shatter-Bramble.wav"),
	preload("res://assets/audio/alchemy/Potion-Shatter-Speed.wav"),
]

var kind: int
var origin: Vector2
var landing_point: Vector2
var source: Node2D
var _duration: float
var _elapsed := 0.0
var _ground_time := 0.0
var _grounded := false
var _visual := Sprite2D.new()


func launch(potion: int, from: Vector2, destination: Vector2, thrower: Node2D) -> void:
	kind = potion
	origin = from
	landing_point = destination
	source = thrower
	global_position = from
	_duration = clampf(from.distance_to(destination) / 680.0, 0.26, 0.82)
	_visual.texture = RECIPES.RECIPES[potion].icon
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.scale = Vector2(1.25, 1.25)
	_visual.position.y = -46.0
	z_index = 3
	add_child(_visual)


func _physics_process(delta: float) -> void:
	if _grounded:
		_update_ground(delta)
		return
	_elapsed += delta
	var progress := minf(_elapsed / _duration, 1.0)
	global_position = origin.lerp(landing_point, progress)
	_visual.position.y = -lerpf(46.0, 0.0, progress) - sin(progress * PI) * 68.0
	_visual.rotation = progress * TAU * 1.5
	if progress >= 1.0:
		_land()


func _land() -> void:
	_grounded = true
	SOUND_EFFECT.play(self, SHATTER_SOUNDS[kind], global_position, -4.0)
	_visual.position = Vector2.ZERO
	_visual.rotation = 0.0
	_visual.texture = RECIPES.RECIPES[kind].effect
	_visual.scale = Vector2.ONE * (2.0 * IMPACT_RADIUS / _visual.texture.get_width())
	match kind:
		RECIPES.Kind.MEND:
			_ground_time = MIST_TIME
		RECIPES.Kind.BRAMBLE:
			_ground_time = ROOT_TIME
		_:
			_ground_time = 0.38
			enemies_splashed.emit(_affect_enemies())


func _update_ground(delta: float) -> void:
	_ground_time -= delta
	if kind == RECIPES.Kind.MEND and is_instance_valid(source):
		if source.global_position.distance_squared_to(global_position) <= IMPACT_RADIUS * IMPACT_RADIUS:
			if source.heal(30):
				queue_free()
				return
	elif kind == RECIPES.Kind.BRAMBLE:
		_affect_enemies()
	_visual.modulate.a = minf(1.0, _ground_time / 0.35)
	if _ground_time <= 0.0:
		queue_free()


func _affect_enemies() -> Array[Node2D]:
	var targets: Array[Node2D] = []
	var circle := CircleShape2D.new()
	circle.radius = IMPACT_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform.origin = global_position
	query.collision_mask = 4
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 48):
		var enemy = hit.collider
		if enemy.has_method("apply_potion_impact"):
			enemy.apply_potion_impact(kind)
			targets.append(enemy)
	return targets
