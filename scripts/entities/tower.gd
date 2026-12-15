class_name TowerEntity
extends Node2D

enum TargetMode { FIRST, STRONG, WEAK, CLOSEST, ARMORED }

var tower_id: String = "stone_outpost"
var infused_id: String = "" # Universal Elemental Fusion donor trait!
var pad_index: int = -1
var level: int = 0
var target_mode: TargetMode = TargetMode.FIRST
var total_invested: int = 0
var is_selected: bool = false

# Tower DPS & MVP Stats (#8)
var total_damage_dealt: float = 0.0
var total_kills: int = 0
var time_alive: float = 0.0

# Boss Silence / Freeze Debuff (#6)
var silence_timer: float = 0.0

# Rune aura bonuses
var aura_speed_bonus: float = 0.0
var aura_crit_bonus: float = 0.0
var rune_links: Array[Vector2] = []

var _cooldown: float = 0.0
var _aura_pulse_cd: float = 0.0
var _pulse_t: float = 0.0
var _muzzle_flash_t: float = 0.0
var _last_aim_dir := Vector2.RIGHT
var _base_rest_pos := Vector2.ZERO
var _base_modulate := Color.WHITE
var _base_sprite: Sprite2D
var _top_sprite: Sprite2D
var _outline_mat: ShaderMaterial
var _base_scale := Vector2.ONE
var _game_state: GameState
var _audio: AudioManager
var _vfx_parent: Node
var _proj_parent: Node
var _camera: CameraFeel

static var _tex_cache: Dictionary = {}
static var _outline_shader: Shader = null

func setup(p_id: String, p_pad_idx: int, gs: GameState, audio: AudioManager, vfx_p: Node, proj_p: Node, cam: CameraFeel) -> void:
	tower_id = p_id
	pad_index = p_pad_idx
	_game_state = gs
	_audio = audio
	_vfx_parent = vfx_p
	_proj_parent = proj_p
	_camera = cam
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	total_invested = int(cfg["cost"])

	_base_sprite = Sprite2D.new()
	if _outline_shader == null:
		_outline_shader = load("res://shaders/entity_outline.gdshader")
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = _outline_shader
	_base_sprite.material = _outline_mat
	add_child(_base_sprite)

	_top_sprite = Sprite2D.new()
	_top_sprite.visible = false
	add_child(_top_sprite)

	_refresh_visuals()
	_play_pop_anim()
	z_index = int(position.y / 10.0) + 2

func get_display_name() -> String:
	var base_name: String = Loc.tr_str(GameData.TOWERS[tower_id]["name"])
	if not infused_id.is_empty() and GameData.INFUSIONS.has(infused_id):
		return "%s %s" % [Loc.tr_str(GameData.INFUSIONS[infused_id]["prefix"]), base_name]
	return base_name

func get_infusion_cfg() -> Dictionary:
	if not infused_id.is_empty() and GameData.INFUSIONS.has(infused_id):
		return GameData.INFUSIONS[infused_id]
	return {}

func record_damage(dmg: float, killed: bool) -> void:
	total_damage_dealt += dmg
	if killed:
		total_kills += 1

func get_dps() -> float:
	if time_alive < 1.0:
		return total_damage_dealt
	return total_damage_dealt / time_alive

func apply_silence(duration: float) -> void:
	silence_timer = maxf(silence_timer, duration)
	queue_redraw()

func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func is_hybrid() -> bool:
	return bool(GameData.TOWERS[tower_id].get("is_hybrid", false))

func is_infused() -> bool:
	return not infused_id.is_empty()

func is_legendary_tier() -> bool:
	return level >= 3

func is_aura_provider() -> bool:
	return GameData.TOWERS[tower_id].has("aura_speed_bonus")

func _refresh_visuals() -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var sprites: Array = cfg["sprites"]
	var tex: Texture2D = _get_tex(sprites[mini(level, sprites.size() - 1)])
	_base_sprite.texture = tex

	var target_h: float = float(cfg["target_height"]) * (1.0 + float(level) * 0.075)
	var sc := target_h / maxf(1.0, float(tex.get_height()))
	_base_scale = Vector2(sc, sc)
	_base_sprite.scale = _base_scale
	_base_rest_pos = Vector2(0.0, -target_h * 0.34)
	_base_sprite.position = _base_rest_pos
	if is_legendary_tier():
		_base_modulate = Color(1.12, 1.06, 0.92)
	elif is_infused():
		var ic: Color = GameData.INFUSIONS[infused_id]["color"]
		_base_modulate = Color.WHITE.lerp(ic, 0.24)
	else:
		_base_modulate = Color.WHITE
	_base_sprite.modulate = _base_modulate

	if cfg.has("top_sprites"):
		var tops: Array = cfg["top_sprites"]
		var top_tex: Texture2D = _get_tex(tops[mini(level, tops.size() - 1)])
		_top_sprite.texture = top_tex
		_top_sprite.scale = _base_scale * 0.92
		_top_sprite.position = Vector2(0.0, -target_h * 0.58)
		_top_sprite.visible = true
	else:
		_top_sprite.visible = false
	_update_outline_shader()
	queue_redraw()

func _update_outline_shader() -> void:
	if _outline_mat == null:
		return
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	if is_selected:
		_outline_mat.set_shader_parameter("outline_strength", 0.95)
		_outline_mat.set_shader_parameter("outline_px", 3.0)
		_outline_mat.set_shader_parameter("outline_color", Color(1.0, 0.92, 0.36))
	elif is_legendary_tier():
		_outline_mat.set_shader_parameter("outline_strength", 0.85)
		_outline_mat.set_shader_parameter("outline_px", 2.8)
		_outline_mat.set_shader_parameter("outline_color", Color(1.0, 0.84, 0.22))
	elif is_hybrid():
		_outline_mat.set_shader_parameter("outline_strength", 0.72)
		_outline_mat.set_shader_parameter("outline_px", 2.4)
		_outline_mat.set_shader_parameter("outline_color", cfg["color"])
	elif is_infused():
		_outline_mat.set_shader_parameter("outline_strength", 0.72)
		_outline_mat.set_shader_parameter("outline_px", 2.4)
		_outline_mat.set_shader_parameter("outline_color", GameData.INFUSIONS[infused_id]["color"])
	else:
		_outline_mat.set_shader_parameter("outline_strength", 0.0)

func _play_pop_anim() -> void:
	scale = Vector2(0.45, 0.45)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _play_fire_recoil(target_pos: Vector2 = Vector2.ZERO) -> void:
	if target_pos != Vector2.ZERO:
		var d := target_pos - position
		if d.length_squared() > 1.0:
			_last_aim_dir = d.normalized()
	_muzzle_flash_t = 0.16

	if tower_id == "seismic_tower" or tower_id == "magma_fissure":
		# Dramatic Seismic Jump-Up & Ground-Pound Slam animation!
		var tw_slam := create_tween()
		tw_slam.set_parallel(true)
		tw_slam.tween_property(_base_sprite, "position", _base_rest_pos + Vector2(0.0, -15.0), 0.08).set_ease(Tween.EASE_OUT)
		tw_slam.tween_property(_base_sprite, "scale", Vector2(_base_scale.x * 0.90, _base_scale.y * 1.15), 0.08).set_ease(Tween.EASE_OUT)
		tw_slam.chain().set_parallel(true)
		tw_slam.tween_property(_base_sprite, "position", _base_rest_pos + Vector2(0.0, 5.0), 0.06).set_ease(Tween.EASE_IN)
		tw_slam.tween_property(_base_sprite, "scale", Vector2(_base_scale.x * 1.22, _base_scale.y * 0.78), 0.06).set_ease(Tween.EASE_IN)
		tw_slam.chain().set_parallel(true)
		tw_slam.tween_property(_base_sprite, "position", _base_rest_pos, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_slam.tween_property(_base_sprite, "scale", _base_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return

	# Directional recoil kickback + facing tilt + squash-and-stretch + bright weapon flash!
	var kick := -_last_aim_dir * 9.0
	var tilt := clampf(_last_aim_dir.x * 0.065, -0.07, 0.07)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_base_sprite, "scale", Vector2(_base_scale.x * 1.16, _base_scale.y * 0.85), 0.055).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "position", _base_rest_pos + kick, 0.055).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "rotation", tilt, 0.055).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "modulate", _base_modulate * 1.28, 0.055)
	tw.chain().set_parallel(true)
	tw.tween_property(_base_sprite, "scale", _base_scale, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "position", _base_rest_pos, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "rotation", 0.0, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_base_sprite, "modulate", _base_modulate, 0.17)
	if _top_sprite.visible:
		var tw2 := create_tween()
		tw2.tween_property(_top_sprite, "rotation", -0.55, 0.06)
		tw2.tween_property(_top_sprite, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func get_damage() -> float:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var base_dmg := float(cfg["damage"][level])
	if base_dmg <= 0.0 and is_infused():
		# Infused Rune Tower gains arcane bolt damage!
		base_dmg = 34.0 + float(level) * 24.0
	var mult := _game_state.dmg_mult + _game_state.syn_dmg_bonus
	if is_hybrid() or is_legendary_tier():
		mult *= _game_state.hybrid_dmg_mult
	var inf := get_infusion_cfg()
	if not inf.is_empty():
		mult *= (1.0 + float(inf.get("dmg_bonus", 0.0)))
	return base_dmg * mult

func get_fire_rate() -> float:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var base_rate := float(cfg["fire_rate"][level])
	if base_rate <= 0.0 and is_infused():
		base_rate = 1.45 + float(level) * 0.30
	var inf := get_infusion_cfg()
	var inf_spd: float = float(inf.get("spd_bonus", 0.0))
	return base_rate * (_game_state.spd_mult + _game_state.syn_spd_bonus + aura_speed_bonus + inf_spd)

func get_range() -> float:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var inf := get_infusion_cfg()
	var inf_rng: float = float(inf.get("rng_bonus", 0.0))
	return float(cfg["range"][level]) * (_game_state.rng_mult + _game_state.syn_rng_bonus + inf_rng)

func get_extra_crit() -> float:
	var inf := get_infusion_cfg()
	return aura_crit_bonus + float(inf.get("crit_bonus", 0.0))

func can_upgrade() -> bool:
	return level < 2

func get_upgrade_cost() -> int:
	if not can_upgrade():
		return 0
	return int(GameData.TOWERS[tower_id]["upgrade_costs"][level])

func get_sell_value() -> int:
	return int(round(float(total_invested) * 0.65))

func upgrade() -> void:
	if not can_upgrade():
		return
	total_invested += get_upgrade_cost()
	level += 1
	_refresh_visuals()
	_play_pop_anim()
	_audio.play("upgrade", -4.0, 0.04)
	VfxBurst.spawn_ring(_vfx_parent, position, 82.0, Color(1.0, 0.88, 0.32, 0.9), 0.38, 4.0)

func _resolve_donor_element() -> String:
	if GameData.INFUSIONS.has(tower_id):
		return tower_id
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	if cfg.has("recipe"):
		var rec: Array = cfg["recipe"]
		if not rec.is_empty() and GameData.INFUSIONS.has(rec[0]):
			return str(rec[0])
	return "rune_tower"

func get_merge_info(other: TowerEntity) -> Dictionary:
	if other == null or other == self:
		return {"valid": false}

	# 1. Same tower type: Tier Merge (with Forge Gold Cost!)
	if tower_id == other.tower_id:
		var top_lvl := maxi(level, other.level)
		if top_lvl < 3:
			var nxt := top_lvl + 1
			var forge_cost := 80 if nxt == 3 else (50 if nxt == 2 else 30)
			var lbl := ("SVY 4 EFSANEVİ! (-%dg)" % forge_cost) if nxt == 3 else ("SVY %d MERGE (-%dg)" % [nxt + 1, forge_cost])
			var keep_inf := other.infused_id if not other.infused_id.is_empty() else infused_id
			return {
				"valid": true, "kind": "tier", "result_id": tower_id, "result_level": nxt,
				"infusion_id": keep_inf, "cost": forge_cost, "label": lbl, "color": Color(1.0, 0.86, 0.22),
			}
		return {"valid": false}

	# 2. Dedicated 8 Signature Hybrid Recipes (65g Forge Cost — NEVER downgrades level!)
	var hid := GameData.find_hybrid_recipe(tower_id, other.tower_id)
	if not hid.is_empty():
		var hname: String = GameData.TOWERS[hid]["name"]
		var res_lvl := mini(3, maxi(level, other.level))
		return {
			"valid": true, "kind": "hybrid", "result_id": hid, "result_level": res_lvl,
			"infusion_id": "", "cost": 65, "label": "HİBRİT: %s (-65g)" % hname, "color": Color(0.42, 0.94, 1.0),
		}

	# 3. UNIVERSAL ELEMENTAL FUSION (45g Forge Cost — STRICTLY forbids no-op / wasted merges!)
	var donor_elem := _resolve_donor_element()
	if donor_elem == other.tower_id and GameData.INFUSIONS.has(infused_id):
		donor_elem = infused_id
	var top_lvl := maxi(level, other.level)
	var res_lvl := top_lvl
	if other.infused_id.is_empty():
		# Fresh infusion onto an uninfused tower (always grants a brand-new element!)
		res_lvl = top_lvl
	else:
		# Target is already infused: ONLY valid if it strictly advances tier (up to Lv.4)!
		if top_lvl >= 3:
			return {"valid": false}
		res_lvl = top_lvl + 1

	# Final mathematical guard: NEVER allow a merge that leaves level AND infusion unchanged!
	if res_lvl <= other.level and donor_elem == other.infused_id:
		return {"valid": false}

	var inf_cfg: Dictionary = GameData.INFUSIONS[donor_elem]
	var other_name: String = GameData.TOWERS[other.tower_id]["name"]
	var lvl_tag := (" Sv.%d" % (res_lvl + 1)) if res_lvl > other.level else ""
	return {
		"valid": true,
		"kind": "infusion",
		"result_id": other.tower_id,
		"result_level": res_lvl,
		"infusion_id": donor_elem,
		"cost": 45,
		"label": "FÜZYON: %s %s%s (-45g)" % [inf_cfg["prefix"], other_name, lvl_tag],
		"color": inf_cfg["color"],
	}

func apply_merge_result(new_id: String, new_level: int, donor_invested: int, new_infusion: String = "") -> void:
	tower_id = new_id
	level = clampi(new_level, 0, 3)
	infused_id = new_infusion
	total_invested += donor_invested
	_refresh_visuals()
	_play_pop_anim()
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var is_leg := is_legendary_tier()
	_audio.play("card_pick", -2.5, 0.03)
	_audio.play("upgrade", -3.5, 0.05)
	_camera.add_trauma(0.66 if is_leg else 0.48)
	_camera.add_kick(Vector2(0.0, -1.0), 16.0 if is_leg else 10.0)

	var burst_col: Color = Color(1.0, 0.86, 0.22) if is_leg else cfg["color"]
	if is_infused():
		burst_col = GameData.INFUSIONS[infused_id]["color"]
	VfxBurst.spawn_merge_burst(_vfx_parent, position, burst_col, is_leg)

	# Trigger Merge / Hybrid Achievements & Discovery Book!
	if _game_state.save_mgr != null:
		if is_leg:
			_game_state.save_mgr.try_unlock_achievement("legendary_4")
		if is_hybrid():
			_game_state.save_mgr.discover_hybrid(tower_id)
			_game_state.save_mgr.try_unlock_achievement("first_hybrid")
			_game_state.hybrids_built_this_run[tower_id] = true
			if _game_state.hybrids_built_this_run.size() >= 3:
				_game_state.save_mgr.try_unlock_achievement("three_hybrids")

func cycle_target_mode() -> void:
	target_mode = ((int(target_mode) + 1) % 5) as TargetMode

func get_target_mode_label() -> String:
	match target_mode:
		TargetMode.FIRST: return Loc.tr_str("Öndeki")
		TargetMode.STRONG: return Loc.tr_str("En Güçlü")
		TargetMode.WEAK: return Loc.tr_str("En Zayıf")
		TargetMode.CLOSEST: return Loc.tr_str("En Yakın")
		TargetMode.ARMORED: return Loc.tr_str("En Zırhlı")
	return Loc.tr_str("Öndeki")

func _process(delta: float) -> void:
	if _game_state.is_game_over or _game_state.is_in_menu:
		return

	if _game_state.wave_active:
		time_alive += delta
	_pulse_t += delta
	if _muzzle_flash_t > 0.0:
		_muzzle_flash_t = maxf(0.0, _muzzle_flash_t - delta)

	if silence_timer > 0.0:
		silence_timer = maxf(0.0, silence_timer - delta)
		queue_redraw()
		return

	if is_aura_provider():
		if tower_id == "rune_tower" or tower_id == "arcane_citadel":
			_base_sprite.position.y = _base_rest_pos.y + sin(_pulse_t * 3.0) * 3.8
		_aura_pulse_cd -= delta
		if _aura_pulse_cd <= 0.0:
			_aura_pulse_cd = 2.2
			if not rune_links.is_empty():
				VfxBurst.spawn_ring(_vfx_parent, position, get_range(), Color(1.0, 0.85, 0.25, 0.35), 0.65, 3.0)
				_audio.play("rune_pulse", -15.0, 0.05)
		queue_redraw()
		# Uninfused Rune Tower only buffs allies; an Infused Rune Tower ALSO attacks!
		if tower_id == "rune_tower" and not is_infused():
			return

	# Live archetype idle animations & muzzle flashes redraw smoothly
	queue_redraw()

	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown > 0.0:
		return

	var target := _find_target()
	if target == null:
		return

	_fire_at(target)
	_cooldown = 1.0 / maxf(0.15, get_fire_rate())

func _find_target() -> EnemyEntity:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var can_hit_air: bool = bool(cfg["targets_air"]) or is_infused()
	var rng := get_range()
	var best: EnemyEntity = null
	var best_score := -1.0e9

	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is EnemyEntity) or not node.is_targetable():
			continue
		var enemy_node: EnemyEntity = node
		if enemy_node.is_flying and not can_hit_air:
			continue
		if enemy_node.position.distance_to(position) > rng:
			continue
		var score := 0.0
		match target_mode:
			TargetMode.FIRST: score = enemy_node.path_progress
			TargetMode.STRONG: score = enemy_node.hp + enemy_node.shield + enemy_node.path_progress * 0.02
			TargetMode.WEAK: score = 1.0e6 - (enemy_node.hp + enemy_node.shield) + enemy_node.path_progress * 0.01
			TargetMode.CLOSEST: score = 1.0e5 - enemy_node.position.distance_to(position)
			TargetMode.ARMORED: score = enemy_node.armor * 1000.0 + enemy_node.hp * 0.2 + enemy_node.path_progress * 0.01
		if (tower_id == "ballista_tower" or tower_id == "storm_ballista" or tower_id == "frost_ballista") and enemy_node.is_flying:
			score += 450.0
		if score > best_score:
			best_score = score
			best = enemy_node
	return best

func _fire_at(target: EnemyEntity) -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var muzzle := position + Vector2(0.0, -76.0)
	_play_fire_recoil(target.position)
	_audio.play(cfg["sfx"], -6.5, 0.08)

	if tower_id == "lightning_tower" or tower_id == "frost_storm":
		_do_chain_lightning(muzzle, target, tower_id == "frost_storm")
		return
	if tower_id == "seismic_tower" or tower_id == "magma_fissure":
		_do_seismic_slam(tower_id == "magma_fissure")
		return

	var proj := ProjectileEntity.new()
	proj.setup(tower_id, level, muzzle, target, get_damage(), get_extra_crit(), _game_state, _audio, _vfx_parent, _camera, self, infused_id)
	_proj_parent.add_child(proj)

func _apply_infusion_on_hit(e: EnemyEntity, inf: Dictionary) -> void:
	if inf.is_empty() or e.is_dead:
		return
	if bool(inf.get("adds_burn", false)):
		e.apply_burn(14.0 + float(level) * 10.0, 3.4)
	if bool(inf.get("adds_slow", false)):
		e.apply_slow(0.36 + float(level) * 0.06, 2.8)
	if bool(inf.get("adds_acid", false)):
		e.apply_acid(0.28 + float(level) * 0.06, 12.0 + float(level) * 8.0, 4.2)
	if bool(inf.get("adds_stun", false)):
		e.apply_stun(0.42 + float(level) * 0.10)

func _do_chain_lightning(muzzle: Vector2, first_target: EnemyEntity, with_frost: bool) -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var inf := get_infusion_cfg()
	var max_jumps: int = int(cfg["chain_count"][level]) + _game_state.chain_bonus + (1 if bool(inf.get("adds_chain", false)) else 0)
	var chain_rng: float = float(cfg["chain_range"])
	var dmg := get_damage()
	var pierce: float = maxf(float(cfg["armor_pierce"]), 0.78 if bool(inf.get("adds_pierce", false)) else 0.0)
	var xcrit := get_extra_crit()

	var hit_list: Array[EnemyEntity] = [first_target]
	var pts: Array[Vector2] = [muzzle, first_target.position + Vector2(0, -28)]
	first_target.take_damage(dmg, pierce, "lightning", true, xcrit, self)
	if not first_target.is_dead:
		if with_frost:
			first_target.apply_slow(float(cfg["slow_factor"][level]), float(cfg["slow_dur"][level]))
		_apply_infusion_on_hit(first_target, inf)
	VfxBurst.spawn_sky_lightning(_vfx_parent, first_target.position, 1.15 if with_frost else 0.95)

	var curr := first_target
	for j in range(1, max_jumps):
		var next_e: EnemyEntity = null
		var best_d := chain_rng
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyEntity and node.is_targetable() and not hit_list.has(node):
				var enemy_node: EnemyEntity = node
				var d: float = enemy_node.position.distance_to(curr.position)
				if d < best_d:
					best_d = d
					next_e = enemy_node
		if next_e == null:
			break
		hit_list.append(next_e)
		pts.append(next_e.position + Vector2(0, -28))
		var falloff := pow(0.88, float(j))
		next_e.take_damage(dmg * falloff, pierce, "lightning", true, xcrit, self)
		if not next_e.is_dead:
			if with_frost:
				next_e.apply_slow(float(cfg["slow_factor"][level]), float(cfg["slow_dur"][level]))
			_apply_infusion_on_hit(next_e, inf)
		curr = next_e

	var bolt_col: Color = Color(0.55, 0.84, 1.0)
	if with_frost:
		bolt_col = Color(0.36, 0.95, 1.0)
	elif is_infused():
		bolt_col = inf["color"]
	VfxBurst.spawn_lightning_chain(_vfx_parent, pts, bolt_col)
	_camera.add_trauma(0.22 if with_frost else 0.16)

func _do_seismic_slam(is_magma: bool) -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var inf := get_infusion_cfg()
	var rng := get_range() * (1.0 + _game_state.syn_splash_bonus * 0.5)
	var dmg := get_damage()
	var stun_d: float = float(cfg["stun_dur"][level])
	var pierce: float = maxf(float(cfg["armor_pierce"]), 0.78 if bool(inf.get("adds_pierce", false)) else 0.0)
	var xcrit := get_extra_crit()
	var hit_any := false

	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyEntity and not node.is_dead and (not node.is_flying or is_infused()):
			var enemy_node: EnemyEntity = node
			if enemy_node.position.distance_to(position) <= rng:
				enemy_node.take_damage(dmg, pierce, "fire" if is_magma else "seismic", true, xcrit, self)
				if not enemy_node.is_dead:
					enemy_node.apply_stun(stun_d)
					if is_magma:
						enemy_node.apply_burn(float(cfg["burn_dps"][level]), float(cfg["burn_dur"]))
					_apply_infusion_on_hit(enemy_node, inf)
				hit_any = true

	if hit_any:
		var ring_col: Color = Color(1.0, 0.36, 0.12, 0.92) if is_magma else (inf["color"] if is_infused() else Color(0.95, 0.68, 0.32, 0.88))
		VfxBurst.spawn_ring(_vfx_parent, position, rng, ring_col, 0.38, 6.5)
		if is_magma:
			VfxBurst.spawn_fire_explosion(_vfx_parent, position, 1.15)
		else:
			VfxBurst.spawn_shrapnel(_vfx_parent, position, Color(0.92, 0.80, 0.62))
		_camera.add_trauma(0.58 if is_magma else 0.46)
		_camera.add_kick(Vector2(0.0, 1.0), 18.0 if is_magma else 14.0)

func _draw() -> void:
	var cfg: Dictionary = GameData.TOWERS[tower_id]
	var col: Color = GameData.INFUSIONS[infused_id]["color"] if is_infused() else cfg["color"]

	if is_selected:
		var r := get_range()
		draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.11))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(col.r, col.g, col.b, 0.78), 3.0, true)

	if is_legendary_tier():
		var pulse := 0.75 + 0.25 * sin(_pulse_t * 5.0)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, 62.0, 0.0, TAU, 42, Color(1.0, 0.86, 0.20, 0.95 * pulse), 5.0, true)
		draw_arc(Vector2.ZERO, 68.0, 0.0, TAU, 42, Color(1.0, 0.96, 0.68, 0.55 * pulse), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif is_hybrid():
		var pulse := 0.7 + 0.3 * sin(_pulse_t * 3.5)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 38, Color(col.r, col.g, col.b, 0.82 * pulse), 3.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif is_infused():
		var pulse := 0.72 + 0.28 * sin(_pulse_t * 4.2)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.86 * pulse), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_aura_provider():
		var pulse := 0.55 + 0.35 * sin(_pulse_t * 4.0)
		for link_pos in rune_links:
			var local_end := link_pos - position
			draw_line(Vector2(0, -45), local_end + Vector2(0, -35), Color(1.0, 0.86, 0.28, 0.38 * pulse), 4.0, true)
			draw_line(Vector2(0, -45), local_end + Vector2(0, -35), Color(1.0, 0.98, 0.78, 0.65 * pulse), 1.6, true)

	if aura_speed_bonus > 0.0 and not is_aura_provider():
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 36, Color(1.0, 0.85, 0.25, 0.70), 2.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Boss Silence / Freeze Debuff Visual
	if silence_timer > 0.0:
		var c := Vector2(0, -108)
		draw_circle(c, 16.0, Color(0.10, 0.16, 0.24, 0.92))
		draw_arc(c, 16.0, 0.0, TAU, 24, Color(0.42, 0.92, 1.0), 3.0, true)
		draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), Color(1.0, 0.35, 0.28), 3.5, true)
		draw_line(c + Vector2(8, -8), c + Vector2(-8, 8), Color(1.0, 0.35, 0.28), 3.5, true)

	# Archetype-specific live idle VFX (flames, lightning arcs, frost sparkles, acid bubbles, rune motes!)
	_draw_archetype_idle_fx(col)

	# Directional Weapon Muzzle Flash Starburst on fire!
	if _muzzle_flash_t > 0.0:
		var mf_p := _muzzle_flash_t / 0.16
		var mf_pos := Vector2(0.0, -78.0) + _last_aim_dir * 16.0
		var mf_r := (16.0 + float(level) * 3.0) * (0.55 + 0.55 * mf_p)
		draw_circle(mf_pos, mf_r * 1.45, Color(col.r, col.g, col.b, 0.42 * mf_p))
		draw_circle(mf_pos, mf_r * 0.72, Color(1.0, 0.98, 0.88, 0.90 * mf_p))
		for sp in 4:
			var ang := float(sp) * PI * 0.5 + _last_aim_dir.angle()
			var ray_end := mf_pos + Vector2(cos(ang), sin(ang)) * mf_r * 1.9
			draw_line(mf_pos, ray_end, Color(1.0, 0.95, 0.72, 0.85 * mf_p), 2.8 * mf_p, true)

	# Tier stars + Infusion gem badge
	var stars := level + 1
	var start_x := -float(stars - 1) * 8.5
	for s in stars:
		var p := Vector2(start_x + float(s) * 17.0, 26.0)
		draw_circle(p, 5.8 if is_legendary_tier() else 5.2, Color(0.10, 0.08, 0.06, 0.92))
		var star_col := Color(0.45, 0.96, 1.0) if (is_hybrid() and not is_legendary_tier()) else (col if is_infused() and not is_legendary_tier() else Color(1.0, 0.86, 0.22))
		draw_circle(p, 4.0 if is_legendary_tier() else 3.6, star_col)

func _draw_archetype_idle_fx(col: Color) -> void:
	var t := _pulse_t
	match tower_id:
		"fire_tower", "inferno_catapult", "magma_fissure":
			var glow_r := 18.0 + 4.5 * sin(t * 9.5)
			var brazier := Vector2(0.0, -86.0)
			draw_circle(brazier, glow_r * 1.35, Color(1.0, 0.42, 0.10, 0.24 + 0.10 * sin(t * 11.0)))
			draw_circle(brazier, glow_r * 0.65, Color(1.0, 0.84, 0.28, 0.34))
			for i in 3:
				var cyc := fmod(t * 1.35 + float(i) * 0.33, 1.0)
				var ex := sin(t * 4.2 + float(i) * 2.1) * 12.0
				var ey := -84.0 - cyc * 34.0
				draw_circle(Vector2(ex, ey), (1.0 - cyc) * 3.4, Color(1.0, 0.74, 0.22, (1.0 - cyc) * 0.9))
		"lightning_tower", "frost_storm":
			var tip := Vector2(0.0, -96.0)
			var pulse := 0.55 + 0.45 * sin(t * 14.0)
			var arc_col := Color(0.40, 0.94, 1.0) if tower_id == "frost_storm" else Color(0.62, 0.82, 1.0)
			draw_circle(tip, 14.0 * pulse, Color(arc_col.r, arc_col.g, arc_col.b, 0.32))
			draw_circle(tip, 5.5, Color(0.95, 0.99, 1.0, 0.85 * pulse))
			for i in 2:
				var ang := t * (3.6 if i == 0 else -4.4) + float(i) * 2.5
				var mid := tip + Vector2(cos(ang), sin(ang) * 0.65) * 16.0
				var end := tip + Vector2(cos(ang + 0.55), sin(ang + 0.55) * 0.65) * 24.0
				draw_line(tip, mid, Color(arc_col.r, arc_col.g, arc_col.b, 0.78), 2.2, true)
				draw_line(mid, end, Color(0.92, 0.98, 1.0, 0.72), 1.4, true)
		"ice_tower", "frost_ballista":
			var crystal := Vector2(0.0, -88.0)
			for i in 3:
				var ang := t * 2.1 + float(i) * TAU / 3.0
				var p := crystal + Vector2(cos(ang) * 22.0, sin(ang) * 10.0)
				var al := 0.45 + 0.45 * sin(t * 5.0 + float(i) * 2.0)
				draw_circle(p, 3.0, Color(0.70, 0.96, 1.0, al))
		"acid_tower", "plague_catapult", "acid_inferno":
			var vat := Vector2(0.0, -80.0)
			draw_circle(vat, 16.0 + 3.0 * sin(t * 5.0), Color(0.45, 1.0, 0.24, 0.22))
			for i in 3:
				var cyc := fmod(t * 0.95 + float(i) * 0.34, 1.0)
				var bx := sin(float(i) * 2.4 + t * 2.5) * 13.0
				var by := -78.0 - cyc * 28.0
				var br := 2.4 + sin(cyc * PI) * 2.8
				draw_circle(Vector2(bx, by), br, Color(0.55, 1.0, 0.28, (1.0 - cyc) * 0.85))
				draw_arc(Vector2(bx, by), br, 0.0, TAU, 10, Color(0.88, 1.0, 0.72, (1.0 - cyc) * 0.8), 1.0)
		"rune_tower", "arcane_citadel":
			var orb := Vector2(0.0, -96.0 + sin(t * 3.0) * 3.8)
			draw_circle(orb, 16.0, Color(1.0, 0.86, 0.28, 0.24))
			for i in 3:
				var ang := t * 2.4 + float(i) * TAU / 3.0
				var rp := orb + Vector2(cos(ang) * 20.0, sin(ang) * 9.0)
				draw_circle(rp, 3.2, Color(1.0, 0.92, 0.45, 0.88))
		"seismic_tower":
			var p := 0.35 + 0.35 * sin(t * 3.2)
			draw_set_transform(Vector2(0.0, 4.0), 0.0, Vector2(1.0, 0.58))
			draw_arc(Vector2.ZERO, 44.0 + p * 6.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.30 * p), 2.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
