extends Sprite2D

const FLASH_SHADER := preload("res://scripts/visuals/character_flash.gdshader")
const FLASH_DURATION := 0.14
# Blade roots and directions within the existing 192 px melee cells.
const SWORD_POSES := {
	"Down": {1: [Vector2(116, 81), Vector2(-16, -12)], 2: [Vector2(121, 99), Vector2(-14, 15)],
		3: [Vector2(112, 102), Vector2(-1, 22)], 4: [Vector2(126, 112), Vector2(-12, 21)]},
	"Left": {1: [Vector2(111, 80), Vector2(-9, 18)], 2: [Vector2(126, 69), Vector2(-18, 9)],
		3: [Vector2(33, 65), Vector2(-24, 0)]},
	"Right": {1: [Vector2(113, 80), Vector2(-13, 12)], 2: [Vector2(138, 81), Vector2(-13, 15)],
		3: [Vector2(150, 62), Vector2(23, 0)], 4: [Vector2(136, 92), Vector2(22, 25)]},
	"Up": {2: [Vector2(66, 61), Vector2(17, -18)], 3: [Vector2(116, 37), Vector2(11, -23)],
		4: [Vector2(53, 87), Vector2(-8, 25)]},
}
# Hip anchors for the directions where the cloak leaves the scabbard visible.
const SCABBARD_HIPS := {
	"Idle": {"Down": [Vector2(102, 84)], "Left": [Vector2(95, 86)]},
	"Run": {
		"Down": [Vector2(105, 79), Vector2(104, 84), Vector2(106, 79), Vector2(105, 76)],
		"Left": [Vector2(87, 89), Vector2(89, 89), Vector2(76, 82), Vector2(95, 87)],
	},
}
const DIRECTIONS := ["Down", "Left", "Right", "Up"]
const ART := {
	"aren": ["Aren", Vector2(96, 168), "Idle", "Run", {
		"Idle": 6.0, "Run": 12.0, "Melee": 20.0, "Ranged": 18.0,
		"Pulse": 12.0, "Hurt": 16.0, "Defeat": 12.0,
	}],
	"thornbound": ["Thornbound", Vector2(96, 168), "Chase", "Chase", {
		"Chase": 11.0, "Strike": 12.0, "Death": 12.0,
	}],
	"cinder-wisp": ["Cinder-Wisp", Vector2(84, 84), "Hover", "Hover", {
		"Hover": 9.0, "Fire": 12.0, "Death": 12.0,
	}],
	"hush-brute": ["Hush-Brute", Vector2(120, 210), "March", "March", {
		"March": 9.0, "Strike": 11.0, "Death": 11.0,
	}],
	"hush-warden": ["Hush-Warden", Vector2(168, 318), "Advance", "Advance", {
		"Advance": 10.0, "Volley": 14.0, "Slam": 12.5, "Death": 12.0,
	}],
}

@export_enum("aren", "thornbound", "cinder-wisp", "hush-brute", "hush-warden") var art := "aren"
@export var size_multiplier: float = 1.0

var _clips := {}
var _fps: Dictionary
var _idle: String
var _move: String
var _facing := "Down"
var _action := ""
var _clip := ""
var _direction := ""
var _moving := false
var _hold := false
var _terminal := false
var _elapsed := 0.0
var _flash := 0.0
var _stunned := false
var _flash_material := ShaderMaterial.new()
var _sword: Node2D


func _ready() -> void:
	var config: Array = ART[art]
	var prefix: String = config[0]
	var pivot: Vector2 = config[1]
	_idle = config[2]
	_move = config[3]
	_fps = config[4]
	scale = Vector2.ONE * size_multiplier / 3.0
	centered = false
	offset = -pivot
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	if art == "aren":
		_sword = Node2D.new()
		_sword.position = -pivot
		add_child(_sword)
		_sword.draw.connect(_draw_sword)
		frame_changed.connect(_sword.queue_redraw)
	for clip: String in _fps:
		var strips := {}
		var stem := "res://assets/characters/%s/%s/%s-%s" % [art, clip.to_lower(), prefix, clip]
		if clip == "Death" or clip == "Defeat":
			strips[""] = load(stem + ".png")
		else:
			for direction: String in DIRECTIONS:
				strips[direction] = load(stem + "-" + direction + ".png")
		_clips[clip] = strips
	_update_locomotion()


static func facing(direction: Vector2) -> String:
	if absf(direction.x) > absf(direction.y):
		return "Right" if direction.x > 0.0 else "Left"
	return "Down" if direction.y >= 0.0 else "Up"


func locomote(motion: Vector2, look: Vector2) -> void:
	_moving = not motion.is_zero_approx()
	if not look.is_zero_approx():
		_facing = facing(look)
	if _action.is_empty():
		_update_locomotion()


func play_action(clip: String, aim := Vector2.ZERO, first_frame := 0, terminal := false) -> void:
	if _terminal:
		return
	var direction := _facing if aim.is_zero_approx() else facing(aim)
	if not aim.is_zero_approx():
		_facing = direction
	_action = clip
	_hold = false
	_terminal = terminal
	_select(clip, direction)
	_set_frame(first_frame)


func pose_action(clip: String, aim: Vector2, pose: int) -> void:
	if _action == clip and _hold and frame == pose:
		return
	play_action(clip, aim, pose)
	_hold = true


func flash_damage() -> void:
	_flash = FLASH_DURATION
	_flash_material.set_shader_parameter("white_flash", 1.0)


func set_stunned(stunned: bool) -> void:
	_stunned = stunned


func death_strip() -> Texture2D:
	return _clips["Death"][""]


func death_fps() -> float:
	return _fps["Death"]


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		_flash_material.set_shader_parameter("white_flash", minf(1.0, _flash / 0.08))
	self_modulate = Color(0.55, 0.93, 1.45) if _stunned else Color.WHITE
	if _hold:
		return
	_elapsed += delta
	var next := int(_elapsed * float(_fps[_clip]))
	if not _action.is_empty():
		if next >= hframes and not _terminal:
			_action = ""
			_update_locomotion()
		else:
			frame = mini(next, hframes - 1)
	elif _moving or art == "aren" or art == "cinder-wisp":
		frame = next % hframes
	else:
		_set_frame(0)


func _update_locomotion() -> void:
	var clip := _move if _moving else _idle
	if _clip != clip or _direction != _facing:
		_select(clip, _facing)
		_set_frame(0)


func _select(clip: String, direction: String) -> void:
	if _sword != null:
		_sword.queue_redraw()
	_clip = clip
	_direction = direction
	var strips: Dictionary = _clips[clip]
	texture = strips[direction] if strips.has(direction) else strips[""]
	frame = 0
	hframes = floori(float(texture.get_width()) / texture.get_height())


func _set_frame(index: int) -> void:
	frame = index
	_elapsed = (index + 0.001) / float(_fps[_clip])


func _draw_sword() -> void:
	if _clip != "Melee":
		_draw_scabbard()
		return
	var poses: Dictionary = SWORD_POSES[_direction]
	if not poses.has(frame):
		return
	var pose: Array = poses[frame]
	var root: Vector2 = pose[0]
	var blade: Vector2 = pose[1]
	var axis := blade.normalized()
	var edge := axis.orthogonal()
	var tip := root + axis * (blade.length() + 19.0)
	var guard := root - axis * 2.0
	var base_left := root - edge * 3.2
	var base_right := root + edge * 3.2
	_sword.draw_colored_polygon(PackedVector2Array([base_left, tip, base_right]), Color("#919fb3"))
	_sword.draw_colored_polygon(PackedVector2Array([base_left, tip, root]), Color("#e0e8ed"))
	_sword.draw_line(guard - edge * 6.0, guard + edge * 6.0, Color("#ac9060"), 3.0, true)


func _draw_scabbard() -> void:
	if not SCABBARD_HIPS.has(_clip):
		return
	var hips: Dictionary = SCABBARD_HIPS[_clip]
	if not hips.has(_direction):
		return
	var anchors: Array = hips[_direction]
	var root: Vector2 = anchors[frame % anchors.size()]
	var axis := Vector2(0.60, 0.80) if _clip == "Run" and _direction == "Left" else Vector2(0.34, 0.94)
	var edge := axis.orthogonal()
	var tip := root + axis * 43.0
	_sword.draw_colored_polygon(PackedVector2Array([
		root + edge * 3.5, tip + edge * 2.0, tip - edge * 2.0, root - edge * 3.5,
	]), Color("#393036"))
	_sword.draw_line(root + edge * 2.5, tip + edge * 1.5, Color("#746050"), 1.4, true)
	_sword.draw_line(root - axis * 8.0, root, Color("#493f41"), 4.0, true)
	_sword.draw_line(root - edge * 5.0, root + edge * 5.0, Color("#ac9060"), 2.0, true)
