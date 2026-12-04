extends CanvasLayer
## Shows a found item, page or letter large above the dialogue box while Aren talks about it.

const PIXEL_SIZE := 220.0
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
## Parchment art is 280x200, drawn at 2x; it must end above the dialogue box.
const PAGE_SIZE := Vector2(560, 400)
const INK := Color("#3b2a1a")
const INK_FONT := preload("res://assets/fonts/spectral/Spectral-Regular.ttf")
const INK_ITALIC := preload("res://assets/fonts/spectral/Spectral-Italic.ttf")
const INK_BOLD := preload("res://assets/fonts/spectral/Spectral-SemiBold.ttf")

var _backdrop := ColorRect.new()
var _column := VBoxContainer.new()
var _art := TextureRect.new()
var _title := Label.new()
var _page := TextureRect.new()
var _writing := RichTextLabel.new()
var _pop: Tween
var _receive_sound: AudioStreamPlayer


func _ready() -> void:
	layer = 2
	_receive_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Item-Receive.wav"), -6.0)
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.03, 0.06, 0.62)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_column.offset_left = -300
	_column.offset_right = 300
	_column.offset_top = 60
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", 14)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_art)
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = Vector2(PIXEL_SIZE, PIXEL_SIZE)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_title)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", Color("#cbb18a"))
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 6)
	_build_page()
	hide()


func _build_page() -> void:
	add_child(_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_page.offset_left = -PAGE_SIZE.x / 2.0
	_page.offset_right = PAGE_SIZE.x / 2.0
	_page.offset_top = 22
	_page.offset_bottom = 22 + PAGE_SIZE.y
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_page.stretch_mode = TextureRect.STRETCH_SCALE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_writing)
	_writing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_writing.offset_left = 46
	_writing.offset_right = -46
	_writing.offset_top = 30
	_writing.offset_bottom = -26
	_writing.bbcode_enabled = true
	_writing.scroll_active = false
	_writing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_writing.add_theme_font_override("normal_font", INK_FONT)
	_writing.add_theme_font_override("italics_font", INK_ITALIC)
	_writing.add_theme_font_override("bold_font", INK_BOLD)
	_writing.add_theme_font_size_override("normal_font_size", 17)
	_writing.add_theme_font_size_override("italics_font_size", 17)
	_writing.add_theme_font_size_override("bold_font_size", 22)
	_writing.add_theme_color_override("default_color", INK)
	_writing.add_theme_constant_override("line_separation", 2)


## Shows a small item, or with page_art and writing, a readable page of text.
func present(texture: Texture2D, title: String, page_art: Texture2D = null, writing := "") -> void:
	var reading := page_art != null
	_column.visible = not reading
	_page.visible = reading
	_art.texture = texture
	_title.text = title
	if reading:
		_page.texture = page_art
		_writing.text = "[center][b]%s[/b][/center]\n%s" % [title, writing]
	_receive_sound.play()
	show()
	_art.pivot_offset = _art.custom_minimum_size / 2.0
	_art.scale = Vector2(0.6, 0.6)
	_page.pivot_offset = PAGE_SIZE / 2.0
	_page.scale = Vector2(0.92, 0.92)
	_page.modulate.a = 0.0
	_column.modulate.a = 0.0
	_backdrop.modulate.a = 0.0
	if _pop:
		_pop.kill()
	_pop = create_tween().set_parallel()
	_pop.tween_property(_backdrop, "modulate:a", 1.0, 0.2)
	_pop.tween_property(_column, "modulate:a", 1.0, 0.2)
	_pop.tween_property(_page, "modulate:a", 1.0, 0.2)
	_pop.tween_property(_page, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop.tween_property(_art, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func dismiss() -> void:
	if _pop:
		_pop.kill()
	hide()
