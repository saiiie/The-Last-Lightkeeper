extends TextureRect

signal chapter_requested(chapter: String)
signal back_requested

const CHAPTER_IDS := ["village", "forest", "ruins"]
const CHAPTER_NAMES := ["Village", "Forest", "Lightkeeper’s Ruins"]

@onready var _markers: Array[TextureButton] = [$Markers/Village, $Markers/Forest, $Markers/Ruins]
@onready var _back: Button = $Footer/Back
@onready var _enter: Button = $Footer/Enter
@onready var _chapter_name: Label = $Footer/SelectedChapter
var _selected := 0


func _ready() -> void:
	for i in _markers.size():
		var marker := _markers[i]
		var mask := BitMap.new()
		mask.create_from_image_alpha(marker.texture_normal.get_image())
		marker.texture_click_mask = mask
		marker.pressed.connect(_select.bind(i))
		marker.focus_entered.connect(_select.bind(i))
		marker.focus_neighbor_left = marker.get_path_to(_markers[maxi(0, i - 1)])
		marker.focus_neighbor_right = marker.get_path_to(_markers[mini(_markers.size() - 1, i + 1)])
		marker.focus_neighbor_bottom = marker.get_path_to(_enter)
	_back.pressed.connect(back_requested.emit)
	_enter.pressed.connect(func(): chapter_requested.emit(CHAPTER_IDS[_selected]))


func open() -> void:
	show()
	_select(0)
	_markers[0].grab_focus()


func _select(index: int) -> void:
	_selected = index
	for i in _markers.size():
		_markers[i].set_pressed_no_signal(i == index)
	_chapter_name.text = "Chapter %d: %s" % [index + 1, CHAPTER_NAMES[index]]
	_back.focus_neighbor_top = _back.get_path_to(_markers[index])
	_enter.focus_neighbor_top = _enter.get_path_to(_markers[index])
