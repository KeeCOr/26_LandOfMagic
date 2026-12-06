extends Node
var checks := 0
var failed := false
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("NPC_VERIFY: " + label)
		finish(false, label)
func settle(frames := 8) -> void:
	for _i in frames: await get_tree().process_frame
func run() -> void:
	await settle()
	check(DisplayServer.get_name() == "headless", "headless required")
	check(not NpcGuide.private_root.is_empty(), "private profile required")
	if NpcGuide.done:
		check(NpcGuide.replay_button.visible, "replay restored")
		finish(true, "cold_restart")
		return
	var menu = get_tree().current_scene
	check(menu.name == "MainMenu", "real main menu")
	menu.play_button.pressed.emit()
	await settle()
	get_tree().current_scene.stage_grid.get_child(0).pressed.emit()
	await settle()
	var placement = get_tree().current_scene
	check(placement.name == "PlacementScreen", "placement reached")
	check(placement.start_button.disabled, "empty placement cannot launch")
	placement.unit_list.get_child(0).pressed.emit()
	await settle()
	check(NpcGuide.model.stage == 1, "accepted placement progressed")
	check(not placement.start_button.disabled, "valid attacker can launch")
	placement.start_button.pressed.emit()
	await settle()
	check(get_tree().current_scene.name == "Game", "real battle")
	check(NpcGuide.model.stage == 2, "actual battle progressed")
	check(not NpcGuide.done, "scene placement alone does not count as movement")
	check(not get_tree().paused, "guide did not pause")
	var castle = get_tree().current_scene.castle
	var before: Vector2 = castle.position
	Input.action_press("move_right")
	for _i in 30: await get_tree().physics_frame
	Input.action_release("move_right")
	await settle()
	check(castle.position.x > before.x + 30, "actual input movement")
	check(NpcGuide.done and NpcGuide.model.stage == 3, "movement completed guidance")
	finish(true, "natural_ui")
func finish(ok: bool, phase: String) -> void:
	ok = ok and not failed
	var file := FileAccess.open(NpcGuide.private_root.path_join("npc-verification-" + phase + ".json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version":ProjectSettings.get_setting("application/config/version"),"executable":OS.get_executable_path(),"passed":ok,"checks":checks,"phase":phase,"headless":DisplayServer.get_name(),"guide_stage":NpcGuide.model.stage,"complete":NpcGuide.done,"save_path":SaveData.save_path,"guide_path":NpcGuide.profile_path("npc-guide.cfg", ""),"scope":"Actual scene button signals + Input actions; no HP/RNG/resource/outcome mutation"}))
	print("NPC_VERIFY ", phase, " ", ok, " checks=", checks)
	get_tree().quit(0 if ok else 1)
