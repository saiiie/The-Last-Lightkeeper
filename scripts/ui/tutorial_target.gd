extends StaticBody2D

signal struck
signal pulsed

const THORNBOUND := preload("res://assets/characters/thornbound/chase/Thornbound-Chase-Down.png")

var pulse_required := false
var ranged_required := false
var _pulsed := false
var _spent := false


func _ready() -> void:
	collision_layer = 1 << 2
	collision_mask = 0
	z_index = 2
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 20.0
	collider.shape = shape
	add_child(collider)
	var hurtbox := Area2D.new()
	hurtbox.collision_layer = 1 << 5
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = false
	hurtbox.add_to_group("enemy_hurtbox")
	hurtbox.position.y = -47.0 if pulse_required else -28.0
	var body_shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 28.0 if pulse_required else 15.0
	capsule.height = 110.0 if pulse_required else 42.0
	body_shape.shape = capsule
	hurtbox.add_child(body_shape)
	add_child(hurtbox)
	if pulse_required:
		var sprite := Sprite2D.new()
		sprite.texture = THORNBOUND
		sprite.hframes = floori(float(THORNBOUND.get_width()) / THORNBOUND.get_height())
		sprite.scale = Vector2.ONE * (2.6 / 3.0)
		sprite.position.y = -31
		add_child(sprite)


func _draw() -> void:
	draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 32, Color("#eac886"), 2.0)
	if not pulse_required:
		draw_line(Vector2(0, -3), Vector2(0, -39), Color("#907250"), 5.0)
		draw_circle(Vector2(0, -34), 14.0, Color("#ad8256"))
		draw_arc(Vector2(0, -34), 9.0, 0.0, TAU, 24, Color("#f3ce8b"), 2.0)


func take_practice_hit(ranged: bool) -> void:
	if (not pulse_required and ranged != ranged_required) or _spent or (pulse_required and not _pulsed):
		return
	_spent = true
	struck.emit()
	queue_free()


func apply_lantern_pulse(_seconds: float, _knockback: Vector2) -> void:
	if pulse_required and not _pulsed:
		_pulsed = true
		pulsed.emit()
