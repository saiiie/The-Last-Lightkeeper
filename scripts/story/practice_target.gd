extends Area2D

signal practiced(ability: int)

const TARGET := preload("res://assets/story/Practice-Target.png")
const PLAYER := preload("res://scripts/player/player.gd")

var _visual := Sprite2D.new()
var _reaction: Tween


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	var shape := CapsuleShape2D.new()
	shape.radius = 27.0
	shape.height = 80.0
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position.y = -25.0
	add_child(collider)
	_visual.texture = TARGET
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.scale = Vector2(2.5, 2.5)
	_visual.position.y = -45.0
	add_child(_visual)


func take_damage(_amount: int) -> void:
	_react(PLAYER.Ability.SWORD, Color(1.15, 1.08, 0.83))


func receive_light_shot(_amount: int) -> void:
	_react(PLAYER.Ability.LIGHT_SHOT, Color(0.62, 1.25, 1.52))


func apply_lantern_pulse(_duration: float, _knockback: Vector2) -> void:
	_react(PLAYER.Ability.PULSE, Color(0.65, 1.20, 1.40))


func _react(ability: int, color: Color) -> void:
	if _reaction != null:
		_reaction.kill()
	_visual.rotation = -0.11
	_visual.modulate = Color.WHITE.lerp(color, GameSettings.flash_strength())
	_reaction = create_tween().set_parallel()
	_reaction.tween_property(_visual, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_BACK)
	_reaction.tween_property(_visual, "modulate", Color.WHITE, 0.24)
	practiced.emit(ability)
