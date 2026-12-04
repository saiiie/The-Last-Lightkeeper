extends Node2D

## Story set dressing along the Forest trail: an abandoned homestead at the
## Village-side entrance, the collapsed outpost, and a surface under each reward.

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
const COTTAGE := preload("res://assets/environment/village/Damaged-Cottage.png")
const MOSSY_ROCKS := preload("res://assets/environment/forest/undergrowth/Mossy-Rocks.png")
const LOG := preload("res://assets/environment/forest/undergrowth/Fallen-Log.png")
const RUINS := "res://assets/environment/ruins/"
const PAVING_CRACKED := preload(RUINS + "Flagstones-Cracked.png")
const PAVING_BROKEN := preload(RUINS + "Flagstones-Broken.png")
const MARKER := preload(RUINS + "Stone-Marker.png")
const MARKER_BROKEN := preload(RUINS + "Stone-Marker-Broken.png")
const THRESHOLD := preload(RUINS + "Sealed-Threshold.png")
const SOCKET_GLOW := preload(RUINS + "Seal-Socket-Glow.png")
## Socket centre in Sealed-Threshold.png, relative to the image centre.
const SOCKET_OFFSET := Vector2(0, 11)

## Village props are drawn at this scale so their pixels match the trees and Aren.
const SIZE := 2.4
const WEATHERED := Color(0.74, 0.74, 0.7)
const ABANDONED := Color(0.62, 0.66, 0.62)

## How high above each reward spot its surface's top sits, by reward index.
var surface_tops := {}


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_entrance()
	_collapsed_outpost()
	_reward_surfaces()
	_ruins_approach()


func _entrance() -> void:
	# The old Village road's fence runs along the north edge of the trail and breaks off.
	var step := FENCE.get_width() * SIZE - 4.0
	var x := ROUTE.BOUNDS.position.x - 40.0
	for i in 3:
		_prop(FENCE, _off_trail(x, -118.0), SIZE, false, 0.0, Vector2(step, 16), WEATHERED)
		x += step
	_prop(FENCE_END, _off_trail(x - 20.0, -114.0), SIZE, false, 0.05, Vector2(90, 16), WEATHERED)

	# One abandoned homestead south of the trail: the stone footing still traces
	# the house, a corner of wall stands, and the roof lies where it fell.
	var house := Rect2(-610, 262, 330, 124)
	_prop(SHADOW, house.get_center() + Vector2(0, 50), 4.6, false, 0.0, Vector2.ZERO, Color(1, 1, 1, 0.55))
	_footing_row(house.position.x, house.position.y, house.size.x, -1)
	_footing_row(house.position.x, house.end.y, house.size.x, 2)
	_prop(WALL, house.position + Vector2(28, 4), SIZE, false, 0.0, Vector2(80, 20), ABANDONED)
	_prop(WALL, house.position + Vector2(112, 4), SIZE, true, 0.0, Vector2(80, 20), ABANDONED)
	_prop(ROOF, house.get_center() + Vector2(64, 30), SIZE, false, -0.22, Vector2(96, 28), ABANDONED)
	_prop(RUBBLE, house.get_center() + Vector2(-60, 44), SIZE, false, 0.0, Vector2(60, 14))
	_prop(BRACKET, house.position + Vector2(206, 10), SIZE, true, 0.0, Vector2.ZERO, ABANDONED)

	# A broken route marker where the road gives way to the forest trail.
	_prop(POST, _off_trail(-150.0, -96.0), SIZE, false, -0.14, Vector2(18, 12), Color(0.55, 0.55, 0.58))
	_prop(ROCKS, _off_trail(-118.0, -84.0), 1.6, false, 0.0, Vector2(54, 14))


func _footing_row(start_x: float, y: float, width: float, doorway: int) -> void:
	var step := FOOTING.get_width() * SIZE
	var count := int(width / step) + 1
	var i := 0
	while i < count:
		if i == doorway:
			i += 1
			continue
		var run_start := i
		while i < count and i != doorway:
			_prop(FOOTING, Vector2(start_x + float(i) * step, y), SIZE, false, 0.0, Vector2.ZERO, WEATHERED)
			i += 1
		var left := start_x + float(run_start) * step - step * 0.5
		_solid(Vector2(left + float(i - run_start) * step * 0.5, y - 8.0), Vector2(float(i - run_start) * step, 18))


func _collapsed_outpost() -> void:
	var record: Vector2 = ROUTE.REWARD_SPOTS[0]
	var base := Vector2(record.x + 20.0, record.y - 74.0)
	_prop(COTTAGE, base, SIZE, false, 0.0, Vector2(330, 56), ABANDONED)
	_prop(LOG, _off_trail(base.x + 230.0, -112.0), 2.6, true, 0.12, Vector2(150, 22), Color(0.8, 0.74, 0.64))
	_prop(RUBBLE, base + Vector2(-190, 28), SIZE, true, 0.0, Vector2(60, 14))
	_prop(BRACKET, base + Vector2(-140, 36), SIZE, false, 1.3, Vector2.ZERO, ABANDONED)
	# The record rests on a stone step in front of the door, beside the last lit lantern.
	_surface(0, SLAB, record, SIZE * 0.8, false)
	_prop(POST, record + Vector2(-78, -2), SIZE, false, 0.0, Vector2(18, 12))


func _reward_surfaces() -> void:
	var spots: Array[Vector2] = ROUTE.REWARD_SPOTS
	_surface(1, CRATE, spots[1], SIZE)
	_prop(BARREL, spots[1] + Vector2(52, 4), SIZE, false, 0.0, Vector2(40, 14))
	_surface(2, MOSSY_ROCKS, spots[2], 2.2)
	_surface(3, CRATE, spots[3], SIZE)
	_prop(CRATE, spots[3] + Vector2(-60, 6), 2.0, true, 0.0, Vector2(50, 14), WEATHERED)
	_surface(4, SLAB, spots[4], SIZE * 0.8, false)
	_prop(ROCKS, spots[4] + Vector2(82, 6), 1.7, true, 0.0, Vector2(70, 14))
	_surface(5, CRATE, spots[5], SIZE)
	_prop(BARREL, spots[5] + Vector2(-52, 2), SIZE, true, 0.0, Vector2(40, 14))


## A surface sorted just behind the reward that rests on top of it.
func _surface(index: int, texture: Texture2D, at: Vector2, size: float, solid := true) -> void:
	var footprint := Vector2(texture.get_width() * size * 0.8, 16) if solid else Vector2.ZERO
	_prop(texture, at - Vector2(0, 1), size, false, 0.0, footprint)
	surface_tops[index] = texture.get_height() * size * (0.82 if solid else 0.45)


## A point `distance` px below (positive) or above (negative) the trail centre.
func _off_trail(x: float, distance: float) -> Vector2:
	return Vector2(x, ROUTE.trail_y(x) + distance)


func _solid(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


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
	body.add_child(collider)
	body.add_child(sprite)
	add_child(body)
	return sprite


## The trail turns to old paving, stone markers line the way, and the sealed
## Ruins door stands at the end with the socket the Lightkeeper seal fits.
func _ruins_approach() -> void:
	var door: Vector2 = ROUTE.REWARD_SPOTS[6]
	for paving: Array in [[PAVING_BROKEN, 8090.0, false], [PAVING_CRACKED, 8270.0, true],
			[PAVING_CRACKED, 8450.0, false], [PAVING_BROKEN, 8590.0, true]]:
		var tile: Sprite2D = _prop(paving[0], _off_trail(paving[1], 64.0), SIZE, paving[2])
		tile.z_index = -8
	_prop(MARKER, _off_trail(8180.0, -112.0), SIZE, false, 0.0, Vector2(40, 14))
	_prop(MARKER_BROKEN, _off_trail(8200.0, 118.0), SIZE, true, 0.0, Vector2(40, 14))
	_prop(MARKER, _off_trail(8360.0, 124.0), SIZE, true, 0.0, Vector2(40, 14))
	_prop(MARKER_BROKEN, _off_trail(8370.0, -108.0), SIZE, false, -0.08, Vector2(40, 14))
	_prop(MOSSY_ROCKS, _off_trail(8300.0, -150.0), 2.0, true, 0.0, Vector2(100, 14))
	_prop(ROCKS, _off_trail(8640.0, 112.0), 1.8, false, 0.0, Vector2(70, 14))
	# The door's front step sits just north of the trail end, where "Open the Ruins" is used.
	var threshold := _prop(THRESHOLD, door + Vector2(0, -34), SIZE, false, 0.0, Vector2.ZERO)
	_add_socket_glow(threshold)
	_solid(door + Vector2(0, -64), Vector2(THRESHOLD.get_width() * SIZE * 0.92, 44))


## The socket breathes a faint blue so it can be found beyond the lantern's reach.
## It is drawn additively and bright enough to survive the Forest darkness; it is not a light.
func _add_socket_glow(threshold: Sprite2D) -> void:
	var glow := Sprite2D.new()
	glow.name = "SocketGlow"
	glow.texture = SOCKET_GLOW
	glow.position = threshold.offset + SOCKET_OFFSET
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = additive
	threshold.add_child(glow)
	var dim := Color(1.6, 2.0, 2.6, 0.55)
	var bright := Color(2.6, 3.2, 4.0, 0.9)
	glow.self_modulate = dim
	var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "self_modulate", bright, 1.8)
	pulse.tween_property(glow, "self_modulate", dim, 1.8)
