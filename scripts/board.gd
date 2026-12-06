class_name Board
extends Control
## The table: lays the cards out from the Game state and turns taps and drags into moves.

signal moved(ev)
signal mistake
signal message(key)
signal sfx(name)

var game: Game
var th: Dictionary
var font: Font
var bold: Font
var views: Array = []
var buttons: Array = []
var sel = null
var hint_ids: Array = []
var hint_dst = null
var hint_stock := false
var locked := false
var done_pos: Dictionary = {}

var cw := 100.0
var ch := 120.0
var strip := 40.0
var gap := 10.0
var ox := 0.0
var bw := 540.0
var slots_y := 0.0
var tab_y := 0.0
var stock_y := 0.0
var col_y: Array = []

var _press_pos := Vector2.ZERO
var _press_src = null
var _press_stock := false
var _pressed := false
var _dragging := false
var _drag_ids: Array = []
var _grab := Vector2.ZERO
var _count: Label
var _tex_cache: Dictionary = {}


func _ready() -> void:
	resized.connect(func(): relayout(false))


func setup(g: Game) -> void:
	game = g
	for v in views:
		v.queue_free()
	views = []
	sel = null
	hint_ids = []
	hint_dst = null
	hint_stock = false
	locked = false
	done_pos = {}
	for id in g.cards.size():
		var v = CardView.new()
		v.card = g.cards[id]
		v.cat_color = g.cats[v.card.cat].color
		v.th = th
		v.font = font
		v.bold = bold
		if v.card.emoji != "":
			if not _tex_cache.has(v.card.emoji):
				_tex_cache[v.card.emoji] = load("res://assets/emoji/%s.png" % v.card.emoji)
			v.tex = _tex_cache[v.card.emoji]
		add_child(v)
		views.append(v)
	if _count == null:
		_count = Label.new()
		_count.z_index = 90
		_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_count.add_theme_font_override("font", bold)
		_count.add_theme_color_override("font_color", Color.WHITE)
		add_child(_count)
	relayout(false)


func _metrics() -> void:
	var w = size.x
	var h = size.y
	bw = min(w, 660.0)
	gap = 10.0
	var ncols = game.cols.size()
	cw = floor((bw - gap * (ncols + 1)) / ncols)
	ch = floor(cw * 1.2)
	# keep room for at least a modest tableau between the slot row and the stock row
	var need = ch * 2 + gap * 4 + ch * 2.4
	if need > h:
		var f = h / need
		cw = floor(cw * f)
		ch = floor(ch * f)
		bw = cw * ncols + gap * (ncols + 1)
	ox = (w - bw) / 2
	strip = floor(ch * 0.36)
	slots_y = gap
	tab_y = slots_y + ch + gap * 1.6
	stock_y = h - ch - gap
	_count.add_theme_font_size_override("font_size", int(cw * 0.26))
	# action buttons share the stock row, to the right of the waste pile
	var bx = ox + gap * 3 + cw * 2
	var bwid = ox + bw - gap - bx
	if buttons.size() == 3:
		var bh = (ch - 8) / 2
		buttons[0].position = Vector2(bx, stock_y)
		buttons[0].size = Vector2((bwid - 8) / 2, bh)
		buttons[1].position = Vector2(bx + (bwid + 8) / 2, stock_y)
		buttons[1].size = Vector2((bwid - 8) / 2, bh)
		buttons[2].position = Vector2(bx, stock_y + bh + 8)
		buttons[2].size = Vector2(bwid, bh)
		for b in buttons:
			var fs = 19
			while fs > 11 and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - 30:
				fs -= 1
			b.add_theme_font_size_override("font_size", fs)


func slot_pos(j: int) -> Vector2:
	var n = game.slots.size()
	var total = n * cw + (n - 1) * gap
	return Vector2(ox + (bw - total) / 2 + j * (cw + gap), slots_y)


func col_x(c: int) -> float:
	return ox + gap + c * (cw + gap)


func stock_pos() -> Vector2:
	return Vector2(ox + gap, stock_y)


func waste_pos() -> Vector2:
	return Vector2(ox + gap * 2 + cw, stock_y)


## Recomputes where every card belongs and moves it there.
func relayout(anim := true, shake: Array = []) -> void:
	if game == null or size.x < 10:
		return
	_metrics()
	var target = {}   # id -> [pos, visible, z]
	for i in game.stock.size():
		target[game.stock[i]] = [stock_pos(), i >= game.stock.size() - 2, 10 + i]
	for i in game.waste.size():
		target[game.waste[i]] = [waste_pos(), i >= game.waste.size() - 2, 100 + i]
	var tab_h = stock_y - gap - tab_y
	col_y = []
	for c in game.cols.size():
		var col: Array = game.cols[c]
		var offs = []
		var y = 0.0
		for i in col.size():
			offs.append(y)
			y += strip if game.up[col[i]] else ch * 0.13
		var f = 1.0
		if not offs.is_empty() and offs[-1] + ch > tab_h and offs[-1] > 0:
			f = max(0.3, (tab_h - ch) / offs[-1])
		var ys = []
		for i in col.size():
			ys.append(tab_y + offs[i] * f)
			target[col[i]] = [Vector2(col_x(c), tab_y + offs[i] * f), true, 200 + c * 40 + i]
		col_y.append(ys)
	var slot_of = {}
	for j in game.slots.size():
		if game.slots[j].cat >= 0:
			slot_of[game.slots[j].cat] = j
	for id in game.cards.size():
		if target.has(id):
			continue
		var cat = game.cards[id].cat
		if slot_of.has(cat):
			target[id] = [slot_pos(slot_of[cat]), game.cards[id].is_cat, 150]
		else:
			target[id] = [done_pos.get(cat, views[id].position), false, 150]

	for id in game.cards.size():
		var v: CardView = views[id]
		var t = target[id]
		var c = game.cards[id]
		v.size = Vector2(cw, ch)
		v.strip = strip
		v.face_up = game.up[id]
		v.known = game.known[id]
		v.selected = sel != null and id in game.src_cards(sel)
		v.hinted = id in hint_ids
		if c.is_cat:
			var cnt = 0
			if slot_of.has(c.cat):
				cnt = game.slots[slot_of[c.cat]].count
			v.progress = "%d/%d" % [cnt, game.cats[c.cat].total]
		v.z_index = t[2]
		v.refresh()
		if v.tw != null:
			v.tw.kill()
		if not anim:
			v.position = t[0]
			v.visible = t[1]
			v.modulate.a = 1.0
			v.scale = Vector2.ONE
			continue
		if t[1]:
			v.visible = true
			v.modulate.a = 1.0
			v.scale = Vector2.ONE
			if v.position.distance_to(t[0]) > 0.5 or id in shake:
				v.tw = create_tween()
				v.tw.tween_property(v, "position", t[0], 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				if id in shake:
					for dx in [9, -9, 6, -6, 0]:
						v.tw.tween_property(v, "position:x", t[0].x + dx, 0.045)
		elif v.visible:
			v.z_index = 900
			v.tw = create_tween()
			v.tw.tween_property(v, "position", t[0], 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if game.done[c.cat]:
				v.tw.tween_property(v, "scale", Vector2(1.15, 1.15), 0.12)
			v.tw.tween_property(v, "modulate:a", 0.0, 0.14)
			v.tw.tween_callback(func(): v.visible = false)
	_count.position = stock_pos()
	_count.size = Vector2(cw, ch)
	_count.text = str(game.stock.size()) if not game.stock.is_empty() else ""
	queue_redraw()


func _outline(pos: Vector2, color: Color, width := 2) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(color, 0.06)
	sb.border_color = color
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(int(cw * 0.1))
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(pos, Vector2(cw, ch)))


func _draw() -> void:
	if game == null:
		return
	for j in game.slots.size():
		var hl = hint_dst != null and hint_dst.k == "slot" and hint_dst.i == j
		_outline(slot_pos(j), th.hint if hl else th.slot, 4 if hl else 2)
		if game.slots[j].cat == -1:
			var c = slot_pos(j) + Vector2(cw, ch) / 2
			var a = cw * 0.11
			draw_line(c - Vector2(a, 0), c + Vector2(a, 0), th.slot, 3, true)
			draw_line(c - Vector2(0, a), c + Vector2(0, a), th.slot, 3, true)
	for c in game.cols.size():
		var hl = hint_dst != null and hint_dst.k == "col" and hint_dst.i == c
		if game.cols[c].is_empty() or hl:
			var y = tab_y if game.cols[c].is_empty() else col_y[c][-1]
			_outline(Vector2(col_x(c), y).floor() - (Vector2(3, 3) if hl and not game.cols[c].is_empty() else Vector2.ZERO), th.hint if hl else th.slot, 4 if hl else 2)
	_outline(stock_pos(), th.hint if hint_stock else th.slot, 4 if hint_stock else 2)
	if game.stock.is_empty() and not game.waste.is_empty():
		var c = stock_pos() + Vector2(cw, ch) / 2
		draw_arc(c, cw * 0.16, 0.6, TAU - 0.3, 24, th.muted, 3, true)
		var tip = c + Vector2(cos(-0.3), sin(-0.3)) * cw * 0.16
		draw_colored_polygon([tip + Vector2(-9, -3), tip + Vector2(7, -5), tip + Vector2(1, 9)], th.muted)
	_outline(waste_pos(), th.slot)


# ----------------------------------------------------------------- input ----

func _src_at(p: Vector2):
	if not game.waste.is_empty() and Rect2(waste_pos(), Vector2(cw, ch)).has_point(p):
		return {"k": "waste"}
	for c in game.cols.size():
		var col: Array = game.cols[c]
		if col.is_empty():
			continue
		var first = game.first_up(c)
		for i in range(col.size() - 1, first - 1, -1):
			if Rect2(Vector2(col_x(c), col_y[c][i]), Vector2(cw, ch)).has_point(p):
				return {"k": "col", "i": c, "idx": i}
	return null


func _dst_at(p: Vector2):
	for j in game.slots.size():
		if Rect2(slot_pos(j), Vector2(cw, ch)).grow(gap / 2).has_point(p):
			return {"k": "slot", "i": j}
	if p.y > tab_y - gap and p.y < stock_y - gap / 2:
		for c in game.cols.size():
			if p.x >= col_x(c) - gap / 2 and p.x < col_x(c) + cw + gap / 2:
				return {"k": "col", "i": c}
	return null


func clear_hint() -> void:
	hint_ids = []
	hint_dst = null
	hint_stock = false


func _gui_input(e: InputEvent) -> void:
	if game == null or locked:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_pressed = true
			_dragging = false
			_press_pos = e.position
			_press_stock = Rect2(stock_pos(), Vector2(cw, ch)).has_point(e.position)
			_press_src = null if _press_stock else _src_at(e.position)
		elif _pressed:
			_pressed = false
			if _dragging:
				_dragging = false
				var src = _press_src
				var dst = _dst_at(e.position)
				if dst == null:
					dst = _dst_at(views[_drag_ids[0]].position + Vector2(cw / 2, strip / 2))
				sel = null
				if dst == null:
					relayout()
				else:
					attempt(src, dst)
			else:
				_tap(e.position)
	elif e is InputEventMouseMotion and _pressed and _press_src != null:
		if not _dragging and e.position.distance_to(_press_pos) > 10:
			_dragging = true
			clear_hint()
			sel = null
			_drag_ids = game.src_cards(_press_src)
			_grab = _press_pos - views[_drag_ids[0]].position
			relayout(false)
			emit_signal("sfx", "select")
		if _dragging:
			for i in _drag_ids.size():
				var v: CardView = views[_drag_ids[i]]
				if v.tw != null:
					v.tw.kill()
				v.position = e.position - _grab + Vector2(0, i * strip)
				v.z_index = 1000 + i


func _tap(p: Vector2) -> void:
	if _press_stock:
		sel = null
		do_draw()
		return
	var src = _src_at(p)
	var dst = _dst_at(p)
	if sel != null:
		var same = dst != null and dst.k == "col" and sel.k == "col" and sel.i == dst.i
		if dst != null and not same:
			var s = sel
			sel = null
			attempt(s, dst)
			return
		if src != null and (sel.k != src.k or sel.get("idx", -1) != src.get("idx", -1)):
			sel = src
		else:
			sel = null
		relayout()
		return
	if src != null:
		clear_hint()
		sel = src
		emit_signal("sfx", "select")
		relayout()


func do_draw() -> void:
	clear_hint()
	if game.draw():
		emit_signal("sfx", "draw")
		relayout()
		emit_signal("moved", {"completed": -1})


func attempt(src: Dictionary, dst: Dictionary) -> void:
	clear_hint()
	var ids = game.src_cards(src)
	match game.check_drop(src, dst):
		Game.OK:
			var ev = game.apply_move(src, dst)
			if ev.completed >= 0:
				done_pos[ev.completed] = slot_pos(ev.slot)
				emit_signal("sfx", "complete")
			else:
				emit_signal("sfx", "place")
			relayout()
			emit_signal("moved", ev)
		Game.WRONG:
			game.mistakes += 1
			emit_signal("sfx", "error")
			relayout(true, ids)
			emit_signal("mistake")
		Game.NEED_CAT:
			emit_signal("message", "need_cat")
			relayout()
		_:
			relayout()


func do_undo() -> void:
	clear_hint()
	sel = null
	if game.undo():
		emit_signal("sfx", "draw")
		relayout()
		emit_signal("moved", {"completed": -1})


## Shows the next move of a winning line, or reports a dead end.
func do_hint() -> void:
	sel = null
	clear_hint()
	var sol = game.solve(30, game.moves + 7)
	if sol.is_empty():
		emit_signal("message", "dead_end")
		relayout()
		return
	var m = sol[0]
	if m.has("draw"):
		hint_stock = true
	else:
		hint_ids = game.src_cards(m.src)
		hint_dst = m.dst
		if m.dst.k == "col" and not game.cols[m.dst.i].is_empty():
			hint_ids.append(game.cols[m.dst.i][-1])
		elif m.dst.k == "slot" and game.slots[m.dst.i].cat >= 0:
			for id in game.cards.size():
				if game.cards[id].is_cat and game.cards[id].cat == game.slots[m.dst.i].cat:
					hint_ids.append(id)
	emit_signal("sfx", "hint")
	relayout()
