extends Sprite2D

const STRIP := preload("res://assets/story/Mira.png")
const FOLLOW_DISTANCE := 70.0
const FOOTSTEPS := preload("res://scripts/combat/footsteps.gd")
## Mira is lighter than Aren: quieter, slightly higher steps, one per walk cycle.
const STEP_PITCH := 1.12
const STEP_DB := -35.0

var leader: Node2D
var following := false
var scared := false
var _row := 0
var _clock := 0.0
var _last_column := -1
var _footsteps := FOOTSTEPS.new()


func _ready() -> void:
	texture = STRIP
	hframes = 4
	vframes = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	offset = Vector2(-32, -49)
	scale = Vector2(3, 3)


func _physics_process(delta: float) -> void:
	_clock += delta
	var moving := false
	if following and not scared and is_instance_valid(leader):
		var separation := leader.global_position - global_position
		if separation.length() > FOLLOW_DISTANCE:
			global_position = global_position.move_toward(leader.global_position - separation.normalized() * FOLLOW_DISTANCE, 235.0 * delta)
			moving = true
			if absf(separation.x) > absf(separation.y):
				_row = 2 if separation.x > 0.0 else 1
			else:
				_row = 0 if separation.y > 0.0 else 3
	var column := floori(_clock * 4.0) % 2
	if moving:
		column = 2 + floori(_clock * 9.0) % 2
		if column == 2 and _last_column != 2 and not scared:
			_play_step()
	_last_column = column
	if scared:
		frame = 16 + _row * 4 + floori(_clock * 14.0) % 2
	else:
		frame = _row * 4 + column


func _play_step() -> void:
	_footsteps.step(self, STEP_DB, STEP_PITCH)
