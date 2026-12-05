extends CanvasLayer

signal finished
signal manually_advanced

const FRAME_TOP := -213.0
const FRAME_BOTTOM := -31.0
const FRAME := preload("res://scenes/ui/slate_frame.tres")
const MESSAGE_THEME := preload("res://scenes/ui/slate_messages.tres")
const VAELA_PORTRAIT := preload("res://assets/ui/dialogue/Vaela-Portrait.png")
const LINES := preload("res://scripts/ui/dialogue_lines.gd")
const EVA_VOICE := preload("res://assets/audio/voices/Voice-Eva.wav")
const VOICES := {
	"Aren": preload("res://assets/audio/voices/Voice-Aren.wav"),
	"Mira": preload("res://assets/audio/voices/Voice-Mira.wav"),
	"Young Mira": preload("res://assets/audio/voices/Voice-Young-Mira.wav"),
	"Eva": EVA_VOICE,
	"Oren": EVA_VOICE,
	"Ada": EVA_VOICE,
	"Nessa": EVA_VOICE,
	"Herbalist": preload("res://assets/audio/voices/Voice-Herbalist.wav"),
}
## The Voice whispers from inside the lantern: breathy syllables over a flickering flame,
## with a faint, distant hint of Vaela's chord in the glass.
const WHISPERS: Array[AudioStream] = [
	preload("res://assets/audio/voices/Voice-Whisper-1.wav"),
	preload("res://assets/audio/voices/Voice-Whisper-2.wav"),
	preload("res://assets/audio/voices/Voice-Whisper-3.wav"),
]
const LANTERN_HUM := preload("res://assets/audio/voices/Voice-Lantern-Hum.wav")
const HUM_DB := -14.0
const WHISPER_DB := -7.0
const ADVANCE_SOUND := preload("res://assets/audio/Dialogue-Advance.wav")
## Vaela speaks through a choir swell, with a chime on each word, instead of voice blips.
const VAELA_CHOIR := preload("res://assets/audio/voices/Vaela-Choir.wav")
const VAELA_CHIME := preload("res://assets/audio/voices/Vaela-Chime.wav")
const CHOIR_DB := -13.0
const CHIME_PITCHES := [0.667, 0.749, 0.841, 1.0, 1.122]  # D-major pentatonic around A5
## Letters revealed per second, and how many letters pass between voice blips.
const REVEAL_SPEED := 48.0
const LETTERS_PER_BLIP := 3
const PORTRAITS := {
	"Mira": preload("res://assets/story/Mira-Portrait.png"),
	"Herbalist": preload("res://assets/story/Herbalist-Portrait.png"),
	"Aren": preload("res://assets/ui/dialogue/Aren-Portrait.png"),
	"Voice": VAELA_PORTRAIT,
	"Vaela": VAELA_PORTRAIT,
	"Eva": preload("res://assets/ui/dialogue/Eva-Portrait.png"),
	"Young Mira": preload("res://assets/ui/dialogue/Young-Mira-Portrait.png"),
}

var blocking := false
var _lines: Array
var _index := 0
var _time_left := 0.0
var _frame := Control.new()
var _panel := PanelContainer.new()
var _speaker := Label.new()
var _body := Label.new()
var _page_hint := Label.new()
var _portrait := TextureRect.new()
var _bounce: Tween
var _revealed := 0.0
var _letters_since_blip := 0
var _voice := AudioStreamPlayer.new()
var _advance_sound := AudioStreamPlayer.new()
var _choir := AudioStreamPlayer.new()
var _chime := AudioStreamPlayer.new()
var _choir_fade: Tween
var _divine := false
var _whispering := false


func _ready() -> void:
	layer = 3
	AudioSettings.ensure()
	_voice.bus = AudioSettings.VOICE
	_voice.volume_db = -11.0
	add_child(_voice)
	_advance_sound.stream = ADVANCE_SOUND
	_advance_sound.bus = AudioSettings.SFX
	_advance_sound.volume_db = -14.0
	add_child(_advance_sound)
	_choir.stream = VAELA_CHOIR
	_choir.bus = AudioSettings.DIVINE
	add_child(_choir)
	_chime.stream = VAELA_CHIME
	_chime.bus = AudioSettings.DIVINE
	_chime.volume_db = -18.0
	_chime.max_polyphony = 4
	add_child(_chime)
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_frame.offset_left = -430
	_frame.offset_right = 430
	_frame.offset_top = FRAME_TOP
	_frame.offset_bottom = FRAME_BOTTOM
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.theme = MESSAGE_THEME
	_frame.add_child(_portrait)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var padded_frame := FRAME.duplicate() as StyleBoxTexture
	padded_frame.content_margin_left = 28.0
	padded_frame.content_margin_right = 28.0
	padded_frame.content_margin_top = 18.0
	padded_frame.content_margin_bottom = 18.0
	_panel.add_theme_stylebox_override("panel", padded_frame)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column := VBoxContainer.new()
	_panel.add_child(column)
	column.add_child(_speaker)
	column.add_child(_body)
	column.add_child(_page_hint)
	_page_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_font_override("font", preload("res://assets/fonts/spectral/Spectral-SemiBold.ttf"))
	_speaker.add_theme_color_override("font_color", Color("#d3aa78"))
	_speaker.add_theme_font_size_override("font_size", 22)
	_body.add_theme_font_size_override("font_size", 21)
	_body.add_theme_color_override("font_color", Color("#ebdfc6"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_page_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	_page_hint.add_theme_stylebox_override("normal", MESSAGE_THEME.get_stylebox("normal", "Button"))
	_page_hint.add_theme_font_size_override("font_size", 16)
	_page_hint.add_theme_color_override("font_color", Color("#bcc7d6"))
	_page_hint.text = "Space   Continue"
	_page_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clear()


func play(scene: String, manual := false) -> void:
	show_lines(LINES.SCENES[scene], manual)


func show_lines(lines: Array, manual := false) -> void:
	blocking = manual
	_lines = lines
	_index = 0
	_frame.show()
	_show_line()


func is_showing() -> bool:
	return _frame.visible


func clear() -> void:
	blocking = false
	_frame.hide()
	_fade_choir_out()


func _input(event: InputEvent) -> void:
	if not is_showing() or event.is_echo():
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT
	if not (clicked or event.is_action_pressed("dialogue_continue")):
		return
	var waits_for_player := blocking or GameSettings.dialogue_multiplier() == 0.0
	# Auto dialogue plays during gameplay: only take the press while typing, so it can skip the reveal.
	if waits_for_player or _is_revealing():
		get_viewport().set_input_as_handled()
		_advance_sound.play()
		if _is_revealing():
			_body.visible_characters = -1
		else:
			_advance.call_deferred(true)


func _process(delta: float) -> void:
	if not is_showing():
		return
	if _is_revealing():
		_reveal(delta)
		return
	if blocking or GameSettings.dialogue_multiplier() == 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_advance()


func _is_revealing() -> bool:
	return _body.visible_characters >= 0 and _body.visible_characters < _body.get_total_character_count()


## Types the line out, with a blip of the speaker's voice every few letters.
func _reveal(delta: float) -> void:
	_revealed += delta * REVEAL_SPEED
	var target := mini(int(_revealed), _body.get_total_character_count())
	while _body.visible_characters < target:
		var index := _body.visible_characters
		var letter := _body.text[index]
		_body.visible_characters += 1
		if _divine:
			# Ring a chime as each word begins.
			if letter != " " and (index == 0 or _body.text[index - 1] == " "):
				_chime.pitch_scale = CHIME_PITCHES.pick_random()
				_chime.play()
		elif letter.is_valid_identifier() or letter.is_valid_int():
			_letters_since_blip += 1
			if _letters_since_blip >= LETTERS_PER_BLIP and _voice.stream != null:
				_letters_since_blip = 0
				if _whispering:
					_voice.stream = WHISPERS.pick_random()
				_voice.pitch_scale = randf_range(0.92, 1.08)
				_voice.play()
	if not _is_revealing():
		_body.visible_characters = -1


func _advance(manual := false) -> void:
	if not is_showing() or get_tree().paused:
		return
	if manual and blocking:
		manually_advanced.emit()
	_index += 1
	if _index < _lines.size():
		_show_line()
		return
	var was_blocking := blocking
	clear()
	if was_blocking:
		finished.emit()


func _show_line() -> void:
	var who: String = _lines[_index][0]
	_speaker.text = "The Voice" if who == "Voice" else who
	_speaker.visible = not who.is_empty()
	_body.text = _lines[_index][1]
	_body.visible_characters = 0
	_revealed = 0.0
	_letters_since_blip = LETTERS_PER_BLIP - 1
	_divine = who == "Vaela"
	_whispering = who == "Voice"
	_voice.stream = WHISPERS[0] if _whispering else VOICES.get(who)
	_voice.bus = AudioSettings.LANTERN if _whispering else AudioSettings.VOICE
	_voice.volume_db = WHISPER_DB if _whispering else -11.0
	if _divine:
		_swell_bed(VAELA_CHOIR, AudioSettings.DIVINE, CHOIR_DB)
	elif _whispering:
		_swell_bed(LANTERN_HUM, AudioSettings.LANTERN, HUM_DB)
	else:
		_fade_choir_out()
	_page_hint.text = GameSettings.key_name("dialogue_continue") + "   Continue"
	_page_hint.visible = blocking or GameSettings.dialogue_multiplier() == 0.0
	_portrait.texture = PORTRAITS.get(who)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if who in ["Aren", "Mira", "Herbalist", "Vaela", "Voice", "Eva", "Young Mira"] else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_portrait.visible = _portrait.texture != null
	var portrait_size := 164.0 if blocking else 104.0
	var side := 0.0 if who == "Aren" or who == "Eva" else 1.0
	_portrait.anchor_left = side
	_portrait.anchor_right = side
	_portrait.offset_left = 26.0 if side == 0.0 else -portrait_size - 26.0
	_portrait.offset_right = _portrait.offset_left + portrait_size
	_portrait.offset_top = 7.0 - portrait_size
	_portrait.offset_bottom = 7.0
	_time_left = clampf(1.1 + _body.text.length() * 0.035, 2.2, 6.0) * GameSettings.dialogue_multiplier()
	if _bounce != null:
		_bounce.kill()
	_portrait.pivot_offset = Vector2(portrait_size * 0.5, portrait_size - 7.0)
	_portrait.scale = Vector2(0.96, 1.04)
	_bounce = create_tween()
	_bounce.tween_property(_portrait, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Fades in a speaker's background sound under their line; it carries on across their consecutive lines.
func _swell_bed(stream: AudioStream, bus: String, level_db: float) -> void:
	if _choir_fade != null:
		_choir_fade.kill()
	if not (_choir.playing and _choir.stream == stream):
		_choir.stop()
		_choir.stream = stream
		_choir.bus = bus
		_choir.volume_db = -40.0
		_choir.play()
	_choir_fade = create_tween()
	_choir_fade.tween_property(_choir, "volume_db", level_db, 0.5).set_trans(Tween.TRANS_SINE)


func _fade_choir_out() -> void:
	if not _choir.playing:
		return
	if _choir_fade != null:
		_choir_fade.kill()
	_choir_fade = create_tween()
	_choir_fade.tween_property(_choir, "volume_db", -40.0, 0.8).set_trans(Tween.TRANS_SINE)
	_choir_fade.tween_callback(_choir.stop)
