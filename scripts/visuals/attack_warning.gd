extends RefCounted

const AMBER := Color("#f09a43")
const DIM_AMBER := Color(0.94, 0.60, 0.26, 0.48)


static func arc(canvas: CanvasItem, center: Vector2, radius: float,
		from_angle: float, to_angle: float, imminent := true) -> void:
	var angle_range := to_angle - from_angle
	var dash_count := maxi(1, roundi(radius * angle_range / 31.0))
	var color := AMBER if imminent else DIM_AMBER
	for dash in range(dash_count):
		var start := from_angle + angle_range * float(dash) / dash_count
		var finish := start + angle_range * 0.59 / dash_count
		canvas.draw_arc(center, radius, start, finish, 4, color, 4.0)


static func line(canvas: CanvasItem, start: Vector2, finish: Vector2,
		color := AMBER) -> void:
	var offset := finish - start
	var axis := offset.normalized()
	var length := offset.length()
	for step in range(0, ceili(length), 28):
		canvas.draw_line(start + axis * step, start + axis * minf(step + 16.0, length),
			color, 3.0)


static func lane(canvas: CanvasItem, direction: Vector2, length: float) -> void:
	const HALF_WIDTH := 9.0
	var side := direction.orthogonal()
	var edge := side * HALF_WIDTH
	var start := direction * 38.0
	var finish := direction * length
	line(canvas, start + edge, finish + edge)
	line(canvas, start - edge, finish - edge)
	for step in range(92, int(length) - 12, 72):
		var tip := direction * step
		var base := tip - direction * 9.0
		canvas.draw_polyline(PackedVector2Array([base + side * 5.0, tip, base - side * 5.0]),
			AMBER, 3.0)
