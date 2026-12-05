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
	var passed: bool = not main.world.visible and not main.hud.visible
	main.menu.get_node("Backdrop/Menu/Play").pressed.emit()
	main.menu._chapter_map._enter.pressed.emit()
	passed = await _wait_for_transition(true) and passed
	_finish_dialogue(main.world)
	passed = passed and main.world.visible and main.hud.visible
	passed = passed and main.player._controls_enabled
	passed = passed and _check_potion_swap(main.player.alchemy)
	main.player.take_damage(main.player.max_health)
	passed = passed and main.defeat.visible
	main.defeat.restart_requested.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_finish_dialogue(main.world)
	passed = passed and not main.defeat.visible and main.player._controls_enabled
	passed = passed and main.player.current_health == main.player.max_health
	main._pause.open()
	get_tree().paused = true
	main._pause.leave_requested.emit()
	passed = passed and main.menu.visible and not main.world.visible and not main.hud.visible
	passed = passed and not get_tree().paused
	main.menu.get_node("Backdrop/Menu/Play").pressed.emit()
	main.menu._chapter_map._markers[1].pressed.emit()
	main.menu._chapter_map._enter.pressed.emit()
	passed = await _wait_for_transition(false) and passed
	passed = passed and main.world.scene_file_path.ends_with("forest.tscn")
	passed = passed and main.player.alchemy.knows_recipe(0) and not main.player.alchemy.knows_recipe(1)
	await get_tree().process_frame
	if passed:
		print("Game shell, retry and menu checks passed")
	else:
		push_error("Game shell, retry or menu check failed")
	get_tree().quit(0 if passed else 1)


func _wait_for_transition(expect_quote: bool) -> bool:
	var previous_world: Node2D = main.world
	var transition = main._transition
	var covered := false
	var showed_quote := false
	for frame in 180:
		if not transition.visible:
			return covered and showed_quote == expect_quote
		if is_equal_approx(transition._shade.color.a, 1.0):
			covered = true
		if transition._waiting_for_quote:
			showed_quote = main.world == previous_world and not main.menu.visible
			transition._continue_button.pressed.emit()
		await get_tree().process_frame
	return false


func _finish_dialogue(world) -> void:
	for line in 20:
		if not world.dialogue.is_showing():
			return
		world.dialogue._advance(true)
