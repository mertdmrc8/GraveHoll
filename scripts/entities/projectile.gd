class_name ProjectileEntity
extends Node2D

var tower_id: String = "stone_outpost"
var infused_id: String = ""
var level: int = 0
var damage: float = 20.0
var extra_crit: float = 0.0
var is_sig_proc: bool = false
var _start_pos := Vector2.ZERO
var _target_pos := Vector2.ZERO
var _target: EnemyEntity = null
var _flight_dur: float = 0.3
var _t: float = 0.0
var _arc_height: float = 0.0
var _spin_speed: float = 0.0
var _base_sprite_scale := Vector2.ONE
var _trail: Array[Vector2] = []
var _trail_color := Color(1.0, 0.9, 0.6)
var _sprite: Sprite2D
var _game_state: GameState
var _audio: AudioManager
var _vfx_parent: Node
var _camera: CameraFeel
var _source_tower: TowerEntity = null

static var _tex_cache: Dictionary = {}
static var _pool: Array[ProjectileEntity] = []
var _pooled_active: bool = false

static func acquire(parent: Node) -> ProjectileEntity:
	var p: ProjectileEntity = null
	while not _pool.is_empty():
		var cand: ProjectileEntity = _pool.pop_back()
		if is_instance_valid(cand) and not cand.is_queued_for_deletion():
			p = cand
			break
	if p == null:
		p = ProjectileEntity.new()
	if p.get_parent() != parent:
		if p.get_parent() != null:
			p.get_parent().remove_child(p)
		parent.add_child(p)
	p._pooled_active = true
	p.visible = true
	p.set_process(true)
	return p

func release() -> void:
	if not _pooled_active:
		return
	_pooled_active = false
	_target = null
	_source_tower = null
	is_sig_proc = false
	_trail.clear()
	visible = false
	set_process(false)
	if _pool.size() < 96:
		_pool.append(self)
	else:
		queue_free()

static func clear_pool(clear_textures: bool = false) -> void:
	for p in _pool:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.queue_free()
	_pool.clear()
	if clear_textures:
		_tex_cache.clear()

func setup(p_tower_id: String, p_lvl: int, from_pos: Vector2, target: EnemyEntity, p_dmg: float, p_crit: float, gs: GameState, audio: AudioManager, vfx_p: Node, cam: CameraFeel, src_tower: TowerEntity = null, p_infused_id: String = "", p_sig_proc: bool = false) -> void:
	tower_id = p_tower_id
	infused_id = p_infused_id
	level = p_lvl
	is_sig_proc = p_sig_proc
	_start_pos = from_pos
	_target = target
	_target_pos = target.position + Vector2(0, -24.0)
	damage = p_dmg
	extra_crit = p_crit
	_game_state = gs
	_audio = audio
	_vfx_parent = vfx_p
	_camera = cam
	_source_tower = src_tower

	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var spd: float = maxf(180.0, float(cfg.get("proj_speed", 640.0)))
	var dist := from_pos.distance_to(_target_pos)
	_flight_dur = clampf(dist / spd, 0.10, 0.95)
	position = from_pos
	z_index = 95

	if tower_id in ["catapult_tower", "plague_catapult", "inferno_catapult"]:
		_arc_height = clampf(dist * 0.38, 65.0, 160.0)
		_spin_speed = 0.0 if tower_id == "inferno_catapult" else 7.2
	elif tower_id in ["fire_tower", "acid_tower", "acid_inferno"]:
		_arc_height = clampf(dist * 0.22, 35.0, 85.0)
		_spin_speed = 0.0 if tower_id == "fire_tower" else 6.8
	elif tower_id == "stone_outpost":
		_arc_height = clampf(dist * 0.14, 18.0, 44.0)
		_spin_speed = 10.5
	else:
		_arc_height = 0.0
		_spin_speed = 0.0

	_trail_color = GameData.INFUSIONS[infused_id]["color"] if (not infused_id.is_empty() and GameData.INFUSIONS.has(infused_id)) else cfg["color"]
	_t = 0.0
	_trail.clear()
	_trail.append(from_pos)

	if _sprite == null or not is_instance_valid(_sprite):
		_sprite = Sprite2D.new()
		add_child(_sprite)
	_sprite.modulate = Color.WHITE
	_sprite.rotation = 0.0
	if cfg.has("proj_sprite"):
		var sp_path: String = cfg["proj_sprite"]
		if not _tex_cache.has(sp_path):
			_tex_cache[sp_path] = load(sp_path)
		var tex: Texture2D = _tex_cache[sp_path]
		_sprite.texture = tex
		var desired := 34.0
		match tower_id:
			"catapult_tower": desired = 42.0
			"plague_catapult": desired = 44.0
			"inferno_catapult": desired = 48.0
			"fire_tower": desired = 42.0
			"ballista_tower", "storm_ballista", "frost_ballista": desired = 44.0
			"ice_tower": desired = 38.0
			"acid_tower", "acid_inferno": desired = 36.0
			"arcane_citadel", "rune_tower": desired = 40.0
			"stone_outpost": desired = 28.0
		var sc := desired / maxf(1.0, float(maxi(tex.get_width(), tex.get_height())))
		_base_sprite_scale = Vector2(sc, sc)
		_sprite.scale = _base_sprite_scale
		if tower_id == "plague_catapult":
			_sprite.modulate = Color(0.75, 1.0, 0.55)
		elif tower_id == "acid_inferno":
			_sprite.modulate = Color(1.0, 0.92, 0.45)
		elif tower_id == "storm_ballista":
			_sprite.modulate = Color(0.65, 0.94, 1.0)
		elif tower_id == "frost_ballista":
			_sprite.modulate = Color(0.85, 0.98, 1.0)
		elif not infused_id.is_empty() and GameData.INFUSIONS.has(infused_id):
			_sprite.modulate = Color.WHITE.lerp(GameData.INFUSIONS[infused_id]["color"], 0.45)
		# Set initial aim angle immediately so even frame-1 is oriented cleanly!
		var init_dir := (_target_pos - from_pos)
		if init_dir.length_squared() > 1.0:
			_sprite.rotation = init_dir.angle()

func _process(delta: float) -> void:
	if _target != null and is_instance_valid(_target) and not _target.is_dead:
		_target_pos = _target.position + Vector2(0, -24.0)

	_t += delta
	var p := clampf(_t / _flight_dur, 0.0, 1.0)
	var linear_pos := _start_pos.lerp(_target_pos, p)
	var arc_y := -4.0 * _arc_height * p * (1.0 - p)
	var prev_pos := position
	position = linear_pos + Vector2(0.0, arc_y)

	# Record smooth motion trail
	_trail.append(position)
	if _trail.size() > 9:
		_trail.remove_at(0)

	# 2.5D lob height scale-up at arc apex
	if _arc_height > 20.0:
		var apex_scale := 1.0 + 0.24 * sin(p * PI)
		_sprite.scale = _base_sprite_scale * apex_scale

	if _spin_speed > 0.0:
		_sprite.rotation += _spin_speed * delta
	else:
		var vel := position - prev_pos
		if vel.length_squared() > 0.01:
			_sprite.rotation = vel.angle()

	queue_redraw()

	if p >= 1.0:
		_impact()
		release()

func _draw() -> void:
	# Smooth tapered glowing elemental motion ribbon behind EVERY flying weapon!
	var n := _trail.size()
	if n >= 2:
		var tc := _trail_color
		for i in range(n - 1):
			var frac := float(i + 1) / float(n)
			var p0 := _trail[i] - position
			var p1 := _trail[i + 1] - position
			var w_outer := lerpf(2.0, 11.0, frac)
			var w_core := lerpf(1.0, 4.5, frac)
			draw_line(p0, p1, Color(tc.r, tc.g, tc.b, 0.48 * frac), w_outer, true)
			draw_line(p0, p1, Color(1.0, 0.98, 0.90, 0.58 * frac * frac), w_core, true)

	# Subtle glowing weapon aura halo (behind crisp hand-painted weapon sprite)
	var halo_col := _trail_color
	var halo_r := 14.0 if tower_id in ["inferno_catapult", "plague_catapult", "fire_tower", "acid_inferno"] else 10.5
	draw_circle(Vector2.ZERO, halo_r, Color(halo_col.r, halo_col.g, halo_col.b, 0.26))

func _impact() -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var inf: Dictionary = GameData.INFUSIONS.get(infused_id, {}) if not infused_id.is_empty() else {}
	var pierce: float = float(cfg["armor_pierce"])
	if bool(inf.get("adds_pierce", false)):
		pierce = maxf(pierce, 0.78)
	var base_splash: float = maxf(float(cfg.get("splash", 0.0)), float(inf.get("adds_splash", 0.0)))
	var splash: float = base_splash * (_game_state.splash_mult + _game_state.syn_splash_bonus)
	var impact_pos := _target_pos + Vector2(0, 18.0)

	if splash > 0.0:
		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is EnemyEntity) or node.is_dead:
				continue
			var enemy_node: EnemyEntity = node
			if enemy_node.is_flying and not bool(cfg["targets_air"]) and inf.is_empty():
				continue
			var d: float = enemy_node.position.distance_to(impact_pos)
			if d <= splash:
				var falloff := lerpf(1.0, 0.65, d / maxf(1.0, splash))
				var final_d := damage * falloff
				if tower_id == "frost_ballista":
					if enemy_node.is_flying:
						final_d *= float(cfg.get("air_bonus", 1.5))
					if enemy_node.is_boss and enemy_node.slow_timer > 0.0:
						final_d *= 1.45
				enemy_node.take_damage(final_d, pierce, _dmg_tag(), true, extra_crit, _source_tower)
				if not enemy_node.is_dead:
					_apply_status(enemy_node, cfg, inf)
	else:
		if _target != null and is_instance_valid(_target) and not _target.is_dead:
			var final_dmg := damage
			if (tower_id == "ballista_tower" or tower_id == "storm_ballista") and _target.is_flying:
				final_dmg *= float(cfg.get("air_bonus", 1.4))
			var eff_crit := 1.0 if (tower_id == "storm_ballista" and is_sig_proc) else extra_crit
			_target.take_damage(final_dmg, pierce, _dmg_tag(), true, eff_crit, _source_tower)
			if not _target.is_dead:
				_apply_status(_target, cfg, inf)

	# Hybrid Storm Ballista OR Lightning-Infused Universal Fusion chain lightning!
	if tower_id == "storm_ballista":
		var extra_j := 4 if is_sig_proc else 0
		if is_sig_proc:
			_audio.play("hybrid_proc", -6.0, 0.06)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, 115.0, Color(0.52, 0.90, 1.0, 0.96), 0.36, 5.0)
			VfxBurst.spawn_popup(_vfx_parent, impact_pos + Vector2(0, -64.0), Loc.t("ŞİMŞEK DELİCİ!", "ARC SURGE!"), Color(0.62, 0.92, 1.0), 19, true)
		_storm_ballista_arc(impact_pos, int(cfg["chain_count"][level]) + _game_state.chain_bonus + extra_j, float(cfg["chain_range"]) * (1.25 if is_sig_proc else 1.0), 0.72 if is_sig_proc else 0.52)
	elif bool(inf.get("adds_chain", false)):
		_storm_ballista_arc(impact_pos, 2 + _game_state.chain_bonus, 185.0, 0.45)

	# Visual impact VFX
	match tower_id:
		"stone_outpost":
			VfxBurst.spawn_rock_shatter(_vfx_parent, impact_pos, false)
			_audio.play("hit", -11.0, 0.12)
		"fire_tower":
			VfxBurst.spawn_fire_explosion(_vfx_parent, impact_pos, _game_state.splash_mult)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(1.0, 0.45, 0.12, 0.75), 0.30, 4.0)
			_camera.add_trauma(0.28)
		"inferno_catapult":
			VfxBurst.spawn_fire_explosion(_vfx_parent, impact_pos, 1.35 * _game_state.splash_mult)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(1.0, 0.38, 0.10, 0.90), 0.38, 6.0)
			_audio.play("boom", -5.0, 0.06)
			if is_sig_proc:
				# Hybrid Inferno Catapult Signature: Splits into 3 mini-meteors carpeting nearby enemies!
				_audio.play("hybrid_proc", -6.0, 0.06)
				VfxBurst.spawn_popup(_vfx_parent, impact_pos + Vector2(0, -72.0), Loc.t("METEOR DUŞU!", "METEOR SHOWER!"), Color(1.0, 0.56, 0.18), 19, true)
				for mi in 3:
					var mang := float(mi) * TAU / 3.0 + randf_range(-0.3, 0.3)
					var mpos := impact_pos + Vector2(cos(mang), sin(mang)) * randf_range(75.0, 125.0)
					VfxBurst.spawn_fire_explosion(_vfx_parent, mpos, 0.85)
					VfxBurst.spawn_ring(_vfx_parent, mpos, 95.0, Color(1.0, 0.46, 0.14, 0.88), 0.32, 4.0)
					for en_n in get_tree().get_nodes_in_group("enemies"):
						if en_n is EnemyEntity and not en_n.is_dead and en_n.position.distance_to(mpos) <= 98.0:
							en_n.take_damage(damage * 0.55, 0.72, "fire", true, extra_crit, _source_tower)
							if not en_n.is_dead:
								en_n.apply_burn(float(cfg["burn_dps"][level]), float(cfg["burn_dur"]))
			_camera.add_trauma(0.56)
			_camera.add_kick(Vector2(0.0, 1.0), 18.0)
		"catapult_tower":
			VfxBurst.spawn_rock_shatter(_vfx_parent, impact_pos, true)
			VfxBurst.spawn_fire_explosion(_vfx_parent, impact_pos, 0.85 * _game_state.splash_mult)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(0.86, 0.68, 0.42, 0.8), 0.34, 5.0)
			_audio.play("boom", -7.0, 0.08)
			_camera.add_trauma(0.42)
			_camera.add_kick(Vector2(0.0, 1.0), 12.0)
		"plague_catapult":
			VfxBurst.spawn_rock_shatter(_vfx_parent, impact_pos, true)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(0.45, 1.0, 0.24, 0.90), 0.45, 5.5)
			if is_sig_proc:
				# Hybrid Plague Catapult Signature: Leaves a persistent 4.5s bubbling Acid Bog Pool!
				_audio.play("hybrid_proc", -6.0, 0.06)
				VfxBurst.spawn_popup(_vfx_parent, impact_pos + Vector2(0, -70.0), Loc.t("ZEHİRLİ GÖL!", "TOXIC BOG!"), Color(0.48, 1.0, 0.28), 19, true)
				VfxBurst.spawn_acid_bog(_vfx_parent, impact_pos, splash * 0.85, float(cfg["acid_dps"][level]) * 1.15, float(cfg["acid_vuln"][level]), 4.5, _source_tower)
			else:
				_spawn_acid_puddle(impact_pos, splash * 0.82)
			_audio.play("boom", -6.5, 0.08)
			_camera.add_trauma(0.44)
		"ice_tower", "frost_ballista":
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, maxf(65.0, splash), Color(0.45, 0.92, 1.0, 0.88), 0.32, 4.5)
			VfxBurst.spawn_shrapnel(_vfx_parent, impact_pos, Color(0.55, 0.96, 1.0))
			_audio.play("ice_shot", -9.0, 0.08)
			if tower_id == "frost_ballista":
				_camera.add_trauma(0.24)
		"ballista_tower":
			VfxBurst.spawn_shrapnel(_vfx_parent, impact_pos, Color(1.0, 0.88, 0.55))
			_audio.play("hit", -8.0, 0.08)
			_camera.add_trauma(0.14)
		"acid_tower":
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(0.45, 1.0, 0.25, 0.85), 0.45, 4.5)
			_spawn_acid_puddle(impact_pos, splash * 0.75)
			_camera.add_trauma(0.16)
		"acid_inferno":
			VfxBurst.spawn_fire_explosion(_vfx_parent, impact_pos, 1.05 * _game_state.splash_mult)
			VfxBurst.spawn_ring(_vfx_parent, impact_pos, splash, Color(0.65, 1.0, 0.22, 0.92), 0.40, 5.0)
			_spawn_acid_puddle(impact_pos, splash * 0.72)
			_camera.add_trauma(0.38)
		"arcane_citadel", "rune_tower":
			VfxBurst.spawn_hit_sparks(_vfx_parent, impact_pos, inf.get("color", Color(1.0, 0.90, 0.32)))

	if not inf.is_empty():
		var ic: Color = inf["color"]
		VfxBurst.spawn_ring(_vfx_parent, impact_pos, maxf(54.0, splash * 0.85), Color(ic.r, ic.g, ic.b, 0.78), 0.28, 3.2)

func _storm_ballista_arc(origin: Vector2, max_j: int, rng: float, mult: float) -> void:
	var pts: Array[Vector2] = [origin + Vector2(0, -18)]
	var hit: Array[EnemyEntity] = []
	if _target != null and is_instance_valid(_target):
		hit.append(_target)
	var cur := origin
	for _i in max_j:
		var nxt: EnemyEntity = null
		var best_d := rng
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyEntity and not node.is_dead and not hit.has(node):
				var en: EnemyEntity = node
				var d: float = en.position.distance_to(cur)
				if d < best_d:
					best_d = d
					nxt = en
		if nxt == null:
			break
		hit.append(nxt)
		pts.append(nxt.position + Vector2(0, -24))
		nxt.take_damage(damage * mult, 0.9, "lightning", true, extra_crit, _source_tower)
		cur = nxt.position
	if pts.size() >= 2:
		VfxBurst.spawn_lightning_chain(_vfx_parent, pts, Color(0.55, 0.88, 1.0))
		_audio.play("lightning_zap", -9.0, 0.1)

func _dmg_tag() -> String:
	match tower_id:
		"fire_tower", "inferno_catapult", "acid_inferno": return "fire"
		"catapult_tower", "plague_catapult": return "catapult"
		"ice_tower", "frost_ballista": return "ice"
		"acid_tower": return "acid"
		"storm_ballista": return "lightning"
	if infused_id == "fire_tower": return "fire"
	if infused_id == "ice_tower": return "ice"
	if infused_id == "acid_tower": return "acid"
	if infused_id == "lightning_tower": return "lightning"
	if infused_id == "seismic_tower": return "seismic"
	return "normal"

func _apply_status(e: EnemyEntity, cfg: Dictionary, inf: Dictionary) -> void:
	if cfg.has("burn_dps"):
		e.apply_burn(float(cfg["burn_dps"][level]), float(cfg["burn_dur"]))
	if cfg.has("slow_factor"):
		e.apply_slow(float(cfg["slow_factor"][level]), float(cfg["slow_dur"][level]))
	if cfg.has("stun_dur"):
		e.apply_stun(float(cfg["stun_dur"][level]))
	if cfg.has("acid_vuln"):
		e.apply_acid(float(cfg["acid_vuln"][level]), float(cfg["acid_dps"][level]), float(cfg["acid_dur"]))

	if not inf.is_empty():
		if bool(inf.get("adds_burn", false)):
			e.apply_burn(14.0 + float(level) * 10.0, 3.4)
		if bool(inf.get("adds_slow", false)):
			e.apply_slow(0.36 + float(level) * 0.06, 2.8)
		if bool(inf.get("adds_acid", false)):
			e.apply_acid(0.28 + float(level) * 0.06, 12.0 + float(level) * 8.0, 4.2)
		if bool(inf.get("adds_stun", false)):
			e.apply_stun(0.42 + float(level) * 0.10)

func _spawn_acid_puddle(pos: Vector2, rad: float) -> void:
	var puddle := _AcidPuddle.new()
	puddle.position = pos
	puddle.radius = rad
	puddle.z_index = 12
	_vfx_parent.add_child(puddle)

class _AcidPuddle extends Node2D:
	var radius: float = 55.0
	var _t: float = 0.0
	const DUR := 2.4
	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var alpha := clampf(1.0 - (_t / DUR), 0.0, 1.0) * 0.44
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.65))
		draw_circle(Vector2.ZERO, radius, Color(0.32, 0.92, 0.18, alpha))
		draw_arc(Vector2.ZERO, radius * 0.88, 0.0, TAU, 32, Color(0.65, 1.0, 0.42, alpha * 1.4), 2.5, true)
