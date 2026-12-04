extends RefCounted
## Footsteps for Aren and Mira: grass in the forest, sand on the village's dirt and in the Ruins.
## Recordings: grass by ali_6868 (Freesound 384864-384869), sand by branndybottle (Freesound 464695, 464699).

const SOUND_EFFECT := preload("res://scripts/combat/sound_effect.gd")
const GRASS: Array[AudioStream] = [
	preload("res://assets/audio/footsteps/Grass-Step-1.wav"),
	preload("res://assets/audio/footsteps/Grass-Step-2.wav"),
	preload("res://assets/audio/footsteps/Grass-Step-3.wav"),
	preload("res://assets/audio/footsteps/Grass-Step-4.wav"),
	preload("res://assets/audio/footsteps/Grass-Step-5.wav"),
]
const SAND: Array[AudioStream] = [
	preload("res://assets/audio/footsteps/Sand-Step-1.wav"),
	preload("res://assets/audio/footsteps/Sand-Step-2.wav"),
]
## Chapter scripts whose ground is bare earth or stone rather than grass.
const SANDY_WORLDS := ["village.gd", "ruins.gd"]

var _last := -1
var _last_set: Array[AudioStream]


## Plays one step at the walker's feet, never the same recording twice in a row.
## pitch lets a lighter walker sound lighter.
func step(walker: Node2D, volume_db: float, pitch := 1.0) -> void:
	var set := SAND if _on_sand(walker) else GRASS
	if set != _last_set:
		_last_set = set
		_last = -1
	var pick := randi_range(0, set.size() - (1 if _last < 0 else 2))
	if _last >= 0 and pick >= _last:
		pick += 1
	_last = pick
	SOUND_EFFECT.play(walker, set[pick], walker.global_position, volume_db, pitch * randf_range(0.95, 1.05))


static func _on_sand(walker: Node) -> bool:
	var node := walker.get_parent()
	while node != null:
		var script: Script = node.get_script()
		if script != null and script.resource_path.get_file() in SANDY_WORLDS:
			return true
		node = node.get_parent()
	return false
