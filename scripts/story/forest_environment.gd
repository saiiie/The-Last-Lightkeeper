extends Node2D

const ROUTE := preload("res://scripts/story/forest_route.gd")
const WEST_GROUND := preload("res://assets/environment/forest/ground/Forest-Floor-West.png")
const EAST_GROUND := preload("res://assets/environment/forest/ground/Forest-Floor-East.png")
const MOSS := preload("res://assets/environment/forest/ground/Deep-Moss.png")
const GRADE := preload("res://scripts/story/forest_ground.gdshader")
const MIST := preload("res://scripts/story/forest_mist.gdshader")
const LANDMARKS := preload("res://scripts/story/forest_landmarks.gd")
const TREES: Array[Texture2D] = [
	preload("res://assets/environment/vegetation/Woodland-Oak.png"),
	preload("res://assets/environment/vegetation/Woodland-Pine.png"),
	preload("res://assets/environment/vegetation/Woodland-Broadleaf.png"),
	preload("res://assets/environment/vegetation/Woodland-Firs.png"),
]
const UNDERGROWTH: Array[Texture2D] = [
	preload("res://assets/environment/forest/undergrowth/Fern.png"),
	preload("res://assets/environment/forest/undergrowth/Bramble.png"),
	preload("res://assets/environment/forest/undergrowth/Fallen-Log.png"),
	preload("res://assets/environment/forest/undergrowth/Stump.png"),
	preload("res://assets/environment/forest/undergrowth/Exposed-Roots.png"),
	preload("res://assets/environment/forest/undergrowth/Mossy-Rocks.png"),
	preload("res://assets/environment/vegetation/Tall-Grass.png"),
]
const SOLID_UNDERGROWTH: Array[Texture2D] = [
	preload("res://assets/environment/forest/undergrowth/Bramble.png"),
	preload("res://assets/environment/forest/undergrowth/Fallen-Log.png"),
	preload("res://assets/environment/forest/undergrowth/Stump.png"),
	preload("res://assets/environment/forest/undergrowth/Mossy-Rocks.png"),
]
const WEST_FLOWERS: Array[Texture2D] = [
	preload("res://assets/environment/vegetation/Blue-Wildflowers.png"),
	preload("res://assets/environment/vegetation/Violet-Wildflowers.png"),
	preload("res://assets/environment/vegetation/Yellow-Wildflowers.png"),
]
const BOUNDS := ROUTE.BOUNDS
const TRAIL_EXTENSION := 640.0


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var surroundings := BOUNDS.grow(780.0)
	_add_ground(surroundings)
	_add_vegetation(surroundings)
	var landmarks := LANDMARKS.new()
	landmarks.name = "Landmarks"
	add_child(landmarks)
	_add_mist(surroundings)


func _add_ground(surroundings: Rect2) -> void:
	var grade := _atmosphere(GRADE)
	var outside := Sprite2D.new()
	outside.name = "WoodlandFloor"
	outside.texture = MOSS
	outside.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	outside.region_enabled = true
	outside.region_rect = Rect2(Vector2.ZERO, surroundings.size / 2.0)
	outside.centered = false
	outside.position = surroundings.position
	outside.scale = Vector2(2.0, 2.0)
	outside.modulate = Color(0.83, 0.88, 0.86)
	outside.material = grade
	outside.z_index = -11
	add_child(outside)

	var west_origin := BOUNDS.position - Vector2(TRAIL_EXTENSION * ROUTE.LENGTH_SCALE, 0.0)
	for tile: Texture2D in [WEST_GROUND, EAST_GROUND]:
		var floor_art := Sprite2D.new()
		floor_art.name = "WestTrail" if tile == WEST_GROUND else "EastTrail"
		floor_art.texture = tile
		floor_art.centered = false
		floor_art.position = west_origin
		floor_art.scale = Vector2(2.0 * ROUTE.LENGTH_SCALE, 2.0)
		floor_art.material = grade
		floor_art.z_index = -9
		add_child(floor_art)
		west_origin.x += tile.get_width() * floor_art.scale.x


func _add_vegetation(surroundings: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 63107
	var trunk_shape := CircleShape2D.new()
	trunk_shape.radius = 27.0
	for row in range(ceili((surroundings.size.y - 90.0) / 168.0)):
		var y := surroundings.position.y + 90.0 + float(row) * 168.0
		var stagger := 79.0 * float(row % 2)
		for x in range(int(surroundings.position.x) + 70, int(surroundings.end.x), 155):
			var base := Vector2(float(x) + stagger + rng.randf_range(-50.0, 50.0),
				y + rng.randf_range(-58.0, 58.0))
			var tree := _sprite(TREES[rng.randi_range(0, TREES.size() - 1)],
				base, rng.randf_range(2.7, 3.6), rng.randf() < 0.5)
			var canopy_top := tree.position.y + tree.offset.y * 2.0 * tree.scale.y
			if not _tree_has_space(base, canopy_top):
				tree.free()
				continue
			if BOUNDS.has_point(base):
				var trunk := StaticBody2D.new()
				trunk.position = base
				trunk.collision_mask = 0
				var footprint := CollisionShape2D.new()
				footprint.shape = trunk_shape
				trunk.add_child(footprint)
				tree.position = Vector2.ZERO
				trunk.add_child(tree)
				add_child(trunk)
			else:
				add_child(tree)

	for x in range(int(BOUNDS.position.x) + 58, int(BOUNDS.end.x), 67):
		for side in [-1.0, 1.0]:
			var base := Vector2(float(x) + rng.randf_range(-22.0, 22.0), 0.0)
			base.y = ROUTE.trail_y(base.x) + float(side) * rng.randf_range(112.0, 271.0)
			if not BOUNDS.has_point(base) or _in_clearing(base):
				continue
			var texture := UNDERGROWTH[rng.randi_range(0, UNDERGROWTH.size() - 1)]
			if base.x < 750.0 and rng.randf() < 0.24:
				texture = WEST_FLOWERS[rng.randi_range(0, WEST_FLOWERS.size() - 1)]
			var plant := _sprite(texture, base, rng.randf_range(1.9, 2.6), rng.randf() < 0.5)
			if not texture in SOLID_UNDERGROWTH:
				add_child(plant)
				continue
			# Logs, stumps, rocks and brambles block Aren; ferns, grass and flowers do not.
			var body := StaticBody2D.new()
			body.position = base
			body.collision_mask = 0
			var footprint := RectangleShape2D.new()
			footprint.size = Vector2(texture.get_width() * plant.scale.x * 0.75, 18.0)
			var collider := CollisionShape2D.new()
			collider.shape = footprint
			body.add_child(collider)
			plant.position = Vector2.ZERO
			body.add_child(plant)
			add_child(body)


func _sprite(texture: Texture2D, base: Vector2, size: float, mirrored: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = base
	sprite.offset.y = -texture.get_height() * 0.5
	sprite.scale = Vector2.ONE * size
	sprite.flip_h = mirrored
	var depth := smoothstep(BOUNDS.position.x, BOUNDS.end.x, base.x)
	sprite.modulate = Color(1.05, 1.02, 0.91).lerp(Color(0.53, 0.67, 0.75), depth)
	return sprite


func _tree_has_space(base: Vector2, canopy_top: float) -> bool:
	var road_y := ROUTE.trail_y(base.x)
	if base.y <= road_y:
		return base.y < road_y - 137.0 and not _in_clearing(base)
	return canopy_top > road_y + 98.0 and not _in_clearing(Vector2(base.x, canopy_top))


func _in_clearing(point: Vector2) -> bool:
	for space in ROUTE.CLEARINGS:
		if space.has_point(point):
			return true
	for space in ROUTE.LANDMARKS:
		if space.has_point(point):
			return true
	return false


func _add_mist(area: Rect2) -> void:
	var mist := ColorRect.new()
	mist.name = "LowMist"
	mist.position = area.position
	mist.size = area.size
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist.material = _atmosphere(MIST)
	mist.z_index = 2
	add_child(mist)


func _atmosphere(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("route_x", Vector2(BOUNDS.position.x, BOUNDS.end.x))
	return material
