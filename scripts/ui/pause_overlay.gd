extends CanvasLayer

signal leave_requested
signal cancelled

@onready var _cancel: Button = $Shade/Center/Card/Content/Actions/Cancel


func _ready() -> void:
	$Shade/Center/Card/Content/Actions/Leave.pressed.connect(leave_requested.emit)
	_cancel.pressed.connect(cancelled.emit)


func open() -> void:
	show()
	_cancel.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_game") and not event.is_echo():
		get_viewport().set_input_as_handled()
		cancelled.emit()
