class_name WaveIntermission
extends CanvasLayer

const AUTO_START_TIME = 15.0
const Ui = preload("res://scripts/UiStyle.gd")
@onready var wave_label: Label = $PanelContainer/VBoxContainer/WaveLabel
@onready var timer_label: Label = $PanelContainer/VBoxContainer/TimerLabel
@onready var slot_list: VBoxContainer = $PanelContainer/VBoxContainer/ScrollContainer/SlotList
@onready var ready_button: Button = $PanelContainer/VBoxContainer/ReadyButton
var time_remaining: float = AUTO_START_TIME
var castle_ref: Castle
var selected_slot: int = -1
var recap_label: Label
signal intermission_done()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ready_button.pressed.connect(_finish)
	Ui.button(ready_button, "primary")
	var box = $PanelContainer/VBoxContainer
	box.add_theme_constant_override("separation", 10)
	slot_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recap_label = Label.new()
	recap_label.name = "WaveRecap"
	recap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recap_label.add_theme_font_size_override("font_size", 16)
	recap_label.custom_minimum_size = Vector2(240, 0)
	recap_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(recap_label)
	box.move_child(recap_label, slot_list.get_parent().get_index())

func show_intermission(wave_number: int, castle: Castle) -> void:
	castle_ref = castle
	selected_slot = -1
	visible = true
	get_tree().paused = true
	time_remaining = AUTO_START_TIME
	wave_label.text = "웨이브 %d 완료 · 정비" % wave_number
	recap_label.text = GameState.wave_recap_text()
	_refresh_slot_list()

func _process(delta: float) -> void:
	if not visible:
		return
	time_remaining -= delta
	timer_label.text = "슬롯 두 개를 눌러 교환 · %d초 후 다음 전투" % int(ceil(time_remaining))
	if time_remaining <= 0.0:
		_finish()

func _refresh_slot_list() -> void:
	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()
	for i in GameState.slots.size():
		var button = Button.new()
		var data = GameState.slots[i].unit_data
		var node = GameState.slots[i].unit_node
		var unit_level = 1
		if node is Hero:
			unit_level = node.hero_level
		elif node is Facility:
			unit_level = node.facility_level
		button.text = "%d · %s%s · %s" % [i + 1, data.display_name if data else "빈 슬롯", " Lv.%d" % unit_level if data else "", Castle.formation_label(i, GameState.slots.size())]
		button.custom_minimum_size.y = 40
		button.toggle_mode = true
		button.button_pressed = i == selected_slot
		Ui.button(button, "secondary")
		button.pressed.connect(_select_slot.bind(i))
		slot_list.add_child(button)

func _select_slot(index: int) -> void:
	if selected_slot < 0:
		selected_slot = index
	else:
		castle_ref.swap_units(selected_slot, index)
		selected_slot = -1
	_refresh_slot_list()

func _finish() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	intermission_done.emit()
