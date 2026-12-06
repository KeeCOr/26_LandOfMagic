extends SceneTree
var state: Node
var failures := 0
var checks := 0
func _initialize() -> void:
 var profile := OS.get_environment("LM_NPC_PROFILE")
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--npc-profile="): profile=argument.trim_prefix("--npc-profile=")
 if profile.is_empty() or not profile.is_absolute_path():
  printerr("This fixture requires an explicit absolute private NPC profile.")
  quit(2)
  return
 call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 print("LM_CHECK ", "PASS" if ok else "FAIL", " ", label)
 if not ok: failures += 1
func run() -> void:
 state=root.get_node("GameState")
 state.reset_run()
 state.take_castle_damage(4.0)
 check(is_equal_approx(state.castle_hp,96.0),"original actual damage clamp retained")
 var supported: bool = state.has_method("reset_wave_recap")
 check(supported,"wave observer available")
 var castle_scene: PackedScene = load("res://scenes/game/castle/Castle.tscn")
 var castle=castle_scene.instantiate()
 root.add_child(castle)
 castle.set_physics_process(false)
 state.castle_hp=100.0
 state.current_wave=1
 if supported:
  state.reset_wave_recap()
  castle.take_damage(4.0,castle.global_position+Vector2(100,0))
  castle.take_damage(4.0,castle.global_position+Vector2(-100,0))
  check(state.wave_max_hp_loss==4.0 and state.wave_max_hp_loss_source=="동","equal hit preserves first actual direction")
  castle.take_damage(9.0,castle.global_position+Vector2(0,100))
  check(state.wave_max_hp_loss==9.0 and state.wave_max_hp_loss_source=="남","larger actual single hit replaces observation")
  state.castle_hp=3.0
  state.reset_wave_recap()
  var at_death := {}
  state.castle_died.connect(func():at_death["text"]=state.wave_recap_text(),CONNECT_ONE_SHOT)
  castle.take_damage(99.0,castle.global_position+Vector2(-100,0))
  check(state.castle_hp==0.0 and state.wave_max_hp_loss==3.0 and "HP 감소 3"in at_death.get("text",""),"lethal actual3 before original synchronous death signal")
  state.reset_wave_recap()
  check("확인된 HP 감소 없음"in state.wave_recap_text()and "확인된 공격 시작 없음"in state.wave_recap_text(),"wave boundary no invented facts")
 else:
  check(false,"actual direction observation missing")
  check(false,"lethal before result observation missing")
  check(false,"wave reset observation missing")
 state.castle_hp=100.0
 var data=load("res://resources/heroes/archer.tres")
 castle.place_unit(0,data)
 var unit=castle.slots[0].unit_node
 var choice_scene: PackedScene = load("res://scenes/ui/ChoiceButton.tscn")
 var choice=choice_scene.instantiate()
 root.add_child(choice)
 choice.setup(data)
 await process_frame
 var preview_supported: bool = choice.has_method("_preview_text")
 check(preview_supported,"actual quantitative choice preview available")
 if supported:
  state.record_wave_attack(unit)
  check(state.wave_last_attack.slot==1 and state.wave_last_attack.name==data.display_name and state.wave_last_attack.count==1,"actual mounted unit slot and attack-start observation")
  castle.swap_units(0,2)
  state.record_wave_attack(unit)
  check(state.wave_last_attack.slot==3 and state.wave_last_attack.count==2,"swap observes current slot, same unit count")
 if preview_supported:
  var before: float=unit.get_damage()
  var level_before: int=unit.hero_level
  var text: String=choice._preview_text()
  check(unit.hero_level==level_before and unit.get_damage()==before,"preview has no upgrade or damage mutation")
  unit.upgrade()
  check(text.contains(String.num(snappedf(before,0.1)))and text.contains(String.num(snappedf(unit.get_damage(),0.1))),"displayed prediction equals real upgrade result in actual formation")
  castle.place_unit(0,load("res://resources/facilities/mana_orb.tres"))
  var orb=castle.slots[0].unit_node
  choice.setup(orb.unit_data)
  check("+10% → +20%"in choice._preview_text(),"passive own additive10percent contribution, no invented activation")
  orb.facility_level=orb.unit_data.max_level
  choice.setup(orb.unit_data)
  check("수치 변화 없음"in choice._preview_text(),"capped facility preview cannot promise extra power")
  check(not(choice.desc_label.text.contains("→ %d"%(orb.facility_level+1))),"capped facility headline cannot promise next level")
  castle.place_unit(1,orb.unit_data)
  choice.setup(orb.unit_data)
  check("Lv.1 → 2"in choice.desc_label.text and "+10% → +20%"in choice._preview_text(),"caption and numerical preview select same first eligible real instance")
 else:check(false,"real upgrade quantitative evidence missing")
 if supported:
  root.size=Vector2i(960,540)
  var result=load("res://scenes/ui/ResultScreen.tscn").instantiate()
  root.add_child(result)
  result.show_defeat(1,1)
  await process_frame
  await process_frame
  check(result.recap_label.text==state.wave_recap_text(),"actual defeat panel reads same wave facts")
  check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(result.recap_label.get_global_rect()),"960 result recap logical geometry fits")
  result.queue_free()
  paused=false
 if supported and preview_supported:
  for kind in ["archer","mage","knight","priest","alchemist","crossbow","catapult","spike_fence","healing_fountain"]:
   var family: String = "heroes" if kind in ["archer","mage","knight","priest","alchemist"] else "facilities"
   var role_data=load("res://resources/%s/%s.tres"%[family,kind])
   castle.place_unit(0,role_data)
   var actor=castle.slots[0].unit_node
   choice.setup(role_data)
   var current: float=actor.get_damage()
   var hp_before: float=state.castle_hp
   var gold_before: int=state.gold
   var statement: String=choice._preview_text()
   check(state.castle_hp==hp_before and state.gold==gold_before,"preview read-only actual role "+kind)
   actor.upgrade()
   var after: float=actor.get_damage()
   var first: String=str(int(current)) if kind=="alchemist" else String.num(snappedf(current,0.1))
   var next: String=str(int(after)) if kind=="alchemist" else String.num(snappedf(after,0.1))
   check(first in statement and next in statement,"prediction matches actual upgraded role "+kind)
  var popup=load("res://scenes/ui/LevelUpPopup.tscn").instantiate()
  root.add_child(popup)
  popup.show_choices([load("res://resources/heroes/archer.tres"),load("res://resources/facilities/healing_fountain.tres"),load("res://resources/facilities/mana_orb.tres")])
  await process_frame
  await process_frame
  for button in popup.choices_container.get_children():
   print("CARD_BOUNDS ",button.choice_data.id," button=",button.get_global_rect()," desc=",button.desc_label.get_global_rect()," min=",button.desc_label.get_combined_minimum_size())
   check(button.get_global_rect().encloses(button.desc_label.get_global_rect()),"actual three-card960 preview is inside its button "+button.choice_data.id)
  popup.choices_container.get_child(0).pressed.emit()
  check(not paused and not popup.visible,"existing growth selection closes and resumes")
  popup.queue_free()
  state.slots=[]
  state.slot_count=7
  for index in 7:state.slots.append({"unit_data":null,"unit_node":null})
  var large_castle=castle_scene.instantiate()
  root.add_child(large_castle)
  large_castle.set_physics_process(false)
  large_castle.place_unit(0,data)
  var inter=load("res://scenes/ui/WaveIntermission.tscn").instantiate()
  root.add_child(inter)
  state.current_wave=2
  state.reset_wave_recap()
  state.record_wave_attack(large_castle.slots[0].unit_node)
  inter.show_intermission(2,large_castle)
  await process_frame
  await process_frame
  check(inter.slot_list.get_child_count()==7 and paused,"actual seven-slot intermission")
  check(inter.time_remaining<=15.0 and inter.time_remaining>14.0,"original15second countdown unchanged")
  check(inter.recap_label.text==state.wave_recap_text()and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(inter.recap_label.get_global_rect()),"seven-slot960 recap content and geometry")
  inter.slot_list.get_child(0).pressed.emit()
  inter.slot_list.get_child(6).pressed.emit()
  check(large_castle.slots[6].unit_data==data and large_castle.slots[0].is_empty(),"ordinary intermission buttons swap first and seventh slot")
  inter.ready_button.pressed.emit()
  check(not paused and not inter.visible,"original ready button resumes")
  inter.queue_free()
  large_castle.queue_free()
 print("PERSONA_LM ",JSON.stringify({"checks":checks,"failures":failures,"scope":"actual engine fixture; explicit state/unit cases, not natural gameplay"}))
 choice.queue_free()
 castle.queue_free()
 await process_frame
 quit(1 if failures>0 else 0)
