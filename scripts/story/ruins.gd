extends "res://scripts/story/chapter_world.gd"

const INSCRIPTION := preload("res://assets/story/Inscription.png")
const LEDGER := preload("res://assets/story/Eva-Ledger.png")
const NOTE := preload("res://assets/story/Aren-Note.png")
const ART := "res://assets/environment/ruins/"
const FLOOR_INTACT := preload(ART + "Floor-Flagstones-Intact.png")
const FLOOR_CRACKED := preload(ART + "Floor-Flagstones-Cracked.png")
const FLOOR_ARENA := preload(ART + "Floor-Arena-Octagons.png")
const WALL := preload(ART + "Wall-Ashlar-Strip.png")
const OUTER_GROUND := preload(ART + "Ground-Outer-Ruins.png")
const VAELA := preload("res://scenes/enemies/vaela.tscn")
const CANDLE_SINGLE_IDLE := preload(ART + "Candle-Flame-Single-Idle.png")
const CANDLE_TRIPLE_IDLE := preload(ART + "Candle-Flame-Triple-Idle.png")
const BEACON_IDLE_SHEET := preload(ART + "Beacon-Constellation-Idle.png")
const BEACON_RELEASE_SHEET := preload(ART + "Beacon-Memory-Release-Sheet.png")
const BEACON_RELEASED := preload(ART + "Beacon-Core-Released.png")

const CHAMBER_ENTRY_X := 660.0
const CHAMBER_SCALE := 1.095
const ENCOUNTER_START_X := 875.0
const CHECKPOINT_POSITION := Vector2(478, -81)
const CHECKPOINT_RESPAWN := Vector2(478, -27)
const BEACON_POSITION := Vector2(1355, -125)
const BEACON_CRYSTAL_OFFSET := Vector2(0, -151)
enum Clue { INSCRIPTION, LEDGER, NOTE, COUNT }
const CLUE_PROMPTS := ["Read the inscription", "Read Eva’s ledger entry", "Read Aren’s note"]
# Each pair is the route x and the half-width of the hallway at that point.
const CLUE_GATE_LINES := [Vector2(-150, 172), Vector2(148, 130), Vector2(454, 216)]
const FLOOR_OUTLINE := [
	Vector2(-620, -130), Vector2(-360, -130), Vector2(-316, -172),
	Vector2(-110, -172), Vector2(-66, -130), Vector2(206, -130),
	Vector2(250, -216), Vector2(524, -216), Vector2(568, -130),
	Vector2(CHAMBER_ENTRY_X, -130), Vector2(780, -354), Vector2(904, -354),
	Vector2(960, -470), Vector2(1660, -470), Vector2(1820, -314),
	Vector2(1820, 330), Vector2(1700, 450), Vector2(880, 450),
	Vector2(760, 330), Vector2(CHAMBER_ENTRY_X, 130), Vector2(568, 130),
	Vector2(524, 216), Vector2(250, 216), Vector2(206, 130), Vector2(-620, 130),
]

var _clues_read := 0
var _clue_gates: Array[StaticBody2D] = []
var _next_walk_line := 0
enum Encounter { APPROACH, INTRO, FIGHT, AFTERMATH, RELEASING, COMPLETE }
var _encounter := Encounter.APPROACH
var _vaela
var _beacon_core: Sprite2D
var _beacon_idle: AnimatedSprite2D
var _lantern: PointLight2D
var _combat_gate: StaticBody2D
var _checkpoint := {}
var _checkpoint_spot: Dictionary
var _checkpoint_marker: Sprite2D

const WALK_LINES := [
	[-418.0, "The forest went quiet at the door. Even my footsteps sound wrong."],
	[-90.0, "I know this turn. I couldn't tell you what comes after it."],
	[565.0, "The lantern's warm again. Whatever's ahead, it knows I'm here."],
]


func _ready() -> void:
	super._ready()
	_build_layout()
	_dress_route()
	_light_route()
	_add_clue(Vector2(-234, -90), CLUE_PROMPTS[Clue.INSCRIPTION], _read_inscription,
		INSCRIPTION, "Clue-Inscription-Mount", -54.0, 1.5, 25.0)
	_add_clue(Vector2(62, -60), CLUE_PROMPTS[Clue.LEDGER], _read_ledger,
		LEDGER, "Clue-Ledger-Lectern", -6.0, 1.35, 12.0)
	_add_clue(Vector2(388, -104), CLUE_PROMPTS[Clue.NOTE], _read_note,
		NOTE, "Clue-Note-Alcove", -68.0, 1.55, 10.0)
	_checkpoint_spot = add_spot(_route_point(CHECKPOINT_POSITION), "Activate retry checkpoint", _activate_checkpoint)
	_spots.erase(_checkpoint_spot)
	_add_clue_gates()


func begin(hud, music) -> void:
	super.begin(hud, music)
	if _checkpoint.is_empty():
		show_lines([["Aren", "The seal still fit. How many times did I open that door before this?"]])


func retry_checkpoint() -> Dictionary:
	return _checkpoint


func restore_checkpoint(checkpoint: Dictionary) -> void:
	_checkpoint = checkpoint
	for clue in int(checkpoint.clues_read):
		_finish_clue(clue)
	_next_walk_line = checkpoint.next_walk_line
	player.position = _route_point(CHECKPOINT_RESPAWN)
	player.reset_physics_interpolation()
	player.get_node("Camera2D").reset_smoothing()
	_mark_checkpoint_active()


func _activate_checkpoint() -> void:
	if _encounter != Encounter.APPROACH or _clues_read < Clue.COUNT or not _checkpoint.is_empty():
		return
	_checkpoint = {
		"health": player.current_health,
		"shards": player.shards,
		"alchemy": player.alchemy.carry_state(),
		"clues_read": _clues_read,
		"next_walk_line": _next_walk_line,
	}
	_mark_checkpoint_active()
	show_lines([["Aren", "I’ll return here if I fall."]])


func _mark_checkpoint_active() -> void:
	_checkpoint_marker.texture = preload(ART + "Checkpoint-Activated.png")
	_spots.erase(_checkpoint_spot)
	_checkpoint_spot.object.queue_free()
	_checkpoint_spot = {}
	_focused = {}


func _physics_process(delta: float) -> void:
	_lantern.position = player.lantern_point()
	if _encounter == Encounter.RELEASING:
		return
	super._physics_process(delta)
	if _hud == null or dialogue.is_showing():
		return
	if (_encounter == Encounter.APPROACH and _clues_read == Clue.COUNT
			and player.position.x >= _route_x(ENCOUNTER_START_X)):
		_intro_vaela()
		return
	if _next_walk_line >= WALK_LINES.size() or player.position.x >= _route_x(CHAMBER_ENTRY_X):
		return
	var beat: Array = WALK_LINES[_next_walk_line]
	if player.position.x >= _route_x(beat[0]):
		_next_walk_line += 1
		dialogue.show_lines([["Aren", beat[1]]])


func _route_x(x: float) -> float:
	# Extend the quiet stretches while preserving the shapes of the alcoves and arena.
	var approach := clampf((x + 440.0) / 80.0, 0.0, 1.0) * 380.0
	var clue_walk := clampf((x + 66.0) / 230.0, 0.0, 1.0) * 460.0
	var final_walk := clampf((x - 568.0) / 92.0, 0.0, 1.0) * 460.0
	return x + approach + clue_walk + final_walk + maxf(0.0, x - CHAMBER_ENTRY_X) * (CHAMBER_SCALE - 1.0)


func _route_point(point: Vector2) -> Vector2:
	var widen := clampf((point.x - CHAMBER_ENTRY_X) / 120.0, 0.0, 1.0)
	return Vector2(_route_x(point.x), point.y * lerpf(1.0, CHAMBER_SCALE, widen))


func _build_layout() -> void:
	var backdrop := PackedVector2Array([Vector2(-3400, -2400), Vector2(5800, -2400),
		Vector2(5800, 2400), Vector2(-3400, 2400)])
	var backdrop_uv := PackedVector2Array()
	for point in backdrop:
		backdrop_uv.append(point / 2.0)
	_surface(backdrop, backdrop_uv, OUTER_GROUND, -13, Color(0.70, 0.72, 0.83))

	var outline := PackedVector2Array()
	for point in FLOOR_OUTLINE:
		outline.append(_route_point(point))
	for section in [
		[Rect2(-620, -600, 380, 1200), FLOOR_CRACKED, Color(1.12, 1.12, 1.12)],
		[Rect2(-240, -600, 900, 1200), FLOOR_INTACT, Color(1.12, 1.12, 1.12)],
		[Rect2(660, -600, 1160, 1200), FLOOR_ARENA, Color(0.70, 0.73, 0.80)],
	]:
		var area: Rect2 = section[0]
		var origin := Vector2(_route_x(CHAMBER_ENTRY_X), 0.0) if section[1] == FLOOR_ARENA else Vector2.ZERO
		area = Rect2(_route_x(area.position.x), area.position.y,
			_route_x(area.end.x) - _route_x(area.position.x), area.size.y)
		var clip := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
			area.end, Vector2(area.position.x, area.end.y)])
		for piece in Geometry2D.intersect_polygons(outline, clip):
			var uv := PackedVector2Array()
			for point in piece:
				uv.append((point - origin) / 2.0)
			_surface(piece, uv, section[1], -12, section[2])

	var wall_height := 58.0
	var wall_uv_height := float(WALL.get_height() - 1)
	var brick_phase := 0.0
	# The wall art is outside the traversable outline. Extend neighboring strips
	# to their shared miter so the diagonal bends have no transparent seams.
	for index in outline.size():
		var before := outline[posmod(index - 1, outline.size())]
		var start := outline[index]
		var finish := outline[(index + 1) % outline.size()]
		var after := outline[(index + 2) % outline.size()]
		var direction := (finish - start).normalized()
		var normal := direction.orthogonal()
		var outer_start: Vector2 = Geometry2D.line_intersects_line(
			start + normal * wall_height, direction,
			start + (start - before).normalized().orthogonal() * wall_height, start - before)
		var outer_finish: Vector2 = Geometry2D.line_intersects_line(
			finish + normal * wall_height, direction,
			finish + (after - finish).normalized().orthogonal() * wall_height, after - finish)
		var wall := PackedVector2Array([outer_start, outer_finish, finish, start])
		var next_phase := brick_phase + start.distance_to(finish) / 2.0
		var uv := PackedVector2Array([Vector2(brick_phase, 0), Vector2(next_phase, 0),
			Vector2(next_phase, wall_uv_height), Vector2(brick_phase, wall_uv_height)])
		_surface(wall, uv, WALL, -11)
		brick_phase = next_phase
		_dress_exterior(start, finish, normal, index)
		_add_border_fog(start, finish, normal)

	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	var wall_collision := CollisionPolygon2D.new()
	wall_collision.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	wall_collision.polygon = outline
	walls.add_child(wall_collision)


func _dress_exterior(start: Vector2, finish: Vector2, outward: Vector2, edge: int) -> void:
	var length := start.distance_to(finish)
	var count := floori(length / 185.0)
	var fragments := ["Block-Fallen-A", "Rubble-Pile-Small", "Stones-Loose-B", "Block-Fallen-B"]
	for index in count:
		var kind := (edge + index) % fragments.size()
		var along := (float(index) + (0.68 if edge % 2 == 0 else 0.37)) / float(count)
		var inset := 116.0 + 29.0 * float((edge + index * 3) % 4)
		var at := start.lerp(finish, along) + outward * inset
		var fragment := _prop(fragments[kind], at, 1.35 + 0.13 * kind, -12)
		fragment.modulate = Color(0.40, 0.43, 0.54)


func _surface(points: PackedVector2Array, uv: PackedVector2Array, texture: Texture2D,
		depth: int, tint := Color.WHITE) -> void:
	var surface := Polygon2D.new()
	surface.polygon = points
	surface.uv = uv
	surface.texture = texture
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surface.z_index = depth
	surface.color = tint
	add_child(surface)


func _prop(prop_name: String, at: Vector2, size := 2.0, depth := 0) -> Sprite2D:
	var art := Sprite2D.new()
	art.texture = load(ART + prop_name + ".png")
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * size
	art.position = at
	art.z_index = depth
	add_child(art)
	return art


func _add_border_fog(start: Vector2, finish: Vector2, outward: Vector2) -> void:
	var fringe := _prop("Fog-Border-Fringe", (start + finish) * 0.5 + outward * 53.0, 1.0, -10)
	fringe.region_enabled = true
	fringe.region_rect = Rect2(0, 0, start.distance_to(finish) * 0.5, 64)
	fringe.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fringe.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fringe.scale = Vector2(2.0, 1.15)
	fringe.rotation = (finish - start).angle()
	fringe.modulate.a = 0.75
	var corner := _prop("Fog-Border-Corner", start + outward * 40.0, 1.15, -10)
	corner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	corner.modulate.a = 0.65


func _light_route() -> void:
	var darkness := CanvasModulate.new()
	darkness.name = "Darkness"
	darkness.color = Color(0.34, 0.37, 0.46)
	add_child(darkness)
	_lantern = _light(Color(0.86, 0.91, 1.0), 1.25, 1.4)
	_lantern.name = "LanternLight"
	_lantern.position = player.lantern_point()
	player.add_child(_lantern)

	var mist := _prop("Fog-Entrance-Mist", _route_point(Vector2(-550, 14)), 1.8, -7)
	mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mist.modulate.a = 0.65
	var candles := Node2D.new()
	candles.name = "WallCandles"
	add_child(candles)
	var single_idle := _sheet_frames(CANDLE_SINGLE_IDLE, Vector2i(25, 39), 8.0)
	var triple_idle := _sheet_frames(CANDLE_TRIPLE_IDLE, Vector2i(35, 43), 8.0)
	for at: Vector2 in [Vector2(-501, -130), Vector2(-421, -130), Vector2(-280, -172),
		Vector2(-20, -130), Vector2(111, -130), Vector2(291, -216),
		Vector2(515, -216), Vector2(588, -130), Vector2(645, -130)]:
		_wall_candle(candles, at, false, single_idle)
	# Three perimeter sconces leave the center of Vaela's chamber in shadow.
	for at: Vector2 in [Vector2(1050, -470), Vector2(1630, -470), Vector2(1485, 450)]:
		_wall_candle(candles, at, true, triple_idle)


func _wall_candle(parent: Node2D, at: Vector2, triple: bool, frames: SpriteFrames) -> void:
	var inward := Vector2.DOWN if at.y < 0.0 else Vector2.UP
	var mount := _route_point(at) - inward * 9.0
	var art := _prop("Candle-Wall-Triple" if triple else "Candle-Wall-Single", mount, 1.0, -3)
	art.reparent(parent)
	var flame := _sprite_effect(art, "Flame", frames)
	flame.play()
	flame.set_frame_and_progress(art.get_index() % frames.get_frame_count(&"default"), 0.0)
	var light := _light(Color(0.45, 0.66, 1.0), 2.3 if triple else 0.98, 0.84 if triple else 0.76)
	light.position = inward * 13.0
	art.add_child(light)


func _sheet_frames(sheet: Texture2D, cell: Vector2i, fps: float, loop := true) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_loop(&"default", loop)
	frames.set_animation_speed(&"default", fps)
	for row in floori(float(sheet.get_height()) / cell.y):
		for column in floori(float(sheet.get_width()) / cell.x):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(Vector2(column * cell.x, row * cell.y), Vector2(cell))
			frames.add_frame(&"default", frame)
	return frames


func _sprite_effect(parent: Node2D, effect_name: String, frames: SpriteFrames) -> AnimatedSprite2D:
	var effect := AnimatedSprite2D.new()
	effect.name = effect_name
	effect.sprite_frames = frames
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var emissive := CanvasItemMaterial.new()
	emissive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	effect.material = emissive
	parent.add_child(effect)
	return effect


func _add_clue(at: Vector2, prompt: String, action: Callable, clue: Texture2D,
		setting: String, setting_offset: float, size: float, lift: float) -> void:
	var support := _prop(setting, Vector2.ZERO, 1.65)
	var spot := add_spot(_route_point(at), prompt, action, clue, size, lift)
	support.reparent(spot.object, false)
	support.position.y = setting_offset
	spot.object.move_child(support, 0)


func _add_clue_gates() -> void:
	for line: Vector2 in CLUE_GATE_LINES:
		var gate := StaticBody2D.new()
		gate.position.x = _route_x(line.x)
		gate.collision_mask = 0
		var barrier := SegmentShape2D.new()
		barrier.a = Vector2(0, -line.y)
		barrier.b = Vector2(0, line.y)
		var collider := CollisionShape2D.new()
		collider.shape = barrier
		gate.add_child(collider)

		var seam := Line2D.new()
		seam.points = PackedVector2Array([barrier.a, barrier.b])
		seam.width = 3.0
		var fade := Gradient.new()
		fade.set_color(0, Color(0.42, 0.68, 0.96, 0.55))
		fade.set_color(1, Color(0.42, 0.68, 0.96, 0.55))
		fade.add_point(0.5, Color(0.42, 0.68, 0.96, 0.13))
		seam.gradient = fade
		var emissive := CanvasItemMaterial.new()
		emissive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		seam.material = emissive
		seam.z_index = -4
		gate.add_child(seam)
		add_child(gate)
		_clue_gates.append(gate)


func _show_clue(clue: Clue, lines: Array) -> void:
	if clue <= _clues_read:
		show_lines(lines, _finish_clue.bind(clue))


func _finish_clue(clue: int) -> void:
	if clue != _clues_read:
		return
	_clues_read += 1
	_clue_gates[clue].queue_free()
	if _clues_read == Clue.COUNT:
		_spots.append(_checkpoint_spot)


func _dress_route() -> void:
	for placement in [
		["Floor-Edge-Damaged", Vector2(-480, 92), 1.8, -9],
		["Floor-Trim", Vector2(386, 170), 2.0, -9],
		["Floor-Trim", Vector2(153, 112), 1.45, -9],
		["Threshold-Passage", Vector2(-446, 25), 2.35, -8],
		["Arch-Passage", Vector2(-446, -70), 2.35, -2],
		["Moss-Sparse-A", Vector2(-538, -72), 2.0, -8],
		["Moss-Sparse-B", Vector2(-485, 81), 2.0, -8],
		["Roots-Sparse-A", Vector2(-554, 97), 2.0, -8],
		["Roots-Sparse-B", Vector2(-546, -108), 2.0, -8],
		["Stones-Loose-A", Vector2(-402, 105), 2.0, -8],
		["Stones-Loose-B", Vector2(513, 177), 2.0, -8],
		["Wall-Foundation-Exposed", Vector2(1095, 438), 2.0, -9],
		["Wall-Foundation-Broken", Vector2(1487, 438), 2.0, -9],
		["Arena-Pillar-Rubble", Vector2(995, -349), 1.75, -2],
		["Pillar-Stone", Vector2(1658, -348), 1.8, -2],
		["Column-Snapped-Tall", Vector2(1742, 204), 1.75, -2],
		["Column-Snapped-Low", Vector2(909, 371), 1.75, -2],
		["Block-Fallen-A", Vector2(1124, -401), 1.6, -2],
		["Block-Fallen-B", Vector2(1678, 359), 1.6, -2],
		["Rubble-Pile-Small", Vector2(805, 273), 1.75, -2],
		["Arena-Collapsed-Column", Vector2(1560, -388), 1.7, -2],
		["Arena-Ritual-Medallion", Vector2(1157, 380), 1.6, -2],
	]:
		_prop(placement[0], _route_point(placement[1]), placement[2], placement[3])

	_checkpoint_marker = _prop("Checkpoint-Available", _route_point(CHECKPOINT_POSITION), 1.0)
	# The feet stay at the interaction anchor while the ring rises behind the fight.
	_beacon_core = _prop("Beacon-Core-Dormant", _route_point(BEACON_POSITION), 1.0, -1)
	_beacon_core.offset = Vector2(0, 8 - _beacon_core.texture.get_height() * 0.5)
	var beacon_light := _light(Color(0.44, 0.64, 1.0), 1.35, 0.54)
	beacon_light.position = BEACON_CRYSTAL_OFFSET
	_beacon_core.add_child(beacon_light)
	_beacon_idle = _sprite_effect(_beacon_core, "ConstellationIdle",
		_sheet_frames(BEACON_IDLE_SHEET, Vector2i(220, 132), 10.0))
	_beacon_idle.position = BEACON_CRYSTAL_OFFSET
	_beacon_idle.self_modulate.a = 0.55
	_beacon_idle.play()


func _intro_vaela() -> void:
	_encounter = Encounter.INTRO
	_vaela = VAELA.instantiate()
	_vaela.position = _route_point(Vector2(1140, -25))
	add_child(_vaela)
	_vaela.process_mode = Node.PROCESS_MODE_DISABLED
	show_lines(DIALOGUE.LINES.SCENES["route_vaela"], _start_vaela_fight)


func _start_vaela_fight() -> void:
	_encounter = Encounter.FIGHT
	_combat_gate = StaticBody2D.new()
	_combat_gate.position.x = _route_x(CHAMBER_ENTRY_X)
	_combat_gate.collision_mask = 0
	var barrier := SegmentShape2D.new()
	barrier.a = Vector2(0, -130)
	barrier.b = Vector2(0, 130)
	var collider := CollisionShape2D.new()
	collider.shape = barrier
	_combat_gate.add_child(collider)
	add_child(_combat_gate)
	_vaela.process_mode = Node.PROCESS_MODE_INHERIT
	_vaela.player_detection_range = 1800.0
	_vaela.set_target(player)
	var chamber_start := to_global(_route_point(Vector2(CHAMBER_ENTRY_X, 0))).x - 2.0
	var chamber_bounds := Rect2(Vector2(chamber_start, to_global(Vector2(0, -515)).y),
		Vector2(_route_x(1820) - _route_x(CHAMBER_ENTRY_X) + 4.0, 1010.0))
	_vaela.stay_in_encounter(chamber_bounds)
	_vaela.died.connect(_on_vaela_defeated, CONNECT_ONE_SHOT)
	_music.set_combat(true)


func _on_vaela_defeated(_at: Vector2) -> void:
	_encounter = Encounter.AFTERMATH
	_combat_gate.queue_free()
	_music.set_combat(false)
	add_spot(_route_point(BEACON_POSITION) + Vector2(0, 25), "Release the beacon’s memories", _release_beacon)


func _release_beacon() -> void:
	if _encounter != Encounter.AFTERMATH:
		return
	_encounter = Encounter.RELEASING
	_spots.erase(_focused)
	_focused.object.queue_free()
	_focused = {}
	_hud.set_prompt("")
	player.set_controls_enabled(false)

	_beacon_idle.pause()
	_beacon_idle.hide()
	var release := _sprite_effect(_beacon_core, "MemoryRelease",
		_sheet_frames(BEACON_RELEASE_SHEET, Vector2i(128, 128), 12.0, false))
	# Center the effect on the suspended crystal in the crown.
	release.position = BEACON_CRYSTAL_OFFSET
	release.scale = Vector2.ONE * 1.65
	release.z_index = 2
	release.play()
	await release.animation_finished
	release.queue_free()
	_beacon_core.texture = BEACON_RELEASED
	_beacon_idle.self_modulate.a = 0.82
	_beacon_idle.show()
	_beacon_idle.play()
	show_lines(DIALOGUE.LINES.SCENES["route_aftermath"], _complete_ending)


func _complete_ending() -> void:
	_encounter = Encounter.COMPLETE
	advanced.emit("complete")


func default_prompt() -> String:
	if _encounter == Encounter.FIGHT:
		return "Defeat Vaela"
	if _encounter == Encounter.AFTERMATH:
		return "Approach the beacon to release the memories."
	if player.position.x >= _route_x(CHAMBER_ENTRY_X):
		return "Vaela’s chamber"
	if _clues_read < Clue.COUNT:
		return CLUE_PROMPTS[_clues_read] + " to continue."
	return "Continue east to the final chamber."


func _read_inscription() -> void:
	_show_clue(Clue.INSCRIPTION, [
		["Aren", "‘Bring your sorrow to the light.’ At first, people came here to ask for relief."],
		["Voice", "They wanted to forget. We gave them a way."],
	])


func _read_ledger() -> void:
	_show_clue(Clue.LEDGER, [
		["Aren", "Eva Fen. They took memories of her from the people who knew her."],
		["Eva", "Wrap it twice, little bird."],
		["Young Mira", "Say it again, Mama. I’ll get it right this time."],
	])


func _read_note() -> void:
	_show_clue(Clue.NOTE, [
		["Aren", "My handwriting again. ‘I came back to destroy the last beacon. If I forget again, follow the trail and—’"],
		["Voice", "Leave it. The beacon is close."],
		["Aren", "I got this far once already. I’m taking it with me."],
	])
