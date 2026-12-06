extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1

func run() -> void:
	var scene = load("res://scenes/exploration/MansionExploration.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var state = root.get_node("GameState")
	var art = scene.get("room_art")
	check(art is TextureRect and art.texture != null, "first room displays purchased furniture render")
	var first_texture = art.texture if art != null else null
	check(state.current_room == "응접실" and state.discovered_clues.is_empty(), "room art preserves initial clue state")
	scene.investigate_button.pressed.emit()
	await process_frame
	check(state.discovered_clues.has("torn_letter") and scene.investigate_button.disabled, "original investigation still discovers letter once")
	check(scene.result_panel.visible and "서재" in scene.result_next.text, "letter still explains next room")
	var scroll = art.get_parent().get_parent()
	scroll.scroll_vertical = 100
	await process_frame
	scene.room_choices.get_child(0).pressed.emit()
	await process_frame
	check(state.current_room == "서재" and art != null and art.texture != first_texture, "study choice changes both room and room artwork")
	check(scroll.scroll_vertical == 0, "new room starts at top so its illustration is visible")
	var study_texture = art.texture if art != null else null
	scene.investigate_button.pressed.emit()
	await process_frame
	check(state.discovered_clues.has("brass_key"), "study still unlocks cellar with brass key")
	scene.room_choices.get_child(0).pressed.emit()
	await process_frame
	check(state.current_room == "지하실" and art != null and art.texture != study_texture, "cellar choice displays distinct purchased prop scene")
	scene.investigate_button.pressed.emit()
	await process_frame
	check(state.discovered_clues.has("sealed_record") and state.discovered_clues.size() == 3, "all three original clues remain obtainable")
	check(art != null and art.mouse_filter == Control.MOUSE_FILTER_IGNORE, "room illustration never blocks investigation input")
	check(scene.investigate_button.get_global_rect().size.x > 100, "investigation action retains usable width")
	scene.queue_free()
	current_scene = null
	await process_frame
	print("PURCHASED_ROOM_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
