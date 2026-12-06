extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1

func run() -> void:
	var menu = load("res://scenes/main_menu/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var backdrop = menu.get_node("MenuBackdrop")
	check(backdrop.texture != null and "creator_bundle" in backdrop.texture.resource_path, "menu uses purchased entrance artwork")
	check(backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "new menu art never captures clicks")
	menu.queue_free()
	await process_frame
	var scene = load("res://scenes/exploration/MansionExploration.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	check(scene.room_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "expanded room furnishings remain fully in frame")
	var previous_texture: Texture2D
	for room in 3:
		scene.investigate_button.pressed.emit()
		await process_frame
		var icon = scene.get("result_icon")
		check(icon is TextureRect and icon.texture != null, "discovered clue has a model-rendered icon " + str(room))
		if icon is TextureRect and icon.texture != null:
			check(icon.texture != previous_texture and icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "clue image changes without intercepting input " + str(room))
			previous_texture = icon.texture
		if room < 2:
			scene.room_choices.get_child(0).pressed.emit()
			await process_frame
	check(root.get_node("GameState").relationship == 60, "expanded assets preserve original final relationship")
	scene.queue_free()
	current_scene = null
	await process_frame
	var meta = load("res://scenes/ui/MetaScreen.tscn").instantiate()
	root.add_child(meta)
	await process_frame
	check(meta.get_node_or_null("MansionBackdrop") is TextureRect, "upgrade screen shares the mansion entrance art")
	meta.queue_free()
	await process_frame
	print("BUNDLE_EXPANSION_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
