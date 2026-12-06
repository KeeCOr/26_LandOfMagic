extends CanvasLayer
const Model = preload("res://scripts/NpcGuideModel.gd")
var model = Model.new()
var private_root := ""
var verify := false
var done := false
var collapsed := false
var reviewing := false
var panel: PanelContainer
var text: Label
var collapse_button: Button
var replay_button: Button
var last_scene: Node
var previous_position := Vector2.ZERO
var walked := 0.0
var refresh := 0.0

func _enter_tree() -> void:
	private_root = OS.get_environment("LM_NPC_PROFILE")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--npc-profile="):
			private_root = arg.trim_prefix("--npc-profile=")
		if arg == "--npc-verify": verify = true
	if (not private_root.is_empty() and not private_root.is_absolute_path()) or (verify and private_root.is_empty()):
		push_error("NPC verification requires an absolute private profile")
		get_tree().quit(2)
		return
	if not private_root.is_empty():
		DirAccess.make_dir_recursive_absolute(private_root)
		OS.set_environment("GAME_METRICS_ENV", "qa")
		OS.set_environment("GAME_METRICS_ACTOR", "automation")

func profile_path(name: String, fallback: String) -> String:
	return fallback if private_root.is_empty() else private_root.path_join(name)

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(profile_path("npc-guide.cfg", "user://npc-guide.cfg")) == OK:
		done = bool(config.get_value("guide", "done", false))
		collapsed = bool(config.get_value("guide", "collapsed", false))
	_make_panel()
	for argument in OS.get_cmdline_user_args():
		if argument in ["--first-scene-natural", "--first-scene-bindings"]:
			if private_root.is_empty():
				push_error("First scene verification requires private profile")
				get_tree().quit(2)
				return
			var verification = load("res://scripts/" + ("FirstSceneNaturalVerification.gd" if argument == "--first-scene-natural" else "FirstSceneBindingVerification.gd")).new()
			add_child(verification)
			verification.call_deferred("run")
	if verify:
		var runner = preload("res://scripts/NpcGuideVerification.gd").new()
		add_child(runner)
		runner.call_deferred("run")

func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("guide", "done", done)
	config.set_value("guide", "collapsed", collapsed)
	if config.save(profile_path("npc-guide.cfg", "user://npc-guide.cfg")) != OK:
		push_warning("안내 상태를 저장하지 못했습니다.")

func record(event: String, accepted: bool = true) -> void:
	if model.record(event, accepted):
		if model.stage == 3 and not reviewing:
			done = true
			_save()
		_paint()

func _make_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "NpcGuidePanel"
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new()
	style.bg_color = Color("171b25")
	style.border_color = Color("e7c977")
	style.set_border_width_all(1)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var name_label := Label.new()
	name_label.text = "⚑ 성의 전술 안내"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", Color("e7c977"))
	row.add_child(name_label)
	collapse_button = Button.new()
	collapse_button.pressed.connect(func(): collapsed = not collapsed; _save(); _paint())
	row.add_child(collapse_button)
	var skip := Button.new()
	skip.text = "건너뛰기"
	skip.pressed.connect(func(): done = true; reviewing = false; _save(); _paint())
	row.add_child(skip)
	replay_button = Button.new()
	replay_button.text = "안내 다시 보기"
	replay_button.pressed.connect(func(): done = false; reviewing = true; collapsed = false; model.stage = 2 if get_tree().current_scene.name == "Game" else 0; _save(); _paint())
	row.add_child(replay_button)
	text = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 15)
	box.add_child(text)
	_paint()

func _paint() -> void:
	if not is_instance_valid(panel): return
	var lines: Array[String] = ["슬롯과 영웅·시설을 골라 배치하세요. 공격 유닛이 있어야 출정할 수 있습니다.\n목표: 첫 영웅 또는 시설 배치", "배치한 유닛의 위치 효과를 확인하세요. 준비됐다면 전투를 시작합시다.\n목표: 전투 시작", "WASD 또는 방향키로 성을 움직여 보세요. 영웅과 시설은 자동으로 싸웁니다.\n목표: 성을 실제로 이동", "첫 출정을 시작했네요. 적과 거리를 조절하며 웨이브를 버텨 보세요."]
	text.text = lines[model.stage]
	text.visible = not collapsed and not done
	collapse_button.text = "펼치기" if collapsed else "접기"
	collapse_button.visible = not done
	replay_button.visible = done
	var size := get_viewport().get_visible_rect().size
	if not panel.get_parent() is Container:
		panel.position = Vector2(12, size.y - 154)
		panel.size = Vector2(maxf(300, size.x - 24), 0)

func _process(delta: float) -> void:
	if not is_instance_valid(panel): _make_panel()
	var scene := get_tree().current_scene
	panel.visible = scene != null and scene.name in ["PlacementScreen", "Game"] and not get_tree().paused
	if scene != last_scene:
		last_scene = scene
		if scene != null and scene.name == "PlacementScreen":
			var box = scene.get_node("VBoxContainer")
			panel.reparent(box)
			box.move_child(panel, 1)
		walked = 0
		if scene != null and scene.name == "Game":
			previous_position = scene.castle.position
	if scene != null and scene.name == "Game" and not get_tree().paused and model.stage == 2:
		if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
			walked += scene.castle.position.distance_to(previous_position)
		previous_position = scene.castle.position
		if walked >= 30: record("moved")
	refresh += delta
	if refresh > .2:
		refresh = 0
		_paint()
