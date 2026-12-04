extends Node2D


func _ready() -> void:
	$Player/Camera2D.offset = Vector2(0, -215)
	$Vaela.set_target($Player)
	$Vaela.stay_in_encounter(Rect2(-500, -400, 1000, 700))
