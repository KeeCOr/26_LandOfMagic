extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	root.get_node("Feedback").settings_path = ""
	root.get_node("Feedback").set_muted(true)
	var hud_scene_source := FileAccess.get_file_as_string("res://scenes/ui/HUD.tscn")
	var meta_scene_source := FileAccess.get_file_as_string("res://scenes/ui/MetaScreen.tscn")
	check("text = \"Gold:" not in hud_scene_source, "HUD gold default must use the gold icon with a numeric value, not a Gold: label")
	check("text = \"보유 골드:" not in meta_scene_source, "meta gold default must use the gold icon with a numeric value, not a resource-name label")
	var state = root.get_node("GameState")
	state.reset_run()
	var hud = load("res://scenes/ui/HUD.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var objective = hud.get_node_or_null("SurvivalObjective")
	check(objective != null, "combat HUD must show survival objective and non-color danger text")
	if objective == null:
		hud.queue_free()
		quit(1)
		return
	state.castle_hp = state.castle_max_hp
	hud._process(0)
	check("모든 웨이브" in objective.text, "healthy HUD explains what wins the run")
	state.castle_hp = state.castle_max_hp * .3
	hud._process(0)
	check("위험" in objective.text and "거리" in objective.text, "low HP gives actionable warning beyond color without promising passive healing")
	state.castle_hp = 0
	hud._process(0)
	check("위험" not in objective.text, "destroyed castle does not show stale recovery advice")
	for dimensions in [Vector2i(640,480),Vector2i(1152,648),Vector2i(1440,900)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var movement = hud.get_node("MovementHelp")
		print("HUD_LAYOUT size=%s objective=%s movement=%s" % [dimensions,objective.get_global_rect(),movement.get_global_rect()])
		check(objective.get_global_rect().end.y <= movement.get_global_rect().position.y, "objective and control help must not overlap")
		check(objective.get_global_rect().position.x >= 0 and objective.get_global_rect().end.x <= root.get_visible_rect().size.x, "objective stays inside viewport")
		check(objective.size.y >= objective.get_minimum_size().y, "objective text fits reserved height")
		state.castle_hp = state.castle_max_hp * .2
		hud._process(0)
		check(objective.get_minimum_size().x <= root.get_visible_rect().size.x - 32, "low HP explanation fits supported minimum width")
		state.castle_hp = state.castle_max_hp
		hud._process(0)
	state.castle_hp = state.castle_max_hp
	hud.queue_free()
	print("RESOURCE_READABILITY checks=%d failures=%d" % [checks,failures])
	quit(0 if failures == 0 else 1)
