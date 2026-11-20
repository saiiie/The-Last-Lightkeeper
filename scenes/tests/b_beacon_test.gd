extends Node2D

const BEACON := preload("res://scenes/beacon/beacon.tscn")

@onready var beacon = $Beacon
var damage_updates: Array[int] = []
var destructions := 0
var rites := 0


func _ready() -> void:
	beacon.health_changed.connect(func(current: int, _maximum: int): damage_updates.append(current))
	beacon.destroyed.connect(func(): destructions += 1)
	beacon.witness_rite_completed.connect(func(): rites += 1)
	if "--verify-b2" in OS.get_cmdline_user_args():
		_verify()


func _process(_delta: float) -> void:
	$HUD/Status.text = "Beacon HP %d / %d   |   Rite signals %d   |   Destruction signals %d" % [
		beacon.current_health, beacon.max_health, rites, destructions,
	]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_D: beacon.take_damage(50)
		KEY_R: beacon.repair(30)
		KEY_E: beacon.perform_witness_rite()
		KEY_X: beacon.take_damage(280)
		KEY_F5: get_tree().reload_current_scene()


func _verify() -> void:
	var core: Sprite2D = beacon.get_node("Core")
	var material := core.material as ShaderMaterial
	var passed: bool = beacon.current_health == 280 and core.texture == beacon.BLUE_CORE
	beacon.repair(30)
	beacon.take_damage(-10)
	beacon.take_damage(45)
	beacon.repair(30)
	beacon.repair(30)
	passed = passed and damage_updates == [235, 265, 280]
	beacon.take_damage(209)
	passed = passed and core.texture == beacon.BLUE_CORE
	beacon.take_damage(1)
	passed = passed and beacon.current_health == 70 and core.texture == beacon.RED_CORE
	beacon.repair(1)
	passed = passed and beacon.current_health == 71 and core.texture == beacon.BLUE_CORE
	beacon.take_damage(1)
	beacon.perform_witness_rite()
	beacon.perform_witness_rite()
	passed = passed and rites == 0 and not beacon.rite_completed
	var fresh = BEACON.instantiate()
	add_child(fresh)
	var fresh_core: Sprite2D = fresh.get_node("Core")
	fresh.perform_witness_rite()
	fresh.take_damage(280)
	fresh.perform_witness_rite()
	await get_tree().create_timer(0.3).timeout
	var blend: float = material.get_shader_parameter(&"rite_mix")
	passed = passed and blend > 0.0 and blend < 1.0 and core.texture == beacon.RED_CORE
	passed = passed and fresh_core.texture == fresh.DARK_CORE
	await get_tree().create_timer(1.1).timeout
	passed = passed and rites == 1 and beacon.rite_completed and core.texture == beacon.AMBER_CORE
	beacon.take_damage(500)
	beacon.take_damage(1)
	beacon.repair(30)
	passed = passed and destructions == 1 and damage_updates == [235, 265, 280, 71, 70, 71, 70, 0]
	passed = passed and beacon.current_health == 0 and core.texture == beacon.DARK_CORE

	passed = passed and not fresh.rite_completed and fresh_core.texture == fresh.DARK_CORE
	if passed:
		print("B2 beacon checks passed")
	else:
		push_error("B2 beacon health, destruction, or Witness Rite check failed")
	get_tree().quit(0 if passed else 1)
