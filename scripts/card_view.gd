class_name CardView
extends Control
## Draws one card. All state comes from the board; this node only paints.

var card: Dictionary
var cat_color := Color.WHITE
var face_up := false
var known := false
var selected := false
var hinted := false
var lifted := false      # being dragged: a deeper shadow
var done_mark := false   # the category is collected: a tick instead of the count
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


## Light catching the top of the card, and a little shade gathering at the bottom.
func _sheen(r: Rect2, rad: float) -> void:
	var hi = _box(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5 if th.card.get_luminance() > 0.5 else 0.16), 0, rad)
	hi.border_width_top = 2
	draw_style_box(hi, r.grow(-1))
	var lo = _box(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.07), 0, rad)
	lo.border_width_bottom = int(max(3.0, r.size.y * 0.035))
	lo.border_blend = true
	draw_style_box(lo, r.grow(-1))


func _text(f: Font, text: String, rect: Rect2, max_size: int, color: Color) -> void:
	var s = _fit(f, text, rect.size.x, rect.size.y, max_size, 9)
	var sz = f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, s)
	var y = rect.position.y + max(0.0, (rect.size.y - sz.y) / 2) + f.get_ascent(s)
	f.draw_multiline_string(get_canvas_item(), Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, s, -1, color)


func _draw() -> void:
	var r = Rect2(Vector2.ZERO, size)
	var rad = size.x * 0.12
	var pad = size.x * 0.06
	# soft shadow, deeper while the card is in the hand
	var sh = _box(Color(0, 0, 0, 0.0), Color.TRANSPARENT, 0, rad)
	sh.shadow_color = Color(0, 0, 0, th.shadow * (1.6 if lifted else 1.0))
	sh.shadow_size = int(size.x * (0.13 if lifted else 0.05))
	sh.shadow_offset = Vector2(0, size.x * (0.07 if lifted else 0.022))
	draw_style_box(sh, r.grow(-1))
	# the thickness of the card: a darker rim showing under its lower edge
	var thick = max(2.0, size.x * 0.028)
	var rim = th.back.darkened(0.38)
	if face_up:
		rim = cat_color.darkened(0.42) if card.is_cat else th.card.darkened(0.2 if th.card.get_luminance() > 0.5 else 0.45)
	draw_style_box(_box(rim, Color.TRANSPARENT, 0, rad), Rect2(0, thick, size.x, size.y))
	if not face_up:
		draw_style_box(_box(th.back, th.back.lightened(0.22), 2, rad), r)
		_sheen(r, rad)
		var inner = r.grow(-size.x * 0.1)
		draw_style_box(_box(th.back.darkened(0.1), th.back.lightened(0.3), 2, rad * 0.6), inner)
		var col = th.back.lightened(0.28)
		var pat = int(th.get("back_pat", 0))
		if pat == 0 or pat == 3:
			# a lattice of diamonds (0) or of little stars (3)
			var step = size.x * 0.17
			var nx = int(inner.size.x / step)
			var ny = int(inner.size.y / step)
			var o = inner.position + (inner.size - Vector2(nx - 1, ny - 1) * step) / 2
			for iy in ny:
				for ix in nx:
					var c = o + Vector2(ix, iy) * step
					var d = step * (0.3 if (ix + iy) % 2 == 0 else 0.16)
					if pat == 0:
						draw_colored_polygon([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)], col)
					else:
						for k in 4:
							var a = k * PI / 4
							draw_line(c - Vector2(cos(a), sin(a)) * d, c + Vector2(cos(a), sin(a)) * d, col, max(1.5, size.x * 0.016), true)
		elif pat == 1:
			# one large diamond with a smaller one inside, and corner dots
			var c = inner.get_center()
			var hx = inner.size.x * 0.36
			var hy = inner.size.y * 0.38
			var lw = max(2.0, size.x * 0.022)
			for k in [1.0, 0.55]:
				draw_polyline([c + Vector2(0, -hy * k), c + Vector2(hx * k, 0), c + Vector2(0, hy * k), c + Vector2(-hx * k, 0), c + Vector2(0, -hy * k)], col, lw, true)
			draw_circle(c, size.x * 0.045, col)
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_circle(c + Vector2(hx * q.x, hy * q.y) * 0.86, size.x * 0.03, col)
		else:
			# rings, like ripples
			var c = inner.get_center()
			var lw = max(2.0, size.x * 0.02)
			for k in [0.1, 0.2, 0.3]:
				draw_arc(c, size.x * k, 0, TAU, 40, col, lw, true)
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var cc = c + Vector2(inner.size.x * 0.34 * q.x, inner.size.y * 0.38 * q.y)
				draw_circle(cc, size.x * 0.028, col)
		return
	var body = Rect2(pad, strip, size.x - pad * 2, size.y - strip - pad)
	var head = Rect2(pad, 3, size.x - pad * 2, strip - 5)
	if card.is_cat:
		draw_style_box(_box(cat_color, cat_color.darkened(0.22), 2, rad), r)
		# a lighter band along the top edge
		var gloss = _box(Color(1, 1, 1, 0.13), Color.TRANSPARENT, 0, rad)
		gloss.corner_radius_bottom_left = 0
		gloss.corner_radius_bottom_right = 0
		draw_style_box(gloss, Rect2(2, 2, size.x - 4, strip - 2))
		_text(bold, card.text, head, 20, Color.WHITE)
		var well = body.grow_individual(0, -2, 0, 0)
		draw_style_box(_box(Color(1, 1, 1, 0.95 if done_mark else 0.2), Color.TRANSPARENT, 0, rad * 0.6), well)
		if done_mark:
			var c = well.get_center()
			var u = min(well.size.x, well.size.y) * 0.26
			var w = max(4.0, u * 0.42)
			draw_polyline([c + Vector2(-u, 0), c + Vector2(-u * 0.3, u * 0.7), c + Vector2(u, -u * 0.7)], cat_color, w, true)
			for q in [c + Vector2(-u, 0), c + Vector2(-u * 0.3, u * 0.7), c + Vector2(u, -u * 0.7)]:
				draw_circle(q, w / 2, cat_color)
		else:
			_text(bold, progress, body, int(size.x * 0.26), Color.WHITE)
	else:
		var border = cat_color if known else th.border
		draw_style_box(_box(th.card, border, 3 if known else 2, rad), r)
		if not known:
			# a printed frame a little inside the edge, as on a playing card
			draw_style_box(_box(Color.TRANSPARENT, Color(th.text, 0.07), 1, rad * 0.72), r.grow(-size.x * 0.035))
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
		else:
			# no picture for this word: a soft well with its first letter, like a dictionary tab
			var well = body.grow_individual(0, -2, 0, 0)
			draw_style_box(_box(Color(cat_color, 0.14) if known else Color(th.text, 0.045), Color.TRANSPARENT, 0, rad * 0.6), well)
			var ch = String(card.text).substr(0, 1).to_upper()
			var fs = int(min(well.size.x, well.size.y) * 0.62)
			var w = bold.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var base = well.position.y + (well.size.y - bold.get_height(fs)) / 2 + bold.get_ascent(fs)
			bold.draw_string(get_canvas_item(), Vector2(well.get_center().x - w / 2, base), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(cat_color, 0.55) if known else Color(th.text, 0.13))
	_sheen(r, rad)
	if selected or hinted:
		draw_style_box(_box(Color.TRANSPARENT, th.accent if selected else th.hint, 4, rad), r.grow(1))
