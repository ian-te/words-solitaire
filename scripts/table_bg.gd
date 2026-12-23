class_name TableBg
extends Control
## The table cloth: a faint pattern and darker corners over the background gradient.

var ink := Color(0, 0, 0, 0.05)
var pattern := 0   # 0 dots, 1 diamonds, 2 waves, 3 stars
var edge := 0.18


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var step = 46.0
	var ny = int(size.y / step) + 2
	var nx = int(size.x / step) + 2
	for iy in ny:
		for ix in nx:
			var c = Vector2(ix * step + (step / 2 if iy % 2 else 0.0), iy * step)
			match pattern:
				0:
					draw_circle(c, 3.0, ink)
				1:
					var d = 9.0
					draw_polyline([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0), c + Vector2(0, -d)], ink, 2.0, true)
				2:
					draw_arc(c, 13.0, PI * 1.15, PI * 1.85, 10, ink, 2.5, true)
				3:
					for k in 4:
						var a = k * PI / 4
						draw_line(c - Vector2(cos(a), sin(a)) * 6.0, c + Vector2(cos(a), sin(a)) * 6.0, ink, 1.6, true)
	# darker towards the bottom corners, like light falling on a table
	var n = 14
	for i in n:
		var k = float(i) / n
		var h = size.y * 0.5 * (1.0 - k)
		draw_rect(Rect2(0, size.y - h, size.x, h), Color(0, 0, 0, edge / n))
