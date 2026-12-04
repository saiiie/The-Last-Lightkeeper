extends Area2D

const HERB := preload("res://assets/alchemy/Herb.png")

@export_range(1, 99) var amount := 1

var _spent := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not _spent and body.has_method("add_herbs"):
		_spent = true
		body.add_herbs(amount)
		queue_free()


func _draw() -> void:
	draw_texture(HERB, Vector2(-12, -18))
