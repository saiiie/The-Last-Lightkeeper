extends Node2D

const NORMAL := Color("#8fc18f")
const CRITICAL := Color("#f25d63")
const TRACK := Color("#141920")
const BAR_SIZE := Vector2(46, 5)
const NUMBER_SIZE := 11

var fraction := 1.0
var _text := ""


func set_health(current: int, maximum: int) -> void:
	fraction = clampf(float(current) / maxi(maximum, 1), 0.0, 1.0)
	_text = "%d/%d" % [current, maximum]
	visible = current > 0
	queue_redraw()


func _draw() -> void:
	var track := Rect2(Vector2(-BAR_SIZE.x * 0.5, -BAR_SIZE.y), BAR_SIZE)
	draw_rect(track.grow(1.0), Color("#05070a"))
	draw_rect(track, TRACK)
	var fill := Rect2(track.position, Vector2(track.size.x * fraction, track.size.y))
	draw_rect(fill, CRITICAL if fraction <= 0.20 else NORMAL)
	var font := preload("res://assets/fonts/spectral/Spectral-SemiBold.ttf")
	var width := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE).x
	var baseline := Vector2(-width * 0.5, -8.0)
	draw_string_outline(font, baseline, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, 3, TRACK)
	draw_string(font, baseline, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, Color.WHITE)
