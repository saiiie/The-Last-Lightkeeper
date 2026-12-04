extends CanvasLayer

signal toggle_requested

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const BOOK := preload("res://assets/alchemy/Field-Journal.png")
const BOOK_ICON := preload("res://assets/alchemy/Field-Journal-Icon.png")
const HERB := preload("res://assets/alchemy/Herb.png")
const SHARD := preload("res://assets/pickups/Light-Shard.png")
const INK := Color("#30251e")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")

var _player
var _recipe := 0
var _overlay := ColorRect.new()
var _button := Button.new()
var _quick_info := Label.new()
var _counts := Label.new()
var _stock := Label.new()
var _details := Label.new()
var _mix := Button.new()
var _equip := Button.new()
var _choices: Array[Button] = []
var _slot := Panel.new()
var _slot_icon := TextureRect.new()
var _slot_count := Label.new()
var _shown_kind := -1
var _toast_tween: Tween
var _selector := HBoxContainer.new()
var _controls_hint: Label
var _key_badges := {}
var _open_sound: AudioStreamPlayer
var _close_sound: AudioStreamPlayer
var _mix_sound: AudioStreamPlayer
var _mix_fail_sound: AudioStreamPlayer


func _ready() -> void:
	add_to_group(GameSettings.KEY_HINTS_GROUP)
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Book-Open.wav"), -6.0)
	_close_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Book-Close.wav"), -6.0)
	_mix_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Potion-Mix.wav"), -5.0)
	_mix_fail_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Potion-Mix-Fail.wav"), -8.0)
	_button.icon = BOOK_ICON
	_button.expand_icon = true
	_button.tooltip_text = "Potion Book (B)"
	_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button.focus_mode = Control.FOCUS_NONE
	# Sits in the bottom-right hotbar, left of the potion slot and the HUD's Pulse / Shot slots.
	_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -264.0
	_button.offset_right = -212.0
	_button.offset_top = -76.0
	_button.offset_bottom = -24.0
	_button.pressed.connect(toggle_requested.emit)
	add_child(_button)
	var key := Label.new()
	key.text = "B"
	key.position = Vector2(-6, -8)
	key.add_theme_font_size_override("font_size", 11)
	key.add_theme_stylebox_override("normal", _key_badge())
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.add_child(key)
	_quick_info.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_quick_info.offset_left = -520.0
	_quick_info.offset_right = -24.0
	_quick_info.offset_top = -136.0
	_quick_info.offset_bottom = -116.0
	_quick_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quick_info.add_theme_font_size_override("font_size", 13)
	_quick_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_quick_info.add_theme_constant_override("shadow_outline_size", 2)
	_quick_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quick_info)
	_build_potion_slot()

	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.035, 0.052, 0.08, 0.82)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var parchment := TextureRect.new()
	parchment.custom_minimum_size = Vector2(860, 525)
	parchment.texture = BOOK
	parchment.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parchment.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	center.add_child(parchment)

	var left := _add_page(parchment, Vector2(89, 68), Vector2(310, 386))
	var right := _add_page(parchment, Vector2(461, 68), Vector2(306, 386))
	_add_label(left, "Inventory", 28)
	var ingredients := HBoxContainer.new()
	left.add_child(ingredients)
	for art: Texture2D in [HERB, SHARD]:
		var ingredient := TextureRect.new()
		ingredient.texture = art
		ingredient.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ingredient.custom_minimum_size = Vector2(31, 31)
		ingredient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ingredient.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ingredients.add_child(ingredient)
	ingredients.add_child(_counts)
	_tint(_counts)
	_add_label(left, "Bottles", 22)
	left.add_child(_stock)
	_tint(_stock)
	_controls_hint = _add_label(left, "1-4 / Wheel  Switch    %s  Drink    %s  Aim\nLeft click to land a potion" % [
		GameSettings.key_name("drink_potion"), GameSettings.key_name("throw_potion")], 17)

	_add_label(right, "Recipes", 28)
	for index in RECIPES.RECIPES.size():
		var option := Button.new()
		option.text = RECIPES.RECIPES[index].name
		option.icon = RECIPES.RECIPES[index].icon
		option.toggle_mode = true
		option.pressed.connect(_select.bind(index))
		right.add_child(option)
		_choices.append(option)
	right.add_child(_details)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.x = 282.0
	_tint(_details)
	var actions := HBoxContainer.new()
	right.add_child(actions)
	_mix.text = "Mix"
	_equip.text = "Equip"
	_mix.pressed.connect(_mix_selected)
	_mix.gui_input.connect(_on_mix_gui_input)
	_equip.pressed.connect(_equip_selected)
	actions.add_child(_mix)
	actions.add_child(_equip)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(742, 24)
	close.pressed.connect(toggle_requested.emit)
	parchment.add_child(close)
	_overlay.hide()
	hide()
	refresh_key_hints()


## Hotbar slot showing the equipped potion; sits between the book and Pulse.
func _build_potion_slot() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.07, 0.10, 0.13, 0.82)
	frame.border_color = Color(0.60, 0.47, 0.29, 0.85)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(3)
	_slot.add_theme_stylebox_override("panel", frame)
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_slot.offset_left = -204.0
	_slot.offset_right = -152.0
	_slot.offset_top = -76.0
	_slot.offset_bottom = -24.0
	add_child(_slot)
	_slot_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_slot_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_slot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_slot_icon)
	_slot_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	_slot_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slot_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_slot_count.add_theme_font_size_override("font_size", 13)
	_slot_count.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_slot_count.add_theme_constant_override("shadow_outline_size", 3)
	_slot_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_slot_count)
	# Two action badges: the drink key (top-left) and the throw key (bottom-left).
	for hint in [["drink_potion", "Drink", Vector2(-6, -8)], ["throw_potion", "Throw", Vector2(-6, 42)]]:
		var key := Label.new()
		_key_badges[hint[0]] = key
		key.tooltip_text = hint[1]
		key.position = hint[2]
		key.add_theme_font_size_override("font_size", 11)
		key.add_theme_stylebox_override("normal", _key_badge())
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slot.add_child(key)
	# Selector strip: the four bottles with their 1–4 keys, above the slot.
	_selector.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_selector.offset_left = -240.0
	_selector.offset_right = -116.0
	_selector.offset_top = -112.0
	_selector.offset_bottom = -84.0
	_selector.alignment = BoxContainer.ALIGNMENT_CENTER
	_selector.add_theme_constant_override("separation", 4)
	_selector.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_selector)
	for index in RECIPES.RECIPES.size():
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(28, 28)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = RECIPES.RECIPES[index].icon
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_child(icon)
		var number := Label.new()
		number.text = str(index + 1)
		number.position = Vector2(3, 12)
		number.add_theme_font_size_override("font_size", 10)
		number.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		number.add_theme_constant_override("shadow_outline_size", 3)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_child(number)
		_selector.add_child(pip)


func _pip_style(active: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.10, 0.13, 0.85 if active else 0.55)
	box.border_color = Color(1.0, 0.82, 0.45) if active else Color(0.60, 0.47, 0.29, 0.5)
	box.set_border_width_all(2 if active else 1)
	box.set_corner_radius_all(2)
	return box


func _show_toast(text: String) -> void:
	_quick_info.text = text
	_quick_info.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_quick_info, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(_show_hint)


## Resting state of the caption: empty between toasts.
func _show_hint() -> void:
	if _toast_tween:
		_toast_tween.kill()
	_quick_info.text = ""
	_quick_info.modulate.a = 0.6


func _key_badge() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.06, 0.08, 0.92)
	box.border_color = Color(0.60, 0.47, 0.29, 0.85)
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	return box


func bind_player(player) -> void:
	if is_instance_valid(_player):
		_player.alchemy.changed.disconnect(_refresh)
		_player.shards_changed.disconnect(_on_shards_changed)
	_player = player
	_recipe = 0
	_player.alchemy.changed.connect(_refresh)
	_player.shards_changed.connect(_on_shards_changed)
	_refresh()


func is_open() -> bool:
	return _overlay.visible


func set_open(open: bool) -> void:
	if open != _overlay.visible:
		(_open_sound if open else _close_sound).play()
	_overlay.visible = open
	if open:
		_refresh()
		_choices[_recipe].grab_focus()
	else:
		_button.release_focus()


func _input(event: InputEvent) -> void:
	if _overlay.visible and not event.is_echo():
		if event.is_action_pressed("potion_book") or event.is_action_pressed("pause_game"):
			get_viewport().set_input_as_handled()
			toggle_requested.emit()


func _add_page(parent: Control, at: Vector2, extent: Vector2) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.position = at
	page.size = extent
	page.add_theme_constant_override("separation", 6)
	parent.add_child(page)
	return page


func _add_label(parent: Control, title: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", font_size)
	_tint(label)
	parent.add_child(label)
	return label


func _tint(label: Label) -> void:
	label.add_theme_color_override("font_color", INK)


func _select(kind: int) -> void:
	_recipe = kind
	_refresh()


func _on_shards_changed(_count: int) -> void:
	_refresh()


func _mix_selected() -> void:
	if _player.alchemy.mix(_recipe):
		_mix_sound.play()
	else:
		_mix_fail_sound.play()


func _equip_selected() -> void:
	_player.alchemy.equip(_recipe)


func _refresh() -> void:
	if not is_instance_valid(_player):
		return
	var alchemy = _player.alchemy
	var recipe: Dictionary = RECIPES.RECIPES[_recipe]
	_counts.text = "%d herbs  /  %d shards" % [alchemy.herbs, _player.shards]
	var lines := PackedStringArray()
	for index in RECIPES.RECIPES.size():
		var name: String = RECIPES.RECIPES[index].name
		lines.append("%s  ×%d%s" % [name, alchemy.stock[index],
			"  (equipped)" if index == alchemy.equipped else ""])
		_choices[index].set_pressed_no_signal(index == _recipe)
		_choices[index].disabled = not alchemy.knows_recipe(index)
	_stock.text = "\n".join(lines)
	_details.text = "%d herb%s · %d shard%s\nDrink: %s\nThrow: %s" % [
		recipe.herbs, "" if recipe.herbs == 1 else "s", recipe.shards,
		"" if recipe.shards == 1 else "s", recipe.drink, recipe.throw]
	_mix.disabled = not alchemy.can_mix(_recipe)
	_equip.disabled = alchemy.stock[_recipe] == 0 or alchemy.equipped == _recipe

	var equipped: Dictionary = RECIPES.RECIPES[alchemy.equipped]
	var have: int = alchemy.stock[alchemy.equipped]
	_slot_icon.texture = equipped.icon
	_slot_count.text = "×%d" % have
	_slot.tooltip_text = equipped.name
	for index in _selector.get_child_count():
		var pip: Panel = _selector.get_child(index)
		var active: bool = index == alchemy.equipped
		pip.visible = alchemy.knows_recipe(index)
		pip.add_theme_stylebox_override("panel", _pip_style(active))
		pip.modulate.a = 1.0 if active or alchemy.stock[index] > 0 else 0.45
	_slot_icon.modulate = Color(1, 1, 1, 1.0 if have > 0 else 0.35)
	_slot_count.modulate = Color(1, 1, 1) if have > 0 else Color(1, 0.55, 0.5)
	if alchemy.aiming:
		if _toast_tween:
			_toast_tween.kill()
		_quick_info.modulate.a = 1.0
		_quick_info.text = "Left click to throw  ·  Right click to cancel"
	elif _shown_kind != alchemy.equipped:
		if _shown_kind >= 0:
			_show_toast("%s ×%d" % [equipped.name, have])
			_slot.modulate = Color(1.6, 1.6, 1.4)
			create_tween().tween_property(_slot, "modulate", Color.WHITE, 0.25)
		else:
			_show_hint()
	elif _quick_info.text.begins_with("Left click"):
		_show_hint()
	_shown_kind = alchemy.equipped


## The Mix button greys out when Aren lacks herbs or shards; pressing it anyway gets a soft "no".
func _on_mix_gui_input(event: InputEvent) -> void:
	if not _mix.disabled:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		_mix_fail_sound.play()


## Called through GameSettings.KEY_HINTS_GROUP whenever a key is rebound.
func refresh_key_hints() -> void:
	_controls_hint.text = "1-4 / Wheel  Switch    %s  Drink    %s  Aim\nLeft click to land a potion" % [
		GameSettings.key_name("drink_potion"), GameSettings.key_name("throw_potion")]
	for action: String in _key_badges:
		_key_badges[action].text = GameSettings.key_name(action)
