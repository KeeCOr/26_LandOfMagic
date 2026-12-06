# scenes/game/castle/Castle.gd
class_name Castle
extends CharacterBody2D

const Art = preload("res://scripts/ArtLibrary.gd")
const SPEED = 120.0

@onready var slots_container: Node2D = $SlotsContainer
@onready var sprite: Sprite2D = $Sprite2D

var slots: Array = []
# Presentation reads real gameplay state; collision and speed remain unchanged.
var hit_direction := Vector2.ZERO
var hit_time := 0.0
var hp_plate: Label
var movement_time := 0.0

func presentation_state() -> Dictionary:
	var occupied := 0
	for slot in slots:
		if not slot.is_empty(): occupied += 1
	return {"hp": GameState.castle_hp, "maximum": GameState.castle_max_hp, "occupied": occupied, "hit_direction": hit_direction}

func _process(delta: float) -> void:
	hit_time = maxf(0.0, hit_time - delta)
	movement_time += delta if velocity.length() > 1.0 else 0.0
	if hp_plate:
		hp_plate.text = "이동 거점  %d / %d" % [ceili(GameState.castle_hp), ceili(GameState.castle_max_hp)]
	queue_redraw()

func _draw() -> void:
	# Dark wheeled footing and attached sockets frame the existing purchased castle.
	draw_ellipse_footing()
	var width := 152.0
	draw_rect(Rect2(-80,-148,160,28),Color("142330"))
	draw_rect(Rect2(-80,-148,160,28),Color("a89566"),false,1)
	draw_rect(Rect2(-76, -117, width, 5), Color("263444"))
	draw_rect(Rect2(-76, -117, width * clampf(GameState.castle_hp / maxf(1.0, GameState.castle_max_hp),0,1), 5), Color("74c5ab"))
	if hit_time > 0 and hit_direction != Vector2.ZERO:
		var angle := hit_direction.angle()
		draw_arc(Vector2.ZERO, 100, angle-0.3, angle+0.3, 12, Color(1,0.34,0.20,hit_time/0.8), 7, true)
		var point := hit_direction * 112
		var side := hit_direction.orthogonal() * 8
		draw_colored_polygon(PackedVector2Array([point,point-hit_direction*18+side,point-hit_direction*18-side]),Color("ffac77"))

func draw_ellipse_footing() -> void:
	draw_rect(Rect2(-84,-28,168,62),Color("172331"))
	draw_rect(Rect2(-84,30,168,5),Color("9c8759"))
	for x in [-65.0,65.0]:
		draw_circle(Vector2(x,35),12,Color("18232c"))
		draw_arc(Vector2(x,35),8,movement_time*4,movement_time*4+PI,8,Color("a99563"),3,true)

# The leftmost slot is the vanguard, the rightmost the supply position.
func formation_multiplier(index: int, stat: String) -> float:
	if index < 0 or index >= slots.size() or slots.size() < 2:
		return 1.0
	if stat == "damage" and index == 0:
		return 1.2
	if stat == "speed" and index == slots.size() - 1:
		return 1.2
	return 1.0

static func formation_label(index: int, count: int) -> String:
	if count < 2:
		return "기본"
	if index == 0:
		return "전방 · 위력 +20%"
	if index == count - 1:
		return "후방 · 속도 +20%"
	return "중앙 · 인접 지원"

func _ready() -> void:
	GameState.castle_hp = GameState.castle_max_hp
	Art.apply_sprite(sprite, Art.ENVIRONMENT_ART["mansion"])
	sprite.position = Vector2(0, -50)
	sprite.scale = Vector2.ONE * 1.3
	sprite.self_modulate = Color("a5b1bd")
	$Camera2D.zoom = Vector2.ONE * 1.35
	hp_plate = Label.new()
	hp_plate.position = Vector2(-78,-145)
	hp_plate.size = Vector2(156,24)
	hp_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_plate.add_theme_font_size_override("font_size",14)
	hp_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_plate)
	_setup_slots()

func _physics_process(_delta: float) -> void:
	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

func _setup_slots() -> void:
	for child in slots_container.get_children():
		child.queue_free()
	slots.clear()

	var count = GameState.slot_count
	var spacing = 50.0
	var total_width = (count - 1) * spacing

	for i in count:
		var slot = preload("res://scenes/game/castle/Slot.tscn").instantiate()
		slot.position = Vector2(-total_width / 2.0 + i * spacing, 0.0)
		slot.slot_index = i
		slots_container.add_child(slot)
		slots.append(slot)

func take_damage(amount: float, source_position := Vector2.INF) -> void:
	var before := GameState.castle_hp
	var direction := Vector2.ZERO
	if source_position != Vector2.INF:
		direction = (source_position - global_position).normalized()
	GameState.take_castle_damage(amount, direction)
	if GameState.castle_hp < before and source_position != Vector2.INF:
		hit_direction = direction
		hit_time = 0.8

func heal(amount: float) -> void:
	GameState.heal_castle(amount)

func place_unit(slot_index: int, unit_data) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	slots[slot_index].set_unit(unit_data)
	if slot_index < GameState.slots.size():
		GameState.slots[slot_index].unit_data = unit_data
		GameState.slots[slot_index].unit_node = slots[slot_index].unit_node

func swap_units(first: int, second: int) -> void:
	if first == second or first < 0 or second < 0 or first >= slots.size() or second >= slots.size():
		return
	var left = slots[first]
	var right = slots[second]
	var left_node = left.unit_node
	var right_node = right.unit_node
	var left_data = left.unit_data
	left.unit_data = right.unit_data
	right.unit_data = left_data
	left.unit_node = right_node
	right.unit_node = left_node
	if is_instance_valid(left_node):
		left_node.reparent(right.unit_container, false)
		left_node.position = Vector2.ZERO
	if is_instance_valid(right_node):
		right_node.reparent(left.unit_container, false)
		right_node.position = Vector2.ZERO
	for i in [first, second]:
		GameState.slots[i].unit_data = slots[i].unit_data
		GameState.slots[i].unit_node = slots[i].unit_node
	# Cue only a real reassignment (not empty-empty); distinct same-type instances count.
	if is_instance_valid(left.unit_node) or is_instance_valid(right.unit_node) or left.unit_data != null or right.unit_data != null:
		left.pulse_reassigned()
		right.pulse_reassigned()
