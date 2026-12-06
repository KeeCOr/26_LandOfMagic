extends Node
var growth_previews: Array[Dictionary] = []
var observations := {"moved":false,"auto_origin":false,"incoming_direction":false,"growth":false,"facility_change":false}
func settle() -> void:
 for i in 8: await get_tree().process_frame
func run() -> void:
 get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
 await settle()
 get_tree().current_scene.play_button.pressed.emit()
 await settle()
 get_tree().current_scene.stage_grid.get_child(0).pressed.emit()
 await settle()
 var placement = get_tree().current_scene
 # Ordinary UI choices only: no saved progress, seeded RNG, HP/XP/resource injection.
 placement.unit_list.get_child(0).pressed.emit()
 placement.slot_row.get_child(1).pressed.emit()
 placement.unit_list.get_child(1).pressed.emit()
 placement.slot_row.get_child(2).pressed.emit()
 placement.unit_list.get_child(5).pressed.emit()
 placement.start_button.pressed.emit()
 await settle()
 var game = get_tree().current_scene
 var start: Vector2 = game.castle.global_position
 Input.action_press("move_right")
 for i in 30: await get_tree().physics_frame
 Input.action_release("move_right")
 observations.moved = game.castle.global_position.x > start.x+30
 var began := Time.get_ticks_msec()
 while Time.get_ticks_msec()-began < 110000 and not game.run_finished:
  await get_tree().physics_frame
  # Move into an actual incoming threat until it lands one real hit; no damage injection.
  for action in ["move_left","move_right","move_up","move_down"]: Input.action_release(action)
  if not observations.incoming_direction and not get_tree().paused:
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
   growth_previews.append({"id":chosen.choice_data.id,"text":chosen.desc_label.text})
   var facility_id: String = chosen.choice_data.id
   chosen.pressed.emit()
   await settle()
   for slot in game.castle.slots:
    if slot.unit_data and slot.unit_data.id == facility_id and slot.unit_data.scene_path.contains("facilities"):
     observations.facility_change = is_instance_valid(slot.unit_node)
  if game.wave_intermission.visible: break
 var state = get_tree().root.get_node("GameState")
 var recap: String = state.wave_recap_text()
 var shown := ""
 if game.wave_intermission.visible: shown = game.wave_intermission.recap_label.text
 elif game.result_screen.visible: shown = game.result_screen.recap_label.text
 var recap_ok: bool = shown == recap and not shown.is_empty() and state.wave_max_hp_loss > 0.0 and not state.wave_last_attack.is_empty() and not growth_previews.is_empty()
 var wave_snapshot := {"passed":recap_ok,"text":recap,"shown":shown,"maxLoss":state.wave_max_hp_loss,"direction":state.wave_max_hp_loss_source,"lastAttack":state.wave_last_attack.duplicate(true),"growthPreviews":growth_previews.duplicate(true)}
 var reassignment := {"passed":false}
 if game.wave_intermission.visible:
  var inter = game.wave_intermission
  var last: int = game.castle.slots.size()-1
  var left = game.castle.slots[0].unit_node
  var right = game.castle.slots[last].unit_node
  var time_before: float = inter.time_remaining
  inter.slot_list.get_child(0).pressed.emit()
  inter.slot_list.get_child(last).pressed.emit()
  var actual_swap: bool = game.castle.slots[0].unit_node==right and game.castle.slots[last].unit_node==left
  var initial := [game.castle.slots[0].reassignment_remaining,game.castle.slots[last].reassignment_remaining]
  var quiet_other := true
  for index in range(1,last):
   if game.castle.slots[index].reassignment_remaining>0.0:quiet_other=false
  await get_tree().create_timer(.12,true).timeout
  var paused_held: bool = get_tree().paused and is_equal_approx(initial[0],game.castle.slots[0].reassignment_remaining) and is_equal_approx(initial[1],game.castle.slots[last].reassignment_remaining)
  var ordinary_timer: bool = inter.time_remaining<time_before and inter.AUTO_START_TIME==15.0
  inter.ready_button.pressed.emit()
  await get_tree().create_timer(.1,true).timeout
  var active := [game.castle.slots[0].reassignment_remaining,game.castle.slots[last].reassignment_remaining]
  var resumed: bool = not get_tree().paused and active[0]>0.0 and active[1]>0.0 and active[0]<initial[0] and active[1]<initial[1]
  await get_tree().create_timer(.75,true).timeout
  var expired: bool = game.castle.slots[0].reassignment_remaining==0.0 and game.castle.slots[last].reassignment_remaining==0.0
  reassignment={"passed":actual_swap and initial[0]>0.0 and initial[1]>0.0 and quiet_other and paused_held and ordinary_timer and resumed and expired,"actualSwap":actual_swap,"changedSlots":[1,last+1],"initial":initial,"quietOther":quiet_other,"pausedHeld":paused_held,"ordinary15SecondTimer":ordinary_timer,"resumed":resumed,"activeAfterReady":active,"expired":expired}
 var ok: bool = observations.moved and observations.auto_origin and observations.incoming_direction and observations.growth and recap_ok and reassignment.passed
 var record := {"passed":ok,"reassignment":reassignment,"wave_recap":wave_snapshot,"observations":observations,"hp":get_tree().root.get_node("GameState").castle_hp,"wave":get_tree().root.get_node("GameState").current_wave,"level":get_tree().root.get_node("GameState").level,"executable":OS.get_executable_path(),"version":ProjectSettings.get_setting("application/config/version"),"renderer":DisplayServer.get_name(),"scope":"Ordinary menu + placement button signals, actual Input move and autonomous combat; no seed/HP/XP/resources/outcome injection; no human readability certification"}
 var out: String = get_tree().root.get_node("NpcGuide").private_root
 if not out.is_empty():
  var file := FileAccess.open(out.path_join("first-wave-natural.json"),FileAccess.WRITE)
  file.store_string(JSON.stringify(record))
 print("FIRST_WAVE_NATURAL ",JSON.stringify(record))
 get_tree().quit(0 if ok else 1)

