extends SceneTree

## Run with --headless --script res://scenes/tests/c_ruins_checkpoint_test.gd.
const MAIN := preload("res://scenes/main.tscn")

var _failures := 0


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	var main = MAIN.instantiate()
	root.add_child(main)
	main._start_ruins_preview()
	var ruins = main.world
	_finish_dialogue(ruins)
	var entrance: Vector2 = main.player.position
	main.player.take_damage(main.player.max_health)
	main.defeat.restart_requested.emit()
	await process_frame
	await process_frame
	ruins = main.world
	_check(main.player.position == entrance, "retry before activation starts at the entrance")
	_finish_dialogue(ruins)

	ruins._read_note()
	_finish_dialogue(ruins)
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
	_check(ruins._interaction_hint.visible and ruins._focused == ruins._checkpoint_spot,
		"the on-map interaction cue identifies the checkpoint")
	var interact := InputEventAction.new()
	interact.action = &"interact"
	interact.pressed = true
	ruins._unhandled_input(interact)
	_check(not ruins._interaction_hint.visible, "dialogue hides the interaction cue")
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
		_check(ruins._note_read and ruins._next_walk_line == saved_walk_line, "retry restores saved clue progress")
		_check(ruins._checkpoint_marker.texture.resource_path.ends_with("Checkpoint-Activated.png"), "checkpoint stays active")

	if _failures == 0:
		await _verify_encounter(main, ruins, interact)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("Ruins checkpoint and Vaela encounter checks passed")
	quit(0 if _failures == 0 else 1)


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
	vaela.take_damage(vaela.max_health)
	await physics_frame
	await physics_frame
	_check(ruins._encounter == ruins.Encounter.AFTERMATH and not main._audio._in_combat,
		"defeating Vaela ends combat")
	_check(not main.player.test_move(Transform2D(0.0, gate_inside), retreat), "the gate opens after Vaela falls")
	ruins._physics_process(0.0)
	_check(ruins._interaction_hint.visible and not ruins._focused.is_empty()
		and ruins._focused.object.position == beacon_spot, "defeat exposes the beacon interaction")
	ruins._unhandled_input(interact)
	_check(ruins._encounter == ruins.Encounter.COMPLETE and ruins.dialogue.is_showing(), "interacting with the beacon starts the aftermath")


func _finish_dialogue(ruins) -> void:
	for advance in 20:
		if not ruins.dialogue.is_showing():
			break
		ruins.dialogue._advance(true)


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failures += 1
		push_error("Ruins checkpoint: " + description)
