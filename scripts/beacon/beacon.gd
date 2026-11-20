extends Node2D

signal health_changed(current: int, maximum: int)
signal destroyed
signal witness_rite_completed

const BLUE_CORE := preload("res://assets/beacon/Beacon-Core-Blue.png")
const AMBER_CORE := preload("res://assets/beacon/Beacon-Core-Amber.png")
const RED_CORE := preload("res://assets/beacon/Beacon-Core-Red.png")
const DARK_CORE := preload("res://assets/beacon/Beacon-Core-Dark.png")
const HIT := preload("res://assets/beacon/Beacon-Hit.png")
const REPAIR := preload("res://assets/beacon/Beacon-Repair.png")
const STRIP_EFFECT := preload("res://scripts/visuals/strip_effect.gd")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const HIT_SOUND := preload("res://assets/audio/Beacon-Hit.wav")
const REPAIR_SOUND := preload("res://assets/audio/Beacon-Repair.wav")
const RITE_SOUND := preload("res://assets/audio/Beacon-Rite.wav")
const GROUND_PIVOT := Vector2(108, 270)
const RITE_DURATION := 1.2
const max_health: int = 280
const CRITICAL_HEALTH_FRACTION := 0.25

var current_health: int = max_health
var rite_completed: bool = false
var _rite_tween: Tween

@onready var _core: Sprite2D = $Core
@onready var _core_material: ShaderMaterial = _core.material


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health == 0:
		return
	current_health = maxi(0, current_health - amount)
	SOUND_EFFECT.play(self, HIT_SOUND, global_position)
	var extinguished := current_health == 0
	if extinguished and _rite_tween != null:
		_rite_tween.kill()
		_rite_tween = null
		_core_material.set_shader_parameter(&"rite_mix", 0.0)
	_sync_core()
	var effect := STRIP_EFFECT.spawn(self, HIT, 6, GROUND_PIVOT, global_position,
		20.0, 0.0, 1, _core.scale.x * 3.0)
	if extinguished:
		# The defeat overlay freezes the world as soon as destroyed is emitted.
		effect.process_mode = Node.PROCESS_MODE_ALWAYS
	health_changed.emit(current_health, max_health)
	if extinguished:
		destroyed.emit()


func repair(amount: int) -> void:
	if amount <= 0 or current_health == 0 or current_health == max_health:
		return
	current_health += mini(amount, max_health - current_health)
	SOUND_EFFECT.play(self, REPAIR_SOUND, global_position)
	_sync_core()
	STRIP_EFFECT.spawn(self, REPAIR, 6, GROUND_PIVOT, global_position,
		12.5, 0.0, 1, _core.scale.x * 3.0)
	health_changed.emit(current_health, max_health)


func perform_witness_rite() -> void:
	if rite_completed or _rite_tween != null or current_health == 0:
		return
	SOUND_EFFECT.play(self, RITE_SOUND, global_position)
	_rite_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_rite_tween.tween_method(_set_rite_mix, 0.0, 1.0, RITE_DURATION)
	_rite_tween.tween_callback(_finish_witness_rite)


func _finish_witness_rite() -> void:
	_rite_tween = null
	rite_completed = true
	_sync_core()
	_core_material.set_shader_parameter(&"rite_mix", 0.0)
	witness_rite_completed.emit()


func _set_rite_mix(progress: float) -> void:
	_core_material.set_shader_parameter(&"rite_mix", progress)


func _sync_core() -> void:
	if _rite_tween != null:
		return
	if current_health == 0:
		_core.texture = DARK_CORE
	elif rite_completed:
		_core.texture = AMBER_CORE
	elif current_health <= max_health * CRITICAL_HEALTH_FRACTION:
		_core.texture = RED_CORE
	else:
		_core.texture = BLUE_CORE
