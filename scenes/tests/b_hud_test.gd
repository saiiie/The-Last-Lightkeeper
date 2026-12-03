extends Node2D

@onready var hud = $HUD


func _ready() -> void:
	hud.set_player_health(76, 100)
	hud.set_beacon_health(145, 280)
	hud.set_wave(4, 6)
	hud.set_shards(5)
	hud.set_pulse_cooldown(2.4, 6.0)
	hud.set_shot_cooldown(0.7, 1.0)
	hud.set_prompt("Repair beacon (3 shards)", true)
	if "--verify-b3" in OS.get_cmdline_user_args():
		_verify.call_deferred()


func _process(delta: float) -> void:
	$Camera2D.position.x += 85.0 * delta
	if $Camera2D.position.x > 400.0:
		$Camera2D.position.x = -400.0


func _verify() -> void:
	await get_tree().process_frame
	var readouts: Control = hud.get_node("Status/Inset/Readouts")
	var passed: bool = readouts.get_node("Player").text == "Player HP  76 / 100"
	passed = passed and readouts.get_node("Beacon").text == "Beacon HP  145 / 280"
	passed = passed and readouts.get_node("Wave").text == "Wave  4 / 6"
	passed = passed and readouts.get_node("Shards").text == "Shards  5"
	passed = passed and readouts.get_node("Pulse").text == "Pulse  2.4 / 6.0 s"
	var charge: ProgressBar = readouts.get_node("Pulse/Charge")
	passed = passed and is_equal_approx(charge.value, 0.6)
	var status: Control = hud.get_node("Status")
	var viewport_width := get_viewport_rect().size.x
	passed = passed and status.size.x < viewport_width * 0.70 and is_equal_approx(status.size.y, 56.0)
	passed = passed and absf(status.get_rect().get_center().x - viewport_width * 0.5) <= 1.0
	hud.set_mist_active(true)
	passed = passed and readouts.get_node("Wave/Mist").is_visible_in_tree()
	var shot: Label = readouts.get_node("Pulse/Shot")
	passed = passed and shot.text == "Light Shot  0.7 s"
	var shot_charge: ProgressBar = shot.get_node("Charge")
	passed = passed and is_equal_approx(shot_charge.value, 0.3)
	passed = passed and shot_charge.get_global_rect().end.y <= status.get_global_rect().end.y - 6.0
	var prompt_panel: Control = hud.get_node("Prompt")
	passed = passed and prompt_panel.size.x < 400.0 and prompt_panel.size.y < 50.0
	var prompt: Label = hud.get_node("Prompt/Center/Row/Message")
	passed = passed and prompt.is_visible_in_tree() and prompt.text == "Repair beacon (3 shards)"
	var key: TextureRect = hud.get_node("Prompt/Center/Row/Key")
	passed = passed and key.is_visible_in_tree() and key.get_node("Binding").text == "E"
	var hud_transform: Transform2D = readouts.get_global_transform_with_canvas()
	var world_transform := get_canvas_transform()
	$Camera2D.position.x += 250.0
	$Camera2D.force_update_scroll()
	passed = passed and get_canvas_transform() != world_transform
	passed = passed and readouts.get_global_transform_with_canvas() == hud_transform
	hud.set_prompt("")
	hud.set_pulse_cooldown(0.0, 6.0)
	passed = passed and not prompt.is_visible_in_tree() and readouts.get_node("Pulse").text == "Pulse  Ready"
	passed = passed and charge.value == 1.0
	if passed:
		print("B3 HUD checks passed")
	else:
		push_error("B3 HUD values or camera independence failed")
	get_tree().quit(0 if passed else 1)
