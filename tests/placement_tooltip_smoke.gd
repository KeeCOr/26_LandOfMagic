extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("PLACEMENT_TOOLTIP: " + label)

func run() -> void:
	root.size = Vector2i(640, 480)
	root.get_node("GameState").reset_run()
	change_scene_to_file("res://scenes/placement/PlacementScreen.tscn")
	await process_frame
	await process_frame
	var placement := current_scene
	check(placement != null and placement.name == "PlacementScreen", "placement opens at the documented minimum desktop size")
	if placement != null:
		var slot_row := placement.get_node_or_null("VBoxContainer/SlotScroll/SlotRow")
		check(slot_row != null, "formation slots are available")
		if slot_row != null:
			var expected_effects := ["전방 · 위력 +20%", "중앙 · 인접 지원", "후방 · 속도 +20%"]
			for index in min(slot_row.get_child_count(), expected_effects.size()):
				var slot: Button = slot_row.get_child(index)
				check(slot.tooltip_text.is_empty(), "formation effects remain inline instead of covering the guide at 640x480")
				check(slot.text.contains(expected_effects[index]), "slot keeps its inline formation effect label")
				check(slot.focus_mode != Control.FOCUS_NONE, "slot remains keyboard reachable")
				if index == 0:
					slot.grab_focus()
					check(slot.has_focus(), "first formation slot accepts keyboard focus")
		var guide = root.get_node_or_null("NpcGuide")
		check(guide != null, "placement guide is available for the formation rule")
		if guide != null:
			guide.done = false
			guide.collapsed = false
			guide.model.stage = 0
			guide._process(0.0)
			await process_frame
		var legend := placement.get_node_or_null("VBoxContainer/PlacementInstructions") as Label
		check(legend != null, "persistent formation legend is available outside the collapsible guide")
		if legend != null:
			check(legend.visible, "formation legend remains visible before a first placement")
			check(legend.text.contains("전방") and legend.text.contains("위력") and legend.text.contains("후방") and legend.text.contains("속도") and legend.text.contains("마나 오브") and legend.text.contains("인접 영웅 강화"), "formation legend keeps front, rear, and mana orb adjacency rules")
			if guide != null:
				check(guide.panel.visible, "tactical guide is visible on placement")
				check(not guide.panel.get_global_rect().intersects(legend.get_global_rect()), "persistent formation legend does not overlap the tactical guide at 640x480")
				var first_unit := placement.unit_list.get_child(0) as Button
				check(first_unit != null, "first unit is selectable through the ordinary placement control")
				if first_unit != null:
					first_unit.pressed.emit()
					await process_frame
					check(guide.model.stage == 1, "ordinary first placement advances the guide")
					check(legend.visible, "formation legend remains visible after a first placement")
		var game_state = root.get_node("GameState")
		game_state.slot_count = 7
		game_state.slots.clear()
		for _index in game_state.slot_count:
			game_state.slots.append({unit_data = null, unit_node = null})
		placement._build_slots()
		var extended_slots := placement.get_node_or_null("VBoxContainer/SlotScroll/SlotRow")
		check(extended_slots != null and extended_slots.get_child_count() == 7, "fully expanded formation exposes all seven slots")
		if extended_slots != null:
			for index in extended_slots.get_child_count():
				var slot: Button = extended_slots.get_child(index)
				check(slot.tooltip_text.is_empty(), "expanded formation slot %d keeps its rule inline instead of showing an overlapping tooltip" % (index + 1))
	print("PLACEMENT_TOOLTIP_SMOKE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
