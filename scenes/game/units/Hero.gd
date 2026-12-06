# scenes/game/units/Hero.gd
class_name Hero
extends Node2D

const Art = preload("res://scripts/ArtLibrary.gd")

var unit_data: HeroData = null
var hero_level: int = 1
var current_target: Enemy = null
var attack_timer: float = 0.0
var nearby_enemies: Array = []
var attack_origin_time := 0.0

func _process(delta: float) -> void:
	attack_origin_time = maxf(0.0, attack_origin_time - delta)
	queue_redraw()

func presentation_level() -> int:
	return hero_level

func _draw() -> void:
	if attack_origin_time > 0:
		draw_arc(Vector2(0,-14), 17, 0, TAU, 20, Color(1.0,0.85,0.40,attack_origin_time/0.18), 3,true)


@onready var detection_area: Area2D = $DetectionArea
@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	hero_level = 1 + int(SaveData.get_upgrade_value("hero_level"))
	if unit_data:
		_apply_data()
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)

func _apply_data() -> void:
	var shape = CircleShape2D.new()
	shape.radius = unit_data.attack_range * (1.0 + (hero_level - 1) * 0.05)
	detection_shape.shape = shape
	Art.apply_data_sprite(sprite, unit_data, Art.HERO_ART)
	sprite.position = Vector2(0, -18)

func _physics_process(delta: float) -> void:
	if not unit_data:
		return
	nearby_enemies = nearby_enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	if not is_instance_valid(current_target) or current_target not in nearby_enemies:
		current_target = _get_nearest()
	if current_target:
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_timer = 1.0 / (unit_data.attack_speed * get_mana_multiplier() * get_formation_multiplier("speed"))
			attack_origin_time = 0.18
			_attack(current_target)
			GameState.record_wave_attack(self)

func _get_nearest() -> Enemy:
	if nearby_enemies.is_empty():
		return null
	var nearest: Enemy = nearby_enemies[0]
	var min_dist = global_position.distance_squared_to(nearest.global_position)
	for e in nearby_enemies:
		var d = global_position.distance_squared_to(e.global_position)
		if d < min_dist:
			min_dist = d
			nearest = e
	return nearest

func get_damage() -> float:
	return unit_data.damage * (1.0 + (hero_level - 1) * 0.15) * get_mana_multiplier() * get_formation_multiplier("damage")

func get_formation_multiplier(stat: String) -> float:
	var slot = get_parent().get_parent()
	if slot is Slot:
		var castle = slot.get_parent().get_parent()
		if castle is Castle:
			return castle.formation_multiplier(slot.slot_index, stat)
	return 1.0

func _attack(_target: Enemy) -> void:
	pass

func _on_body_entered(body: Node2D) -> void:
	if body is Enemy:
		nearby_enemies.append(body)

func _on_body_exited(body: Node2D) -> void:
	nearby_enemies.erase(body)

func upgrade() -> void:
	hero_level += 1
	if unit_data:
		var shape = CircleShape2D.new()
		shape.radius = unit_data.attack_range * (1.0 + (hero_level - 1) * 0.05)
		detection_shape.shape = shape

func get_mana_multiplier() -> float:
	var slot = get_parent().get_parent()
	if not slot is Slot:
		return 1.0
	var castle = slot.get_parent().get_parent()
	if not castle is Castle:
		return 1.0
	var bonus = 0.0
	for index in [slot.slot_index - 1, slot.slot_index + 1]:
		if index >= 0 and index < castle.slots.size():
			var unit = castle.slots[index].unit_node
			if unit is ManaOrb:
				bonus += 0.1 * unit.facility_level
	return 1.0 + bonus
