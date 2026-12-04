class_name AudioSettings
extends RefCounted
## Music, sound-effect and dialogue-voice buses, with the player's choices saved to user://settings.cfg.

const MUSIC := "Music"
const SFX := "SFX"
const VOICE := "Voice"
## Vaela's voice: a long, wide reverb with a slight chorus, feeding the Voice bus.
const DIVINE := "Divine"
## The Voice: a small, bright, glassy space, as if heard from inside the lantern, feeding the Voice bus.
const LANTERN := "Lantern"
const BUSES := [MUSIC, SFX, VOICE]
const PATH := "user://settings.cfg"

static var _loaded := false


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")
	_add_divine_bus()
	_add_lantern_bus()
	var config := ConfigFile.new()
	config.load(PATH)
	for bus in BUSES:
		_apply(bus, config.get_value("audio", bus + "_on", true), config.get_value("audio", bus + "_volume", 1.0))


static func is_on(bus: String) -> bool:
	ensure()
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))


static func volume(bus: String) -> float:
	ensure()
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


static func set_on(bus: String, on: bool) -> void:
	ensure()
	_apply(bus, on, volume(bus))
	_save()


static func set_volume(bus: String, linear: float) -> void:
	ensure()
	_apply(bus, is_on(bus), linear)
	_save()


static func _apply(bus: String, on: bool, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, not on)
	AudioServer.set_bus_volume_linear(index, clampf(linear, 0.0, 1.0))


static func _save() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	for bus in BUSES:
		config.set_value("audio", bus + "_on", is_on(bus))
		config.set_value("audio", bus + "_volume", volume(bus))
	config.save(PATH)


static func _add_divine_bus() -> void:
	if AudioServer.get_bus_index(DIVINE) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, DIVINE)
	AudioServer.set_bus_send(index, VOICE)
	var chorus := AudioEffectChorus.new()
	chorus.wet = 0.35
	AudioServer.add_bus_effect(index, chorus)
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.92
	reverb.damping = 0.35
	reverb.spread = 1.0
	reverb.wet = 0.45
	reverb.dry = 0.8
	reverb.predelay_msec = 40.0
	AudioServer.add_bus_effect(index, reverb)


static func _add_lantern_bus() -> void:
	if AudioServer.get_bus_index(LANTERN) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, LANTERN)
	AudioServer.set_bus_send(index, VOICE)
	var phaser := AudioEffectPhaser.new()
	phaser.rate_hz = 0.4
	phaser.depth = 0.6
	phaser.feedback = 0.3
	AudioServer.add_bus_effect(index, phaser)
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.3
	reverb.damping = 0.1
	reverb.spread = 0.6
	reverb.wet = 0.5
	reverb.dry = 0.75
	reverb.predelay_msec = 12.0
	AudioServer.add_bus_effect(index, reverb)
