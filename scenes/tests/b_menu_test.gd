extends Node

@onready var menu = $MainMenu
@onready var card: PanelContainer = $MainMenu/Backdrop/Center/Card
var starts: Array[String] = []
var quits := 0


func _ready() -> void:
	menu.chapter_requested.connect(func(chapter: String): starts.append(chapter))
	if "--verify-b4" in OS.get_cmdline_user_args():
		menu.quit_requested.connect(func(): quits += 1)
		_verify.call_deferred()
	else:
		menu.quit_requested.connect(func(): get_tree().quit())


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not menu.visible:
		menu.show_menu()


func _verify() -> void:
	var menu_panel: Control = menu.get_node("Backdrop/Menu")
	var play: Button = menu_panel.get_node("Play")
	var story: Control = card.get_node("Story")
	var guide: Control = card.get_node("HowToPlay")
	var story_close: Button = story.get_node("Title/CloseTag")
	var passed := menu_panel.is_visible_in_tree() and play.has_focus()
	passed = passed and play.get_theme_font("font").resource_path.ends_with("Spectral-SemiBold.ttf")
	passed = passed and play.get_theme_stylebox("focus").texture.resource_path.ends_with("Carved-Plaque-Lit.png")
	passed = passed and menu.get_node("Backdrop").texture.resource_path.ends_with("Title-Forest.png")
	var motion: ShaderMaterial = menu.get_node("Backdrop").material
	passed = passed and motion.shader.resource_path.ends_with("title_backdrop_motion.gdshader")
	passed = passed and menu_panel.get_node("Title").text == "Lightkeeper"
	await get_tree().process_frame
	var original_flash_setting := GameSettings.reduce_flashing
	GameSettings.reduce_flashing = true
	menu._process(0.0)
	passed = passed and is_equal_approx(float(motion.get_shader_parameter("light_strength")), 0.3)
	GameSettings.reduce_flashing = original_flash_setting
	menu._process(0.0)
	passed = passed and get_viewport().get_visible_rect().encloses(play.get_global_rect())
	passed = passed and play.get_global_rect().position.x < get_viewport().get_visible_rect().size.x * 0.2
	passed = passed and play.get_theme_stylebox("normal").texture.resource_path.ends_with("Carved-Plaque-Idle.png")
	menu_panel.get_node("Story").pressed.emit()
	passed = passed and story.is_visible_in_tree() and not menu_panel.is_visible_in_tree()
	passed = passed and story.get_node("Body").text.contains("Elaris")
	passed = passed and card.get_theme_stylebox("panel").texture.resource_path.ends_with("Reading-Folio.png")
	passed = passed and story_close.get_theme_stylebox("normal") is StyleBoxEmpty
	passed = passed and story.get_node("Body").get_theme_font("normal_font").resource_path.ends_with("Spectral-Regular.ttf")
	passed = passed and story.get_node("Body").get_theme_stylebox("focus") is StyleBoxEmpty
	await get_tree().process_frame
	var viewport := get_viewport().get_visible_rect()
	passed = passed and viewport.encloses(card.get_global_rect()) and viewport.encloses(story_close.get_global_rect())
	passed = passed and story.get_node("Body").get_v_scroll_bar().visible
	story_close.pressed.emit()
	passed = passed and menu_panel.is_visible_in_tree() and not story.is_visible_in_tree()
	menu_panel.get_node("HowToPlay").pressed.emit()
	passed = passed and guide.is_visible_in_tree() and guide.get_node("Body").text.contains("WASD")
	passed = passed and card.get_theme_stylebox("panel").texture.resource_path.ends_with("Reading-Folio.png")
	passed = passed and guide.get_node("Body").get_theme_stylebox("focus") is StyleBoxEmpty
	guide.get_node("Title/CloseTag").pressed.emit()
	passed = passed and menu_panel.is_visible_in_tree() and play.has_focus() and starts.is_empty()
	menu_panel.get_node("Settings").pressed.emit()
	var settings: Control = card.get_node("Settings")
	var tabs: TabContainer = settings.get_children().filter(func(node: Node) -> bool:
		return node is TabContainer)[0]
	await get_tree().process_frame
	passed = passed and settings.is_visible_in_tree() and viewport.encloses(card.get_global_rect())
	passed = passed and card.get_theme_stylebox("panel").texture.resource_path.ends_with("Modal-Frame.png")
	passed = passed and tabs.get_tab_count() == 4 and tabs.get_tab_title(0) == "Audio"
	tabs.current_tab = 3
	passed = passed and tabs.get_current_tab_control().name == &"Controls"
	settings.get_node("Title/CloseTag").pressed.emit()
	var labels: Array[String] = []
	for child in menu_panel.get_children():
		if child is Button:
			labels.append(child.text)
	passed = passed and labels == ["Play", "Story", "Settings", "How to Play", "Exit"]
	play.pressed.emit()
	var chapter_map = menu.get_node("ChapterMap")
	passed = passed and chapter_map.is_visible_in_tree() and not menu_panel.is_visible_in_tree()
	passed = passed and chapter_map._markers[0].has_focus() and starts.is_empty()
	passed = passed and chapter_map.texture.resource_path.ends_with("Chapter-Map.png")
	chapter_map._back.pressed.emit()
	passed = passed and menu_panel.is_visible_in_tree() and play.has_focus()
	for index in chapter_map.CHAPTER_IDS.size():
		play.pressed.emit()
		var marker: TextureButton = chapter_map._markers[index]
		passed = passed and not marker.disabled and marker.texture_click_mask != null
		passed = passed and marker.get_child_count() == 0
		passed = passed and marker.texture_normal.resource_path.contains("Chapter-Medallion-")
		passed = passed and marker.texture_click_mask.get_bit(24, 24) and not marker.texture_click_mask.get_bit(0, 0)
		marker.pressed.emit()
		await get_tree().process_frame
		var chapter_label := "Chapter %d: %s" % [index + 1, chapter_map.CHAPTER_NAMES[index]]
		passed = passed and starts.size() == index and chapter_map._chapter_name.text == chapter_label
		var back_rect: Rect2 = chapter_map._back.get_global_rect()
		var enter_rect: Rect2 = chapter_map._enter.get_global_rect()
		passed = passed and back_rect.end.x < enter_rect.position.x and back_rect.position.y == enter_rect.position.y
		passed = passed and enter_rect.end.x > viewport.size.x * 0.9
		passed = passed and chapter_map._chapter_name.get_global_rect().position.x < viewport.size.x * 0.1
		chapter_map._enter.pressed.emit()
		passed = passed and starts.size() == index + 1 and starts.back() == chapter_map.CHAPTER_IDS[index]
		passed = passed and chapter_map.is_visible_in_tree()
		menu.show_menu()
	menu_panel.get_node("Exit").pressed.emit()
	passed = passed and quits == 1
	var pause := preload("res://scenes/ui/pause_overlay.tscn").instantiate()
	add_child(pause)
	pause.open()
	var actions := pause.get_node("Shade/Center/Card/Content/Actions")
	passed = passed and actions.get_node("Cancel").has_focus()
	pause._settings_button.pressed.emit()
	await get_tree().process_frame
	passed = passed and pause._settings.is_visible_in_tree() and pause._settings_rows._tabs.get_tab_count() == 4
	passed = passed and viewport.encloses(pause.get_node("Shade/Center/Card").get_global_rect())
	pause._show_content()
	passed = passed and actions.get_node("Cancel").has_focus()
	if passed:
		print("B4 menu checks passed")
	else:
		push_error("B4 menu navigation, text, or button wiring failed")
	get_tree().quit(0 if passed else 1)
