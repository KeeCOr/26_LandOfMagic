extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void:
 if OS.get_environment("LM_NPC_PROFILE").is_empty():
  quit(2)
  return
 call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 print("LM_PRESENT_CHECK ","PASS" if ok else "FAIL"," ",label)
 if not ok: failures += 1
func remaining(slot: Node) -> float:
 var value = slot.get("reassignment_remaining")
 return 0.0 if value == null else float(value)
func run() -> void:
 var state = root.get_node("GameState")
 var feedback = root.get_node("Feedback")
 var castle_scene: PackedScene = load("res://scenes/game/castle/Castle.tscn")
 for count in [3,7]:
  state.reset_run()
  state.slot_count=count
  state.slots=[]
  for index in count:state.slots.append({"unit_data":null,"unit_node":null})
  var castle = castle_scene.instantiate()
  root.add_child(castle)
  castle.set_physics_process(false)
  var position_before: Vector2=castle.global_position
  var hp_before: float=state.castle_hp
  castle.swap_units(0,count-1)
  check(remaining(castle.slots[0])==0.0 and remaining(castle.slots[count-1])==0.0,"empty-empty swap has no invented reassignment %d"%count)
  castle.place_unit(0,load("res://resources/heroes/archer.tres"))
  castle.place_unit(1,load("res://resources/heroes/mage.tres"))
  var moved=castle.slots[0].unit_node
  var unchanged=castle.slots[1].unit_node
  var level_before: int=moved.hero_level
  castle.swap_units(0,0)
  castle.swap_units(-1,1)
  check(remaining(castle.slots[0])==0.0 and remaining(castle.slots[1])==0.0,"same or invalid slot has no reassignment %d"%count)
  var inter=load("res://scenes/ui/WaveIntermission.tscn").instantiate()
  root.add_child(inter)
  inter.show_intermission(1,castle)
  await process_frame
  inter.slot_list.get_child(0).pressed.emit()
  inter.slot_list.get_child(count-1).pressed.emit()
  check(castle.slots[count-1].unit_node==moved and castle.slots[0].unit_node==null and state.slots[count-1].unit_node==moved,"ordinary intermission buttons preserve actual instance swap %d"%count)
  check(remaining(castle.slots[0])>0.0 and remaining(castle.slots[count-1])>0.0,"actual changed slots need a bounded reassignment cue %d"%count)
  check(remaining(castle.slots[1])==0.0 and castle.slots[1].unit_node==unchanged,"unchanged slot remains quiet %d"%count)
  var held: float=remaining(castle.slots[count-1])
  var time_before: float=inter.time_remaining
  await create_timer(.12,true).timeout
  check(is_equal_approx(remaining(castle.slots[count-1]),held),"paused world retains cue until resume %d"%count)
  check(inter.time_remaining<time_before and inter.AUTO_START_TIME==15.0,"existing15second intermission still advances %d"%count)
  inter.ready_button.pressed.emit()
  await process_frame
  check(not paused and not inter.visible,"ordinary ready resumes %d"%count)
  await create_timer(.8,true).timeout
  check(remaining(castle.slots[0])==0.0 and remaining(castle.slots[count-1])==0.0,"reassignment cue expires after resume %d"%count)
  check(castle.global_position==position_before and state.castle_hp==hp_before and moved.hero_level==level_before,"cue preserves movement HP and real unit level %d"%count)
  feedback.set_reduced(true)
  castle.swap_units(0,count-1)
  check(remaining(castle.slots[0])==0.0 and remaining(castle.slots[count-1])==0.0,"reduced effects suppress reassignment %d"%count)
  feedback.set_reduced(false)
  castle.place_unit(0,load("res://resources/heroes/archer.tres"))
  castle.place_unit(1,load("res://resources/heroes/archer.tres"))
  var first=castle.slots[0].unit_node
  var second=castle.slots[1].unit_node
  castle.swap_units(0,1)
  check(castle.slots[0].unit_node==second and castle.slots[1].unit_node==first and remaining(castle.slots[0])>0.0 and remaining(castle.slots[1])>0.0,"different same-type instances still visibly move %d"%count)
  feedback.set_reduced(true)
  await process_frame
  # SceneTree.process_frame precedes node _process; allow one actual node update.
  await process_frame
  check(remaining(castle.slots[0])==0.0 and remaining(castle.slots[1])==0.0,"enabling reduced effects clears active cue %d"%count)
  feedback.set_reduced(false)
  inter.queue_free()
  castle.queue_free()
  await process_frame
 print("PRESENTATION_LM ",JSON.stringify({"checks":checks,"failures":failures,"scope":"Actual engine fixtures, no natural full-campaign or human visual claim"}))
 quit(0 if failures==0 else 1)
