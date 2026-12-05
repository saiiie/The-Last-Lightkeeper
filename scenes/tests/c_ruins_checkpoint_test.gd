extends SceneTree

## Run with --headless --script res://scenes/tests/c_ruins_checkpoint_test.gd.
const MAIN := preload("res://scenes/main.tscn")
const FOOTSTEPS := preload("res://scripts/combat/footsteps.gd")

var _failures := 0


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	var main = MAIN.instantiate()
	root.add_child(main)
	main.menu.get_node("Backdrop/Menu/Play").pressed.emit()
	main.menu._chapter_map._markers[2].pressed.emit()
	main.menu._chapter_map._enter.pressed.emit()
	for frame in 120:
		if not main._transition.visible:
			break
		await process_frame
	var ruins = main.world
	var portrait: TextureRect = ruins.dialogue._portrait
	var dialogue_panel: PanelContainer = ruins.dialogue._panel
	_check(portrait.get_parent() == dialogue_panel.get_parent() and portrait.offset_top < 0.0
		and portrait.anchor_left == 0.0, "Aren appears above the left of the dialogue panel")
	_finish_dialogue(ruins)
	ruins.show_lines([["Mira", "Aren."]])
	_check(portrait.offset_top < 0.0 and portrait.anchor_left == 1.0,
		"Mira appears above the right of the dialogue panel")
	_check(FOOTSTEPS.surface(main.player) == FOOTSTEPS.RUINS,
		"Aren uses the Ruins stone-footstep set")
	_check(ruins.get_node_or_null("Darkness") is CanvasModulate
		and main.player.get_node_or_null("LanternLight") is PointLight2D,
		"the dark Ruins have a player-mounted lantern")
	var candles: Node2D = ruins.get_node("WallCandles")
	var chamber_sconces := candles.get_children().filter(func(candle: Sprite2D) -> bool:
		return candle.texture.resource_path.ends_with("Candle-Wall-Triple.png"))
	_check(chamber_sconces.size() == 3 and candles.get_child_count() > chamber_sconces.size(),
		"the chamber has three sconces and the hallway has separate candles")
	var flame := candles.get_child(0).get_node("Flame") as AnimatedSprite2D
	var next_flame := candles.get_child(1).get_node("Flame") as AnimatedSprite2D
	var triple_flame := chamber_sconces[0].get_node("Flame") as AnimatedSprite2D
	var idle := ruins._beacon_core.get_node("ConstellationIdle") as AnimatedSprite2D
	_check(flame.frame != next_flame.frame and triple_flame.is_playing(),
		"hallway flames start out of phase and the chamber flames play")
	var flame_frame := flame.frame
	var idle_frame := idle.frame
	for tick in 16:
		await physics_frame
	_check(flame.frame != flame_frame and idle.frame != idle_frame, "the flame and beacon idle loops advance")
	_finish_dialogue(ruins)
	var entrance: Vector2 = main.player.position
	ruins._read_inscription()
	_finish_dialogue(ruins)
	_check(ruins._clues_read == 1, "the inscription opens the first section before the checkpoint")
	main.player.take_damage(main.player.max_health)
	main.defeat.restart_requested.emit()
	await process_frame
	await process_frame
	ruins = main.world
	_check(main.player.position == entrance, "retry before activation starts at the entrance")
	_check(ruins._clues_read == 0, "retry before activation locks the clue gates again")
	_finish_dialogue(ruins)

	var interact := InputEventAction.new()
	interact.action = &"interact"
	interact.pressed = true
	await _verify_clues(main, ruins, interact)
	main.player.take_damage(23)
	main.player.add_shards(4)
	main.player.add_herbs(6)
	main.player.alchemy.mix(0)
	var saved_health: int = main.player.current_health
	var saved_shards: int = main.player.shards
	var saved_alchemy: Dictionary = main.player.alchemy.carry_state()
	main.player.position = ruins._route_point(ruins.CHECKPOINT_RESPAWN)
	for beat in 2:
		ruins._physics_process(0.0)
		_finish_dialogue(ruins)
	ruins._physics_process(0.0)
	_check(main.hud._prompt.text == "Activate retry checkpoint" and ruins._focused == ruins._checkpoint_spot,
		"the HUD prompt identifies the checkpoint")
	ruins._unhandled_input(interact)
	_check(main.hud._prompt.text.is_empty(), "dialogue hides the interaction cue")
	_finish_dialogue(ruins)
	_check(not ruins.retry_checkpoint().is_empty(), "interacting with the marker activates the checkpoint")
	_check(ruins._checkpoint_marker.texture.resource_path.ends_with("Checkpoint-Activated.png"), "marker changes appearance")
	var saved_walk_line: int = ruins._next_walk_line

	for attempt in 2:
		main.player.position = ruins._route_point(Vector2(ruins.ENCOUNTER_START_X, 0))
		ruins._physics_process(0.0)
		_finish_dialogue(ruins)
		var vaela = ruins._vaela
		_check(ruins._encounter == ruins.Encounter.FIGHT and is_instance_valid(vaela), "entering the chamber starts Vaela's fight")
		if not is_instance_valid(vaela):
			break
		_check(vaela._ground_warning.z_index > main.player.z_index, "Vaela's warning layer draws above the arena")
		_check(vaela.current_health == vaela.max_health and vaela._attack == vaela.Attack.NONE
			and vaela._wave_radius == 0.0 and vaela._attack_count == 0, "Vaela starts with fresh health and attack state")
		vaela.take_damage(1)
		vaela._fire_volley(vaela.SPREAD)
		var old_bolt: Node = vaela.get_child(-1)
		_check(old_bolt.scene_file_path.ends_with("vaela_bolt.tscn"), "a live bolt exists before defeat")
		main.player.alchemy.stock[0] = 0
		main.player.add_herbs(5)
		main.player.spend_shards(1)
		main.player.take_damage(main.player.max_health)
		_check(main.defeat.visible, "Aren's defeat opens the retry screen")
		main.defeat.restart_requested.emit()
		await process_frame
		await process_frame
		ruins = main.world
		_check(not is_instance_valid(vaela) and not is_instance_valid(old_bolt), "retry frees Vaela and her live bolts")
		_check(ruins._encounter == ruins.Encounter.APPROACH and ruins._combat_gate == null, "retry clears the arena gate and resets the encounter")
		_check(main.player.position == ruins._route_point(ruins.CHECKPOINT_RESPAWN)
			and not ruins.dialogue.is_showing(), "retry spawns Aren at the checkpoint without entrance dialogue")
		_check(main.player.current_health == saved_health and main.player.shards == saved_shards
			and main.player.alchemy.carry_state() == saved_alchemy, "retry restores saved health and inventory")
		_check(ruins._clues_read == ruins.Clue.COUNT and ruins._next_walk_line == saved_walk_line,
			"retry restores saved clue progress")
		for gate in ruins.CLUE_GATE_LINES:
			_check(not _clue_gate_blocks(main, ruins, gate, 0.0), "retry leaves completed clue gates open")
		_check(ruins._checkpoint_marker.texture.resource_path.ends_with("Checkpoint-Activated.png"), "checkpoint stays active")

	if _failures == 0:
		await _verify_encounter(main, ruins, interact)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("Ruins clue, checkpoint, Vaela encounter, and beacon ending checks passed")
	quit(0 if _failures == 0 else 1)


func _verify_clues(main, ruins, interact: InputEventAction) -> void:
	var clues := [
		["Read the inscription", "Bring your sorrow"],
		["Read Eva’s ledger entry", "Eva Fen"],
		["Read Aren’s note", "My handwriting again"],
	]
	var previous_x := -INF
	ruins._read_ledger()
	ruins._read_note()
	_check(not ruins.dialogue.is_showing() and ruins._clues_read == 0,
		"later clues cannot advance the route first")
	for index in clues.size():
		var gate: Vector2 = ruins.CLUE_GATE_LINES[index]
		for y in [-gate.y + 29.0, 0.0, gate.y - 29.0]:
			_check(_clue_gate_blocks(main, ruins, gate, y), "unread clue blocks the corridor across its width")
		var spot: Dictionary = ruins._spots[index]
		var at: Vector2 = spot.object.position
		_check(at.x > previous_x and spot.prompt == clues[index][0], "clues appear in story order along the route")
		previous_x = at.x
		main.player.position = at
		ruins._physics_process(0.0)
		_finish_dialogue(ruins)
		ruins._physics_process(0.0)
		ruins._unhandled_input(interact)
		_check(ruins.dialogue.is_showing() and clues[index][1] in ruins.dialogue._body.text,
			"interacting opens the expected clue: " + clues[index][0])
		_check(ruins._clues_read == index, "the gate stays closed until the clue dialogue finishes")
		_finish_dialogue(ruins)
		await physics_frame
		await physics_frame
		_check(ruins._clues_read == index + 1 and not _clue_gate_blocks(main, ruins, gate, 0.0),
			"finishing the clue opens its gate")


func _clue_gate_blocks(main, ruins, gate: Vector2, y: float) -> bool:
	var start := Vector2(ruins._route_x(gate.x) - 48.0, y)
	return main.player.test_move(Transform2D(0.0, start), Vector2(96.0, 0))


func _verify_encounter(main, ruins, interact: InputEventAction) -> void:
	var approach := Vector2(ruins.ENCOUNTER_START_X - 1.0, 0)
	main.player.position = ruins._route_point(approach)
	ruins._physics_process(0.0)
	_finish_dialogue(ruins)
	_check(ruins._vaela == null, "Vaela stays out of combat before Aren reaches the reveal")
	main.player.position = ruins._route_point(approach + Vector2(1, 0))
	ruins._physics_process(0.0)
	var vaela = ruins._vaela
	_check(ruins._encounter == ruins.Encounter.INTRO and ruins.dialogue.is_showing()
		and ruins._combat_gate == null and not main.player._controls_enabled
		and not main._audio._in_combat, "the reveal starts without the gate, combat music, or player control")
	if not is_instance_valid(vaela):
		_check(false, "Vaela appears for the reveal")
		return
	var reveal_position: Vector2 = vaela.position
	await physics_frame
	await physics_frame
	_check(not vaela.can_process() and vaela.position == reveal_position
		and vaela._attack == vaela.Attack.NONE, "Vaela stays idle through the reveal")
	_finish_dialogue(ruins)
	await physics_frame
	await physics_frame
	_check(ruins._encounter == ruins.Encounter.FIGHT and vaela.can_process()
		and main.player._controls_enabled and main._audio._in_combat, "finishing the reveal starts the fight")

	var gate_inside: Vector2 = ruins._route_point(Vector2(ruins.CHAMBER_ENTRY_X, 0)) + Vector2(46, 0)
	var retreat := Vector2(-100, 0)
	_check(main.player.test_move(Transform2D(0.0, gate_inside), retreat), "the arena gate blocks retreat during the fight")
	var center: Vector2 = ruins._route_point(Vector2(1315, 0))
	for motion: Vector2 in [Vector2(0, 390), Vector2(0, -390), Vector2(380, 0), Vector2(-380, 0)]:
		_check(not main.player.test_move(Transform2D(0.0, center), motion)
			and not vaela.test_move(Transform2D(0.0, center), motion), "arena dressing leaves space to move %s" % motion)
	_check(main.player.test_move(Transform2D(0.0, center), Vector2(0, 600)), "the arena floor still has a collision boundary")

	main.player.position = ruins._route_point(Vector2(1580, 0))
	vaela._wait = 0.0
	for frame in 8:
		await physics_frame
	_check(vaela.position.x > reveal_position.x, "Vaela can pursue Aren across the dressed arena")
	vaela.position = ruins._route_point(Vector2(1720, 0))
	main.player.position = ruins._route_point(Vector2(1790, 0))
	for frame in 3:
		await physics_frame
	_check(vaela._attack == vaela.Attack.VOLLEY and vaela._volley_lanes.size() == vaela.SPREAD.size(),
		"Vaela telegraphs every bolt in the opening volley")
	for lane: Vector2 in vaela._volley_lanes:
		_check(lane.length() > 38.0 and lane.length() < vaela.VOLLEY_RANGE,
			"the volley telegraph stops at the nearby arena wall")

	var beacon_spot: Vector2 = ruins._route_point(ruins.BEACON_POSITION) + Vector2(0, 25)
	main.player.position = beacon_spot
	ruins._physics_process(0.0)
	ruins._unhandled_input(interact)
	_check(ruins._encounter == ruins.Encounter.FIGHT and ruins._focused.is_empty(), "the beacon stays locked during the fight")
	var low_health := floori(float(vaela.max_health * vaela.FINALE_HEALTH_PERCENT) / 100.0)
	vaela.take_damage(vaela.current_health - low_health - 1)
	_check(not vaela._low_health_cried, "Vaela stays quiet above the low-health threshold")
	vaela.take_damage(1)
	_check(vaela._low_health_cried and vaela.current_health == low_health,
		"Vaela triggers her cry when she crosses the threshold alive")
	vaela.take_damage(vaela.max_health)
	await physics_frame
	await physics_frame
	_check(ruins._encounter == ruins.Encounter.AFTERMATH and not main._audio._in_combat,
		"defeating Vaela ends combat")
	_check(not main.player.test_move(Transform2D(0.0, gate_inside), retreat), "the gate opens after Vaela falls")
	ruins._physics_process(0.0)
	_check(main.hud._prompt.text.begins_with("Release the beacon") and not ruins._focused.is_empty()
		and ruins._focused.object.position == beacon_spot, "defeat exposes the beacon interaction")
	ruins._unhandled_input(interact)
	_check(ruins._encounter == ruins.Encounter.RELEASING and not ruins.dialogue.is_showing()
		and not main.player._controls_enabled and main.hud._prompt.text.is_empty(),
		"the beacon plays its release before the aftermath")
	var effect := ruins._beacon_core.get_node("MemoryRelease") as AnimatedSprite2D
	var idle := ruins._beacon_core.get_node("ConstellationIdle") as AnimatedSprite2D
	_check(effect.is_playing() and effect.sprite_frames.get_frame_count(&"default") == 10,
		"the release uses all ten frames")
	_check(not idle.visible and not idle.is_playing(), "the idle effect pauses during the release")
	ruins._unhandled_input(interact)
	_check(ruins._beacon_core.get_node("MemoryRelease") == effect
		and ruins._beacon_core.get_child_count() == 3, "repeated interaction does not replay the release")
	for frame in 120:
		if ruins.dialogue.is_showing():
			break
		await physics_frame
	_check(ruins.dialogue.is_showing() and ruins.dialogue._speaker.text == "Mira"
		and ruins._beacon_core.texture.resource_path.ends_with("Beacon-Core-Released.png")
		and not main.victory.visible, "the released core and Mira's aftermath appear before victory")
	_check(idle.visible and idle.is_playing(), "the released beacon resumes its idle loop")
	ruins.dialogue._advance(true)
	_check(ruins.dialogue._speaker.text == "Aren", "Aren closes the aftermath")
	_finish_dialogue(ruins)
	await process_frame
	await process_frame
	_check(ruins._encounter == ruins.Encounter.COMPLETE and main.victory.visible
		and not main._run_active and not main.player._controls_enabled, "finishing the aftermath completes the chapter")


func _finish_dialogue(ruins) -> void:
	for advance in 20:
		if not ruins.dialogue.is_showing():
			break
		ruins.dialogue._advance(true)


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failures += 1
		push_error("Ruins checkpoint: " + description)
