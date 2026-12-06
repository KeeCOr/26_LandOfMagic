# scenes/game/wave/WaveManager.gd
class_name WaveManager
extends Node

@export var wave_data_list: Array[WaveData] = []

var current_wave_index: int = -1
var active_enemies: Array = []
var spawn_timer: float = 0.0
var wave_timer: float = 0.0
var is_wave_active: bool = false
var boss_enemy: Enemy = null
var boss_defeated: bool = false
var castle: Castle = null
var enemy_container: Node = null

signal wave_started(wave_number: int)
signal wave_cleared(wave_number: int)
signal all_waves_cleared()

func init(castle_node: Castle, container: Node) -> void:
	castle = castle_node
	enemy_container = container

func start_next_wave() -> void:
	current_wave_index += 1
	if current_wave_index >= wave_data_list.size():
		emit_signal("all_waves_cleared")
		return
	var wave = wave_data_list[current_wave_index]
	wave_timer = wave.duration
	spawn_timer = 0.0
	is_wave_active = true
	boss_enemy = null
	boss_defeated = false
	emit_signal("wave_started", current_wave_index + 1)
	if wave.is_boss_wave and not wave.enemy_pool.is_empty():
		boss_enemy = _spawn_data(wave.enemy_pool[0])

func _process(delta: float) -> void:
	if not is_wave_active:
		return
	var wave = wave_data_list[current_wave_index]
	wave_timer = maxf(0.0, wave_timer - delta)
	active_enemies = active_enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	if wave_timer > 0.0 and not boss_defeated:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and active_enemies.size() < wave.max_enemies_at_once:
			spawn_timer = wave.spawn_interval
			_spawn_enemy(wave)
	if (wave_timer <= 0.0 or boss_defeated) and active_enemies.is_empty():
		is_wave_active = false
		if current_wave_index == wave_data_list.size() - 1:
			all_waves_cleared.emit()
		else:
			wave_cleared.emit(current_wave_index + 1)

func _spawn_enemy(wave: WaveData) -> void:
	if wave.enemy_pool.is_empty():
		return
	# The first entry is the boss; it is spawned once at wave start.
	if wave.is_boss_wave:
		if wave.enemy_pool.size() > 1:
			_spawn_data(wave.enemy_pool[randi_range(1, wave.enemy_pool.size() - 1)])
	else:
		_spawn_data(_pick_enemy(wave))

func _spawn_data(data: EnemyData) -> Enemy:
	if not is_instance_valid(castle) or not is_instance_valid(enemy_container):
		return null
	var scene = load(data.scene_path) as PackedScene
	if not scene:
		push_error("WaveManager: scene not found at " + data.scene_path)
		return null
	var enemy = scene.instantiate() as Enemy
	enemy.enemy_data = data
	enemy.init(castle)
	enemy.died.connect(_on_enemy_died)
	enemy_container.add_child(enemy)
	enemy.global_position = castle.global_position + _random_edge_offset()
	active_enemies.append(enemy)
	return enemy

func _random_edge_offset() -> Vector2:
	var dist = 500.0 + randf() * 100.0
	var angle = randf() * TAU
	return Vector2(cos(angle), sin(angle)) * dist

func _pick_enemy(wave: WaveData) -> EnemyData:
	if wave.spawn_weights.is_empty():
		return wave.enemy_pool[0]
	var total = 0.0
	for w in wave.spawn_weights:
		total += w
	var r = randf() * total
	var cum = 0.0
	for i in wave.enemy_pool.size():
		cum += wave.spawn_weights[i]
		if r <= cum:
			return wave.enemy_pool[i]
	return wave.enemy_pool[0]

func _on_enemy_died(enemy: Enemy, xp_amount: int) -> void:
	if enemy not in active_enemies:
		return
	active_enemies.erase(enemy)
	if enemy == boss_enemy:
		boss_defeated = true
	GameState.gain_xp(float(xp_amount))
