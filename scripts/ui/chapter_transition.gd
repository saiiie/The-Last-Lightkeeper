extends CanvasLayer

signal continued

const OPENING_QUOTE := "I am Aren Vale, the last Lightkeeper. The Hush is approaching, and only one beacon remains. If its light fails, the forest will forget itself."

@onready var _shade: ColorRect = $Shade
@onready var _quote: VBoxContainer = $Shade/Center/Quote
@onready var _continue_button: Button = $Shade/Center/Quote/Continue
var _waiting_for_quote := false


func _ready() -> void:
	$Shade/Center/Quote/Line.text = OPENING_QUOTE
	_continue_button.pressed.connect(_continue)


func cover() -> void:
	_shade.color.a = 0.0
	show()
	await _fade(_shade, ^"color:a", 1.0, 0.36)


func show_opening() -> void:
	_quote.modulate.a = 0.0
	_quote.show()
	_continue_button.disabled = true
	await _fade(_quote, ^"modulate:a", 1.0, 0.42)
	_waiting_for_quote = true
	_continue_button.disabled = false
	_continue_button.grab_focus()
	await continued
	await _fade(_quote, ^"modulate:a", 0.0, 0.28)
	_quote.hide()


func reveal() -> void:
	await _fade(_shade, ^"color:a", 0.0, 0.56)
	hide()


func _fade(target: CanvasItem, property: NodePath, value: float, duration: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, property, value, duration)
	await tween.finished


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if (not event.is_echo()
			and (event.is_action_pressed("dialogue_continue") or event.is_action_pressed("ui_accept"))):
		_continue()


func _continue() -> void:
	if not _waiting_for_quote:
		return
	_waiting_for_quote = false
	_continue_button.disabled = true
	continued.emit()
