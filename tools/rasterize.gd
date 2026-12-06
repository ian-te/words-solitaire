extends SceneTree
# godot --headless -s tools/rasterize.gd  : tools/emoji_svg/*.svg -> assets/emoji/*.png

func _init() -> void:
	var n = 0
	for f in DirAccess.get_files_at("res://tools/emoji_svg"):
		if not f.ends_with(".svg"):
			continue
		var img = Image.new()
		if img.load_svg_from_buffer(FileAccess.get_file_as_bytes("res://tools/emoji_svg/" + f), 3.0) == OK:
			img.save_png("res://assets/emoji/" + f.replace(".svg", ".png"))
			n += 1
	print("rasterized ", n)
	quit()
