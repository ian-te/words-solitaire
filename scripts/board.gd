class_name Board
extends Control
## The table: lays the cards out from the Game state and turns taps and drags into moves.

signal moved(ev)
signal mistake
signal message(key)
signal sfx(name)
signal peeked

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
var count_style := "corner"   # how the number on the deck is drawn
var left_hand := false   # the deck and Undo on the left instead of the right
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
var tab_bottom := 0.0
var fx: Fx
var col_y: Array = []

var _press_pos := Vector2.ZERO
var _press_src = null
var _press_stock := false
var _pressed := false
var _dragging := false
var _drag_ids: Array = []
var _grab := Vector2.ZERO
var _drag_to := Vector2.ZERO
var _count: Label
var _tip: Label
var _tip_tw: Tween
var _press_n := 0
var _peeked := false
var _tex_cache: Dictionary = {}


func _ready() -> void:
	resized.connect(func(): relayout(false))
	set_process(false)


## While a card is in the hand it follows the finger with a little weight: it leans into
## the movement, and the cards under it trail behind.
func _process(dt: float) -> void:
	if not _dragging:
		set_process(false)
		return
	for i in _drag_ids.size():
		var v: CardView = views[_drag_ids[i]]
		var goal = _drag_to + Vector2(0, i * strip)
		var before = v.position
		v.position = before.lerp(goal, 1.0 - exp(-dt * (34.0 - min(i, 4) * 5.0)))
		var vx = (v.position.x - before.x) / max(dt, 0.001)
		var lean = clamp(vx * 0.00045, -0.22, 0.22)
		v.rotation = lerp(v.rotation, lean, 1.0 - exp(-dt * 12.0))


## Deals the cards out of the deck one after another when a level starts.
func deal_in() -> void:
	var k = 0
	var rows = 0
	for col in game.cols:
		rows = max(rows, col.size())
	for i in rows:
		for c in game.cols.size():
			if i >= game.cols[c].size():
				continue
			var v: CardView = views[game.cols[c][i]]
			var to = v.position
			v.position = stock_pos()
			v.modulate.a = 0.0
			v.rotation = -0.25
			if v.tw != null:
				v.tw.kill()
			v.tw = create_tween()
			v.tw.tween_interval(0.12 + k * 0.028)
			v.tw.tween_property(v, "modulate:a", 1.0, 0.05)
			v.tw.parallel().tween_property(v, "position", to, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			v.tw.parallel().tween_property(v, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			k += 1


## A small bounce of the cards that have just landed.
func _land(ids: Array) -> void:
	for id in ids:
		var v: CardView = views[id]
		if not v.visible:
			continue
		var tw = create_tween()
		tw.tween_interval(0.13)
		tw.tween_property(v, "scale", Vector2(1.09, 0.94), 0.06)
		tw.tween_property(v, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
		var plate = StyleBoxFlat.new()
		plate.set_corner_radius_all(100)
		plate.anti_aliasing = true
		plate.content_margin_left = 8
		plate.content_margin_right = 8
		plate.content_margin_top = 0
		plate.content_margin_bottom = 2
		match count_style:
			"medal":   # a medallion in the deck's own colour, part of the card back
				plate.bg_color = th.back.darkened(0.32)
				plate.border_color = th.back.lightened(0.45)
				plate.set_border_width_all(3)
			"ivory":   # a light medallion with a dark number
				plate.bg_color = Color("FFF8EC")
				plate.border_color = th.back.darkened(0.25)
				plate.set_border_width_all(3)
				_count.add_theme_color_override("font_color", th.back.darkened(0.45))
			"outline":  # no plate: a big number with a thick outline
				plate.bg_color = Color(0, 0, 0, 0)
				_count.add_theme_color_override("font_outline_color", th.back.darkened(0.45))
				_count.add_theme_constant_override("outline_size", 12)
			"glass":   # a pale see-through pill
				plate.bg_color = Color(1, 1, 1, 0.88)
				_count.add_theme_color_override("font_color", Color("2B2638"))
			_:         # corner: a badge on the corner of the deck
				plate.bg_color = th.accent
				plate.border_color = Color.WHITE
				plate.set_border_width_all(3)
				plate.shadow_color = Color(0, 0, 0, 0.22)
				plate.shadow_size = 4
				plate.shadow_offset = Vector2(0, 2)
		_count.add_theme_stylebox_override("normal", plate)
		add_child(_count)
	if fx == null:
		fx = Fx.new()
		fx.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(fx)
	relayout(false)


func _metrics() -> void:
	var w = size.x
	var h = size.y
	bw = min(w, 660.0)
	gap = 10.0
	var ncols = game.cols.size()
	cw = floor((bw - gap * (ncols + 1)) / ncols)
	ch = floor(cw * 1.2)
	# from the top: the tray of slots, the deck row, the columns and a bar with Undo and
	# Hint; the whole block sits at the bottom of the screen, where the thumbs are, and
	# spare height stays above it
	var bar = 56.0
	var need = ch * 2 + gap * 6.4 + bar + ch * 2.2
	if need > h:
		var f = h / need
		cw = floor(cw * f)
		ch = floor(ch * f)
		bw = cw * ncols + gap * (ncols + 1)
	ox = (w - bw) / 2
	strip = floor(ch * 0.36)
	var fixed = ch * 2 + gap * 6.4 + bar
	var tab_h = clamp(h - fixed, ch * 1.2, ch + strip * 6)
	tab_bottom = h - gap * 1.6 - bar
	tab_y = tab_bottom - tab_h
	stock_y = tab_y - gap * 1.6 - ch
	slots_y = stock_y - gap * 2.6 - ch
	_count.add_theme_font_size_override("font_size", int(cw * (0.19 if count_style == "corner" else (0.34 if count_style == "outline" else 0.24))))
	# Undo and Hint: two wide buttons under the columns
	if buttons.size() == 2:
		var bwid = (bw - gap * 3) / 2
		for i in 2:
			# Undo (the first button) goes on the side of the playing hand
			var b = buttons[i if left_hand else 1 - i]
			b.position = Vector2(ox + gap + i * (bwid + gap), h - bar - gap * 0.4)
			b.size = Vector2(bwid, bar)
			b.add_theme_font_size_override("font_size", 21)


func slot_pos(j: int) -> Vector2:
	var n = game.slots.size()
	var total = n * cw + (n - 1) * gap
	return Vector2(ox + (bw - total) / 2 + j * (cw + gap), slots_y)


func col_x(c: int) -> float:
	return ox + gap + c * (cw + gap)


func stock_pos() -> Vector2:
	return Vector2(col_x(0 if left_hand else game.cols.size() - 1), stock_y)


func waste_pos() -> Vector2:
	return Vector2(col_x(1 if left_hand else game.cols.size() - 2), stock_y)


## Recomputes where every card belongs and moves it there.
func relayout(anim := true, shake: Array = []) -> void:
	if game == null or size.x < 10:
		return
	_metrics()
	var target = {}   # id -> [pos, visible, z]
	for i in game.stock.size():
		target[game.stock[i]] = [stock_pos(), i >= game.stock.size() - 2, 10 + i]
	for i in game.waste.size():
		# the last three opened cards lie fanned out to the left; only the top one can be taken
		var k = min(game.waste.size() - 1 - i, 2)
		target[game.waste[i]] = [waste_pos() + Vector2(k * cw * (0.3 if left_hand else -0.3), 0), i >= game.waste.size() - 4, 100 + i]
	var tab_h = tab_bottom - tab_y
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
		var flipped = anim and game.up[id] and not v.face_up and v.visible
		v.face_up = game.up[id]
		v.lifted = false
		v.done_mark = false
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
			v.rotation = 0.0
			continue
		if v.rotation != 0.0:
			create_tween().tween_property(v, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if t[1]:
			v.visible = true
			v.modulate.a = 1.0
			v.scale = Vector2(1.05, 1.05) if v.selected else Vector2.ONE
			if v.position.distance_to(t[0]) > 0.5 or id in shake:
				v.tw = create_tween()
				v.tw.tween_property(v, "position", t[0], 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				if id in shake:
					for dx in [9, -9, 6, -6, 0]:
						v.tw.tween_property(v, "position:x", t[0].x + dx, 0.045)
			if flipped:
				v.scale.x = 0.0
				create_tween().tween_property(v, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif v.visible:
			v.z_index = 900
			v.tw = create_tween()
			v.tw.tween_property(v, "position", t[0], 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if game.done[c.cat] and c.is_cat:
				# the collected category: a tick, a bounce, then it leaves the table
				v.z_index = 940
				v.done_mark = true
				v.queue_redraw()
				v.tw.tween_property(v, "scale", Vector2(1.28, 1.28), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				v.tw.tween_interval(0.34)
				v.tw.tween_property(v, "scale", Vector2(0.5, 0.5), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				v.tw.parallel().tween_property(v, "modulate:a", 0.0, 0.2)
			else:
				v.tw.tween_property(v, "modulate:a", 0.0, 0.14)
			v.tw.tween_callback(func(): v.visible = false)
	_count.text = str(game.stock.size())
	_count.visible = not game.stock.is_empty()
	_count.reset_size()
	var cs = _count.get_minimum_size()
	cs.x = max(cs.x, cs.y)
	_count.size = cs
	if count_style == "corner":
		_count.position = stock_pos() + Vector2((-cs.x * 0.3) if left_hand else (cw - cs.x * 0.7), -cs.y * 0.3)
	else:
		if count_style != "glass":
			cs = Vector2(max(cs.x, cw * 0.46), max(cs.x, cw * 0.46))
			_count.size = cs
		_count.position = stock_pos() + (Vector2(cw, ch) - cs) / 2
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
	# the tray the categories are collected in
	var tray = StyleBoxFlat.new()
	tray.bg_color = th.get("tray", Color(0, 0, 0, 0.05))
	tray.border_color = Color(1, 1, 1, 0.10)
	tray.set_border_width_all(1)
	tray.set_corner_radius_all(int(cw * 0.17))
	tray.anti_aliasing = true
	draw_style_box(tray, Rect2(ox + gap * 0.25, slots_y - gap * 0.75, bw - gap * 0.5, ch + gap * 1.5))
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
		# the face-up cards of a column are always one category, so they move together
		var first = game.first_up(c)
		if Rect2(col_x(c), col_y[c][first], cw, col_y[c][-1] + ch - col_y[c][first]).has_point(p):
			return {"k": "col", "i": c, "idx": first}
	return null


func _dst_at(p: Vector2):
	for j in game.slots.size():
		if Rect2(slot_pos(j), Vector2(cw, ch)).grow(gap / 2).has_point(p):
			return {"k": "slot", "i": j}
	if p.y > tab_y - gap / 2:
		for c in game.cols.size():
			if p.x >= col_x(c) - gap / 2 and p.x < col_x(c) + cw + gap / 2:
				return {"k": "col", "i": c}
	return null


## The face-up card under the pointer (a single card, also inside a stack), or -1.
func _card_at(p: Vector2) -> int:
	if not game.waste.is_empty() and Rect2(waste_pos(), Vector2(cw, ch)).has_point(p):
		return game.waste[-1]
	for c in game.cols.size():
		var col: Array = game.cols[c]
		for i in range(col.size() - 1, game.first_up(c) - 1, -1):
			if i >= 0 and Rect2(Vector2(col_x(c), col_y[c][i]), Vector2(cw, ch)).has_point(p):
				return col[i]
	return -1


## Long press: a bubble above the card with the word in the interface language.
func _peek(p: Vector2) -> void:
	var id = _card_at(p)
	if id < 0:
		return
	var c = game.cards[id]
	var text = ""
	if c.tr != "":
		text = "%s  =  %s" % [c.text, c.tr]
	elif c.pic and not c.is_cat:
		text = c.text
	if text == "":
		return
	_peeked = true
	if _tip == null:
		_tip = Label.new()
		_tip.z_index = 1500
		_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tip.add_theme_font_override("font", bold)
		_tip.add_theme_color_override("font_color", Color.WHITE)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.11, 0.14, 0.95)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		sb.shadow_color = Color(0, 0, 0, 0.25)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
		_tip.add_theme_stylebox_override("normal", sb)
		add_child(_tip)
	if _tip_tw != null:
		_tip_tw.kill()
	_tip.add_theme_font_size_override("font_size", 24)
	_tip.text = text
	_tip.reset_size()
	var sz = _tip.get_minimum_size()
	_tip.size = sz
	var vp = views[id].position
	_tip.position = Vector2(clamp(vp.x + cw / 2 - sz.x / 2, 6, size.x - sz.x - 6), max(4.0, vp.y - sz.y - 14))
	_tip.pivot_offset = Vector2(sz.x / 2, sz.y)
	_tip.visible = true
	_tip.modulate.a = 1.0
	_tip.scale = Vector2(0.7, 0.7)
	_tip_tw = create_tween()
	_tip_tw.tween_property(_tip, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	emit_signal("sfx", "select")
	emit_signal("peeked")


func _hide_tip(delay := 0.9) -> void:
	if _tip == null or not _tip.visible:
		return
	if _tip_tw != null:
		_tip_tw.kill()
	_tip_tw = create_tween()
	_tip_tw.tween_interval(delay)
	_tip_tw.tween_property(_tip, "modulate:a", 0.0, 0.18)
	_tip_tw.tween_callback(func(): _tip.visible = false)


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
			_peeked = false
			_hide_tip(0.0)
			_press_n += 1
			var n = _press_n
			var at = e.position
			get_tree().create_timer(0.42).timeout.connect(func():
				if _pressed and not _dragging and n == _press_n:
					_peek(at))
		elif _pressed:
			_pressed = false
			if _peeked:
				_hide_tip()
			elif _dragging:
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
	elif e is InputEventMouseMotion and _pressed and _press_src != null and not _peeked:
		if not _dragging and e.position.distance_to(_press_pos) > 10:
			_dragging = true
			clear_hint()
			sel = null
			_drag_ids = game.src_cards(_press_src)
			_grab = _press_pos - views[_drag_ids[0]].position
			relayout(false)
			set_process(true)
			emit_signal("sfx", "select")
		if _dragging:
			_drag_to = e.position - _grab
			for i in _drag_ids.size():
				var v: CardView = views[_drag_ids[i]]
				if v.tw != null:
					v.tw.kill()
				v.z_index = 1000 + i
				if not v.lifted:
					v.lifted = true
					v.queue_redraw()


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
				var at = slot_pos(ev.slot) + Vector2(cw, ch) / 2
				var col = game.cats[ev.completed].color
				create_tween().tween_callback(func(): fx.burst(at, col, cw)).set_delay(0.18)
			else:
				emit_signal("sfx", "place")
			relayout()
			_land(ids)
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
	# the hinted cards give a little wiggle
	for id in hint_ids:
		var tw = create_tween()
		for r in [0.07, -0.07, 0.045, -0.045, 0.0]:
			tw.tween_property(views[id], "rotation", r, 0.07)
