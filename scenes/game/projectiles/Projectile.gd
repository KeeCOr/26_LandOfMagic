# scenes/game/projectiles/Projectile.gd
class_name Projectile
extends Area2D

const Art = preload("res://scripts/ArtLibrary.gd")

var damage: float = 0.0
var speed: float = 300.0
var direction: Vector2 = Vector2.RIGHT
var target: Node2D = null
var blast_radius: float = 0.0
var spent: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func init(dmg: float, spd: float, dir: Vector2, tgt: Node2D = null) -> void:
	damage = dmg
	speed = spd
	direction = dir.normalized()
	target = tgt

func _ready() -> void:
	Art.apply_sprite(sprite, Art.ENVIRONMENT_ART["projectile"])
	Feedback.present("launch", global_position)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		direction = (target.global_position - global_position).normalized()
	rotation = direction.angle()
	global_position += direction * speed * delta
	var cam_pos = Vector2.ZERO
	var cam = get_viewport().get_camera_2d()
	if cam:
		cam_pos = cam.global_position
	if global_position.distance_to(cam_pos) > 1200.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if spent or not body.has_method("take_damage"):
		return
	spent = true
	if blast_radius > 0.0 and body is Enemy:
		for enemy in body.get_parent().get_children():
			if enemy is Enemy and global_position.distance_to(enemy.global_position) <= blast_radius:
				enemy.take_damage(damage)
	elif body is Castle:
		body.take_damage(damage, global_position - direction * 30.0)
	else:
		body.take_damage(damage)
	queue_free()
