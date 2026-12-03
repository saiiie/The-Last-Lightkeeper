extends Node2D

const INTERACTION_RANGE := 90.0
const REPAIR_COST := 3
const REPAIR_AMOUNT := 30
const DIALOGUE := preload("res://scripts/ui/dialogue_box.gd")
const TRAINING_TARGET := preload("res://scripts/ui/tutorial_target.gd")
const SHARD := preload("res://scenes/pickups/light_shard.tscn")

enum Lesson { OFF, WALK, MELEE, RANGED, PULSE, FINISH_TARGET, SHARDS, REPAIR, READY }

const GAME_WORLD := preload("res://scenes/arena/game_world.tscn")

@onready var world: Node2D = $World
@onready var waves = $WaveManager
@onready var hud = $HUD
@onready var _audio = $GameAudio
@onready var menu = $Overlays/MainMenu
@onready var defeat = $Overlays/Defeat
@onready var victory = $Overlays/Victory
@onready var _pause = $Overlays/Pause

var player
var beacon
var arena
var _run_active := false
var _all_waves_cleared := false
var _rite_in_progress := false
var _dialogue := DIALOGUE.new()
var _after_dialogue: Callable
var _lesson := Lesson.OFF
var _tutorial_completed := false
var _wave := 0
var _hints_seen: Dictionary = {}


func _ready() -> void:
	add_child(_dialogue)
	_dialogue.finished.connect(_on_dialogue_finished)
	_bind_world()
	waves.wave_started.connect(_on_wave_started)
	waves.wave_cleared.connect(_on_wave_cleared)
	waves.defeated_changed.connect(hud.set_defeated)
	waves.enemy_spawned.connect(_on_enemy_spawned)
	waves.mist_changed.connect(_on_mist_changed)
	waves.boss_spawned.connect(_on_boss_spawned)
	waves.all_waves_cleared.connect(_on_all_waves_cleared)
	for button in $Overlays.find_children("*", "Button", true, false):
		button.pressed.connect(_audio.play_click)
	menu.start_requested.connect(_start_run)
	menu.quit_requested.connect(func(): get_tree().quit())
	defeat.restart_requested.connect(_reset_run.bind(true), CONNECT_DEFERRED)
	defeat.menu_requested.connect(_reset_run.bind(false), CONNECT_DEFERRED)
	victory.replay_requested.connect(_reset_run.bind(true), CONNECT_DEFERRED)
	victory.menu_requested.connect(_reset_run.bind(false), CONNECT_DEFERRED)
	_pause.cancelled.connect(_resume_run)
	_pause.leave_requested.connect(_leave_run)


func _bind_world() -> void:
	player = world.get_node("Player")
	beacon = world.get_node("Beacon")
	arena = world.get_node("Arena")
	player.set_controls_enabled(false)
	beacon.global_position = arena.get_node("BeaconMarker").global_position
	waves.spawn_markers = arena.get_spawn_markers()
	player.health_changed.connect(hud.set_player_health)
	player.shards_changed.connect(hud.set_shards)
	player.pulse_cooldown_changed.connect(hud.set_pulse_cooldown)
	player.shot_cooldown_changed.connect(hud.set_shot_cooldown)
	beacon.health_changed.connect(hud.set_beacon_health)
	player.died.connect(_on_defeat.bind("The Lightkeeper has fallen."))
	beacon.destroyed.connect(_on_defeat.bind("The beacon has gone dark."))
	beacon.witness_rite_completed.connect(_on_rite_completed)


func _on_mist_changed(active: bool) -> void:
	world.get_node("Fog").set_mist_active(active)
	hud.set_mist_active(active)


func _start_run() -> void:
	_all_waves_cleared = false
	_rite_in_progress = false
	_run_active = true
	world.show()
	hud.set_player_health(player.current_health, player.max_health)
	hud.set_beacon_health(beacon.current_health, beacon.max_health)
	hud.set_shards(player.shards)
	hud.set_pulse_cooldown(player.pulse_cooldown_remaining, player.pulse_cooldown_total)
	hud.show()
	hud.set_shot_cooldown(player.shot_cooldown_remaining, player.SHOT_COOLDOWN)
	hud.set_wave(0, waves.WAVES.size())
	hud.set_defeated(0, 0)
	_wave = 0
	_hints_seen.clear()
	if _tutorial_completed:
		_offer_vigil()
		return
	player.global_position = beacon.global_position + Vector2(290, 145)
	player.reset_physics_interpolation()
	beacon.take_damage(maxi(beacon.current_health - (beacon.max_health - REPAIR_AMOUNT), 0))
	_play_scene("opening", _begin_tutorial)


func _on_defeat(reason: String) -> void:
	if not _run_active:
		return
	_stop_run()
	defeat.show_defeat(reason)


func _on_all_waves_cleared() -> void:
	if _run_active:
		_all_waves_cleared = true
		_update_interaction_prompt()


func _on_rite_completed() -> void:
	if not _run_active or not _rite_in_progress:
		return
	_play_scene("rite_after", func(): _play_scene("epilogue", _show_victory))


func _show_victory() -> void:
	_stop_run()
	victory.show_victory()


func _stop_run() -> void:
	_run_active = false
	_audio.set_combat(false)
	_dialogue.clear()
	_after_dialogue = Callable()
	_lesson = Lesson.OFF
	player.set_controls_enabled(false)
	waves.stop_run()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	hud.set_prompt("")


func _on_boss_spawned(boss: Node2D) -> void:
	if boss.has_signal("attack_started"):
		boss.attack_started.connect(_on_boss_attack)
	_dialogue.play("w6_boss")


func _reset_run(restart: bool) -> void:
	if not defeat.visible and not victory.visible:
		return
	defeat.hide()
	victory.hide()
	_replace_world()
	if restart:
		_start_run()
	else:
		hud.hide()
		menu.show_menu()


func _replace_world() -> void:
	remove_child(world)
	world.queue_free()
	world = GAME_WORLD.instantiate()
	add_child(world)
	_bind_world()


func _input(event: InputEvent) -> void:
	if _run_active and not event.is_echo() and event.is_action_pressed("pause_game"):
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		_pause.open()


func _resume_run() -> void:
	_pause.hide()
	get_tree().paused = false


func _leave_run() -> void:
	_stop_run()
	_replace_world()
	hud.hide()
	menu.show_menu()
	_resume_run()


func _physics_process(_delta: float) -> void:
	if _run_active and not _dialogue.blocking:
		if _lesson == Lesson.WALK and _can_interact():
			_start_lesson(Lesson.MELEE)
		elif _lesson == Lesson.SHARDS and player.shards >= REPAIR_COST:
			_lesson = Lesson.REPAIR
			_dialogue.show_lines([["Mira", "See the crack at the base? Fit the shards there."]])
		_update_interaction_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or _dialogue.blocking or _rite_in_progress or not _can_interact():
		return
	if _lesson == Lesson.READY:
		if player.pulse_cooldown_remaining > 0.0:
			return
		_lesson = Lesson.OFF
		waves.start_run(player, beacon, world)
		_update_interaction_prompt()
		return
	if _lesson != Lesson.OFF and _lesson != Lesson.REPAIR:
		return
	if _all_waves_cleared:
		_rite_in_progress = true
		player.set_controls_enabled(false)
		waves.stop_run()
		hud.set_prompt("")
		_play_scene("rite", beacon.perform_witness_rite)
		return
	if beacon.current_health < beacon.max_health and player.spend_shards(REPAIR_COST):
		beacon.repair(REPAIR_AMOUNT)
		if _lesson == Lesson.REPAIR:
			_tutorial_completed = true
			_lesson = Lesson.READY
			_play_scene("ready", _offer_vigil)
		_update_interaction_prompt()


func _can_interact() -> bool:
	return (
		_run_active
		and player.current_health > 0
		and beacon.current_health > 0
		and player.global_position.distance_squared_to(beacon.global_position) <= INTERACTION_RANGE * INTERACTION_RANGE
	)


func _update_interaction_prompt() -> void:
	if _rite_in_progress or _dialogue.blocking:
		return
	if _lesson != Lesson.OFF:
		_update_lesson_prompt()
		return
	var message := ""
	var show_interact_key := false
	if _can_interact():
		if _all_waves_cleared:
			message = "Perform the Witness Rite"
			show_interact_key = true
		elif beacon.current_health == beacon.max_health:
			message = "Beacon at full health"
		elif player.shards < REPAIR_COST:
			message = "Need %d shards to repair the beacon" % REPAIR_COST
		else:
			message = "Repair beacon (%d shards)" % REPAIR_COST
			show_interact_key = true
	elif _all_waves_cleared and _run_active:
		message = "Return to the beacon"
	hud.set_prompt(message, show_interact_key)


func _play_scene(scene: String, after: Callable) -> void:
	player.set_controls_enabled(false)
	hud.set_prompt("")
	_after_dialogue = after
	if not _rite_in_progress:
		world.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	_dialogue.play(scene, true)


func _on_dialogue_finished() -> void:
	var after := _after_dialogue
	_after_dialogue = Callable()
	if after.is_valid():
		world.process_mode = Node.PROCESS_MODE_INHERIT
		after.call()


func _on_wave_started(number: int, total: int) -> void:
	_wave = number
	hud.set_wave(number, total)
	if number == 1:
		waves.hold_before_spawn(3.5)
		_dialogue.play("w1_intro")
	elif number == 4:
		waves.set_physics_process(false)
		_play_scene("w4_intro", _resume_waves)


func _on_wave_cleared(number: int) -> void:
	_audio.set_combat(false)
	waves.set_physics_process(false)
	_play_scene("w%d_clear" % number, _resume_waves.bind(number < waves.WAVES.size()))


func _resume_waves(spawn_more := true) -> void:
	player.set_controls_enabled(true)
	waves.set_physics_process(spawn_more)
	_update_interaction_prompt()


func _on_enemy_spawned(kind: int) -> void:
	_audio.set_combat(true)
	if _wave == 2 and kind == 1:
		_play_hint_once("w2_hint")
	elif _wave == 3 and kind == 2:
		_play_hint_once("w3_hint")


func _on_boss_attack(slam: bool) -> void:
	if not _dialogue.is_showing():
		_play_hint_once("w6_slam" if slam else "w6_volley")


func _play_hint_once(scene: String) -> void:
	if not _hints_seen.has(scene):
		_hints_seen[scene] = true
		_dialogue.play(scene)


func _begin_tutorial() -> void:
	_lesson = Lesson.WALK
	player.set_controls_enabled(true)
	_dialogue.show_lines([["Mira", "See the white light through the trees? I used to see it from the river."]])


func _start_lesson(lesson: Lesson) -> void:
	_lesson = lesson
	var target := TRAINING_TARGET.new()
	target.pulse_required = lesson == Lesson.PULSE
	target.ranged_required = lesson == Lesson.RANGED
	match lesson:
		Lesson.MELEE:
			_dialogue.show_lines([["Mira", "Try your blade on that bundle. I want to see what your hands remember."]])
			target.position = world.to_local(beacon.global_position + Vector2(110, 56))
			target.struck.connect(_start_lesson.bind(Lesson.RANGED), CONNECT_DEFERRED)
		Lesson.RANGED:
			_dialogue.show_lines([
				["Aren", "The lantern’s still warm."],
				["Voice", "You can send a spark farther than you can swing."],
			])
			target.position = world.to_local(beacon.global_position + Vector2(280, 56))
			target.struck.connect(_start_lesson.bind(Lesson.PULSE), CONNECT_DEFERRED)
		Lesson.PULSE:
			_dialogue.show_lines([["Mira", "Lantern, now. Give yourself room."]])
			target.position = world.to_local(beacon.global_position + Vector2(210, -55))
			target.pulsed.connect(func(): _lesson = Lesson.FINISH_TARGET)
			target.struck.connect(_drop_training_shards.bind(target.position), CONNECT_DEFERRED)
	world.add_child(target)


func _drop_training_shards(at: Vector2) -> void:
	if not _run_active:
		return
	_lesson = Lesson.SHARDS
	for offset: Vector2 in [Vector2(-42, 0), Vector2(0, 33), Vector2(42, 0)]:
		var shard := SHARD.instantiate() as Area2D
		shard.position = at + offset
		world.add_child(shard)
	_dialogue.show_lines([
		["Aren", "It dropped something."],
		["Mira", "A light shard. The beacon will take it."],
	])


func _offer_vigil() -> void:
	_lesson = Lesson.READY
	player.set_controls_enabled(true)
	_update_interaction_prompt()


func _update_lesson_prompt() -> void:
	var message := ""
	var show_interact_key := false
	match _lesson:
		Lesson.WALK:
			message = "WASD · Walk to the beacon"
		Lesson.MELEE:
			message = "Aim with the mouse · Left-click to strike the near target"
		Lesson.RANGED:
			message = "Aim at the far target · Right-click to fire"
		Lesson.PULSE:
			message = "Q · Stagger the Thornbound with a lantern pulse"
		Lesson.FINISH_TARGET:
			message = "Defeat the Thornbound"
		Lesson.SHARDS:
			message = "Walk over the light shards to collect them"
		Lesson.REPAIR:
			message = "Repair beacon (3 shards)" if _can_interact() else "Return to the beacon to repair it"
			show_interact_key = _can_interact()
		Lesson.READY:
			if player.pulse_cooldown_remaining > 0.0:
				message = "Wait for the lantern pulse to recharge"
			else:
				message = "Begin the vigil" if _can_interact() else "Return to the beacon to begin the vigil"
				show_interact_key = _can_interact()
	hud.set_prompt(message, show_interact_key, DIALOGUE.FRAME_TOP - 8.0)
