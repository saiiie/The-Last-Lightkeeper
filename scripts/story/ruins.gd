extends "res://scripts/story/chapter_world.gd"

const INSCRIPTION := preload("res://assets/story/Inscription.png")
const LEDGER := preload("res://assets/story/Eva-Ledger.png")
const NOTE := preload("res://assets/story/Aren-Note.png")

var _note_read := false


func _ready() -> void:
	super._ready()
	add_floor(Rect2(-650, -490, 1350, 910), Color("#3e3d4b"))
	add_spot(Vector2(-245, 120), "Read the inscription", _read_inscription, INSCRIPTION)
	add_spot(Vector2(10, -40), "Read Eva’s ledger entry", _read_ledger, LEDGER)
	add_spot(Vector2(310, -220), "Read Aren’s note", _read_note, NOTE)


func default_prompt() -> String:
	if _note_read:
		return "End of the clue preview  ·  Esc to return to the menu"
	return "Read the clues on the way to the final chamber."


func _read_inscription() -> void:
	show_lines([
		["Aren", "‘Bring your sorrow to the light.’ At first, people came here to ask for relief."],
		["Voice", "They wanted to forget. We gave them a way."],
	])


func _read_ledger() -> void:
	show_lines([
		["Aren", "Eva Fen. They took memories of her from the people who knew her."],
		["Eva", "Wrap it twice, little bird."],
		["Young Mira", "Say it again, Mama. I’ll get it right this time."],
	])


func _read_note() -> void:
	_note_read = true
	show_lines([
		["Aren", "My handwriting again. ‘I came back to destroy the last beacon. If I forget again, follow the trail and—’"],
		["Voice", "Leave it. The beacon is close."],
		["Aren", "I got this far once already. I’m taking it with me."],
	])
