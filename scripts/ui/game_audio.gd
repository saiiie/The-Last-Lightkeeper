extends Node

const EXPLORE := preload("res://assets/audio/The-White-Light.wav")
const COMBAT := preload("res://assets/audio/Hold-the-Light.wav")
const CLICK := preload("res://assets/audio/UI-Click.wav")
const EXPLORE_LEVEL := -20.0
const COMBAT_LEVEL := -12.0

var _explore := AudioStreamPlayer.new()
var _combat := AudioStreamPlayer.new()
var _click := AudioStreamPlayer.new()
var _in_combat := false
var _crossfade: Tween


func _ready() -> void:
	AudioSettings.ensure()
	_explore.bus = AudioSettings.MUSIC
	_combat.bus = AudioSettings.MUSIC
	_click.bus = AudioSettings.SFX
	_start_loop(_explore, EXPLORE, EXPLORE_LEVEL)
	_start_loop(_combat, COMBAT, -80.0)
	reset_music()
	_click.stream = CLICK
	_click.volume_db = -17.0
	_click.max_polyphony = 3
	add_child(_click)


func _start_loop(player: AudioStreamPlayer, track: AudioStreamWAV, level: float) -> void:
	var stream := track.duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	player.stream = stream
	player.volume_db = level
	add_child(player)
	player.play()


func set_combat(active: bool) -> void:
	if _in_combat == active:
		return
	_in_combat = active
	if _crossfade != null:
		_crossfade.kill()
	_crossfade = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_crossfade.tween_property(_explore, "volume_linear", 0.0 if active else db_to_linear(EXPLORE_LEVEL), 0.24 if active else 0.65)
	_crossfade.tween_property(_combat, "volume_linear", db_to_linear(COMBAT_LEVEL) if active else 0.0, 0.32 if active else 0.50)


func reset_music() -> void:
	if _crossfade != null:
		_crossfade.kill()
		_crossfade = null
	_in_combat = false
	_explore.volume_db = EXPLORE_LEVEL
	_combat.volume_linear = 0.0


func play_click() -> void:
	_click.play()
