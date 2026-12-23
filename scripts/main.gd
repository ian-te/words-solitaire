extends Control
## App shell: menu, settings, HUD, win/lose dialogs, saving, sound.

const SAVE = "user://save.cfg"
const LIGHT = {"bg": Color("FFF3E4"), "bg2": Color("FBE0C8"), "card": Color("FFFFFF"), "border": Color("EAD9C7"),
	"text": Color("3D3654"), "muted": Color("9A8FA8"), "back": Color("5B6FB5"), "slot": Color("D9C4AE"),
	"accent": Color("EF6548"), "accent_edge": Color("C4472E"), "hint": Color("F2A12E"),
	"mint": Color("6FCFB5"), "mint_edge": Color("4FB096"), "on_mint": Color("1F4A3E"),
	"sel": Color("FFD3C7"), "panel": Color("FFFFFF"), "btn": Color("FFFFFF"), "edge": Color("EBD3BC"),
	"star_off": Color("EADBCB"), "shadow": 0.14}
const DARK = {"bg": Color("221C2C"), "bg2": Color("17121F"), "card": Color("332B41"), "border": Color("4A4059"),
	"text": Color("F3EAF2"), "muted": Color("A99BB5"), "back": Color("46548F"), "slot": Color("4A4059"),
	"accent": Color("EF6F54"), "accent_edge": Color("B04A36"), "hint": Color("F6B34A"),
	"mint": Color("6FCFB5"), "mint_edge": Color("4A9A86"), "on_mint": Color("17362E"),
	"sel": Color("6B3A3A"), "panel": Color("2C2439"), "btn": Color("3A3049"), "edge": Color("1A1422"),
	"star_off": Color("4A4059"), "shadow": 0.45}

# Table styles: cloth colours (top, bottom), card back, its pattern and the cloth pattern,
# for the light and the dark theme. The cards themselves stay the same.
const TABLES = ["sand", "felt", "sea", "plum", "rose"]
const TABLE = {
	"sand": {"light": ["FFF3E4", "FBE0C8", "5B6FB5"], "dark": ["221C2C", "17121F", "46548F"], "back_pat": 0, "pat": 0, "on_dark": false},
	"felt": {"light": ["3FA07A", "2B7458", "E0604A"], "dark": ["17402F", "0D261C", "8C3A32"], "back_pat": 1, "pat": 1, "on_dark": true},
	"sea": {"light": ["4C9BD0", "2D6AA0", "F2A93B"], "dark": ["15344F", "0A1C2E", "A87420"], "back_pat": 2, "pat": 2, "on_dark": true},
	"plum": {"light": ["8667A8", "5A3F7A", "35B0A6"], "dark": ["2C2038", "171020", "1F6F6B"], "back_pat": 3, "pat": 3, "on_dark": true},
	"rose": {"light": ["FBE1E6", "F3C3CF", "C4567E"], "dark": ["2A1A1F", "180E12", "7E3A50"], "back_pat": 2, "pat": 1, "on_dark": false},
}

var S = {"ui_lang": "en", "word_lang": "same", "move_limit": false, "timer": false, "emoji": true,
	"sound": true, "vibro": true, "theme": "auto", "table": "auto", "hand": "hand_right"}
var stars := {}        # "difficulty:level" -> 1..3
var last_diff := 0
var seen_how := false

var th: Dictionary
var font: Font
var bold: Font
var bg: ColorRect
var bg_grad: TextureRect
var bg_pat: TableBg
var gth: Dictionary   # the theme on the table: th with the table style's colours
var screen: Control
var overlay: Control       # dialogs: see _panel
var toast_layer: Control   # short messages: see show_toast
var board: Board
var game: Game
var diff := 0
var level := 1
var _scroll_keep := 0
var elapsed := 0.0
var playing := false
var move_cap := 0
var time_cap := 0.0
var lbl_level: Label
var lbl_moves: Label
var lbl_time: Label
var toast: Label
var toast_tw: Tween
var players: Array = []
var sounds := {}


func _ready() -> void:
	_load()
	font = _nunito(700)
	bold = _nunito(900)
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	# Layers, bottom to top: the screen (menus or the table, where cards order
	# themselves with z_index), dialogs, toasts. Dialogs and toasts live on their own
	# canvas layers, so nothing on the table can ever be drawn over them.
	overlay = _layer(10)
	toast_layer = _layer(20)
	for i in 4:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for n in ["place", "draw", "select", "error", "complete", "win", "hint"]:
		sounds[n] = load("res://assets/sfx/%s.wav" % n)
	_apply_theme()
	show_menu()
	if _debug_start():
		return
	if not seen_how:
		seen_how = true
		_save()
		show_how()


## Web only: index.html?level=12&lang=ru&words=nl&theme=dark jumps straight into a level.
## Handy for testing and for sharing a particular deal.
func _layer(order: int) -> Control:
	var cl = CanvasLayer.new()
	cl.layer = order
	add_child(cl)
	var c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(c)
	return c


func _nunito(weight: int) -> Font:
	var f = FontVariation.new()
	f.base_font = load("res://assets/fonts/Nunito.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


func _debug_start() -> bool:
	if not OS.has_feature("web"):
		return false
	var q = str(JavaScriptBridge.eval("window.location.search", true)).trim_prefix("?")
	var args = {}
	for part in q.split("&", false):
		var kv = part.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	if not args.has("level") and not args.has("screen"):
		return false
	if args.get("lang", "") in Strings.LANGS:
		S.ui_lang = args.lang
	if args.get("words", "") in Strings.LANGS:
		S.word_lang = args.words
	if args.get("theme", "") in ["light", "dark"]:
		S.theme = args.theme
	if args.get("hand", "") == "left":
		S.hand = "hand_left"
	if args.get("table", "") in TABLES:
		S.table = args.table
	_apply_theme()
	if args.has("screen"):
		# screen=levels|settings|home with made-up progress (store screenshots)
		for n in range(1, int(args.get("done", "0")) + 1):
			stars["%d:%d" % [int(args.get("diff", "0")), n]] = 2 if n % 4 == 2 else 3
		match args.screen:
			"levels": show_levels(int(args.get("diff", "0")))
			"settings": show_settings()
			_: show_menu()
		return true
	start_level(max(1, int(args.level)), clamp(int(args.get("diff", "1")), 0, Content.DIFFS - 1))
	# play=N makes the first N moves of a winning line at once (store screenshots)
	for i in int(args.get("play", "0")):
		var sol = game.solve(30, i + 1)
		if sol.is_empty():
			break
		if sol[0].has("draw"):
			game.draw()
		else:
			var ev = game.apply_move(sol[0].src, sol[0].dst)
			if ev.completed >= 0:
				board.done_pos[ev.completed] = board.slot_pos(ev.slot)
	board.relayout(false)
	_update_hud()
	if game.is_won():
		_win()
	elif args.has("hint"):
		board.do_hint()
	elif args.has("auto"):
		_auto_play(float(args.auto))
	return true


## auto=SECONDS plays a winning line through the real board, one move per interval.
func _auto_play(step: float) -> void:
	var b = board
	while playing and board == b:
		await get_tree().create_timer(max(0.1, step)).timeout
		if not playing or board != b:
			return
		var sol = game.solve(30, game.moves + 1)
		if sol.is_empty():
			return
		if sol[0].has("draw"):
			board.do_draw()
		else:
			board.attempt(sol[0].src, sol[0].dst)


# ------------------------------------------------------------- persistence --

func _load() -> void:
	var loc = OS.get_locale_language()
	if loc in Strings.LANGS:
		S.ui_lang = loc
	var cf = ConfigFile.new()
	if cf.load(SAVE) != OK:
		return
	for k in S.keys():
		S[k] = cf.get_value("settings", k, S[k])
	stars = cf.get_value("progress", "levels", {})
	last_diff = clamp(int(cf.get_value("progress", "last_diff", 0)), 0, Content.DIFFS - 1)
	seen_how = cf.get_value("progress", "seen_how", false)


func _save() -> void:
	var cf = ConfigFile.new()
	for k in S.keys():
		cf.set_value("settings", k, S[k])
	cf.set_value("progress", "levels", stars)
	cf.set_value("progress", "last_diff", last_diff)
	cf.set_value("progress", "seen_how", seen_how)
	cf.save(SAVE)


# ------------------------------------------------------------------ helpers --

func t(key: String) -> String:
	return Strings.T[key][S.ui_lang]


func _apply_theme() -> void:
	var dark = S.theme == "dark"
	if S.theme == "auto":
		dark = DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode()
	th = DARK if dark else LIGHT
	gth = th
	_paint_bg(th.bg, th.bg2, Color(0, 0, 0, 0.0), 0, 0.0)


## The style of the table for level n: the chosen one, or a new one every five levels.
func _table_theme(n: int) -> Dictionary:
	var name = S.table if S.table in TABLES else TABLES[(int((n - 1) / 5) + diff) % TABLES.size()]
	var st = TABLE[name]
	var dark = th == DARK
	var c = st.dark if dark else st.light
	var d = th.duplicate()
	d.bg = Color(c[0])
	d.bg2 = Color(c[1])
	d.back = Color(c[2])
	d.back_pat = st.back_pat
	var deep = st.on_dark or dark
	d.slot = Color(1, 1, 1, 0.34) if deep else th.slot
	d.muted = Color(1, 1, 1, 0.7) if deep else th.muted
	d.hud = Color.WHITE if deep else th.text
	d.shadow = th.shadow * (1.5 if st.on_dark and not dark else 1.0)
	d.pat = st.pat
	d.tray = Color(0, 0, 0, 0.17) if deep else Color(0, 0, 0, 0.055)
	d.ink = Color(1, 1, 1, 0.06) if deep else Color(0, 0, 0, 0.045)
	return d


func _paint_bg(top: Color, bottom: Color, ink: Color, pat: int, edge: float) -> void:
	bg.color = top
	# the table: lighter at the top, a little deeper towards the bottom
	if bg_grad == null:
		bg_grad = TextureRect.new()
		bg_grad.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_grad.stretch_mode = TextureRect.STRETCH_SCALE
		bg_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(bg_grad)
	var gr = Gradient.new()
	gr.set_color(0, top)
	gr.set_color(1, bottom)
	var gt = GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 8
	gt.height = 256
	bg_grad.texture = gt
	if bg_pat == null:
		bg_pat = TableBg.new()
		bg_pat.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.add_child(bg_pat)
	bg_pat.ink = ink
	bg_pat.pattern = pat
	bg_pat.edge = edge
	bg_pat.queue_redraw()
	RenderingServer.set_default_clear_color(top)


func _sb(color: Color, radius := 14, border = null) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(12)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, th.shadow * 0.55)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	if border != null:
		sb.border_color = border
		sb.set_border_width_all(2)
	return sb


func mk_label(text: String, fsize: int, color = null, strong := false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", bold if strong else font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", th.text if color == null else color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The chunky button of the game: a face with a darker edge under it that it sinks into
## when pressed. kind: tile (card-coloured), accent (the main action), mint, sel, flat.
func _btn_box(bg: Color, edge, radius: int, edge_h: int) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	if edge != null:
		sb.border_width_bottom = edge_h
		sb.border_color = edge
	return sb


func style_button(b: Button, kind: String, radius := 14) -> void:
	var base = th.btn
	var fg = th.text
	var edge = th.edge
	match kind:
		"accent":
			base = th.accent
			fg = Color.WHITE
			edge = th.accent_edge
		"mint":
			base = th.mint
			fg = th.on_mint
			edge = th.mint_edge
		"sel":
			base = th.sel
			edge = th.accent
		"flat":
			base = Color(0, 0, 0, 0)
			edge = null
	var normal = _btn_box(base, edge, radius, 4)
	var pressed = _btn_box(base.darkened(0.06) if kind != "flat" else Color(th.text, 0.08), edge, radius, 1)
	if edge != null:
		pressed.expand_margin_top = -3.0
	var off = _btn_box(Color(base, 0.5) if kind != "flat" else base, null if edge == null else Color(edge, 0.5), radius, 4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.38))
	b.add_theme_color_override("icon_disabled_color", Color(fg, 0.38))


func mk_button(text: String, cb: Callable, primary := false, fsize := 20, kind := "", icon := "") -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_override("font", bold if primary else _heavy())
	b.add_theme_font_size_override("font_size", fsize)
	style_button(b, kind if kind != "" else ("accent" if primary else "tile"))
	if icon != "":
		b.icon = load("res://assets/ui/%s.svg" % icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 10)
	b.custom_minimum_size = Vector2(0, 58)
	b.pressed.connect(cb)
	return b


var _heavy_font: Font
func _heavy() -> Font:
	if _heavy_font == null:
		_heavy_font = _nunito(800)
	return _heavy_font


func icon_button(icon: String, cb: Callable, kind := "flat", color = null) -> Button:
	var b = mk_button("", cb, false, 16, kind, icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 24)
	b.custom_minimum_size = Vector2(48, 48)
	if color != null:
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(c, color)
	return b


func play(sound_name: String) -> void:
	if not S.sound:
		return
	for p in players:
		if not p.playing:
			p.stream = sounds[sound_name]
			p.play()
			return
	players[0].stream = sounds[sound_name]
	players[0].play()


func buzz(ms: int) -> void:
	if S.vibro:
		Input.vibrate_handheld(ms)


func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


func _safe_bottom() -> float:
	# ... and of the home indicator / gesture bar at the bottom: the buttons there must
	# stay above the strip the system takes swipes from.
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("(function(){var d=document.createElement('div');d.style.cssText='position:fixed;bottom:0;height:env(safe-area-inset-bottom,0px)';document.body.appendChild(d);var h=d.offsetHeight;d.remove();return h*1.0/window.innerHeight;})()", true)
		return (float(v) if v != null else 0.0) * size.y
	if not OS.has_feature("mobile"):
		return 0.0
	var win = DisplayServer.window_get_size()
	if win.y <= 0:
		return 0.0
	var safe = DisplayServer.get_display_safe_area()
	return max(0.0, win.y - safe.position.y - safe.size.y) * size.y / win.y


## A short pattern of pulses: [milliseconds on, pause in seconds, ...].
func buzz_pattern(pattern: Array) -> void:
	if not S.vibro:
		return
	var at = 0.0
	for i in range(0, pattern.size(), 2):
		var ms = pattern[i]
		if at <= 0.0:
			Input.vibrate_handheld(ms)
		else:
			get_tree().create_timer(at).timeout.connect(func(): Input.vibrate_handheld(ms))
		at += ms / 1000.0 + (pattern[i + 1] if i + 1 < pattern.size() else 0.0)


func _safe_top() -> float:
	# On phones keep clear of the notch / status bar.
	if not OS.has_feature("mobile") or OS.has_feature("web"):
		return 0.0
	var win = DisplayServer.window_get_size()
	if win.y <= 0:
		return 0.0
	return DisplayServer.get_display_safe_area().position.y * size.y / win.y


func _column(width: float) -> VBoxContainer:
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(width, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	return box


func _spacer(h: float) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


# ------------------------------------------------------------------ levels --

func level_name(d: int, n: int) -> String:
	return "%s %d" % [t("diff%d" % d), n]


func solved_count(d: int) -> int:
	var k = 0
	for n in range(1, Content.LEVELS + 1):
		if stars.has("%d:%d" % [d, n]):
			k += 1
	return k


## The first level of a difficulty that is not solved yet; 0 when all are.
func next_level(d: int) -> int:
	for n in range(1, Content.LEVELS + 1):
		if not stars.has("%d:%d" % [d, n]):
			return n
	return 0


# --------------------------------------------------------------------- menu --

## A scrolling column of things under an optional header with a back button.
func _page(title := "", back := Callable(), right: Control = null) -> VBoxContainer:
	playing = false
	board = null
	_clear(screen)
	_clear(overlay)
	gth = th
	_paint_bg(th.bg, th.bg2, Color(th.accent, 0.05), 1, 0.0)
	var side = max(16.0, (size.x - 460.0) / 2.0)
	var root = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_top = _safe_top() + 6
	root.add_theme_constant_override("separation", 4)
	screen.add_child(root)
	if title != "":
		var top = MarginContainer.new()
		top.add_theme_constant_override("margin_left", int(side) - 10)
		top.add_theme_constant_override("margin_right", int(side))
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		row.add_child(icon_button("back", back))
		var l = mk_label(title, 24, null, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if right != null:
			row.add_child(right)
		top.add_child(row)
		root.add_child(top)
	var scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var m = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", int(side))
	m.add_theme_constant_override("margin_right", int(side))
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 28 + int(_safe_bottom()))
	scroll.add_child(m)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	m.add_child(col)
	return col


func _section(col: Control, text: String) -> void:
	var l = mk_label(text.to_upper(), 13, th.muted, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_spacer(2))
	col.add_child(l)


## A row of buttons of which one is chosen.
func _segment(labels: Array, current: int, pick: Callable, fsize := 14) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in labels.size():
		var b = mk_button(labels[i], func(): pick.call(i), false, fsize, "accent" if i == current else "tile")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		for nm in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(nm)
			sb.content_margin_left = 2
			sb.content_margin_right = 2
		row.add_child(b)
	return row


func show_menu() -> void:
	var col = _page()
	var top = HBoxContainer.new()
	var titles = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -2)
	var tl = mk_label(t("title"), 36, null, true)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(tl)
	var sl = mk_label(t("tagline"), 15, th.muted)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titles.add_child(sl)
	top.add_child(titles)
	var gear = icon_button("gear", show_settings, "tile")
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(gear)
	col.add_child(_spacer(12))
	col.add_child(top)
	col.add_child(_spacer(6))

	var d = last_diff
	var n = next_level(d)
	if n == 0:
		n = 1
	var pb = mk_button(t("play_named") % level_name(d, n), func(): start_level(n, d), true, 19, "accent", "play")
	pb.custom_minimum_size = Vector2(0, 64)
	col.add_child(pb)

	_section(col, t("levels"))
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	for dd in Content.DIFFS:
		var b = mk_button("", func(): show_levels(dd), false, 16, "tile")
		b.custom_minimum_size = Vector2(0, 92)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v = VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 14
		v.offset_right = -14
		v.offset_top = 10
		v.offset_bottom = -16
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		var a = mk_label(t("diff%d" % dd), 19, null, true)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(a)
		var solved = solved_count(dd)
		var c = mk_label(t("count") % [solved, Content.LEVELS], 13, th.muted)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(c)
		var grow = _spacer(0)
		grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(grow)
		var bar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		bar.max_value = Content.LEVELS
		bar.value = solved
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bb = StyleBoxFlat.new()
		bb.bg_color = th.star_off
		bb.set_corner_radius_all(4)
		var bf = StyleBoxFlat.new()
		bf.bg_color = th.mint
		bf.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("background", bb)
		bar.add_theme_stylebox_override("fill", bf)
		v.add_child(bar)
		b.add_child(v)
		grid.add_child(b)
	col.add_child(_spacer(2))
	var hb = mk_button(t("how"), show_how, false, 17, "tile", "bulb")
	col.add_child(hb)


func show_levels(d: int) -> void:
	d = clamp(d, 0, Content.DIFFS - 1)
	var col = _page(t("levels"), show_menu)
	var names = []
	for i in Content.DIFFS:
		names.append(t("diff%d" % i))
	col.add_child(_segment(names, d, show_levels, 13))
	var nxt = next_level(d)
	if nxt > 0:
		var nb = mk_button(t("next_in_order") % nxt, func(): start_level(nxt, d), true, 17, "accent", "play")
		col.add_child(nb)
	var grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	var target: Control = null
	for n in range(1, Content.LEVELS + 1):
		var got = int(stars.get("%d:%d" % [d, n], 0))
		var b = mk_button(str(n), func(): start_level(n, d), false, 17, "mint" if got > 0 else ("sel" if n == nxt else "tile"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 58)
		for nm in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(nm)
			sb.content_margin_left = 0
			sb.content_margin_right = 0
			if got > 0:
				sb.content_margin_bottom = 20
				sb.content_margin_top = 2
		if got > 0:
			var st = Stars.new()
			st.count = got
			st.on = th.on_mint
			st.off = Color(th.on_mint, 0.2)
			st.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			st.offset_top = -21
			st.offset_bottom = -10
			b.add_child(st)
		if n == nxt:
			target = b
		grid.add_child(b)
	if target != null:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(target):
			var scroll: ScrollContainer = target.get_parent().get_parent().get_parent().get_parent()
			scroll.scroll_vertical = int(max(0.0, target.global_position.y - scroll.global_position.y - scroll.size.y * 0.4))


## Opens a dialog over everything and returns the column to fill. The table under it
## is dimmed and takes no taps; with `dismiss` a tap beside the dialog closes it.
func _panel(width: float, dismiss := false) -> VBoxContainer:
	_clear(overlay)
	var dim = ColorRect.new()
	dim.color = Color(0.07, 0.05, 0.1, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	if dismiss:
		dim.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				close_panel())
	overlay.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var pc = PanelContainer.new()
	var sb = _sb(th.panel, 24)
	sb.set_content_margin_all(24)
	sb.border_width_bottom = 5
	sb.border_color = th.edge
	sb.shadow_size = 18
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_offset = Vector2(0, 8)
	pc.add_theme_stylebox_override("panel", sb)
	center.add_child(pc)
	var box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(min(width, size.x - 80), 0)
	box.add_theme_constant_override("separation", 12)
	pc.add_child(box)
	# the dialog pops in
	dim.modulate.a = 0.0
	pc.modulate.a = 0.0
	var tw = create_tween().set_parallel(true)
	tw.tween_property(dim, "modulate:a", 1.0, 0.16)
	tw.tween_property(pc, "modulate:a", 1.0, 0.12)
	pc.scale = Vector2(0.9, 0.9)
	pc.resized.connect(func(): pc.pivot_offset = pc.size / 2)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return box


func close_panel() -> void:
	_clear(overlay)


func has_panel() -> bool:
	return overlay.get_child_count() > 0


func show_how() -> void:
	var box = _panel(430, true)
	box.add_child(mk_label(t("how"), 28, null, true))
	var l = mk_label(t("how_text"), 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	box.add_child(mk_button(t("close"), close_panel, true))


func _set_opt(key: String, v) -> void:
	var scroll = screen.find_child("Scroll", true, false)
	_scroll_keep = scroll.scroll_vertical if scroll != null else 0
	S[key] = v
	_save()
	_apply_theme()
	show_settings()


func show_settings() -> void:
	var col = _page(t("settings"), show_menu)
	var lang_names = []
	for l in Strings.LANGS:
		lang_names.append(Strings.LANG_NAMES[l])
	_section(col, t("s_ui_lang"))
	col.add_child(_segment(lang_names, Strings.LANGS.find(S.ui_lang), func(i): _set_opt("ui_lang", Strings.LANGS[i])))
	_section(col, t("s_word_lang"))
	var wl = ["same"] + Strings.LANGS
	col.add_child(_segment([t("same_short")] + lang_names, wl.find(S.word_lang), func(i): _set_opt("word_lang", wl[i]), 13))
	var note = mk_label(t("mixed_note"), 13, th.muted)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)
	_section(col, t("s_theme"))
	var themes = ["auto", "light", "dark"]
	col.add_child(_segment([t("auto"), t("light"), t("dark")], themes.find(S.theme), func(i): _set_opt("theme", themes[i])))
	_section(col, t("s_table"))
	var tables = ["auto"] + TABLES
	for r in 2:
		var part = tables.slice(r * 3, r * 3 + 3)
		var labels = []
		for v in part:
			labels.append(t("tbl_" + v))
		col.add_child(_segment(labels, part.find(S.table), func(i): _set_opt("table", part[i])))
	_section(col, t("s_hand"))
	var hands = ["hand_left", "hand_right"]
	col.add_child(_segment([t("hand_left"), t("hand_right")], hands.find(S.hand), func(i): _set_opt("hand", hands[i])))
	col.add_child(_spacer(4))
	for key in ["emoji", "sound", "vibro", "move_limit", "timer"]:
		var row = HBoxContainer.new()
		var l = mk_label(t("s_" + key), 17)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var on: bool = S[key]
		var b = mk_button(t("on") if on else t("off"), func(): _set_opt(key, not on), false, 15, "mint" if on else "tile")
		b.custom_minimum_size = Vector2(76, 42)
		row.add_child(b)
		col.add_child(row)
	col.add_child(_spacer(6))
	col.add_child(mk_label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 13, th.muted))
	if _scroll_keep > 0:
		var keep = _scroll_keep
		_scroll_keep = 0
		await get_tree().process_frame
		await get_tree().process_frame
		var scroll = screen.find_child("Scroll", true, false)
		if scroll != null:
			scroll.scroll_vertical = keep


# --------------------------------------------------------------------- game --

func start_level(n: int, d := -1) -> void:
	if d >= 0:
		diff = d
	level = clamp(n, 1, Content.LEVELS)
	n = level
	last_diff = diff
	_save()
	_clear(screen)
	_clear(overlay)
	var wl = S.ui_lang if S.word_lang == "same" else S.word_lang
	game = Content.build(diff, n, wl, S.ui_lang, S.emoji)
	move_cap = int(ceil(game.par * 1.6)) + 6
	time_cap = 40.0 + game.cards.size() * 8.0
	elapsed = 0.0
	playing = true

	gth = _table_theme(n)
	_paint_bg(gth.bg, gth.bg2, gth.ink, gth.pat, 0.14 if th == DARK else 0.1)
	var top = _safe_top()
	var hud = HBoxContainer.new()
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = 12
	hud.offset_right = -12
	hud.offset_top = top + 8
	hud.offset_bottom = top + 60
	hud.add_theme_constant_override("separation", 10)
	screen.add_child(hud)
	hud.add_child(icon_button("back", func(): show_levels(diff), "flat", gth.hud))
	lbl_level = mk_label(level_name(diff, n), 21, gth.hud, true)
	lbl_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(lbl_level)
	lbl_moves = mk_label("", 18, gth.muted)
	hud.add_child(lbl_moves)
	lbl_time = mk_label("", 18, gth.muted)
	lbl_time.custom_minimum_size = Vector2(56, 0)
	lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(lbl_time)
	# Restart sits up here, away from the thumbs, and asks first
	hud.add_child(icon_button("restart", _ask_restart, "flat", gth.hud))

	board = Board.new()
	board.th = gth
	board.left_hand = S.hand == "hand_left"
	board.font = font
	board.bold = bold
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = top + 66
	board.offset_bottom = -6 - _safe_bottom()
	screen.add_child(board)
	board.buttons = [mk_button(t("undo"), func(): board.do_undo(), false, 19, "tile", "undo"),
		mk_button(t("hint"), func(): board.do_hint(), false, 19, "tile", "bulb")]
	for b in board.buttons:
		b.custom_minimum_size = Vector2.ZERO
		board.add_child(b)
	board.moved.connect(_on_moved)
	board.mistake.connect(func(): buzz(60); _update_hud(); _check_lose())
	board.peeked.connect(func(): buzz(12))
	board.message.connect(func(key): show_toast(t(key)))
	board.sfx.connect(func(n):
		play(n)
		if n == "place":
			buzz(10))
	board.setup(game)
	board.deal_in()
	play("draw")

	toast = mk_label("", 18, Color.WHITE)
	toast.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.1, 0.12, 0.92), 14))
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in toast_layer.get_children():
		c.queue_free()
	toast_layer.add_child(toast)
	_update_hud()


func _ask_restart() -> void:
	if game == null or game.moves == 0:
		start_level(level)
		return
	var box = _panel(360, true)
	box.add_child(mk_label(t("restart_q"), 24, null, true))
	box.add_child(_spacer(4))
	box.add_child(mk_button(t("restart"), func(): start_level(level), true))
	box.add_child(mk_button(t("back"), close_panel))


func show_toast(text: String) -> void:
	toast.text = text
	toast.visible = true
	toast.modulate.a = 1.0
	var w = min(size.x - 40, 440.0)
	toast.size = Vector2(w, 0)
	toast.position = Vector2((size.x - w) / 2, size.y * 0.42)
	if toast_tw != null:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_interval(2.2)
	toast_tw.tween_property(toast, "modulate:a", 0.0, 0.4)
	toast_tw.tween_callback(func(): toast.visible = false)


func _fmt_time(sec: float) -> String:
	var s = int(max(sec, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


func _moves_used() -> int:
	return game.moves + game.mistakes


func _update_hud() -> void:
	if S.move_limit:
		lbl_moves.text = t("moves_left") % max(move_cap - _moves_used(), 0)
	else:
		lbl_moves.text = t("moves") % game.moves
	lbl_time.text = _fmt_time(time_cap - elapsed if S.timer else elapsed)
	board.buttons[0].disabled = game.history.is_empty()


func _process(delta: float) -> void:
	if not playing:
		return
	elapsed += delta
	lbl_time.text = _fmt_time(time_cap - elapsed if S.timer else elapsed)
	if S.timer and elapsed >= time_cap:
		_lose("lose_time")


func _on_moved(ev: Dictionary) -> void:
	_update_hud()
	if ev.completed >= 0:
		buzz_pattern([18, 0.08, 18, 0.08, 45])
	if game.is_won():
		_win()
	else:
		_check_lose()


func _check_lose() -> void:
	if playing and S.move_limit and _moves_used() >= move_cap:
		_lose("lose_moves")


func _lose(key: String) -> void:
	playing = false
	board.locked = true
	play("error")
	var box = _panel(380)
	box.add_child(mk_label(t(key), 28, null, true))
	box.add_child(_spacer(6))
	box.add_child(mk_button(t("retry"), func(): start_level(level), true))
	box.add_child(mk_button(t("levels"), func(): show_levels(diff)))


func _win() -> void:
	playing = false
	board.locked = true
	var n = 1
	if game.mistakes == 0 and game.moves <= game.par * 1.35 + 2:
		n = 3
	elif game.mistakes <= 2 and game.moves <= game.par * 1.8 + 4:
		n = 2
	var key = "%d:%d" % [diff, level]
	stars[key] = max(int(stars.get(key, 0)), n)
	_save()
	play("win")
	# confetti over the whole table
	var b = board
	for i in 5:
		get_tree().create_timer(0.25 + i * 0.13).timeout.connect(func():
			if board == b and b != null:
				var c = Color.html(Content.PALETTE[i % Content.PALETTE.size()])
				b.fx.burst(Vector2(b.size.x * (0.15 + 0.175 * i), b.size.y * (0.45 if i % 2 else 0.6)), c, b.cw, 26))
	# let the last category finish its bow first
	await get_tree().create_timer(0.95).timeout
	buzz_pattern([30, 0.07, 30, 0.07, 90])
	if board == null or playing:
		return
	var box = _panel(400)
	box.add_child(mk_label(t("win"), 30, null, true))
	var st = Stars.new()
	st.count = n
	st.on = th.hint
	st.off = th.star_off
	st.custom_minimum_size = Vector2(0, 56)
	box.add_child(st)
	box.add_child(mk_label(t("win_stats") % [game.moves, game.mistakes, _fmt_time(elapsed)], 17, th.muted))
	box.add_child(_spacer(6))
	if level < Content.LEVELS:
		box.add_child(mk_button(t("next"), func(): start_level(level + 1), true, 20, "accent", "play"))
	box.add_child(mk_button(t("levels"), func(): show_levels(diff)))
