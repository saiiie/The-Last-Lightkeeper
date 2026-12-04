extends Node

## Headless Forest checks: run with `-- --verify-c1`.
## Confirms the set dressing is placed and never blocks the trail or rewards.

const FOREST := preload("res://scenes/story/forest.tscn")
const ROUTE := preload("res://scripts/story/forest_route.gd")
const PLAYER_RADIUS := 16.0

var _failures := 0


func _ready() -> void:
	if not "--verify-c1" in OS.get_cmdline_user_args():
		return
	var forest := FOREST.instantiate()
	add_child(forest)
	for i in 3:
		await get_tree().physics_frame
	var landmarks := forest.get_node_or_null("ForestEnvironment/Landmarks")
	_check(landmarks != null and landmarks.get_child_count() > 30, "set dressing is placed")
	var space: PhysicsDirectSpaceState2D = forest.get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PLAYER_RADIUS
	query.shape = circle
	query.collision_mask = 1
	var blocked := []
	var x := ROUTE.BOUNDS.position.x + 40.0
	while x < ROUTE.BOUNDS.end.x - 40.0:
		if _blocked(space, query, Vector2(x, ROUTE.trail_y(x))):
			blocked.append(int(x))
		x += 16.0
	_check(blocked.is_empty(), "trail is clear of props (blocked at %s)" % [blocked])
	for spot: Vector2 in ROUTE.REWARD_SPOTS:
		_check(not _blocked(space, query, spot + Vector2(0, 40)), "reward at %s is reachable" % spot)
	_check(forest.get_node_or_null("Darkness") is CanvasModulate, "forest is dark")
	_check(forest.get_node_or_null("Player/LanternLight") is PointLight2D, "Aren's lantern lights the way")
	var gate := forest.get_node("ForestGate")
	var visible_parts := gate.get_children().filter(func(child: Node) -> bool: return child is CanvasItem and not child is CollisionShape2D)
	_check(visible_parts.is_empty(), "the gate is invisible")
	var lights := forest.find_children("*", "PointLight2D", true, false)
	_check(lights.all(func(light: Node) -> bool: return light.get_parent().name == "Player"), "the lantern is the only light")
	if _failures == 0:
		print("C1 Forest dressing checks passed")
	get_tree().quit(0 if _failures == 0 else 1)


func _blocked(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, at: Vector2) -> bool:
	query.transform = Transform2D(0.0, at)
	for hit in space.intersect_shape(query, 8):
		var body: Node = hit.collider
		if body.name != "ForestGate" and not body.is_in_group("player") and body.get_parent().name == "Landmarks":
			return true
		if body.get_parent() != null and body.get_parent().name == "ForestEnvironment" and body is StaticBody2D:
			return true
	return false


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failures += 1
		push_error("C1 check failed: " + description)
