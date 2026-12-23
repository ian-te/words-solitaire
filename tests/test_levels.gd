extends SceneTree
# godot --headless -s tests/test_levels.gd

func _init() -> void:
	var fails = 0
	var t0 = Time.get_ticks_msec()
	var worst = 0
	for combo in [["ru", "ru"], ["en", "en"], ["nl", "nl"], ["nl", "ru"], ["en", "nl"]]:
		var par_sum = 0
		for k in range(0, 152):
			# 38 levels of each difficulty, among them the first and the last
			var diff = k % 4
			var n = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 60, 99, 100, 150, 200, 250, 299, 300][k / 4]
			var t1 = Time.get_ticks_msec()
			var g = Content.build(diff, n, combo[0], combo[1], true)
			worst = max(worst, Time.get_ticks_msec() - t1)
			var sol = g.solve(30, n)
			if sol.is_empty():
				print("UNSOLVED level ", n, " ", combo)
				fails += 1
				continue
			# replay the solution through the public API, as a player would
			for m in sol:
				if m.has("draw"):
					g.draw()
				else:
					if g.check_drop(m.src, m.dst) != Game.OK:
						print("ILLEGAL move in solution, level ", n)
						fails += 1
						break
					g.apply_move(m.src, m.dst)
			if not g.is_won():
				print("NOT WON level ", n, " ", combo)
				fails += 1
			# undo all the way back must restore the deal
			while g.undo():
				pass
			if g.moves != 0:
				fails += 1
			var seen = {}
			for c in g.cards:
				if seen.has(String(c.text).to_lower()):
					print("DUPLICATE text ", c.text, " level ", n, " ", combo)
					fails += 1
				seen[String(c.text).to_lower()] = true
			par_sum += g.par
			if n in [1, 12, 300] and combo[0] == combo[1]:
				var names = []
				for c in g.cats:
					names.append("%s(%d)" % [c.name, c.total])
				print(combo[0], " D", diff, " L", n, " cards=", g.cards.size(), " slots=", g.slots.size(), " par=", g.par, " ", ", ".join(names))
		print(combo, " avg par ", par_sum / 152.0)
	print("worst build ms: ", worst, "  total s: ", (Time.get_ticks_msec() - t0) / 1000.0)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
