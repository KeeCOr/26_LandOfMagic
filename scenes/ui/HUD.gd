# scenes/ui/HUD.gd
class_name HUD
extends CanvasLayer

@onready var hp_bar: ProgressBar = $StatsPanel/HPBar
@onready var hp_label: Label = $StatsPanel/HPLabel
@onready var xp_bar: ProgressBar = $StatsPanel/XPBar
@onready var level_label: Label = $StatsPanel/LevelLabel
@onready var wave_label: Label = $WaveLabel
@onready var gold_label: Label = $GoldLabel
var survival_objective: Label

func _ready() -> void:
	_attach_gold_icon(gold_label)
	var controls := Label.new()
	controls.name = "MovementHelp"
	controls.text = "WASD / 방향키 · 성 이동   |   영웅·시설 자동 전투"
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -32
	controls.offset_bottom = -8
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 16)
	controls.add_theme_color_override("font_shadow_color", Color.BLACK)
	controls.add_theme_constant_override("shadow_outline_size", 5)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(controls)
	survival_objective = Label.new()
	survival_objective.name = "SurvivalObjective"
	survival_objective.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	survival_objective.offset_left = 16
	survival_objective.offset_right = -16
	survival_objective.offset_top = -64
	survival_objective.offset_bottom = -36
	survival_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	survival_objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	survival_objective.add_theme_font_size_override("font_size", 16)
	survival_objective.add_theme_color_override("font_shadow_color", Color.BLACK)
	survival_objective.add_theme_constant_override("shadow_outline_size", 5)
	survival_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(survival_objective)
	$StatsPanel.position = Vector2(12, 12)
	gold_label.offset_right = -14
	gold_label.offset_left = -120
	for label in [hp_label, level_label, wave_label, gold_label]:
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_outline_size", 6)
	hp_bar.show_percentage = false
	xp_bar.show_percentage = false

func _attach_gold_icon(label: Label) -> void:
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/resource_icons/gold.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.position = Vector2(-28, 0)
	icon.size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_child(icon)

func _process(_delta: float) -> void:
	hp_bar.max_value = GameState.castle_max_hp
	hp_bar.value = GameState.castle_hp
	hp_label.text = "%d / %d" % [int(GameState.castle_hp), int(GameState.castle_max_hp)]
	xp_bar.max_value = GameState.xp_to_next_level
	xp_bar.value = GameState.xp
	level_label.text = "Lv. %d" % GameState.level
	gold_label.text = "%d" % GameState.gold
	var endangered := GameState.castle_hp > 0 and GameState.castle_max_hp > 0 and GameState.castle_hp <= GameState.castle_max_hp * .3
	survival_objective.text = "위험 · 성 체력 부족 — 적과 거리를 벌리세요." if endangered else "목표 · 성을 지키며 모든 웨이브를 돌파하세요."
	survival_objective.modulate = Color(1, .8, .6) if endangered else Color.WHITE

func set_wave(wave_number: int, total_waves: int) -> void:
	wave_label.text = "웨이브 %d / %d" % [wave_number, total_waves]
