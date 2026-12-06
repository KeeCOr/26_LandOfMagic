extends RefCounted
## Local, bounded, allowlisted analytics. This object never reads or modifies saves.
## Copy this canonical file into a game's telemetry directory for packaged builds.

const VERSION = "1.0.0"
const MAX_EVENTS = 2000
const MAX_SESSION_BYTES = 2097152
const MAX_DIRECTORY_BYTES = 20971520
const OUTCOMES = ["win", "loss", "draw", "complete", "quit", "disconnect", "unknown"]
const COMMON_SCHEMAS = {
	"session_started": {},
	"collector_health": {"dropped_events":"number","invalid_events":"number","persistence_errors":"number","retained_events":"number"},
	"run_started": {"mode_id":"string", "difficulty_id":"string", "stage_id":"string", "previous_run_id":"string"},
	"run_ended": {"outcome":"string", "elapsed_ms":"number", "reason":"string", "stage_id":"string"}
}
var _game_id := ""
var _build_id := ""
var _environment := "playtest"
var _actor_type := "human"
var _schemas: Dictionary = {}
var _session_id := ""
var _active_run := ""
var _runs: Dictionary = {}
var _events: Array[Dictionary] = []
var _lines := PackedStringArray()
var _sequence := 0
var _bytes := 0
var _dropped := 0
var _invalid := 0
var _storage_failures := 0
var _written := 0
var _file_path := ""
var _started_ms := 0
var _disk_enabled := true
var _configured := false
var _health_index := -1
var _health_signature := ""
var _health_dirty := false
var _last_flush_ms := -1000
var _quota_checked_ms := -10000
var _directory_bytes := 0

func configure(options: Dictionary) -> bool:
	if _configured:
		return false
	_game_id = str(options.get("game_id", ""))
	_build_id = str(options.get("build_id", "unknown"))
	var valid_id := RegEx.new()
	valid_id.compile("^game-[0-9]{2}$")
	if valid_id.search(_game_id) == null or not _valid_value(_build_id, "string"):
		return false
	_environment = str(options.get("environment", "playtest"))
	_actor_type = str(options.get("actor_type", "human"))
	if OS.has_environment("GAME_METRICS_ENV"):
		_environment = OS.get_environment("GAME_METRICS_ENV")
	if OS.has_environment("GAME_METRICS_ACTOR"):
		_actor_type = OS.get_environment("GAME_METRICS_ACTOR")
	if _environment not in ["dev", "qa", "playtest", "production"] or _actor_type not in ["human", "bot", "automation", "unknown"]:
		return false
	_schemas = COMMON_SCHEMAS.duplicate(true)
	var additions = options.get("event_schemas", {})
	if additions is Dictionary:
		for key in additions:
			if additions[key] is Dictionary:
				if _schemas.has(key):
					_schemas[key].merge(additions[key], true)
				else:
					_schemas[key] = additions[key].duplicate()
	_session_id = new_id()
	_started_ms = Time.get_ticks_msec()
	_disk_enabled = bool(options.get("disk_enabled", true))
	_file_path = "user://telemetry/%s/%s.jsonl" % [_game_id, _session_id]
	_configured = true
	record("session_started")
	return true

func new_id() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	if bytes.size() != 16:
		return ""
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var h := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0,8), h.substr(8,4), h.substr(12,4), h.substr(16,4), h.substr(20,12)]

func record(event_name: String, params: Dictionary = {}, context: Dictionary = {}) -> Variant:
	if not _configured or not _schemas.has(event_name):
		_invalid += 1
		_update_health()
		return null
	var name_rule := RegEx.new()
	name_rule.compile("^[a-z][a-z0-9_]{0,63}$")
	if name_rule.search(event_name) == null:
		_invalid += 1
		_update_health()
		return null
	var schema: Dictionary = _schemas[event_name]
	if params.size() > 32:
		_invalid += 1
		_update_health()
		return null
	for key in params:
		if not schema.has(key) or not _valid_value(params[key], str(schema[key])):
			_invalid += 1
			_update_health()
			return null
	var run_id = context.get("run_id", _active_run)
	var screen_id = context.get("screen_id", null)
	var uuid_rule := RegEx.new()
	uuid_rule.compile("^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-4[a-fA-F0-9]{3}-[89abAB][a-fA-F0-9]{3}-[a-fA-F0-9]{12}$")
	if (run_id != null and run_id != "" and (not run_id is String or uuid_rule.search(str(run_id)) == null)) or (screen_id != null and not _valid_value(screen_id,"string")):
		_invalid += 1
		_update_health()
		return null
	var event: Dictionary = {
		"schema_version": VERSION, "game_id": _game_id, "build_id": _build_id,
		"environment": _environment, "actor_type": _actor_type,
		"session_id": _session_id, "run_id": run_id if run_id else null,
		"event_id": new_id(), "sequence": _sequence + 1,
		"occurred_at_utc": Time.get_datetime_string_from_system(true) + "Z",
		"monotonic_ms": Time.get_ticks_msec() - _started_ms,
		"event_name": event_name, "screen_id": screen_id if screen_id else null, "params": params.duplicate(true)
	}
	var line := JSON.stringify(event)
	var count := line.to_utf8_buffer().size() + 1
	if _events.size() >= MAX_EVENTS - 1 or _bytes + count > MAX_SESSION_BYTES - 4096:
		_dropped += 1
		_update_health()
		flush(false)
		return null
	_sequence += 1
	_bytes += count
	_events.append(event)
	_lines.append(line)
	flush(false)
	return event.duplicate(true)

func _valid_value(value: Variant, type: String) -> bool:
	match type:
		"string":
			if not value is String:
				return false
			var token := RegEx.new()
			token.compile("^[A-Za-z0-9_.:/-]{1,128}$")
			return token.search(value) != null
		"number": return (value is int or value is float) and is_finite(float(value))
		"boolean": return value is bool
	return false

func start_run(params: Dictionary = {}) -> String:
	var id := new_id()
	var event = record("run_started", params, {"run_id":id})
	if event == null:
		return ""
	_runs[id] = Time.get_ticks_msec()
	_active_run = id
	return id

func end_run(outcome: String, params: Dictionary = {}, context: Dictionary = {}) -> Variant:
	var id: String = str(context.get("run_id", _active_run))
	if outcome not in OUTCOMES or id.is_empty() or not _runs.has(id):
		return null
	var fields := params.duplicate()
	fields["outcome"] = outcome
	fields["elapsed_ms"] = Time.get_ticks_msec() - int(_runs[id])
	var result = record("run_ended", fields, {"run_id":id, "screen_id":context.get("screen_id", null)})
	# Close even when storage is full: repeated result callbacks must not duplicate later.
	_runs.erase(id)
	if _active_run == id:
		_active_run = ""
	flush()
	return result

func export_jsonl() -> String:
	_update_health()
	return "\n".join(_lines) + ("\n" if not _lines.is_empty() else "")

func _update_health() -> void:
	if not _configured or (_dropped == 0 and _invalid == 0 and _storage_failures == 0):
		return
	var signature := "%d:%d:%d:%d" % [_dropped,_invalid,_storage_failures,_events.size()]
	if signature == _health_signature:
		return
	if _health_index < 0:
		_health_index = _events.size()
		_events.append({})
		_lines.append("")
	_sequence += 1
	# A changed snapshot always has a NEW immutable ID/sequence, including after disk flush.
	_events[_health_index] = {"schema_version":VERSION,"game_id":_game_id,"build_id":_build_id,"environment":_environment,"actor_type":_actor_type,"session_id":_session_id,"run_id":null,"event_id":new_id(),"sequence":_sequence,"occurred_at_utc":Time.get_datetime_string_from_system(true)+"Z","monotonic_ms":Time.get_ticks_msec()-_started_ms,"event_name":"collector_health","screen_id":null,"params":{"dropped_events":_dropped,"invalid_events":_invalid,"persistence_errors":_storage_failures,"retained_events":_events.size()}}
	_lines[_health_index] = JSON.stringify(_events[_health_index])
	_health_signature = "%d:%d:%d:%d" % [_dropped,_invalid,_storage_failures,_events.size()]
	_health_dirty = true

func diagnostics() -> Dictionary:
	return {"events":_events.size(), "bytes":_bytes, "written":_written, "dropped":_dropped,
		"invalid":_invalid, "storage_failures":_storage_failures, "file_path":_file_path,
		"session_id":_session_id, "active_run_id":_active_run, "runtime_version":VERSION}

func flush(force: bool = true) -> bool:
	if not _disk_enabled or (_written >= _lines.size() and not _health_dirty):
		return true
	if not force and Time.get_ticks_msec() - _last_flush_ms < 250:
		return true
	_last_flush_ms = Time.get_ticks_msec()
	var directory := _file_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_storage_failures += 1
		_update_health()
		return false
	var dir := DirAccess.open(directory)
	if dir == null:
		_storage_failures += 1
		_update_health()
		return false
	if Time.get_ticks_msec() - _quota_checked_ms >= 5000:
		_directory_bytes = 0
		_quota_checked_ms = Time.get_ticks_msec()
		for name in dir.get_files():
			if name.ends_with(".jsonl"):
				var existing := FileAccess.open(directory.path_join(name), FileAccess.READ)
				if existing != null:
					_directory_bytes += existing.get_length()
					existing.close()
	var pending_bytes := 0
	var extra_health := _health_dirty and _health_index >= 0 and _health_index < _written
	for i in range(_written, _lines.size()):
		pending_bytes += _lines[i].to_utf8_buffer().size() + 1
	if extra_health:
		pending_bytes += _lines[_health_index].to_utf8_buffer().size() + 1
	if _directory_bytes + pending_bytes > MAX_DIRECTORY_BYTES:
		_storage_failures += 1
		_update_health()
		return false
	var exists := FileAccess.file_exists(_file_path)
	var file := FileAccess.open(_file_path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if file == null:
		_storage_failures += 1
		_update_health()
		return false
	file.seek_end()
	while _written < _lines.size():
		file.store_line(_lines[_written])
		if file.get_error() != OK:
			_storage_failures += 1
			_update_health()
			file.close()
			return false
		_written += 1
	if extra_health:
		file.store_line(_lines[_health_index])
	_health_dirty = false
	_directory_bytes += pending_bytes
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		_storage_failures += 1
		_update_health()
	return ok
