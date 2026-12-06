# scenes/ui/ResultScreen.gd
extends CanvasLayer

@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var stage_label: Label = $Panel/VBoxContainer/StageLabel
@onready var wave_label: Label = $Panel/VBoxContainer/WaveLabel
@onready var gold_label: Label = $Panel/VBoxContainer/GoldLabel
@onready var level_label: Label = $Panel/VBoxContainer/LevelLabel
@onready var continue_button: Button = $Panel/VBoxContainer/ContinueButton

signal continue_pressed()
signal retry_pressed()
var retry_button: Button
var recap_label: Label

func _ready() -> void:
	visible = false
	var box := $Panel/VBoxContainer
	box.add_theme_constant_override("separation", 14)
	title_label.add_theme_font_size_override("font_size", 34)
	preload("res://scripts/UiStyle.gd").button(continue_button, "navigation")
	continue_button.custom_minimum_size.x = 280
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_button = Button.new()
	retry_button.text = "다시 출정 배치"
	retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_button.custom_minimum_size.x = 280
	preload("res://scripts/UiStyle.gd").button(retry_button, "primary")
	box.add_child(retry_button)
	box.move_child(retry_button, box.get_child_count() - 2)
	recap_label = Label.new()
	recap_label.name = "WaveRecap"
	recap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recap_label.add_theme_font_size_override("font_size", 16)
	recap_label.custom_minimum_size = Vector2(280, 0)
	recap_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(recap_label)
	box.move_child(recap_label, retry_button.get_index())
	retry_button.pressed.connect(func():
		get_tree().paused = false
		GameState.reset_run()
		get_tree().change_scene_to_file("res://scenes/placement/PlacementScreen.tscn")
	)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/resource_icons/gold.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(24, 24)
	icon.position = Vector2(-28, 0)
	gold_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gold_label.add_child(icon)
	continue_button.pressed.connect(_on_continue)

func show_victory(stage: int, gold_reward: int) -> void:
	title_label.text = "스테이지 클리어!"
	stage_label.text = "스테이지 %d" % stage
	wave_label.text = "모든 웨이브 · 보스 격파"
	gold_label.text = "+%d" % gold_reward
	recap_label.text = GameState.wave_recap_text()
	level_label.text = "Lv. %d" % GameState.level
	continue_button.text = "로비로 돌아가기"
	visible = true
	get_tree().paused = true
	retry_button.grab_focus()

func show_defeat(stage: int, wave_reached: int) -> void:
	title_label.text = "성 함락"
	stage_label.text = "스테이지 %d" % stage
	wave_label.text = "도달 웨이브 %d" % wave_reached
	gold_label.text = "+0"
	recap_label.text = GameState.wave_recap_text()
	level_label.text = "Lv. %d" % GameState.level
	continue_button.text = "로비로 돌아가기"
	visible = true
	get_tree().paused = true
	retry_button.grab_focus()

func _on_continue() -> void:
	get_tree().paused = false
	visible = false
	emit_signal("continue_pressed")
