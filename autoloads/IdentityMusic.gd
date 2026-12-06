extends Node
## One persistent, prerecorded identity theme. SFX and gameplay remain independent.
const THEME_PATH := "res://assets/audio/identity-theme.ogg"
var settings_path := "user://identity_music.cfg"
var _player: AudioStreamPlayer
var _volume := 0.25
var _muted := false

func _ready() -> void:
    if settings_path == "user://identity_music.cfg": settings_path = NpcGuide.profile_path("identity_music.cfg", settings_path)
    process_mode = Node.PROCESS_MODE_ALWAYS
    if not settings_path.is_empty():
        var settings := ConfigFile.new()
        if settings.load(settings_path) == OK:
            _volume = clampf(float(settings.get_value("music", "volume", 0.25)), 0.0, 1.0)
            _muted = bool(settings.get_value("music", "muted", false))
    start_music()

func start_music() -> void:
    if not is_instance_valid(_player):
        var stream := load(THEME_PATH) as AudioStreamOggVorbis
        if stream == null:
            push_warning("Identity theme is unavailable: " + THEME_PATH)
            return
        stream.loop = true
        _player = AudioStreamPlayer.new()
        _player.name = "IdentityTheme"
        _player.stream = stream
        add_child(_player)
        _apply_volume()
    if not _player.playing:
        _player.play()

func set_music_volume(value: float) -> void:
    _volume = clampf(value, 0.0, 1.0)
    _apply_volume()
    _save_settings()

func set_music_muted(value: bool) -> void:
    _muted = value
    _apply_volume()
    _save_settings()

func _apply_volume() -> void:
    if is_instance_valid(_player):
        _player.volume_db = -80.0 if _muted or _volume <= 0.0 else linear_to_db(_volume)

func _save_settings() -> void:
    if settings_path.is_empty():
        return
    var settings := ConfigFile.new()
    settings.set_value("music", "volume", _volume)
    settings.set_value("music", "muted", _muted)
    settings.save(settings_path)

func _notification(what: int) -> void:
    if not is_instance_valid(_player):
        return
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _player.stream_paused = true
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
        _player.stream_paused = false
