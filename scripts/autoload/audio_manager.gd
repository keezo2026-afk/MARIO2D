extends Node
## AudioManager: music streaming + pooled SFX playback.
## Autoloaded singleton.

const MUSIC := {
	&"menu": "res://assets/audio/music/menu.wav",
	&"level1": "res://assets/audio/music/level1_grass.wav",
	&"level2": "res://assets/audio/music/level2_cave.wav",
	&"level3": "res://assets/audio/music/level3_foundry.wav",
	&"level4": "res://assets/audio/music/level4_keep.wav",
	&"boss": "res://assets/audio/music/boss.wav",
	&"win": "res://assets/audio/music/win.wav",
}

const SFX := {
	&"jump": "res://assets/audio/sfx/jump.wav",
	&"land": "res://assets/audio/sfx/land.wav",
	&"gem": "res://assets/audio/sfx/gem.wav",
	&"heart": "res://assets/audio/sfx/heart.wav",
	&"stomp": "res://assets/audio/sfx/stomp.wav",
	&"enemy_die": "res://assets/audio/sfx/enemy_die.wav",
	&"hurt": "res://assets/audio/sfx/hurt.wav",
	&"checkpoint": "res://assets/audio/sfx/checkpoint.wav",
	&"fireball": "res://assets/audio/sfx/fireball.wav",
	&"explode": "res://assets/audio/sfx/explode.wav",
	&"boss_roar": "res://assets/audio/sfx/boss_roar.wav",
	&"click": "res://assets/audio/sfx/click.wav",
	&"level_complete": "res://assets/audio/sfx/level_complete.wav",
	&"door": "res://assets/audio/sfx/door.wav",
	&"death": "res://assets/audio/sfx/death.wav",
	&"crusher": "res://assets/audio/sfx/crusher.wav",
	&"splash": "res://assets/audio/sfx/splash.wav",
	&"win": "res://assets/audio/sfx/win.wav",
}

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const SFX_POOL_SIZE := 12

var music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _stream_cache := {}

var current_track: StringName = &""


func _ready() -> void:
	_setup_buses()
	music_player = AudioStreamPlayer.new()
	music_player.bus = MUSIC_BUS
	add_child(music_player)
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_sfx_pool.append(p)


func _setup_buses() -> void:
	if not AudioServer.get_bus_index(MUSIC_BUS) >= 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, MUSIC_BUS)
	if not AudioServer.get_bus_index(SFX_BUS) >= 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, SFX_BUS)


func apply_volumes() -> void:
	var music_bus := AudioServer.get_bus_index(MUSIC_BUS)
	var sfx_bus := AudioServer.get_bus_index(SFX_BUS)
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(GameManager.music_volume))
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(GameManager.sfx_volume))


func play_music(track: StringName, force: bool = false) -> void:
	if track == current_track and not force:
		return
	if not MUSIC.has(track):
		return
	current_track = track
	var stream := _get_stream(MUSIC[track])
	if stream:
		music_player.stream = stream
		music_player.play()


func stop_music() -> void:
	current_track = &""
	music_player.stop()


func play_sfx(sfx: StringName, pitch: float = 1.0) -> void:
	if not SFX.has(sfx):
		return
	var stream := _get_stream(SFX[sfx])
	if not stream:
		return
	var p := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.play()


func _get_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	if not ResourceLoader.exists(path):
		push_warning("Missing audio asset: " + path)
		return null
	var s: AudioStream = load(path)
	_stream_cache[path] = s
	return s
