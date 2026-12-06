extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1

func settle() -> void:
	for frame in 12: await process_frame

func choose_room(scene: Control, room: String) -> void:
	var button: Button
	for child in scene.room_choices.get_children():
		if child is Button and child.text.begins_with(room): button = child
	check(button != null and not button.disabled, "reachable room: " + room)
	if button != null and not button.disabled: button.pressed.emit()
	await settle()

func check_layout(node: Node, width: int) -> void:
	if node is Control and node.is_visible_in_tree() and (node is Label or node is Button):
		var box: Rect2 = node.get_global_rect()
		check(box.position.x >= -1 and box.end.x <= width + 1, "horizontal bounds " + node.name)
		check(node.size.y + 1 >= node.get_combined_minimum_size().y, "text height " + node.name)
	for child in node.get_children(): check_layout(child, width)

func run() -> void:
	var state = root.get_node("GameState")
	for size in [Vector2i(640,480), Vector2i(1152,648), Vector2i(1440,900)]:
		root.size = size
		for detour in [false, true]:
			var scene = load("res://scenes/exploration/MansionExploration.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			await settle()
			var followup = scene.get("followup_button")
			check(followup is Button and not followup.visible, "no followup before key")
			scene.investigate_button.pressed.emit()
			await settle()
			await choose_room(scene, "서재")
			scene.investigate_button.pressed.emit()
			await settle()
			if detour:
				await choose_room(scene, "응접실")
				check(followup is Button and followup.visible and not followup.disabled, "return unlocks testimony action")
				check(scene.investigate_button.disabled, "return cannot farm original letter")
				check_layout(scene, size.x)
				if followup is Button:
					followup.pressed.emit()
					await settle()
					followup.pressed.emit()
					await settle()
				check(state.relationship == 55 and state.discovered_clues.size() == 2, "testimony once, no fourth collectible")
			await choose_room(scene, "지하실")
			check(("증언" in scene.status_label.text) if detour else ("출처" in scene.status_label.text), "entry condition reflects chosen route")
			scene.investigate_button.pressed.emit()
			await settle()
			check(state.relationship == (63 if detour else 60), "route relationship result")
			check(state.discovered_clues.size() == 3, "both paths preserve three clues")
			check(not state.get("case_resolved"), "player explicitly starts case conclusion")
			check(not "더 조사" in scene.result_next.text, "no dead-end further-investigation promise")
			var conclude = scene.get("conclude_button")
			check(conclude is Button and not conclude.disabled, "case conclusion is reachable")
			if conclude is Button:
				conclude.pressed.emit()
				await settle()
			check(state.get("case_resolved") == true, "case is completed")
			check("확인한 사실" in scene.result_next.text and "추론" in scene.result_next.text and "남은 의문" in scene.result_next.text, "ending separates fact, inference and unknown")
			check(("기록과 증언" in scene.result_title.text) if detour else ("기록으로" in scene.result_title.text), "route changes ending")
			check_layout(scene, size.x)
			var back: Button = scene.room_art.get_parent().get_children().back()
			scene.room_scroll.ensure_control_visible(back)
			await settle()
			check(scene.room_scroll.get_global_rect().encloses(back.get_global_rect()), "menu reachable below long ending")
			var restart = scene.get("restart_button")
			check(restart is Button, "completed case offers restart")
			if restart is Button:
				restart.pressed.emit()
				await settle()
			check(state.current_room == "응접실" and state.relationship == 50 and state.discovered_clues.is_empty(), "restart clears old case")
			check(state.get("testimony_confirmed") == false and state.get("case_resolved") == false, "restart clears branch and ending")
			back.pressed.emit()
			await settle()
			check(current_scene != null and current_scene.scene_file_path.ends_with("MainMenu.tscn"), "menu navigation actually changes scene")
			if current_scene != null: current_scene.queue_free()
			current_scene = null
			await settle()
	print("CASE_FLOW_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
