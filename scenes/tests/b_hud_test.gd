extends Node2D

@onready var hud = $HUD


func _ready() -> void:
	hud.set_player_health(76, 100)
	hud.set_shards(5)
	hud.set_herbs(3)
	hud.set_pulse_cooldown(2.4, 6.0)
	hud.set_shot_cooldown(0.7, 1.0)
	hud.set_prompt("Read the sealed order", true)
	if "--verify-b3" in OS.get_cmdline_user_args():
		_verify.call_deferred()


func _process(delta: float) -> void:
	$Camera2D.position.x += 85.0 * delta
	if $Camera2D.position.x > 400.0:
		$Camera2D.position.x = -400.0


func _verify() -> void:
	await get_tree().process_frame
	var view := get_viewport_rect().size
	var health: ProgressBar = hud.get_node("Vitals/Health")
	var passed: bool = is_equal_approx(health.value, 0.76)
	passed = passed and hud.get_node("Vitals/Value").text == "76 / 100"
	passed = passed and hud.get_node("Shards/Count").text == "5"
	passed = passed and hud.get_node("Shards/HerbCount").text == "3"
	var pulse: Control = hud.get_node("Abilities/Pulse")
	passed = passed and pulse.get_node("Timer").text == "2.4"
	passed = passed and is_equal_approx(pulse.get_node("Cooldown").anchor_top, 0.6)
	var shot: Control = hud.get_node("Abilities/Shot")
	passed = passed and shot.get_node("Timer").text == "0.7"
	# Corners: vitals bottom-left, abilities bottom-right, shards top-right.
	var vitals: Rect2 = hud.get_node("Vitals").get_global_rect()
	passed = passed and vitals.position.x < view.x * 0.1 and vitals.end.y > view.y * 0.9
	var abilities: Rect2 = hud.get_node("Abilities").get_global_rect()
	passed = passed and abilities.end.x > view.x * 0.9 and abilities.end.y > view.y * 0.9
	var shards: Rect2 = hud.get_node("Shards").get_global_rect()
	passed = passed and shards.end.x > view.x * 0.9 and shards.position.y < view.y * 0.1
	var prompt_panel: Control = hud.get_node("Prompt")
	passed = passed and prompt_panel.size.x < 400.0 and prompt_panel.size.y < 50.0
	passed = passed and not prompt_panel.get_global_rect().intersects(vitals)
	passed = passed and not prompt_panel.get_global_rect().intersects(abilities)
	var prompt: Label = hud.get_node("Prompt/Center/Row/Message")
	passed = passed and prompt.is_visible_in_tree() and prompt.text == "Read the sealed order"
	var key: TextureRect = hud.get_node("Prompt/Center/Row/Key")
	passed = passed and key.is_visible_in_tree() and key.get_node("Binding").text == "E"
	var hud_transform: Transform2D = health.get_global_transform_with_canvas()
	var world_transform := get_canvas_transform()
	$Camera2D.position.x += 250.0
	$Camera2D.force_update_scroll()
	passed = passed and get_canvas_transform() != world_transform
	passed = passed and health.get_global_transform_with_canvas() == hud_transform
	hud.set_prompt("")
	hud.set_pulse_cooldown(0.0, 6.0)
	passed = passed and not prompt.is_visible_in_tree() and pulse.get_node("Timer").text == ""
	passed = passed and is_equal_approx(pulse.get_node("Cooldown").anchor_top, 1.0)
	if passed:
		print("B3 HUD checks passed")
	else:
		push_error("B3 HUD values or layout failed")
	get_tree().quit(0 if passed else 1)
