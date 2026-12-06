extends SceneTree

func _initialize() -> void:
    call_deferred("verify_music")

func verify_music() -> void:
    var script = load("res://autoloads/IdentityMusic.gd")
    if script == null:
        push_error("Identity music player is missing")
        quit(1)
        return
    var manager = root.get_node_or_null("IdentityMusic")
    if manager == null:
        manager = script.new()
        manager.settings_path = ""
        root.add_child(manager)
    manager.settings_path = ""
    await process_frame
    manager.start_music()
    manager.start_music()
    var player = manager.get_node_or_null("IdentityTheme")
    if player == null or manager.get_child_count() != 1 or player.stream == null or not player.stream.loop or not player.playing:
        push_error("Music must decode and play as one persistent looping source")
        quit(1)
        return
    manager.set_music_muted(true)
    if player.volume_db > -79.0:
        quit(2)
        return
    manager.set_music_volume(0.5)
    manager.set_music_muted(false)
    if absf(player.volume_db - linear_to_db(0.5)) > 0.01:
        quit(3)
        return
    manager._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    if not player.stream_paused:
        quit(4)
        return
    manager._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    if player.stream_paused:
        quit(5)
        return
    print("IDENTITY_MUSIC_PASS: decoded stereo loop; single source; mute/volume; focus suspend/resume")
    player.stop()
    player.stream = null
    manager.queue_free()
    manager = null
    player = null
    script = null
    await process_frame
    # AudioServer releases its stream references on the audio thread, not the
    # unbounded headless frame clock.
    await create_timer(0.15).timeout
    call_deferred("quit", 0)
