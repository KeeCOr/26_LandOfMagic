extends SceneTree
func _initialize():
 call_deferred("run")
func run():
 var clip=load("res://assets/audio/feedback/hit.wav")
 assert(clip != null and clip.get_length() > .1)
 var voice=AudioStreamPlayer.new()
 root.add_child(voice)
 voice.stream=clip
 voice.play()
 assert(voice.playing)
 print("PILOT_PASS: imported hit.wav decoded and runtime voice started with Dummy audio")
 voice.stop()
 voice.queue_free()
 await process_frame
 quit(0)
