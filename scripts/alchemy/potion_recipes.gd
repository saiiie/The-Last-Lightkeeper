extends RefCounted

enum Kind { MEND, LANTERN, BRAMBLE, SPEED }

const RECIPES := [
	{
		"name": "Mend", "herbs": 1, "shards": 0,
		"icon": preload("res://assets/alchemy/Mend.png"),
		"effect": preload("res://assets/alchemy/Mend-Impact.png"),
		"drink": "Restores health.", "throw": "Leaves healing mist for Aren.",
	},
	{
		"name": "Lantern Tonic", "herbs": 1, "shards": 1,
		"icon": preload("res://assets/alchemy/Lantern.png"),
		"effect": preload("res://assets/alchemy/Lantern-Impact.png"),
		"drink": "Strengthens the next Light Shot.", "throw": "Flashes and staggers enemies.",
	},
	{
		"name": "Bramble Brew", "herbs": 2, "shards": 1,
		"icon": preload("res://assets/alchemy/Bramble.png"),
		"effect": preload("res://assets/alchemy/Bramble-Impact.png"),
		"drink": "Reduces damage for a short time.", "throw": "Leaves roots that slow enemies.",
	},
	{
		"name": "Speed Tonic", "herbs": 1, "shards": 1,
		"icon": preload("res://assets/alchemy/Speed.png"),
		"effect": preload("res://assets/alchemy/Speed-Impact.png"),
		"drink": "Increases movement speed briefly.", "throw": "Makes enemies dizzy.",
	},
]
