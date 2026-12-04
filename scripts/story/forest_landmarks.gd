extends Node2D

## Story set dressing along the Forest trail: Village remnants at the west
## entrance, the collapsed outpost, and a surface under each reward.

const ROUTE := preload("res://scripts/story/forest_route.gd")
const PIECES := "res://assets/environment/village/pieces/"
const PROPS := "res://assets/environment/village/props/"
const FOOTING := preload(PIECES + "Stone-Footing.png")
const RUBBLE := preload(PIECES + "Planks-And-Rubble.png")
const WALL := preload(PIECES + "Wall-Panel.png")
const ROOF := preload(PIECES + "Shingle-Roof.png")
const BRACKET := preload(PIECES + "Timber-Bracket.png")
const SHADOW := preload(PIECES + "Footprint-Shadow.png")
const FENCE := preload(PROPS + "Fence.png")
const FENCE_END := preload(PROPS + "Broken-Fence-End.png")
const CRATE := preload(PROPS + "Crate.png")
const BARREL := preload(PROPS + "Barrel.png")
const ROCKS := preload(PROPS + "Rocks.png")
const POST := preload(PROPS + "Lantern-Post.png")
const SLAB := preload("res://assets/environment/village/terrain/Limestone-Threshold.png")
const MOSSY_ROCKS := preload("res://assets/environment/forest/undergrowth/Mossy-Rocks.png")
const LOG := preload("res://assets/environment/forest/undergrowth/Fallen-Log.png")

const WEATHERED := Color(0.78, 0.76, 0.7)


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_village_remnants()
	_collapsed_outpost()
	_reward_surfaces()


func _village_remnants() -> void:
	# Weathered fence line north of the entry trail, ending in a broken post.
	for x in [-590.0, -466.0]:
		_prop(FENCE, Vector2(x, -10.0), 2.0, false, 0.0, Vector2(110, 18), WEATHERED)
	_prop(FENCE_END, Vector2(-362.0, -14.0), 2.0, false, 0.06, Vector2(70, 16), WEATHERED)
	_prop(FENCE_END, Vector2(-250.0, 236.0), 2.0, true, -0.08, Vector2(70, 16), WEATHERED)

	# Two old house foundations: footing outlines with timber and masonry inside.
	_foundation(Rect2(-600, 262, 272, 96))
	_foundation(Rect2(-150, -214, 204, 80))
	_prop(RUBBLE, Vector2(-470, 318), 2.2, false)
	_prop(RUBBLE, Vector2(-370, 300), 1.8, true)
	_prop(BRACKET, Vector2(-80, -150), 2.0, false, 1.35)

	# Scattered debris between the trail edges and the treeline.
	_prop(RUBBLE, Vector2(-300, 0), 1.8, true)
	_prop(ROCKS, Vector2(-40, 168), 1.6, false)
	_prop(RUBBLE, Vector2(70, 150), 1.6, false)

	# Broken route marker leaning at the trail's edge, its lantern long dark.
	var marker := _prop(POST, Vector2(-540, 34), 2.2, false, -0.16, Vector2(18, 12), Color(0.6, 0.6, 0.62))
	marker.set_meta("route_marker", true)


func _foundation(area: Rect2) -> void:
	var step := FOOTING.get_width() * 2.0
	var count := int(area.size.x / step) + 1
	for i in count:
		var x := area.position.x + float(i) * step
		_prop(FOOTING, Vector2(x, area.position.y), 2.0, false, 0.0, Vector2.ZERO, WEATHERED)
		# Leave a doorway gap in the front wall.
		if i != count / 2:
			_prop(FOOTING, Vector2(x, area.end.y), 2.0, false, 0.0, Vector2.ZERO, WEATHERED)
	for y in [area.position.y + 32.0, area.end.y - 28.0]:
		_prop(FOOTING, Vector2(area.position.x - 8.0, y), 2.0, false, PI / 2.0, Vector2.ZERO, WEATHERED)


func _collapsed_outpost() -> void:
	var record: Vector2 = ROUTE.REWARD_SPOTS[0]
	var back := record.y - 112.0
	_prop(SHADOW, Vector2(record.x, back + 6.0), 3.4, false, 0.0, Vector2.ZERO, Color(1, 1, 1, 0.7))
	# Back wall: two standing panels and a gap where the third fell.
	for i in 2:
		var panel_x := record.x - 96.0 + float(i) * 82.0
		_prop(FOOTING, Vector2(panel_x, back + 4.0), 2.4, false, 0.0, Vector2.ZERO, WEATHERED)
		_prop(WALL, Vector2(panel_x, back), 2.2, i == 1, 0.0, Vector2(80, 24), WEATHERED)
	_prop(WALL, Vector2(record.x + 70.0, back - 8.0), 2.2, false, 1.45, Vector2.ZERO, WEATHERED)
	_prop(ROOF, Vector2(record.x - 160.0, back + 34.0), 2.0, false, -0.32, Vector2(70, 20), WEATHERED)
	_prop(LOG, _off_trail(record.x + 175.0, -100.0), 1.3, true, 0.18, Vector2(96, 18), Color(0.82, 0.74, 0.62))
	_prop(BRACKET, Vector2(record.x + 40.0, back + 40.0), 2.0, true, -1.2)
	_prop(RUBBLE, Vector2(record.x - 40.0, back + 44.0), 2.2, false)
	_prop(RUBBLE, Vector2(record.x + 120.0, back + 92.0), 1.8, true)
	_prop(ROCKS, Vector2(record.x - 150.0, back + 96.0), 1.5, true)
	# A low stone ledge holds the record, lit by the outpost's last lantern.
	_surface(SLAB, record, 2.2)
	_prop(POST, _off_trail(record.x - 70.0, -58.0), 2.2, false, 0.0, Vector2(18, 12))


func _reward_surfaces() -> void:
	var spots: Array[Vector2] = ROUTE.REWARD_SPOTS
	_surface(CRATE, spots[1], 2.4)
	_prop(BARREL, spots[1] + Vector2(44, 6), 2.2, false)
	_surface(MOSSY_ROCKS, spots[2], 1.8)
	_surface(CRATE, spots[3], 2.4)
	_prop(CRATE, spots[3] + Vector2(-48, 10), 2.0, true, 0.0, Vector2.ZERO, WEATHERED)
	_surface(SLAB, spots[4], 2.2)
	_prop(ROCKS, spots[4] + Vector2(70, 12), 1.4, true)
	_surface(CRATE, spots[5], 2.4)
	_prop(CRATE, spots[5] + Vector2(0, -28), 2.0, false, 0.0, Vector2.ZERO, WEATHERED)
	_prop(BARREL, spots[5] + Vector2(-44, 4), 2.2, true)


## A surface sorted just behind the reward that rests on it.
func _surface(texture: Texture2D, at: Vector2, size: float) -> Sprite2D:
	var sprite := _prop(texture, at - Vector2(0, 1), size, false)
	sprite.offset.y = -texture.get_height() * 0.5 + 8.0 / size
	return sprite


func _prop(texture: Texture2D, base: Vector2, size: float, mirrored := false, angle := 0.0,
		footprint := Vector2.ZERO, tint := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.offset.y = -texture.get_height() * 0.5
	sprite.scale = Vector2.ONE * size
	sprite.flip_h = mirrored
	sprite.rotation = angle
	var depth := smoothstep(ROUTE.BOUNDS.position.x, ROUTE.BOUNDS.end.x, base.x)
	sprite.modulate = tint * Color(1.05, 1.02, 0.91).lerp(Color(0.53, 0.67, 0.75), depth)
	if footprint == Vector2.ZERO:
		sprite.position = base
		add_child(sprite)
		return sprite
	var body := StaticBody2D.new()
	body.position = base
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = footprint
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.rotation = angle
	body.add_child(collider)
	body.add_child(sprite)
	add_child(body)
	return sprite


## A point `distance` px below (positive) or above (negative) the trail centre.
func _off_trail(x: float, distance: float) -> Vector2:
	return Vector2(x, ROUTE.trail_y(x) + distance)
