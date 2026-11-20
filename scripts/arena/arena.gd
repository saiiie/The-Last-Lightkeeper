@tool
extends Node2D

const BOUNDS := Rect2(-900, -550, 1800, 1100)
const WALL_THICKNESS := 24.0
const GROUND := preload("res://assets/arena/Arena-Ground.png")
const EDGE := preload("res://assets/arena/Arena-Border-Edge.png")
const CORNER := preload("res://assets/arena/Arena-Border-Corner.png")
const BEACON_MARKER := preload("res://assets/arena/Arena-Beacon-Marker.png")
const SPAWN_MARKER := preload("res://assets/arena/Arena-Spawn-Marker.png")

@export var show_spawn_markers := true:
	set(value):
		show_spawn_markers = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var half := BOUNDS.size * 0.5
	var outer := half + Vector2.ONE * WALL_THICKNESS * 0.5
	var horizontal := Vector2(BOUNDS.size.x + 2.0 * WALL_THICKNESS, WALL_THICKNESS)
	var vertical := Vector2(WALL_THICKNESS, BOUNDS.size.y)
	_add_wall(Vector2(0, -outer.y), horizontal)
	_add_wall(Vector2(0, outer.y), horizontal)
	_add_wall(Vector2(-outer.x, 0), vertical)
	_add_wall(Vector2(outer.x, 0), vertical)


func get_spawn_markers() -> Array[Marker2D]:
	var markers: Array[Marker2D] = []
	markers.assign($SpawnMarkers.get_children())
	return markers


func _add_wall(center: Vector2, size: Vector2) -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	var collision := CollisionShape2D.new()
	collision.position = center
	collision.shape = rectangle
	$Boundary.add_child(collision)


func _draw() -> void:
	var outer := BOUNDS.grow(WALL_THICKNESS)
	draw_rect(outer.grow(1280.0), Color("#101817"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / 3.0)
	draw_texture_rect(GROUND, Rect2(outer.position * 3.0, outer.size * 3.0), true)

	var origins := [
		Vector2(BOUNDS.position.x, outer.position.y),
		Vector2(outer.end.x, BOUNDS.position.y),
		Vector2(BOUNDS.end.x, outer.end.y),
		Vector2(outer.position.x, BOUNDS.end.y),
	]
	var corners := [outer.position, Vector2(outer.end.x, outer.position.y),
		outer.end, Vector2(outer.position.x, outer.end.y)]
	for side in range(4):
		var length := BOUNDS.size.x if side % 2 == 0 else BOUNDS.size.y
		draw_set_transform(origins[side], side * PI / 2.0, Vector2.ONE / 3.0)
		draw_texture_rect(EDGE, Rect2(0, 0, length * 3.0, WALL_THICKNESS * 3.0), true)
		draw_set_transform(corners[side], side * PI / 2.0)
		draw_texture_rect(CORNER, Rect2(Vector2.ZERO, Vector2.ONE * WALL_THICKNESS), false)

	draw_set_transform(Vector2.ZERO)
	_draw_decal(BEACON_MARKER, $BeaconMarker.position, 4.0)
	if show_spawn_markers:
		for marker in get_spawn_markers():
			_draw_decal(SPAWN_MARKER, marker.position)


func _draw_decal(texture: Texture2D, at: Vector2, size_multiplier := 1.0) -> void:
	var size := texture.get_size() * size_multiplier / 3.0
	draw_texture_rect(texture, Rect2(at - size / 2.0, size), false)
