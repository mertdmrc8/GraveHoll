class_name VfxBurst
extends Node2D

# Reusable visual effects factory: CraftPix frame animations, shockwave rings,
# lightning bolts, melee slash arcs, hit sparks, dust puffs, death collapse, merge bursts, popups.

static var _tex_cache: Dictionary = {}

static func clear_pools(clear_textures: bool = false) -> void:
	for lbl in _popup_pool:
		if is_instance_valid(lbl) and not lbl.is_queued_for_deletion():
			lbl.queue_free()
	_popup_pool.clear()
	if clear_textures:
		_tex_cache.clear()

static func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		if ResourceLoader.exists(path):
			_tex_cache[path] = load(path)
		else:
			_tex_cache[path] = null
	return _tex_cache[path]

static func spawn_frame_anim(parent: Node, pos: Vector2, paths: Array[String], fps: float = 16.0, scale_val: float = 1.0, tint: Color = Color.WHITE, z_idx: int = 80) -> void:
	var host := Node2D.new()
	host.position = pos
	host.z_index = z_idx
	parent.add_child(host)

	var sp := Sprite2D.new()
	sp.scale = Vector2(scale_val, scale_val)
	sp.modulate = tint
	host.add_child(sp)

	var frames: Array[Texture2D] = []
	for p in paths:
		var t := _get_tex(p)
		if t != null:
			frames.append(t)
	if frames.is_empty():
		host.queue_free()
		return

	sp.texture = frames[0]
	var step := 1.0 / maxf(1.0, fps)
	var tw := host.create_tween()
	for i in range(1, frames.size()):
		tw.tween_interval(step)
		tw.tween_callback(func(): sp.texture = frames[i])
	tw.tween_interval(step)
	tw.tween_callback(host.queue_free)

static func spawn_strip_anim(parent: Node, pos: Vector2, strip_path: String, hframes: int, fps: float = 18.0, scale_val: float = 1.0, tint: Color = Color.WHITE, offset_y: float = 0.0, z_idx: int = 90) -> void:
	var tex := _get_tex(strip_path)
	if tex == null:
		return
	var host := Node2D.new()
	host.position = pos + Vector2(0.0, offset_y)
	host.z_index = z_idx
	parent.add_child(host)

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.hframes = hframes
	sp.frame = 0
	sp.scale = Vector2(scale_val, scale_val)
	sp.modulate = tint
	host.add_child(sp)

	var step := 1.0 / maxf(1.0, fps)
	var tw := host.create_tween()
	for i in range(1, hframes):
		tw.tween_interval(step)
		tw.tween_callback(func(): sp.frame = i)
	tw.tween_interval(step)
	tw.tween_callback(host.queue_free)

static func spawn_fire_explosion(parent: Node, pos: Vector2, radius_scale: float = 1.0) -> void:
	var paths: Array[String] = [
		"res://assets/stone_tower/PNG/54.png",
		"res://assets/stone_tower/PNG/55.png",
		"res://assets/stone_tower/PNG/56.png",
		"res://assets/stone_tower/PNG/57.png",
		"res://assets/stone_tower/PNG/58.png",
		"res://assets/stone_tower/PNG/59.png",
		"res://assets/stone_tower/PNG/60.png",
	]
	spawn_frame_anim(parent, pos, paths, 18.0, 0.92 * radius_scale, Color.WHITE, 88)
	var sparks: Array[String] = [
		"res://assets/stone_tower/PNG/36.png",
		"res://assets/stone_tower/PNG/37.png",
		"res://assets/stone_tower/PNG/38.png",
		"res://assets/stone_tower/PNG/39.png",
	]
	spawn_frame_anim(parent, pos, sparks, 14.0, 1.05 * radius_scale, Color.WHITE, 89)

static func spawn_rock_shatter(parent: Node, pos: Vector2, heavy: bool = false) -> void:
	var paths: Array[String] = []
	if heavy:
		paths = [
			"res://assets/stone_tower/PNG/45.png",
			"res://assets/stone_tower/PNG/46.png",
			"res://assets/stone_tower/PNG/47.png",
			"res://assets/stone_tower/PNG/48.png",
		]
	else:
		paths = [
			"res://assets/stone_tower/PNG/30.png",
			"res://assets/stone_tower/PNG/31.png",
			"res://assets/stone_tower/PNG/32.png",
			"res://assets/stone_tower/PNG/33.png",
			"res://assets/stone_tower/PNG/34.png",
		]
	spawn_frame_anim(parent, pos, paths, 16.0, 1.05 if heavy else 0.78, Color.WHITE, 85)

static func spawn_shrapnel(parent: Node, pos: Vector2, tint: Color = Color.WHITE) -> void:
	var paths: Array[String] = [
		"res://assets/stone_tower/PNG/40.png",
		"res://assets/stone_tower/PNG/41.png",
		"res://assets/stone_tower/PNG/42.png",
		"res://assets/stone_tower/PNG/43.png",
		"res://assets/stone_tower/PNG/44.png",
	]
	spawn_frame_anim(parent, pos, paths, 18.0, 0.95, tint, 86)

static func spawn_sky_lightning(parent: Node, pos: Vector2, scale_val: float = 1.65) -> void:
	var variant := randi_range(1, 4)
	var path := "res://assets/magic_traps/3 Lightning/%d.png" % variant
	spawn_strip_anim(parent, pos, path, 10, 22.0, scale_val, Color(0.72, 0.92, 1.0), -68.0 * scale_val * 0.5, 95)

static func spawn_barrel_boom(parent: Node, pos: Vector2, scale_val: float = 1.8) -> void:
	var variant := randi_range(1, 3)
	var path := "res://assets/magic_traps/4 Barrel/Boom%d.png" % variant
	var tex := _get_tex(path)
	if tex != null:
		var hf := maxi(1, int(round(float(tex.get_width()) / maxf(1.0, float(tex.get_height())))))
		spawn_strip_anim(parent, pos, path, hf, 16.0, scale_val, Color.WHITE, -8.0, 92)

static func spawn_ring(parent: Node, pos: Vector2, max_radius: float, col: Color, duration: float = 0.34, width: float = 5.0) -> void:
	var ring := _ShockRing.new()
	ring.position = pos
	ring.max_radius = max_radius
	ring.ring_color = col
	ring.duration = duration
	ring.line_width = width
	ring.z_index = 72
	parent.add_child(ring)

static func spawn_lightning_chain(parent: Node, points: Array[Vector2], col: Color = Color(0.55, 0.85, 1.0)) -> void:
	if points.size() < 2:
		return
	var bolt := _LightningBolt.new()
	bolt.points_list = points
	bolt.bolt_color = col
	bolt.z_index = 92
	parent.add_child(bolt)

static func spawn_slash_arc(parent: Node, pos: Vector2, facing_right: bool = true, col: Color = Color(1.0, 0.92, 0.72)) -> void:
	var sl := _SlashArc.new()
	sl.position = pos
	sl.facing_right = facing_right
	sl.slash_color = col
	sl.z_index = 96
	parent.add_child(sl)

static func spawn_dust_puff(parent: Node, pos: Vector2) -> void:
	var puff := _DustPuff.new()
	puff.position = pos
	puff.z_index = 14
	parent.add_child(puff)

static func spawn_hit_sparks(parent: Node, pos: Vector2, col: Color = Color(1.0, 0.88, 0.45)) -> void:
	var sp := _HitSparks.new()
	sp.position = pos
	sp.spark_color = col
	sp.z_index = 98
	parent.add_child(sp)

static func spawn_crit_starburst(parent: Node, pos: Vector2) -> void:
	var st := _CritStarburst.new()
	st.position = pos
	st.z_index = 104
	parent.add_child(st)

static func spawn_death_shatter(parent: Node, pos: Vector2, col: Color, is_boss: bool = false) -> void:
	var sh := _DeathShatter.new()
	sh.position = pos
	sh.col = col
	sh.count = 20 if is_boss else 9
	sh.z_index = 94
	parent.add_child(sh)

static func spawn_acid_bog(parent: Node, pos: Vector2, radius: float, dps: float, vuln: float, dur: float, src_tower = null) -> void:
	var bog := _AcidBogHazard.new()
	bog.position = pos
	bog.radius = radius
	bog.dps = dps
	bog.vuln = vuln
	bog.duration = dur
	bog.source_tower = src_tower
	bog.z_index = 11
	parent.add_child(bog)

static var _dissolve_shader: Shader = null
static var _popup_pool: Array[Label] = []

static func spawn_death_collapse(parent: Node, pos: Vector2, tex: Texture2D, scale_val: Vector2, flip_h: bool, tint: Color, height_px: float, dissolve_col: Color = Color(1.0, 0.54, 0.14)) -> void:
	if tex == null:
		return
	var host := Node2D.new()
	host.position = pos
	host.z_index = int(pos.y / 10.0)
	parent.add_child(host)

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.scale = scale_val
	sp.flip_h = flip_h
	sp.modulate = tint
	sp.position = Vector2(0.0, -height_px * 0.46)
	if _dissolve_shader == null:
		_dissolve_shader = load("res://shaders/dissolve_death.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _dissolve_shader
	mat.set_shader_parameter("amount", 0.0)
	mat.set_shader_parameter("edge_color", dissolve_col)
	sp.material = mat
	host.add_child(sp)

	spawn_hit_sparks(parent, pos + Vector2(0.0, -height_px * 0.42), dissolve_col)

	var dir := -1.0 if not flip_h else 1.0
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(sp, "rotation", dir * 0.72, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(host, "position", pos + Vector2(dir * 16.0, -4.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float): mat.set_shader_parameter("amount", a), 0.0, 1.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(host.queue_free)

static func spawn_merge_burst(parent: Node, pos: Vector2, col: Color, is_legendary: bool = false) -> void:
	# Dramatic Ascension Pillar of Light + Twin Shockwaves + Sparks!
	var pil := _MergePillar.new()
	pil.position = pos
	pil.col = col
	pil.is_legendary = is_legendary
	pil.z_index = 140
	parent.add_child(pil)
	spawn_ring(parent, pos, 185.0 if is_legendary else 135.0, col, 0.56, 8.0)
	spawn_ring(parent, pos, 115.0, Color(1.0, 0.96, 0.78, 0.96), 0.38, 5.0)
	spawn_hit_sparks(parent, pos + Vector2(0, -40), col)
	spawn_hit_sparks(parent, pos + Vector2(0, -76), Color(1.0, 0.94, 0.50))

static func spawn_gold_fountain(parent: Node, pos: Vector2, coin_count: int = 3, is_jackpot: bool = false) -> void:
	var f := _GoldCoinFountain.new()
	f.position = pos
	f.coin_count = clampi(coin_count, 1, 20)
	f.is_jackpot = is_jackpot
	f.z_index = 215
	parent.add_child(f)

static func spawn_popup(parent: Node, pos: Vector2, text_str: String, col: Color = Color.WHITE, font_size: int = 20, big: bool = false) -> void:
	var lbl: Label = null
	while not _popup_pool.is_empty():
		var cand: Label = _popup_pool.pop_back()
		if is_instance_valid(cand) and not cand.is_queued_for_deletion():
			lbl = cand
			break
	if lbl == null:
		lbl = Label.new()
		lbl.z_index = 120
		lbl.add_theme_font_override("font", UiTheme.font_display())
		lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.08, 0.96))
		lbl.add_theme_constant_override("outline_size", 5)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	lbl.text = text_str
	lbl.position = pos + Vector2(randf_range(-16.0, 16.0), -26.0)
	lbl.modulate = Color.WHITE
	lbl.scale = Vector2(0.5, 0.5) if big else Vector2.ONE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if lbl.get_parent() != parent:
		if lbl.get_parent() != null:
			lbl.get_parent().remove_child(lbl)
		parent.add_child(lbl)
	lbl.visible = true

	var rise := -58.0 if big else -38.0
	var dur := 0.92 if big else 0.65
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + rise, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if big:
		tw.tween_property(lbl, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
	tw.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.visible = false
			if _popup_pool.size() < 48:
				_popup_pool.append(lbl)
			else:
				lbl.queue_free()
	)

class _ShockRing extends Node2D:
	var max_radius: float = 120.0
	var ring_color: Color = Color.WHITE
	var duration: float = 0.34
	var line_width: float = 5.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_t / duration, 0.0, 1.0)
		var ease_p := 1.0 - pow(1.0 - p, 3.0)
		var rad := lerpf(16.0, max_radius, ease_p)
		var alpha := (1.0 - p) * ring_color.a
		var fill_col := Color(ring_color.r, ring_color.g, ring_color.b, alpha * 0.22)
		var edge_col := Color(ring_color.r, ring_color.g, ring_color.b, alpha)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, rad, fill_col)
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 48, edge_col, maxf(1.5, line_width * (1.0 - p * 0.5)), true)

class _LightningBolt extends Node2D:
	var points_list: Array[Vector2] = []
	var bolt_color: Color = Color(0.55, 0.85, 1.0)
	var _t: float = 0.0
	var _dur: float = 0.22

	func _process(delta: float) -> void:
		_t += delta
		if _t >= _dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var alpha := clampf(1.0 - (_t / _dur), 0.0, 1.0)
		var outer := Color(bolt_color.r, bolt_color.g, bolt_color.b, alpha * 0.85)
		var core := Color(0.95, 0.99, 1.0, alpha)
		for i in range(points_list.size() - 1):
			var a := points_list[i]
			var b := points_list[i + 1]
			var segs := 5
			var prev := a
			for s in range(1, segs + 1):
				var frac := float(s) / float(segs)
				var pt := a.lerp(b, frac)
				if s < segs:
					var perp := (b - a).normalized().orthogonal()
					pt += perp * randf_range(-14.0, 14.0)
				draw_line(prev, pt, outer, 6.5, true)
				draw_line(prev, pt, core, 2.5, true)
				prev = pt

class _SlashArc extends Node2D:
	var facing_right: bool = true
	var slash_color: Color = Color(1.0, 0.92, 0.72)
	var _t: float = 0.0
	const DUR := 0.22
	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var p := clampf(_t / DUR, 0.0, 1.0)
		var alpha := (1.0 - p) * 0.95
		var col := Color(slash_color.r, slash_color.g, slash_color.b, alpha)
		var core := Color(1.0, 1.0, 1.0, alpha)
		var rad := lerpf(16.0, 32.0, p)
		var start_a := -1.15 if facing_right else (PI - 1.15)
		var end_a := 1.05 if facing_right else (PI + 1.05)
		draw_arc(Vector2.ZERO, rad, start_a, end_a, 18, col, 6.0 * (1.0 - p * 0.5), true)
		draw_arc(Vector2.ZERO, rad - 3.0, start_a + 0.15, end_a - 0.15, 16, core, 2.4, true)

class _DustPuff extends Node2D:
	var _t: float = 0.0
	const DUR := 0.36
	func _process(delta: float) -> void:
		_t += delta
		position.y -= delta * 14.0
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var p := clampf(_t / DUR, 0.0, 1.0)
		var rad := lerpf(3.5, 9.5, p)
		draw_circle(Vector2.ZERO, rad, Color(0.84, 0.76, 0.60, (1.0 - p) * 0.45))

class _HitSparks extends Node2D:
	var spark_color: Color = Color(1.0, 0.88, 0.45)
	var _dirs: Array[Vector2] = []
	var _t: float = 0.0
	const DUR := 0.26
	func _ready() -> void:
		for _i in 6:
			var ang := randf() * TAU
			_dirs.append(Vector2(cos(ang), sin(ang)) * randf_range(26.0, 56.0))
	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var p := clampf(_t / DUR, 0.0, 1.0)
		var alpha := 1.0 - p
		var c := Color(spark_color.r, spark_color.g, spark_color.b, alpha)
		for v in _dirs:
			var tip := v * p
			var tail := v * maxf(0.0, p - 0.35)
			draw_line(tail, tip, c, 3.0 * (1.0 - p * 0.4), true)

class _GoldCoinFountain extends Node2D:
	var coin_count: int = 3
	var is_jackpot: bool = false
	var _coins: Array[Dictionary] = []
	var _t: float = 0.0
	var _dur: float = 0.90

	func _ready() -> void:
		_dur = 1.25 if is_jackpot else 0.85
		for _i in coin_count:
			var spread := 145.0 if is_jackpot else 78.0
			var up_min := -285.0 if is_jackpot else -195.0
			var up_max := -155.0 if is_jackpot else -115.0
			_coins.append({
				"pos": Vector2(randf_range(-8.0, 8.0), randf_range(-16.0, -4.0)),
				"vel": Vector2(randf_range(-spread, spread), randf_range(up_min, up_max)),
				"floor_y": randf_range(-4.0, 14.0),
				"phase": randf() * TAU,
				"spin_spd": randf_range(11.0, 18.0),
				"radius": randf_range(5.4, 7.6) if is_jackpot else randf_range(4.4, 6.0),
				"bounced": false,
			})

	func _process(delta: float) -> void:
		_t += delta
		if _t >= _dur:
			queue_free()
			return
		var grav := 620.0
		for c in _coins:
			var vel: Vector2 = c["vel"]
			var p: Vector2 = c["pos"]
			vel.y += grav * delta
			p += vel * delta
			var fy: float = float(c["floor_y"])
			if p.y >= fy and vel.y > 0.0:
				p.y = fy
				vel.y = -vel.y * 0.44
				vel.x *= 0.76
				c["bounced"] = true
			c["pos"] = p
			c["vel"] = vel
			c["phase"] = float(c["phase"]) + float(c["spin_spd"]) * delta
		queue_redraw()

	func _draw() -> void:
		var fade_start := _dur * 0.68
		var alpha := 1.0 if _t < fade_start else clampf(1.0 - (_t - fade_start) / maxf(0.05, _dur - fade_start), 0.0, 1.0)
		for c in _coins:
			var p: Vector2 = c["pos"]
			var r: float = float(c["radius"])
			var spin_w: float = maxf(0.24, absf(cos(float(c["phase"]))))
			var fy: float = float(c["floor_y"])
			# Soft ground shadow beneath bouncing coin
			var h_dist := maxf(0.0, fy - p.y)
			var sh_scale := clampf(1.0 - h_dist * 0.008, 0.35, 1.0)
			draw_circle(Vector2(p.x, fy + 3.0), r * 0.72 * sh_scale, Color(0.04, 0.03, 0.02, 0.28 * alpha))
			# Spinning 3D-illusion gold coin
			draw_set_transform(p, 0.0, Vector2(spin_w, 1.0))
			draw_circle(Vector2.ZERO, r + 1.1, Color(0.55, 0.34, 0.06, alpha))
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.84, 0.20, alpha))
			draw_circle(Vector2(-r * 0.22, -r * 0.24), r * 0.42, Color(1.0, 0.98, 0.76, alpha * 0.92))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if is_jackpot and alpha > 0.35:
				var gl := 0.5 + 0.5 * sin(float(c["phase"]) * 1.4)
				if gl > 0.72:
					draw_line(p + Vector2(-4.0, 0.0), p + Vector2(4.0, 0.0), Color(1.0, 0.98, 0.80, alpha * 0.85), 1.6, true)
					draw_line(p + Vector2(0.0, -4.0), p + Vector2(0.0, 4.0), Color(1.0, 0.98, 0.80, alpha * 0.85), 1.6, true)

class _MergePillar extends Node2D:
	var col: Color = Color(1.0, 0.86, 0.24)
	var is_legendary: bool = false
	var _t: float = 0.0
	const DUR := 0.62

	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_t / DUR, 0.0, 1.0)
		var env := sin(p * PI)
		var w := (58.0 if is_legendary else 42.0) * (1.0 - p * 0.55)
		var h := (340.0 if is_legendary else 250.0) * (0.45 + 0.55 * minf(1.0, p * 2.5))
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(col.r, col.g, col.b, 0.34 * env))
		draw_rect(Rect2(-w * 0.22, -h, w * 0.44, h), Color(1.0, 0.98, 0.88, 0.72 * env))
		# Rising helical energy sparks inside pillar
		for i in (10 if is_legendary else 6):
			var sp_y := -fmod(p * 320.0 + float(i) * 34.0, h)
			var ang := p * 11.0 + float(i) * 1.15
			var sp_x := cos(ang) * (w * 0.65)
			draw_circle(Vector2(sp_x, sp_y), 4.2 * env, Color(1.0, 0.96, 0.76, 0.95 * env))

class _CritStarburst extends Node2D:
	var _t: float = 0.0
	const DUR := 0.24
	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var p := clampf(_t / DUR, 0.0, 1.0)
		var env := 1.0 - p
		var r := lerpf(10.0, 38.0, p)
		draw_circle(Vector2.ZERO, r * 0.42, Color(1.0, 0.94, 0.55, 0.55 * env))
		for i in 8:
			var ang := float(i) * TAU / 8.0 + p * 0.4
			var ray := r * (1.25 if i % 2 == 0 else 0.75)
			draw_line(Vector2.ZERO, Vector2(cos(ang), sin(ang)) * ray, Color(1.0, 0.88, 0.22, 0.92 * env), 3.0 * env, true)

class _DeathShatter extends Node2D:
	var col: Color = Color(1.0, 0.54, 0.14)
	var count: int = 9
	var _t: float = 0.0
	var _parts: Array[Dictionary] = []
	const DUR := 0.52
	func _ready() -> void:
		for _i in count:
			var ang := randf_range(0.0, TAU)
			var spd := randf_range(85.0, 235.0)
			_parts.append({
				"pos": Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd - randf_range(55.0, 130.0)),
				"sz": randf_range(3.2, 6.8),
			})
	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		for pt in _parts:
			var v: Vector2 = pt["vel"]
			var p: Vector2 = pt["pos"]
			v.y += 420.0 * delta
			p += v * delta
			pt["vel"] = v
			pt["pos"] = p
		queue_redraw()
	func _draw() -> void:
		var a := clampf(1.0 - _t / DUR, 0.0, 1.0)
		for pt in _parts:
			var p: Vector2 = pt["pos"]
			var sz: float = float(pt["sz"]) * (0.4 + 0.6 * a)
			draw_circle(p, sz, Color(col.r, col.g, col.b, 0.88 * a))
			draw_circle(p, sz * 0.45, Color(1.0, 0.98, 0.86, 0.75 * a))

class _AcidBogHazard extends Node2D:
	var radius: float = 110.0
	var dps: float = 42.0
	var vuln: float = 0.55
	var duration: float = 4.5
	var source_tower = null
	var _t: float = 0.0
	var _tick: float = 0.0
	func _process(delta: float) -> void:
		_t += delta
		if _t >= duration:
			queue_free()
			return
		_tick += delta
		if _tick >= 0.45:
			_tick -= 0.45
			for node in get_tree().get_nodes_in_group("enemies"):
				if node is EnemyEntity and not node.is_dead and not node.is_flying:
					var en: EnemyEntity = node
					if en.position.distance_to(position) <= radius:
						en.apply_acid(vuln, dps, 2.2)
						en.take_damage(dps * 0.45, 0.90, "acid", false, 0.0, source_tower)
		queue_redraw()
	func _draw() -> void:
		var fade := 1.0 if _t < duration - 0.6 else clampf((duration - _t) / 0.6, 0.0, 1.0)
		var pulse := 0.92 + 0.08 * sin(_t * 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, radius * pulse, Color(0.24, 0.86, 0.16, 0.34 * fade))
		draw_arc(Vector2.ZERO, radius * 0.92 * pulse, 0.0, TAU, 36, Color(0.62, 1.0, 0.34, 0.82 * fade), 3.4, true)
		for i in 5:
			var ang := float(i) * TAU / 5.0 + _t * 0.9
			var br := 6.0 + 4.0 * absf(sin(_t * 4.5 + float(i) * 1.4))
			var bp := Vector2(cos(ang) * radius * 0.52, sin(ang) * radius * 0.52)
			draw_circle(bp, br, Color(0.72, 1.0, 0.42, 0.58 * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
