extends Node2D

@onready var player = $World/Player
@onready var boss = $World/Vaela
@onready var hud = $HUD


func _ready() -> void:
	player.health_changed.connect(hud.set_player_health)
	player.pulse_cooldown_changed.connect(hud.set_pulse_cooldown)
	player.shot_cooldown_changed.connect(hud.set_shot_cooldown)
	hud.set_player_health(player.current_health, player.max_health)
	hud.set_pulse_cooldown(0.0, player.pulse_cooldown_total)
	hud.set_shot_cooldown(0.0, player.SHOT_COOLDOWN)
	boss.died.connect(func(_at: Vector2): hud.set_prompt("Vaela defeated"))
	player.died.connect(func(): hud.set_prompt("Aren defeated"))
