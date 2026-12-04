extends "res://scripts/story/chapter_world.gd"

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const OUTPOST := preload("res://assets/story/Outpost-Record.png")
const LANTERN_PAGE := preload("res://assets/story/Recipe-Lantern.png")
const BRAMBLE_PAGE := preload("res://assets/story/Recipe-Bramble.png")
const SPEED_PAGE := preload("res://assets/story/Recipe-Speed.png")
const SEAL := preload("res://assets/story/Lightkeeper-Seal.png")
const ORDER := preload("res://assets/story/Signed-Order.png")
const ENVIRONMENT := preload("res://scripts/story/forest_environment.gd")
const ROUTE := preload("res://scripts/story/forest_route.gd")
const BRAMBLE := preload("res://assets/environment/forest/undergrowth/Bramble.png")
const REWARD_SIZE := 1.3
const FOREST_DARKNESS := Color(0.2, 0.23, 0.31)
const LANTERN_LIGHT := Color(1.0, 0.86, 0.6)
const REWARD_LIGHT := Color(0.95, 0.85, 0.65)
const THORNBOUND := preload("res://scenes/enemies/thornbound.tscn")
const MOTH := preload("res://scenes/enemies/moth.tscn")
const GOLEM := preload("res://scenes/enemies/golem.tscn")
const ENEMY_BASE := preload("res://scripts/enemies/enemy_base.gd")

const GROUPS := [
	[THORNBOUND],
	[THORNBOUND, THORNBOUND],
	[THORNBOUND, MOTH],
	[THORNBOUND, MOTH, THORNBOUND],
	[GOLEM, THORNBOUND, THORNBOUND],
	[GOLEM, MOTH, THORNBOUND],
	[GOLEM, MOTH, THORNBOUND, THORNBOUND],
]
const SPAWN_OFFSETS: Array[Vector2] = [
	Vector2(110, 0), Vector2(22, -112), Vector2(2, 115), Vector2(175, 107),
]

enum StageState { APPROACH, FIGHTING, REWARD }

var _stage := 0
var _state := StageState.APPROACH
var _living := 0
var _rewards: Array[Dictionary] = []
var _gate := StaticBody2D.new()
var _gate_tween: Tween
var _landmarks: Node


func _ready() -> void:
	super._ready()
	add_floor(ROUTE.BOUNDS, Color("#2d423e"))
	var environment := ENVIRONMENT.new()
	environment.name = "ForestEnvironment"
	add_child(environment)
	_landmarks = environment.get_node("Landmarks")
	_add_reward(ROUTE.REWARD_SPOTS[0], "Read the outpost record", _read_outpost, OUTPOST)
	_add_reward(ROUTE.REWARD_SPOTS[1], "Read the Lantern Tonic recipe",
		_read_recipe.bind(RECIPES.Kind.LANTERN), LANTERN_PAGE)
	_add_reward(ROUTE.REWARD_SPOTS[2], "Read the Bramble Brew recipe",
		_read_recipe.bind(RECIPES.Kind.BRAMBLE), BRAMBLE_PAGE)
	_add_reward(ROUTE.REWARD_SPOTS[3], "Read the Speed Tonic recipe",
		_read_recipe.bind(RECIPES.Kind.SPEED), SPEED_PAGE)
	_add_reward(ROUTE.REWARD_SPOTS[4], "Inspect the Lightkeeper seal", _take_seal, SEAL)
	_add_reward(ROUTE.REWARD_SPOTS[5], "Read the signed order", _read_order, ORDER)
	_add_reward(ROUTE.REWARD_SPOTS[6], "Open the Ruins", _leave_forest)
	_add_gate()
	_add_lighting()


func begin(hud, music) -> void:
	super.begin(hud, music)
	add_pickup(HERB, Vector2(-34, 66))
	add_pickup(SHARD, Vector2(1030, 27))


func prepare_preview() -> void:
	player.alchemy.start_story()
	player.alchemy.learn_recipe(RECIPES.Kind.MEND)


func default_prompt() -> String:
	match _state:
		StageState.FIGHTING:
			return "Clear the woods  ·  %d remaining" % _living
		StageState.REWARD:
			return "%s ahead." % _rewards[_stage].prompt
		_:
			return "Follow the trail to the next clearing."


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _music == null or dialogue.is_showing() or _stage >= GROUPS.size():
		return
	if _state == StageState.APPROACH and player.position.x >= ROUTE.CLEARINGS[_stage].position.x:
		_start_fight()


func _add_reward(at: Vector2, prompt: String, action: Callable, art: Texture2D = null) -> void:
	var lift: float = _landmarks.surface_tops.get(_rewards.size(), 0.0)
	var spot := add_spot(at, prompt, _reveal.bind(_rewards.size(), action), art, REWARD_SIZE, lift)
	spot.object.hide()
	# ChapterWorld only searches registered spots, so hidden rewards cannot receive input.
	_spots.erase(spot)
	_rewards.append(spot)


func _add_gate() -> void:
	_gate.name = "ForestGate"
	_gate.collision_mask = 0
	_gate.y_sort_enabled = true
	var line := SegmentShape2D.new()
	line.a = Vector2(0.0, ROUTE.BOUNDS.position.y - 32.0)
	line.b = Vector2(0.0, ROUTE.BOUNDS.end.y + 32.0)
	var collider := CollisionShape2D.new()
	collider.shape = line
	_gate.add_child(collider)

	# A wall of thorns grows across the trail until the clearing's reward is claimed.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var y := ROUTE.BOUNDS.position.y
	while y <= ROUTE.BOUNDS.end.y + 40.0:
		var thorns := Sprite2D.new()
		thorns.texture = BRAMBLE
		thorns.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		thorns.offset.y = -BRAMBLE.get_height() * 0.5
		thorns.position = Vector2(rng.randf_range(-20.0, 20.0), y)
		thorns.scale = Vector2.ONE * rng.randf_range(2.4, 2.9)
		thorns.flip_h = rng.randf() < 0.5
		thorns.modulate = Color(0.78, 0.82, 0.78)
		_gate.add_child(thorns)
		y += rng.randf_range(48.0, 62.0)
	_gate.position.x = ROUTE.CLEARINGS[0].end.x + 32.0
	add_child(_gate)


## The thorns wither, then regrow at the next stop along the trail.
func _move_gate(x: float) -> void:
	if _gate_tween != null:
		_gate_tween.kill()
	_gate_tween = _gate.create_tween()
	_gate_tween.tween_property(_gate, "modulate", Color(0.45, 0.32, 0.22, 0.0), 0.7)
	_gate_tween.tween_callback(func() -> void: _gate.position.x = x)
	_gate_tween.tween_property(_gate, "modulate", Color.WHITE, 0.5)


func _start_fight() -> void:
	_state = StageState.FIGHTING
	var clearing := ROUTE.CLEARINGS[_stage]
	var group: Array = GROUPS[_stage]
	_living = group.size()
	_music.set_combat(true)
	for i in group.size():
		var enemy := group[i].instantiate() as ENEMY_BASE
		enemy.position = clearing.get_center() + SPAWN_OFFSETS[i]
		enemy.player_detection_range = 1000.0
		enemy.set_target(player)
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
		add_child(enemy)
		enemy.stay_in_encounter(clearing.grow(135.0))


func _on_enemy_died(at: Vector2) -> void:
	_living -= 1
	if _living > 0:
		return
	_state = StageState.REWARD
	_music.set_combat(false)
	add_pickup(SHARD, at)
	add_pickup(HERB, ROUTE.CLEARINGS[_stage].get_center() + Vector2(120.0, 34.0))
	var spot := _rewards[_stage]
	spot.object.show()
	_spots.append(spot)
	var gate_x := minf(spot.object.position.x + 140.0, ROUTE.BOUNDS.end.x - 42.0)
	_move_gate.call_deferred(gate_x)


func _reveal(stage: int, action: Callable) -> void:
	if stage != _stage or _state != StageState.REWARD:
		return
	var spot := _rewards[stage]
	_spots.erase(spot)
	spot.object.hide()
	_stage += 1
	_state = StageState.APPROACH
	if _stage < GROUPS.size():
		_move_gate.call_deferred(ROUTE.CLEARINGS[_stage].end.x + 32.0)
	action.call()


func _read_outpost() -> void:
	show_lines([
		["Aren", "They kept memories in the beacon. People signed these first pages."],
		["Aren", "Then the signatures stop. The names keep going."],
	])


func _read_recipe(kind: int) -> void:
	var recipe: Dictionary = RECIPES.RECIPES[kind]
	player.alchemy.learn_recipe(kind)
	show_lines([["Aren", "A recipe for %s. I’ll put it in my Field Journal." % recipe.name]])


func _take_seal() -> void:
	show_lines([["Aren", "A Lightkeeper seal. This broken ring should match the lock at the Ruins."]])


func _read_order() -> void:
	show_lines([
		["Aren", "An order to take memories from the Village. That’s my hand. I signed it."],
		["Voice", "Leave the paper. The beacon is waiting."],
	])


func _leave_forest() -> void:
	advanced.emit("ruins")


## The woods are dark; Aren's lantern is the main light, with a few warm
## lights left at the outpost and on each reward.
func _add_lighting() -> void:
	var darkness := CanvasModulate.new()
	darkness.name = "Darkness"
	darkness.color = FOREST_DARKNESS
	add_child(darkness)
	var lantern := _light(LANTERN_LIGHT, 2.6, 1.15)
	lantern.name = "LanternLight"
	lantern.position = Vector2(0, -34)
	player.add_child(lantern)
	var outpost_lamp := _light(LANTERN_LIGHT, 1.1, 0.8)
	outpost_lamp.position = ROUTE.REWARD_SPOTS[0] + Vector2(-60, -90)
	add_child(outpost_lamp)
	for spot: Dictionary in _rewards:
		spot.object.add_child(_light(REWARD_LIGHT, 0.7, 0.7))


func _light(color: Color, reach: float, energy: float) -> PointLight2D:
	var glow := GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var falloff := Gradient.new()
	falloff.set_color(0, Color.WHITE)
	falloff.set_color(1, Color(1, 1, 1, 0))
	falloff.add_point(0.45, Color(1, 1, 1, 0.55))
	glow.gradient = falloff
	var light := PointLight2D.new()
	light.texture = glow
	light.texture_scale = reach
	light.energy = energy
	light.color = color
	return light
