class_name Fx
extends Control
## Short-lived decorations over the table: confetti and rings when a category is collected.

var parts: Array = []   # {p, v, c, s, r, vr, t, life, round}
var rings: Array = []   # {p, c, t, life, r}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 950
	set_process(false)


## Confetti in the category colour flying out of `center`, with a ring spreading from it.
func burst(center: Vector2, color: Color, unit: float, count := 34) -> void:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var tones = [color, color.lightened(0.35), color.darkened(0.15), Color("FFD35A"), Color.WHITE]
	for i in count:
		var a = rng.randf_range(-PI, 0.0) if i % 3 else rng.randf_range(0.0, TAU)
		var sp = unit * rng.randf_range(2.2, 6.5)
		parts.append({"p": center + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)) * unit,
			"v": Vector2(cos(a), sin(a)) * sp, "c": tones[rng.randi() % tones.size()],
			"s": unit * rng.randf_range(0.06, 0.13), "r": rng.randf() * TAU, "vr": rng.randf_range(-9.0, 9.0),
			"t": 0.0, "life": rng.randf_range(0.7, 1.15), "round": rng.randf() < 0.3})
	rings.append({"p": center, "c": color, "t": 0.0, "life": 0.5, "r": unit * 1.25})
	rings.append({"p": center, "c": color.lightened(0.3), "t": -0.12, "life": 0.5, "r": unit * 0.9})
	set_process(true)


func _process(dt: float) -> void:
	for q in parts:
		q.t += dt
		q.v.y += 1500.0 * dt * (size.x / 540.0)
		q.v *= pow(0.12, dt)
		q.p += q.v * dt
		q.r += q.vr * dt
	for q in rings:
		q.t += dt
	parts = parts.filter(func(q): return q.t < q.life)
	rings = rings.filter(func(q): return q.t < q.life)
	if parts.is_empty() and rings.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for q in rings:
		if q.t < 0.0:
			continue
		var k = q.t / q.life
		var e = 1.0 - pow(1.0 - k, 3)
		draw_arc(q.p, q.r * (0.35 + e * 0.75), 0, TAU, 48, Color(q.c, (1.0 - k) * 0.8), max(1.5, q.r * 0.09 * (1.0 - k)), true)
	for q in parts:
		var a = clamp((q.life - q.t) / 0.3, 0.0, 1.0)
		var col = Color(q.c, a)
		if q.round:
			draw_circle(q.p, q.s * 0.55, col)
		else:
			# a paper rectangle seen at a changing angle
			var w = q.s * (0.35 + 0.65 * abs(cos(q.r * 1.7)))
			draw_set_transform(q.p, q.r, Vector2.ONE)
			draw_rect(Rect2(-w / 2, -q.s * 0.7, w, q.s * 1.4), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
