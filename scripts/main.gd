extends Node2D

const PLAYER := preload("res://scripts/player/player.gd")
const GAME_WORLD := preload("res://scenes/arena/game_world.tscn")
const VILLAGE := preload("res://scenes/story/village.tscn")
const FOREST := preload("res://scenes/story/forest.tscn")
const RUINS := preload("res://scenes/story/ruins.tscn")
const CHAPTER_WORLDS := {"village": VILLAGE, "forest": FOREST, "ruins": RUINS}
const POTION_BOOK := preload("res://scripts/ui/potion_book.gd")

@onready var world: Node2D = $World
@onready var hud = $HUD
@onready var _audio = $GameAudio
@onready var menu = $Overlays/MainMenu
@onready var defeat = $Overlays/Defeat
@onready var victory = $Overlays/Victory
@onready var _pause = $Overlays/Pause
@onready var _transition = $Overlays/ChapterTransition

var player: PLAYER
var _run_active := false
var _selected_world := GAME_WORLD
var _book := POTION_BOOK.new()
var _chapter_inventory := {}


func _ready() -> void:
	GameSettings.ensure()
	add_child(_book)
	_book.toggle_requested.connect(_toggle_book)
	_bind_world()
	for button in $Overlays.find_children("*", "BaseButton", true, false):
		button.pressed.connect(_audio.play_click)
	menu.chapter_requested.connect(_start_chapter)
	menu.quit_requested.connect(func(): get_tree().quit())
	defeat.restart_requested.connect(_reset_run.bind(true), CONNECT_DEFERRED)
	defeat.menu_requested.connect(_reset_run.bind(false), CONNECT_DEFERRED)
	victory.replay_requested.connect(_reset_run.bind(true), CONNECT_DEFERRED)
	victory.menu_requested.connect(_reset_run.bind(false), CONNECT_DEFERRED)
	_pause.cancelled.connect(_resume_run)
	_pause.leave_requested.connect(_leave_run)


func _bind_world() -> void:
	player = world.get_node("Player")
	player.set_controls_enabled(false)
	player.health_changed.connect(hud.set_player_health)
	player.shards_changed.connect(hud.set_shards)
	player.alchemy.changed.connect(func() -> void: hud.set_herbs(player.alchemy.herbs))
	player.pulse_cooldown_changed.connect(hud.set_pulse_cooldown)
	player.shot_cooldown_changed.connect(hud.set_shot_cooldown)
	player.died.connect(_on_defeat)
	_book.bind_player(player)
	if world.has_signal("advanced"):
		world.advanced.connect(_advance_story, CONNECT_DEFERRED)
		player.alchemy.changed.connect(_refresh_book_visibility)


func _start_chapter(chapter: String) -> void:
	var scene: PackedScene = CHAPTER_WORLDS.get(chapter)
	if scene == null or _transition.visible:
		return
	_chapter_inventory = {}
	await _enter_chapter(scene, true)


func _carry_inventory() -> Dictionary:
	return {
		"alchemy": player.alchemy.carry_state(),
		"health": player.current_health,
		"shards": player.shards,
	}


func _advance_story(chapter: String) -> void:
	if not _run_active or _transition.visible:
		return
	if chapter == "complete":
		_stop_run()
		victory.show_victory("Memories released", "Vaela has fallen and the last beacon has released its memories.")
		return
	var scene: PackedScene = CHAPTER_WORLDS.get(chapter)
	if scene == null:
		return
	_chapter_inventory = _carry_inventory()
	await _enter_chapter(scene)


func _enter_chapter(scene: PackedScene, from_map := false) -> void:
	player.set_controls_enabled(false)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await _transition.cover()
	if from_map:
		menu.hide()
		if scene == VILLAGE:
			await _transition.show_opening()
	_replace_world(scene)
	if from_map and scene == FOREST:
		world.prepare_demo_entry()
		_chapter_inventory = _carry_inventory()
	_start_run()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await _transition.reveal()
	world.process_mode = Node.PROCESS_MODE_INHERIT


func _refresh_book_visibility() -> void:
	_book.visible = _run_active and player.alchemy.book_unlocked


func _start_run(checkpoint := {}) -> void:
	_audio.reset_music()
	_run_active = true
	world.show()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	player.set_controls_enabled(true)
	if world.has_signal("advanced"):
		var inventory := _chapter_inventory if checkpoint.is_empty() else checkpoint
		if not inventory.is_empty():
			player.current_health = inventory.health
			player.add_shards(inventory.shards)
			player.alchemy.restore_state(inventory.alchemy)
		world.begin(hud, _audio)
	_refresh_book_visibility()
	hud.set_player_health(player.current_health, player.max_health)
	hud.set_herbs(player.alchemy.herbs)
	hud.set_shards(player.shards)
	hud.set_pulse_cooldown(player.pulse_cooldown_remaining, player.pulse_cooldown_total)
	hud.set_shot_cooldown(player.shot_cooldown_remaining, player.SHOT_COOLDOWN)
	hud.show()


func _on_defeat() -> void:
	if not _run_active:
		return
	_stop_run()
	defeat.show_defeat("The Lightkeeper has fallen.")


func _stop_run() -> void:
	_run_active = false
	_audio.reset_music()
	player.set_controls_enabled(false)
	_book.set_open(false)
	_book.hide()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	hud.set_prompt("")


func _reset_run(restart: bool) -> void:
	if not defeat.visible and not victory.visible:
		return
	var checkpoint := {}
	if restart and defeat.visible and _selected_world == RUINS:
		checkpoint = world.retry_checkpoint()
	defeat.hide()
	victory.hide()
	_replace_world(_selected_world if restart else GAME_WORLD)
	if restart:
		if not checkpoint.is_empty():
			world.restore_checkpoint(checkpoint)
		_start_run(checkpoint)
	else:
		hud.hide()
		menu.show_menu()


func _replace_world(scene: PackedScene = GAME_WORLD) -> void:
	remove_child(world)
	world.queue_free()
	_selected_world = scene
	world = scene.instantiate()
	world.hide()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(world)
	_bind_world()


func _input(event: InputEvent) -> void:
	if not _run_active or _transition.visible or event.is_echo():
		return
	if event.is_action_pressed("potion_book") and not get_tree().paused and not _book.is_open():
		get_viewport().set_input_as_handled()
		_toggle_book()
	elif event.is_action_pressed("pause_game") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		_pause.open()


func _toggle_book() -> void:
	if not _run_active or not player.alchemy.book_unlocked or (get_tree().paused and not _book.is_open()):
		return
	if _book.is_brewing():
		return
	if world.has_signal("advanced") and world.dialogue.is_showing():
		return
	var opening := not _book.is_open()
	if opening:
		player.alchemy.cancel_aim()
	_book.set_open(opening)
	get_tree().paused = opening


func _resume_run() -> void:
	_pause.hide()
	get_tree().paused = false


func _leave_run() -> void:
	_stop_run()
	_replace_world()
	hud.hide()
	menu.show_menu()
	_resume_run()
