extends "res://scripts/story/chapter_world.gd"

const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const OUTPOST := preload("res://assets/story/Outpost-Record.png")
const LANTERN_PAGE := preload("res://assets/story/Recipe-Lantern.png")
const BRAMBLE_PAGE := preload("res://assets/story/Recipe-Bramble.png")
const SPEED_PAGE := preload("res://assets/story/Recipe-Speed.png")
const SEAL := preload("res://assets/story/Lightkeeper-Seal.png")
const ORDER := preload("res://assets/story/Signed-Order.png")
const RECORD_PAGE := preload("res://assets/story/pages/Page-Record.png")
const RECIPE_PAGE := preload("res://assets/story/pages/Page-Recipe.png")
const ORDER_PAGE := preload("res://assets/story/pages/Page-Order.png")
const OUTPOST_WRITING := """[center][i]Memories given to the beacon[/i][/center]
Given freely: the winter my brother drowned.  [i]— Hollis Ware[/i]
Given freely: the year the harvest failed.  [i]— Tamsin Reed[/i]
Given freely: my father’s last words.  [i]— Jory Cole[/i]
Given: the fever year.  [i]— B. Marsh[/i]
Oren Pike
Wenna Pike
Ada Pike
Lisbet Hale
Corwin Hale"""
const ORDER_WRITING := """By authority of the beacon, the Lightkeepers will take
the memories of every Village household, starting with
the oldest. Signatures are no longer needed.
The light has to be kept burning.

Anyone who asks questions at the outpost
is to be

[i]— Aren, Lightkeeper[/i]"""
const RECIPE_NOTES := {
	RECIPES.Kind.LANTERN: "Stir the shard in until the brew holds its glow.",
	RECIPES.Kind.BRAMBLE: "Crush the herbs with the shard. Let it thicken.",
	RECIPES.Kind.SPEED: "Shake hard. Drink it before the shard settles.",
}
const ENVIRONMENT :=preload("res://scripts/story/forest_environment.gd")
const ROUTE := preload("res://scripts/story/forest_route.gd")
const REWARD_SIZE := 1.3
const FOREST_DARKNESS := Color(0.12, 0.14, 0.2)
const LANTERN_LIGHT := Color(0.62, 0.82, 1.0)
## Light radius is about 128 px times this.
const LANTERN_REACH := 1.25
const THORNBOUND := preload("res://scenes/enemies/thornbound.tscn")
const MOTH := preload("res://scenes/enemies/moth.tscn")
const GOLEM := preload("res://scenes/enemies/golem.tscn")
const ENEMY_BASE := preload("res://scripts/enemies/enemy_base.gd")

const ENCOUNTERS := [
	[[THORNBOUND, THORNBOUND]],
	[[THORNBOUND, THORNBOUND, THORNBOUND]],
	[[THORNBOUND, MOTH, MOTH, MOTH]],
	[[GOLEM, MOTH, MOTH, MOTH]],
	[[GOLEM, THORNBOUND, THORNBOUND, THORNBOUND]],
	[[GOLEM, THORNBOUND, MOTH, THORNBOUND, GOLEM]],
	[
		[GOLEM, GOLEM, MOTH, GOLEM, MOTH],
		[THORNBOUND, THORNBOUND, THORNBOUND, THORNBOUND, THORNBOUND],
		[GOLEM, MOTH, MOTH, GOLEM, MOTH, MOTH, MOTH],
	],
]
const SPAWN_OFFSETS: Array[Vector2] = [
	Vector2(110, 0), Vector2(22, -112), Vector2(2, 115), Vector2(175, 107),
	Vector2(-115, 15), Vector2(174, -111), Vector2(-110, -117),
]

enum StageState { APPROACH, FIGHTING, REWARD }

var _stage := 0
var _wave := 0
var _state := StageState.APPROACH
var _living := 0
var _rewards: Array[Dictionary] = []
var _gate := StaticBody2D.new()
var _landmarks: Node
var _lantern: PointLight2D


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
	add_pickup(SHARD, Vector2(ROUTE.extend_x(1030.0), 27.0))


func prepare_preview() -> void:
	player.alchemy.start_story()
	player.alchemy.learn_recipe(RECIPES.Kind.MEND)


func default_prompt() -> String:
	if _stage >= ENCOUNTERS.size():
		return ""
	match _state:
		StageState.FIGHTING:
			return "Clear the woods  ·  %d remaining" % _living
		StageState.REWARD:
			return "%s ahead." % _rewards[_stage].prompt
		_:
			return "Follow the trail to the next clearing."


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_lantern.position = player.lantern_point()
	if _music == null or dialogue.is_showing() or _stage >= ENCOUNTERS.size():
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
	var line := SegmentShape2D.new()
	line.a = Vector2(0.0, ROUTE.BOUNDS.position.y - 32.0)
	line.b = Vector2(0.0, ROUTE.BOUNDS.end.y + 32.0)
	var collider := CollisionShape2D.new()
	collider.shape = line
	_gate.add_child(collider)
	_gate.position.x = ROUTE.CLEARINGS[0].end.x + 32.0
	add_child(_gate)


## An invisible barrier keeps Aren from going on until the current task is done.
func _move_gate(x: float) -> void:
	_gate.position.x = x


func _start_fight() -> void:
	_state = StageState.FIGHTING
	_wave = 0
	_music.set_combat(true)
	_spawn_wave()


func _spawn_wave() -> void:
	var clearing := ROUTE.CLEARINGS[_stage]
	var group: Array = ENCOUNTERS[_stage][_wave]
	_living = group.size()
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
	if _wave + 1 < ENCOUNTERS[_stage].size():
		_wave += 1
		_spawn_wave.call_deferred()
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
	if _stage < ENCOUNTERS.size():
		_move_gate.call_deferred(ROUTE.CLEARINGS[_stage].end.x + 32.0)
	action.call()


func _read_outpost() -> void:
	show_item(OUTPOST, "Outpost Record", [
		["Aren", "They kept memories in the beacon. People signed these first pages."],
		["Aren", "Then the signatures stop. The names keep going."],
	], Callable(), RECORD_PAGE, OUTPOST_WRITING)


func _read_recipe(kind: int) -> void:
	var recipe: Dictionary = RECIPES.RECIPES[kind]
	player.alchemy.learn_recipe(kind)
	var pages := {RECIPES.Kind.LANTERN: LANTERN_PAGE, RECIPES.Kind.BRAMBLE: BRAMBLE_PAGE,
		RECIPES.Kind.SPEED: SPEED_PAGE}
	show_item(pages[kind], recipe.name,
		[["Aren", "A recipe for %s. I’ll put it in my Field Journal." % recipe.name]],
		Callable(), RECIPE_PAGE, _recipe_writing(kind))


## The page text is built from the recipe data, so it always matches the Potion Book.
func _recipe_writing(kind: int) -> String:
	var recipe: Dictionary = RECIPES.RECIPES[kind]
	var needs := "%d healing herb%s" % [recipe.herbs, "" if recipe.herbs == 1 else "s"]
	if recipe.shards > 0:
		needs += " and %d Light Shard%s" % [recipe.shards, "" if recipe.shards == 1 else "s"]
	return "[center][i]%s[/i][/center]\n\n[i]You will need:[/i]  %s.\n\n[i]Drink it:[/i]  %s\n[i]Throw it:[/i]  %s\n\n[right][i]— copied for the outpost stores[/i][/right]" % [
		RECIPE_NOTES[kind], needs, recipe.drink, recipe.throw]


func _take_seal() -> void:
	show_item(SEAL, "Lightkeeper Seal", [["Aren", "A Lightkeeper seal. This broken ring should match the lock at the Ruins."]])


func _read_order() -> void:
	show_item(ORDER, "Order of the Lightkeepers", [
		["Aren", "An order to take memories from the Village. That’s my hand. I signed it."],
		["Voice", "Leave the paper. The beacon is waiting."],
	], Callable(), ORDER_PAGE, ORDER_WRITING)


## Aren sets the seal in the door; the Ruins load once it has opened.
func _leave_forest() -> void:
	player.set_controls_enabled(false)
	player.velocity = Vector2.ZERO
	_hud.set_prompt("")
	_landmarks.open_ruins_door(func() -> void: advanced.emit("ruins"))


## The woods are dark between flashes from Aren's lantern.
func _add_lighting() -> void:
	var darkness := CanvasModulate.new()
	darkness.name = "Darkness"
	darkness.color = FOREST_DARKNESS
	add_child(darkness)
	_lantern = _light(LANTERN_LIGHT, LANTERN_REACH, 1.4)
	_lantern.name = "LanternLight"
	_lantern.position = player.lantern_point()
	player.add_child(_lantern)
	player.light_shot_launched.connect(_light_shot)
	player.lantern_pulsed.connect(_light_pulse)


func _light_shot(projectile: Node2D) -> void:
	var glow := _light(LANTERN_LIGHT, 0.528, 1.65)
	glow.name = "LightShotGlow"
	projectile.add_child(glow)


func _light_pulse(origin: Vector2, radius: float, duration: float) -> void:
	var reach := radius * 2.0 / 256.0
	var flash := _light(LANTERN_LIGHT, reach * 0.36, 2.2)
	flash.name = "LanternPulseGlow"
	add_child(flash)
	flash.global_position = origin
	var fade := flash.create_tween()
	fade.tween_property(flash, "texture_scale", reach, 0.09)
	fade.tween_property(flash, "energy", 0.0, duration - 0.09)
	fade.tween_callback(flash.queue_free)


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
