extends Sprite2D

const STRIP := preload("res://assets/story/Herbalist.png")
var _clock := 0.0


func _ready() -> void:
	texture = STRIP
	hframes = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	offset = Vector2(-32, -49)
	scale = Vector2(3, 3)


func _process(delta: float) -> void:
	_clock += delta
	frame = floori(_clock * 4.0) % hframes
