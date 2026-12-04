extends CanvasLayer

signal toggle_requested

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const BOOK := preload("res://assets/alchemy/Field-Journal.png")
const BOOK_ICON := preload("res://assets/alchemy/Field-Journal-Icon.png")
const HERB := preload("res://assets/alchemy/Herb.png")
const SHARD := preload("res://assets/pickups/Light-Shard.png")
const INK := Color("#30251e")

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


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_button.icon = BOOK_ICON
	_button.expand_icon = true
	_button.text = "B"
	_button.tooltip_text = "Potion Book"
	_button.position = Vector2(25, 88)
	_button.size = Vector2(67, 44)
	_button.pressed.connect(toggle_requested.emit)
	add_child(_button)
	_quick_info.position = Vector2(100, 94)
	_quick_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quick_info)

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
	_add_label(left, "F  Drink    G  Aim and throw\nLeft click to land a potion", 17)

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


func _add_label(parent: Control, title: String, font_size: int) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", font_size)
	_tint(label)
	parent.add_child(label)


func _tint(label: Label) -> void:
	label.add_theme_color_override("font_color", INK)


func _select(kind: int) -> void:
	_recipe = kind
	_refresh()


func _on_shards_changed(_count: int) -> void:
	_refresh()


func _mix_selected() -> void:
	_player.alchemy.mix(_recipe)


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
	if alchemy.aiming:
		_quick_info.text = "Left click to throw  ·  Right click to cancel"
	else:
		_quick_info.text = "%s ×%d  ·  F Drink  ·  G Aim" % [equipped.name, alchemy.stock[alchemy.equipped]]
