extends CanvasLayer

signal leave_requested
signal cancelled

const PLAQUE_BUTTON := preload("res://scripts/ui/menu_plaque_button.gd")

@onready var _cancel: Button = $Shade/Center/Card/Content/Actions/Cancel
@onready var _content: VBoxContainer = $Shade/Center/Card/Content
var _settings := VBoxContainer.new()
var _settings_rows: SettingsRows
var _settings_button := Button.new()


func _ready() -> void:
	$Shade/Center/Card/Content/Actions/Leave.pressed.connect(leave_requested.emit)
	_cancel.pressed.connect(cancelled.emit)
	_settings_button.set_script(PLAQUE_BUTTON)
	_settings_button.text = "Settings"
	_settings_button.custom_minimum_size = Vector2(118, 38)
	_settings_button.pressed.connect(_show_settings)
	$Shade/Center/Card/Content/Actions.add_child(_settings_button)
	_build_settings()


func open() -> void:
	show()
	_show_content()


func _build_settings() -> void:
	$Shade/Center/Card.add_child(_settings)
	_settings.hide()
	_settings.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.8, 0.68, 0.49))
	title.add_theme_font_size_override("font_size", 28)
	_settings.add_child(title)
	var rows := GridContainer.new()
	rows.columns = 3
	rows.add_theme_constant_override("h_separation", 18)
	rows.add_theme_constant_override("v_separation", 14)
	rows.custom_minimum_size = Vector2(560, 440)
	_settings.add_child(rows)
	_settings_rows = SettingsRows.new(SettingsRows.wrap_in_scroll(rows))
	add_child(_settings_rows)
	var back := Button.new()
	back.set_script(PLAQUE_BUTTON)
	back.text = "Back"
	back.custom_minimum_size = Vector2(118, 38)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_content)
	_settings.add_child(back)


func _show_settings() -> void:
	_content.hide()
	_settings.show()
	_settings_rows.first_control.grab_focus()


func _show_content() -> void:
	_settings.hide()
	_content.show()
	_cancel.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _settings_rows.is_capturing():
		return
	if event.is_action_pressed("pause_game") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _settings.visible:
			_show_content()
		else:
			cancelled.emit()
