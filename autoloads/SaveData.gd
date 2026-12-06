# autoloads/SaveData.gd
extends Node

const SAVE_PATH = "user://lm_save.json"

var save_path: String = SAVE_PATH

var meta_upgrades: Dictionary = {}  # upgrade_id -> level (int)
var unlocked_stages: Array = [1]
var total_gold: int = 0

func _enter_tree() -> void:
	if save_path == SAVE_PATH: save_path = NpcGuide.profile_path("lm_save.json", SAVE_PATH)

func save() -> void:
	var data = {
		"meta_upgrades": meta_upgrades,
		"unlocked_stages": unlocked_stages,
		"total_gold": total_gold
	}
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveData: cannot write save file")
		return
	file.store_string(JSON.stringify(data))
	file.close()

func load_save() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var text = file.get_as_text()
	file.close()
	var data = JSON.parse_string(text)
	if data is Dictionary:
		var saved_upgrades = data.get("meta_upgrades", {})
		meta_upgrades = {}
		if saved_upgrades is Dictionary:
			for key in saved_upgrades:
				var value = saved_upgrades[key]
				if key is String and (value is int or value is float):
					meta_upgrades[key] = maxi(0, int(value))
		# JSON numbers load as floats; Array membership distinguishes int ids.
		unlocked_stages = [1]
		var saved_stages = data.get("unlocked_stages", [])
		if saved_stages is Array:
			for stage in saved_stages:
				if (stage is int or stage is float) and int(stage) > 0 and int(stage) not in unlocked_stages:
					unlocked_stages.append(int(stage))
		var saved_gold = data.get("total_gold", 0)
		total_gold = maxi(0, int(saved_gold)) if saved_gold is int or saved_gold is float else 0

func get_upgrade_level(upgrade_id: String) -> int:
	return meta_upgrades.get(upgrade_id, 0)

func get_upgrade_value(upgrade_id: String) -> float:
	return float(get_upgrade_level(upgrade_id))

func try_upgrade(upgrade_id: String, cost: int, max_level: int) -> bool:
	var current = get_upgrade_level(upgrade_id)
	if current >= max_level or total_gold < cost:
		return false
	var gold_before := total_gold
	total_gold -= cost
	meta_upgrades[upgrade_id] = current + 1
	save()
	RunMetrics.gold_changed("meta", "meta_upgrade", gold_before, total_gold, 0)
	return true

func add_gold(amount: int) -> void:
	var gold_before := total_gold
	total_gold += amount
	save()
	RunMetrics.gold_changed("meta", "run_settlement", gold_before, total_gold, 0)
