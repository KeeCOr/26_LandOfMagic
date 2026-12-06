extends SceneTree
var observations := {"moved":false,"auto_origin":false,"incoming_direction":false,"growth":false,"facility_change":false}
func settle() -> void:
 for i in 8: await process_frame
func _initialize() -> void: call_deferred("run")
func run() -> void:
 change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
 await settle()
 current_scene.play_button.pressed.emit()
 await settle()
 current_scene.stage_grid.get_child(0).pressed.emit()
 await settle()
 var placement = current_scene
 # Ordinary UI choices only: no saved progress, seeded RNG, HP/XP/resource injection.
 placement.unit_list.get_child(0).pressed.emit()
 placement.slot_row.get_child(1).pressed.emit()
 placement.unit_list.get_child(1).pressed.emit()
 placement.slot_row.get_child(2).pressed.emit()
 placement.unit_list.get_child(5).pressed.emit()
 placement.start_button.pressed.emit()
 await settle()
 var game = current_scene
 var start: Vector2 = game.castle.global_position
 Input.action_press("move_right")
 for i in 30: await physics_frame
 Input.action_release("move_right")
 observations.moved = game.castle.global_position.x > start.x+30
 var began := Time.get_ticks_msec()
 while Time.get_ticks_msec()-began < 65000 and not game.run_finished:
  await physics_frame
  # Move into an actual incoming threat until it lands one real hit; no damage injection.
  for action in ["move_left","move_right","move_up","move_down"]: Input.action_release(action)
  if not observations.incoming_direction and not paused:
   var nearest = null
   var distance := INF
   for enemy in game.enemy_container.get_children():
    var d: float = enemy.global_position.distance_to(game.castle.global_position)
    if d < distance:
     nearest = enemy
     distance = d
   if is_instance_valid(nearest):
    var direction: Vector2 = (nearest.global_position-game.castle.global_position).normalized()
    if direction.x < 0: Input.action_press("move_left",-direction.x)
    if direction.x > 0: Input.action_press("move_right",direction.x)
    if direction.y < 0: Input.action_press("move_up",-direction.y)
    if direction.y > 0: Input.action_press("move_down",direction.y)
  for slot in game.castle.slots:
   if is_instance_valid(slot.unit_node) and slot.unit_node.get("attack_origin_time") != null and slot.unit_node.attack_origin_time > 0:
    observations.auto_origin = true
  if game.castle.hit_time > 0 and game.castle.hit_direction.length() > 0.9: observations.incoming_direction = true
  if game.levelup_popup.visible:
   observations.growth = true
   var chosen = game.levelup_popup.choices_container.get_child(0)
   for button in game.levelup_popup.choices_container.get_children():
    if button.choice_data.scene_path.contains("facilities"):
     chosen = button
     break
   var facility_id: String = chosen.choice_data.id
   chosen.pressed.emit()
   await settle()
   for slot in game.castle.slots:
    if slot.unit_data and slot.unit_data.id == facility_id and slot.unit_data.scene_path.contains("facilities"):
     observations.facility_change = is_instance_valid(slot.unit_node)
  if game.wave_intermission.visible: break
 var ok: bool = observations.moved and observations.auto_origin and observations.incoming_direction and observations.growth
 var record := {"passed":ok,"observations":observations,"hp":root.get_node("GameState").castle_hp,"wave":root.get_node("GameState").current_wave,"level":root.get_node("GameState").level,"executable":OS.get_executable_path(),"version":ProjectSettings.get_setting("application/config/version"),"renderer":DisplayServer.get_name(),"scope":"Ordinary menu + placement button signals, actual Input move and autonomous combat; no seed/HP/XP/resources/outcome injection; no human readability certification"}
 var out: String = root.get_node("NpcGuide").private_root
 if not out.is_empty():
  var file := FileAccess.open(out.path_join("first-wave-natural.json"),FileAccess.WRITE)
  file.store_string(JSON.stringify(record))
 print("FIRST_WAVE_NATURAL ",JSON.stringify(record))
 quit(0 if ok else 1)

