# scenes/game/castle/Slot.gd
class_name Slot
extends Node2D

const Art = preload("res://scripts/ArtLibrary.gd")

var slot_index: int = 0
var unit_data = null
var unit_node: Node = null
const REASSIGNMENT_DURATION := 0.65
var reassignment_remaining: float = 0.0

@onready var unit_container: Node2D = $UnitContainer
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	# Reuse the castle's rendered stone footing for its attached unit platforms.
	var platform := AtlasTexture.new()
	platform.atlas = Art.texture(Art.ENVIRONMENT_ART["mansion"])
	platform.region = Rect2(39, 85, 113, 31)
	sprite.texture = platform
	sprite.scale = Vector2(0.45, 0.55)
	sprite.position = Vector2(0, 8)
	sprite.z_index = -1
	unit_container.position = Vector2(0, -18)

func set_unit(data) -> void:
	if is_instance_valid(unit_node):
		unit_container.remove_child(unit_node)
		unit_node.queue_free()
		unit_node = null

	unit_data = data
	if data == null:
		return

	var scene = load(data.scene_path) as PackedScene
	if scene == null:
		push_error("Slot: scene not found at " + data.scene_path)
		return
	unit_node = scene.instantiate()
	unit_node.unit_data = data
	unit_container.add_child(unit_node)
	Feedback.present("deploy", global_position)

func clear_unit() -> void:
	set_unit(null)

func is_empty() -> bool:
	return not is_instance_valid(unit_node)

func pulse_reassigned() -> void:
	if not Feedback.reduced:
		reassignment_remaining = REASSIGNMENT_DURATION

func _process(delta: float) -> void:
	if Feedback.reduced:
		reassignment_remaining = 0.0
	else:
		reassignment_remaining = maxf(0.0, reassignment_remaining - delta)
	queue_redraw()

func _draw() -> void:
	var occupied := is_instance_valid(unit_node)
	draw_arc(Vector2(0,8),23,0,TAU,24,Color("bba774") if occupied else Color("647c89"),2,true)
	if reassignment_remaining > 0.0:
		draw_arc(Vector2(0,8),27,0,TAU,32,Color(1.0,0.72,0.35,clampf(reassignment_remaining / REASSIGNMENT_DURATION,0.0,1.0) * 0.85),3,true)
	if not occupied:
		draw_line(Vector2(-5,8),Vector2(5,8),Color("88a6ad"),1.5)
		draw_line(Vector2(0,3),Vector2(0,13),Color("88a6ad"),1.5)
