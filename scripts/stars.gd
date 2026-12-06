class_name Stars
extends Control
## Three stars, `count` of them filled.

var count := 0
var on := Color.ORANGE
var off := Color.GRAY


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r = size.y / 2
	for i in 3:
		var c = Vector2(size.x / 2 + (i - 1) * r * 2.4, r)
		var pts = PackedVector2Array()
		for k in 10:
			var a = -PI / 2 + k * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
		draw_colored_polygon(pts, on if i < count else off)
