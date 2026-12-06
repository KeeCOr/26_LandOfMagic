extends GutTest

func test_front_damage_rear_speed_and_swap_recompute() -> void:
	GameState.slot_count = 3
	GameState.reset_run()
	var data = load("res://resources/heroes/archer.tres")
	GameState.slots[0].unit_data = data
	var game = load("res://scenes/game/Game.tscn").instantiate()
	add_child_autofree(game)
	game.wave_manager.is_wave_active = false
	var archer = game.castle.slots[0].unit_node
	var front_damage = archer.get_damage()
	assert_almost_eq(front_damage, data.damage * 1.2, 0.01)
	assert_eq(archer.get_formation_multiplier("speed"), 1.0)
	game.castle.swap_units(0, game.castle.slots.size() - 1)
	assert_almost_eq(archer.get_damage(), data.damage, 0.01)
	assert_eq(archer.get_formation_multiplier("speed"), 1.2)

func test_middle_has_no_edge_bonus_and_invalid_slots_are_neutral() -> void:
	var castle = load("res://scenes/game/castle/Castle.tscn").instantiate()
	add_child_autofree(castle)
	assert_eq(castle.formation_multiplier(1, "damage"), 1.0)
	assert_eq(castle.formation_multiplier(-1, "speed"), 1.0)
