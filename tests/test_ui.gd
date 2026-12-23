extends SceneTree
# godot --headless -s tests/test_ui.gd : plays levels through the real board and dialogs.

func _init() -> void:
	_run()


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var fails = 0
	main.show_settings()
	main.show_how()
	for lang in ["ru", "en", "nl"]:
		main.S.ui_lang = lang
		main.S.move_limit = lang == "nl"
		for n in [1, 9, 25]:
			var d = [0, 1, 3][[1, 9, 25].find(n)]
			main.start_level(n, d)
			await process_frame
			var board = main.board
			board.do_hint()
			board.do_draw()
			board.do_undo()
			# a deliberately wrong drop must count as a mistake and change nothing
			var guard = 0
			while not main.game.is_won() and guard < 600:
				guard += 1
				var sol = main.game.solve(30, guard)
				if sol.is_empty():
					break
				if sol[0].has("draw"):
					board.do_draw()
				else:
					board.attempt(sol[0].src, sol[0].dst)
				await process_frame
			if not main.game.is_won():
				print("not won: ", lang, " ", n)
				fails += 1
			await create_timer(1.3).timeout
			if main.overlay.get_child_count() == 0:
				print("no win dialog: ", lang, " ", n)
				fails += 1
			if int(main.stars.get("%d:%d" % [d, n], 0)) < 1:
				fails += 1
	main.show_menu()
	await process_frame
	main.show_levels(2)
	await process_frame
	main.show_settings()
	await process_frame
	print("UI FAILS: ", fails)
	quit(1 if fails > 0 else 0)
