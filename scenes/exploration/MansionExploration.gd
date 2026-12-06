extends Control

const Ui = preload("res://scripts/UiStyle.gd")

const ROOMS := {
	"응접실": {"risk": "편지 조사 시 관계 +5", "reward": "찢긴 편지 · 장부 인계 단서", "reason": "탐색의 출발점"},
	"서재": {"risk": "서랍 조사 시 관계 -3", "reward": "황동 열쇠 · 보관실 표식", "reason": "편지가 가리킨 장부 인계 내역"},
	"지하실": {"risk": "높음", "reward": "사건의 핵심 증거", "reason": "서재의 열쇠가 필요함"},
}

const ROOM_ART := {
	"응접실": {"texture": preload("res://assets/art/creator_bundle/rooms/parlor.png"), "caption": "응접실 · 단서가 남겨진 탁자"},
	"서재": {"texture": preload("res://assets/art/creator_bundle/rooms/study.png"), "caption": "서재 · 책과 열쇠의 흔적"},
	"지하실": {"texture": preload("res://assets/art/creator_bundle/rooms/cellar.png"), "caption": "지하실 · 봉인된 기록이 놓인 상자"},
}

const CLUE_ART := {
	"torn_letter": preload("res://assets/art/creator_bundle/clues/clue_letter.png"),
	"brass_key": preload("res://assets/art/creator_bundle/clues/clue_key.png"),
	"sealed_record": preload("res://assets/art/creator_bundle/clues/clue_record.png"),
}

var title_label: Label
var status_label: Label
var investigate_button: Button
var result_panel: PanelContainer
var result_title: Label
var result_icon: TextureRect
var result_change: Label
var result_next: Label
var room_choices: VBoxContainer
var room_art: TextureRect
var room_art_caption: Label
var room_scroll: ScrollContainer
var followup_button: Button
var conclude_button: Button
var restart_button: Button

func _ready() -> void:
	_build_ui()
	GameState.reset_exploration()
	_show_room("응접실")

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("11131b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)
	var scroll := ScrollContainer.new()
	room_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 16)
	scroll.add_child(layout)
	# Wrapped result text can grow after the scroll container's layout pass.
	layout.minimum_size_changed.connect(room_scroll.queue_sort.call_deferred)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 32)
	layout.add_child(title_label)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("e7c977"))
	layout.add_child(status_label)
	room_art = TextureRect.new()
	room_art.custom_minimum_size = Vector2(0, 260)
	room_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	room_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(room_art)
	room_scroll.resized.connect(_resize_room_art)
	call_deferred("_resize_room_art")
	room_art_caption = Label.new()
	room_art_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_art_caption.add_theme_color_override("font_color", Color("c2b28b"))
	layout.add_child(room_art_caption)
	var instruction := Label.new()
	instruction.text = "방의 단서를 조사하고, 얻은 근거로 다음 행동을 결정하세요."
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(instruction)
	investigate_button = Button.new()
	investigate_button.custom_minimum_size = Vector2(0, 56)
	investigate_button.pressed.connect(_on_investigate)
	Ui.button(investigate_button, "primary")
	layout.add_child(investigate_button)
	followup_button = Button.new()
	followup_button.text = "관리인에게 열쇠 인계 내역 묻기\n관계 +3 · 증언 1회 확보"
	Ui.button(followup_button, "primary")
	followup_button.pressed.connect(_on_followup)
	layout.add_child(followup_button)
	result_panel = PanelContainer.new()
	result_panel.visible = false
	layout.add_child(result_panel)
	var result_box := VBoxContainer.new()
	result_box.add_theme_constant_override("separation", 8)
	result_panel.add_child(result_box)
	var result_heading := HBoxContainer.new()
	result_heading.add_theme_constant_override("separation", 12)
	result_box.add_child(result_heading)
	result_icon = TextureRect.new()
	result_icon.custom_minimum_size = Vector2(64, 64)
	result_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_heading.add_child(result_icon)
	result_title = Label.new()
	result_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_title.add_theme_font_size_override("font_size", 24)
	result_heading.add_child(result_title)
	result_change = Label.new()
	result_change.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_change.add_theme_color_override("font_color", Color("8fd6a4"))
	result_box.add_child(result_change)
	result_next = Label.new()
	result_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_box.add_child(result_next)
	var heading := Label.new()
	heading.text = "다음 행동"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	room_choices = VBoxContainer.new()
	room_choices.add_theme_constant_override("separation", 8)
	layout.add_child(room_choices)
	var back_button := Button.new()
	back_button.text = "메인 메뉴로"
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn"))
	Ui.button(back_button, "navigation")
	layout.add_child(back_button)

func _resize_room_art() -> void:
	room_art.custom_minimum_size.y = clampf(room_scroll.size.x * 0.34, 260.0, 420.0)

func _show_room(room_name: String) -> void:
	room_scroll.scroll_vertical = 0
	GameState.enter_exploration_room(room_name)
	title_label.text = room_name
	room_art.texture = ROOM_ART[room_name].texture
	room_art_caption.text = ROOM_ART[room_name].caption
	_update_status()
	result_panel.visible = false
	investigate_button.disabled = GameState.discovered_clues.has(_clue_id_for_room(room_name))
	investigate_button.text = "조사 완료" if investigate_button.disabled else "이 방의 단서 조사하기"
	if room_name == "지하실" and not investigate_button.disabled and not GameState.testimony_confirmed:
		investigate_button.text = "열쇠 출처를 설명하고 기록 조사하기"
	followup_button.visible = room_name == "응접실" and GameState.discovered_clues.has("brass_key") and not GameState.discovered_clues.has("sealed_record")
	followup_button.disabled = not GameState.can_confirm_testimony()
	followup_button.text = "인계 증언 확인 완료" if GameState.testimony_confirmed else "관리인에게 열쇠 인계 내역 묻기\n관계 +3 · 증언 1회 확보"
	_refresh_choices()

func _room_risk(room_name: String) -> String:
	if room_name == "지하실":
		return "증언 확보 · 추가 설명 없이 조사" if GameState.testimony_confirmed else "열쇠 출처 대면 확인 필요"
	return ROOMS[room_name].risk

func _update_status() -> void:
	var room_name: String = GameState.current_room
	status_label.text = "관리인 관계 %d/100  ·  주의: %s\n확인 대상: %s" % [GameState.relationship, _room_risk(room_name), ROOMS[room_name].reward]

func _on_investigate() -> void:
	if investigate_button.disabled or GameState.case_resolved:
		return
	var result: Dictionary
	var evidence: String
	match GameState.current_room:
		"응접실":
			result = GameState.discover_clue("torn_letter", "찢긴 편지", 5, "서재")
			evidence = "편지: ‘장부를 옮겼다. 인계 내역은 서재에 남겼다.’\n추론: 장부의 행방을 알려면 서재의 인계 기록을 확인해야 한다.\n관리인: ‘찾아 주셔서 감사합니다. 서재를 살펴보세요.’"
		"서재":
			result = GameState.discover_clue("brass_key", "황동 열쇠", -3, "지하실")
			evidence = "서랍의 열쇠에는 ‘지하 보관실’ 표식이 있다. 인계 내역에는 관리인이 마지막으로 장부를 넘겨받았다고 적혀 있다.\n관리인은 허락 없이 서랍을 연 일을 경계한다.\n추론: 열쇠로 지하실을 확인하거나, 응접실에서 인계 경위를 먼저 물을 수 있다."
		_:
			result = GameState.discover_clue("sealed_record", "봉인된 기록", 8, "세 단서로 사건 정리")
			var reaction := "관리인: ‘응접실에서 확인한 인계 내역과 같군요. 기록을 살펴보세요.’" if GameState.testimony_confirmed else "관리인은 열쇠 출처를 묻는다. 서재 인계 내역을 설명하자 기록 조사를 허락하지만, 운반 경위에 대한 증언은 확보하지 못했다."
			evidence = "봉인 기록: 장부가 저택의 지하 보관실로 옮겨진 내역이 남아 있다.\n" + reaction + "\n세 단서를 모았다. 확인한 사실과 추측을 나누어 사건을 정리하자."
	result_panel.visible = true
	result_icon.texture = CLUE_ART[_clue_id_for_room(GameState.current_room)]
	result_title.text = result.headline
	result_change.text = "%s  ·  현재 관계 %d/100" % [result.relationship_text, GameState.relationship]
	result_next.text = "%s\n\n단서가 연 다음 선택: %s" % [evidence, result.next_choice]
	investigate_button.disabled = true
	investigate_button.text = "조사 완료"
	_update_status()
	_refresh_choices()

func _on_followup() -> void:
	if not GameState.confirm_testimony():
		return
	followup_button.disabled = true
	followup_button.text = "인계 증언 확인 완료"
	result_panel.visible = true
	result_icon.texture = CLUE_ART.brass_key
	result_title.text = "열쇠 인계 증언 확보"
	result_change.text = "관계 +3 · 현재 관리인 관계 %d/100" % GameState.relationship
	result_next.text = "열쇠의 표식과 서재 인계 내역을 제시했다.\n관리인: ‘제가 장부를 지하실로 옮겼습니다. 보관 지시를 따랐고 봉인은 열지 않았습니다.’\n\n추론: 지하실 기록과 증언을 대조하면 운반 경위를 보강할 수 있다. 관리인이 옮겼다는 말만으로 범인이라고 단정할 수는 없다.\n다음 행동: 증언을 확보했으므로 지하실에서 추가 출처 설명 없이 조사할 수 있다."
	_update_status()
	_refresh_choices()

func _on_conclude() -> void:
	if not GameState.resolve_case():
		return
	var conclusion := GameState.get_case_conclusion()
	result_panel.visible = true
	result_title.text = conclusion.headline
	result_icon.texture = CLUE_ART.sealed_record
	result_change.text = "조사 종료 · 관리인 관계 %d/100" % GameState.relationship
	result_next.text = "확인한 사실\n%s\n\n추론\n%s\n\n남은 의문\n%s\n\n세 방의 첫 조사를 마쳤습니다. 다시 조사하거나 메인 메뉴로 돌아갈 수 있습니다." % [conclusion.facts, conclusion.inference, conclusion.unanswered]
	investigate_button.disabled = true
	investigate_button.text = "첫 사건 정리 완료"
	followup_button.visible = false
	_refresh_choices()
	room_scroll.ensure_control_visible.call_deferred(result_title)

func _restart_exploration() -> void:
	GameState.reset_exploration()
	_show_room("응접실")

func _clue_id_for_room(room_name: String) -> String:
	return {"응접실": "torn_letter", "서재": "brass_key", "지하실": "sealed_record"}.get(room_name, "")

func _refresh_choices() -> void:
	for child in room_choices.get_children():
		room_choices.remove_child(child)
		child.queue_free()
	conclude_button = null
	restart_button = null
	if GameState.case_resolved:
		restart_button = Button.new()
		restart_button.text = "다시 조사하기"
		Ui.button(restart_button, "primary")
		restart_button.pressed.connect(_restart_exploration)
		room_choices.add_child(restart_button)
		return
	if GameState.discovered_clues.has("sealed_record"):
		conclude_button = Button.new()
		conclude_button.text = "세 단서로 사건 정리"
		Ui.button(conclude_button, "primary")
		conclude_button.pressed.connect(_on_conclude)
		room_choices.add_child(conclude_button)
		return
	var destinations: Array[String] = []
	if GameState.discovered_clues.has("brass_key"):
		destinations = ["지하실", "응접실"]
	elif GameState.discovered_clues.has("torn_letter"):
		destinations = ["서재", "응접실"]
	else:
		var locked := Button.new()
		locked.text = "서재 · 잠김\n응접실에서 단서를 먼저 찾으세요"
		locked.disabled = true
		Ui.button(locked)
		room_choices.add_child(locked)
		return
	for destination in destinations:
		var info: Dictionary = ROOMS[destination]
		var button := Button.new()
		var reason: String = info.reason
		if destination == "응접실" and GameState.discovered_clues.has("brass_key"):
			reason = "열쇠 인계 내역을 제시해 증언 확보 · 관계 +3 (1회)"
			if GameState.testimony_confirmed: reason = "인계 증언 확보 완료 · 추가 보상 없음"
		button.text = "%s  | %s\n%s\n%s" % [destination, _room_risk(destination), info.reward, reason]
		button.custom_minimum_size = Vector2(0, 90)
		Ui.button(button)
		button.pressed.connect(func(): _show_room(destination))
		room_choices.add_child(button)
