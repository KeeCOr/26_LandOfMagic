extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	var feedback = root.get_node_or_null("Feedback")
	check(feedback != null, "LivingMansion needs a runtime SFX/effect manager")
	if feedback == null:
		quit(1)
		return
	feedback.settings_path = ""
	feedback.set_muted(true)
	check(feedback.clips.size() == 10, "all ten distinct original cues decode")
	for stream in feedback.clips.values():
		check(stream != null and stream.get_length() > .05, "decoded nonempty sound")
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	feedback.clear()
	feedback.focused = true
	check(feedback.present("hit", Vector2(20,20)), "confirmed hit creates feedback")
	check(not feedback.present("hit", Vector2(20,20)), "same-frame duplicates throttled")
	check(feedback.effects.size() == 1, "one local effect while muted")
	check(not feedback.present("missing"), "unknown cue rejected")
	for voice in feedback.voices:
		check(not voice.playing, "muted cues never start voices")
	paused = true
	check(not feedback.present("launch"), "paused combat cannot start a cue")
	check(feedback.present("victory"), "confirmed result cue can play over result pause")
	paused = false
	feedback._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not feedback.present("launch"), "unfocused combat cannot start a cue")
	check(feedback.effects.is_empty(), "focus loss removes effects")
	feedback._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	feedback.set_reduced(true)
	feedback.clear()
	feedback.present("heal", Vector2.ZERO)
	check(feedback.effects.is_empty(), "reduced motion removes transient effects")
	feedback.set_reduced(false)
	feedback.clear()
	var state = root.get_node("GameState")
	state.castle_hp = 100
	state.castle_max_hp = 100
	var before: int = feedback.presented
	state.heal_castle(10)
	check(feedback.presented == before, "full HP cannot claim a healing result")
	state.take_castle_damage(5)
	check(feedback.last_kind == "castle_hit", "real castle damage invokes danger cue")
	state.heal_castle(3)
	check(feedback.last_kind == "heal", "real recovery invokes heal cue")
	var enemy = load("res://scenes/game/enemies/Goblin.tscn").instantiate()
	enemy.enemy_data = load("res://resources/enemies/goblin.tres")
	scene.add_child(enemy)
	feedback.clear()
	enemy.take_damage(1)
	check(feedback.last_kind == "hit", "actual enemy hit emits impact")
	enemy.take_damage(9999)
	check(feedback.last_kind == "death", "lethal hit emits distinct death cue")
	feedback.clear()
	for i in 25:
		feedback.cooldowns.clear()
		feedback.present("hit", Vector2(i,0))
	check(feedback.effects.size() <= feedback.MAX_EFFECTS, "crowds obey effect budget")
	feedback.set_volume(NAN)
	check(feedback.volume == 0, "nonfinite volume cannot enter audio server")
	feedback.set_volume(.5)
	feedback.set_muted(false)
	feedback.clear()
	for kind in feedback.CUES:
		check(feedback.present(kind),"unmuted decoded cue starts: "+kind)
	check(feedback.voices.size() == 6,"voice count remains bounded under all cues")
	check(feedback.voices.any(func(voice): return voice.playing),"actual playback starts on Dummy device")
	feedback.set_volume(0)
	check(feedback.voices.all(func(voice): return not voice.playing),"zero volume stops every voice immediately")
	feedback.set_muted(true)
	var config_path := "user://codex-feedback-test-%d.cfg" % Time.get_ticks_usec()
	feedback.settings_path = config_path
	feedback.set_volume(.6)
	feedback.set_reduced(true)
	var config := ConfigFile.new()
	check(config.load(config_path) == OK,"separate settings persisted")
	check(config.get_value("schema","version",0) == 1 and config.get_value("effects","reduced",false),"validated repeated atomic settings replacement")
	check(is_equal_approx(float(config.get_value("sfx","volume",0)),.6),"settings retain volume across consecutive writes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path))
	feedback.settings_path = ""
	feedback.set_reduced(false)
	feedback.clear()
	scene.queue_free()
	await process_frame
	for dimensions in [Vector2i(640,480),Vector2i(1152,648),Vector2i(1440,900)]:
		root.size = dimensions
		change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
		await process_frame
		await process_frame
		var menu = current_scene
		var settings = menu.menu_box.get_child(menu.menu_box.get_child_count()-2)
		settings.pressed.emit()
		await process_frame
		await process_frame
		var panel = menu.get_node("FeedbackSettings")
		check(panel.visible and not menu.menu_box.visible,"settings owns menu input")
		var rect: Rect2 = panel.get_global_rect()
		check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(rect),"settings fits supported viewport")
		for control in panel.get_child(0).get_children():
			check(rect.encloses(control.get_global_rect()),"settings controls contained")
		panel.get_child(0).get_child(panel.get_child(0).get_child_count()-1).pressed.emit()
		check(not panel.visible and menu.menu_box.visible,"close restores normal menu")
	print("AUDIO_FEEDBACK: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
