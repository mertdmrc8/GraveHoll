class_name EnemyEntity
extends Node2D

signal died(enemy: EnemyEntity, gold_reward: int)
signal reached_castle(enemy: EnemyEntity, lives_damage: int)
signal boss_summon_requested(pos: Vector2, wp_idx: int, waypoints: Array[Vector2], enemy_type: String, count: int)
signal boss_silence_requested(pos: Vector2, radius: float, duration: float)
signal enemy_split_requested(pos: Vector2, wp_idx: int, waypoints: Array[Vector2], child_type: String, count: int)
signal tower_hex_requested(pos: Vector2, radius: float, duration: float)

enum AnimState { WALK, ATTACK, HURT }

var enemy_id: String = "goblin_scout"
var display_name: String = "Goblin"
var max_hp: float = 60.0
var hp: float = 60.0
var max_shield: float = 0.0
var shield: float = 0.0
var base_speed: float = 95.0
var armor: float = 0.0
var magic_resist: float = 0.0
var phys_resist: float = 0.0
var slow_resist: float = 0.0
var gold_reward: int = 10
var lives_damage: int = 1
var is_flying: bool = false
var is_boss: bool = false
var is_golden: bool = false
var is_split_child: bool = false
var splits_into: String = ""
var split_count: int = 0
var disrupts_towers: bool = false
var berserk_sprint: bool = false
var stealth_timer: float = 0.0
var _sprint_triggered: bool = false
var _hex_cd: float = 4.2
var _combo_bounty_paid: bool = false
var _resist_pop_cd: float = 0.0
var boss_skill: String = ""
var is_enraged: bool = false
var heals_allies: bool = false
var is_dead: bool = false
var revive_hp_pct: float = 0.0
var _has_revived: bool = false
var phylactery_timer: float = 0.0
var _lich_phase: int = 1
var _audio_ref: AudioManager = null

# Path progress
var _waypoints: Array[Vector2] = []
var _wp_idx: int = 1
var path_progress: float = 0.0
var _lane_offset: Vector2 = Vector2.ZERO
var _move_dir := Vector2.RIGHT

# Status effects
var slow_timer: float = 0.0
var slow_factor: float = 0.0
var stun_timer: float = 0.0
var burn_timer: float = 0.0
var burn_dps: float = 0.0
var acid_timer: float = 0.0
var acid_vuln: float = 0.0
var acid_dps: float = 0.0
var blocked_by: Node = null

# Real 8-Frame Sprite-Sheet Animations (Frames 0..3 = Walk/Flap, Frames 4..7 = Attack Cleave!)
var anim_state: AnimState = AnimState.WALK
var _sprite: Sprite2D
var _shadow: Node2D
var _shader_mat: ShaderMaterial
var _flash_t: float = 0.0
var _spawn_t: float = 0.24
var _walk_t: float = 0.0
var _anim_phase: float = 0.0
var _prev_step_sign: float = 1.0
var _hurt_t: float = 0.0
var _hurt_jolt := Vector2.ZERO
var _attack_t: float = 0.0
var _attack_dur: float = 0.36
var _attack_dir := Vector2.RIGHT
var _heal_t: float = 2.6
var _boss_cd: float = 4.5
var _dot_tick: float = 0.0
var _base_scale := Vector2.ONE
var _death_scale := Vector2.ONE
var _single_tex: Texture2D = null
var _base_tint := Color.WHITE
var _sprite_height: float = 54.0
var _use_strip: bool = false
var _game_state: GameState
var _vfx_parent: Node

static var _hit_shader: Shader = null
static var _tex_cache: Dictionary = {}

func setup(p_id: String, waypoints: Array[Vector2], wave_scale: float, gs: GameState, vfx_parent: Node) -> void:
	enemy_id = p_id
	_waypoints = waypoints
	_game_state = gs
	_vfx_parent = vfx_parent
	var cfg: Dictionary = GameData.ENEMIES[p_id]
	display_name = cfg["name"]
	max_hp = float(cfg["hp"]) * wave_scale
	hp = max_hp
	var shield_ratio: float = float(cfg.get("shield_ratio", 0.0))
	if shield_ratio <= 0.0:
		if bool(cfg["boss"]):
			shield_ratio = 0.24
		elif p_id in ["dark_knight", "frost_lich", "obsidian_brute", "ice_troll", "iron_warden", "storm_gargoyle"]:
			shield_ratio = 0.28
	max_shield = max_hp * shield_ratio
	shield = max_shield
	base_speed = float(cfg["speed"])
	armor = float(cfg["armor"])
	magic_resist = float(cfg.get("magic_resist", 0.0))
	phys_resist = float(cfg.get("phys_resist", 0.0))
	slow_resist = float(cfg.get("slow_resist", 0.0))
	gold_reward = int(cfg["gold"])
	lives_damage = int(cfg["lives"])
	is_flying = bool(cfg["flying"])
	is_boss = bool(cfg["boss"])
	splits_into = str(cfg.get("splits_into", ""))
	split_count = int(cfg.get("split_count", 0))
	disrupts_towers = bool(cfg.get("disrupts_towers", false))
	berserk_sprint = bool(cfg.get("berserk_sprint", false))
	stealth_timer = float(cfg.get("stealth_time", 0.0))
	_hex_cd = randf_range(3.6, 5.4)
	is_golden = (not is_boss) and (not is_split_child) and (randf() < 0.06)
	if is_golden:
		gold_reward = int(round(float(gold_reward) * 3.0))
	boss_skill = str(cfg.get("boss_skill", ""))
	heals_allies = bool(cfg.get("heals_allies", false))
	revive_hp_pct = float(cfg.get("revive_hp_pct", 0.0))
	_has_revived = false
	phylactery_timer = 0.0
	_lich_phase = 1
	_audio_ref = get_tree().get_first_node_in_group("audio_mgr") as AudioManager if is_inside_tree() else null
	_sprite_height = float(cfg["height"])
	_base_tint = cfg["tint"]
	_lane_offset = Vector2(randf_range(-10.0, 10.0), randf_range(-12.0, 12.0))
	position = _waypoints[0] + _lane_offset
	_walk_t = randf() * TAU
	_anim_phase = randf() * 4.0

	_shadow = _GroundShadow.new()
	_shadow.radius_x = _sprite_height * (0.36 if not is_boss else 0.42)
	_shadow.radius_y = _sprite_height * 0.14
	_shadow.position = Vector2(0.0, 4.0)
	add_child(_shadow)

	# Cache single-frame texture for clean death collapse
	var single_path: String = cfg["sprite"]
	if not _tex_cache.has(single_path):
		_tex_cache[single_path] = load(single_path)
	_single_tex = _tex_cache[single_path]
	var d_sc := _sprite_height / maxf(1.0, float(_single_tex.get_height()))
	_death_scale = Vector2(d_sc, d_sc)

	# Load 8-frame horizontal Walk(0..3) + Attack(4..7) strip!
	_sprite = Sprite2D.new()
	var anim_path: String = str(cfg.get("anim", ""))
	if not anim_path.is_empty() and ResourceLoader.exists(anim_path):
		if not _tex_cache.has(anim_path):
			_tex_cache[anim_path] = load(anim_path)
		var strip_tex: Texture2D = _tex_cache[anim_path]
		_sprite.texture = strip_tex
		_sprite.hframes = 8
		_sprite.vframes = 1
		_sprite.frame = int(_anim_phase) % 4
		_use_strip = true
		# Inside each 240x240 cell, the character body spans ~168px tall
		var sc := _sprite_height / 168.0
		_base_scale = Vector2(sc, sc)
	else:
		_sprite.texture = _single_tex
		_use_strip = false
		_base_scale = _death_scale

	_sprite.scale = _base_scale
	_sprite.modulate = _base_tint
	_sprite.position = Vector2(0.0, -_sprite_height * 0.46 - (36.0 if is_flying else 0.0))

	if _hit_shader == null:
		_hit_shader = load("res://shaders/entity_outline.gdshader")
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = _hit_shader
	if is_boss:
		_shader_mat.set_shader_parameter("outline_strength", 0.92)
		_shader_mat.set_shader_parameter("outline_px", 3.2)
		var b_out := Color(0.28, 0.98, 0.56) if boss_skill == "lich_phylactery" else (Color(0.36, 0.92, 1.0) if boss_skill == "frost_nova" else Color(1.0, 0.34, 0.16))
		_shader_mat.set_shader_parameter("outline_color", b_out)
	elif is_golden:
		_shader_mat.set_shader_parameter("outline_strength", 0.96)
		_shader_mat.set_shader_parameter("outline_px", 2.8)
		_shader_mat.set_shader_parameter("outline_color", Color(1.0, 0.88, 0.22))
	elif max_shield > 0.0:
		_shader_mat.set_shader_parameter("outline_strength", 0.72)
		_shader_mat.set_shader_parameter("outline_px", 2.2)
		_shader_mat.set_shader_parameter("outline_color", Color(0.45, 0.84, 1.0))
	_sprite.material = _shader_mat
	add_child(_sprite)

func is_targetable() -> bool:
	return not is_dead and stealth_timer <= 0.0

func reveal_stealth() -> void:
	if stealth_timer <= 0.0:
		return
	stealth_timer = 0.0
	if _sprite != null:
		_sprite.modulate.a = 1.0
	if _vfx_parent != null:
		VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -_sprite_height * 0.4), 56.0, Color(0.76, 0.48, 1.0, 0.90), 0.28, 3.2)
		VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 12.0), Loc.t("AÇIĞA ÇIKTI!", "REVEALED!"), Color(0.84, 0.62, 1.0), 16, false)

func trigger_attack_lunge(target_pos: Vector2) -> void:
	if is_dead or stun_timer > 0.0:
		return
	anim_state = AnimState.ATTACK
	_attack_dur = 0.38
	_attack_t = _attack_dur
	var d := target_pos - position
	_attack_dir = d.normalized() if d.length_squared() > 1.0 else Vector2.RIGHT
	_sprite.flip_h = _attack_dir.x < -0.1
	if _vfx_parent != null:
		var slash_pos := position + _attack_dir * 26.0 + Vector2(0.0, -_sprite_height * 0.45)
		VfxBurst.spawn_slash_arc(_vfx_parent, slash_pos, _attack_dir.x >= 0.0, Color(1.0, 0.85, 0.55) if not is_boss else Color(1.0, 0.38, 0.18))

func _process(delta: float) -> void:
	if is_dead:
		return

	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_factor = 0.0
	if _resist_pop_cd > 0.0:
		_resist_pop_cd = maxf(0.0, _resist_pop_cd - delta)
	if stealth_timer > 0.0:
		stealth_timer = maxf(0.0, stealth_timer - delta)
		if stealth_timer <= 0.0:
			_sprite.modulate.a = 1.0
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -_sprite_height * 0.4), 52.0, Color(0.72, 0.45, 1.0, 0.85), 0.28, 3.0)
		else:
			_sprite.modulate.a = 0.34
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
	if phylactery_timer > 0.0:
		phylactery_timer = maxf(0.0, phylactery_timer - delta)
	if burn_timer > 0.0:
		burn_timer = maxf(0.0, burn_timer - delta)
	if acid_timer > 0.0:
		acid_timer = maxf(0.0, acid_timer - delta)
		if acid_timer <= 0.0:
			acid_vuln = 0.0

	_dot_tick += delta
	if _dot_tick >= 0.4:
		_dot_tick -= 0.4
		var dot := 0.0
		if burn_timer > 0.0: dot += burn_dps * 0.4
		if acid_timer > 0.0: dot += acid_dps * 0.4
		if dot > 0.0:
			take_damage(dot, 0.9, "dot", false, 0.0, null)
			if is_dead:
				return

	if heals_allies and stun_timer <= 0.0:
		_heal_t -= delta
		if _heal_t <= 0.0:
			_heal_t = 3.2
			_pulse_heal()

	# Elite Tower Hexer (B#7): periodically silences nearest 1 tower!
	if disrupts_towers and not is_boss and stun_timer <= 0.0:
		_hex_cd -= delta
		if _hex_cd <= 0.0:
			_hex_cd = 6.5
			trigger_attack_lunge(position + _move_dir * 45.0)
			tower_hex_requested.emit(position, 260.0, 2.2)

	# Berserk Sprint (B#8): surges +55% speed when below 50% HP!
	if berserk_sprint and not _sprint_triggered and hp <= max_hp * 0.50:
		_sprint_triggered = true
		base_speed *= 1.55
		if _vfx_parent != null:
			VfxBurst.spawn_ring(_vfx_parent, position, 82.0, Color(1.0, 0.28, 0.16, 0.92), 0.36, 4.5)
			VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 16.0), Loc.t("DEPAR!", "SPRINT!"), Color(1.0, 0.42, 0.22), 18, true)

	# Boss Special Abilities (#6 + Region 3 Frost King + Region 4 Multi-Phase Lich King!)
	if is_boss and not boss_skill.is_empty() and stun_timer <= 0.0:
		if boss_skill == "lich_phylactery":
			if _lich_phase == 1 and hp <= max_hp * 0.65:
				_lich_phase = 2
				phylactery_timer = 4.5
				if _vfx_parent != null:
					VfxBurst.spawn_ring(_vfx_parent, position, 220.0, Color(0.28, 0.98, 0.56, 0.96), 0.58, 7.5)
					VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 26.0), Loc.t("FAZ 2: FİLAKTERİ KALKANI!", "PHASE 2: PHYLACTERY SHIELD!"), Color(0.36, 1.0, 0.62), 22, true)
				boss_summon_requested.emit(position, _wp_idx, _waypoints, "swamp_wraith", 2)
				if _audio_ref != null:
					_audio_ref.play("boss_roar", -7.0, 0.04, 1.12)
			elif _lich_phase < 3 and hp <= max_hp * 0.30:
				_lich_phase = 3
				is_enraged = true
				base_speed *= 1.28
				if _vfx_parent != null:
					VfxBurst.spawn_ring(_vfx_parent, position, 250.0, Color(0.68, 0.32, 1.0, 0.96), 0.62, 8.0)
					VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 26.0), Loc.t("FAZ 3: ÖLÜM FIRTINASI!", "PHASE 3: DEATH STORM!"), Color(0.84, 0.44, 1.0), 23, true)
				boss_summon_requested.emit(position, _wp_idx, _waypoints, "bone_guard", 2)
				boss_silence_requested.emit(position, 390.0, 2.4)
				if _audio_ref != null:
					_audio_ref.play("boss_roar", -6.0, 0.04, 0.92)
		elif not is_enraged and hp <= max_hp * 0.50 and boss_skill in ["war_roar", "volcano_cataclysm", "frost_nova"]:
			is_enraged = true
			base_speed *= 1.30
			if _vfx_parent != null:
				var ring_col := Color(0.32, 0.88, 1.0, 0.95) if boss_skill == "frost_nova" else Color(1.0, 0.22, 0.14, 0.95)
				VfxBurst.spawn_ring(_vfx_parent, position, 185.0, ring_col, 0.5, 6.0)
		_boss_cd -= delta
		if _boss_cd <= 0.0:
			_trigger_boss_skill()

	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta * 6.5)
	_update_shader_visuals()

	var can_move := stun_timer <= 0.0 and (blocked_by == null or not is_instance_valid(blocked_by) or is_flying)
	if can_move:
		var spd := base_speed * _game_state.enemy_speed_mult * (1.0 - slow_factor)
		var step := spd * delta
		while step > 0.0 and _wp_idx < _waypoints.size():
			var target := _waypoints[_wp_idx] + _lane_offset
			var to_wp := target - position
			var dist := to_wp.length()
			if dist <= step:
				position = target
				path_progress += dist
				step -= dist
				_wp_idx += 1
			else:
				_move_dir = to_wp / dist
				position += _move_dir * step
				path_progress += step
				step = 0.0
				_sprite.flip_h = _move_dir.x < -0.15

		if _wp_idx >= _waypoints.size():
			if _vfx_parent != null and not _waypoints.is_empty():
				var end_pt: Vector2 = _waypoints[_waypoints.size() - 1]
				VfxBurst.spawn_slash_arc(_vfx_parent, end_pt + Vector2(-24, -28), true, Color(1.0, 0.30, 0.22))
			is_dead = true
			reached_castle.emit(self, lives_damage)
			queue_free()
			return

	# Multi-State Frame-Stepped + Articulated Animation Controller
	var base_y := -_sprite_height * 0.46 - (36.0 if is_flying else 0.0)
	var offset_x := 0.0
	var offset_y := 0.0
	var rot := 0.0
	var sx := 1.0
	var sy := 1.0

	var slow_scale := 1.0 - slow_factor * 0.55
	var stride_rate := (12.0 if base_speed > 130.0 else 9.2) * slow_scale
	var walk_fps := (9.5 if base_speed > 135.0 else (6.2 if is_boss else 7.8)) * slow_scale
	_walk_t += delta * (stride_rate if can_move else 3.2)

	if _spawn_t > 0.0:
		_spawn_t = maxf(0.0, _spawn_t - delta)
		var sp := 1.0 - (_spawn_t / 0.24)
		var pop := lerpf(0.28, 1.0, sp) + sin(sp * PI) * 0.16
		sx *= pop
		sy *= pop

	if is_flying:
		_anim_phase += delta * (walk_fps * 1.2)
		var flap := sin(_walk_t * 0.85)
		offset_y += flap * 10.5
		rot += cos(_walk_t * 0.85) * 0.07 + clampf(_move_dir.x * 0.06, -0.07, 0.07)
		sx *= 1.0 - flap * 0.055
		sy *= 1.0 + flap * 0.065
	elif can_move:
		_anim_phase += delta * walk_fps
		var s := sin(_walk_t)
		var step_hop := absf(s)
		# Expressive Kingdom Rush walk cycle: snappy stride squash-on-plant + stretch-at-apex + forward lean!
		offset_y -= step_hop * (8.2 if not is_boss else 5.4)
		var stride_squash := (1.0 - step_hop) * (0.09 if not is_boss else 0.06)
		sx *= 1.0 + stride_squash - step_hop * 0.04
		sy *= 1.0 - stride_squash + step_hop * 0.06
		rot += s * (0.075 if not is_boss else 0.045) + clampf(_move_dir.x * 0.04, -0.05, 0.05)
		var cur_sign := 1.0 if s >= 0.0 else -1.0
		if cur_sign != _prev_step_sign and _vfx_parent != null and randf() < (0.55 if is_boss else 0.34):
			VfxBurst.spawn_dust_puff(_vfx_parent, position + Vector2(0.0, 3.0))
		_prev_step_sign = cur_sign
	else:
		var breath := sin(_walk_t) * 0.045
		sx *= 1.0 + breath
		sy *= 1.0 - breath
		if stun_timer > 0.0:
			offset_x += sin(Time.get_ticks_msec() * 0.065) * 4.2
			rot += sin(Time.get_ticks_msec() * 0.045) * 0.08

	# Select exact Sprite-Sheet Frame (0..3 Walk/Flap, 4..7 Attack Cleave!)
	if _attack_t > 0.0:
		_attack_t = maxf(0.0, _attack_t - delta)
		var p := clampf(1.0 - (_attack_t / maxf(0.05, _attack_dur)), 0.0, 0.999)
		if _use_strip:
			_sprite.frame = 4 + clampi(int(p * 4.0), 0, 3)
		var lunge := 0.0
		if p < 0.28:
			var wp := p / 0.28
			lunge = -10.0 * wp
			sx *= lerpf(1.0, 0.88, wp)
			sy *= lerpf(1.0, 1.14, wp)
			rot -= (0.14 if _attack_dir.x >= 0.0 else -0.14) * wp
		elif p < 0.65:
			var sp := (p - 0.28) / 0.37
			lunge = lerpf(-10.0, 22.0, sin(sp * PI * 0.5))
			sx *= 1.16; sy *= 0.88
			rot += (0.16 if _attack_dir.x >= 0.0 else -0.16) * sin(sp * PI)
		else:
			lunge = lerpf(22.0, 0.0, (p - 0.65) / 0.35)
		offset_x += _attack_dir.x * lunge
		offset_y += _attack_dir.y * lunge * 0.38
		if _attack_t <= 0.0:
			anim_state = AnimState.WALK
	elif _use_strip:
		if can_move or is_flying:
			_sprite.frame = int(_anim_phase) % 4
		else:
			_sprite.frame = 0

	if _hurt_t > 0.0:
		_hurt_t = maxf(0.0, _hurt_t - delta)
		var hp_frac := _hurt_t / 0.18
		offset_x += _hurt_jolt.x * hp_frac
		offset_y += _hurt_jolt.y * hp_frac - hp_frac * 3.5
		sx *= 1.0 + 0.18 * hp_frac
		sy *= 1.0 - 0.15 * hp_frac
		rot -= 0.12 * hp_frac * (1.0 if not _sprite.flip_h else -1.0)
		if _hurt_t <= 0.0 and _attack_t <= 0.0:
			anim_state = AnimState.WALK

	_sprite.position = Vector2(offset_x, base_y + offset_y)
	_sprite.rotation = rot
	_sprite.scale = Vector2(_base_scale.x * sx, _base_scale.y * sy)
	_shadow.scale = Vector2(clampf(1.0 - absf(offset_y) * 0.012, 0.72, 1.15), 1.0)
	z_index = int(position.y / 10.0) + (30 if is_flying else 0)
	queue_redraw()

func _trigger_boss_skill() -> void:
	trigger_attack_lunge(position + _move_dir * 80.0)
	match boss_skill:
		"summon_skeletons":
			_boss_cd = 6.8
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 155.0, Color(0.72, 0.30, 1.0, 0.92), 0.45, 5.0)
			boss_summon_requested.emit(position, _wp_idx, _waypoints, "skeleton_warrior", 2)
		"war_roar":
			_boss_cd = 7.2
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 360.0, Color(1.0, 0.24, 0.18, 0.88), 0.50, 6.5)
			boss_silence_requested.emit(position, 360.0, 2.4)
		"volcano_cataclysm":
			_boss_cd = 7.0
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 380.0, Color(1.0, 0.36, 0.10, 0.95), 0.55, 7.0)
				VfxBurst.spawn_fire_explosion(_vfx_parent, position, 1.2)
			boss_silence_requested.emit(position, 380.0, 2.5)
			boss_summon_requested.emit(position, _wp_idx, _waypoints, "ash_imp", 2)
		"frost_nova":
			_boss_cd = 6.8
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 390.0, Color(0.38, 0.92, 1.0, 0.95), 0.58, 7.5)
				VfxBurst.spawn_shrapnel(_vfx_parent, position, Color(0.58, 0.96, 1.0))
			boss_silence_requested.emit(position, 390.0, 2.6)
			boss_summon_requested.emit(position, _wp_idx, _waypoints, "frost_goblin", 2)
		"lich_phylactery":
			_boss_cd = 6.2 if _lich_phase >= 3 else 7.2
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 360.0, Color(0.28, 0.98, 0.56, 0.95), 0.55, 7.0)
			boss_summon_requested.emit(position, _wp_idx, _waypoints, "plague_ghoul", 3 if _lich_phase >= 3 else 2)
			tower_hex_requested.emit(position, 340.0, 2.3)

func _pulse_heal() -> void:
	if _vfx_parent == null:
		return
	var healed := false
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyEntity and not node.is_dead:
			var en: EnemyEntity = node
			if en.position.distance_to(position) <= 185.0 and en.hp < en.max_hp:
				en.hp = minf(en.max_hp, en.hp + en.max_hp * 0.14)
				healed = true
	if healed:
		trigger_attack_lunge(position + _move_dir * 50.0)
		VfxBurst.spawn_ring(_vfx_parent, position, 165.0, Color(0.45, 1.0, 0.58, 0.7), 0.4, 3.0)

func _update_shader_visuals() -> void:
	_shader_mat.set_shader_parameter("flash_amount", _flash_t)
	if is_enraged:
		var ec := Color(0.32, 0.88, 1.0) if boss_skill == "frost_nova" else Color(1.0, 0.24, 0.18)
		_shader_mat.set_shader_parameter("status_tint", ec)
		_shader_mat.set_shader_parameter("status_strength", 0.42)
	elif acid_timer > 0.0:
		_shader_mat.set_shader_parameter("status_tint", Color(0.45, 1.0, 0.32))
		_shader_mat.set_shader_parameter("status_strength", 0.42)
	elif slow_timer > 0.0:
		_shader_mat.set_shader_parameter("status_tint", Color(0.35, 0.82, 1.0))
		_shader_mat.set_shader_parameter("status_strength", 0.45)
	elif burn_timer > 0.0:
		_shader_mat.set_shader_parameter("status_tint", Color(1.0, 0.48, 0.18))
		_shader_mat.set_shader_parameter("status_strength", 0.38)
	else:
		_shader_mat.set_shader_parameter("status_strength", 0.0)

func apply_slow(factor: float, duration: float) -> void:
	var resist := clampf(1.0 - slow_resist, 0.18, 1.0)
	var eff := factor * resist * (0.65 if is_boss else 1.0)
	slow_factor = maxf(slow_factor, clampf(eff, 0.0, 0.72))
	slow_timer = maxf(slow_timer, duration * resist * _game_state.cc_mult * (0.65 if is_boss else 1.0))

func apply_stun(duration: float) -> void:
	if is_flying:
		return
	var dur := duration * _game_state.cc_mult * (0.45 if is_boss else 1.0)
	stun_timer = maxf(stun_timer, dur)

func apply_burn(dps: float, duration: float) -> void:
	burn_dps = maxf(burn_dps, dps)
	burn_timer = maxf(burn_timer, duration)

func apply_acid(vuln: float, dps: float, duration: float) -> void:
	acid_vuln = maxf(acid_vuln, vuln)
	acid_dps = maxf(acid_dps, dps)
	acid_timer = maxf(acid_timer, duration)

func take_damage(raw_dmg: float, armor_pierce: float = 0.0, dmg_tag: String = "normal", allow_crit: bool = true, extra_crit: float = 0.0, source_tower = null) -> float:
	if is_dead:
		return 0.0

	var total_pierce := clampf(armor_pierce + _game_state.syn_pierce_bonus, 0.0, 1.0)
	var eff_armor := clampf(armor * (1.0 - total_pierce) * (1.0 - acid_vuln * 0.75), 0.0, 0.85)
	var dmg := raw_dmg * (1.0 - eff_armor)
	if phylactery_timer > 0.0:
		dmg *= 0.50
	if acid_timer > 0.0:
		dmg *= (1.0 + acid_vuln)

	# Damage-Type Resistances (B#5): Magic-Resistant Golems/Armored vs Physical-Resistant Shadows/Casters!
	var is_magic_dmg := dmg_tag in ["fire", "ice", "lightning", "acid", "dot"]
	var is_phys_dmg := dmg_tag in ["normal", "stone", "ballista", "catapult", "seismic"]
	if is_magic_dmg and magic_resist > 0.0:
		dmg *= (1.0 - magic_resist)
		if dmg_tag != "dot" and _resist_pop_cd <= 0.0 and _vfx_parent != null:
			_resist_pop_cd = 1.6
			VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 14.0), Loc.t("BÜYÜ DİR.!", "MAGIC RES!"), Color(0.78, 0.45, 1.0), 14, false)
	elif is_phys_dmg and phys_resist > 0.0:
		dmg *= (1.0 - phys_resist)
		if _resist_pop_cd <= 0.0 and _vfx_parent != null:
			_resist_pop_cd = 1.6
			VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 14.0), Loc.t("FİZİK DİR.!", "PHYS RES!"), Color(0.62, 0.90, 1.0), 14, false)

	# Elemental Combos with Smart Bounty Cap (A#1: +4g paid at most once per enemy!)
	var triggered_combo := false
	var combo_label := ""
	var combo_col := Color(1.0, 0.92, 0.36)
	if slow_timer > 0.0 and (dmg_tag == "seismic" or dmg_tag == "catapult"):
		dmg *= (1.0 + 0.60 * _game_state.combo_mult)
		triggered_combo = true
		combo_label = Loc.t("BUZ KIRILDI!", "SHATTER!")
		combo_col = Color(0.52, 0.96, 1.0)
	elif acid_timer > 0.0 and dmg_tag == "fire":
		dmg *= (1.0 + 0.55 * _game_state.combo_mult)
		triggered_combo = true
		combo_label = Loc.t("ASİT PATLAMASI!", "MELTDOWN!")
		combo_col = Color(0.76, 1.0, 0.28)
	elif slow_timer > 0.0 and dmg_tag == "lightning":
		dmg *= (1.0 + 0.45 * _game_state.combo_mult)
		apply_stun(0.45)
		triggered_combo = true
		combo_label = Loc.t("SÜPER İLETKEN!", "OVERLOAD!")
		combo_col = Color(0.68, 0.88, 1.0)

	if triggered_combo:
		_game_state.combos_triggered += 1
		var paid_now := not _combo_bounty_paid
		if paid_now:
			_combo_bounty_paid = true
			_game_state.add_gold(4)
		if _vfx_parent != null:
			VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -_sprite_height * 0.4), 72.0, combo_col, 0.30, 4.0)
			if paid_now:
				VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 22.0), "%s +4g" % combo_label, combo_col, 18, true)
				VfxBurst.spawn_gold_fountain(_vfx_parent, position + Vector2(0, -24.0), 2, false)
		if _game_state.combos_triggered >= 15 and _game_state.save_mgr != null:
			_game_state.save_mgr.try_unlock_achievement("combo_15")

	var is_crit := false
	if allow_crit and randf() < (_game_state.crit_chance + _game_state.syn_crit_bonus + extra_crit):
		is_crit = true
		dmg *= 1.85

	var actual_dmg := minf(hp + shield, dmg)
	if shield > 0.0:
		var absorbed := minf(shield, dmg)
		shield -= absorbed
		var rem := dmg - absorbed
		if shield <= 0.0 and _vfx_parent != null:
			VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -_sprite_height * 0.45), 62.0, Color(0.48, 0.88, 1.0, 0.92), 0.30, 4.0)
			if not is_boss and not is_golden:
				_shader_mat.set_shader_parameter("outline_strength", 0.0)
		hp -= rem
	else:
		hp -= dmg
	if source_tower != null and is_instance_valid(source_tower):
		source_tower.record_damage(actual_dmg, hp <= 0.0)

	_flash_t = 0.92 if dmg_tag != "dot" else 0.25

	if dmg_tag != "dot":
		anim_state = AnimState.HURT
		_hurt_t = 0.18
		_hurt_jolt = -_move_dir * (14.0 if is_crit and not is_boss else (10.0 if not is_boss else 5.0))
		if _vfx_parent != null:
			var spark_col := Color(1.0, 0.90, 0.35) if is_crit else Color(1.0, 0.55, 0.35)
			if dmg_tag == "ice": spark_col = Color(0.55, 0.95, 1.0)
			elif dmg_tag == "acid": spark_col = Color(0.55, 1.0, 0.28)
			elif dmg_tag == "lightning": spark_col = Color(0.65, 0.85, 1.0)
			VfxBurst.spawn_hit_sparks(_vfx_parent, position + Vector2(0, -_sprite_height * 0.48), spark_col)
			if is_crit:
				VfxBurst.spawn_crit_starburst(_vfx_parent, position + Vector2(0, -_sprite_height * 0.52))

	if _vfx_parent != null and _game_state.show_damage_numbers():
		if is_crit:
			VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height * 0.6), "%d!" % int(round(dmg)), Color(1.0, 0.86, 0.25), 21, true)
		elif dmg_tag != "dot" and dmg >= 16.0:
			VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height * 0.45), "%d" % int(round(dmg)), Color(0.98, 0.96, 0.92), 16, false)

	# Hybrid Frost Ballista Signature: Glacial Execute (<18% HP non-boss instant execute!)
	if hp > 0.0 and not is_boss and source_tower != null and is_instance_valid(source_tower) and source_tower.tower_id == "frost_ballista":
		if hp <= max_hp * 0.18:
			hp = 0.0
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -24.0), 86.0, Color(0.45, 0.96, 1.0, 0.96), 0.36, 5.5)
				VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 20.0), Loc.t("BUZUL İNFAZI!", "GLACIAL EXECUTE!"), Color(0.52, 0.96, 1.0), 19, true)
			if _audio_ref == null and is_inside_tree():
				_audio_ref = get_tree().get_first_node_in_group("audio_mgr") as AudioManager
			if _audio_ref != null:
				_audio_ref.play("hybrid_proc", -8.0, 0.08)

	if hp <= 0.0:
		# Region 4 Undead Reanimation: rises ONCE with revive_hp_pct HP!
		if revive_hp_pct > 0.05 and not _has_revived and not is_split_child:
			_has_revived = true
			hp = max_hp * revive_hp_pct
			stun_timer = 0.45
			_spawn_t = 0.28
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 84.0, Color(0.28, 0.98, 0.52, 0.95), 0.42, 5.0)
				VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 14.0), Loc.t("DİRİLDİ!", "REANIMATED!"), Color(0.36, 1.0, 0.58), 18, true)
			if _audio_ref == null and is_inside_tree():
				_audio_ref = get_tree().get_first_node_in_group("audio_mgr") as AudioManager
			if _audio_ref != null:
				_audio_ref.play("undead_revive", -6.0, 0.08)
			return dmg

		is_dead = true
		# Hybrid Acid Inferno Signature: Chain Chemical Detonation when dying with Acid + Burn!
		if acid_timer > 0.0 and burn_timer > 0.0 and is_inside_tree():
			var src_tw: TowerEntity = source_tower as TowerEntity
			var has_ai: bool = (src_tw != null and is_instance_valid(src_tw) and src_tw.tower_id == "acid_inferno")
			if not has_ai:
				for tw_n in get_tree().get_nodes_in_group("towers"):
					if tw_n is TowerEntity and tw_n.tower_id == "acid_inferno":
						has_ai = true
						break
			if has_ai:
				var det_dmg := clampf(max_hp * 0.25, 45.0, 950.0)
				if _vfx_parent != null:
					VfxBurst.spawn_ring(_vfx_parent, position, 150.0, Color(0.68, 1.0, 0.22, 0.95), 0.38, 6.0)
					VfxBurst.spawn_fire_explosion(_vfx_parent, position, 0.95)
					VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 22.0), Loc.t("ZİNCİR İNFİLAK!", "CHAIN BLAST!"), Color(0.76, 1.0, 0.26), 18, true)
				for en_n in get_tree().get_nodes_in_group("enemies"):
					if en_n is EnemyEntity and en_n != self and not en_n.is_dead and en_n.position.distance_to(position) <= 150.0:
						en_n.take_damage(det_dmg, 0.85, "fire", false, 0.0, source_tower)

		var reward := maxi(1, int(round(float(gold_reward) * _game_state.gold_mult)))
		if _vfx_parent != null:
			var dcol := Color(1.0, 0.88, 0.24) if is_golden else (Color(0.32, 0.98, 0.56) if boss_skill == "lich_phylactery" or revive_hp_pct > 0.0 else Color(1.0, 0.54, 0.14))
			if not is_golden:
				if slow_timer > 0.0: dcol = Color(0.36, 0.92, 1.0)
				elif acid_timer > 0.0: dcol = Color(0.48, 1.0, 0.26)
				elif dmg_tag == "lightning": dcol = Color(0.62, 0.84, 1.0)
			VfxBurst.spawn_death_collapse(_vfx_parent, position, _single_tex, _death_scale, _sprite.flip_h, _base_tint, _sprite_height, dcol)
			VfxBurst.spawn_death_shatter(_vfx_parent, position + Vector2(0, -_sprite_height * 0.4), dcol, is_boss)
			var coin_cnt := 16 if is_boss else (11 if is_golden else (6 if max_hp >= 550.0 else 3))
			VfxBurst.spawn_gold_fountain(_vfx_parent, position, coin_cnt, is_boss or is_golden)
			if is_golden:
				VfxBurst.spawn_ring(_vfx_parent, position + Vector2(0, -24.0), 125.0, Color(1.0, 0.88, 0.22, 0.95), 0.45, 5.5)
		if not is_split_child and not splits_into.is_empty() and split_count > 0:
			if _vfx_parent != null:
				VfxBurst.spawn_ring(_vfx_parent, position, 95.0, Color(0.95, 0.72, 0.28, 0.92), 0.38, 4.8)
				VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -_sprite_height - 10.0), Loc.t("BÖLÜNDÜ!", "SPLIT!"), Color(1.0, 0.76, 0.30), 19, true)
			enemy_split_requested.emit(position, _wp_idx, _waypoints, splits_into, split_count)
		if is_boss and _game_state.save_mgr != null:
			_game_state.save_mgr.try_unlock_achievement("boss_slayer")
			if enemy_id == "lich_king_boss":
				_game_state.save_mgr.try_unlock_achievement("lich_slayer")
		died.emit(self, reward)
		queue_free()
	return dmg

func _draw() -> void:
	var bar_w := 74.0 if is_boss else 44.0
	var bar_h := 8.5 if is_boss else 5.5
	var y_top := -_sprite_height - (42.0 if is_flying else 10.0)
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)

	draw_rect(Rect2(-bar_w * 0.5 - 1.5, y_top - 1.5, bar_w + 3.0, bar_h + 3.0), Color(0.06, 0.06, 0.08, 0.92))
	draw_rect(Rect2(-bar_w * 0.5, y_top, bar_w, bar_h), Color(0.18, 0.08, 0.08, 0.95))
	var fill_col := Color(0.98, 0.22, 0.20) if is_boss else Color(0.28, 0.88, 0.34).lerp(Color(0.95, 0.25, 0.22), 1.0 - ratio)
	draw_rect(Rect2(-bar_w * 0.5, y_top, bar_w * ratio, bar_h), fill_col)
	if shield > 0.0 and max_shield > 0.0:
		var s_ratio := clampf(shield / max_shield, 0.0, 1.0)
		draw_rect(Rect2(-bar_w * 0.5, y_top - 4.0, bar_w * s_ratio, 3.2), Color(0.46, 0.88, 1.0, 0.96))

	var pip_x := -18.0
	if magic_resist >= 0.40:
		# Vivid Purple Diamond = Magic Resistant!
		var dp := Vector2(pip_x, y_top - 6.5)
		draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -4.8), dp + Vector2(4.4, 0), dp + Vector2(0, 4.8), dp + Vector2(-4.4, 0)]), Color(0.76, 0.36, 1.0))
		pip_x += 10.0
	if phys_resist >= 0.40:
		# Spectral Cyan Ring = Physical Resistant!
		draw_circle(Vector2(pip_x, y_top - 6.5), 4.0, Color(0.18, 0.32, 0.48, 0.90))
		draw_arc(Vector2(pip_x, y_top - 6.5), 4.0, 0.0, TAU, 12, Color(0.62, 0.94, 1.0), 1.8, true)
		pip_x += 10.0
	if armor >= 0.30 and acid_timer <= 0.0:
		draw_circle(Vector2(pip_x, y_top - 6.0), 3.6, Color(0.75, 0.82, 0.92)); pip_x += 9.0
	if acid_timer > 0.0:
		draw_circle(Vector2(pip_x, y_top - 6.0), 3.8, Color(0.45, 1.0, 0.25)); pip_x += 9.0
	if slow_timer > 0.0:
		draw_circle(Vector2(pip_x, y_top - 6.0), 3.8, Color(0.35, 0.88, 1.0)); pip_x += 9.0
	if burn_timer > 0.0:
		draw_circle(Vector2(pip_x, y_top - 6.0), 3.8, Color(1.0, 0.45, 0.14)); pip_x += 9.0
	if stun_timer > 0.0:
		draw_circle(Vector2(pip_x, y_top - 6.0), 4.2, Color(1.0, 0.92, 0.22))
		# Orbiting golden stun stars above head!
		var st_t := float(Time.get_ticks_msec()) * 0.008
		for si in 3:
			var ang := st_t + float(si) * TAU / 3.0
			var sp := Vector2(cos(ang) * 18.0, y_top - 14.0 + sin(ang) * 5.0)
			draw_circle(sp, 3.6, Color(1.0, 0.92, 0.24, 0.95))
			draw_circle(sp, 1.6, Color(1.0, 1.0, 0.85))

	# Live animated status effect overlays (flames, acid bubbles, frost crystals, golden treasure aura!)
	var fx_t := float(Time.get_ticks_msec()) * 0.006
	if is_golden:
		draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.45))
		var pulse_r := _sprite_height * (0.42 + 0.05 * sin(fx_t * 2.2))
		draw_circle(Vector2.ZERO, pulse_r, Color(1.0, 0.86, 0.18, 0.22))
		draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 22, Color(1.0, 0.90, 0.28, 0.85), 2.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for gi in 4:
			var ang := fx_t * 1.4 + float(gi) * TAU * 0.25
			var gp := Vector2(cos(ang) * 20.0, -_sprite_height * 0.52 + sin(ang * 1.3) * 14.0)
			var twk := 0.55 + 0.45 * sin(fx_t * 3.5 + float(gi) * 1.7)
			draw_line(gp + Vector2(-4.5 * twk, 0.0), gp + Vector2(4.5 * twk, 0.0), Color(1.0, 0.96, 0.65, 0.92), 2.0, true)
			draw_line(gp + Vector2(0.0, -4.5 * twk), gp + Vector2(0.0, 4.5 * twk), Color(1.0, 0.96, 0.65, 0.92), 2.0, true)
	if burn_timer > 0.0:
		for fi in 3:
			var cyc := fmod(fx_t * 0.9 + float(fi) * 0.33, 1.0)
			var fp := Vector2(sin(fx_t * 1.4 + float(fi) * 2.2) * 14.0, -_sprite_height * 0.25 - cyc * 28.0)
			draw_circle(fp, (1.0 - cyc) * 4.5, Color(1.0, 0.52, 0.12, (1.0 - cyc) * 0.88))
	if acid_timer > 0.0:
		for ai in 2:
			var cyc := fmod(fx_t * 0.75 + float(ai) * 0.5, 1.0)
			var ap := Vector2(cos(fx_t + float(ai) * 3.1) * 12.0, -_sprite_height * 0.20 - cyc * 24.0)
			draw_circle(ap, 2.5 + sin(cyc * PI) * 2.0, Color(0.45, 1.0, 0.24, (1.0 - cyc) * 0.85))
	if stealth_timer > 0.0:
		for si in 3:
			var ang := fx_t * 2.2 + float(si) * TAU / 3.0
			var sp := Vector2(cos(ang) * 18.0, -_sprite_height * 0.45 + sin(ang) * 10.0)
			draw_circle(sp, 4.2, Color(0.62, 0.32, 0.95, 0.55))
	if _sprint_triggered:
		draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, _sprite_height * 0.40, 0.0, TAU, 18, Color(1.0, 0.28, 0.16, 0.88), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if slow_timer > 0.0 and not is_flying:
		draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, _sprite_height * 0.36, 0.0, TAU, 18, Color(0.48, 0.92, 1.0, 0.72), 2.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if phylactery_timer > 0.0:
		var pp := 0.72 + 0.28 * sin(fx_t * 3.5)
		var shield_c := Vector2(0.0, -_sprite_height * 0.48)
		draw_circle(shield_c, _sprite_height * 0.56, Color(0.24, 0.96, 0.56, 0.20 * pp))
		draw_arc(shield_c, _sprite_height * 0.56, 0.0, TAU, 28, Color(0.38, 1.0, 0.66, 0.92 * pp), 4.2, true)
		draw_arc(shield_c, _sprite_height * 0.63, fx_t, fx_t + PI * 1.4, 24, Color(0.72, 0.36, 1.0, 0.80 * pp), 2.4, true)

class _GroundShadow extends Node2D:
	var radius_x: float = 20.0
	var radius_y: float = 8.0
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, radius_y / maxf(1.0, radius_x)))
		draw_circle(Vector2.ZERO, radius_x, Color(0.05, 0.08, 0.04, 0.42))
