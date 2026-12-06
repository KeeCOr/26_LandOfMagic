# tests/test_meta_upgrades.gd
extends GutTest

var old_path: String
var old_gold: int
var old_stages: Array
var old_meta: Dictionary
func before_all() -> void:
	old_path = SaveData.save_path
	old_gold = SaveData.total_gold
	old_stages = SaveData.unlocked_stages.duplicate()
	old_meta = SaveData.meta_upgrades.duplicate(true)
	SaveData.save_path = "user://lm_meta_regression.json"
func after_all() -> void:
	DirAccess.remove_absolute(SaveData.save_path)
	SaveData.save_path = old_path
	SaveData.total_gold = old_gold
	SaveData.meta_upgrades = old_meta
	SaveData.unlocked_stages = old_stages

func before_each() -> void:
	SaveData.meta_upgrades = {}
	SaveData.total_gold = 500

func test_upgrade_succeeds_with_enough_gold() -> void:
	var result = SaveData.try_upgrade("slot_count", 150, 3)
	assert_true(result)
	assert_eq(SaveData.get_upgrade_level("slot_count"), 1)
	assert_eq(SaveData.total_gold, 350)

func test_upgrade_fails_without_gold() -> void:
	SaveData.total_gold = 50
	var result = SaveData.try_upgrade("slot_count", 150, 3)
	assert_false(result)
	assert_eq(SaveData.get_upgrade_level("slot_count"), 0)

func test_upgrade_fails_at_max_level() -> void:
	SaveData.meta_upgrades["slot_count"] = 3
	var result = SaveData.try_upgrade("slot_count", 150, 3)
	assert_false(result)

func test_get_upgrade_value_returns_zero_for_unset() -> void:
	assert_eq(SaveData.get_upgrade_value("nonexistent"), 0.0)

func test_save_reload_keeps_first_stage_selectable() -> void:
	SaveData.unlocked_stages = [1]
	SaveData.save()
	SaveData.unlocked_stages = []
	SaveData.load_save()
	assert_true(1 in SaveData.unlocked_stages, "JSON numbers must normalize to integer stage ids")
