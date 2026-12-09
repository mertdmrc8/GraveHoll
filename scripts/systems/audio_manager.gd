class_name AudioManager
extends Node

# Professional Multi-Bus Mixer (audio-design & godot-audio skills!):
# Master <- MusicDuck <- Music
# Master <- SFX (AudioStreamRandomizer pitch/vol variation!)
# Master <- UI

var muted: bool = false
var sfx_volume: float = 0.80
var music_volume: float = 0.55

var _streams: Dictionary = {}
var _randomizers: Dictionary = {}
var _music_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _current_music_key: String = ""
var _next_idx: int = 0
var _duck_tween: Tween = null
const POOL_SIZE := 20

const SFX_LIST := [
	"stone_shot", "fire_shot", "boom", "ice_shot", "lightning_zap",
	"ballista_shot", "seismic_slam", "acid_splash", "rune_pulse",
	"build", "upgrade", "coin", "hit", "wave_horn", "card_pick", "base_hit"
]

const UI_KEYS := ["build", "upgrade", "coin", "card_pick"]

const MUSIC_LIST := {
	"menu": "res://assets/music/menu_theme.wav",
	"battle": "res://assets/music/battle_theme.wav",
	"boss": "res://assets/music/boss_theme.wav",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()

	for key in SFX_LIST:
		var path := "res://assets/sfx/%s.wav" % key
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			_streams[key] = st
			var rnd := AudioStreamRandomizer.new()
			rnd.add_stream(-1, st)
			rnd.random_pitch = 1.07
			rnd.random_volume_offset_db = 1.6
			_randomizers[key] = rnd

	for mkey in MUSIC_LIST.keys():
		var mpath: String = MUSIC_LIST[mkey]
		if ResourceLoader.exists(mpath):
			_music_streams[mkey] = load(mpath)

	for _i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.max_polyphony = 3
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_apply_bus_gains()

func _ensure_bus(bus_name: StringName, send_to: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, send_to)
	return idx

func _setup_audio_buses() -> void:
	_ensure_bus(&"MusicDuck", &"Master")
	_ensure_bus(&"Music", &"MusicDuck")
	_ensure_bus(&"SFX", &"Master")
	_ensure_bus(&"UI", &"Master")

	# Safety limiter on Master so summed big explosions never clip past -1 dBTP!
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		lim.threshold_db = -2.0
		AudioServer.add_bus_effect(master_idx, lim)

func _set_bus_slider(bus_name: StringName, slider01: float, scale_mult: float = 1.0) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var g := clampf(slider01, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, muted or g <= 0.005)
	# Squared slider curve (audio-design skill): smooth perceptual volume across full 0..1 travel!
	var lin := maxf(0.0001, g * g * scale_mult)
	AudioServer.set_bus_volume_db(idx, linear_to_db(lin))

func _apply_bus_gains() -> void:
	_set_bus_slider(&"Music", music_volume, 0.45)
	_set_bus_slider(&"SFX", sfx_volume, 1.0)
	_set_bus_slider(&"UI", sfx_volume, 1.0)

func duck_music(dip_db: float = -8.5, hold_sec: float = 0.55) -> void:
	var idx := AudioServer.get_bus_index(&"MusicDuck")
	if idx < 0:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var cur := AudioServer.get_bus_volume_db(idx)
	_duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(idx, db), cur, dip_db, 0.08)
	_duck_tween.tween_interval(hold_sec)
	_duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(idx, db), dip_db, 0.0, 0.42)

func _on_music_finished() -> void:
	if not muted and not _current_music_key.is_empty() and _music_streams.has(_current_music_key):
		_music_player.play()

func play_music(key: String) -> void:
	if key == _current_music_key and _music_player.playing:
		return
	_current_music_key = key
	if not _music_streams.has(key):
		return
	_music_player.stream = _music_streams[key]
	_apply_bus_gains()
	if not muted and music_volume > 0.01:
		_music_player.play()

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_bus_gains()
	if not muted and music_volume > 0.01 and not _current_music_key.is_empty() and not _music_player.playing:
		_music_player.play()
	elif music_volume <= 0.01:
		_music_player.stop()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_bus_gains()

func play(key: String, volume_db: float = -6.0, pitch_jitter: float = 0.08, base_pitch: float = 1.0) -> void:
	if muted or sfx_volume <= 0.01 or not _streams.has(key):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.bus = &"UI" if key in UI_KEYS else &"SFX"
	p.stream = _randomizers[key] if _randomizers.has(key) else _streams[key]
	p.volume_db = volume_db
	p.pitch_scale = clampf(base_pitch + randf_range(-pitch_jitter * 0.5, pitch_jitter * 0.5), 0.5, 2.0)
	p.play()
	if key in ["wave_horn", "base_hit"]:
		duck_music(-7.5, 0.50)

func toggle_mute() -> bool:
	muted = not muted
	_apply_bus_gains()
	if muted:
		_music_player.stop()
	elif not _current_music_key.is_empty() and music_volume > 0.01:
		_music_player.play()
	return muted
