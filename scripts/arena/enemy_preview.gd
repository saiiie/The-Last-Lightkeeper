extends Node2D

const ENEMY_ROWS := [
	[preload("res://scenes/enemies/thornbound.tscn"), -420.0],
	[preload("res://scenes/enemies/moth.tscn"), 0.0],
	[preload("res://scenes/enemies/golem.tscn"), 420.0],
]


func _ready() -> void:
	$Player/Camera2D.offset = Vector2(0, -130)
	for row: Array in ENEMY_ROWS:
		var scene: PackedScene = row[0]
		var center_x: float = row[1]
		for appearance in [1, 2]:
			var enemy := scene.instantiate() as CharacterBody2D
			enemy.get_node("Visual").appearance = appearance
			enemy.position = Vector2(center_x + (-93.0 if appearance == 1 else 93.0), -24.0)
			enemy.player_detection_range = 235.0
			enemy.set_target($Player)
			add_child(enemy)
