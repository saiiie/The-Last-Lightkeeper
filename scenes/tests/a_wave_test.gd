extends Node2D

const MockBeacon := preload("res://scenes/tests/a_thornbound_test.gd").MockBeacon

@onready var manager = $WaveManager
var beacon := MockBeacon.new()
var clears: Array[int] = []
var mist_changes: Array[bool] = []
var finishes := 0
var failures := 0


func _ready() -> void:
	add_child(beacon)
	manager.wave_started.connect(_show_wave)
	manager.wave_cleared.connect(func(number: int): clears.append(number))
	manager.mist_changed.connect(func(active: bool): mist_changes.append(active))
	manager.all_waves_cleared.connect(func(): finishes += 1)
	manager.start_run($Player, beacon, self)
	if "--verify-a8" in OS.get_cmdline_user_args() or "--verify-a10" in OS.get_cmdline_user_args():
		_verify()


func _show_wave(number: int, total: int) -> void:
	$HUD/Status.text = "Wave %d/%d | Test only: F5/F6 jump" % [number, total]


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F5, KEY_F6]:
			manager.start_run($Player, beacon, self)
			manager._begin_wave(5 if event.keycode == KEY_F5 else 6)


func _kill_one() -> void:
	var enemy = instance_from_id(manager._alive.keys()[0])
	enemy.take_damage(10000)


func _verify() -> void:
	manager._physics_process(0.1)
	_check(manager._delay >= 1.2 and manager._delay <= 2.0, "early-wave spawn interval")
	var early_enemy = instance_from_id(manager._alive.keys()[0])
	_check(early_enemy.max_health == 35 and mist_changes.is_empty(), "early waves use base health")
	manager._physics_process(1.0)
	_check(manager._alive.size() == 1, "staggered spawns")
	_kill_one()
	_check(clears.is_empty(), "pending queue prevents clear")
	for i in 2:
		manager._physics_process(2.1)
	_check(clears.is_empty(), "living enemies prevent clear")
	for i in 2:
		_kill_one()
	_check(clears == [1], "single wave 1 clear")
	var shards := 0
	for actor in manager._actors.get_children():
		if actor.scene_file_path == "res://scenes/pickups/light_shard.tscn":
			shards += 1
	_check(shards == 3, "one shard per standard death")
	manager._physics_process(6.9)
	_check(manager._wave == 1, "intermission")
	manager._physics_process(0.2)
	_check(manager._wave == 2 and manager._queue.size() == 5, "wave 2 begins")
	manager.stop_run()
	manager._physics_process(100)
	_check(manager._actors == null and manager._queue.is_empty(), "stopped spawns")
	manager.start_run($Player, beacon, self)
	manager._begin_wave(3)
	_check(mist_changes.is_empty() and _counts() == [5, 2, 1, 0], "brute introduced before the mist")
	manager._begin_wave(4)
	_check(mist_changes == [true] and _counts() == [5, 2, 1, 0], "mist begins on wave 4")
	for i in 8:
		manager._physics_process(2.1)
		_check(manager._delay >= 1.2 and manager._delay <= 2.0, "normal spawn interval on wave 4")
		_kill_one()
	manager._physics_process(7.1)
	_check(manager._wave == 5 and _counts() == [6, 3, 2, 0], "wave 5 mix")
	for i in 11:
		manager._physics_process(2.1)
		if i == 0:
			_check(manager._delay >= 0.9 and manager._delay <= 1.45, "late-wave spawn interval")
	_check(manager._alive.size() == 10 and manager._queue.size() == 1, "live cap")
	while not manager._alive.is_empty():
		_kill_one()
		manager._physics_process(2.1)
	manager._physics_process(7.1)
	_check(manager._wave == 6 and _counts() == [3, 2, 1, 1], "final wave mix")
	_verify_final_wave(false)
	manager.start_run($Player, beacon, self)
	manager._begin_wave(6)
	_verify_final_wave(true)
	_check(clears == [1, 4, 5, 6, 6] and finishes == 2, "single final clear per run")
	_check(mist_changes == [true, false, true, false, true, false, true, false],
		"mist clears between waves and runs")
	if failures == 0:
		print("A8 and A10 wave checks passed")
	get_tree().quit(0 if failures == 0 else 1)


func _counts() -> Array:
	var counts := [0, 0, 0, 0]
	for kind in manager._queue:
		counts[kind] += 1
	return counts


func _verify_final_wave(boss_first: bool) -> void:
	var previous_finishes := finishes
	var previous_clears := clears.size()
	for i in 7:
		manager._physics_process(2.1)
	var regulars: Array[Node] = []
	var boss: Node
	var mix := {}
	var mist_health := {"thornbound": 46, "cinder_wisp": 33, "hush_brute": 130, "hush_warden": 585}
	for id in manager._alive:
		var enemy := instance_from_id(id) as Node
		var kind := enemy.scene_file_path.get_file().get_basename()
		mix[kind] = mix.get(kind, 0) + 1
		_check(enemy.get("max_health") == mist_health[kind]
			and enemy.get("current_health") == mist_health[kind], "mist spawn health for " + kind)
		if kind == "hush_warden":
			boss = enemy
		else:
			regulars.append(enemy)
	_check(mix == {"thornbound": 3, "cinder_wisp": 2, "hush_brute": 1, "hush_warden": 1}, "spawned final wave scenes")
	if boss == null or regulars.is_empty():
		return
	var last: Node = regulars.pop_back() if boss_first else boss
	if boss_first:
		boss.take_damage(10000)
	for enemy in regulars:
		enemy.take_damage(10000)
	_check(finishes == previous_finishes and clears.size() == previous_clears, "survivor blocks final clear")
	last.take_damage(10000)
	last.take_damage(10000)
	manager._physics_process(60.0)
	_check(manager._wave == 6 and not manager.is_physics_processing(), "spawning stops after the finale")
	_check(finishes == previous_finishes + 1 and clears.size() == previous_clears + 1, "single completion")


func _check(passed: bool, description: String) -> void:
	if not passed:
		failures += 1
		push_error("A8 check failed: " + description)
