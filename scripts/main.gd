extends Node2D

const PLAYER := preload("res://scripts/player/player.gd")
const GAME_WORLD := preload("res://scenes/arena/game_world.tscn")
const VAELA_WORLD := preload("res://scenes/arena/vaela_preview.tscn")
const VILLAGE := preload("res://scenes/story/village.tscn")
const FOREST := preload("res://scenes/story/forest.tscn")
const RUINS := preload("res://scenes/story/ruins.tscn")
const POTION_BOOK := preload("res://scripts/ui/potion_book.gd")

@onready var world: Node2D = $World
@onready var hud = $HUD
@onready var _audio = $GameAudio
@onready var menu = $Overlays/MainMenu
@onready var defeat = $Overlays/Defeat
@onready var victory = $Overlays/Victory
@onready var _pause = $Overlays/Pause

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
	for button in $Overlays.find_children("*", "Button", true, false):
		button.pressed.connect(_audio.play_click)
	menu.start_requested.connect(_start_run)
	menu.vaela_preview_requested.connect(_start_vaela_preview)
	menu.village_preview_requested.connect(_start_village_preview)
	menu.forest_preview_requested.connect(_start_forest_preview)
	menu.ruins_preview_requested.connect(_start_ruins_preview)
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
	if _selected_world == VAELA_WORLD:
		world.get_node("Vaela").died.connect(_on_vaela_defeated)
	elif world.has_signal("advanced"):
		world.advanced.connect(_advance_story, CONNECT_DEFERRED)
		player.alchemy.changed.connect(_refresh_book_visibility)


func _start_vaela_preview() -> void:
	_replace_world(VAELA_WORLD)
	_start_run()


func _start_village_preview() -> void:
	_chapter_inventory = {}
	_replace_world(VILLAGE)
	_start_run()


func _start_forest_preview() -> void:
	_replace_world(FOREST)
	world.prepare_preview()
	_chapter_inventory = {
		"alchemy": player.alchemy.carry_state(), "health": player.current_health, "shards": player.shards,
	}
	_start_run()


func _start_ruins_preview() -> void:
	_chapter_inventory = {}
	_replace_world(RUINS)
	_start_run()


func _advance_story(chapter: String) -> void:
	if not _run_active:
		return
	if chapter == "complete":
		_stop_run()
		victory.show_victory("Memories released", "Vaela has fallen and the last beacon has released its memories.")
		return
	_chapter_inventory = {
		"alchemy": player.alchemy.carry_state(), "health": player.current_health, "shards": player.shards,
	}
	_replace_world(FOREST if chapter == "forest" else RUINS)
	_start_run()


func _refresh_book_visibility() -> void:
	_book.visible = _run_active and player.alchemy.book_unlocked


func _on_vaela_defeated(_at: Vector2) -> void:
	if _run_active:
		_stop_run()
		victory.show_victory("Vaela defeated", "Replay the fight or return to the menu.")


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
	else:
		# The combat test arenas supply ingredients for trying all four recipes.
		_audio.set_combat(true)
		player.add_herbs(6)
		player.add_shards(4)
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
	if not _run_active or event.is_echo():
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
