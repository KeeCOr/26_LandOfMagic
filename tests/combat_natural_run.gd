extends SceneTree
var elapsed := 0.0
var game
var last_wave := 0
var selections := 0
var maintenances := 0
var initialized := false
func _initialize() -> void:
	call_deferred("start")
func start() -> void:
	seed(261107)
	var save = root.get_node("SaveData")
	save.save_path = "user://lm_natural_combat_qa.json"
	save.meta_upgrades = {}
	save.total_gold = 0
	var state = root.get_node("GameState")
	state.reset_run()
	for i in 3:
		state.slots[i].unit_data = load("res://resources/heroes/%s.tres" % ["archer", "mage", "priest"][i])
	change_scene_to_file("res://scenes/game/Game.tscn")
	for i in 10: await process_frame
	game = current_scene
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = 8.0
	initialized = true
func _process(delta: float) -> bool:
	if not initialized: return false
	elapsed += delta
	var state = root.get_node("GameState")
	if state.current_wave != last_wave:
		last_wave = state.current_wave
		print("NATURAL_RUN wave=%d hp=%.1f level=%d t=%.1f" % [last_wave, state.castle_hp, state.level, elapsed])
	var move := Vector2.ZERO
	if not paused and state.current_wave == 4:
		var boss = game.wave_manager.boss_enemy
		if is_instance_valid(boss) and not boss.dead:
			var offset: Vector2 = game.castle.global_position - boss.global_position
			if offset.length() < 190:
				move = offset.normalized()
			elif offset.length() > 225:
				move = -offset.normalized()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if move.x < 0: Input.action_press("move_left", -move.x)
	if move.x > 0: Input.action_press("move_right", move.x)
	if move.y < 0: Input.action_press("move_up", -move.y)
	if move.y > 0: Input.action_press("move_down", move.y)
	if game.levelup_popup.visible:
		var buttons = game.levelup_popup.choices_container.get_children()
		var selected = buttons[0]
		for button in buttons:
			if button.choice_data.id == "mage": selected = button
		selected.pressed.emit()
		selections += 1
	if game.wave_intermission.visible:
		game.wave_intermission.ready_button.pressed.emit()
		maintenances += 1
	if game.run_finished or elapsed > 500:
		var success: bool = game.run_finished and state.castle_hp > 0 and last_wave == 4 and maintenances == 3
		print("NATURAL_RUN result=%s hp=%.1f level=%d choices=%d maintenance=%d gold=%d simulated_seconds=%.1f" % ["WIN" if success else "FAIL", state.castle_hp, state.level, selections, maintenances, root.get_node("SaveData").total_gold, elapsed])
		DirAccess.remove_absolute(root.get_node("SaveData").save_path)
		quit(0 if success else 1)
	return false
