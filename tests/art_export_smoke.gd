extends SceneTree

func _initialize() -> void:
	var art = load("res://scripts/ArtLibrary.gd")
	var texture = art.texture(art.ENVIRONMENT_ART.battlefield)
	if texture == null:
		push_error("ART_EXPORT_SMOKE: menu backdrop missing")
		quit(1)
		return
	var scaled = art.texture(art.ENVIRONMENT_ART.battlefield, 0.5)
	if scaled == null or scaled.get_width() != maxi(1, roundi(texture.get_width() * 0.5)):
		push_error("ART_EXPORT_SMOKE: scaled imported art failed")
		quit(1)
		return
	print("ART_EXPORT_SMOKE: imported menu art and scaled art pass")
	quit(0)
