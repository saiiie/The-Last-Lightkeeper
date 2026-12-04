extends Area2D

signal entered
signal group_started(number: int)
signal group_cleared(number: int)
signal enemy_defeated(group: int, at: Vector2)
signal cleared

@export var enemy_scene: PackedScene
@export var encounter_bounds := Rect2()
@export var group_delay := 0.0

@onready var _groups := $Groups.get_children()

var _player: CharacterBody2D
var _actors: Node2D
var _group_index := 0
var _living := 0
var _started := false
var _delay: Timer


func _ready() -> void:
	if group_delay > 0.0:
		_delay = Timer.new()
		_delay.one_shot = true
		_delay.timeout.connect(_spawn_group)
		add_child(_delay)


func arm(player: CharacterBody2D, actors: Node2D) -> void:
	_player = player
	_actors = actors
	body_entered.connect(_on_body_entered)
	monitoring = true


func _on_body_entered(body: Node2D) -> void:
	if _started or body != _player:
		return
	_started = true
	set_deferred("monitoring", false)
	entered.emit()


func start() -> void:
	if _started and _group_index == 0 and _living == 0:
		_spawn_group()


func _spawn_group() -> void:
	var markers := _groups[_group_index].get_children()
	_living = markers.size()
	for marker: Marker2D in markers:
		var scene: PackedScene = marker.get_meta(&"enemy_scene", enemy_scene)
		var enemy := scene.instantiate()
		enemy.position = _actors.to_local(marker.global_position)
		enemy.player_detection_range = 1000.0
		enemy.set_target(_player)
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
		_actors.add_child(enemy)
		if encounter_bounds.has_area():
			enemy.stay_in_encounter(Rect2(global_position + encounter_bounds.position, encounter_bounds.size))
	group_started.emit(_group_index + 1)


func _on_enemy_died(at: Vector2) -> void:
	enemy_defeated.emit(_group_index + 1, at)
	_living -= 1
	if _living > 0:
		return
	group_cleared.emit(_group_index + 1)
	_group_index += 1
	if _group_index < _groups.size():
		if _delay != null:
			_delay.start(group_delay)
		else:
			_spawn_group.call_deferred()
	else:
		cleared.emit()
