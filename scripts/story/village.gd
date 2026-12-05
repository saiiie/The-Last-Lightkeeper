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
const LANTERN_POST := preload("res://assets/environment/village/props/Lantern-Post.png")
const OREN_WORK := preload("res://assets/story/Oren-Work.png")
const ADA_WORK := preload("res://assets/story/Ada-Work.png")
const NESSA_WORK := preload("res://assets/story/Nessa-Work.png")
const VILLAGE_DARKNESS := Color(0.22, 0.24, 0.32)
const WINDOW_CENTERS := {
	"NorthwestCottage": Vector2(-56, -68),
	"LivedInCottage": Vector2(-64, -88),
	"CourtyardCottage": Vector2(-64, -88),
	"StartingCottage": Vector2(19, -94),
	"HerbalistShop": Vector2(-99, -102),
}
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
var _practicing_throw := false
var _border_enemies: Array[Node2D] = []
var _living := 0
var _village_left := false
enum VillageInquiry { OREN, ADA, NESSA, COTTAGE, DONE }

var _village_inquiry := VillageInquiry.OREN
var _aren_light: PointLight2D


func _ready() -> void:
	super._ready()
	add_floor(VILLAGE_BOUNDS, Color("#657044"))
	_add_terrain()
	_add_lighting()
	var woodland := WOODLAND.new()
	woodland.name = "Woodland"
	woodland.build(VILLAGE_BOUNDS, GRASS, 1305.0)
	add_child(woodland)
	player.alchemy.start_story()
	player.alchemy.practice_bottle_landed.connect(_on_practice_bottle_landed)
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
	_add_village_residents()


func _add_village_residents() -> void:
	_add_neighbor("Oren", Vector2(-380, -344), OREN_WORK, [
		["Oren", "One more armful. The family in the broken cottage always needs kindling."],
		["Aren", "Did they come back after the darkness?"],
		["Oren", "I left their wood by the door this morning. Same as yesterday. Someone must be taking it in."],
	])
	_add_neighbor("Ada", Vector2(-760, -13), ADA_WORK, [
		["Ada", "I pick these for the family who lived in the broken cottage."],
		["Aren", "When did they leave?"],
		["Ada", "The night the darkness came. I remember putting flowers by the door after. I can’t remember their names."],
	])
	_add_neighbor("Nessa", Vector2(333, 637), NESSA_WORK, [
		["Nessa", "Watch your feet. I sweep this doorstep every evening."],
		["Aren", "Did the darkness reach this far?"],
		["Nessa", "We wouldn’t leave our rooms for weeks. The Lightkeepers said they could take away what made us afraid. I remember saying yes. I wish I remembered what I gave them."],
	])
	add_spot(Vector2(185, 672), "Inspect the damaged cottage", _inspect_damaged_cottage)
	add_spot(Vector2(916, -205), "Inspect Eva’s house", _inspect_evas_house)


func _add_neighbor(speaker: String, at: Vector2, sheet: Texture2D, lines: Array) -> void:
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 4.0)
	for column in 4:
		var cel := AtlasTexture.new()
		cel.atlas = sheet
		cel.filter_clip = true
		cel.region = Rect2(column * 48, 0, 48, 48)
		frames.add_frame(&"default", cel, 1.5 if column == 0 else 1.0)
	var neighbor := AnimatedSprite2D.new()
	neighbor.name = speaker
	neighbor.position = at
	neighbor.sprite_frames = frames
	neighbor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	neighbor.offset.y = -20.0
	neighbor.scale = Vector2(2.25, 2.25)
	add_child(neighbor)
	neighbor.play()
	add_spot(at, "Talk to " + speaker, _talk_to_neighbor.bind(speaker, lines))


func _talk_to_neighbor(speaker: String, lines: Array) -> void:
	if _battle_started and _living > 0:
		return
	if not _herbalist_spoken:
		show_lines([["Aren", "I should speak to the herbalist first."]])
		return
	var step: int = {"Oren": VillageInquiry.OREN, "Ada": VillageInquiry.ADA, "Nessa": VillageInquiry.NESSA}[speaker]
	if step > _village_inquiry:
		show_lines([["Aren", _inquiry_prompt()]])
		return
	var conversation := lines.duplicate()
	if step == _village_inquiry:
		match step:
			VillageInquiry.OREN:
				conversation.append_array([
					["Aren", "You leave the wood without seeing anyone?"],
					["Oren", "Ask Ada by the flowers west of here. She might have seen someone at the door."],
				])
				_village_inquiry = VillageInquiry.ADA
			VillageInquiry.ADA:
				conversation.append_array([
					["Aren", "Oren left wood there this morning. If the family moved away, who took it in?"],
					["Ada", "Nessa sweeps by the cottage down south. She might know."],
				])
				_village_inquiry = VillageInquiry.NESSA
			VillageInquiry.NESSA:
				conversation.append_array([
					["Aren", "I wonder what else we all forgot that night."],
					["Nessa", "Look at the cottage door. From here it looks fine, but go closer."],
				])
				_village_inquiry = VillageInquiry.COTTAGE
	show_lines(conversation)


func _inquiry_prompt() -> String:
	match _village_inquiry:
		VillageInquiry.OREN:
			return "Find Oren by the northwest cottage."
		VillageInquiry.ADA:
			return "Find Ada by the west flower bed."
		VillageInquiry.NESSA:
			return "Talk to Nessa beside the damaged cottage to the south."
		VillageInquiry.COTTAGE:
			return "Inspect the damaged cottage’s doorstep."
	return ""


func _inspect_damaged_cottage() -> void:
	if _battle_started and _living > 0:
		return
	if not _herbalist_spoken:
		show_lines([["Aren", "I should speak to the herbalist first."]])
		return
	if _village_inquiry < VillageInquiry.COTTAGE:
		show_lines([["Aren", _inquiry_prompt()]])
		return
	var lines := [
		["Aren", "There’s soot on the inside of the shutters. The door was braced from within."],
		["Aren", "Fresh firewood and flowers, just like they said. I still can’t remember the family."],
	]
	if _village_inquiry == VillageInquiry.COTTAGE:
		_village_inquiry = VillageInquiry.DONE
		lines.append_array([
			["Aren", "Wait. I remember Eva finding me at my workbench with my hands covered in soot."],
			["Eva", "Write it down in that field journal of yours. You always think you’ll remember after you’ve washed your hands."],
			["Aren", "My Field Journal. If I left it at the old workshop, it might tell me what I was doing here."],
		])
	show_lines(lines)


func _inspect_evas_house() -> void:
	if _battle_started and _living > 0:
		return
	if _mira_spoken:
		show_lines([
			["Aren", "There are height marks on both sides of the doorframe."],
			["Mira", "One side was mine. Eva said it was only fair if she stood still and let me mark hers too."],
			["Mira", "I knew this was our house. I didn’t remember the marks until I saw them."],
		])
	else:
		show_lines([["Aren", "Two rows of height marks. One runs up the doorframe. The other barely changes."]])


func _add_lighting() -> void:
	var darkness := CanvasModulate.new()
	darkness.name = "VillageDarkness"
	darkness.color = VILLAGE_DARKNESS
	add_child(darkness)

	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.32, 0.7, 1.0])
	falloff.colors = PackedColorArray([
		Color.WHITE, Color(1, 1, 1, 0.68), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0),
	])
	var glow := GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = falloff

	_aren_light = PointLight2D.new()
	_aren_light.name = "LanternLight"
	_aren_light.texture = glow
	_aren_light.color = Color(0.62, 0.82, 1.0)
	_aren_light.texture_scale = 1.25
	_aren_light.energy = 1.4
	_aren_light.position = player.lantern_point()
	player.add_child(_aren_light)

	for building_name: String in WINDOW_CENTERS:
		var building := $Buildings.get_node(building_name) as Node2D
		var center: Vector2 = WINDOW_CENTERS[building_name]
		_add_warm_light("WindowGlow", glow, building, center, 1.28, 0.95)
	for prop in $Props.get_children():
		var lantern := prop as Sprite2D
		if lantern == null or lantern.texture != LANTERN_POST:
			continue
		var flame := Vector2(-8.0 if lantern.flip_h else 8.0, -21.0)
		_add_warm_light("LanternGlow", glow, lantern, flame, 0.76, 1.18)


func _add_warm_light(light_name: String, glow: Texture2D, host: Node2D, center: Vector2,
		reach: float, energy: float) -> void:
	var light := PointLight2D.new()
	light.name = light_name
	light.texture = glow
	light.color = Color(1.0, 0.62, 0.32)
	light.energy = energy
	light.texture_scale = reach
	light.position = center
	host.add_child(light)


func begin(hud, music) -> void:
	super.begin(hud, music)
	show_lines([
		["Mira", "Easy. I found you near the forest border and brought you here."],
		["Aren", "I know my name. I know how to fight. Why did I come back?"],
		["Mira", "Try walking out to the courtyard. There’s a practice target by the path."],
		["Aren", "That sounds familiar. I can almost hear Eva at the practice yard."],
		["Eva", "Start with one good swing, Aren. Then try the lantern. You’ve got time."],
		["Aren", "One swing. I can do that."],
	])


func _physics_process(delta: float) -> void:
	_aren_light.position = player.lantern_point()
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
	if _village_inquiry != VillageInquiry.DONE:
		return _inquiry_prompt()
	if not player.alchemy.book_unlocked:
		return "Look for the Field Journal in the workshop east of the courtyard."
	if not _scarf_found:
		return "Inspect the scarf in Mira’s old home."
	if not _battle_started:
		return "Follow Eva’s note to the forest border."
	if _practicing_throw:
		return "T to ready the practice bottle  ·  Aim at a monster and left click"
	if _living > 0:
		return "Clear the forest border."
	return "The way into the Forest is clear."


func _on_practiced(ability: int) -> void:
	if _practiced.has(ability):
		return
	var previous_prompt := default_prompt()
	_practiced[ability] = true
	if _hud == null or dialogue.is_showing() or previous_prompt == default_prompt():
		return
	if _practiced.size() == 3:
		show_lines([
			["Aren", "My hands remember all three. I wish the rest came back that easily."],
			["Mira", "Come talk to me when you’re ready. I can tell you what happened at the gate."],
		])
	elif not _practiced.has(PLAYER.Ability.LIGHT_SHOT):
		show_lines([
			["Aren", "The sword feels right. What did Eva have me try next?"],
			["Eva", "Take a step back. Let the lantern send a shot into the target."],
		])
	else:
		show_lines([
			["Aren", "I remember how the light feels just before it leaves the lantern."],
			["Eva", "Now try a pulse. Stand close enough to feel it come back through your boots."],
		])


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
			["Mira", "It told you to return to the beacon."],
			["Aren", "Has anyone here seen a lantern do that before?"],
			["Mira", "Ask the herbalist. Their shop is north of the courtyard."],
		])
	else:
		show_lines([["Mira", "I’ll stay with you until we reach the forest border."]])


func _talk_to_herbalist() -> void:
	if _battle_started and _living > 0:
		return
	if not _mira_spoken:
		show_lines([["Herbalist", "Talk to Mira first. She was there when we brought you in."]])
		return
	if _herbalist_spoken:
		var reminder := _inquiry_prompt()
		if reminder.is_empty():
			reminder = "The old workshop is east of the courtyard. Look for green sprigs while you’re there."
		show_lines([["Herbalist", reminder]])
		return
	_herbalist_spoken = true
	player.add_herbs(3)
	show_lines([
		["Herbalist", "That’s a Lightkeeper’s lantern. Here, take three sprigs. A Lightkeeper should always carry a few."],
		["Aren", "Thank you. I’ll save them for the road."],
		["Herbalist", "Oren used to bring kindling to your workshop. He might remember you."],
		["Aren", "Eva told me what to do when I couldn’t make sense of something. I remember that much."],
		["Eva", "Ask the people who were there, Aren. Someone might remember the bit you’re missing."],
		["Aren", "Then I’ll start with Oren. Where can I find him?"],
		["Herbalist", "By the northwest cottage. You’ll hear him chopping."],
	])


func _read_journal() -> void:
	if _battle_started and _living > 0:
		return
	if not _herbalist_spoken:
		show_lines([["Aren", "I should ask the herbalist what this workshop was used for."]])
		return
	if _village_inquiry != VillageInquiry.DONE:
		show_lines([["Aren", _inquiry_prompt()]])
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
		["Aren", "My Field Journal. The first page has a recipe for Mend. There’s a practice bottle tucked beside it, too."],
		["Mira", "The one that makes you dizzy? Keep it. You might need it at the gate."],
		["Mira", "Take a sprig and try it. That glow beside the broken lantern is a Light Shard."],
		["Aren", "I can open the journal with B. That pressed leaf inside looks like something Eva would leave between pages."],
		["Eva", "If I’m out when you come by, look for my red scarf. I leave it by the door so Mira knows I’ll be back soon."],
		["Aren", "Mira, can you take me to your old house? I want to see if her scarf is still there."],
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
		["Aren", "That’s what Nessa described. If Eva found out why it was happening, she might have left something at the outpost."],
		["Mira", "The forest gate is northeast. I’ll come with you as far as the border."],
	]))


func _read_eva_note(lines: Array) -> void:
	show_item(SCARF, "For Mira", lines, Callable(), NOTE_PAGE, EVA_NOTE)


func _start_border_fight() -> void:
	_battle_started = true
	_mira.scared = true
	_exit_spot.prompt = "The monsters are blocking the Forest"
	show_lines([
		["Eva", "Aah! Monsters! How did they get this close to the village?"],
		["Aren", "Get back. This is a good chance to try that practice bottle from the workshop."],
		["Aren", "T to ready it. Then I’ll aim at one of them and throw with a left click."],
	], _begin_border_practice)


func _begin_border_practice() -> void:
	_practicing_throw = true
	_exit_spot.prompt = default_prompt()
	player.allowed_ability = PLAYER.Ability.NONE
	player.alchemy.practice_bottle_ready = true
	_music.set_combat(true)
	var encounters := [THORNBOUND, MOTH]
	_living = encounters.size()
	for i in encounters.size():
		var enemy = encounters[i].instantiate()
		enemy.position = BORDER + Vector2(-105 + 190 * i, -34)
		enemy.set_target(player)
		enemy.player_detection_range = 700.0
		add_child(enemy)
		enemy.stay_in_encounter(BATTLE_BOUNDS)
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
		_border_enemies.append(enemy)


func _on_practice_bottle_landed(targets: Array[Node2D]) -> void:
	if not _practicing_throw:
		return
	if targets.is_empty():
		player.alchemy.practice_bottle_ready = true
		return
	_practicing_throw = false
	_exit_spot.prompt = "The monsters are blocking the Forest"
	for enemy in _border_enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
	show_lines([
		["Eva", "Strike now, while they’re weakened!"],
		["Aren", "I see it reeling. I’ll follow up with my sword."],
	], _resume_border_fight.bind(targets))


func _resume_border_fight(targets: Array[Node2D]) -> void:
	for enemy in _border_enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(true)
			if enemy in targets:
				enemy.apply_lantern_pulse(2.5, Vector2.ZERO)
	player.allowed_ability = PLAYER.Ability.ALL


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
	if dialogue.is_showing() or _living > 0:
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
