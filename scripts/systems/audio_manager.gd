class_name AudioManager
extends Node

var muted: bool = false
var sfx_volume: float = 0.80
var music_volume: float = 0.55

var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _current_music_key: String = ""
var _next_idx: int = 0
const POOL_SIZE := 16

const SFX_LIST := [
	"stone_shot", "fire_shot", "boom", "ice_shot", "lightning_zap",
	"ballista_shot", "seismic_slam", "acid_splash", "rune_pulse",
	"build", "upgrade", "coin", "hit", "wave_horn", "card_pick", "base_hit"
]

const MUSIC_LIST := {
	"menu": "res://assets/music/menu_theme.wav",
	"battle": "res://assets/music/battle_theme.wav",
	"boss": "res://assets/music/boss_theme.wav",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_LIST:
		var path := "res://assets/sfx/%s.wav" % key
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	for mkey in MUSIC_LIST.keys():
		var mpath: String = MUSIC_LIST[mkey]
		if ResourceLoader.exists(mpath):
			_music_streams[mkey] = load(mpath)

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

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
	_apply_music_vol()
	if not muted and music_volume > 0.01:
		_music_player.play()

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_music_vol()
	if not muted and music_volume > 0.01 and not _current_music_key.is_empty() and not _music_player.playing:
		_music_player.play()
	elif music_volume <= 0.01:
		_music_player.stop()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)

func _apply_music_vol() -> void:
	if _music_player == null:
		return
	if muted or music_volume <= 0.01:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(music_volume * 0.42)

func play(key: String, volume_db: float = -6.0, pitch_jitter: float = 0.08) -> void:
	if muted or sfx_volume <= 0.01 or not _streams.has(key):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _streams[key]
	p.volume_db = volume_db + linear_to_db(sfx_volume)
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()

func toggle_mute() -> bool:
	muted = not muted
	_apply_music_vol()
	if muted:
		_music_player.stop()
	elif not _current_music_key.is_empty() and music_volume > 0.01:
		_music_player.play()
	return muted
