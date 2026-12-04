extends Node

@onready var main = $Main


func _ready() -> void:
	if "--verify-game-shell" in OS.get_cmdline_user_args():
		_verify.call_deferred()


func _verify() -> void:
	var card := $Main/Overlays/MainMenu/Backdrop/Center/Card
	var passed: bool = not main.world.visible and not main.hud.visible
	card.get_node("Menu/Play").pressed.emit()
	card.get_node("Intro/Actions/Begin").pressed.emit()
	passed = passed and main.world.visible and main.hud.visible
	passed = passed and main.player._controls_enabled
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
