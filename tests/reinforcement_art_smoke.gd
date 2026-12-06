extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("REINFORCEMENT_ART: " + message)
func transparent_border(image: Image) -> bool:
	for x in image.get_width():
		if image.get_pixel(x,0).a > 0 or image.get_pixel(x,image.get_height()-1).a > 0: return false
	for y in image.get_height():
		if image.get_pixel(0,y).a > 0 or image.get_pixel(image.get_width()-1,y).a > 0: return false
	return true
func run() -> void:
	var art = load("res://scripts/ArtLibrary.gd")
	var outputs := []
	for file in ["HERO_SOURCE_MANIFEST.json","FACILITY_SOURCE_MANIFEST.json","ENV_SOURCE_MANIFEST.json"]:
		var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/creator_bundle/reinforcements/"+file))
		check(manifest is Dictionary, "exported source manifest " + file)
		if manifest is Dictionary: outputs.append_array(manifest.outputs)
	check(outputs.size() == 18, "eighteen adopted outputs")
	for output in outputs:
		var texture = art.texture(output.file)
		check(texture != null, "imported image loads " + output.file)
		if texture:
			var image: Image = texture.get_image()
			if image.is_compressed(): image.decompress()
			check(image.get_size() == Vector2i(output.dimensions[0],output.dimensions[1]), "runtime image dimensions " + output.file)
			if output.transparent: check(transparent_border(image), "no clipped silhouette or opaque edge " + output.file)
	var state = root.get_node("GameState")
	root.get_node("SaveData").meta_upgrades = {}
	state.reset_run()
	state.slots[0].unit_data = load("res://resources/heroes/archer.tres")
	var game = load("res://scenes/game/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 4: await process_frame
	game.wave_manager.is_wave_active = false
	var decor = get_nodes_in_group("world_decoration")
	check(not decor.is_empty(), "purchased meadow art exists in the live battlefield")
	var types := {}
	check(decor.all(func(prop): return prop is Sprite2D and prop.z_index < 0 and prop.get_child_count() == 0), "all meadow decoration stays behind actors without collision")
	for prop in decor:
		types[prop.texture.resource_path] = true
	check(types.size() == 9, "all nine decoration roles instantiated")
	check(state.castle_max_hp == 100 and state.castle_hp == 100 and state.gold == 0, "cosmetic expansion preserves starting combat/economy")
	check(game.castle.slots[0].unit_node.sprite.texture == art.texture(art.HERO_ART.archer), "real unit uses purchased hero art")
	print("REINFORCEMENT_ART_SMOKE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
