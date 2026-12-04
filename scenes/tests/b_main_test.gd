extends Node

@onready var main = $Main


func _ready() -> void:
	if "--verify-game-shell" in OS.get_cmdline_user_args():
		_verify.call_deferred()


## Quick-swap: number keys select, the wheel skips empty bottles, Mix auto-equips.
func _check_potion_swap(alchemy) -> bool:
	var saved: Dictionary = alchemy.carry_state()
	alchemy.restore_state({"herbs": 0, "stock": [0, 2, 0, 1], "equipped": 0,
		"book": true, "recipes": [true, true, true, true]})
	var key := InputEventAction.new()
	key.action = &"potion_3"
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	var ok: bool = alchemy.equipped == 2
	ok = ok and alchemy.cycle(1) and alchemy.equipped == 3
	ok = ok and alchemy.cycle(1) and alchemy.equipped == 1
	ok = ok and alchemy.cycle(-1) and alchemy.equipped == 3
	alchemy.restore_state({"herbs": 5, "stock": [0, 0, 0, 0], "equipped": 1,
		"book": true, "recipes": [true, true, true, true]})
	ok = ok and alchemy.mix(0) and alchemy.equipped == 0
	alchemy.restore_state(saved)
	if not ok:
		push_error("Potion quick-swap check failed")
	return ok


func _verify() -> void:
	var card := $Main/Overlays/MainMenu/Backdrop/Center/Card
	var passed: bool = not main.world.visible and not main.hud.visible
	card.get_node("Menu/Play").pressed.emit()
	card.get_node("Intro/Actions/Begin").pressed.emit()
	passed = passed and main.world.visible and main.hud.visible
	passed = passed and main.player._controls_enabled
	passed = passed and _check_potion_swap(main.player.alchemy)
	main.player.take_damage(main.player.max_health)
	passed = passed and main.defeat.visible
	main.defeat.restart_requested.emit()
	await get_tree().process_frame
	passed = passed and not main.defeat.visible and main.player._controls_enabled
	passed = passed and main.player.current_health == main.player.max_health
	main._pause.open()
	get_tree().paused = true
	main._pause.leave_requested.emit()
	passed = passed and main.menu.visible and not main.world.visible and not main.hud.visible
	passed = passed and not get_tree().paused
	await get_tree().process_frame
	if passed:
		print("Game shell, retry and menu checks passed")
	else:
		push_error("Game shell, retry or menu check failed")
	get_tree().quit(0 if passed else 1)
