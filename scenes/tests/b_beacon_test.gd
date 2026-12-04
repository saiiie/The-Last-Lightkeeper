extends Node2D

@onready var beacon = $Beacon
var destructions := 0


func _ready() -> void:
	beacon.destroyed.connect(_on_destroyed)
	if "--verify-b2" in OS.get_cmdline_user_args():
		_verify()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_E:
			beacon.shatter_core()
		elif event.keycode == KEY_F5:
			get_tree().reload_current_scene()


func _on_destroyed() -> void:
	destructions += 1
	$HUD/Status.text = "Core shattered"


func _verify() -> void:
	var core: Sprite2D = beacon.get_node("Core")
	var intact: bool = not beacon.core_shattered and core.texture.resource_path.ends_with("Beacon-Core-Blue.png")
	beacon.shatter_core()
	beacon.shatter_core()
	var passed: bool = intact and beacon.core_shattered and core.texture == beacon.DARK_CORE and destructions == 1
	if passed:
		print("Beacon destruction checks passed")
	else:
		push_error("Beacon did not shatter exactly once")
	get_tree().quit(0 if passed else 1)
