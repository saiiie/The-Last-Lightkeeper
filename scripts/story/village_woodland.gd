extends Node2D

const OAK := preload("res://assets/environment/vegetation/Woodland-Oak.png")
const PINE := preload("res://assets/environment/vegetation/Woodland-Pine.png")
const BROADLEAF := preload("res://assets/environment/vegetation/Woodland-Broadleaf.png")
const FIRS := preload("res://assets/environment/vegetation/Woodland-Firs.png")
const SHADE := preload("res://assets/environment/village/terrain/Woodland-Shade.png")
const TREES: Array[Texture2D] = [OAK, PINE, BROADLEAF, FIRS]
const OUTER_MARGIN := 900.0


func build(bounds: Rect2, ground: Texture2D, exit_x: float) -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_ground(bounds.grow(OUTER_MARGIN), ground)
	_add_shade(bounds)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1937
	for ring in range(5):
		var depth := float(ring) * 145.0
		var stagger := float(ring % 2) * 78.0
		var tone := 0.89 - float(ring) * 0.08

		var x := bounds.position.x - depth + stagger
		while x <= bounds.end.x + depth:
			var north_x := x + rng.randf_range(-39.0, 39.0)
			# Leave the mouth of the Forest trail visible between the first rows.
			if ring >= 2 or absf(north_x - exit_x) > 157.0:
				_add_tree(Vector2(north_x, bounds.position.y - depth - rng.randf_range(22.0, 88.0)), tone, rng)
			_add_tree(Vector2(x + rng.randf_range(-40.0, 40.0),
				bounds.end.y + depth + rng.randf_range(132.0, 207.0)), tone, rng, bounds.end.y - 66.0)
			x += rng.randf_range(125.0, 176.0)

		var y := bounds.position.y + 80.0 + stagger
		while y <= bounds.end.y + 77.0:
			_add_tree(Vector2(bounds.position.x - depth - rng.randf_range(31.0, 104.0),
				y + rng.randf_range(-37.0, 37.0)), tone, rng)
			_add_tree(Vector2(bounds.end.x + depth + rng.randf_range(31.0, 104.0),
				y + rng.randf_range(-40.0, 40.0)), tone, rng)
			y += rng.randf_range(122.0, 178.0)


func _add_ground(area: Rect2, ground: Texture2D) -> void:
	var art := Sprite2D.new()
	art.name = "WoodlandGround"
	art.texture = ground
	art.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	art.region_enabled = true
	art.region_rect = Rect2(Vector2.ZERO, area.size / 2.0)
	art.scale = Vector2(2.0, 2.0)
	art.centered = false
	art.position = area.position
	art.modulate = Color(0.63, 0.69, 0.58)
	art.z_index = -11
	add_child(art)


func _add_shade(bounds: Rect2) -> void:
	var art := Sprite2D.new()
	art.name = "CanopyShade"
	art.texture = SHADE
	art.centered = false
	art.position = bounds.position
	art.scale = bounds.size / SHADE.get_size()
	art.z_index = -7
	add_child(art)


func _add_tree(base: Vector2, tone: float, rng: RandomNumberGenerator, canopy_min_y := -INF) -> void:
	var art := Sprite2D.new()
	art.texture = TREES[rng.randi_range(0, TREES.size() - 1)]
	art.offset.y = -art.texture.get_height() * 0.5
	art.scale = Vector2.ONE * rng.randf_range(1.7, 2.65)
	art.position = Vector2(base.x, maxf(base.y, canopy_min_y + art.texture.get_height() * art.scale.y))
	art.flip_h = rng.randf() < 0.5
	art.modulate = Color(tone, tone, tone)
	add_child(art)
