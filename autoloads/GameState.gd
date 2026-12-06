# autoloads/GameState.gd
extends Node

const ClueConsequence = preload("res://scripts/clue_consequence.gd")

# 런 상태
var current_stage: int = 1
var current_wave: int = 0
var castle_hp: float = 100.0
var castle_max_hp: float = 100.0
var xp: float = 0.0
var xp_to_next_level: float = 10.0
var level: int = 1
var gold: int = 0

# 웨이브 관측 기록 (읽기 전용, 저장 안 함, 객체 참조 없음)
var wave_max_hp_loss: float = 0.0
var wave_max_hp_loss_source: String = "방향 미확인"
var wave_last_attack: Dictionary = {}
var wave_attack_counts: Dictionary = {}

# 저택 탐색 상태
var current_room: String = "응접실"
var relationship: int = 50
var discovered_clues: Array[String] = []
var testimony_confirmed: bool = false
var case_resolved: bool = false

# 슬롯 상태: [{unit_data: HeroData/FacilityData or null, unit_node: Node or null}]
var slot_count: int = 3
var slots: Array = []

# 선택지 풀
var hero_pool: Array[HeroData] = []
var facility_pool: Array[FacilityData] = []

signal level_up_triggered(choices: Array)
signal castle_died()
signal wave_cleared(wave_number: int)
signal stage_cleared(stage_number: int, gold_reward: int)
signal clue_discovered(result: Dictionary)
signal exploration_room_changed(room_name: String)

func _ready() -> void:
	SaveData.load_save()
	_apply_meta_upgrades()

func reset_run() -> void:
	_apply_meta_upgrades()
	current_wave = 0
	reset_wave_recap()
	castle_hp = castle_max_hp
	xp = 0.0
	xp_to_next_level = 10.0
	level = 1
	gold = int(SaveData.get_upgrade_value("start_gold")) * 50
	slots.clear()
	for i in slot_count:
		slots.append({unit_data = null, unit_node = null})

func reset_exploration() -> void:
	current_room = "응접실"
	relationship = 50
	discovered_clues.clear()
	testimony_confirmed = false
	case_resolved = false

func can_confirm_testimony() -> bool:
	return current_room == "응접실" and discovered_clues.has("torn_letter") \
		and discovered_clues.has("brass_key") and not discovered_clues.has("sealed_record") \
		and not testimony_confirmed and not case_resolved

func confirm_testimony() -> bool:
	if not can_confirm_testimony():
		return false
	testimony_confirmed = true
	relationship = clampi(relationship + 3, 0, 100)
	return true

func can_resolve_case() -> bool:
	return not case_resolved and discovered_clues.has("torn_letter") \
		and discovered_clues.has("brass_key") and discovered_clues.has("sealed_record")

func resolve_case() -> bool:
	if not can_resolve_case():
		return false
	case_resolved = true
	return true

func get_case_conclusion() -> Dictionary:
	if not case_resolved:
		return {}
	var facts := "편지는 서재의 장부 인계 내역을 가리켰다.\n황동 열쇠의 표식은 지하 보관실과 일치했다.\n봉인 기록에는 장부가 저택 안으로 옮겨진 내역이 남아 있었다."
	if testimony_confirmed:
		return {
			"route": "corroborated",
			"headline": "첫 사건 정리 · 기록과 증언 대조",
			"facts": facts + "\n관리인은 자신이 장부를 옮겼다고 증언했다.",
			"inference": "관리인의 증언과 인계 기록이 일치한다. 관리인이 장부를 운반했을 가능성이 높다.",
			"unanswered": "보관을 지시한 이유와 범죄 관련성은 아직 확인되지 않았다. 운반했다는 사실만으로 범인이라고 단정할 수 없다.",
		}
	return {
		"route": "records_only",
		"headline": "첫 사건 정리 · 기록으로 확인",
		"facts": facts,
		"inference": "장부는 사라진 것이 아니라 저택 안에서 옮겨진 것으로 보인다.",
		"unanswered": "누가 장부를 옮겼는지 확인할 증언이 없다. 보관을 지시한 이유와 범죄 관련성도 아직 확인되지 않았다.",
	}

func discover_clue(clue_id: String, clue_name: String, relationship_delta: int, unlocked_room: String) -> Dictionary:
	if case_resolved or discovered_clues.has(clue_id):
		return {
			"already_discovered": true,
			"headline": "이미 확인한 단서",
			"relationship_delta": 0,
			"relationship_text": "관계 변화 없음",
			"next_choice": unlocked_room,
		}
	var consequence = ClueConsequence.build(clue_name, relationship_delta, unlocked_room)
	consequence["already_discovered"] = false
	discovered_clues.append(clue_id)
	relationship = clampi(relationship + relationship_delta, 0, 100)
	emit_signal("clue_discovered", consequence)
	return consequence

func enter_exploration_room(room_name: String) -> void:
	current_room = room_name
	emit_signal("exploration_room_changed", room_name)

func gain_xp(amount: float) -> void:
	var bonus = 1.0 + SaveData.get_upgrade_value("xp_bonus") * 0.1
	xp += amount * bonus
	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		xp_to_next_level = floor(xp_to_next_level * 1.2)
		level += 1
		emit_signal("level_up_triggered", _get_levelup_choices())

func take_castle_damage(amount: float, direction := Vector2.ZERO) -> void:
	if castle_hp <= 0.0 or amount <= 0.0:
		return
	Feedback.present("castle_hit", _castle_position())
	var before := castle_hp
	castle_hp = max(0.0, castle_hp - amount)
	_record_wave_hp_loss(before - castle_hp, direction)
	if castle_hp <= 0.0:
		emit_signal("castle_died")

func heal_castle(amount: float) -> void:
	if amount > 0 and castle_hp < castle_max_hp:
		Feedback.present("heal", _castle_position())
	castle_hp = min(castle_max_hp, castle_hp + amount)

func _castle_position() -> Vector2:
	var scene := get_tree().current_scene
	var castle := scene.get_node_or_null("Castle") if scene != null else null
	return castle.global_position if castle is Node2D else Vector2.INF

func load_unit_pools() -> void:
	hero_pool.clear()
	facility_pool.clear()
	for id in ["archer", "mage", "knight", "priest", "alchemist"]:
		hero_pool.append(load("res://resources/heroes/%s.tres" % id) as HeroData)
	for id in ["crossbow", "catapult", "spike_fence", "healing_fountain", "mana_orb"]:
		facility_pool.append(load("res://resources/facilities/%s.tres" % id) as FacilityData)

func _get_levelup_choices() -> Array:
	var all: Array = []
	var has_space = slots.any(func(slot): return slot.unit_data == null)
	for data in hero_pool + facility_pool:
		var owned = slots.filter(func(slot): return slot.unit_data == data)
		if owned.is_empty():
			if has_space:
				all.append(data)
		elif data is HeroData:
			all.append(data)
		else:
			for slot in owned:
				if not is_instance_valid(slot.unit_node) or slot.unit_node.facility_level < data.max_level:
					all.append(data)
					break
	all.shuffle()
	return all.slice(0, 3)

func _apply_meta_upgrades() -> void:
	slot_count = 3 + int(SaveData.get_upgrade_value("slot_count"))
	castle_max_hp = 100.0 + SaveData.get_upgrade_value("max_hp") * 10.0

func reset_wave_recap() -> void:
	wave_max_hp_loss = 0.0
	wave_max_hp_loss_source = "방향 미확인"
	wave_last_attack = {}
	wave_attack_counts = {}

func _record_wave_hp_loss(loss: float, direction: Vector2) -> void:
	# 엄격한 초과만 갱신: 동률이면 먼저 기록된 값 유지
	if loss <= wave_max_hp_loss:
		return
	wave_max_hp_loss = loss
	wave_max_hp_loss_source = _direction_label(direction)

# Godot Y+는 남쪽. 가로/세로 동률은 가로(동/서)로 결정.
static func _direction_label(direction: Vector2) -> String:
	if direction == Vector2.ZERO:
		return "방향 미확인"
	if absf(direction.x) >= absf(direction.y):
		return "동" if direction.x > 0.0 else "서"
	return "남" if direction.y > 0.0 else "북"

# 기본 Hero/Facility의 _attack 호출 직후에만 호출: 공격 시작 기록일 뿐 명중/처치/피해가 아님.
func record_wave_attack(unit: Node) -> void:
	if not is_instance_valid(unit) or unit.get("unit_data") == null:
		return
	var holder := unit.get_parent()
	var slot = holder.get_parent() if holder != null else null
	if not slot is Slot:
		return
	var unit_level: int = unit.hero_level if unit is Hero else unit.facility_level
	var unit_id := unit.get_instance_id()
	var count: int = int(wave_attack_counts.get(unit_id, 0)) + 1
	wave_attack_counts[unit_id] = count
	wave_last_attack = {"slot": slot.slot_index + 1, "name": unit.unit_data.display_name, "level": unit_level, "count": count}

func wave_recap_text() -> String:
	var hp_line := "확인된 HP 감소 없음"
	if wave_max_hp_loss > 0.0:
		hp_line = "최대 단일 HP 감소 %s · %s" % [String.num(snappedf(wave_max_hp_loss, 0.1)), wave_max_hp_loss_source]
	var attack_line := "확인된 공격 시작 없음"
	if not wave_last_attack.is_empty():
		attack_line = "최근 기록된 공격 시작 · 슬롯%d %s Lv.%d · 해당 유닛 %d회" % [wave_last_attack.slot, wave_last_attack.name, wave_last_attack.level, wave_last_attack.count]
	return "웨이브 %d 기록\n%s\n%s" % [current_wave, hp_line, attack_line]
