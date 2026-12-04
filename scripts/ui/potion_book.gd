extends CanvasLayer

signal toggle_requested

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const BOOK := preload("res://assets/alchemy/Field-Journal.png")
const BOOK_ICON := preload("res://assets/alchemy/Field-Journal-Icon.png")
const HERB := preload("res://assets/alchemy/Herb.png")
const SHARD := preload("res://assets/pickups/Light-Shard.png")
const BREW_PLAQUE := preload("res://assets/alchemy/book-ui/Brew-Plaque.png")
const EQUIP_PLAQUE := preload("res://assets/alchemy/book-ui/Equip-Plaque.png")
const PARCHMENT_SLOT := preload("res://assets/alchemy/book-ui/Parchment-Slot.png")
const SMOKE := preload("res://assets/alchemy/book-ui/Brew-Smoke.png")
const INK := Color("#30251e")
const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")

var _player
var _recipe := 0
var _overlay := ColorRect.new()
var _button := Button.new()
var _quick_info := Label.new()
var _inventory_slots: Array[Button] = []
var _inventory_counts: Array[Label] = []
var _inspected := 0
var _item_description: Label
var _brew_panel := CenterContainer.new()
var _brew_bottle := TextureRect.new()
var _brew_smoke := TextureRect.new()
var _brew_caption := Label.new()
var _brew_tween: Tween
var _brew_done_sound: AudioStreamPlayer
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
	_brew_done_sound = SOUND_EFFECT.ui_player(self, preload("res://assets/audio/ui/Potion-Brew-Done.wav"), -5.0)
	_apply_skin(_button, EQUIP_PLAQUE)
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
	_build_inventory(left)
	_add_label(left, "Controls", 17)
	_controls_hint = _add_label(left, "", 13)

	_add_label(right, "Recipes", 28)
	for index in RECIPES.RECIPES.size():
		var option := Button.new()
		option.text = RECIPES.RECIPES[index].name
		option.icon = RECIPES.RECIPES[index].icon
		option.toggle_mode = true
		_apply_skin(option, PARCHMENT_SLOT)
		option.add_theme_stylebox_override("pressed", _texture_style(EQUIP_PLAQUE))
		option.add_theme_color_override("font_pressed_color", Color("#fff0d4"))
		option.custom_minimum_size.y = 40
		option.pressed.connect(_select.bind(index))
		right.add_child(option)
		_choices.append(option)
	right.add_child(_details)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.x = 282.0
	_tint(_details)
	var actions := HBoxContainer.new()
	right.add_child(actions)
	_mix.text = "Brew"
	_equip.text = "Equip"
	_apply_skin(_mix, BREW_PLAQUE)
	_apply_skin(_equip, EQUIP_PLAQUE)
	for button: Button in [_mix, _equip]:
		button.custom_minimum_size = Vector2(112, 39)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mix.pressed.connect(_mix_selected)
	_mix.gui_input.connect(_on_mix_gui_input)
	_equip.pressed.connect(_equip_selected)
	actions.add_child(_mix)
	actions.add_child(_equip)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "Close Potion Book"
	close.custom_minimum_size = Vector2(36, 31)
	_apply_skin(close, EQUIP_PLAQUE)
	close.position = Vector2(742, 24)
	close.pressed.connect(toggle_requested.emit)
	parchment.add_child(close)
	_build_brewing_overlay()
	_overlay.hide()
	hide()
	refresh_key_hints()


## Hotbar slot showing the equipped potion; sits between the book and Pulse.
func _build_potion_slot() -> void:
	var frame := _texture_style(EQUIP_PLAQUE)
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
		number.position = Vector2(-2, -4)
		number.add_theme_stylebox_override("normal", _key_badge())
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
	_cancel_brew()
	if is_instance_valid(_player):
		_player.alchemy.changed.disconnect(_refresh)
		_player.shards_changed.disconnect(_on_shards_changed)
	_player = player
	_recipe = 0
	_inspected = 0
	_player.alchemy.changed.connect(_refresh)
	_player.shards_changed.connect(_on_shards_changed)
	_refresh()


func is_open() -> bool:
	return _overlay.visible


func set_open(open: bool) -> void:
	if not open:
		_cancel_brew()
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


func _build_inventory(page: Control) -> void:
	var grid := GridContainer.new()
	grid.name = "InventoryGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	page.add_child(grid)
	for index in range(9):
		var slot := Button.new()
		slot.custom_minimum_size.y = 50
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_skin(slot, PARCHMENT_SLOT)
		grid.add_child(slot)
		if index >= 6:
			slot.disabled = true
			slot.focus_mode = Control.FOCUS_NONE
			continue
		_inventory_slots.append(slot)
		slot.toggle_mode = true
		slot.pressed.connect(_inspect_item.bind(index))
		slot.add_theme_stylebox_override("pressed", _texture_style(BREW_PLAQUE))
		var art: Texture2D = HERB if index == 4 else SHARD
		if index < 4:
			art = RECIPES.RECIPES[index].icon
		var icon := TextureRect.new()
		icon.texture = art
		_configure_icon(icon)
		slot.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		if index < 4:
			var badge := Label.new()
			badge.text = str(index + 1)
			badge.position = Vector2(6, 4)
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_stylebox_override("normal", _key_badge())
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(badge)
		var count := _add_label(slot, "", 14)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		_inventory_counts.append(count)
	_item_description = _add_label(page, "", 15)
	_item_description.custom_minimum_size.y = 46
	_item_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _inspect_item(index: int) -> void:
	_inspected = index
	_refresh_inventory()


func _refresh_inventory() -> void:
	var alchemy = _player.alchemy
	for index in _inventory_slots.size():
		var potion := index < 4
		var item_name: String = RECIPES.RECIPES[index].name if potion else ("Herbs" if index == 4 else "Light Shards")
		var count: int = alchemy.stock[index] if potion else (alchemy.herbs if index == 4 else _player.shards)
		_inventory_counts[index].text = "×%d" % count
		_inventory_slots[index].set_pressed_no_signal(index == _inspected)
		_inventory_slots[index].tooltip_text = item_name
		if index != _inspected:
			continue
		var description := "Used to brew potions." if index == 4 else "Used to brew certain potions."
		if potion:
			description = RECIPES.RECIPES[index].drink if alchemy.knows_recipe(index) else "Recipe undiscovered."
			if index == alchemy.equipped:
				item_name += "  ·  Equipped"
		_item_description.text = "%s\n%s" % [item_name, description]


func _texture_style(texture: Texture2D, tint := Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.modulate_color = tint
	return style


func _apply_skin(button: Button, texture: Texture2D) -> void:
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_stylebox_override("normal", _texture_style(texture))
	button.add_theme_stylebox_override("hover", _texture_style(texture, Color(1.12, 1.10, 1.04)))
	button.add_theme_stylebox_override("pressed", _texture_style(texture, Color(0.84, 0.81, 0.77)))
	button.add_theme_stylebox_override("disabled", _texture_style(texture, Color(0.84, 0.81, 0.77, 0.64)))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("#d89944")
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	var ink := Color("#fff0d4") if texture == EQUIP_PLAQUE else INK
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color, ink)
	button.add_theme_color_override("font_disabled_color", ink.darkened(0.16))


func _configure_icon(icon: TextureRect) -> void:
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_brewing_overlay() -> void:
	_overlay.add_child(_brew_panel)
	_brew_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Panel.new()
	card.custom_minimum_size = Vector2(210, 148)
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.add_theme_stylebox_override("panel", _texture_style(EQUIP_PLAQUE))
	_brew_panel.add_child(card)
	for image in [_brew_bottle, _brew_smoke]:
		_configure_icon(image)
		image.position = Vector2(69, 22)
		image.size = Vector2(72, 72)
		image.pivot_offset = Vector2(36, 36)
		card.add_child(image)
	_brew_smoke.texture = SMOKE
	_brew_caption.position = Vector2(0, 101)
	_brew_caption.size.x = 210
	_brew_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brew_caption.add_theme_color_override("font_color", Color("#fff0d4"))
	card.add_child(_brew_caption)
	_brew_panel.hide()


func _on_shards_changed(_count: int) -> void:
	_refresh()


func _mix_selected() -> void:
	if is_brewing():
		return
	if not _player.alchemy.can_mix(_recipe):
		_mix_fail_sound.play()
		return
	var kind := _recipe
	_brew_bottle.texture = RECIPES.RECIPES[kind].icon
	_brew_bottle.rotation = 0.0
	_brew_bottle.show()
	_brew_smoke.modulate.a = 0.0
	_brew_smoke.scale = Vector2.ONE * 0.55
	_brew_caption.text = "Brewing…"
	_brew_panel.show()
	_mix_sound.play()
	_brew_tween = create_tween()
	for step in range(12):
		_brew_tween.tween_property(_brew_bottle, "rotation", 0.15 if step % 2 == 0 else -0.15, 0.132)
	_brew_tween.tween_callback(_finish_brew.bind(kind))
	_brew_tween.tween_property(_brew_smoke, "scale", Vector2.ONE * 1.45, 0.36)
	_brew_tween.parallel().tween_property(_brew_smoke, "modulate:a", 0.0, 0.58)
	_brew_tween.tween_interval(0.35)
	_brew_tween.tween_callback(_end_brew)
	_refresh()


func _finish_brew(kind: int) -> void:
	_brew_bottle.hide()
	_brew_smoke.modulate.a = 1.0
	if _player.alchemy.mix(kind):
		_brew_caption.text = "Potion ready"
		_brew_done_sound.play()
	else:
		_brew_caption.text = "Missing ingredients"
		_mix_fail_sound.play()


func _end_brew() -> void:
	_brew_tween = null
	_brew_panel.hide()
	_refresh()


func is_brewing() -> bool:
	return _brew_tween != null


func _cancel_brew() -> void:
	if is_brewing():
		_brew_tween.kill()
		_brew_tween = null
	_brew_panel.hide()


func _equip_selected() -> void:
	_player.alchemy.equip(_recipe)


func _refresh() -> void:
	if not is_instance_valid(_player):
		return
	var alchemy = _player.alchemy
	var recipe: Dictionary = RECIPES.RECIPES[_recipe]
	for index in RECIPES.RECIPES.size():
		_choices[index].set_pressed_no_signal(index == _recipe)
		_choices[index].disabled = is_brewing() or not alchemy.knows_recipe(index)
	_refresh_inventory()
	_details.text = "%d herb%s · %d shard%s\nDrink: %s\nThrow: %s" % [
		recipe.herbs, "" if recipe.herbs == 1 else "s", recipe.shards,
		"" if recipe.shards == 1 else "s", recipe.drink, recipe.throw]
	_mix.disabled = is_brewing() or not alchemy.can_mix(_recipe)
	_equip.disabled = is_brewing() or alchemy.stock[_recipe] == 0 or alchemy.equipped == _recipe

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
	if not _mix.disabled or is_brewing():
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		_mix_fail_sound.play()


## Called through GameSettings.KEY_HINTS_GROUP whenever a key is rebound.
func refresh_key_hints() -> void:
	_controls_hint.text = "[1–4 / Wheel] Select     [%s] Drink\n[%s] Aim     [Left Click] Throw" % [
		GameSettings.key_name("drink_potion"), GameSettings.key_name("throw_potion")]
	for action: String in _key_badges:
		_key_badges[action].text = GameSettings.key_name(action)
