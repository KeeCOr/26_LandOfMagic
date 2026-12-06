# scenes/game/units/Facility.gd
class_name Facility
extends Node2D

const Art = preload("res://scripts/ArtLibrary.gd")

var unit_data: FacilityData = null
var facility_level: int = 1
var current_target: Enemy = null
var attack_timer: float = 0.0
var nearby_enemies: Array = []
var attack_origin_time := 0.0

func _process(delta: float) -> void:
	attack_origin_time = maxf(0.0, attack_origin_time - delta)
	queue_redraw()

func presentation_level() -> int:
	return facility_level

func _draw() -> void:
	if attack_origin_time > 0:
		draw_arc(Vector2(0,-14), 17, 0, TAU, 20, Color(1.0,0.85,0.40,attack_origin_time/0.18), 3,true)
	var count := mini(facility_level, 6)
	for i in count:
		draw_circle(Vector2((i-(count-1)*0.5)*6,16),2,Color("a5edcd"))


@onready var detection_area: Area2D = $DetectionArea
@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if unit_data:
		var shape = CircleShape2D.new()
		shape.radius = unit_data.attack_range
		detection_shape.shape = shape
		Art.apply_data_sprite(sprite, unit_data, Art.FACILITY_ART)
		sprite.position = Vector2(0, -14)
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if not unit_data:
		return
	nearby_enemies = nearby_enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	if not is_instance_valid(current_target) or current_target not in nearby_enemies:
		current_target = _get_nearest()
	if current_target:
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_timer = 1.0 / (unit_data.attack_speed * get_formation_multiplier("speed"))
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
	return unit_data.damage * (1.0 + (facility_level - 1) * 0.2) * get_formation_multiplier("damage")

func get_formation_multiplier(stat: String) -> float:
	var slot = get_parent().get_parent()
	if slot is Slot:
		var castle = slot.get_parent().get_parent()
		if castle is Castle:
			return castle.formation_multiplier(slot.slot_index, stat)
	return 1.0

func _attack(_target: Enemy) -> void:
	pass

func upgrade() -> void:
	facility_level = min(facility_level + 1, unit_data.max_level)
	# Only artwork grows; detection, projectiles and actual footprint remain unchanged.
	sprite.scale = Vector2.ONE * (1.0 + 0.08 * (facility_level - 1))
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if body is Enemy:
		nearby_enemies.append(body)

func _on_body_exited(body: Node2D) -> void:
	nearby_enemies.erase(body)
