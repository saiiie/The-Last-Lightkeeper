extends Button

const PLAQUE_EDGE := [
	Vector2(0.060, 0.00), Vector2(0.054, 0.16), Vector2(0.043, 0.23),
	Vector2(0.030, 0.28), Vector2(0.025, 0.37), Vector2(0.016, 0.45),
	Vector2(0.004, 0.50), Vector2(0.016, 0.55), Vector2(0.025, 0.63),
	Vector2(0.030, 0.72), Vector2(0.043, 0.77), Vector2(0.054, 0.84),
	Vector2(0.060, 1.00),
]


func _draw() -> void:
	var inset := Vector2(5, 5)
	var span := size - inset * 2.0
	var outline := PackedVector2Array()
	for point: Vector2 in PLAQUE_EDGE:
		outline.append(inset + point * span)
	for index in range(PLAQUE_EDGE.size() - 1, -1, -1):
		var point: Vector2 = PLAQUE_EDGE[index]
		outline.append(inset + Vector2(1.0 - point.x, point.y) * span)
	outline.append(outline[0])
	draw_polyline(outline, Color(0.64, 0.51, 0.32, 0.76), 1.0, true)
	if has_focus():
		var center := Vector2(size.x * 0.5, size.y - 10)
		draw_line(center - Vector2(24, 0), center + Vector2(24, 0), Color("#b59664"), 1.5, true)
