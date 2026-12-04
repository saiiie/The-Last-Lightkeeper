class_name SettingsRows
extends Node
## Builds the Settings rows into a 3-column GridContainer and captures keys for rebinding.
## Shared by the main menu and the pause overlay.

signal bindings_changed

const TEXT := Color("#e4ddce")
const HEADING := Color("#cbb18a")

var first_control: Control
var _rows: GridContainer
var _waiting_action := ""
var _waiting_button: Button
var _key_buttons := {}


func _init(rows: GridContainer) -> void:
	_rows = rows
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	GameSettings.ensure()
	_heading("Audio")
	first_control = _add_audio_row("Music", AudioSettings.MUSIC)
	_add_audio_row("Sound Effects", AudioSettings.SFX)
	_add_audio_row("Voices", AudioSettings.VOICE)

	_heading("Display")
	_toggle_row("Fullscreen", GameSettings.fullscreen, GameSettings.set_fullscreen)
	_toggle_row("VSync", GameSettings.vsync, GameSettings.set_vsync)

	_heading("Gameplay")
	var speed := OptionButton.new()
	for name: String in GameSettings.DIALOGUE_SPEEDS:
		speed.add_item(name)
	speed.selected = GameSettings.dialogue_speed
	speed.accessibility_name = "Dialogue speed"
	speed.tooltip_text = "Manual: dialogue waits for the Continue Dialogue key."
	speed.item_selected.connect(GameSettings.set_dialogue_speed)
	_row("Dialogue Speed", speed)
	_toggle_row("Reduce Flashing", GameSettings.reduce_flashing, GameSettings.set_reduce_flashing)

	_heading("Controls")
	for action: String in GameSettings.REBINDABLE:
		var button := Button.new()
		button.custom_minimum_size.x = 170
		button.accessibility_name = GameSettings.REBINDABLE[action] + " key"
		button.pressed.connect(_begin_capture.bind(action, button))
		_key_buttons[action] = button
		_row(GameSettings.REBINDABLE[action], button)
	var reset := Button.new()
	reset.text = "Reset Keys"
	reset.pressed.connect(func() -> void:
		_cancel_capture()
		GameSettings.reset_bindings()
		_refresh_keys())
	_row("", reset)
	_refresh_keys()


func is_capturing() -> bool:
	return not _waiting_action.is_empty()


func _input(event: InputEvent) -> void:
	if _waiting_action.is_empty() or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		_cancel_capture()
		return
	var bound: InputEvent
	if event is InputEventKey:
		bound = InputEventKey.new()
		bound.physical_keycode = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	else:
		bound = InputEventMouseButton.new()
		bound.button_index = event.button_index
	GameSettings.rebind(_waiting_action, bound)
	_cancel_capture()


func _begin_capture(action: String, button: Button) -> void:
	_cancel_capture()
	_waiting_action = action
	_waiting_button = button
	button.text = "Press a key…"


func _cancel_capture() -> void:
	_waiting_action = ""
	_waiting_button = null
	_refresh_keys()


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		_key_buttons[action].text = GameSettings.key_name(action)
	bindings_changed.emit()


func _heading(text: String) -> void:
	var label := _label(text)
	label.add_theme_color_override("font_color", HEADING)
	_rows.add_child(label)
	_rows.add_child(Control.new())
	_rows.add_child(Control.new())


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 170
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 22)
	return label


func _row(text: String, control: Control) -> void:
	_rows.add_child(_label(text))
	_rows.add_child(control)
	_rows.add_child(Control.new())


func _toggle_row(text: String, on: bool, setter: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.button_pressed = on
	toggle.accessibility_name = text
	toggle.toggled.connect(setter)
	_row(text, toggle)


func _add_audio_row(label_text: String, bus: String) -> CheckButton:
	var label := _label(label_text)
	var toggle := CheckButton.new()
	toggle.button_pressed = AudioSettings.is_on(bus)
	toggle.accessibility_name = label_text + " on"
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = AudioSettings.volume(bus)
	slider.custom_minimum_size = Vector2(170, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.editable = toggle.button_pressed
	slider.accessibility_name = label_text + " volume"
	toggle.toggled.connect(func(on: bool) -> void:
		AudioSettings.set_on(bus, on)
		slider.editable = on)
	slider.value_changed.connect(func(v: float) -> void: AudioSettings.set_volume(bus, v))
	_rows.add_child(label)
	_rows.add_child(toggle)
	_rows.add_child(slider)
	return toggle


## Moves a scene's Rows grid into a scroll area of the grid's minimum height; returns the grid.
static func wrap_in_scroll(rows: GridContainer) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(rows.custom_minimum_size.x, maxf(rows.custom_minimum_size.y, 200.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var parent := rows.get_parent()
	parent.add_child(scroll)
	parent.move_child(scroll, rows.get_index())
	rows.reparent(scroll, false)
	rows.custom_minimum_size = Vector2.ZERO
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rows
