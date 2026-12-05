extends CanvasLayer

@onready var _health: ProgressBar = $Vitals/Health
@onready var _health_value: Label = $Vitals/Value
@onready var _shard_count: Label = $Shards/Count
@onready var _prompt: Label = $Prompt/Center/Row/Message
@onready var _interact_key: TextureRect = $Prompt/Center/Row/Key
@onready var _key_label: Label = $Prompt/Center/Row/Key/Binding

var _shown_health := -1
var _shown_shards := -1


func set_player_health(current: int, maximum: int) -> void:
	_health.value = clampf(float(current) / maximum, 0.0, 1.0) if maximum > 0 else 0.0
	_health_value.text = "%d / %d" % [current, maximum]
	if _shown_health >= 0 and current < _shown_health:
		_flash($Vitals, Color(1.6, 0.7, 0.7))
	_shown_health = current


func set_shards(count: int) -> void:
	if _shown_shards >= 0 and count > _shown_shards:
		_flash($Shards, Color(1.5, 1.5, 1.3))
	_shown_shards = count
	_shard_count.text = str(count)


func set_herbs(count: int) -> void:
	var label: Label = $Shards/HerbCount
	if label.text != str(count) and count > int(label.text):
		_flash($Shards, Color(1.3, 1.5, 1.2))
	label.text = str(count)


func set_pulse_cooldown(remaining: float, total: float) -> void:
	_set_slot($Abilities/Pulse, remaining, total)


func set_shot_cooldown(remaining: float, total: float) -> void:
	_set_slot($Abilities/Shot, remaining, total)


## Cooldown shown as a dark overlay that drains downward, plus seconds left.
func _set_slot(slot: Control, remaining: float, total: float) -> void:
	var fraction := clampf(remaining / total, 0.0, 1.0) if total > 0.0 else 0.0
	var overlay: ColorRect = slot.get_node("Cooldown")
	var was_cooling := overlay.anchor_top < 1.0
	overlay.anchor_top = 1.0 - fraction
	overlay.offset_top = 2.0 if fraction >= 1.0 else 0.0
	var timer: Label = slot.get_node("Timer")
	if remaining <= 0.0:
		timer.text = ""
	elif remaining < 10.0:
		timer.text = "%.1f" % remaining
	else:
		timer.text = "%d" % ceili(remaining)
	var icon: CanvasItem = slot.get_node("Icon")
	icon.self_modulate.a = 1.0 if fraction <= 0.0 else 0.55
	if was_cooling and fraction <= 0.0:
		_flash(slot, Color(1.6, 1.6, 1.4))


func _flash(node: CanvasItem, tint: Color) -> void:
	node.modulate = tint
	create_tween().tween_property(node, "modulate", Color.WHITE, 0.25)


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
	if key_visible:
		_interact_key.custom_minimum_size.x = maxf(38.0, _key_label.get_minimum_size().x + 18.0)
	_prompt.text = message
	var width := _prompt.get_minimum_size().x + (_interact_key.custom_minimum_size.x + 8.0 if key_visible else 0.0) + 36.0
	var panel: PanelContainer = $Prompt
	panel.offset_top = bottom_offset - 48.0
	panel.offset_bottom = bottom_offset
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.visible = not message.is_empty()
