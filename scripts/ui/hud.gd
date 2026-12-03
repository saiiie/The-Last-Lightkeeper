extends CanvasLayer

@onready var _readouts := $Status/Inset/Readouts
@onready var _prompt: Label = $Prompt/Center/Row/Message
@onready var _interact_key: TextureRect = $Prompt/Center/Row/Key
@onready var _key_label: Label = $Prompt/Center/Row/Key/Binding
@onready var _shot: Label = $Status/Inset/Readouts/Pulse/Shot
@onready var _shot_charge: ProgressBar = $Status/Inset/Readouts/Pulse/Shot/Charge
@onready var _pulse_charge: ProgressBar = $Status/Inset/Readouts/Pulse/Charge


func _ready() -> void:
	$Status.draw.connect(_draw_dividers)
	_readouts.sort_children.connect($Status.queue_redraw)


func _draw_dividers() -> void:
	var panel: Control = $Status
	var inverse := panel.get_global_transform().affine_inverse()
	for name in ["Beacon", "Wave", "Defeated", "Shards", "Pulse"]:
		var readout: Control = _readouts.get_node(name)
		var x := (inverse * readout.global_position).x - 5.0
		var middle := panel.size.y * 0.5
		panel.draw_line(Vector2(x, middle - 9.0), Vector2(x, middle + 9.0),
			Color(0.60, 0.47, 0.29, 0.58), 1.0, true)


func set_player_health(current: int, maximum: int) -> void:
	_readouts.get_node("Player").text = "Player HP  %d / %d" % [current, maximum]


func set_beacon_health(current: int, maximum: int) -> void:
	_readouts.get_node("Beacon").text = "Beacon HP  %d / %d" % [current, maximum]


func set_wave(current: int, total: int) -> void:
	_readouts.get_node("Wave").text = "Wave  %d / %d" % [current, total]


func set_mist_active(active: bool) -> void:
	var wave: Label = _readouts.get_node("Wave")
	wave.vertical_alignment = VERTICAL_ALIGNMENT_TOP if active else VERTICAL_ALIGNMENT_CENTER
	wave.get_node("Mist").visible = active


func set_shards(count: int) -> void:
	_readouts.get_node("Shards").text = "Shards  %d" % count


func set_pulse_cooldown(remaining: float, total: float) -> void:
	_pulse_charge.value = clampf(1.0 - remaining / total, 0.0, 1.0) if total > 0.0 else 1.0
	_readouts.get_node("Pulse").text = (
		"Pulse  Ready" if remaining <= 0.0 else "Pulse  %.1f / %.1f s" % [remaining, total]
	)


func set_shot_cooldown(remaining: float, total: float) -> void:
	_shot_charge.value = clampf(1.0 - remaining / total, 0.0, 1.0)
	_shot.text = "Light Shot  Ready" if remaining <= 0.0 else "Light Shot  %.1f s" % remaining


func set_prompt(message: String, show_interact_key := false, bottom_offset := -24.0) -> void:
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
	_interact_key.visible = key_visible
	_prompt.text = message
	var width := _prompt.get_minimum_size().x + (36.0 if key_visible else 0.0) + 36.0
	var panel: PanelContainer = $Prompt
	panel.offset_top = bottom_offset - 38.0
	panel.offset_bottom = bottom_offset
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.visible = not message.is_empty()


func set_defeated(current: int, total: int) -> void:
	_readouts.get_node("Defeated").text = "Defeated  %d / %d" % [current, total] if total > 0 else "Defeated  —"
