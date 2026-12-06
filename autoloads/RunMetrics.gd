extends Node
const Adapter = preload("res://scripts/telemetry/GameMetrics.gd")
var collector = Adapter.new()
var previous_run_id := ""
var current_run_id := ""
var choice_id := ""
var wave_id := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	collector.configure({"disk_enabled":NpcGuide.private_root.is_empty(),"game_id":"game-26", "build_id":"26-6cf874ad9e9e6f2e", "environment":"playtest", "actor_type":"human", "event_schemas": {
		"wave_started":{"wave_id":"string","stage_id":"string","wave":"number"},
		"wave_ended":{"wave_id":"string","stage_id":"string","wave":"number","outcome":"string"},
		"levelup_offered":{"choice_id":"string","unit_id":"string","stage_id":"string"},
		"levelup_selected":{"choice_id":"string","unit_id":"string","stage_id":"string","action":"string"},
		"gold_transaction":{"transaction_id":"string","ledger":"string","reason":"string","before":"number","delta":"number","after":"number","stage_id":"string"}
	}})

func start_battle(stage: int) -> void:
	var params := {"stage_id":str(stage),"mode_id":"castle_defense"}
	if not previous_run_id.is_empty():
		params["previous_run_id"] = previous_run_id
	current_run_id = collector.start_run(params)

func finish_battle(outcome: String, stage: int, reason: String) -> void:
	collector.end_run(outcome, {"stage_id":str(stage),"reason":reason})
	previous_run_id = current_run_id
	current_run_id = ""

func wave_started(stage: int, wave: int) -> void:
	wave_id = collector.new_id()
	collector.record("wave_started", {"wave_id":wave_id,"stage_id":str(stage),"wave":wave})

func wave_ended(stage: int, wave: int, outcome: String) -> void:
	if wave_id.is_empty():
		return
	collector.record("wave_ended", {"wave_id":wave_id,"stage_id":str(stage),"wave":wave,"outcome":outcome})
	wave_id = ""

func offer_growth(choices: Array, stage: int) -> void:
	choice_id = collector.new_id()
	for data in choices:
		collector.record("levelup_offered", {"choice_id":choice_id,"unit_id":data.id,"stage_id":str(stage)})

func select_growth(data, stage: int, action: String) -> void:
	if choice_id.is_empty():
		return
	collector.record("levelup_selected", {"choice_id":choice_id,"unit_id":data.id,"stage_id":str(stage),"action":action})
	choice_id = ""

func gold_changed(ledger: String, reason: String, before: int, after: int, stage: int) -> void:
	collector.record("gold_transaction", {"transaction_id":collector.new_id(),"ledger":ledger,"reason":reason,"before":before,"delta":after-before,"after":after,"stage_id":str(stage)})

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		collector.flush()

func _exit_tree() -> void:
	collector.flush()
