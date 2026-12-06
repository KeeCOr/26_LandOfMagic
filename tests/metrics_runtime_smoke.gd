extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("METRICS26: " + label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var state = root.get_node("GameState")
	var save = root.get_node("SaveData")
	var metrics = root.get_node("RunMetrics")
	save.save_path = "user://metrics26_qa_save.json"
	save.meta_upgrades = {}
	save.total_gold = 200
	state.reset_run()
	state.slots[0].unit_data = load("res://resources/heroes/archer.tres")
	change_scene_to_file("res://scenes/game/Game.tscn")
	for i in 8: await process_frame
	var game = current_scene
	check(metrics.collector.diagnostics().active_run_id != "", "actual scene starts run")
	state.gain_xp(10)
	for i in 5: await process_frame
	check(game.levelup_popup.visible, "actual growth offer")
	var choice = game.levelup_popup.choices_container.get_child(0)
	choice.pressed.emit()
	for i in 3: await process_frame
	game._on_wave_cleared(1)
	check(state.gold == 50, "wave reward unchanged")
	game.wave_intermission._finish()
	state.take_castle_damage(10000)
	check(game.run_finished, "actual death terminal")
	var before = metrics.collector.diagnostics().events
	game._on_castle_died()
	check(metrics.collector.diagnostics().events == before, "duplicate terminal silent")
	check(save.try_upgrade("max_hp", 50, 10), "actual accepted meta spend")
	before = metrics.collector.diagnostics().events
	check(not save.try_upgrade("max_hp", 999999, 10), "rejected spend")
	check(metrics.collector.diagnostics().events == before, "rejected spend not transaction")
	state.reset_run()
	state.slots[0].unit_data = load("res://resources/heroes/archer.tres")
	change_scene_to_file("res://scenes/game/Game.tscn")
	for i in 8: await process_frame
	game = current_scene
	game._on_all_waves_cleared()
	metrics.collector.flush()
	var text: String = metrics.collector.export_jsonl()
	var names := {}
	var starts := []
	for line in text.strip_edges().split("\n"):
		var event = JSON.parse_string(line)
		names[event.event_name] = int(names.get(event.event_name,0)) + 1
		check(event.environment == "qa" and event.actor_type == "automation", "QA isolation")
		if event.event_name == "run_started": starts.append(event)
	check(starts.size() == 2 and starts[1].params.previous_run_id == starts[0].run_id, "retry lineage")
	for event_name in ["wave_started","wave_ended","levelup_offered","levelup_selected","gold_transaction","run_ended"]:
		check(names.has(event_name), "emitted " + event_name)
	check(metrics.collector.diagnostics().invalid == 0, "schema accepted all hooks")
	check(metrics.collector.diagnostics().storage_failures == 0, "local JSONL persisted")
	var output := FileAccess.open("C:/Users/bada/Documents/Codex/2026-10-20/new-chat/metrics-26-runtime-qa.jsonl",FileAccess.WRITE)
	output.store_string(text)
	output.close()
	print("METRICS26 checks=%d failures=%d events=%d" % [checks, failures, metrics.collector.diagnostics().events])
	quit(failures)
