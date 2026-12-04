extends CanvasLayer

signal finished
signal manually_advanced

const FRAME_TOP := -201.0
const FRAME_BOTTOM := -31.0
const FRAME := preload("res://scenes/ui/slate_frame.tres")
const VOICE_PORTRAIT := preload("res://assets/ui/dialogue/Voice-Portrait.tres")
const LINES := preload("res://scripts/ui/dialogue_lines.gd")
const PORTRAITS := {
	"Mira": preload("res://assets/story/Mira-Portrait.png"),
	"Herbalist": preload("res://assets/story/Herbalist-Portrait.png"),
	"Aren": preload("res://assets/ui/dialogue/Aren-Portrait.png"),
	"Voice": VOICE_PORTRAIT,
	"Vaela": VOICE_PORTRAIT,
	"Eva": preload("res://assets/ui/dialogue/Eva-Portrait.png"),
	"Young Mira": preload("res://assets/ui/dialogue/Young-Mira-Portrait.png"),
}

var blocking := false
var _lines: Array
var _index := 0
var _time_left := 0.0
var _frame := Control.new()
var _panel := PanelContainer.new()
var _speaker := Label.new()
var _body := Label.new()
var _page_hint := Label.new()
var _portrait := TextureRect.new()
var _bounce: Tween


func _ready() -> void:
	layer = 3
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_frame.offset_left = -396
	_frame.offset_right = 396
	_frame.offset_top = FRAME_TOP
	_frame.offset_bottom = FRAME_BOTTOM
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_portrait)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var padded_frame := FRAME.duplicate() as StyleBoxTexture
	padded_frame.content_margin_left = 28.0
	padded_frame.content_margin_right = 28.0
	padded_frame.content_margin_top = 18.0
	padded_frame.content_margin_bottom = 18.0
	_panel.add_theme_stylebox_override("panel", padded_frame)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column := VBoxContainer.new()
	_panel.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(header)
	header.add_child(_speaker)
	_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_page_hint)
	column.add_child(_body)
	_page_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_color_override("font_color", Color("#cbb18a"))
	_speaker.add_theme_font_size_override("font_size", 20)
	_body.add_theme_font_size_override("font_size", 19)
	_body.add_theme_color_override("font_color", Color("#e5decf"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_page_hint.add_theme_font_size_override("font_size", 14)
	_page_hint.text = "Space   Continue"
	_page_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clear()


func play(scene: String, manual := false) -> void:
	show_lines(LINES.SCENES[scene], manual)


func show_lines(lines: Array, manual := false) -> void:
	blocking = manual
	_lines = lines
	_index = 0
	_frame.show()
	_show_line()


func is_showing() -> bool:
	return _frame.visible


func clear() -> void:
	blocking = false
	_frame.hide()


func _input(event: InputEvent) -> void:
	if not blocking or event.is_echo():
		return
	if event.is_action_pressed("dialogue_continue"):
		get_viewport().set_input_as_handled()
		_advance.call_deferred(true)


func _process(delta: float) -> void:
	if not is_showing() or blocking:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_advance()


func _advance(manual := false) -> void:
	if not is_showing() or get_tree().paused:
		return
	if manual and blocking:
		manually_advanced.emit()
	_index += 1
	if _index < _lines.size():
		_show_line()
		return
	var was_blocking := blocking
	clear()
	if was_blocking:
		finished.emit()


func _show_line() -> void:
	var who: String = _lines[_index][0]
	_speaker.text = "The Voice" if who == "Voice" else who
	_speaker.visible = not who.is_empty()
	_body.text = _lines[_index][1]
	_page_hint.visible = blocking
	_portrait.texture = PORTRAITS.get(who)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if who in ["Aren", "Mira", "Herbalist"] else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_portrait.visible = _portrait.texture != null
	var portrait_size := 164.0 if blocking else 104.0
	var side := 0.0 if who == "Aren" or who == "Eva" else 1.0
	_portrait.anchor_left = side
	_portrait.anchor_right = side
	_portrait.offset_left = 26.0 if side == 0.0 else -portrait_size - 26.0
	_portrait.offset_right = _portrait.offset_left + portrait_size
	var portrait_height := portrait_size
	if _portrait.texture == VOICE_PORTRAIT:
		portrait_height *= float(VOICE_PORTRAIT.get_height()) / VOICE_PORTRAIT.get_width()
	_portrait.offset_top = 7.0 - portrait_height
	_portrait.offset_bottom = 7.0
	_time_left = clampf(1.1 + _body.text.length() * 0.035, 2.2, 6.0)
	if _bounce != null:
		_bounce.kill()
	_portrait.pivot_offset = Vector2(portrait_size * 0.5, portrait_height - 7.0)
	_portrait.scale = Vector2(0.96, 1.04)
	_bounce = create_tween()
	_bounce.tween_property(_portrait, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
