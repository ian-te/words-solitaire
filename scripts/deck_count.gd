class_name DeckCount
extends Control
## The number of cards left in the deck: a medallion in the deck's own colour in the
## middle of the card back. Drawn by hand so the digits sit exactly in the centre.

var text := ""
var back := Color.GRAY
var bold: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90


func _draw() -> void:
	if text == "":
		return
	var c = size / 2
	var r = min(size.x, size.y) / 2
	draw_circle(c, r, back.lightened(0.45), true, -1.0, true)
	draw_circle(c, r - max(2.0, r * 0.11), back.darkened(0.32), true, -1.0, true)
	var fs = int(r * (1.02 if text.length() < 3 else 0.8))
	var w = bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# digits are as tall as capitals (0.705 em in Nunito) and have nothing below the line
	var base = c.y + fs * 0.705 / 2.0
	bold.draw_string(get_canvas_item(), Vector2(c.x - w / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
