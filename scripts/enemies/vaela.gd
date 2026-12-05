extends "res://scripts/enemies/enemy_base.gd"

enum Attack { NONE, VOLLEY, KEYSTONE, SWEEP, FINALE }

const BOLT := preload("res://scenes/projectiles/vaela_bolt.tscn")
const STONE := preload("res://assets/effects/vaela/Stone.png")
const IMPACT := preload("res://assets/effects/vaela/Stone-Impact.png")
const CLOAK := preload("res://assets/effects/vaela/Cloak-Swipe.png")
const ATTACK_WARNING := preload("res://scripts/visuals/attack_warning.gd")
const ATTACK_CHARGES := {
	Attack.VOLLEY: preload("res://assets/audio/vaela/Vaela-Volley-Charge.wav"),
	Attack.KEYSTONE: preload("res://assets/audio/vaela/Vaela-Keystone-Charge.wav"),
	Attack.SWEEP: preload("res://assets/audio/vaela/Vaela-Sweep-Charge.wav"),
	Attack.FINALE: preload("res://assets/audio/vaela/Vaela-Finale-Charge.wav"),
}
const VOLLEY := preload("res://assets/audio/vaela/Vaela-Volley.wav")
const KEYSTONE_IMPACT := preload("res://assets/audio/vaela/Vaela-Keystone-Impact.wav")
const SWEEP := preload("res://assets/audio/vaela/Vaela-Cloak-Sweep.wav")
const FINALE_IMPACT := preload("res://assets/audio/vaela/Vaela-Finale-Impact.wav")
const LOW_HEALTH_CRY := preload("res://assets/audio/vaela/Vaela-Low-Health-Cry.wav")
const FINALE_HEALTH_PERCENT := 35
const HIT_SOUND := preload("res://assets/audio/Vaela-Hit.wav")
const SPREAD := [-19.0, 0.0, 19.0]
const FOLLOWUP := [-9.5, 9.5]
const VOLLEY_RANGE := 472.5
const ATTACK_RANGE := 295.0
const KEYSTONE_RADIUS := 104.0
const KEYSTONE_LOCK := 0.55
const SWEEP_RADIUS := 135.0
const SWEEP_ARC := PI * 0.42
const WAVE_SPEED := 285.0
const WAVE_WIDTH := 15.0
const WAVE_LIMIT := 221.0
const GAP_HALF_ANGLE := PI / 5.0
const FINALE_RADIUS := 113.0
const EDGE := Color("#e2befd")
const FILL := Color(0.56, 0.27, 0.76, 0.30)

var _attack := Attack.NONE
var _wait := 0.8
var _windup := 0.0
var _aim := Vector2.RIGHT
var _slam_center := Vector2.ZERO
var _attack_count := 0
var _second_volley := false
var _volley_lanes := PackedVector2Array()
var _finale_started := false
var _low_health_cried := false
var _finale_centers := PackedVector2Array()
var _finale_index := 0
var _wave_center := Vector2.ZERO
var _wave_gap_angle := 0.0
var _wave_radius := 0.0
var _wave_hit := false
var _ground_warning := Node2D.new()
var _halo_charge := Node2D.new()


func _ready() -> void:
	super._ready()
	_ground_warning.z_index = 2
	var warning_material := CanvasItemMaterial.new()
	warning_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_ground_warning.material = warning_material
	add_child(_ground_warning)
	_ground_warning.draw.connect(_draw_ground_warning)
	add_child(_halo_charge)
	_halo_charge.draw.connect(_draw_halo_charge)


func _physics_process(delta: float) -> void:
	_update_wave(delta, _target if is_instance_valid(_target) else null)
	_ground_warning.queue_redraw()
	_halo_charge.queue_redraw()
	super._physics_process(delta)
	if _attack == Attack.VOLLEY:
		_update_volley_lanes()


func take_damage(amount: int) -> void:
	super.take_damage(amount)
	if (current_health > 0 and not _low_health_cried
			and current_health * 100 <= max_health * FINALE_HEALTH_PERCENT):
		_low_health_cried = true
		SOUND_EFFECT.play(self, LOW_HEALTH_CRY, global_position, -7.0)


func _update_behavior(delta: float, target: Node2D) -> void:
	velocity = Vector2.ZERO
	if target == null and not _has_committed_ground_attack():
		if _attack != Attack.NONE:
			_art.reset_pose()
		_attack = Attack.NONE
		_windup = 0.0
		return

	if _attack != Attack.NONE:
		_windup -= delta
		if _attack == Attack.KEYSTONE and _windup > KEYSTONE_LOCK and target != null:
			_slam_center = target.global_position
		if _windup <= 0.0:
			_release_attack(target)
		return

	if _wait > 0.0:
		_wait -= delta
		return

	var offset := target.global_position - global_position
	if offset.length() > ATTACK_RANGE:
		velocity = offset.normalized() * minf(95.0 * movement_factor(), (offset.length() - ATTACK_RANGE) / delta)
		move_and_slide()
		return

	_aim = offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
	if not _finale_started and current_health * 100 <= max_health * FINALE_HEALTH_PERCENT:
		_start_finale(target.global_position)
	elif _attack_count >= 2 and _attack_count % 3 == 2 and offset.length() <= SWEEP_RADIUS:
		_begin_attack(Attack.SWEEP, "Sweep", 0.55)
	elif _attack_count % 2 == 0:
		_second_volley = false
		_begin_attack(Attack.VOLLEY, "Volley", 0.75)
	else:
		_slam_center = target.global_position
		_begin_attack(Attack.KEYSTONE, "Slam", 1.10)


func _begin_attack(attack: Attack, clip: String, duration: float) -> void:
	_attack = attack
	_windup = duration
	_art.pose_action(clip, _aim, 1)
	SOUND_EFFECT.play(self, ATTACK_CHARGES[attack], global_position, -9.0)


func _has_committed_ground_attack() -> bool:
	return _attack == Attack.KEYSTONE or _attack == Attack.FINALE


func _start_finale(center: Vector2) -> void:
	_finale_started = true
	_finale_index = 0
	_wave_radius = 0.0
	for child in get_children():
		if child.scene_file_path == BOLT.resource_path:
			child.queue_free()
	var across := _aim.orthogonal() * 165.0
	_finale_centers = PackedVector2Array([center - across, center, center + across])
	_begin_attack(Attack.FINALE, "Finale", 1.15)


func apply_lantern_pulse(stun_seconds: float, knockback: Vector2) -> void:
	if _attack == Attack.FINALE:
		return
	super.apply_lantern_pulse(stun_seconds, knockback * 0.4)
	if stun_seconds > 0.0 and _attack != Attack.NONE:
		_end_attack(0.9)
		_art.reset_pose()
		_ground_warning.queue_redraw()
		_halo_charge.queue_redraw()


func apply_potion_impact(kind: int) -> void:
	if _attack != Attack.FINALE:
		super.apply_potion_impact(kind)


func _release_attack(target: Node2D) -> void:
	match _attack:
		Attack.VOLLEY:
			_fire_volley(FOLLOWUP if _second_volley else SPREAD)
			if not _second_volley and current_health * 100 <= max_health * 65:
				_second_volley = true
				_windup = 0.32
				return
			_end_attack(1.2)
		Attack.KEYSTONE:
			_art.play_action("Slam", _aim, 2)
			_wave_center = _slam_center
			_wave_gap_angle = (_wave_center.direction_to(global_position)).angle()
			_wave_radius = KEYSTONE_RADIUS
			SOUND_EFFECT.play(self, KEYSTONE_IMPACT, _slam_center, -4.0)
			_wave_hit = _strike_ground(_slam_center, KEYSTONE_RADIUS, 24)
			_end_attack(1.55)
		Attack.SWEEP:
			_art.play_action("Sweep", _aim, 2)
			var offset := target.global_position - global_position
			if offset.length() <= SWEEP_RADIUS and absf(_aim.angle_to(offset)) <= SWEEP_ARC:
				_strike(target, 18, HIT_SOUND)
			_play_effect(CLOAK, global_position, _aim.angle(), 6.0, Vector2(12, 40))
			SOUND_EFFECT.play(self, SWEEP, global_position, -5.0)
			_end_attack(0.95)
		Attack.FINALE:
			var center := _finale_centers[_finale_index]
			SOUND_EFFECT.play(self, FINALE_IMPACT, center, -4.0, 0.88 + _finale_index * 0.10)
			_strike_ground(center, FINALE_RADIUS, 22)
			_finale_index += 1
			if _finale_index < _finale_centers.size():
				_windup = 0.57
				return
			_art.pose_action("Finale", _aim, 2)
			_end_attack(2.4)


func _end_attack(recovery: float) -> void:
	_attack = Attack.NONE
	_windup = 0.0
	_wait = recovery
	_attack_count += 1


func _fire_volley(spread: Array) -> void:
	_art.play_action("Volley", _aim, 2)
	SOUND_EFFECT.play(self, VOLLEY, global_position, -5.0, 1.12 if _second_volley else 1.0)
	for angle: float in spread:
		var bolt := BOLT.instantiate()
		bolt.top_level = true
		bolt.lifetime = VOLLEY_RANGE / bolt.speed
		add_child(bolt)
		bolt.launch(global_position, _aim.rotated(deg_to_rad(angle)), get_rid())


func _update_volley_lanes() -> void:
	_volley_lanes.clear()
	var space := get_world_2d().direct_space_state
	var spread := FOLLOWUP if _second_volley else SPREAD
	for angle: float in spread:
		var direction := _aim.rotated(deg_to_rad(angle))
		var query := PhysicsRayQueryParameters2D.create(global_position,
			global_position + direction * VOLLEY_RANGE, collision_mask)
		var hit := space.intersect_ray(query)
		var length := VOLLEY_RANGE if hit.is_empty() else global_position.distance_to(hit.position)
		_volley_lanes.append(direction * length)


func _strike_ground(at: Vector2, radius: float, damage: int) -> bool:
	_show_ground_impact(at, radius)
	_play_effect(IMPACT, at, 0.0, 8.0, Vector2(40, 40), 4)
	if not _can_damage(_player) or _player.global_position.distance_squared_to(at) > radius * radius:
		return false
	_strike(_player, damage, HIT_SOUND)
	return true


func _play_effect(texture: Texture2D, at: Vector2, angle: float, size: float,
		pivot: Vector2, frames := 1) -> void:
	var effect := STRIP_EFFECT.spawn(get_parent(), texture, frames, pivot, at,
		8.0, angle, 3, size)
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _update_wave(delta: float, target: Node2D) -> void:
	if _wave_radius == 0.0:
		return
	var previous_radius := _wave_radius
	_wave_radius = minf(_wave_radius + WAVE_SPEED * delta, WAVE_LIMIT)
	if target != null and not _wave_hit:
		var offset := target.global_position - _wave_center
		if offset.length() >= previous_radius - WAVE_WIDTH and offset.length() <= _wave_radius + WAVE_WIDTH:
			if absf(angle_difference(_wave_gap_angle, offset.angle())) > GAP_HALF_ANGLE:
				_strike(target, 10, HIT_SOUND)
				_wave_hit = true
	if _wave_radius >= WAVE_LIMIT:
		_wave_radius = 0.0


func _draw_ground_warning() -> void:
	if _wave_radius > 0.0:
		var start := _wave_gap_angle + GAP_HALF_ANGLE
		var finish := _wave_gap_angle + TAU - GAP_HALF_ANGLE
		var center := to_local(_wave_center)
		_ground_warning.draw_arc(center, _wave_radius, start, finish, 34, FILL, WAVE_WIDTH * 2.0)
		_ground_warning.draw_arc(center, _wave_radius, start, finish, 34, EDGE, 4.0)

	match _attack:
		Attack.VOLLEY:
			for lane in _volley_lanes:
				if lane.length() > 38.0:
					ATTACK_WARNING.lane(_ground_warning, lane.normalized(), lane.length())
		Attack.KEYSTONE:
			_draw_impact_warning(_slam_center, KEYSTONE_RADIUS, _windup <= KEYSTONE_LOCK)
		Attack.SWEEP:
			var angle := _aim.angle()
			ATTACK_WARNING.arc(_ground_warning, Vector2.ZERO, SWEEP_RADIUS, angle - SWEEP_ARC, angle + SWEEP_ARC)
			ATTACK_WARNING.line(_ground_warning, Vector2.ZERO, _aim.rotated(-SWEEP_ARC) * SWEEP_RADIUS)
			ATTACK_WARNING.line(_ground_warning, Vector2.ZERO, _aim.rotated(SWEEP_ARC) * SWEEP_RADIUS)
		Attack.FINALE:
			for index in range(_finale_index, _finale_centers.size()):
				_draw_impact_warning(_finale_centers[index], FINALE_RADIUS, index == _finale_index)


func _draw_halo_charge() -> void:
	if _attack != Attack.VOLLEY:
		return
	var count := clampi(1 + floori((0.75 - _windup) * 4.0), 1, 3)
	for index in count:
		var rune := Vector2((index - 1) * 70, -205 - (22 if index == 1 else 0))
		_halo_charge.draw_rect(Rect2(rune - Vector2(4, 4), Vector2(8, 8)), EDGE)
		_halo_charge.draw_arc(rune, 10.0, 0.0, TAU, 8, EDGE, 2.0)


func _draw_impact_warning(at: Vector2, radius: float, imminent: bool) -> void:
	var center := to_local(at)
	ATTACK_WARNING.arc(_ground_warning, center, radius, 0.0, TAU, imminent)
	if imminent:
		var height := lerpf(24.0, 147.0, clampf(_windup / KEYSTONE_LOCK, 0.0, 1.0))
		_ground_warning.draw_texture_rect(STONE, Rect2(center + Vector2(-24, -height - 24), Vector2(48, 48)), false)
