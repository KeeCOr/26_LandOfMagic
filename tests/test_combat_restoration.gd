extends GutTest

var original_save_path: String
var original_gold: int

func before_all() -> void:
	original_save_path = SaveData.save_path
	original_gold = SaveData.total_gold
	SaveData.save_path = "user://lm_combat_regression.json"

func after_all() -> void:
	DirAccess.remove_absolute(SaveData.save_path)
	SaveData.save_path = original_save_path
	SaveData.total_gold = original_gold

func after_each() -> void:
	get_tree().paused = false

func test_expired_wave_stops_spawning() -> void:
	var manager = WaveManager.new()
	add_child_autofree(manager)
	var wave = load("res://resources/waves/stage_1/wave_1.tres").duplicate()
	manager.wave_data_list.assign([wave])
	manager.current_wave_index = 0
	manager.wave_timer = 0.01
	manager.spawn_timer = 0.0
	manager.is_wave_active = true
	manager._process(0.1)
	assert_eq(manager.spawn_timer, 0.0, "An expired wave must not start a new spawn interval")
	assert_false(manager.is_wave_active)

func test_full_castle_choices_only_upgrade_owned_units() -> void:
	GameState.load_unit_pools()
	GameState.slot_count = 3
	GameState.reset_run()
	for i in GameState.slots.size():
		GameState.slots[i].unit_data = GameState.hero_pool[i % 3]
	var choices = GameState._get_levelup_choices()
	for choice in choices:
		assert_true(GameState.slots.any(func(slot): return slot.unit_data == choice), "Full castles must not silently replace an occupied slot")

func test_damage_emits_castle_death_once() -> void:
	GameState.castle_hp = 1.0
	watch_signals(GameState)
	GameState.take_castle_damage(2.0)
	GameState.take_castle_damage(2.0)
	assert_signal_emit_count(GameState, "castle_died", 1)

func test_battle_keeps_placement_and_upgrades_without_replacement() -> void:
	GameState.reset_run()
	var data = load("res://resources/heroes/archer.tres")
	GameState.slots[0].unit_data = data
	var game = load("res://scenes/game/Game.tscn").instantiate()
	add_child_autofree(game)
	game.wave_manager.is_wave_active = false
	var archer = game.castle.slots[0].unit_node
	assert_not_null(archer, "The selected unit must exist at battle start")
	assert_eq(GameState.slots[0].unit_node, archer)
	var old_level = archer.hero_level
	game._on_choice_made(data)
	assert_eq(game.castle.slots[0].unit_node, archer)
	assert_eq(archer.hero_level, old_level + 1)
	game.castle.swap_units(0, 1)
	assert_eq(game.castle.slots[1].unit_node, archer)
	assert_eq(archer.hero_level, old_level + 1)
	assert_eq(GameState.slots[1].unit_data, data)

func test_boss_spawns_once_and_adds_cannot_be_bosses() -> void:
	GameState.reset_run()
	var game = load("res://scenes/game/Game.tscn").instantiate()
	add_child_autofree(game)
	var manager = game.wave_manager
	manager.is_wave_active = false
	manager.current_wave_index = 2
	manager.start_next_wave()
	var wave = manager.wave_data_list[3]
	for i in 5:
		manager._spawn_enemy(wave)
	var bosses = manager.active_enemies.filter(func(enemy): return enemy is Boss)
	assert_eq(bosses.size(), 1)
	watch_signals(manager)
	for enemy in manager.active_enemies.duplicate():
		enemy.take_damage(10000.0)
	manager._process(0.1)
	assert_signal_emit_count(manager, "all_waves_cleared", 1)
	assert_false(manager.is_wave_active)

func test_mana_buff_tracks_adjacent_slots_after_swap() -> void:
	GameState.reset_run()
	GameState.slots[0].unit_data = load("res://resources/heroes/archer.tres")
	GameState.slots[1].unit_data = load("res://resources/facilities/mana_orb.tres")
	var game = load("res://scenes/game/Game.tscn").instantiate()
	add_child_autofree(game)
	game.wave_manager.is_wave_active = false
	var archer = game.castle.slots[0].unit_node
	assert_almost_eq(archer.get_mana_multiplier(), 1.1, 0.001)
	game.castle.swap_units(1, 2)
	assert_eq(archer.get_mana_multiplier(), 1.0)

func test_enemy_death_rewards_only_once() -> void:
	var enemy = load("res://scenes/game/enemies/Goblin.tscn").instantiate()
	enemy.enemy_data = load("res://resources/enemies/goblin.tres")
	add_child_autofree(enemy)
	watch_signals(enemy)
	enemy.take_damage(999.0)
	enemy.take_damage(999.0)
	assert_signal_emit_count(enemy, "died", 1)

func test_melee_contact_does_not_follow_castle_after_escape() -> void:
	GameState.reset_run()
	var game = load("res://scenes/game/Game.tscn").instantiate()
	add_child_autofree(game)
	game.wave_manager.is_wave_active = false
	var enemy = load("res://scenes/game/enemies/Goblin.tscn").instantiate()
	enemy.enemy_data = load("res://resources/enemies/goblin.tres")
	enemy.init(game.castle)
	game.enemy_container.add_child(enemy)
	enemy.position = Vector2(50, 0)
	assert_true(enemy._touching_castle())
	game.castle.position = Vector2(1000, 0)
	assert_false(enemy._touching_castle(), "A cached collision must not permit melee attacks after escape")
