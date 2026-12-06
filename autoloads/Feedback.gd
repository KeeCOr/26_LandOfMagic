extends Node
## Local presentation only: never owns damage, rewards, targeting or timing.
const LocalEffect = preload("res://scripts/CombatEffect.gd")
const CUES := ["hit", "death", "launch", "slash", "castle_hit", "heal", "deploy", "wave", "victory", "defeat"]
const MAX_VOICES := 6
const MAX_EFFECTS := 20
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var effects: Array[Node2D] = []
var cooldowns: Dictionary = {}
var settings_path := "user://combat_feedback.cfg"
var volume := .38
var muted := false
var reduced := false
var focused := true
var presented := 0
var last_kind := ""
var _cursor := 0
var _scene: Node
var _was_paused := false

func _ready() -> void:
	if settings_path == "user://combat_feedback.cfg": settings_path = NpcGuide.profile_path("combat_feedback.cfg", settings_path)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		var stored_volume := float(config.get_value("sfx", "volume", .38))
		volume = clampf(stored_volume,0,1) if is_finite(stored_volume) else .38
		muted = bool(config.get_value("sfx", "muted",false))
		reduced = bool(config.get_value("effects", "reduced",false))
	for kind in CUES:
		clips[kind] = load("res://assets/audio/feedback/%s.wav" % kind)
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "CombatVoice%d" % i
		add_child(voice)
		voices.append(voice)

func present(kind: String, at := Vector2.INF) -> bool:
	var outcome := kind in ["victory","defeat"]
	if not clips.has(kind) or clips[kind] == null or not focused or (get_tree().paused and not outcome):
		return false
	if get_tree().paused and not _was_paused:
		clear()
		_was_paused = true
	if _scene != get_tree().current_scene:
		clear()
		_scene = get_tree().current_scene
	var now := Time.get_ticks_msec()
	if now < int(cooldowns.get(kind,0)):
		return false
	cooldowns[kind] = now + (140 if kind in ["heal","castle_hit","death"] else 65)
	presented += 1
	last_kind = kind
	if not muted and volume > 0:
		var voice := voices[_cursor % MAX_VOICES]
		_cursor += 1
		voice.stop()
		voice.stream = clips[kind]
		# Six voices at maximum user volume retain headroom for the music mix.
		var gain := .16 if kind in ["hit","launch"] else .22
		voice.set_meta("cue_gain",gain)
		voice.volume_db = linear_to_db(volume * gain)
		voice.play()
	effects = effects.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	if not reduced and at.is_finite() and is_instance_valid(_scene) and effects.size() < MAX_EFFECTS:
		var effect := Node2D.new()
		effect.set_script(LocalEffect)
		effect.kind = kind
		_scene.add_child(effect)
		effect.global_position = at
		effects.append(effect)
	return true

func clear() -> void:
	for voice in voices:
		voice.stop()
	for effect in effects:
		if is_instance_valid(effect):
			effect.queue_free()
	effects.clear()
	cooldowns.clear()

func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for voice in voices: voice.stop()
	_save()

func set_volume(value: float) -> void:
	volume = clampf(value,0,1) if is_finite(value) else 0
	for voice in voices:
		voice.volume_db = linear_to_db(maxf(.00001,volume*float(voice.get_meta("cue_gain",.16))))
		if volume == 0: voice.stop()
	_save()

func set_reduced(value: bool) -> void:
	reduced = value
	if reduced:
		for effect in effects:
			if is_instance_valid(effect): effect.queue_free()
		effects.clear()
	_save()

func _save() -> void:
	if settings_path.is_empty(): return
	var config := ConfigFile.new()
	config.set_value("schema","version",1)
	config.set_value("sfx","muted",muted)
	config.set_value("sfx","volume",volume)
	config.set_value("effects","reduced",reduced)
	var temp := settings_path + ".tmp"
	if config.save(temp) != OK: return
	var checked := ConfigFile.new()
	if checked.load(temp) == OK and checked.get_value("schema","version",0) == 1:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(settings_path))

func _process(_delta: float) -> void:
	if _scene != get_tree().current_scene or (get_tree().paused and not _was_paused):
		clear()
		_scene = get_tree().current_scene
	_was_paused = get_tree().paused

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		focused = false
		clear()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		focused = true

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F8: set_muted(not muted)
		elif event.keycode == KEY_F9: set_reduced(not reduced)
