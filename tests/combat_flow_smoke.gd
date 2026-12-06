extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("COMBAT_FLOW: " + message)
func settle(frames: int = 8) -> void:
	for i in frames: await process_frame
func open_scene(path: String) -> Node:
	change_scene_to_file(path)
	await settle()
	return current_scene
func layout(node: Node, viewport_size: Vector2i, inside_scroll: bool = false) -> void:
	inside_scroll = inside_scroll or node is ScrollContainer
	if node is Button and node.has_method("_apply_data") and node.is_visible_in_tree():
		check(node.get_global_rect().encloses(node.desc_label.get_global_rect()), "choice description stays inside card")
		check(node.get_global_rect().encloses(node.name_label.get_global_rect()), "choice name stays inside card")
	if node is Control and node.is_visible_in_tree() and (node is Label or node is Button):
		var rect: Rect2 = node.get_global_rect()
		if not inside_scroll:
			check(rect.position.x >= -1 and rect.end.x <= viewport_size.x + 1, "horizontal bounds " + str(node.get_path()))
			check(rect.position.y >= -1 and rect.end.y <= viewport_size.y + 1, "vertical bounds " + str(node.get_path()))
		check(node.size.y + 1 >= node.get_combined_minimum_size().y, "text height " + str(node.get_path()))
	for child in node.get_children(): layout(child, viewport_size, inside_scroll)
func run() -> void:
	var state = root.get_node("GameState")
	var save = root.get_node("SaveData")
	save.save_path = "user://lm_combat_flow_qa.json"
	save.meta_upgrades = {}
	save.total_gold = 0
	save.unlocked_stages = [1]
	for dimensions in [Vector2i(640,480), Vector2i(1152,648), Vector2i(1440,900)]:
		root.size = dimensions
		var menu = await open_scene("res://scenes/main_menu/MainMenu.tscn")
		layout(menu, dimensions)
		menu.play_button.pressed.emit()
		await settle()
		check(current_scene.name == "StageSelect", "menu opens original stage flow")
		var stage = current_scene
		layout(stage, dimensions)
		check(stage.stage_grid.get_child(1).disabled, "absent stage content is unavailable")
		stage.stage_grid.get_child(0).pressed.emit()
		await settle()
		var placement = current_scene
		check(placement.name == "PlacementScreen", "stage opens placement")
		check(placement.start_button.disabled, "empty castle cannot start")
		check(state.hero_pool.size() == 5 and state.facility_pool.size() == 5, "export safe ten unit pool")
		for i in 3:
			placement._on_slot_clicked(i)
			placement._on_unit_selected(state.hero_pool[i])
		await settle()
		layout(placement, dimensions)
		check(not placement.start_button.disabled, "attack placement enables start")
		placement.start_button.pressed.emit()
		await settle()
		var game = current_scene
		check(game.name == "Game", "placement opens battle")
		check(game.castle.slots[0].unit_data.id == "archer" and is_instance_valid(game.castle.slots[0].unit_node), "placed archer really spawned")
		check(game.castle.get_node("Camera2D").enabled, "castle camera active")
		var field = game.get_node("BattlefieldBackdrop")
		check(Rect2(field.get_rect().position + field.position, field.get_rect().size).encloses(Rect2(-1000,-1000,2000,2000)), "battlefield covers all movement quadrants")
		layout(game.hud, dimensions)
		var start_position: Vector2 = game.castle.position
		Input.action_press("move_right")
		for frame in 20: await physics_frame
		Input.action_release("move_right")
		check(game.castle.position.x > start_position.x + 10, "movement input moves castle")
		game.wave_manager.is_wave_active = false
		state.gain_xp(state.xp_to_next_level)
		await settle()
		check(game.levelup_popup.visible and paused, "level up pauses battle with choice")
		game.levelup_popup.show_choices([load("res://resources/facilities/mana_orb.tres"), load("res://resources/facilities/catapult.tres"), load("res://resources/heroes/archer.tres")])
		await settle()
		layout(game.levelup_popup, dimensions)
		var first = game.levelup_popup.choices_container.get_child(0)
		check(first.name_label.text != "Unit Name", "choice initialized after ready")
		first.pressed.emit()
		await settle()
		check(not paused and not game.levelup_popup.visible, "selection resumes battle")
		game._on_wave_cleared(1)
		await settle()
		check(game.wave_intermission.visible and paused, "intermission pauses battle")
		layout(game.wave_intermission, dimensions)
		var old = game.castle.slots[0].unit_node
		game.wave_intermission._select_slot(0)
		game.wave_intermission._select_slot(2)
		check(game.castle.slots[2].unit_node == old, "maintenance swaps real units")
		game.wave_intermission.ready_button.pressed.emit()
		await settle()
		check(not paused and state.current_wave == 2, "ready starts next wave")
		game._on_all_waves_cleared()
		await settle()
		check(game.result_screen.visible and paused and game.run_finished, "victory pauses finished run")
		layout(game.result_screen, dimensions)
		var paid: int = save.total_gold
		game._on_all_waves_cleared()
		check(save.total_gold == paid, "victory payout is once")
		game.result_screen.retry_button.pressed.emit()
		await settle()
		check(current_scene.name == "PlacementScreen" and not paused, "retry resets to placement")
		check(state.slots.all(func(slot): return slot.unit_data == null), "retry clears old units")
		# Meta purchase uses a QA file, never the player's save.
		var meta = await open_scene("res://scenes/ui/MetaScreen.tscn")
		layout(meta, dimensions)
		var upgrade = load("res://resources/meta_upgrades/hp_up.tres")
		var before: int = save.total_gold
		meta._on_upgrade(upgrade)
		check(save.total_gold == before - upgrade.cost, "upgrade spends exact gold")
		meta.back_button.pressed.emit()
		await settle()
		check(current_scene.name == "MainMenu", "meta returns to lobby")
		state.reset_run()
		state.slots[0].unit_data = load("res://resources/heroes/archer.tres")
		game = await open_scene("res://scenes/game/Game.tscn")
		state.take_castle_damage(100000)
		await settle()
		check(game.result_screen.visible and game.result_screen.title_label.text == "성 함락", "HP zero produces defeat")
		layout(game.result_screen, dimensions)
		game.result_screen.continue_button.pressed.emit()
		await settle()
		check(current_scene.name == "MainMenu" and not paused, "defeat returns to lobby")
	# Expanded slots remain reachable through a real horizontal scroll container.
	save.meta_upgrades = {"slot_count": 4}
	state.reset_run()
	root.size = Vector2i(640,480)
	var expanded = await open_scene("res://scenes/placement/PlacementScreen.tscn")
	check(expanded.slot_row.get_child_count() == 7, "four meta expansions create seven slots")
	var scroll = expanded.get_node("VBoxContainer/SlotScroll")
	scroll.scroll_horizontal = 10000
	await settle()
	check(scroll.scroll_horizontal > 0, "expanded slot row really scrolls")
	check(scroll.get_global_rect().intersects(expanded.slot_row.get_child(6).get_global_rect()), "seventh slot reachable at minimum size")
	layout(expanded, Vector2i(640,480))
	DirAccess.remove_absolute(save.save_path)
	print("COMBAT_FLOW_SMOKE: %d checks, %d failures, 3 sizes" % [checks, failures])
	quit(1 if failures else 0)
