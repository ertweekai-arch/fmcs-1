extends Node
## Autoload "GameAudio": audio buses, procedural sound playback and music.

const BUSES := ["Music", "SFX", "UI", "Ambient"]
const BUS_BY_STREAM := {
	"ui_click": "UI", "ui_hover": "UI", "ui_back": "UI",
	"music_menu": "Music", "victory": "Music", "defeat": "Music",
	"ambient_wind": "Ambient", "ambient_warehouse": "Ambient", "ambient_city": "Ambient",
}

var _ui_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _current_music := ""
var _current_ambient := ""
var _pool: Array[AudioStreamPlayer] = []
const POOL_SIZE := 12


func _ready() -> void:
	_create_buses()
	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "UI"
	add_child(_ui_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = "Ambient"
	add_child(_ambient_player)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)


func _create_buses() -> void:
	for bus_name in BUSES:
		var found := -1
		for i in AudioServer.bus_count:
			if AudioServer.get_bus_name(i) == bus_name:
				found = i
		if found == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func apply_volumes() -> void:
	_set_bus("Master", Settings.audio.get("master", 0.9))
	_set_bus("Music", Settings.audio.get("music", 0.7))
	_set_bus("SFX", Settings.audio.get("sfx", 0.9))
	_set_bus("Ambient", Settings.audio.get("ambient", 0.7))
	_set_bus("UI", Settings.audio.get("ui", 0.8))


func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


# ------------------------------------------------------------------ playback

func play_ui(sound: String) -> void:
	if _ui_player == null:
		return
	_ui_player.stream = ProceduralSounds.make(sound)
	_ui_player.pitch_scale = randf_range(0.97, 1.03)
	_ui_player.play()


func play_sfx(sound: String, at: Node3D = null, volume_db := 0.0) -> void:
	var stream := ProceduralSounds.make(sound)
	if at != null and at is Node3D:
		var p3d := AudioStreamPlayer3D.new()
		p3d.stream = stream
		p3d.bus = "SFX"
		p3d.volume_db = volume_db
		p3d.max_distance = 60.0
		p3d.unit_size = 6.0
		at.add_child(p3d)
		p3d.pitch_scale = randf_range(0.92, 1.08)
		p3d.play()
		p3d.finished.connect(p3d.queue_free)
		return
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = randf_range(0.94, 1.06)
			p.volume_db = volume_db
			p.play()
			return
	_pool[0].stream = stream
	_pool[0].play()


func footstep(surface: String, at: Node3D) -> void:
	play_sfx("footstep_%s" % surface, at, -6.0)


func play_music(track: String) -> void:
	if _current_music == track and _music_player.playing:
		return
	_current_music = track
	_music_player.stream = ProceduralSounds.make(track)
	_music_player.play()


func stop_music() -> void:
	_current_music = ""
	if _music_player:
		_music_player.stop()


func play_ambient(track: String) -> void:
	if _current_ambient == track and _ambient_player.playing:
		return
	_current_ambient = track
	_ambient_player.stream = ProceduralSounds.make(track)
	_ambient_player.play()


func stop_ambient() -> void:
	_current_ambient = ""
	if _ambient_player:
		_ambient_player.stop()
