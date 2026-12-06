# scenes/placement/PlacementScreen.gd
extends Control

const Ui = preload("res://scripts/UiStyle.gd")
const Art = preload("res://scripts/ArtLibrary.gd")

@onready var slot_row: HBoxContainer = $VBoxContainer/SlotRow
@onready var unit_list: VBoxContainer = $VBoxContainer/ScrollContainer/UnitList
@onready var start_button: Button = $VBoxContainer/ButtonRow/StartButton
@onready var back_button: Button = $VBoxContainer/ButtonRow/BackButton
@onready var title_label: Label = $VBoxContainer/TitleLabel

var selected_unit_data = null
var selected_slot: int = -1

func _ready() -> void:
	_setup_art()
	_setup_layout()
	start_button.pressed.connect(_start_battle)
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/stage_select/StageSelect.tscn"))
	_load_pools()
	_build_slots()
	_build_unit_list()
	unit_list.get_child(0).grab_focus()

func _setup_layout() -> void:
	var box := $VBoxContainer
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_right = -24
	box.offset_top = 16
	box.offset_bottom = -16
	box.add_theme_constant_override("separation", 10)
	var help := Label.new()
	help.name = "PlacementInstructions"
	help.text = "전방: 위력 · 후방: 속도 · 마나 오브: 인접 영웅 강화"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 16)
	box.add_child(help)
	box.move_child(help, 1)
	var slot_scroll := ScrollContainer.new()
	slot_scroll.name = "SlotScroll"
	slot_scroll.custom_minimum_size.y = 66
	slot_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.remove_child(slot_row)
	box.add_child(slot_scroll)
	box.move_child(slot_scroll, 2)
	slot_scroll.add_child(slot_row)
	$VBoxContainer/ScrollContainer.custom_minimum_size.y = 0
	$VBoxContainer/ScrollContainer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	unit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(start_button, "primary")
	Ui.button(back_button, "navigation")
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selected_slot = 0

func _setup_art() -> void:
	var bg := TextureRect.new()
	bg.texture = Art.texture(Art.ENVIRONMENT_ART["battlefield"])
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.06, 0.08, 0.50)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	move_child(shade, 1)

	title_label.text = "출정 배치"
	title_label.add_theme_font_size_override("font_size", 28)
	back_button.text = "뒤로"
	start_button.text = "전투 시작"

func _load_pools() -> void:
	GameState.load_unit_pools()

func _build_slots() -> void:
	for child in slot_row.get_children():
		slot_row.remove_child(child)
		child.queue_free()
	for i in GameState.slot_count:
		var btn := Button.new()
		var data = GameState.slots[i].unit_data
		btn.text = "%d · %s\n%s" % [i + 1, data.display_name if data else "빈 슬롯", Castle.formation_label(i, GameState.slot_count)]
		btn.custom_minimum_size = Vector2(150, 54)
		btn.toggle_mode = true
		btn.button_pressed = selected_slot == i
		Ui.button(btn, "primary" if selected_slot == i else "secondary")
		btn.pressed.connect(_on_slot_clicked.bind(i))
		slot_row.add_child(btn)
	_update_start()

func _build_unit_list() -> void:
	for child in unit_list.get_children():
		unit_list.remove_child(child)
		child.queue_free()
	var all := []
	all.append_array(GameState.hero_pool)
	all.append_array(GameState.facility_pool)
	for data in all:
		var btn := Button.new()
		btn.text = "%s · %s" % [data.display_name, data.description]
		btn.custom_minimum_size = Vector2(0, 56)
		btn.icon = _get_unit_icon(data)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 42)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.toggle_mode = true
		btn.button_pressed = selected_unit_data == data
		Ui.button(btn, "primary" if selected_unit_data == data else "secondary")
		btn.pressed.connect(_on_unit_selected.bind(data))
		unit_list.add_child(btn)

func _update_start() -> void:
	var has_attack := false
	for slot in GameState.slots:
		if slot.unit_data != null and slot.unit_data.id in ["archer", "mage", "knight", "crossbow", "catapult", "spike_fence"]:
			has_attack = true
	start_button.disabled = not has_attack
	start_button.tooltip_text = "공격 영웅 또는 시설을 한 곳 이상 배치하세요." if not has_attack else "WASD 또는 방향키로 성 이동 · 공격은 자동"

func _start_battle() -> void:
	_update_start()
	if not start_button.disabled:
		get_tree().change_scene_to_file("res://scenes/game/Game.tscn")

func _get_unit_icon(data) -> Texture2D:
	var hero_path = Art.HERO_ART.get(data.id, "")
	if hero_path != "":
		return Art.texture(hero_path, 0.42)
	var facility_path = Art.FACILITY_ART.get(data.id, "")
	if facility_path != "":
		return Art.texture(facility_path, 0.42)
	return null

func _on_slot_clicked(index: int) -> void:
	selected_slot = index
	if selected_unit_data != null:
		GameState.slots[selected_slot].unit_data = selected_unit_data
		NpcGuide.record("placed")
		_build_slots()
	else:
		_build_slots()

func _on_unit_selected(data) -> void:
	selected_unit_data = data
	_build_unit_list()
	if selected_slot >= 0:
		GameState.slots[selected_slot].unit_data = data
		NpcGuide.record("placed", data != null)
		_build_slots()
