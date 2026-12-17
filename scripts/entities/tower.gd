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

# Boss Silence / Freeze Debuff (#6) & Hybrid Signature State (v1.3.0)
var silence_timer: float = 0.0
var overclock_timer: float = 0.0
var _sig_counter: int = 0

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

	var tier_scales := [0.94, 1.05, 1.16, 1.26]
	var target_h: float = float(cfg["target_height"]) * tier_scales[clampi(level, 0, 3)]
	var sc := target_h / maxf(1.0, float(tex.get_height()))
	_base_scale = Vector2(sc, sc)
	_base_sprite.scale = _base_scale
	_base_rest_pos = Vector2(0.0, -target_h * 0.35)
	_base_sprite.position = _base_rest_pos
	if is_legendary_tier():
		_base_modulate = Color(1.16, 1.10, 0.92)
	elif is_infused():
		var ic: Color = GameData.INFUSIONS[infused_id]["color"]
		_base_modulate = Color.WHITE.lerp(ic, 0.28)
	elif level >= 1:
		_base_modulate = Color(1.05, 1.04, 1.02)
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
	if is_hybrid() or is_legendary_tier() or is_infused():
		mult *= _game_state.hybrid_dmg_mult
	else:
		mult *= _game_state.base_tower_dmg_mult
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
	var oc_spd: float = 0.25 if overclock_timer > 0.0 else 0.0
	return base_rate * (_game_state.spd_mult + _game_state.syn_spd_bonus + aura_speed_bonus + inf_spd + oc_spd)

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

static func resolve_element_for(tid: String, inf_id: String = "") -> String:
	if GameData.INFUSIONS.has(tid):
		return tid
	var cfg: Dictionary = GameData.TOWERS.get(tid, {})
	if cfg.has("recipe"):
		var rec: Array = cfg["recipe"]
		if not rec.is_empty() and GameData.INFUSIONS.has(rec[0]):
			return str(rec[0])
	if GameData.INFUSIONS.has(inf_id):
		return inf_id
	return "rune_tower"

static func compute_merge_preview(src_id: String, src_lvl: int, src_inf: String, dst: TowerEntity, gs: GameState = null) -> Dictionary:
	# Single source of truth for BOTH Pad-to-Pad merge AND Direct Dock-to-Tower merge!
	if dst == null or not is_instance_valid(dst):
		return {"valid": false, "reason": ""}

	var dst_dmg_now := int(round(dst.get_damage()))
	var dst_rng_now := int(round(dst.get_range()))
	var dmg_mult := (gs.dmg_mult + gs.syn_dmg_bonus) if gs != null else 1.0
	var rng_mult := (gs.rng_mult + gs.syn_rng_bonus) if gs != null else 1.0
	var hyb_mult := gs.hybrid_dmg_mult if gs != null else 1.0

	# 1. SAME TOWER TYPE: STRICT Same-Level Tier Merge (Sv.1+1->2, Sv.2+2->3, Sv.3+3->4 Efsanevi!)
	if src_id == dst.tower_id:
		if dst.level >= 3:
			return {"valid": false, "reason": Loc.t("MAKS SV.4 EFSANEVİ", "MAX LV.4 LEGENDARY")}
		if src_lvl != dst.level:
			var need := dst.level + 1
			return {"valid": false, "reason": Loc.t("AYNI SEVİYE GEREKLİ (Sv.%d + Sv.%d)", "SAME LEVEL NEEDED (Lv.%d + Lv.%d)") % [need, need]}
		var nxt := dst.level + 1
		var forge_cost := 55 if nxt == 3 else (35 if nxt == 2 else 20)
		var keep_inf := dst.infused_id if not dst.infused_id.is_empty() else src_inf
		var cfg: Dictionary = GameData.TOWERS[dst.tower_id]
		var inf_dmg := (1.0 + float(GameData.INFUSIONS[keep_inf].get("dmg_bonus", 0.0))) if (not keep_inf.is_empty() and GameData.INFUSIONS.has(keep_inf)) else 1.0
		var inf_rng := float(GameData.INFUSIONS[keep_inf].get("rng_bonus", 0.0)) if (not keep_inf.is_empty() and GameData.INFUSIONS.has(keep_inf)) else 0.0
		var next_dmg := int(round(float(cfg["damage"][nxt]) * dmg_mult * (hyb_mult if (nxt >= 3 or dst.is_hybrid()) else 1.0) * inf_dmg))
		var next_rng := int(round(float(cfg["range"][nxt]) * (rng_mult + inf_rng)))
		var lbl := (Loc.t("★ SV.4 EFSANEVİ! (-%dg)", "★ LV.4 LEGENDARY! (-%dg)") % forge_cost) if nxt == 3 else (Loc.t("▲ SV.%d EVRİM (-%dg)", "▲ LV.%d EVOLVE (-%dg)") % [nxt + 1, forge_cost])
		var stat_line := ("%s %d→%d  •  %s %d→%d" % [Loc.t("Hasar", "Dmg"), dst_dmg_now, next_dmg, Loc.t("Menzil", "Rng"), dst_rng_now, next_rng]) if next_dmg > 0 else (Loc.t("Aura Güçlenir  •  Menzil %d→%d", "Aura Boost  •  Rng %d→%d") % [dst_rng_now, next_rng])
		return {
			"valid": true, "kind": "tier", "result_id": dst.tower_id, "result_level": nxt,
			"infusion_id": keep_inf, "cost": forge_cost, "label": lbl, "stat_preview": stat_line,
			"color": Color(1.0, 0.86, 0.22),
		}

	# 2. 8 SIGNATURE HYBRID RECIPES (45g Forge Cost — NEVER downgrades, matching levels even bonus +1 tier!)
	var hid := GameData.find_hybrid_recipe(src_id, dst.tower_id)
	if not hid.is_empty():
		var hcfg: Dictionary = GameData.TOWERS[hid]
		var hname: String = Loc.tr_str(str(hcfg["name"]))
		var bonus := 1 if (src_lvl == dst.level and dst.level < 3) else 0
		var res_lvl := mini(3, maxi(src_lvl, dst.level) + bonus)
		var next_dmg := int(round(float(hcfg["damage"][res_lvl]) * dmg_mult * hyb_mult))
		var next_rng := int(round(float(hcfg["range"][res_lvl]) * rng_mult))
		var stat_line := "%s %d→%d  •  %s %d→%d  •  %s" % [Loc.t("Hasar", "Dmg"), dst_dmg_now, next_dmg, Loc.t("Menzil", "Rng"), dst_rng_now, next_rng, Loc.t("Özel Hibrit!", "Signature Hybrid!")]
		return {
			"valid": true, "kind": "hybrid", "result_id": hid, "result_level": res_lvl,
			"infusion_id": "", "cost": 45,
			"label": "★ %s: %s Sv.%d (-45g)" % [Loc.t("HİBRİT", "HYBRID"), hname, res_lvl + 1],
			"stat_preview": stat_line,
			"color": Color(0.42, 0.94, 1.0),
		}

	# 3. ELEMENTAL FUSION (30g Forge Cost — STRICTLY PROTECTS existing element, never silently overwrites!)
	if not dst.infused_id.is_empty():
		return {"valid": false, "reason": Loc.t("ZATEN FÜZYONLU (Elementi Korunur)", "ALREADY FUSED (Element Kept)")}
	var donor_elem := resolve_element_for(src_id, src_inf)
	if donor_elem == dst.tower_id:
		return {"valid": false, "reason": Loc.t("AYNI ELEMENT", "SAME ELEMENT")}
	var res_lvl := maxi(src_lvl, dst.level)
	var inf_cfg: Dictionary = GameData.INFUSIONS[donor_elem]
	var dst_cfg: Dictionary = GameData.TOWERS[dst.tower_id]
	var other_name: String = Loc.tr_str(str(dst_cfg["name"]))
	var base_d := float(dst_cfg["damage"][res_lvl])
	if base_d <= 0.0:
		base_d = 34.0 + float(res_lvl) * 24.0
	var next_dmg := int(round(base_d * dmg_mult * (hyb_mult if (res_lvl >= 3 or dst.is_hybrid()) else 1.0) * (1.0 + float(inf_cfg.get("dmg_bonus", 0.0)))))
	var eff_short: String = str(inf_cfg.get("effect_short", "+Element"))
	var lvl_tag := (" Sv.%d" % (res_lvl + 1)) if res_lvl > dst.level else ""
	return {
		"valid": true, "kind": "infusion", "result_id": dst.tower_id, "result_level": res_lvl,
		"infusion_id": donor_elem, "cost": 30,
		"label": "✦ %s: %s %s%s (-30g)" % [Loc.t("FÜZYON", "FUSION"), inf_cfg["prefix"], other_name, lvl_tag],
		"stat_preview": "%s %d→%d  •  %s" % [Loc.t("Hasar", "Dmg"), dst_dmg_now, next_dmg, eff_short],
		"color": inf_cfg["color"],
	}

func get_merge_info(other: TowerEntity) -> Dictionary:
	if other == null or other == self:
		return {"valid": false, "reason": ""}
	return TowerEntity.compute_merge_preview(tower_id, level, infused_id, other, _game_state)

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
	if overclock_timer > 0.0:
		overclock_timer = maxf(0.0, overclock_timer - delta)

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

	var sig_every: int = int(cfg.get("sig_every", 0))
	var is_sig_proc := false
	if sig_every > 0:
		_sig_counter += 1
		if _sig_counter >= sig_every:
			_sig_counter = 0
			is_sig_proc = true

	if tower_id == "lightning_tower" or tower_id == "frost_storm":
		_do_chain_lightning(muzzle, target, tower_id == "frost_storm", is_sig_proc)
		return
	if tower_id == "seismic_tower" or tower_id == "magma_fissure":
		_do_seismic_slam(tower_id == "magma_fissure", is_sig_proc)
		return

	var proj := ProjectileEntity.acquire(_proj_parent)
	proj.setup(tower_id, level, muzzle, target, get_damage(), get_extra_crit(), _game_state, _audio, _vfx_parent, _camera, self, infused_id, is_sig_proc)

	# Hybrid Arcane Citadel Signature (every 6th shot): 3-Bolt Golden Volley + 3.5s +25% Overclock pulse!
	if tower_id == "arcane_citadel" and is_sig_proc:
		_audio.play("hybrid_proc", -6.0, 0.06)
		VfxBurst.spawn_ring(_vfx_parent, position, get_range() * 0.85, Color(1.0, 0.88, 0.28, 0.92), 0.45, 5.5)
		VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -124.0), Loc.t("KADİM AŞIRI YÜK!", "ARCANE OVERCLOCK!"), Color(1.0, 0.90, 0.34), 18, true)
		for tw_n in get_tree().get_nodes_in_group("towers"):
			if tw_n is TowerEntity and tw_n.position.distance_to(position) <= get_range():
				tw_n.overclock_timer = maxf(tw_n.overclock_timer, 3.5)
		var extra_shots := 0
		for en_n in get_tree().get_nodes_in_group("enemies"):
			if extra_shots >= 2:
				break
			if en_n is EnemyEntity and en_n != target and en_n.is_targetable() and en_n.position.distance_to(position) <= get_range():
				var ep := ProjectileEntity.acquire(_proj_parent)
				ep.setup(tower_id, level, muzzle, en_n, get_damage() * 0.85, get_extra_crit() + 0.35, _game_state, _audio, _vfx_parent, _camera, self, infused_id, false)
				extra_shots += 1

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

func _do_chain_lightning(muzzle: Vector2, first_target: EnemyEntity, with_frost: bool, is_sig_proc: bool = false) -> void:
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
	if with_frost and is_sig_proc:
		# Hybrid Frost Storm Signature: Giant Glacial Sky-Thunder freezing 165px radius!
		var storm_pos := first_target.position
		_audio.play("hybrid_proc", -5.5, 0.06)
		VfxBurst.spawn_sky_lightning(_vfx_parent, storm_pos, 2.2)
		VfxBurst.spawn_ring(_vfx_parent, storm_pos, 165.0, Color(0.36, 0.96, 1.0, 0.96), 0.48, 6.5)
		VfxBurst.spawn_popup(_vfx_parent, storm_pos + Vector2(0, -90.0), Loc.t("BUZ YILDIRIMI!", "GLACIAL THUNDER!"), Color(0.45, 0.96, 1.0), 20, true)
		for en_n in get_tree().get_nodes_in_group("enemies"):
			if en_n is EnemyEntity and not en_n.is_dead and en_n.position.distance_to(storm_pos) <= 165.0:
				en_n.take_damage(dmg * 2.2, 0.92, "lightning", true, xcrit + 0.30, self)
				if not en_n.is_dead:
					en_n.apply_stun(1.6)
					en_n.apply_slow(0.72, 4.5)
	_camera.add_trauma(0.38 if is_sig_proc else (0.22 if with_frost else 0.16))

func _do_seismic_slam(is_magma: bool, is_sig_proc: bool = false) -> void:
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
			if is_sig_proc:
				# Hybrid Magma Fissure Signature: Erupts 4 long-range molten fireballs up to 1.45x range!
				_audio.play("hybrid_proc", -5.5, 0.06)
				VfxBurst.spawn_ring(_vfx_parent, position, rng * 1.45, Color(1.0, 0.56, 0.16, 0.95), 0.46, 7.0)
				VfxBurst.spawn_popup(_vfx_parent, position + Vector2(0, -118.0), Loc.t("MAGMA PÜSKÜRMESİ!", "MAGMA ERUPTION!"), Color(1.0, 0.58, 0.18), 19, true)
				var launched := 0
				for en_n in get_tree().get_nodes_in_group("enemies"):
					if launched >= 4:
						break
					if en_n is EnemyEntity and not en_n.is_dead and en_n.position.distance_to(position) <= rng * 1.45:
						var fp := ProjectileEntity.acquire(_proj_parent)
						fp.setup("fire_tower", level, position + Vector2(0, -76.0), en_n, dmg * 0.90, xcrit + 0.20, _game_state, _audio, _vfx_parent, _camera, self, "", false)
						launched += 1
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

	# Visual Tier Evolution Pedestals & Auras (Unmistakable Sv.2 / Sv.3 / Sv.4 Efsanevi + Fusion + Hybrid!)
	if level >= 1 and not is_legendary_tier():
		# Sv.2 Forged Iron/Bronze ring; Sv.3 Dual Gilded Runic Pedestal
		var ring_r := 56.0 if level == 2 else 50.0
		var ring_c := Color(0.95, 0.78, 0.34, 0.85) if level == 2 else Color(0.78, 0.72, 0.62, 0.75)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.60))
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 36, ring_c, 3.6 if level == 2 else 2.6, true)
		if level == 2:
			draw_arc(Vector2.ZERO, ring_r + 6.0, _pulse_t * 0.8, _pulse_t * 0.8 + PI * 1.4, 24, Color(col.r, col.g, col.b, 0.65), 2.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_legendary_tier():
		var pulse := 0.78 + 0.22 * sin(_pulse_t * 5.0)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.60))
		draw_circle(Vector2.ZERO, 66.0, Color(1.0, 0.82, 0.18, 0.14 * pulse))
		draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 44, Color(1.0, 0.86, 0.20, 0.96 * pulse), 5.2, true)
		draw_arc(Vector2.ZERO, 72.0, _pulse_t * 1.1, _pulse_t * 1.1 + PI * 1.5, 36, Color(1.0, 0.96, 0.68, 0.72 * pulse), 2.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Floating Golden Legendary Crown above the roof + 3 Orbiting Golden Orbs!
		var crown_y := -132.0 + sin(_pulse_t * 3.4) * 4.5
		var crown_pts := PackedVector2Array([
			Vector2(-15, crown_y + 8), Vector2(-18, crown_y - 6), Vector2(-7, crown_y + 1),
			Vector2(0, crown_y - 12), Vector2(7, crown_y + 1), Vector2(18, crown_y - 6), Vector2(15, crown_y + 8),
		])
		draw_colored_polygon(crown_pts, Color(1.0, 0.84, 0.20, 0.96))
		draw_polyline(crown_pts, Color(0.36, 0.20, 0.04, 0.95), 2.0, true)
		draw_circle(Vector2(0, crown_y - 12), 3.4, Color(1.0, 0.98, 0.80))
		for oi in 3:
			var oang := _pulse_t * 2.4 + float(oi) * TAU / 3.0
			var op := Vector2(cos(oang) * 52.0, -58.0 + sin(oang) * 18.0)
			draw_circle(op, 6.2, Color(1.0, 0.82, 0.20, 0.36))
			draw_circle(op, 3.6, Color(1.0, 0.96, 0.72, 0.95))
	elif is_hybrid():
		var pulse := 0.7 + 0.3 * sin(_pulse_t * 3.5)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.60))
		draw_circle(Vector2.ZERO, 58.0, Color(col.r, col.g, col.b, 0.12 * pulse))
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.88 * pulse), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_infused():
		# Elemental Fusion: Orbiting 3D-Projected Colored Elemental Crystal Shards + Aura Ring!
		var inf_c: Color = GameData.INFUSIONS[infused_id]["color"]
		var pulse := 0.74 + 0.26 * sin(_pulse_t * 4.4)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.60))
		draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 36, Color(inf_c.r, inf_c.g, inf_c.b, 0.90 * pulse), 4.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for ci in 3:
			var cang := -_pulse_t * 2.8 + float(ci) * TAU / 3.0
			var cp := Vector2(cos(cang) * 46.0, -48.0 + sin(cang) * 16.0)
			var d_pts := PackedVector2Array([cp + Vector2(0, -8), cp + Vector2(6, 0), cp + Vector2(0, 8), cp + Vector2(-6, 0)])
			draw_colored_polygon(d_pts, inf_c.lightened(0.22))
			draw_polyline(d_pts, Color(1.0, 1.0, 1.0, 0.85), 1.5, true)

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
	if overclock_timer > 0.0:
		var ocp := 0.68 + 0.32 * sin(_pulse_t * 10.0)
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 36, Color(1.0, 0.94, 0.42, 0.90 * ocp), 3.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Hybrid Signature Charge Pips (shows live progress toward Signature Proc!)
	var sig_every: int = int(cfg.get("sig_every", 0))
	if is_hybrid() and sig_every > 0:
		var pip_w := 9.5
		var pip_sx := -float(sig_every - 1) * pip_w * 0.5
		var pip_y := -122.0 if not is_legendary_tier() else -152.0
		var primed := (_sig_counter == sig_every - 1)
		for pi in sig_every:
			var filled := pi < _sig_counter
			var pp := Vector2(pip_sx + float(pi) * pip_w, pip_y)
			draw_circle(pp, 4.2, Color(0.08, 0.08, 0.10, 0.90))
			if filled or primed:
				draw_circle(pp, 3.0, Color(1.0, 0.92, 0.28) if primed else col.lightened(0.22))
			else:
				draw_circle(pp, 2.2, Color(0.32, 0.34, 0.38, 0.72))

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
