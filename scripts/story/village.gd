extends "res://scripts/story/chapter_world.gd"

const MIRA := preload("res://scripts/story/mira.gd")
const HERBALIST := preload("res://scripts/story/herbalist.gd")
const TARGET := preload("res://scripts/story/practice_target.gd")
const JOURNAL := preload("res://assets/alchemy/Field-Journal-Icon.png")
const SCARF := preload("res://assets/story/Eva-Scarf.png")
const NOTE_PAGE := preload("res://assets/story/pages/Page-Note.png")
const EVA_NOTE := """Little bird,

Old Tobin couldn’t remember his wife’s name this morning.
He’s the third one this month. Nobody else seems to notice.

I’ve gone to the Forest outpost to ask the Lightkeepers
what they know. I’ll be back before the frost.

Wrap it twice while I’m gone.

[i]— Mum[/i]"""
const THORNBOUND := preload("res://scenes/enemies/thornbound.tscn")
const MOTH := preload("res://scenes/enemies/moth.tscn")
const RECIPES := preload("res://scripts/alchemy/potion_recipes.gd")
const PLAYER := preload("res://scripts/player/player.gd")
const LINES := preload("res://scripts/ui/dialogue_lines.gd")
const GRASS := preload("res://assets/environment/village/terrain/Olive-Grass.png")
const PATHS := preload("res://assets/environment/village/terrain/Dirt-Paths-And-Wear.png")
const WOODLAND := preload("res://scripts/story/village_woodland.gd")
const VILLAGE_BOUNDS := Rect2(-982, -748, 2534, 1525.5)
const WORKSHOP := Vector2(790, 255)
const BORDER := Vector2(1194, -525)
const BATTLE_BOUNDS := Rect2(868, -735, 654, 530)

var _mira := MIRA.new()
var _practiced := {}
var _mira_spot: Dictionary
var _journal_spot: Dictionary
var _scarf_spot: Dictionary
var _exit_spot: Dictionary
var _mira_spoken := false
var _herbalist_spoken := false
var _scarf_found := false
var _battle_started := false
var _living := 0
var _village_left := false


func _ready() -> void:
	super._ready()
	add_floor(VILLAGE_BOUNDS, Color("#657044"))
	_add_terrain()
	var woodland := WOODLAND.new()
	woodland.name = "Woodland"
	woodland.build(VILLAGE_BOUNDS, GRASS, 1305.0)
	add_child(woodland)
	player.alchemy.start_story()
	_mira.position = Vector2(-435, 392)
	_mira.leader = player
	add_child(_mira)
	_mira_spot = add_spot(_mira.position, "Talk to Mira", _talk_to_mira)
	var target := TARGET.new()
	target.position = Vector2(-174, 330)
	target.practiced.connect(_on_practiced)
	add_child(target)
	var herbalist := HERBALIST.new()
	herbalist.position = Vector2(264, -354)
	add_child(herbalist)
	add_spot(herbalist.position, "Talk to the herbalist", _talk_to_herbalist)
	_journal_spot = add_spot(WORKSHOP, "Inspect the Field Journal", _read_journal, JOURNAL)
	_scarf_spot = add_spot(Vector2(808, -216), "Inspect Eva’s scarf", _read_scarf, SCARF)
	_exit_spot = add_spot(BORDER, "Inspect the forest border", _leave_village)


func begin(hud, music) -> void:
	super.begin(hud, music)
	show_lines([
		["Mira", "Easy. I found you near the forest border and brought you here."],
		["Aren", "I know my name. I know how to fight. Why did I come back?"],
		["Mira", "Use WASD to walk out into the courtyard. We can talk when you’re steady on your feet."],
	])


func _physics_process(delta: float) -> void:
	_mira_spot.object.global_position = _mira.global_position
	super._physics_process(delta)
	if not _scarf_found or _battle_started or dialogue.is_showing():
		return
	if player.position.distance_squared_to(BORDER) < 180.0 ** 2:
		_start_border_fight()


func default_prompt() -> String:
	if not _practiced.has(PLAYER.Ability.SWORD):
		return "WASD to move  ·  Left click to strike the practice target"
	if not _practiced.has(PLAYER.Ability.LIGHT_SHOT):
		return "Right click to hit the practice target with Light Shot"
	if not _practiced.has(PLAYER.Ability.PULSE):
		return "Q near the practice target to use Lantern Pulse"
	if not _mira_spoken:
		return "Talk to Mira in the courtyard."
	if not _herbalist_spoken:
		return "Find the herbalist by the courtyard."
	if not player.alchemy.book_unlocked:
		return "Look for the Field Journal in the workshop."
	if not _scarf_found:
		return "Inspect the scarf in Mira’s old home."
	if not _battle_started:
		return "Follow Eva’s note to the forest border."
	if _living > 0:
		return "Clear the forest border."
	return "The way into the Forest is clear."


func _on_practiced(ability: int) -> void:
	_practiced[ability] = true


func _talk_to_mira() -> void:
	if _battle_started and _living > 0:
		return
	if _practiced.size() < 3:
		show_lines([["Mira", "Use the target to try your sword, Light Shot, and Lantern Pulse. We’re safe here."]])
		return
	if not _mira_spoken:
		_mira_spoken = true
		_mira.following = true
		show_lines([
			["Mira", "I found you by the old forest gate. Your lantern spoke while you were unconscious."],
			["Aren", "What did it say?"],
			["Mira", "It told you to return to the beacon. The herbalist might know why."],
		])
	else:
		show_lines([["Mira", "I’ll stay with you until we reach the forest border."]])


func _talk_to_herbalist() -> void:
	if _battle_started and _living > 0:
		return
	if not _mira_spoken:
		show_lines([["Herbalist", "Talk to Mira first. She was there when we brought you in."]])
		return
	_herbalist_spoken = true
	show_lines([
		["Herbalist", "That’s a Lightkeeper’s lantern. Try the old workshop just east of here."],
		["Herbalist", "Gather the green sprigs while you’re there. Someone used to make a healing brew from them."],
	])


func _read_journal() -> void:
	if _battle_started and _living > 0:
		return
	if not _herbalist_spoken:
		show_lines([["Aren", "I should ask the herbalist what this workshop was used for."]])
		return
	if player.alchemy.book_unlocked:
		show_lines([["Aren", "My Field Journal. I can open it with B and mix Mend from one herb."]])
		return
	player.alchemy.learn_recipe(RECIPES.Kind.MEND)
	add_pickup(HERB, WORKSHOP + Vector2(-90, 77))
	add_pickup(HERB, WORKSHOP + Vector2(-27, 115))
	add_pickup(SHARD, WORKSHOP + Vector2(120, 17))
	_journal_spot.prompt = "Read the Field Journal"
	show_item(JOURNAL, "Field Journal", [
		["Aren", "My Field Journal. The first page has a recipe for Mend."],
		["Mira", "Take a sprig and try it. That glow beside the broken lantern is a Light Shard."],
		["Aren", "I can open the journal with B. Eva’s scarf might still be at your old house."],
	])


func _read_scarf() -> void:
	if _battle_started and _living > 0:
		return
	if not player.alchemy.book_unlocked:
		show_lines([["Aren", "Let’s look in the workshop first."]])
		return
	if _scarf_found:
		_read_eva_note([["Mira", "The note points to the old Forest outpost. The border is northeast."]])
		return
	_scarf_found = true
	_exit_spot.prompt = "Approach the forest border"
	show_item(SCARF, "Eva’s Scarf", LINES.SCENES["route_scarf"], _read_eva_note.bind([
		["Mira", "There’s a note under the lid. She went to the Forest outpost to ask why people were forgetting things."],
	]))


func _read_eva_note(lines: Array) -> void:
	show_item(SCARF, "For Mira", lines, Callable(), NOTE_PAGE, EVA_NOTE)


func _start_border_fight() -> void:
	_battle_started = true
	_living = 2
	_mira.scared = true
	_exit_spot.prompt = "The monsters are blocking the Forest"
	_music.set_combat(true)
	var encounters := [THORNBOUND, MOTH]
	for i in encounters.size():
		var enemy = encounters[i].instantiate()
		enemy.position = BORDER + Vector2(-105 + 190 * i, -34)
		enemy.set_target(player)
		enemy.player_detection_range = 700.0
		add_child(enemy)
		enemy.stay_in_encounter(BATTLE_BOUNDS)
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)


func _on_enemy_died(at: Vector2) -> void:
	_living -= 1
	add_pickup(SHARD, at)
	if _living == 0:
		_mira.scared = false
		_music.set_combat(false)
		_exit_spot.prompt = "Enter the Forest"


func _leave_village() -> void:
	if _village_left:
		return
	if not _scarf_found:
		show_lines([["Aren", "I still need to find out where Eva went."]])
		return
	if not _battle_started:
		_start_border_fight()
		return
	if _living > 0:
		return
	_village_left = true
	_mira.following = false
	show_lines([
		["Mira", "I’ll stay here and help close the gate. Find the outpost, Aren."],
	], func(): advanced.emit("forest"))


func _add_terrain() -> void:
	var terrain_scale := VILLAGE_BOUNDS.size / PATHS.get_size()
	var grass := Sprite2D.new()
	grass.name = "Grass"
	grass.texture = GRASS
	grass.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	grass.region_enabled = true
	grass.region_rect = Rect2(Vector2.ZERO, PATHS.get_size())
	grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grass.centered = false
	grass.position = VILLAGE_BOUNDS.position
	grass.scale = terrain_scale
	grass.z_index = -9
	add_child(grass)

	var paths := Sprite2D.new()
	paths.name = "PathsAndWear"
	paths.texture = PATHS
	paths.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paths.centered = false
	paths.position = VILLAGE_BOUNDS.position
	paths.scale = terrain_scale
	paths.z_index = -8
	add_child(paths)
