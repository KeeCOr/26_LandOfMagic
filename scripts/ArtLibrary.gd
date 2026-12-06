class_name ArtLibrary
extends RefCounted

const HERO_ART := {
	"archer": "res://assets/art/creator_bundle/reinforcements/heroes/archer.png",
	"mage": "res://assets/art/creator_bundle/reinforcements/heroes/mage.png",
	"knight": "res://assets/art/creator_bundle/reinforcements/heroes/knight.png",
	"priest": "res://assets/art/creator_bundle/reinforcements/heroes/priest.png",
	"alchemist": "res://assets/art/creator_bundle/reinforcements/heroes/alchemist.png",
}

const ENEMY_ART := {
	"goblin": "res://assets/art/enemies/goblin.png",
	"goblin_archer": "res://assets/art/enemies/goblin_archer.png",
	"orc": "res://assets/art/enemies/orc.png",
	"troll": "res://assets/art/enemies/troll.png",
	"boss_stage1": "res://assets/art/enemies/boss_stage1.png",
}

const FACILITY_ART := {
	"crossbow": "res://assets/art/creator_bundle/reinforcements/facilities/crossbow.png",
	"catapult": "res://assets/art/creator_bundle/reinforcements/facilities/catapult.png",
	"spike_fence": "res://assets/art/creator_bundle/combat/spike_fence.png",
	"healing_fountain": "res://assets/art/creator_bundle/reinforcements/facilities/healing_fountain.png",
	"mana_orb": "res://assets/art/creator_bundle/combat/mana_orb.png",
}

const ENVIRONMENT_ART := {
	"tree_broad": "res://assets/art/creator_bundle/reinforcements/environment/tree_broad.png",
	"tree_slender": "res://assets/art/creator_bundle/reinforcements/environment/tree_slender.png",
	"rock_round": "res://assets/art/creator_bundle/reinforcements/environment/rock_round.png",
	"rock_cluster": "res://assets/art/creator_bundle/reinforcements/environment/rock_cluster.png",
	"berry_bush": "res://assets/art/creator_bundle/reinforcements/environment/berry_bush.png",
	"flowers": "res://assets/art/creator_bundle/reinforcements/environment/flowers.png",
	"grass": "res://assets/art/creator_bundle/reinforcements/environment/grass.png",
	"soil_patch": "res://assets/art/creator_bundle/reinforcements/environment/soil_patch.png",
	"branch": "res://assets/art/creator_bundle/reinforcements/environment/branch.png",
	"backdrop": "res://assets/art/creator_bundle/combat/backdrop.png",
	"tree": "res://assets/art/creator_bundle/reinforcements/environment/tree_broad.png",
	"rock": "res://assets/art/creator_bundle/reinforcements/environment/rock_round.png",
	"battlefield": "res://assets/art/creator_bundle/reinforcements/environment/battlefield.png",
	"mansion": "res://assets/art/creator_bundle/combat/castle.png",
	"slot": "res://assets/art/ui/slot_frame.png",
	"projectile": "res://assets/art/effects/projectile_bolt.png",
}

static var _cache: Dictionary = {}

static func texture(path: String, scale: float = 1.0) -> Texture2D:
	var cache_key := "%s@%s" % [path, scale]
	if cache_key in _cache:
		return _cache[cache_key]
	if not ResourceLoader.exists(path):
		push_warning("Missing art asset: " + path)
		return null
	var source := load(path) as Texture2D
	if source == null:
		push_warning("Could not load bitmap art asset: " + path)
		return null
	if is_equal_approx(scale, 1.0):
		_cache[cache_key] = source
		return source
	var image := source.get_image()
	if not is_equal_approx(scale, 1.0):
		var target_size := Vector2i(
			max(1, int(round(image.get_width() * scale))),
			max(1, int(round(image.get_height() * scale)))
		)
		image.resize(target_size.x, target_size.y, Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(image)
	_cache[cache_key] = tex
	return tex

static func apply_sprite(sprite: Sprite2D, art_path: String, scale: float = 1.0) -> void:
	if sprite == null:
		return
	var tex := texture(art_path, scale)
	if tex:
		sprite.texture = tex
		sprite.centered = true

static func apply_data_sprite(sprite: Sprite2D, data, art_map: Dictionary, scale: float = 1.0) -> void:
	if data == null:
		return
	var data_id = data.get("id")
	if data_id == null:
		return
	var art_path = art_map.get(data_id, "")
	if art_path != "":
		apply_sprite(sprite, art_path, scale)
