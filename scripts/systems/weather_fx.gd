class_name WeatherFx
extends Node2D

# Real-time Weather, Day/Night Atmosphere & Live Gate/Map VFX (#2 + #13)
# Modes: "sunny", "rain", "dusk", "storm", "ash", "snow"

var weather_mode: String = "sunny"
var gate_positions: Array[Vector2] = []
var _particles: Array[Dictionary] = []
var _gate_sparks: Array[Dictionary] = []
var _flash_alpha: float = 0.0
var _flash_cd: float = 5.0
var _t: float = 0.0

func set_weather(mode: String, gates: Array[Vector2] = []) -> void:
	weather_mode = mode
	gate_positions = gates.duplicate()
	_particles.clear()
	_gate_sparks.clear()

	var count := 65
	match mode:
		"sunny": count = 36
		"dusk": count = 48
		"rain": count = 115
		"storm": count = 165
		"ash": count = 95
		"snow": count = 145
		"swamp": count = 88
	for _i in count:
		_particles.append(_make_particle(true))

	# Spawn continuous rising embers / glacial mist / mystic motes around each Enemy Base Gate!
	for gp in gate_positions:
		for _j in 14:
			_gate_sparks.append(_make_gate_spark(gp, true))
	queue_redraw()

func _make_particle(random_y: bool) -> Dictionary:
	var w := GameData.WORLD_SIZE.x
	var h := GameData.WORLD_SIZE.y
	return {
		"x": randf_range(0.0, w),
		"y": randf_range(0.0, h) if random_y else (h + 20.0 if (weather_mode == "ash" or weather_mode == "swamp") else -20.0),
		"vx": randf_range(-35.0, 45.0),
		"vy": randf_range(40.0, 80.0),
		"size": randf_range(2.5, 6.2),
		"phase": randf() * TAU,
	}

func _make_gate_spark(origin: Vector2, random_life: bool) -> Dictionary:
	return {
		"ox": origin.x, "oy": origin.y,
		"x": origin.x + randf_range(-56.0, 56.0),
		"y": origin.y + randf_range(-35.0, 28.0),
		"vy": randf_range(24.0, 62.0),
		"life": randf() if random_life else 0.0,
		"dur": randf_range(1.2, 2.6),
		"size": randf_range(2.6, 5.8),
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
				p["x"] += (38.0 + sin(_t * 1.8 + float(p["phase"])) * 28.0) * delta
				p["y"] -= float(p["vy"]) * 0.95 * delta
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
			"swamp":
				p["x"] += (22.0 + sin(_t * 1.5 + float(p["phase"])) * 34.0) * delta
				p["y"] -= (26.0 + float(p["size"]) * 6.0) * delta
				if p["y"] < -24.0:
					p["x"] = randf_range(-40.0, w)
					p["y"] = h + 18.0
			_:
				p["x"] += (48.0 + sin(_t + float(p["phase"])) * 22.0) * delta
				p["y"] += 30.0 * delta
				if p["y"] > h + 20.0 or p["x"] > w + 20.0:
					p["x"] = randf_range(-60.0, w * 0.8)
					p["y"] = -15.0

	for gs in _gate_sparks:
		gs["life"] = float(gs["life"]) + delta / float(gs["dur"])
		gs["x"] = float(gs["x"]) + sin(_t * 3.0 + float(gs["phase"])) * 18.0 * delta
		gs["y"] = float(gs["y"]) - float(gs["vy"]) * delta
		if float(gs["life"]) >= 1.0:
			gs["life"] = 0.0
			gs["x"] = float(gs["ox"]) + randf_range(-54.0, 54.0)
			gs["y"] = float(gs["oy"]) + randf_range(-18.0, 26.0)

	queue_redraw()

func _draw() -> void:
	match weather_mode:
		"rain":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.08, 0.14, 0.22, 0.13))
		"dusk":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.18, 0.08, 0.14, 0.16))
		"storm":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.06, 0.08, 0.16, 0.22))
		"ash":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.22, 0.07, 0.04, 0.10))
		"snow":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.70, 0.88, 1.0, 0.07))
		"swamp":
			draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.05, 0.16, 0.10, 0.14))

	# Live Enemy Base Gate Aura Glow + Rising Sparks/Frost Mist/Cursed Bog Flames!
	var gate_col := Color(0.28, 0.96, 0.52) if weather_mode == "swamp" else (Color(1.0, 0.48, 0.14) if weather_mode == "ash" else (Color(0.38, 0.90, 1.0) if weather_mode == "snow" else Color(1.0, 0.68, 0.24)))
	var gp_pulse := 0.72 + 0.28 * sin(_t * 3.6)
	for gp in gate_positions:
		draw_circle(gp, 72.0 * gp_pulse, Color(gate_col.r, gate_col.g, gate_col.b, 0.13))
		draw_circle(gp, 38.0 * gp_pulse, Color(gate_col.r, gate_col.g, gate_col.b, 0.22))

	for gs in _gate_sparks:
		var lf := float(gs["life"])
		var a := sin(lf * PI)
		var pos := Vector2(float(gs["x"]), float(gs["y"]))
		var sz := float(gs["size"]) * (1.0 - lf * 0.4)
		draw_circle(pos, sz * 1.6, Color(gate_col.r, gate_col.g, gate_col.b, 0.25 * a))
		draw_circle(pos, sz * 0.75, Color(1.0, 0.95, 0.82, 0.85 * a))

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
				var is_ember := fmod(ph, 1.0) > 0.40
				var col := Color(1.0, 0.52, 0.14, 0.85 * glow) if is_ember else Color(0.32, 0.28, 0.26, 0.46)
				draw_circle(pos, sz * 0.92, col)
			"snow":
				var shimmer := 0.65 + 0.35 * sin(_t * 5.0 + ph)
				draw_circle(pos, sz * 0.78, Color(0.92, 0.98, 1.0, 0.76 * shimmer))
			"dusk":
				var pulse := 0.35 + 0.65 * absf(sin(_t * 2.5 + ph))
				draw_circle(pos, sz * 1.45, Color(1.0, 0.90, 0.36, 0.24 * pulse))
				draw_circle(pos, sz * 0.58, Color(1.0, 0.96, 0.62, 0.88 * pulse))
			"swamp":
				var wp := 0.45 + 0.55 * absf(sin(_t * 2.8 + ph))
				var is_wisp := fmod(ph, 1.0) > 0.35
				var wc := Color(0.28, 0.98, 0.58) if is_wisp else Color(0.68, 0.38, 0.96)
				draw_circle(pos, sz * 2.2, Color(wc.r, wc.g, wc.b, 0.16 * wp))
				draw_circle(pos, sz * 0.72, Color(0.84, 1.0, 0.88, 0.82 * wp))
			_:
				var sh := 0.55 + 0.45 * sin(_t * 2.8 + ph)
				draw_circle(pos, sz * 1.2, Color(1.0, 0.94, 0.56, 0.18 * sh))
				draw_circle(pos, sz * 0.65, Color(0.98, 0.92, 0.52, 0.52 * sh))

	if _flash_alpha > 0.01:
		draw_rect(Rect2(Vector2.ZERO, GameData.WORLD_SIZE), Color(0.88, 0.94, 1.0, _flash_alpha))
