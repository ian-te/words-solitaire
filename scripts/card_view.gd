class_name CardView
extends Control
## Draws one card. All state comes from the board; this node only paints.

var card: Dictionary
var cat_color := Color.WHITE
var face_up := false
var known := false
var selected := false
var hinted := false
var progress := ""
var th: Dictionary
var font: Font
var bold: Font
var tex: Texture2D
var strip := 40.0
var tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh() -> void:
	pivot_offset = size / 2
	queue_redraw()


func _box(bg: Color, border: Color, bw: float, radius: float) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(int(bw))
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	return sb


func _fit(f: Font, text: String, w: float, h: float, max_size: int, min_size: int) -> int:
	var words = text.split(" ")
	var s = max_size
	while s > min_size:
		var ok = true
		for wd in words:
			if f.get_string_size(wd, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w:
				ok = false
				break
		if ok and f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, s).y <= h:
			break
		s -= 1
	return s


func _text(f: Font, text: String, rect: Rect2, max_size: int, color: Color) -> void:
	var s = _fit(f, text, rect.size.x, rect.size.y, max_size, 9)
	var sz = f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, s)
	var y = rect.position.y + max(0.0, (rect.size.y - sz.y) / 2) + f.get_ascent(s)
	f.draw_multiline_string(get_canvas_item(), Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, s, -1, color)


func _draw() -> void:
	var r = Rect2(Vector2.ZERO, size)
	var rad = size.x * 0.1
	var pad = size.x * 0.06
	# soft shadow
	draw_style_box(_box(Color(0, 0, 0, 0.10), Color.TRANSPARENT, 0, rad), Rect2(Vector2(0, 2), size))
	if not face_up:
		draw_style_box(_box(th.back, th.back.lightened(0.18), 2, rad), r)
		draw_style_box(_box(Color.TRANSPARENT, th.back.lightened(0.28), 2, rad * 0.6), r.grow(-size.x * 0.12))
		return
	var body = Rect2(pad, strip, size.x - pad * 2, size.y - strip - pad)
	var head = Rect2(pad, 3, size.x - pad * 2, strip - 5)
	if card.is_cat:
		draw_style_box(_box(cat_color, cat_color.darkened(0.2), 2, rad), r)
		_text(bold, card.text, head, 20, Color.WHITE)
		draw_style_box(_box(Color(1, 1, 1, 0.2), Color.TRANSPARENT, 0, rad * 0.6), body.grow_individual(0, -2, 0, 0))
		_text(bold, progress, body, int(size.x * 0.26), Color.WHITE)
	else:
		var border = cat_color if known else th.border
		draw_style_box(_box(th.card, border, 3 if known else 2, rad), r)
		var has_color = card.color != ""
		if card.pic and has_color:
			draw_style_box(_box(Color.html(card.color), th.border, 1, rad * 0.5), head.grow_individual(0, -3, 0, -1))
		elif card.pic and tex != null:
			var s = min(head.size.y, head.size.x)
			draw_texture_rect(tex, Rect2(head.position.x + (head.size.x - s) / 2, head.position.y + (head.size.y - s) / 2, s, s), false)
		else:
			_text(font, card.text, head, 22, th.text)
		if has_color:
			draw_style_box(_box(Color.html(card.color), th.border, 1, rad * 0.6), body.grow_individual(0, -2, 0, 0))
		elif tex != null:
			var s = min(body.size.x, body.size.y) * (0.92 if card.pic else 0.8)
			draw_texture_rect(tex, Rect2(body.position.x + (body.size.x - s) / 2, body.position.y + (body.size.y - s) / 2, s, s), false)
		elif known:
			draw_style_box(_box(Color(cat_color, 0.14), Color.TRANSPARENT, 0, rad * 0.6), body.grow_individual(0, -2, 0, 0))
	if selected or hinted:
		draw_style_box(_box(Color.TRANSPARENT, th.accent if selected else th.hint, 4, rad), r.grow(1))
