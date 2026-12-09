class_name WeatherFx
extends Node2D

# Real-time Weather & Day/Night Atmosphere Overlay (#13)
# Modes: "sunny" (leaves), "rain" (rain + mist), "dusk" (fireflies), "storm" (heavy rain + flash), "ash" (volcanic embers!)

var weather_mode: String = "sunny"
var _particles: Array[Dictionary] = []
var _flash_alpha: float = 0.0
var _flash_cd: float = 5.0
var _t: float = 0.0

func set_weather(mode: String) -> void:
	weather_mode = mode
	_particles.clear()
	var count := 65
	match mode:
		"sunny": count = 28
		"dusk": count = 42
		"rain": count = 110
		"storm": count = 160
		"ash": count = 85
		"snow": count = 135
	for _i in count:
		_particles.append(_make_particle(true))
	queue_redraw()

func _make_particle(random_y: bool) -> Dictionary:
	var w := GameData.WORLD_SIZE.x
	var h := GameData.WORLD_SIZE.y
	return {
		"x": randf_range(0.0, w),
		"y": randf_range(0.0, h) if random_y else (h + 20.0 if weather_mode == "ash" else -20.0),
		"vx": randf_range(-35.0, 45.0),
		"vy": randf_range(40.0, 80.0),
		"size": randf_range(2.5, 6.0),
		"phase": randf() * TAU,
	}

func _process(delta: float) -> void:
	_t += delta
	var w := GameData.WORLD_SIZE.x
	var h := GameData.WORLD_SIZE.y

	if weather_mode == "storm":
		_flash_cd -= delta
		if _flash_cd <= 0.0:
			_flash_cd = randf_range(5.5, 11.0)
			_flash_alpha = 0.36
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.8)

	for p in _particles:
		match weather_mode:
			"rain", "storm":
				var spd := 880.0 if weather_mode == "storm" else 640.0
				p["x"] -= spd * 0.24 * delta
				p["y"] += spd * delta
				if p["y"] > h + 30.0 or p["x"] < -30.0:
					p["x"] = randf_range(0.0, w + 300.0)
					p["y"] = -20.0
			"ash":
				p["x"] += (35.0 + sin(_t * 1.8 + float(p["phase"])) * 28.0) * delta
				p["y"] -= float(p["vy"]) * 0.9 * delta
				if p["y"] < -20.0:
					p["x"] = randf_range(-100.0, w)
					p["y"] = h + 15.0
			"snow":
				p["x"] += (-45.0 + sin(_t * 2.2 + float(p["phase"])) * 36.0) * delta
				p["y"] += (95.0 + float(p["size"]) * 16.0) * delta
				if p["y"] > h + 20.0 or p["x"] < -40.0:
					p["x"] = randf_range(0.0, w + 200.0)
					p["y"] = -15.0
			"dusk":
				p["x"] += cos(_t * 1.2 + float(p["phase"])) * 24.0 * delta
				p["y"] += sin(_t * 1.6 + float(p["phase"])) * 18.0 * delta
			_:
				p["x"] += (48.0 + sin(_t + float(p["phase"])) * 20.0) * delta
				p["y"] += 34.0 * delta
				if p["y"] > h + 20.0 or p["x"] > w + 20.0:
					p["x"] = randf_range(-60.0, w * 0.8)
					p["y"] = -15.0
	queue_redraw()

func _draw() -> void:
	# Subtle atmospheric tint
	match weather_mode:
		"rain":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.08, 0.14, 0.22, 0.14))
		"dusk":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.18, 0.08, 0.14, 0.18))
		"storm":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.06, 0.08, 0.16, 0.24))
		"ash":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.22, 0.07, 0.04, 0.12))
		"snow":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.70, 0.88, 1.0, 0.08))

	for p in _particles:
		var pos := Vector2(float(p["x"]), float(p["y"]))
		var sz := float(p["size"])
		var ph := float(p["phase"])
		match weather_mode:
			"rain", "storm":
				var len_v := Vector2(-8.0, 32.0) if weather_mode == "storm" else Vector2(-5.0, 22.0)
				draw_line(pos, pos + len_v, Color(0.72, 0.86, 1.0, 0.36), 1.6, true)
			"ash":
				var glow := 0.55 + 0.45 * sin(_t * 4.0 + ph)
				var is_ember := fmod(ph, 1.0) > 0.45
				var col := Color(1.0, 0.48, 0.12, 0.78 * glow) if is_ember else Color(0.32, 0.28, 0.26, 0.48)
				draw_circle(pos, sz * 0.85, col)
			"snow":
				draw_circle(pos, sz * 0.72, Color(0.92, 0.97, 1.0, 0.72))
			"dusk":
				var pulse := 0.35 + 0.65 * absf(sin(_t * 2.5 + ph))
				draw_circle(pos, sz * 1.4, Color(1.0, 0.90, 0.36, 0.22 * pulse))
				draw_circle(pos, sz * 0.55, Color(1.0, 0.96, 0.62, 0.85 * pulse))
			_:
				draw_circle(pos, sz * 0.7, Color(0.95, 0.88, 0.45, 0.38))

	if _flash_alpha > 0.01:
		draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.88, 0.94, 1.0, _flash_alpha))
