extends Polygon2D

const FADE_SECONDS := 1.5

@onready var _player: Node2D = $"../Player"
@onready var _beacon: Node2D = $"../Beacon"
@onready var _fog_material := material as ShaderMaterial

var _mist_active := false
var _mist_amount := 0.0
var _drift_time := 0.0


func _ready() -> void:
	_fog_material.set_shader_parameter(&"arena_half_size", $"../Arena".BOUNDS.size * 0.5)


func set_mist_active(active: bool) -> void:
	_mist_active = active


func _process(delta: float) -> void:
	_drift_time += delta
	_mist_amount = move_toward(_mist_amount, 1.0 if _mist_active else 0.0, delta / FADE_SECONDS)
	_fog_material.set_shader_parameter(&"drift_time", _drift_time)
	_fog_material.set_shader_parameter(&"mist_amount", _mist_amount)
	_fog_material.set_shader_parameter(&"player_position", _player.global_position)
	_fog_material.set_shader_parameter(&"beacon_position", _beacon.global_position)
