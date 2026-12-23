extends Control
## App shell: menu, settings, HUD, win/lose dialogs, saving, sound.

const SAVE = "user://save.cfg"
const LIGHT = {"bg": Color("F3F1EC"), "card": Color("FFFFFF"), "border": Color("D5D0C5"), "text": Color("23262B"),
	"muted": Color("7A7F87"), "back": Color("56688C"), "slot": Color("C4BEB0"), "accent": Color("2E86AB"),
	"hint": Color("E08A00"), "panel": Color("FFFFFF"), "btn": Color("FFFFFF"), "bg2": Color("E3DED2"), "shadow": 0.16}
const DARK = {"bg": Color("15171C"), "card": Color("272B34"), "border": Color("3C424F"), "text": Color("ECEDEF"),
	"muted": Color("9AA0AA"), "back": Color("3E4D73"), "slot": Color("3A3F4B"), "accent": Color("4FA8CF"),
	"hint": Color("F2A541"), "panel": Color("21242C"), "btn": Color("2A2E38"), "bg2": Color("0D0F13"), "shadow": 0.45}
# Table styles: cloth colours (top, bottom), card back, its pattern and the cloth pattern,
# for the light and the dark theme. The cards themselves stay the same.
const TABLES = ["sand", "felt", "sea", "plum", "rose"]
const TABLE = {
	"sand": {"light": ["F3F1EC", "E3DED2", "56688C"], "dark": ["15171C", "0D0F13", "3E4D73"], "back_pat": 0, "pat": 0, "on_dark": false},
	"felt": {"light": ["3E9470", "2A6B50", "B8483D"], "dark": ["17402F", "0D261C", "8C3A32"], "back_pat": 1, "pat": 1, "on_dark": true},
	"sea": {"light": ["4F93BD", "2C618C", "E0A030"], "dark": ["15344F", "0A1C2E", "A87420"], "back_pat": 2, "pat": 2, "on_dark": true},
	"plum": {"light": ["7D5F93", "523A68", "2B9A94"], "dark": ["2C2038", "171020", "1F6F6B"], "back_pat": 3, "pat": 3, "on_dark": true},
	"rose": {"light": ["F6E3E1", "EBC9CB", "B4506E"], "dark": ["2A1A1F", "180E12", "7E3A50"], "back_pat": 2, "pat": 1, "on_dark": false},
}

var S = {"ui_lang": "en", "word_lang": "same", "move_limit": false, "timer": false, "emoji": true,
	"sound": true, "vibro": true, "theme": "auto", "table": "auto", "hand": "hand_right"}
var unlocked := 1
var stars := {}
var seen_how := false

var th: Dictionary
var font: Font
var bold: Font
var bg: ColorRect
var bg_grad: TextureRect
var bg_pat: TableBg
var gth: Dictionary   # the theme on the table: th with the table style's colours
var screen: Control
var overlay: Control
var board: Board
var game: Game
var level := 1
var pick := 1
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
	var base = ThemeDB.fallback_font
	font = FontVariation.new()
	font.base_font = base
	font.variation_embolden = 0.35
	bold = FontVariation.new()
	bold.base_font = base
	bold.variation_embolden = 0.9
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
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
func _debug_start() -> bool:
	if not OS.has_feature("web"):
		return false
	var q = str(JavaScriptBridge.eval("window.location.search", true)).trim_prefix("?")
	var args = {}
	for part in q.split("&", false):
		var kv = part.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	if not args.has("level"):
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
	start_level(max(1, int(args.level)))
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
	unlocked = cf.get_value("progress", "unlocked", 1)
	stars = cf.get_value("progress", "stars", {})
	seen_how = cf.get_value("progress", "seen_how", false)


func _save() -> void:
	var cf = ConfigFile.new()
	for k in S.keys():
		cf.set_value("settings", k, S[k])
	cf.set_value("progress", "unlocked", unlocked)
	cf.set_value("progress", "stars", stars)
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
	var name = S.table if S.table in TABLES else TABLES[int((n - 1) / 5) % TABLES.size()]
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


func mk_button(text: String, cb: Callable, primary := false, fsize := 22) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_override("font", bold if primary else font)
	b.add_theme_font_size_override("font_size", fsize)
	var base = th.accent if primary else th.btn
	var fg = Color.WHITE if primary else th.text
	b.add_theme_stylebox_override("normal", _sb(base))
	b.add_theme_stylebox_override("hover", _sb(base.lightened(0.06)))
	b.add_theme_stylebox_override("pressed", _sb(base.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", _sb(Color(base, 0.45)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.4))
	b.custom_minimum_size = Vector2(0, 58)
	b.pressed.connect(cb)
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


# --------------------------------------------------------------------- menu --

func show_menu() -> void:
	playing = false
	board = null
	_clear(screen)
	_clear(overlay)
	gth = th
	_paint_bg(th.bg, th.bg2, Color(0, 0, 0, 0.0), 0, 0.0)
	pick = clamp(pick, 1, unlocked)
	var box = _column(380)
	box.add_child(mk_label(t("title"), 40, null, true))
	box.add_child(mk_label(t("tagline"), 19, th.muted))
	box.add_child(_spacer(26))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var prev = mk_button("<", func(): pick -= 1; show_menu())
	prev.custom_minimum_size = Vector2(64, 58)
	prev.disabled = pick <= 1
	var nxt = mk_button(">", func(): pick += 1; show_menu())
	nxt.custom_minimum_size = Vector2(64, 58)
	nxt.disabled = pick >= unlocked
	var mid = VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(mk_label(t("level") % pick, 26, null, true))
	var st = Stars.new()
	st.count = int(stars.get(pick, 0))
	st.on = th.hint
	st.off = th.slot
	st.custom_minimum_size = Vector2(0, 22)
	mid.add_child(st)
	row.add_child(prev)
	row.add_child(mid)
	row.add_child(nxt)
	box.add_child(row)
	var pb = mk_button(t("play"), func(): start_level(pick), true, 26)
	pb.custom_minimum_size = Vector2(0, 72)
	box.add_child(pb)
	box.add_child(_spacer(18))
	box.add_child(mk_button(t("settings"), show_settings))
	box.add_child(mk_button(t("how"), show_how))


func _panel(width: float) -> VBoxContainer:
	_clear(overlay)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var pc = PanelContainer.new()
	var sb = _sb(th.panel, 22)
	sb.set_content_margin_all(24)
	pc.add_theme_stylebox_override("panel", sb)
	center.add_child(pc)
	var box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(min(width, size.x - 80), 0)
	box.add_theme_constant_override("separation", 12)
	pc.add_child(box)
	return box


func show_how() -> void:
	var box = _panel(430)
	box.add_child(mk_label(t("how"), 28, null, true))
	var l = mk_label(t("how_text"), 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	box.add_child(mk_button(t("close"), func(): _clear(overlay), true))


func _value_text(key: String, v) -> String:
	if v is bool:
		return t("on") if v else t("off")
	if key == "ui_lang" or (key == "word_lang" and v != "same"):
		return Strings.LANG_NAMES[v]
	if key == "table":
		return t("tbl_" + v)
	return t(v)


func show_settings() -> void:
	var box = _panel(440)
	box.add_child(mk_label(t("settings"), 28, null, true))
	var defs = [["ui_lang", Strings.LANGS], ["word_lang", ["same"] + Strings.LANGS], ["move_limit", [false, true]],
		["timer", [false, true]], ["emoji", [true, false]], ["sound", [true, false]], ["vibro", [true, false]],
		["theme", ["auto", "light", "dark"]], ["table", ["auto"] + TABLES], ["hand", ["hand_right", "hand_left"]]]
	for d in defs:
		var key = d[0]
		var opts = d[1]
		var row = HBoxContainer.new()
		var l = mk_label(t("s_" + key), 19)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b = mk_button(_value_text(key, S[key]), func():
			S[key] = opts[(opts.find(S[key]) + 1) % opts.size()]
			_save()
			_apply_theme()
			show_menu()
			show_settings(), false, 18)
		b.custom_minimum_size = Vector2(190, 50)
		row.add_child(b)
		box.add_child(row)
		if key == "word_lang":
			var note = mk_label(t("mixed_note"), 14, th.muted)
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(note)
	box.add_child(mk_label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 14, th.muted))
	box.add_child(mk_button(t("close"), func(): _clear(overlay), true))


# --------------------------------------------------------------------- game --

func start_level(n: int) -> void:
	level = n
	pick = n
	_clear(screen)
	_clear(overlay)
	var wl = S.ui_lang if S.word_lang == "same" else S.word_lang
	game = Content.build(n, wl, S.ui_lang, S.emoji)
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
	var mb = mk_button(t("menu"), show_menu, false, 18)
	mb.custom_minimum_size = Vector2(96, 48)
	hud.add_child(mb)
	# Restart sits up here, away from the thumbs, and asks first
	var rb = mk_button(t("restart"), _ask_restart, false, 17)
	rb.custom_minimum_size = Vector2(104, 48)
	hud.add_child(rb)
	lbl_level = mk_label(t("level") % n, 20, gth.hud, true)
	lbl_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(lbl_level)
	lbl_moves = mk_label("", 18, gth.muted)
	hud.add_child(lbl_moves)
	lbl_time = mk_label("", 18, gth.muted)
	lbl_time.custom_minimum_size = Vector2(56, 0)
	lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(lbl_time)

	board = Board.new()
	board.th = gth
	board.left_hand = S.hand == "hand_left"
	board.font = font
	board.bold = bold
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = top + 66
	board.offset_bottom = -6 - _safe_bottom()
	screen.add_child(board)
	board.buttons = [mk_button(t("undo"), func(): board.do_undo(), false, 21),
		mk_button(t("hint"), func(): board.do_hint(), false, 21)]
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
	toast.z_index = 2000
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(toast)
	_update_hud()


func _ask_restart() -> void:
	if game == null or game.moves == 0:
		start_level(level)
		return
	var box = _panel(360)
	box.add_child(mk_label(t("restart_q"), 24, null, true))
	box.add_child(_spacer(4))
	box.add_child(mk_button(t("restart"), func(): start_level(level), true))
	box.add_child(mk_button(t("back"), func(): _clear(overlay)))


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
	box.add_child(mk_button(t("menu"), show_menu))


func _win() -> void:
	playing = false
	board.locked = true
	var n = 1
	if game.mistakes == 0 and game.moves <= game.par * 1.35 + 2:
		n = 3
	elif game.mistakes <= 2 and game.moves <= game.par * 1.8 + 4:
		n = 2
	stars[level] = max(int(stars.get(level, 0)), n)
	unlocked = max(unlocked, level + 1)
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
	st.off = th.slot
	st.custom_minimum_size = Vector2(0, 56)
	box.add_child(st)
	box.add_child(mk_label(t("win_stats") % [game.moves, game.mistakes, _fmt_time(elapsed)], 17, th.muted))
	box.add_child(_spacer(6))
	box.add_child(mk_button(t("next"), func(): start_level(level + 1), true))
	box.add_child(mk_button(t("menu"), func(): pick = level + 1; show_menu()))
