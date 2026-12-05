extends Node

## Headless chapter progression checks: run with `-- --verify-c2`.
## Starts from the map, clears the Village border and Forest, and enters the Ruins.

const ROUTE := preload("res://scripts/story/forest_route.gd")
const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const ENEMY_BASE := preload("res://scripts/enemies/enemy_base.gd")
const RUINS_SCRIPT := preload("res://scripts/story/ruins.gd")
## Which recipe each reward teaches, by reward index.
const TAUGHT := {1: RECIPES.Kind.LANTERN, 2: RECIPES.Kind.BRAMBLE, 3: RECIPES.Kind.SPEED}

@onready var main = $Main
var _failures := 0


func _ready() -> void:
	if "--verify-c2" in OS.get_cmdline_user_args():
		_verify.call_deferred()


func _verify() -> void:
	await _enter_forest_from_village()
	if _failures > 0:
		get_tree().quit(1)
		return
	await _frames(3)
	var forest = main.world
	_check(forest._stage == 0, "the Forest starts at the first clearing")
	_check_boundaries()
	await _check_retry(forest)
	forest = main.world
	for stage in forest.ENCOUNTERS.size():
		await _play_stage(forest, stage)
		if _failures > 0:
			break
	if _failures == 0:
		await _check_ruins(forest)
	if _failures == 0:
		print("C2 Forest progression checks passed")
	get_tree().quit(0 if _failures == 0 else 1)


func _enter_forest_from_village() -> void:
	main.menu.get_node("Backdrop/Menu/Play").pressed.emit()
	main.menu._chapter_map._enter.pressed.emit()
	for frame in 120:
		if main._transition._waiting_for_quote:
			main._transition._continue_button.pressed.emit()
			break
		await get_tree().process_frame
	await _finish_transition()
	var village = main.world
	_check(village.scene_file_path.ends_with("village.tscn"), "the first map point starts the Village")
	if _failures > 0:
		return
	_finish_dialogue(village)
	main.player.alchemy.learn_recipe(RECIPES.Kind.MEND)
	village._scarf_found = true
	village._leave_village()
	_finish_dialogue(village)
	var targets: Array[Node2D] = [village._border_enemies[0]]
	village._on_practice_bottle_landed(targets)
	_finish_dialogue(village)
	for enemy in village._border_enemies:
		enemy.take_damage(enemy.max_health)
	await _frames(3)
	main.player.take_damage(8)
	main.player.add_herbs(3)
	main.player.add_shards(2)
	var inventory: Dictionary = main._carry_inventory()
	village._leave_village()
	_finish_dialogue(village)
	await _frames(3)
	await _finish_transition()
	_check(main.world.scene_file_path.ends_with("forest.tscn") and not main.menu.visible,
		"the Village exit opens the Forest without returning to the chapter map")
	_check(main._carry_inventory() == inventory, "health and inventory cross the Village border")


## Falling in the first fight restarts the Forest with what Aren carried in.
func _check_retry(forest) -> void:
	var carried: Dictionary = main._chapter_inventory.duplicate(true)
	var forest_path: String = forest.scene_file_path
	await _enter_clearing(forest, 0)
	_check(forest._state == forest.StageState.FIGHTING, "entering a clearing starts the fight")
	main.player.take_damage(main.player.max_health)
	_check(main.defeat.visible, "defeat screen shows when Aren falls in the Forest")
	main.defeat.restart_requested.emit()
	await _frames(3)
	var retry = main.world
	_check(retry.scene_file_path == forest_path and retry._stage == 0, "retry reloads the Forest")
	_check(retry._stage == 0 and retry._state == retry.StageState.APPROACH, "retry starts at the first clearing")
	_check(_enemies(retry).is_empty(), "retry clears the old enemies")
	_check(main.player.current_health == carried.health, "retry restores Aren's health")
	_check(main.player.alchemy.carry_state() == carried.alchemy, "retry restores Aren's potions and recipes")


func _play_stage(forest, stage: int) -> void:
	var clearing: Rect2 = ROUTE.CLEARINGS[stage]
	var gate: StaticBody2D = forest._gate
	_check(_blocks(forest, gate.position.x), "stage %d: the gate holds Aren back before the fight" % stage)
	_check(gate.position.x > clearing.position.x, "stage %d: the gate lets Aren into the clearing" % stage)
	await _enter_clearing(forest, stage)
	_check(forest._state == forest.StageState.FIGHTING, "stage %d: the fight starts" % stage)
	_check(_blocks(forest, gate.position.x), "stage %d: the gate holds during the fight" % stage)
	var herbs: int = main.player.alchemy.herbs
	var shards: int = main.player.shards
	var pickups_before := _pickups(forest)
	for wave in forest.ENCOUNTERS[stage].size():
		var enemies := _enemies(forest)
		_check(enemies.size() == forest.ENCOUNTERS[stage][wave].size(),
			"stage %d wave %d: the expected enemies spawn" % [stage, wave])
		for enemy in enemies:
			enemy.take_damage(enemy.max_health)
		await _frames(3)
	var spot: Dictionary = forest._rewards[stage]
	_check(forest._state == forest.StageState.REWARD, "stage %d: clearing the woods reveals the reward" % stage)
	_check(spot.object.visible and spot in forest._spots, "stage %d: the reward can be used" % stage)
	_check(_pickups(forest) == pickups_before + 2, "stage %d: a herb and a shard drop" % stage)
	_check(gate.position.x > spot.object.position.x, "stage %d: the gate lets Aren reach the reward" % stage)
	if stage + 1 < forest.ENCOUNTERS.size():
		_check(gate.position.x < ROUTE.CLEARINGS[stage + 1].position.x,
			"stage %d: the gate keeps Aren out of the next clearing until the reward" % stage)
	if stage + 1 >= forest.ENCOUNTERS.size():
		return
	# Rewards are only usable once; a second press does nothing.
	spot.action.call()
	_finish_dialogue(forest)
	spot.action.call()
	_check(forest._stage == stage + 1, "stage %d: the reward advances the route once" % stage)
	await _frames(2)
	_check(gate.position.x > ROUTE.CLEARINGS[stage + 1].position.x, "stage %d: the gate opens to the next clearing" % stage)
	if TAUGHT.has(stage):
		_check(main.player.alchemy.knows_recipe(TAUGHT[stage]), "stage %d: the recipe is learned" % stage)
	_check(main.player.alchemy.herbs == herbs and main.player.shards == shards,
		"stage %d: pickups are not collected automatically" % stage)


## The last reward opens the Ruins; Aren's state comes with them.
func _check_ruins(forest) -> void:
	var player = main.player
	player.take_damage(7)
	player.add_shards(2)
	var expected := {"health": player.current_health, "shards": player.shards,
		"alchemy": player.alchemy.carry_state()}
	var exit: Dictionary = forest._rewards[forest.ENCOUNTERS.size() - 1]
	main.player.position = exit.object.position
	forest._physics_process(0.0)
	var interact := InputEventAction.new()
	interact.action = &"interact"
	interact.pressed = true
	forest._unhandled_input(interact)
	await _frames(2)
	_check(not main.player._controls_enabled, "Aren stands still while the Ruins door opens")
	_check(main.world == forest, "the Ruins wait for the door to open")
	var door_opened := false
	for i in 60 * 8:
		if main.world != forest:
			break
		door_opened = forest._landmarks.is_ruins_door_open()
		await get_tree().physics_frame
	_check(door_opened, "the Ruins door slides open")
	await _finish_transition()
	_check(main.world.get_script() == RUINS_SCRIPT, "the last reward opens the Ruins")
	_check(not main.menu.visible, "the Forest exit keeps the chapter map closed")
	if main.world.get_script() != RUINS_SCRIPT:
		return
	_check(main.world.dialogue.is_showing(), "the Ruins arrival dialogue plays")
	_finish_dialogue(main.world)
	_check(main._run_active and main.player._controls_enabled, "the Ruins are playable after the arrival dialogue")
	_check(main.player.current_health == expected.health, "health carries into the Ruins")
	_check(main.player.shards == expected.shards, "Light Shards carry into the Ruins")
	_check(main.player.alchemy.carry_state() == expected.alchemy, "potions and recipes carry into the Ruins")
	for kind in [RECIPES.Kind.MEND, RECIPES.Kind.LANTERN, RECIPES.Kind.BRAMBLE, RECIPES.Kind.SPEED]:
		_check(main.player.alchemy.knows_recipe(kind), "recipe %d is known in the Ruins" % kind)


func _enter_clearing(forest, stage: int) -> void:
	var x: float = ROUTE.CLEARINGS[stage].position.x + 20.0
	main.player.position = Vector2(x, ROUTE.trail_y(x))
	await _frames(3)


## True when Aren walking east from just before `x` is stopped.
func _blocks(forest, x: float) -> bool:
	var start := Vector2(x - 40.0, ROUTE.trail_y(x - 40.0))
	return main.player.test_move(Transform2D(0.0, start), Vector2(120.0, 0.0))


func _finish_dialogue(forest) -> void:
	var guard := 0
	while forest.dialogue.is_showing() and guard < 20:
		forest.dialogue._advance(true)
		guard += 1


func _enemies(forest) -> Array:
	return forest.get_children().filter(func(child: Node) -> bool:
		return child is ENEMY_BASE and child.current_health > 0)


func _pickups(forest) -> int:
	return forest.get_children().filter(func(child: Node) -> bool:
		return child.scene_file_path.contains("pickups")).size()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _finish_transition() -> void:
	for frame in 120:
		if not main._transition.visible:
			return
		await get_tree().process_frame
	_check(false, "the chapter transition finishes")


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failures += 1
		push_error("C2 check failed: " + description)


## Aren cannot walk off either end of the route.
func _check_boundaries() -> void:
	for end in [[ROUTE.BOUNDS.position.x + 30.0, -120.0, "west"], [ROUTE.BOUNDS.end.x - 30.0, 120.0, "east"]]:
		var at := Vector2(end[0], ROUTE.trail_y(end[0]))
		_check(main.player.test_move(Transform2D(0.0, at), Vector2(end[1], 0.0)), "the %s boundary stops Aren" % end[2])
