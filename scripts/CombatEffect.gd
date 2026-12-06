extends Node2D
## Local bitmap VFX only. No gameplay rules, fullscreen flashes, or shakes.
const EFFECT_ART := {
	"hit": preload("res://assets/art/effects/hit_burst.png"),
	"death": preload("res://assets/art/effects/hit_burst.png"),
	"castle_hit": preload("res://assets/art/effects/hit_burst.png"),
	"launch": preload("res://assets/art/effects/slash_arc.png"),
	"slash": preload("res://assets/art/effects/slash_arc.png"),
	"heal": preload("res://assets/art/effects/restoration_sigil.png"),
	"deploy": preload("res://assets/art/effects/restoration_sigil.png"),
}

var kind := "hit"
var age := 0.0
var lifetime := .32
var visual: Sprite2D
var tint := Color.WHITE
var start_scale := .24
var end_scale := .44
var rise := 0.0

func _ready() -> void:
	z_index = 60
	if kind in ["heal", "deploy"]:
		lifetime = .55
		rise = 26.0
		start_scale = .24
		end_scale = .40
	if kind == "slash":
		start_scale = .22
		end_scale = .38
	if kind == "launch":
		start_scale = .14
		end_scale = .25
		tint = Color(.72, .9, 1.0, 1.0)
	if kind == "heal":
		tint = Color(.78, 1.0, .82, 1.0)
	if kind == "deploy":
		tint = Color(.66, .84, 1.0, 1.0)
	if kind == "castle_hit":
		tint = Color(1.0, .48, .30, 1.0)
	if kind == "death":
		tint = Color(.76, .67, .50, 1.0)
	visual = Sprite2D.new()
	visual.name = "Visual"
	visual.texture = EFFECT_ART.get(kind, EFFECT_ART["hit"])
	visual.centered = true
	visual.modulate = tint
	add_child(visual)
	_apply_progress(0.0)

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
	else:
		_apply_progress(clampf(age / lifetime, 0.0, 1.0))

func _apply_progress(progress: float) -> void:
	if visual == null:
		return
	visual.scale = Vector2.ONE * lerpf(start_scale, end_scale, progress)
	visual.position = Vector2(0.0, -rise * progress)
	visual.modulate = Color(tint.r, tint.g, tint.b, tint.a * pow(1.0 - progress, 1.4))
