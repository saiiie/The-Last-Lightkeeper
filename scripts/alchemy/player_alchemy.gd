extends Node

signal changed

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const THROWN_POTION := preload("res://scripts/alchemy/thrown_potion.gd")

var herbs := 0
var stock := [0, 0, 0, 0]
var equipped := RECIPES.Kind.MEND
var aiming := false
var book_unlocked := true
var _unlocked := [true, true, true, true]
var _windup := 0.0
var _destination := Vector2.ZERO
var _thrown_kind := -1
var _speed_time := 0.0
var _guard_time := 0.0
var _lantern_boost := false

@onready var _player = get_parent()


func add_herbs(amount: int) -> void:
	if amount > 0:
		herbs += amount
		changed.emit()


func can_mix(kind: int) -> bool:
	var recipe: Dictionary = RECIPES.RECIPES[kind]
	return knows_recipe(kind) and herbs >= recipe.herbs and _player.shards >= recipe.shards


func knows_recipe(kind: int) -> bool:
	return book_unlocked and _unlocked[kind]


func start_story() -> void:
	book_unlocked = false
	_unlocked = [false, false, false, false]
	changed.emit()


func learn_recipe(kind: int) -> void:
	book_unlocked = true
	_unlocked[kind] = true
	changed.emit()


func carry_state() -> Dictionary:
	return {
		"herbs": herbs, "stock": stock.duplicate(), "equipped": equipped,
		"book": book_unlocked, "recipes": _unlocked.duplicate(),
	}


func restore_state(state: Dictionary) -> void:
	herbs = state.herbs
	stock = state.stock.duplicate()
	equipped = state.equipped
	book_unlocked = state.book
	_unlocked = state.recipes.duplicate()
	changed.emit()


func mix(kind: int) -> bool:
	if not can_mix(kind):
		return false
	var recipe: Dictionary = RECIPES.RECIPES[kind]
	herbs -= recipe.herbs
	stock[kind] += 1
	_player.spend_shards(recipe.shards)
	changed.emit()
	return true


func equip(kind: int) -> void:
	equipped = kind
	aiming = false
	changed.emit()


func tick(delta: float) -> void:
	_speed_time = maxf(0.0, _speed_time - delta)
	_guard_time = maxf(0.0, _guard_time - delta)
	if _windup <= 0.0:
		return
	_windup = maxf(0.0, _windup - delta)
	if _windup == 0.0 and _player.current_health > 0:
		_release()


func handle_controls(cursor: Vector2) -> bool:
	if _windup > 0.0:
		return true
	if Input.is_action_just_pressed("throw_potion"):
		aiming = not aiming and stock[equipped] > 0
		if aiming:
			_player.show_potion_pose("Throw", cursor, equipped, true)
		else:
			_player.reset_potion_pose()
		changed.emit()
		return true
	if aiming:
		_player.show_potion_pose("Throw", cursor, equipped, true)
		if Input.is_action_just_pressed("melee_attack"):
			_begin_throw(cursor)
		elif Input.is_action_just_pressed("ranged_attack"):
			cancel_aim()
		return true
	if Input.is_action_just_pressed("drink_potion"):
		return drink(cursor)
	return false


func cancel_aim() -> void:
	if aiming:
		aiming = false
		_player.reset_potion_pose()
		changed.emit()


func drink(cursor: Vector2) -> bool:
	if stock[equipped] <= 0:
		return false
	match equipped:
		RECIPES.Kind.MEND:
			if not _player.heal(35):
				return false
		RECIPES.Kind.LANTERN:
			_lantern_boost = true
		RECIPES.Kind.BRAMBLE:
			_guard_time = 7.0
		RECIPES.Kind.SPEED:
			_speed_time = 5.0
	_player.show_potion_pose("Drink", cursor, equipped)
	stock[equipped] -= 1
	changed.emit()
	return true


func _begin_throw(cursor: Vector2) -> void:
	aiming = false
	if stock[equipped] <= 0:
		_player.reset_potion_pose()
		changed.emit()
		return
	_destination = cursor
	_thrown_kind = equipped
	stock[equipped] -= 1
	_windup = 0.20
	_player.show_potion_pose("Throw", cursor, _thrown_kind)
	changed.emit()


func _release() -> void:
	var from: Vector2 = _player.global_position
	var landing := _destination
	if not from.is_equal_approx(landing):
		var query := PhysicsRayQueryParameters2D.create(from, landing, 1, [_player.get_rid()])
		var hit: Dictionary = _player.get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			landing = hit.position - from.direction_to(hit.position) * 2.0
	var bottle := THROWN_POTION.new()
	_player.get_parent().add_child(bottle)
	bottle.launch(_thrown_kind, from, landing, _player)
	_thrown_kind = -1


func speed_multiplier() -> float:
	return 1.4 if _speed_time > 0.0 else 1.0


func reduce_damage(amount: int) -> int:
	return maxi(1, roundi(amount * 0.7)) if _guard_time > 0.0 else amount


func consume_light_shot_bonus() -> int:
	if not _lantern_boost:
		return 0
	_lantern_boost = false
	return 8
