extends SceneTree

const ART = preload("res://scripts/ArtLibrary.gd")
const EFFECT = preload("res://scripts/CombatEffect.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("AI_COMBAT_ART: " + message)

func run() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/AI_GENERATED_COMBAT_ASSET_MANIFEST.json"))
	check(manifest is Dictionary, "generated-art manifest parses")
	if manifest is Dictionary:
		check(manifest.assets.size() == 9, "manifest records every generated replacement")
		for entry in manifest.assets:
			var texture = ART.texture("res://" + entry.path)
			check(texture != null, "runtime texture loads: " + entry.path)
			if texture:
				var image = texture.get_image()
				if image.is_compressed(): image.decompress()
				check(image.get_size() == Vector2i(entry.dimensions[0], entry.dimensions[1]), "runtime dimensions match: " + entry.path)
				check(image.get_used_rect().size != Vector2i.ZERO, "visible alpha remains: " + entry.path)
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	for kind in ["hit", "death", "launch", "slash", "castle_hit", "heal", "deploy"]:
		var effect := Node2D.new()
		effect.set_script(EFFECT)
		effect.kind = kind
		scene.add_child(effect)
		await process_frame
		var visual = effect.get_node_or_null("Visual") as Sprite2D
		check(visual != null and visual.texture != null, "bitmap VFX replaces shape drawing: " + kind)
		effect.queue_free()
	await process_frame
	check(ART.texture(ART.ENEMY_ART.goblin) != null, "goblin runtime mapping remains valid")
	check(ART.texture(ART.ENEMY_ART.boss_stage1) != null, "boss runtime mapping remains valid")
	check(ART.texture(ART.ENVIRONMENT_ART.projectile) != null, "projectile runtime mapping remains valid")
	print("AI_COMBAT_ART_SMOKE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
