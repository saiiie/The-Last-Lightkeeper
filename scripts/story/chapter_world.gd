extends Node2D

signal advanced(chapter: String)

const DIALOGUE := preload("res://scripts/ui/dialogue_box.gd")
const SHOWCASE := preload("res://scripts/ui/item_showcase.gd")
const HERB := preload("res://scenes/pickups/healing_herb.tscn")
const SHARD := preload("res://scenes/pickups/light_shard.tscn")
const INTERACTION_RADIUS := 107.0

@onready var player = $Player
var dialogue := DIALOGUE.new()
var showcase := SHOWCASE.new()
var _hud
var _music
var _spots: Array[Dictionary] = []
var _focused: Dictionary = {}
var _after_dialogue := Callable()


func _ready() -> void:
	add_child(dialogue)
	add_child(showcase)
	dialogue.finished.connect(_finish_dialogue)


func begin(hud, music) -> void:
	_hud = hud
	_music = music


func add_spot(at: Vector2, prompt: String, action: Callable, texture: Texture2D = null, size := 2.5, lift := 0.0) -> Dictionary:
	var object := Node2D.new()
	object.position = at
	add_child(object)
	if texture != null:
		var art := Sprite2D.new()
		art.texture = texture
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.scale = Vector2(size, size)
		art.position.y = -texture.get_height() * 1.1 * size / 2.5 - lift
		object.add_child(art)
	var spot := {"object": object, "prompt": prompt, "action": action}
	_spots.append(spot)
	return spot


func _physics_process(_delta: float) -> void:
	if _hud == null or dialogue.is_showing():
		return
	_focused = {}
	var closest := INTERACTION_RADIUS ** 2
	for spot: Dictionary in _spots:
		var object: Node2D = spot.object
		var distance: float = player.global_position.distance_squared_to(object.global_position)
		if distance <= closest:
			closest = distance
			_focused = spot
	if _focused.is_empty():
		_hud.set_prompt(default_prompt())
	else:
		_hud.set_prompt(_focused.prompt, true)


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null or dialogue.is_showing() or event.is_echo() or not event.is_action_pressed("interact"):
		return
	if not _focused.is_empty():
		var action: Callable = _focused.action
		get_viewport().set_input_as_handled()
		action.call()


func default_prompt() -> String:
	return ""


func show_lines(lines: Array, after := Callable()) -> void:
	_after_dialogue = after
	player.set_controls_enabled(false)
	_hud.set_prompt("")
	dialogue.show_lines(lines, true)


## Holds the item up on screen while its lines play, then puts it away.
## Pass page_art and writing to show a readable page instead of the item itself.
func show_item(texture: Texture2D, title: String, lines: Array, after := Callable(),
		page_art: Texture2D = null, writing := "") -> void:
	showcase.present(texture, title, page_art, writing)
	show_lines(lines, after)


func _finish_dialogue() -> void:
	showcase.dismiss()
	player.set_controls_enabled(true)
	var after := _after_dialogue
	_after_dialogue = Callable()
	if after.is_valid():
		after.call()


func add_pickup(scene: PackedScene, at: Vector2) -> void:
	var pickup := scene.instantiate() as Node2D
	pickup.position = at
	add_child(pickup)


func add_floor(bounds: Rect2, color: Color) -> void:
	var floor_art := Polygon2D.new()
	floor_art.color = color
	floor_art.polygon = PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	floor_art.z_index = -10
	add_child(floor_art)
	var edge := StaticBody2D.new()
	edge.collision_layer = 1
	edge.collision_mask = 0
	add_child(edge)
	for segment: Vector4 in [
		Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.position.y),
		Vector4(bounds.end.x, bounds.position.y, bounds.end.x, bounds.end.y),
		Vector4(bounds.end.x, bounds.end.y, bounds.position.x, bounds.end.y),
		Vector4(bounds.position.x, bounds.end.y, bounds.position.x, bounds.position.y),
	]:
		var boundary := SegmentShape2D.new()
		boundary.a = Vector2(segment.x, segment.y)
		boundary.b = Vector2(segment.z, segment.w)
		var collider := CollisionShape2D.new()
		collider.shape = boundary
		edge.add_child(collider)

func _light(color: Color, reach: float, energy: float) -> PointLight2D:
	var glow := GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var falloff := Gradient.new()
	falloff.set_color(0, Color.WHITE)
	falloff.set_color(1, Color(1, 1, 1, 0))
	falloff.add_point(0.45, Color(1, 1, 1, 0.55))
	glow.gradient = falloff
	var light := PointLight2D.new()
	light.texture = glow
	light.texture_scale = reach
	light.energy = energy
	light.color = color
	return light
