extends CanvasLayer

signal chapter_requested(chapter: String)
signal quit_requested

const FOLIO_ART := preload("res://assets/ui/sanctuary/Reading-Folio.png")
const INK := Color("#3a3033")

@onready var _menu: Control = $Backdrop/Menu
@onready var _backdrop_motion: ShaderMaterial = $Backdrop.material
@onready var _card: PanelContainer = $Backdrop/Center/Card
@onready var _chapter_map = $ChapterMap
@onready var _story: VBoxContainer = $Backdrop/Center/Card/Story
@onready var _how_to_play: VBoxContainer = $Backdrop/Center/Card/HowToPlay
@onready var _settings: VBoxContainer = $Backdrop/Center/Card/Settings
var _settings_rows: SettingsRows
var _folio := StyleBoxTexture.new()
var _backdrop_light_strength := -1.0


func _ready() -> void:
	_folio.texture = FOLIO_ART
	_folio.content_margin_left = 142.0
	_folio.content_margin_right = 98.0
	_folio.content_margin_top = 54.0
	_folio.content_margin_bottom = 54.0
	$Backdrop/Menu/Play.pressed.connect(_show_chapter_map)
	_chapter_map.back_requested.connect(show_menu)
	_chapter_map.chapter_requested.connect(_begin_chapter)
	$Backdrop/Menu/Story.pressed.connect(_show_reading_page.bind(_story))
	$Backdrop/Menu/HowToPlay.pressed.connect(_show_reading_page.bind(_how_to_play))
	$Backdrop/Menu/Settings.pressed.connect(_show_settings)
	$Backdrop/Menu/Exit.pressed.connect(quit_requested.emit)
	_configure_reading_page(_story)
	_configure_reading_page(_how_to_play)
	_configure_settings_page()
	show_menu()


func _process(_delta: float) -> void:
	var strength := GameSettings.flash_strength()
	if strength != _backdrop_light_strength:
		_backdrop_light_strength = strength
		_backdrop_motion.set_shader_parameter(&"light_strength", strength)


func show_menu() -> void:
	show()
	_chapter_map.hide()
	$Backdrop.show()
	_story.hide()
	_how_to_play.hide()
	_settings.hide()
	_menu.show()
	$Backdrop/Shade.hide()
	$Backdrop/Center.hide()
	$Backdrop/Menu/Play.grab_focus()


func _show_chapter_map() -> void:
	$Backdrop.hide()
	_chapter_map.open()


func _show_reading_page(page: VBoxContainer) -> void:
	_show_modal(page)
	var body: RichTextLabel = page.get_node("Body")
	body.scroll_to_line(0)
	body.grab_focus()


func _show_modal(page: VBoxContainer) -> void:
	_menu.hide()
	if page == _story or page == _how_to_play:
		_card.add_theme_stylebox_override("panel", _folio)
	else:
		_card.remove_theme_stylebox_override("panel")
	$Backdrop/Shade.show()
	$Backdrop/Center.show()
	page.show()


func _configure_reading_page(page: VBoxContainer) -> void:
	_style_page_header(page)
	page.get_node("Title").add_theme_color_override("font_color", INK)
	var close: Button = page.get_node("Title/CloseTag")
	var bookmark := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(state, bookmark)
	close.add_theme_color_override("font_hover_color", Color("#94ddf3"))
	var body: RichTextLabel = page.get_node("Body")
	body.add_theme_color_override("default_color", INK)
	body.add_theme_font_size_override("normal_font_size", 25)
	body.add_theme_font_size_override("italics_font_size", 25)
	body.add_theme_font_size_override("bold_font_size", 25)
	body.add_theme_constant_override("line_separation", 6)
	var scroll := body.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#bca082")
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	var thumb := track.duplicate() as StyleBoxFlat
	thumb.bg_color = Color("#6e5051")
	scroll.add_theme_stylebox_override("scroll", track)
	scroll.add_theme_stylebox_override("grabber", thumb)
	scroll.add_theme_stylebox_override("grabber_highlight", thumb)
	var close_hint := Label.new()
	close_hint.text = "Esc   Close"
	close_hint.add_theme_font_size_override("font_size", 17)
	close_hint.add_theme_color_override("font_color", Color("#654a4a"))
	page.add_child(close_hint)


func _style_page_header(page: VBoxContainer) -> void:
	var close: Button = page.get_node("Title/CloseTag")
	close.pressed.connect(show_menu)
	page.get_node("Title").add_theme_color_override("font_color", Color("#ebdfc6"))


func _unhandled_input(event: InputEvent) -> void:
	if _settings_rows.is_capturing():
		return
	if visible and (_chapter_map.visible or _story.visible or _how_to_play.visible or _settings.visible) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		show_menu()


func _begin_chapter(chapter: String) -> void:
	chapter_requested.emit(chapter)


func _show_settings() -> void:
	_show_modal(_settings)
	_settings_rows.focus_audio()


func _configure_settings_page() -> void:
	_style_page_header(_settings)
	_settings_rows = SettingsRows.new(_settings)
	add_child(_settings_rows)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size.x = 140.0
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(show_menu)
	_settings.add_child(back)
	_settings_rows.bindings_changed.connect(_update_how_to_play)
	_update_how_to_play()


func _update_how_to_play() -> void:
	var k := GameSettings.key_name
	var moves: PackedStringArray = [k.call("move_up"), k.call("move_left"), k.call("move_down"), k.call("move_right")]
	var move_text := "".join(moves) if Array(moves).all(func(m: String) -> bool: return m.length() == 1) else " ".join(moves)
	_how_to_play.get_node("Body").text = "[b]Controls[/b]\n%s   Move\nMouse   Aim\n%s   Melee      %s   Ranged\n%s   Lantern Pulse      %s   Interact\n%s   Continue dialogue      Esc   Pause\n%s   Potion book      %s   Drink      %s   Throw\n\nKeys can be changed in Settings." % [
		move_text,
		k.call("melee_attack"), k.call("ranged_attack"), k.call("lantern_pulse"), k.call("interact"),
		k.call("dialogue_continue"), k.call("potion_book"), k.call("drink_potion"), k.call("throw_potion")]
