# scenes/game/Game.gd
class_name Game
extends Node2D

const Art = preload("res://scripts/ArtLibrary.gd")

@onready var castle: Castle = $Castle
@onready var wave_manager: WaveManager = $WaveManager
@onready var enemy_container: Node2D = $EnemyContainer
@onready var hud: HUD = $HUD
@onready var levelup_popup: LevelUpPopup = $LevelUpPopup
@onready var wave_intermission: WaveIntermission = $WaveIntermission
@onready var result_screen = $ResultScreen

var total_waves: int = 0
var run_finished: bool = false
var pending_levelups: Array = []

func _ready() -> void:
	if GameState.slots.is_empty():
		GameState.reset_run()
	for i in mini(castle.slots.size(), GameState.slots.size()):
		castle.place_unit(i, GameState.slots[i].unit_data)
	_setup_stage_art()
	_load_unit_pools()
	_connect_signals()
	RunMetrics.start_battle(GameState.current_stage)
	wave_manager.init(castle, enemy_container)
	total_waves = wave_manager.wave_data_list.size()
	wave_manager.start_next_wave()
	NpcGuide.record("launched")

func _setup_stage_art() -> void:
	var bg := Sprite2D.new()
	bg.name = "BattlefieldBackdrop"
	bg.texture = Art.texture(Art.ENVIRONMENT_ART["battlefield"])
	bg.centered = false
	bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bg.region_enabled = true
	bg.region_rect = Rect2(-16384, -16384, 32768, 32768)
	bg.position = Vector2(-16384, -16384)
	bg.z_index = -100
	add_child(bg)
	move_child(bg, 0)

	# Purchased meadow art stays behind actors and never adds collision.
	var random := RandomNumberGenerator.new()
	random.seed = 261107
	var types := ["tree_broad", "tree_slender", "rock_round", "rock_cluster", "berry_bush", "flowers", "flowers", "branch", "soil_patch"]
	var sizes := {"tree_broad":0.45,"tree_slender":0.42,"rock_round":0.22,"rock_cluster":0.25,"berry_bush":0.24,"flowers":0.14,"grass":0.12,"soil_patch":0.18,"branch":0.22}
	for i in 480:
		var prop := Sprite2D.new()
		var index := i % 20
		var kind: String = types[index] if index < types.size() else "grass"
		prop.name = "Meadow_%s_%d" % [kind, i]
		prop.texture = Art.texture(Art.ENVIRONMENT_ART[kind])
		prop.scale = Vector2.ONE * sizes[kind] * random.randf_range(0.85,1.15)
		prop.position = Vector2(random.randf_range(-3200, 3200), random.randf_range(-3200, 3200))
		if prop.position.length() < 230:
			prop.position += Vector2(260, 260)
		prop.z_index = -20
		prop.add_to_group("world_decoration")
		add_child(prop)

	var vignette := CanvasLayer.new()
	vignette.name = "MoodOverlay"
	vignette.layer = -1
	add_child(vignette)
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.08, 0.1, 0.16)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.add_child(shade)

func _load_unit_pools() -> void:
	GameState.load_unit_pools()

func _connect_signals() -> void:
	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.wave_cleared.connect(_on_wave_cleared)
	wave_manager.all_waves_cleared.connect(_on_all_waves_cleared)
	GameState.level_up_triggered.connect(_queue_levelup)
	GameState.castle_died.connect(_on_castle_died)
	levelup_popup.choice_made.connect(_on_choice_made)
	wave_intermission.intermission_done.connect(_on_intermission_done)
	result_screen.continue_pressed.connect(_on_result_continue)

func _on_wave_started(wave_number: int) -> void:
	RunMetrics.wave_started(GameState.current_stage, wave_number)
	Feedback.present("wave")
	GameState.current_wave = wave_number
	GameState.reset_wave_recap()
	hud.set_wave(wave_number, total_waves)

func _on_wave_cleared(wave_number: int) -> void:
	if run_finished:
		return
	RunMetrics.wave_ended(GameState.current_stage, wave_number, "clear")
	var gold_before := GameState.gold
	GameState.gold += 50
	RunMetrics.gold_changed("run", "wave_reward", gold_before, GameState.gold, GameState.current_stage)
	wave_intermission.show_intermission(wave_number, castle)

func _on_all_waves_cleared() -> void:
	if run_finished:
		return
	RunMetrics.wave_ended(GameState.current_stage, GameState.current_wave, "clear")
	_finish_run()
	var gold_before := GameState.gold
	GameState.gold += 200
	RunMetrics.gold_changed("run", "clear_reward", gold_before, GameState.gold, GameState.current_stage)
	var gold_reward = maxi(0, GameState.gold - int(SaveData.get_upgrade_value("start_gold")) * 50)
	SaveData.add_gold(gold_reward)
	RunMetrics.finish_battle("win", GameState.current_stage, "stage_clear")
	result_screen.show_victory(GameState.current_stage, gold_reward)
	Feedback.present("victory")

func _on_castle_died() -> void:
	if run_finished:
		return
	RunMetrics.wave_ended(GameState.current_stage, GameState.current_wave, "castle_destroyed")
	_finish_run()
	RunMetrics.finish_battle("loss", GameState.current_stage, "castle_destroyed")
	result_screen.show_defeat(GameState.current_stage, wave_manager.current_wave_index + 1)
	Feedback.present("defeat")

func _finish_run() -> void:
	run_finished = true
	wave_manager.is_wave_active = false
	pending_levelups.clear()
	levelup_popup.visible = false
	wave_intermission.visible = false

func _on_result_continue() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")

func _queue_levelup(choices: Array) -> void:
	if run_finished or choices.is_empty():
		return
	pending_levelups.append(choices)
	_show_next_levelup.call_deferred()

func _show_next_levelup() -> void:
	if run_finished or wave_intermission.visible or levelup_popup.visible or pending_levelups.is_empty():
		return
	# Refresh after each choice: a previous choice may have filled the last slot.
	pending_levelups.pop_front()
	var choices = GameState._get_levelup_choices()
	if not choices.is_empty():
		RunMetrics.offer_growth(choices, GameState.current_stage)
		levelup_popup.show_choices(choices)

func _on_choice_made(data) -> void:
	if run_finished:
		return
	for i in castle.slots.size():
		var slot = castle.slots[i]
		if slot.unit_data == data and is_instance_valid(slot.unit_node):
			if slot.unit_node is Hero or slot.unit_node.facility_level < data.max_level:
				slot.unit_node.upgrade()
				RunMetrics.select_growth(data, GameState.current_stage, "upgrade")
				_show_next_levelup.call_deferred()
				return
	for i in castle.slots.size():
		if castle.slots[i].is_empty():
			castle.place_unit(i, data)
			RunMetrics.select_growth(data, GameState.current_stage, "place")
			break
	_show_next_levelup.call_deferred()

func _on_intermission_done() -> void:
	if not run_finished:
		wave_manager.start_next_wave()
		_show_next_levelup.call_deferred()
