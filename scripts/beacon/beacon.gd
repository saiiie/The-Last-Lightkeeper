extends Node2D

signal destroyed

const DARK_CORE := preload("res://assets/beacon/Beacon-Core-Dark.png")
const HIT := preload("res://assets/beacon/Beacon-Hit.png")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const HIT_SOUND := preload("res://assets/audio/Beacon-Hit.wav")
const GROUND_PIVOT := Vector2(108, 270)

var core_shattered := false

@onready var _core: Sprite2D = $Core


func shatter_core() -> void:
	if core_shattered:
		return
	core_shattered = true
	_core.texture = DARK_CORE
	SOUND_EFFECT.play(self, HIT_SOUND, global_position)
	STRIP_EFFECT.spawn(self, HIT, 6, GROUND_PIVOT, global_position,
		20.0, 0.0, 1, _core.scale.x * 3.0)
	var daylight := Sprite2D.new()
	var falloff := Gradient.new()
	falloff.set_color(0, Color(1.0, 0.89, 0.69, 0.27))
	falloff.set_color(1, Color(1.0, 0.89, 0.69, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 640
	texture.height = 420
	daylight.texture = texture
	daylight.position = Vector2(-250, -85)
	daylight.z_index = -1
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	daylight.material = blend
	daylight.modulate.a = 0.0
	add_child(daylight)
	create_tween().tween_property(daylight, "modulate:a", 1.0, 1.6)

	destroyed.emit()
