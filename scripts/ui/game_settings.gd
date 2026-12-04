class_name GameSettings
extends RefCounted
## Display, gameplay and control settings, saved beside the audio keys in user://settings.cfg.

const PATH := "user://settings.cfg"
const KEY_HINTS_GROUP := &"key_hints"
const DIALOGUE_SPEEDS := ["Slow", "Normal", "Fast", "Manual"]
const DIALOGUE_MULTIPLIERS := [1.5, 1.0, 0.65, 0.0]
const REBINDABLE := {
	"move_up": "Move Up",
	"move_down": "Move Down",
	"move_left": "Move Left",
	"move_right": "Move Right",
	"melee_attack": "Melee",
	"ranged_attack": "Ranged",
	"lantern_pulse": "Lantern Pulse",
	"interact": "Interact",
	"dialogue_continue": "Continue Dialogue",
	"potion_book": "Potion Book",
	"drink_potion": "Drink Potion",
	"throw_potion": "Throw Potion",
}

static var fullscreen := true
static var vsync := true
static var dialogue_speed := 1
static var reduce_flashing := false
static var _defaults := {}
static var _loaded := false


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for action: String in REBINDABLE:
		_defaults[action] = InputMap.action_get_events(action).duplicate()
	var config := ConfigFile.new()
	config.load(PATH)
	fullscreen = config.get_value("display", "fullscreen", true)
	vsync = config.get_value("display", "vsync", true)
	dialogue_speed = clampi(config.get_value("gameplay", "dialogue_speed", 1), 0, DIALOGUE_SPEEDS.size() - 1)
	reduce_flashing = config.get_value("gameplay", "reduce_flashing", false)
	for action: String in REBINDABLE:
		var event := _decode(config.get_value("controls", action, ""))
		if event != null:
			_bind(action, event)
	_apply_display()


static func set_fullscreen(on: bool) -> void:
	ensure()
	fullscreen = on
	_apply_display()
	_save()


static func set_vsync(on: bool) -> void:
	ensure()
	vsync = on
	_apply_display()
	_save()


static func set_dialogue_speed(index: int) -> void:
	ensure()
	dialogue_speed = index
	_save()


static func set_reduce_flashing(on: bool) -> void:
	ensure()
	reduce_flashing = on
	_save()


## Multiplier for a dialogue line's on-screen time; 0 means lines wait for the continue key.
static func dialogue_multiplier() -> float:
	ensure()
	return DIALOGUE_MULTIPLIERS[dialogue_speed]


## Peak strength of hit flashes (1 normally, softer with reduce flashing on).
static func flash_strength() -> float:
	ensure()
	return 0.3 if reduce_flashing else 1.0


static func rebind(action: String, event: InputEvent) -> void:
	ensure()
	_bind(action, event)
	_save()
	_notify_key_hints()


static func reset_bindings() -> void:
	ensure()
	for action: String in REBINDABLE:
		InputMap.action_erase_events(action)
		for event: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, event)
	_save()
	_notify_key_hints()


static func key_name(action: String) -> String:
	ensure()
	var events := InputMap.action_get_events(action)
	return _event_name(events[0]) if not events.is_empty() else "Unbound"


static func _event_name(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: return "Left click"
			MOUSE_BUTTON_RIGHT: return "Right click"
			MOUSE_BUTTON_MIDDLE: return "Middle click"
		return "Mouse %d" % event.button_index
	if event is InputEventKey:
		var code: Key = event.keycode
		if event.physical_keycode != 0:
			code = event.physical_keycode
		if event.physical_keycode != 0 and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
		return OS.get_keycode_string(code)
	return event.as_text()


static func _bind(action: String, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


static func _encode(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return "mouse:%d" % event.button_index
	if event is InputEventKey:
		return "key:%d" % (event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return ""


static func _decode(text: String) -> InputEvent:
	var parts := text.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "mouse":
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(parts[1]) as MouseButton
		return mouse
	if parts[0] == "key":
		var key := InputEventKey.new()
		key.physical_keycode = int(parts[1]) as Key
		return key
	return null


static func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


static func _save() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "vsync", vsync)
	config.set_value("gameplay", "dialogue_speed", dialogue_speed)
	config.set_value("gameplay", "reduce_flashing", reduce_flashing)
	for action: String in REBINDABLE:
		var events := InputMap.action_get_events(action)
		var same: bool = events.size() == _defaults[action].size() and (events.is_empty() or _encode(events[0]) == _encode(_defaults[action][0]))
		if same:
			if config.has_section_key("controls", action):
				config.erase_section_key("controls", action)
		else:
			config.set_value("controls", action, _encode(events[0]))
	config.save(PATH)


## Tells every node in KEY_HINTS_GROUP to redraw its key labels.
static func _notify_key_hints() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.call_group(KEY_HINTS_GROUP, "refresh_key_hints")
