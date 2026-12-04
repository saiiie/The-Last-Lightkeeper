extends RefCounted


static func play(source: Node2D, stream: AudioStream, world_position: Vector2, volume_db := 0.0, pitch := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := source.get_tree()
	var parent: Node = tree.current_scene if tree.current_scene != null else tree.root
	var sound := AudioStreamPlayer2D.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	AudioSettings.ensure()
	sound.bus = AudioSettings.SFX
	sound.top_level = true
	sound.position = world_position
	sound.max_distance = 850.0
	sound.panning_strength = 0.65
	sound.process_mode = Node.PROCESS_MODE_ALWAYS
	sound.autoplay = true
	sound.finished.connect(sound.queue_free)
	parent.add_child.call_deferred(sound)


## A non-positional sound for menus and overlays, on the SFX bus, that keeps playing while paused.
static func ui_player(parent: Node, stream: AudioStream, volume_db := 0.0) -> AudioStreamPlayer:
	AudioSettings.ensure()
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = AudioSettings.SFX
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(player)
	return player
