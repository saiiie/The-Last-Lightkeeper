extends CanvasLayer

signal restart_requested
signal menu_requested

@onready var _content := $Shade/Center/Card/Content


func _ready() -> void:
	$Shade/Center/Card/Content/Actions/Restart.pressed.connect(restart_requested.emit)
	$Shade/Center/Card/Content/Actions/Menu.pressed.connect(menu_requested.emit)


func show_defeat(reason: String) -> void:
	_content.get_node("Reason").text = reason
	show()
	_content.get_node("Actions/Restart").grab_focus()
