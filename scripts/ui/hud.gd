extends CanvasLayer

@onready var _readouts := $Status/Inset/Readouts
@onready var _prompt: Label = $Prompt/Center/Row/Message
@onready var _interact_key: TextureRect = $Prompt/Center/Row/Key
@onready var _key_label: Label = $Prompt/Center/Row/Key/Binding
@onready var _pulse_charge: ProgressBar = $Status/Inset/Readouts/Pulse/Charge
@onready var _boss_health: ProgressBar = $Boss/Readout/Health
@onready var _boss_label: Label = $Boss/Readout/Name


func set_player_health(current: int, maximum: int) -> void:
	_readouts.get_node("Player").text = "Player HP  %d / %d" % [current, maximum]


func set_beacon_health(current: int, maximum: int) -> void:
	_readouts.get_node("Beacon").text = "Beacon HP  %d / %d" % [current, maximum]


func set_wave(current: int, total: int) -> void:
	_readouts.get_node("Wave").text = "Wave  %d / %d" % [current, total]


func set_mist_active(active: bool) -> void:
	_readouts.get_node("Wave/Mist").visible = active


func set_shards(count: int) -> void:
	_readouts.get_node("Shards").text = "Shards  %d" % count


func set_pulse_cooldown(remaining: float, total: float) -> void:
	_pulse_charge.value = clampf(1.0 - remaining / total, 0.0, 1.0) if total > 0.0 else 1.0
	_readouts.get_node("Pulse").text = (
		"Pulse  Ready" if remaining <= 0.0 else "Pulse  %.1f / %.1f s" % [remaining, total]
	)


func set_prompt(message: String, show_interact_key := false) -> void:
	if show_interact_key and not _interact_key.visible:
		_key_label.text = ""
		for event in InputMap.action_get_events(&"interact"):
			if event is InputEventKey:
				var code: Key = event.keycode
				if code == KEY_NONE:
					if DisplayServer.get_name() != "headless":
						code = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
					if code == KEY_NONE:
						code = event.physical_keycode
				_key_label.text = OS.get_keycode_string(code)
				break
	var key_visible := show_interact_key and not _key_label.text.is_empty()
	if _interact_key.visible != key_visible:
		_interact_key.visible = key_visible
		$Prompt.set_deferred("offset_top", -172.0 if key_visible else -72.0)
	_prompt.text = message
	$Prompt.visible = not message.is_empty()


func set_boss_health(current: int, maximum: int) -> void:
	_boss_health.max_value = maximum
	_boss_health.value = current
	_boss_label.text = "Hush Warden  %d / %d" % [current, maximum]
	$Boss.visible = current > 0


func hide_boss_health() -> void:
	$Boss.hide()
