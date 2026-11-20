extends Sprite2D

var _fps: float
var _elapsed := 0.0


static func spawn(parent: Node2D, strip: Texture2D, count: int, pivot: Vector2,
		world_position: Vector2, fps: float, angle := 0.0, layer := 1,
		size_multiplier := 1.0) -> Sprite2D:
	var effect := new()
	effect.texture = strip
	effect.hframes = count
	effect.centered = false
	effect.offset = -pivot
	effect.position = parent.to_local(world_position)
	effect.scale = Vector2.ONE * size_multiplier / 3.0
	effect.rotation = angle
	effect.z_index = layer
	effect._fps = fps
	parent.add_child.call_deferred(effect)
	return effect


func _process(delta: float) -> void:
	_elapsed += delta
	var next := int(_elapsed * _fps)
	if next >= hframes:
		queue_free()
	else:
		frame = next
