extends RefCounted
## Footsteps for Aren and Mira: grass in the forest, sand on the village's dirt, stone in the Ruins
## and on the old paving that leads to them.
## Recordings: grass by ali_6868 (Freesound 384864-384869), sand by branndybottle (Freesound 464695, 464699).
## Stone by marb7e (Freesound 620341-620346).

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
const STONE: Array[AudioStream] = [
	preload("res://assets/audio/footsteps/Stone-Step-1.wav"),
	preload("res://assets/audio/footsteps/Stone-Step-2.wav"),
	preload("res://assets/audio/footsteps/Stone-Step-3.wav"),
	preload("res://assets/audio/footsteps/Stone-Step-4.wav"),
	preload("res://assets/audio/footsteps/Stone-Step-5.wav"),
	preload("res://assets/audio/footsteps/Stone-Step-6.wav"),
]
## The Ruins recordings use the same stone steps with short room reflections.
const RUINS: Array[AudioStream] = [
	preload("res://assets/audio/footsteps/Ruins-Step-1.wav"),
	preload("res://assets/audio/footsteps/Ruins-Step-2.wav"),
	preload("res://assets/audio/footsteps/Ruins-Step-3.wav"),
	preload("res://assets/audio/footsteps/Ruins-Step-4.wav"),
	preload("res://assets/audio/footsteps/Ruins-Step-5.wav"),
	preload("res://assets/audio/footsteps/Ruins-Step-6.wav"),
]
## Each chapter's ground, by its script.
const WORLD_SURFACES := {"village.gd": SAND, "ruins.gd": RUINS}
## Sprites in this group are stone underfoot wherever they cover the ground, such as the
## paving on the forest's approach to the Ruins.
const STONE_GROUP := "stone_floor"

var _last := -1
var _last_set: Array[AudioStream]


## Plays one step at the walker's feet, never the same recording twice in a row.
## pitch lets a lighter walker sound lighter.
func step(walker: Node2D, volume_db: float, pitch := 1.0) -> void:
	var set := surface(walker)
	if set != _last_set:
		_last_set = set
		_last = -1
	var pick := randi_range(0, set.size() - (1 if _last < 0 else 2))
	if _last >= 0 and pick >= _last:
		pick += 1
	_last = pick
	if set == RUINS:
		volume_db += 5.0
	SOUND_EFFECT.play(walker, set[pick], walker.global_position, volume_db, pitch * randf_range(0.95, 1.05))


static func surface(walker: Node2D) -> Array[AudioStream]:
	if walker.is_inside_tree():
		for tile: Node in walker.get_tree().get_nodes_in_group(STONE_GROUP):
			var sprite := tile as Sprite2D
			if sprite != null and sprite.get_rect().has_point(sprite.to_local(walker.global_position)):
				return STONE
	var node := walker.get_parent()
	while node != null:
		var script: Script = node.get_script()
		if script != null and WORLD_SURFACES.has(script.resource_path.get_file()):
			return WORLD_SURFACES[script.resource_path.get_file()]
		node = node.get_parent()
	return GRASS
