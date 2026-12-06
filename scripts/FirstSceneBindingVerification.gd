extends Node
var failed := false
var checks := 0
func check(ok: bool, label: String) -> void:
 checks += 1
 print("FIRST_WAVE ", label, " ", ok)
 if not ok: failed = true
func run() -> void:
 var state = get_tree().root.get_node("GameState")
 state.reset_run()
 get_tree().change_scene_to_file("res://scenes/game/Game.tscn")
 for i in 8: await get_tree().process_frame
 var castle = get_tree().current_scene.castle
 check(castle.has_method("presentation_state"), "attached state contract")
 if not castle.has_method("presentation_state"):
  get_tree().quit(1)
  return
 check(castle.get_node("Camera2D").zoom.x > 1.0, "camera closer without footprint rule change")
 check(castle.get_node("CollisionShape2D").shape.size == Vector2(80,80), "original collision")
 var before: float = state.castle_hp
 castle.take_damage(7.0, castle.global_position + Vector2(120,0))
 var view: Dictionary = castle.presentation_state()
 check(is_equal_approx(state.castle_hp, before-7), "real damage unchanged")
 check(view.hp == state.castle_hp and view.maximum == state.castle_max_hp, "real hp displayed")
 check(view.hit_direction.dot(Vector2.RIGHT) > 0.99, "right attacker shown right")
 castle.place_unit(0, load("res://resources/facilities/crossbow.tres"))
 var facility = castle.slots[0].unit_node
 check(facility.has_method("presentation_level"), "facility appearance binding")
 if facility.has_method("presentation_level"):
  facility.upgrade()
  check(facility.presentation_level() == facility.facility_level and facility.facility_level == 2, "upgrade appearance follows actual level")
 check(castle.presentation_state().occupied == 1, "slot occupancy actual")
 print("FIRST_WAVE_RESULT checks=",checks," failed=",failed)
 get_tree().quit(1 if failed else 0)
