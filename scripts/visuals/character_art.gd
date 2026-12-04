extends Sprite2D

const FLASH_SHADER := preload("res://scripts/visuals/character_flash.gdshader")
const FLASH_DURATION := 0.14
const DIRECTIONS := ["Down", "Left", "Right", "Up"]
const ART := {
	"aren": ["Aren", Vector2(32, 49), "Idle", "Run", {
		"Idle": 6.0, "Run": 12.0, "Melee": 20.0, "Ranged": 18.0,
		"Pulse": 12.0, "Hurt": 16.0, "Defeat": 12.0, "Throw": 10.0, "Drink": 8.0,
	}],
	"thornbound": ["Thornbound", Vector2(64, 94), "Chase", "Chase", {
		"Chase": 11.0, "Strike": 12.0, "Death": 12.0,
	}],
	"moth": ["Moth", Vector2(64, 64), "Hover", "Hover", {
		"Hover": 9.0, "Fire": 12.0, "Death": 12.0,
	}],
	"golem": ["Golem", Vector2(64, 94), "March", "March", {
		"March": 9.0, "Strike": 11.0, "Death": 11.0,
	}],
	"vaela": ["Vaela", Vector2(80, 123), "Advance", "Advance", {
		"Advance": 5.0, "Volley": 12.0, "Slam": 12.0, "Sweep": 12.0,
		"Finale": 10.0, "Death": 9.0,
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

@export_enum("aren", "thornbound", "moth", "golem", "vaela", "cinder-wisp", "hush-brute", "hush-warden") var art := "aren"
@export_enum("Random", "A", "B") var appearance: int = 0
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


func _ready() -> void:
	var config: Array = ART[art]
	var prefix: String = config[0]
	var pivot: Vector2 = config[1]
	_idle = config[2]
	_move = config[3]
	_fps = config[4]
	scale = Vector2.ONE * size_multiplier / 3.0
	var folder := "res://assets/characters/" + art
	var has_variants := art in ["thornbound", "moth", "golem"]
	if has_variants:
		var selected := appearance if appearance != 0 else randi_range(1, 2)
		folder += "/a" if selected == 1 else "/b"
	if art == "aren":
		scale = Vector2(3, 3)
	if art == "aren" or art == "vaela" or has_variants:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	offset = -pivot
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	for clip: String in _fps:
		var strips := {}
		var stem := "%s/%s/%s-%s" % [folder, clip.to_lower(), prefix, clip]
		if (clip == "Death" and not has_variants and art != "vaela") or clip == "Defeat":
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


func reset_pose() -> void:
	_terminal = false
	_hold = false
	_action = ""
	_moving = false
	_flash = 0.0
	_flash_material.set_shader_parameter("white_flash", 0.0)
	_update_locomotion()
	_set_frame(0)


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
	if _action == clip and _hold and frame == pose and (aim.is_zero_approx() or _direction == facing(aim)):
		return
	play_action(clip, aim, pose)
	_hold = true


func flash_damage() -> void:
	_flash = FLASH_DURATION
	_flash_material.set_shader_parameter("white_flash", 1.0)


func set_stunned(stunned: bool) -> void:
	_stunned = stunned


func death_strip() -> Texture2D:
	var strips: Dictionary = _clips["Death"]
	return strips[_facing] if strips.has(_facing) else strips[""]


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
	elif _moving or art in ["aren", "moth", "vaela", "cinder-wisp"]:
		frame = next % hframes
	else:
		_set_frame(0)


func _update_locomotion() -> void:
	var clip := _move if _moving else _idle
	if _clip != clip or _direction != _facing:
		_select(clip, _facing)
		_set_frame(0)


func _select(clip: String, direction: String) -> void:
	_clip = clip
	_direction = direction
	var strips: Dictionary = _clips[clip]
	texture = strips[direction] if strips.has(direction) else strips[""]
	frame = 0
	hframes = floori(float(texture.get_width()) / texture.get_height())


func _set_frame(index: int) -> void:
	frame = index
	_elapsed = (index + 0.001) / float(_fps[_clip])
