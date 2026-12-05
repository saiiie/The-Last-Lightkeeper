extends CanvasLayer

const GATE := preload("res://assets/ui/weathered-arch/Weathered-Arch-Frame.png")
const JOURNAL_PANEL := preload("res://assets/ui/mossbound-journal/Mossbound-Journal-Panel.png")
const JOURNAL_TAG := preload("res://assets/ui/mossbound-journal/Mossbound-Journal-Close-Tag.png")

signal start_requested
signal vaela_preview_requested
signal village_preview_requested
signal forest_preview_requested
signal ruins_preview_requested
signal quit_requested

@onready var _card: PanelContainer = $Backdrop/Center/Card
@onready var _menu: VBoxContainer = $Backdrop/Center/Card/Menu
@onready var _intro: VBoxContainer = $Backdrop/Center/Card/Intro
@onready var _story: VBoxContainer = $Backdrop/Center/Card/Story
@onready var _how_to_play: VBoxContainer = $Backdrop/Center/Card/HowToPlay
@onready var _settings: VBoxContainer = $Backdrop/Center/Card/Settings
var _settings_rows: SettingsRows


func _ready() -> void:
	$Backdrop/Center/Card/Menu/Play.pressed.connect(_show_intro)
	$Backdrop/Center/Card/Menu/TestVaela.pressed.connect(_begin_vaela_preview)
	$Backdrop/Center/Card/Menu/VillagePreview.pressed.connect(_begin_village_preview)
	$Backdrop/Center/Card/Menu/ForestPreview.pressed.connect(_begin_forest_preview)
	$Backdrop/Center/Card/Menu/RuinsPreview.pressed.connect(_begin_ruins_preview)
	$Backdrop/Center/Card/Menu/Story.pressed.connect(_show_reading_page.bind(_story))
	$Backdrop/Center/Card/Menu/HowToPlay.pressed.connect(_show_reading_page.bind(_how_to_play))
	$Backdrop/Center/Card/Menu/Settings.pressed.connect(_show_settings)
	$Backdrop/Center/Card/Menu/Quit.pressed.connect(quit_requested.emit)
	$Backdrop/Center/Card/Intro/Actions/Begin.pressed.connect(_begin)
	$Backdrop/Center/Card/Intro/Actions/Back.pressed.connect(show_menu)
	_configure_reading_page(_story)
	_configure_reading_page(_how_to_play)
	_configure_settings_page()
	show_menu()


func show_menu() -> void:
	show()
	_intro.hide()
	_story.hide()
	_how_to_play.hide()
	_settings.hide()
	_menu.show()
	var gate := StyleBoxTexture.new()
	gate.texture = GATE
	gate.content_margin_left = 135
	gate.content_margin_right = 135
	gate.content_margin_top = 65
	gate.content_margin_bottom = 67
	_card.add_theme_stylebox_override("panel", gate)
	$Backdrop/Center/Card/Menu/Play.grab_focus()


func _show_intro() -> void:
	_menu.hide()
	_card.add_theme_stylebox_override("panel", preload("res://scenes/ui/slate_frame.tres"))
	_intro.show()
	$Backdrop/Center/Card/Intro/Actions/Begin.grab_focus()


func _show_reading_page(page: VBoxContainer) -> void:
	_show_journal(page)
	var body: RichTextLabel = page.get_node("Body")
	body.scroll_to_line(0)
	body.grab_focus()


func _show_journal(page: VBoxContainer) -> void:
	_menu.hide()
	page.show()
	var paper := StyleBoxTexture.new()
	paper.texture = JOURNAL_PANEL
	paper.content_margin_left = 144
	paper.content_margin_right = 72
	paper.content_margin_top = 51
	paper.content_margin_bottom = 64
	_card.add_theme_stylebox_override("panel", paper)


func _configure_reading_page(page: VBoxContainer) -> void:
	_style_page_header(page)
	var body: RichTextLabel = page.get_node("Body")
	_style_body(body)


func _style_page_header(page: VBoxContainer) -> void:
	var close: Button = page.get_node("Title/CloseTag")
	close.pressed.connect(show_menu)
	close.add_theme_color_override("font_color", Color("#ddd0b4"))
	close.add_theme_color_override("font_focus_color", Color("#f0e1c2"))
	page.get_node("Title").add_theme_color_override("font_color", Color("#cbb18a"))
	var normal := StyleBoxTexture.new()
	normal.texture = JOURNAL_TAG
	normal.region_rect = Rect2(323, 109, 376, 1328)
	close.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(1.12, 1.12, 1.10)
	close.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxTexture
	pressed.modulate_color = Color(0.74, 0.78, 0.82)
	close.add_theme_stylebox_override("pressed", pressed)


func _style_body(body: RichTextLabel) -> void:
	body.add_theme_color_override("default_color", Color("#e4ddce"))
	var text_inset := StyleBoxEmpty.new()
	text_inset.content_margin_left = 26
	text_inset.content_margin_top = 8
	text_inset.content_margin_right = 24
	body.add_theme_stylebox_override("normal", text_inset)
	var scroll := body.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#262f39")
	track.content_margin_left = 3
	track.content_margin_right = 3
	track.set_corner_radius_all(3)
	var thumb := track.duplicate() as StyleBoxFlat
	thumb.bg_color = Color("#92846a")
	scroll.add_theme_stylebox_override("scroll", track)
	scroll.add_theme_stylebox_override("scroll_focus", track)
	scroll.add_theme_stylebox_override("grabber", thumb)
	scroll.add_theme_stylebox_override("grabber_highlight", thumb)
	scroll.add_theme_stylebox_override("grabber_pressed", thumb)


func _unhandled_input(event: InputEvent) -> void:
	if _settings_rows.is_capturing():
		return
	if visible and (_story.visible or _how_to_play.visible or _settings.visible) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		show_menu()


func _begin() -> void:
	hide()
	start_requested.emit()


func _begin_vaela_preview() -> void:
	hide()
	vaela_preview_requested.emit()


func _begin_village_preview() -> void:
	hide()
	village_preview_requested.emit()


func _begin_forest_preview() -> void:
	hide()
	forest_preview_requested.emit()


func _begin_ruins_preview() -> void:
	hide()
	ruins_preview_requested.emit()


func _show_settings() -> void:
	_show_journal(_settings)
	_settings_rows.first_control.grab_focus()


func _configure_settings_page() -> void:
	_style_page_header(_settings)
	_settings_rows = SettingsRows.new(SettingsRows.wrap_in_scroll(_settings.get_node("Rows")))
	add_child(_settings_rows)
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
