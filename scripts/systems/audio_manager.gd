class_name AudioManager
extends Node

# ==============================================================================
# GRAVEHOLL STUDIO AUDIO ENGINE (Per team-audio Sound Bible & godot-audio skill)
# - Multi-Bus Mix Hierarchy: Master (Limiter -1dBTP) <- MusicDuck <- Music
#                            Master <- SFX (Compressor + Subtle Stone Hall Reverb)
#                            Master <- UI
# - 3-Variant Round-Robin Pools (RANDOM_NO_REPEATS) on all frequent combat/UI SFX
# - Per-Key Cooldowns (anti-spam / anti-phasing under heavy 12-tower waves)
# - Smooth 1.2s Dual-Player Crossfade between Menu, Battle, and Boss themes!
# ==============================================================================

var muted: bool = false
var sfx_volume: float = 0.80
var music_volume: float = 0.55

var _streams: Dictionary = {}
var _randomizers: Dictionary = {}
var _music_streams: Dictionary = {}
var _ambient_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _active_music_idx: int = 0
var _current_music_key: String = ""
var _current_ambient_key: String = ""
var _next_idx: int = 0
var _duck_tween: Tween = null
var _xfade_tween: Tween = null
var _amb_tween: Tween = null
var _last_play_ms: Dictionary = {}

const POOL_SIZE := 24

const SFX_LIST := [
	"stone_shot", "fire_shot", "boom", "ice_shot", "lightning_zap",
	"ballista_shot", "seismic_slam", "acid_splash", "rune_pulse",
	"build", "upgrade", "coin", "hit", "wave_horn", "card_pick", "base_hit",
	"victory_fanfare", "defeat_dirge", "boss_roar", "hybrid_proc", "undead_revive"
]

const UI_KEYS := ["build", "upgrade", "coin", "card_pick", "victory_fanfare", "defeat_dirge"]

# Per-key minimum cooldown (ms) to prevent machine-gun buzzing & phase clipping
const KEY_COOLDOWN_MS: Dictionary = {
	"stone_shot": 70,
	"fire_shot": 85,
	"ice_shot": 80,
	"lightning_zap": 85,
	"ballista_shot": 75,
	"acid_splash": 85,
	"boom": 95,
	"seismic_slam": 110,
	"hit": 65,
	"coin": 50,
	"rune_pulse": 120,
	"hybrid_proc": 160,
	"undead_revive": 140,
}

const MUSIC_LIST := {
	"menu": "res://assets/music/menu_theme.wav",
	"battle": "res://assets/music/battle_theme.wav",
	"boss": "res://assets/music/boss_theme.wav",
}

const AMBIENT_LIST := {
	"valley": "res://assets/music/ambient_valley.wav",
	"volcano": "res://assets/music/ambient_volcano.wav",
	"glacier": "res://assets/music/ambient_glacier.wav",
	"swamp": "res://assets/music/ambient_swamp.wav",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("audio_mgr")
	_setup_audio_buses()

	for key in SFX_LIST:
		var rnd := AudioStreamRandomizer.new()
		rnd.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		rnd.random_pitch = 1.05
		rnd.random_volume_offset_db = 1.2
		var loaded_variants := 0
		for vi in [1, 2, 3]:
			var vpath := "res://assets/sfx/%s_0%d.wav" % [key, vi]
			if ResourceLoader.exists(vpath):
				var vst: AudioStream = load(vpath)
				rnd.add_stream(-1, vst)
				if loaded_variants == 0:
					_streams[key] = vst
				loaded_variants += 1
		if loaded_variants == 0:
			var path := "res://assets/sfx/%s.wav" % key
			if ResourceLoader.exists(path):
				var st: AudioStream = load(path)
				_streams[key] = st
				rnd.add_stream(-1, st)
				loaded_variants = 1
		if loaded_variants > 0:
			_randomizers[key] = rnd

	for mkey in MUSIC_LIST.keys():
		var mpath: String = MUSIC_LIST[mkey]
		if ResourceLoader.exists(mpath):
			_music_streams[mkey] = load(mpath)

	for akey in AMBIENT_LIST.keys():
		var apath: String = AMBIENT_LIST[akey]
		if ResourceLoader.exists(apath):
			_ambient_streams[akey] = load(apath)

	for _i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.max_polyphony = 2
		add_child(p)
		_players.append(p)

	_music_a = AudioStreamPlayer.new()
	_music_a.bus = &"Music"
	_music_a.finished.connect(func(): _on_music_finished(0))
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.bus = &"Music"
	_music_b.finished.connect(func(): _on_music_finished(1))
	add_child(_music_b)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = &"Ambient"
	_ambient_player.finished.connect(_on_ambient_finished)
	add_child(_ambient_player)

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
	_ensure_bus(&"Ambient", &"Master")
	var sfx_idx := _ensure_bus(&"SFX", &"Master")
	_ensure_bus(&"UI", &"Master")

	# Master true-peak limiter (-1 dBTP)
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		lim.threshold_db = -2.0
		AudioServer.add_bus_effect(master_idx, lim)

	# SFX Bus: gentle glue compressor + subtle warm stone-hall reverb
	if sfx_idx >= 0 and AudioServer.get_bus_effect_count(sfx_idx) == 0:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -10.0
		comp.ratio = 3.0
		comp.attack_us = 12000.0
		comp.release_ms = 140.0
		AudioServer.add_bus_effect(sfx_idx, comp)

		var rev := AudioEffectReverb.new()
		rev.room_size = 0.34
		rev.damping = 0.68
		rev.spread = 0.75
		rev.wet = 0.11
		rev.dry = 0.94
		AudioServer.add_bus_effect(sfx_idx, rev)

func _set_bus_slider(bus_name: StringName, slider01: float, scale_mult: float = 1.0) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var g := clampf(slider01, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, muted or g <= 0.005)
	var lin := maxf(0.0001, g * g * scale_mult)
	AudioServer.set_bus_volume_db(idx, linear_to_db(lin))

func _apply_bus_gains() -> void:
	_set_bus_slider(&"Music", music_volume, 0.52)
	_set_bus_slider(&"Ambient", sfx_volume, 0.22)
	_set_bus_slider(&"SFX", sfx_volume, 1.0)
	_set_bus_slider(&"UI", sfx_volume, 1.0)

func duck_music(dip_db: float = -7.0, hold_sec: float = 0.50) -> void:
	var idx := AudioServer.get_bus_index(&"MusicDuck")
	if idx < 0:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var cur := AudioServer.get_bus_volume_db(idx)
	_duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(idx, db), cur, dip_db, 0.08)
	_duck_tween.tween_interval(hold_sec)
	_duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(idx, db), dip_db, 0.0, 0.45)

func _active_music_player() -> AudioStreamPlayer:
	return _music_a if _active_music_idx == 0 else _music_b

func _inactive_music_player() -> AudioStreamPlayer:
	return _music_b if _active_music_idx == 0 else _music_a

func _on_music_finished(idx: int) -> void:
	if idx != _active_music_idx:
		return
	if not muted and music_volume > 0.01 and not _current_music_key.is_empty() and _music_streams.has(_current_music_key):
		_active_music_player().play()

func play_music(key: String) -> void:
	var cur_p := _active_music_player()
	if key == _current_music_key and cur_p.playing:
		return
	_current_music_key = key
	if not _music_streams.has(key):
		return
	_apply_bus_gains()
	if muted or music_volume <= 0.01:
		cur_p.stream = _music_streams[key]
		return

	# Smooth 1.2s dual-player crossfade!
	if not cur_p.playing:
		cur_p.stream = _music_streams[key]
		cur_p.volume_db = 0.0
		cur_p.play()
		return

	var next_p := _inactive_music_player()
	next_p.stream = _music_streams[key]
	next_p.volume_db = -36.0
	next_p.play()
	_active_music_idx = 1 - _active_music_idx

	if _xfade_tween != null and _xfade_tween.is_valid():
		_xfade_tween.kill()
	_xfade_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_xfade_tween.tween_property(next_p, "volume_db", 0.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_xfade_tween.tween_property(cur_p, "volume_db", -38.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_xfade_tween.chain().tween_callback(cur_p.stop)

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_bus_gains()
	var cur_p := _active_music_player()
	if not muted and music_volume > 0.01 and not _current_music_key.is_empty() and not cur_p.playing:
		if _music_streams.has(_current_music_key):
			cur_p.stream = _music_streams[_current_music_key]
			cur_p.volume_db = 0.0
			cur_p.play()
	elif music_volume <= 0.01:
		_music_a.stop()
		_music_b.stop()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_bus_gains()

func play(key: String, volume_db: float = -6.0, pitch_jitter: float = 0.06, base_pitch: float = 1.0) -> void:
	if muted or sfx_volume <= 0.01 or not _streams.has(key):
		return
	# Anti-spam cooldown gate (Sound Bible concurrency rule!)
	var cd_ms: int = int(KEY_COOLDOWN_MS.get(key, 0))
	if cd_ms > 0:
		var now_ms := Time.get_ticks_msec()
		var last_ms: int = int(_last_play_ms.get(key, -9999))
		if now_ms - last_ms < cd_ms:
			return
		_last_play_ms[key] = now_ms

	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.bus = &"UI" if key in UI_KEYS else &"SFX"
	p.stream = _randomizers[key] if _randomizers.has(key) else _streams[key]
	p.volume_db = volume_db
	p.pitch_scale = clampf(base_pitch + randf_range(-pitch_jitter * 0.5, pitch_jitter * 0.5), 0.55, 1.95)
	p.play()
	if key in ["wave_horn", "base_hit"]:
		duck_music(-7.0, 0.50)

func play_jingle(won: bool) -> void:
	# E9: Softly dip active battle music and play Victory Fanfare or Defeat Dirge!
	duck_music(-18.0, 2.8)
	play("victory_fanfare" if won else "defeat_dirge", -3.0, 0.0, 1.0)

func play_boss_entrance() -> void:
	duck_music(-9.0, 1.15)
	play("boss_roar", -3.5, 0.03, 1.0)

func _on_ambient_finished() -> void:
	if not muted and sfx_volume > 0.01 and not _current_ambient_key.is_empty() and _ambient_streams.has(_current_ambient_key):
		_ambient_player.play()

func play_ambient(biome_key: String) -> void:
	if biome_key == _current_ambient_key and (_ambient_player.playing or biome_key.is_empty()):
		return
	_current_ambient_key = biome_key
	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	if biome_key.is_empty() or not _ambient_streams.has(biome_key) or muted or sfx_volume <= 0.01:
		if _ambient_player != null and _ambient_player.playing:
			_ambient_player.stop()
		return
	_ambient_player.stream = _ambient_streams[biome_key]
	_ambient_player.volume_db = -30.0
	_ambient_player.play()
	_amb_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_amb_tween.tween_property(_ambient_player, "volume_db", 0.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func toggle_mute() -> bool:
	muted = not muted
	_apply_bus_gains()
	if muted:
		_music_a.stop()
		_music_b.stop()
		if _ambient_player != null:
			_ambient_player.stop()
	else:
		if not _current_music_key.is_empty() and music_volume > 0.01 and _music_streams.has(_current_music_key):
			var cur_p := _active_music_player()
			cur_p.stream = _music_streams[_current_music_key]
			cur_p.volume_db = 0.0
			cur_p.play()
		if not _current_ambient_key.is_empty() and sfx_volume > 0.01 and _ambient_streams.has(_current_ambient_key):
			_ambient_player.stream = _ambient_streams[_current_ambient_key]
			_ambient_player.volume_db = 0.0
			_ambient_player.play()
	return muted

func _exit_tree() -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null
	if _xfade_tween != null and _xfade_tween.is_valid():
		_xfade_tween.kill()
	_xfade_tween = null
	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = null
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()
	if is_instance_valid(_music_a):
		_music_a.stop()
		_music_a.stream = null
	if is_instance_valid(_music_b):
		_music_b.stop()
		_music_b.stream = null
	if is_instance_valid(_ambient_player):
		_ambient_player.stop()
		_ambient_player.stream = null
	_randomizers.clear()
	_streams.clear()
	_music_streams.clear()
	_ambient_streams.clear()
