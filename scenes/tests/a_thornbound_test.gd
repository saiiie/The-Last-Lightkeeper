extends Node2D

const THORNBOUND := preload("res://scenes/enemies/thornbound.tscn")

@onready var player = $Player
@onready var thornbound = $Thornbound

var _death_positions: Array[Vector2] = []
var _failures: int = 0


func _ready() -> void:
	thornbound.set_target(player)
	thornbound.died.connect(_record_death)
	if "--verify-a4" in OS.get_cmdline_user_args():
		_verify.call_deferred()


func _process(_delta: float) -> void:
	var enemy_health: int = thornbound.current_health if is_instance_valid(thornbound) else 0
	$HUD/Status.text = "Aren HP %d / 100 | Thornbound HP %d / 100" % [player.current_health, enemy_health]


func _record_death(world_position: Vector2) -> void:
	_death_positions.append(world_position)


func _verify() -> void:
	_check(thornbound.current_health == 100, "starting enemy health")
	await _wait(115)
	_check(player.current_health == 92, "chase and first 8-damage strike")
	var attack_position: Vector2 = thornbound.global_position
	_check(is_equal_approx(attack_position.distance_to(player.global_position), 46.0), "stops in attack range")
	Input.action_press("lantern_pulse")
	await _wait(4)
	Input.action_release("lantern_pulse")
	_check(thornbound.global_position.x > attack_position.x, "pulse pushes enemy away")
	await _wait(16)
	var stunned_position: Vector2 = thornbound.global_position
	await _wait(14)
	_check(thornbound.global_position.is_equal_approx(stunned_position) and player.current_health == 92, "stun interrupts chase and attacks")
	await _wait(85)
	_check(player.current_health <= 84, "enemy resumes chase and attacks after stun")

	player._try_attacks(Vector2.RIGHT, true, false)
	_check(thornbound.current_health == 80, "real player melee damages enemy")
	player._try_attacks(Vector2.RIGHT, false, true)
	await _wait(12)
	_check(thornbound.current_health == 68, "real player projectile damages enemy")
	await _wait(24)
	var last_position: Vector2 = thornbound.global_position
	player._try_attacks(Vector2.RIGHT, true, false)
	thornbound.take_damage(thornbound.current_health)
	_check(_death_positions.size() == 1 and _death_positions[0].is_equal_approx(last_position), "death emitted once with world position")
	var health_at_death: int = player.current_health
	await _wait(70)
	_check(not is_instance_valid(thornbound) and player.current_health == health_at_death, "dead enemy removed and cannot attack")
	await _verify_player_detection()
	if _failures == 0:
		print("A4 Thornbound checks passed")
	get_tree().quit(0 if _failures == 0 else 1)


func _verify_player_detection() -> void:
	var pursuer = THORNBOUND.instantiate()
	pursuer.position = Vector2(250, 100)
	player.position = Vector2(250, 160)
	add_child(pursuer)
	pursuer.set_target(player)
	var starting_health: int = player.current_health
	await _wait(25)
	_check(pursuer._target == player and player.current_health == starting_health - 8, "detected player is pursued and hit")
	player.position = pursuer.position + Vector2(330, 0)
	await _wait(2)
	_check(pursuer._target == player, "enemy retains its target near detection edge")
	player.position = pursuer.position + Vector2(400, 0)
	await _wait(2)
	_check(pursuer._target == null, "enemy disengages after losing the player")


func _wait(frames: int) -> void:
	for frame in frames:
		await get_tree().physics_frame


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failures += 1
		push_error("A4 check failed: " + description)
