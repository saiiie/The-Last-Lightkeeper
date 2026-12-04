extends CanvasLayer

signal replay_requested
signal menu_requested

@onready var _replay: Button = $Shade/Center/Card/Content/Actions/Replay


func _ready() -> void:
	_replay.pressed.connect(replay_requested.emit)
	$Shade/Center/Card/Content/Actions/Menu.pressed.connect(menu_requested.emit)


func show_victory(title := "", ending := "") -> void:
	if not title.is_empty():
		$Shade/Center/Card/Content/Title.text = title
		$Shade/Center/Card/Content/Ending.text = ending
	$Shade.modulate.a = 0.0
	show()
	_replay.grab_focus()
	create_tween().tween_property($Shade, "modulate:a", 1.0, 1.1)
