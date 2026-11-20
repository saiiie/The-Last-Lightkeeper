extends Area2D

const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const PICKUP_FX := preload("res://assets/pickups/Light-Shard-Pickup.png")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const PICKUP_SOUND := preload("res://assets/audio/Shard-Pickup.wav")

var _collected: bool = false
var _elapsed := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	$Visual.position.y = sin(_elapsed * TAU / 1.2) * 2.5


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.has_method("add_shards"):
		return
	_collected = true
	SOUND_EFFECT.play(self, PICKUP_SOUND, global_position)
	STRIP_EFFECT.spawn(get_parent(), PICKUP_FX, 5, Vector2(72, 72),
		$Visual.global_position, 16.0, 0.0, 1, $Visual.scale.x * 3.0)
	body.add_shards(1)
	queue_free()
