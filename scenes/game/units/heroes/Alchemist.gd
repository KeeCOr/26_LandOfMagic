# scenes/game/units/heroes/Alchemist.gd
class_name Alchemist
extends Hero

func _physics_process(delta: float) -> void:
	if not unit_data:
		return
	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = 1.0 / (unit_data.attack_speed * get_mana_multiplier() * get_formation_multiplier("speed"))
		GameState.gold += int(get_damage())
