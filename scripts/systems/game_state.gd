class_name GameState
extends Node

signal gold_changed(gold: int)
signal lives_changed(lives: int, max_lives: int)
signal wave_changed(wave_idx: int, total_waves: int, title: String, active: bool)
signal stats_changed()
signal synergies_changed(active: Array)
signal trap_cooldown_changed(trap_id: String, remaining: float, total: float)
signal streak_changed(count: int, bonus_pct: int, timer_ratio: float)
signal card_draft_requested(cards: Array)
signal game_ended(won: bool)

var save_mgr: SaveManager

# Campaign & Difficulty (#12)
var difficulty_id: String = "normal" # "normal" | "hard" | "nightmare"
var current_region_idx: int = 0
var current_level_idx: int = 0
var current_level_id: String = "1-1"
var current_level_name: String = "1-1 Dolambaçlı Vadi"
var current_wave_set: String = "region1"
var is_endless: bool = false
var endless_slot: int = -1
var active_challenge_id: String = ""
var challenge_rule_short: String = ""
var allowed_towers: Array[String] = [] # Empty = all towers allowed
var max_towers: int = 0 # 0 = unlimited
var base_tower_dmg_mult: float = 1.0
var level_waves_total: int = 10
var level_hp_mult: float = 1.15
var level_spd_mult: float = 1.05
var wave_enemies_total: int = 0
var wave_enemies_remaining: int = 0

var gold: int = 165
var lives: int = 20
var max_lives: int = 20
var current_wave: int = 0
var wave_active: bool = false
var auto_wave: bool = false
var game_speed: float = 1.0
var is_game_over: bool = false
var is_in_menu: bool = true

# Battle stats
var enemies_killed: int = 0
var total_gold_earned: int = 165
var combos_triggered: int = 0
var kill_streak: int = 0
var max_kill_streak: int = 0
var streak_timer: float = 0.0
var leaked_this_wave: bool = false
var perfect_waves: int = 0
const STREAK_WINDOW := 3.4
var hybrids_built_this_run: Dictionary = {}
var cards_collected: Array[Dictionary] = []

# Global modifiers (Skill Tree + Draft Cards!)
var dmg_mult: float = 1.0
var hybrid_dmg_mult: float = 1.0
var spd_mult: float = 1.0
var rng_mult: float = 1.0
var splash_mult: float = 1.0
var gold_mult: float = 1.0
var crit_chance: float = 0.05
var combo_mult: float = 1.0
var chain_bonus: int = 0
var cc_mult: float = 1.0
var rune_aura_mult: float = 1.0
var trap_cd_mult: float = 1.0
var enemy_speed_mult: float = 1.0

# Active Tower Set Synergies (#23)
var active_synergies: Array[Dictionary] = []
var syn_dmg_bonus: float = 0.0
var syn_spd_bonus: float = 0.0
var syn_rng_bonus: float = 0.0
var syn_splash_bonus: float = 0.0
var syn_crit_bonus: float = 0.0
var syn_pierce_bonus: float = 0.0

var trap_cooldowns: Dictionary = {"spikes": 0.0, "lightning": 0.0, "barricade": 0.0}

func show_damage_numbers() -> bool:
	if save_mgr != null:
		return bool(save_mgr.settings.get("show_damage_nums", true))
	return true

func start_level(region_idx: int, level_idx: int) -> Dictionary:
	current_region_idx = clampi(region_idx, 0, GameData.REGIONS.size() - 1)
	var reg: Dictionary = GameData.REGIONS[current_region_idx]
	var lvls: Array = reg["levels"]
	current_level_idx = clampi(level_idx, 0, lvls.size() - 1)
	var lcfg: Dictionary = lvls[current_level_idx]
	current_level_id = lcfg["id"]
	current_level_name = "%s %s" % [lcfg["id"], lcfg["name"]]
	current_wave_set = str(lcfg.get("wave_set", "region1"))
	is_endless = bool(lcfg.get("endless", false))
	endless_slot = int(lcfg.get("endless_slot", -1))
	active_challenge_id = str(lcfg.get("challenge_id", ""))
	challenge_rule_short = str(lcfg.get("rule_short", ""))
	level_waves_total = int(lcfg.get("waves_count", 10))
	var dcfg: Dictionary = GameData.DIFFICULTIES[difficulty_id]
	level_hp_mult = float(lcfg.get("hp_mult", 1.15)) * float(dcfg["hp_mult"])
	level_spd_mult = float(lcfg.get("spd_mult", 1.05)) * float(dcfg["spd_mult"])
	reset_run(int(lcfg.get("start_gold", 165)))
	return lcfg

func reset_run(start_gold: int = -1) -> void:
	var sg := start_gold
	if sg < 0:
		var lcfg: Dictionary = GameData.REGIONS[current_region_idx]["levels"][current_level_idx]
		sg = int(lcfg.get("start_gold", 165))
	var dcfg: Dictionary = GameData.DIFFICULTIES[difficulty_id]
	var sb: Dictionary = save_mgr.get_skill_bonuses() if save_mgr != null else {}

	gold = sg + int(sb.get("start_gold", 0.0))
	max_lives = int(dcfg["lives"]) + int(sb.get("lives", 0.0))
	lives = max_lives
	current_wave = 0
	wave_active = false
	is_game_over = false
	enemies_killed = 0
	total_gold_earned = gold
	combos_triggered = 0
	kill_streak = 0
	max_kill_streak = 0
	streak_timer = 0.0
	leaked_this_wave = false
	perfect_waves = 0
	hybrids_built_this_run.clear()
	cards_collected.clear()

	# Apply Permanent Skill Tree bonuses!
	dmg_mult = 1.0 + float(sb.get("dmg", 0.0))
	hybrid_dmg_mult = 1.0 + float(sb.get("hybrid_dmg", 0.0))
	base_tower_dmg_mult = 1.0
	allowed_towers.clear()
	max_towers = 0
	spd_mult = 1.0 + float(sb.get("spd", 0.0))
	rng_mult = 1.0 + float(sb.get("rng", 0.0))
	splash_mult = 1.0
	gold_mult = 1.0 + float(sb.get("gold", 0.0))
	crit_chance = 0.05
	combo_mult = 1.0 + float(sb.get("combo", 0.0))
	chain_bonus = 0
	cc_mult = 1.0
	rune_aura_mult = 1.0
	trap_cd_mult = maxf(0.4, 1.0 - float(sb.get("trap_cd", 0.0)))
	enemy_speed_mult = level_spd_mult
	trap_cooldowns = {"spikes": 0.0, "lightning": 0.0, "barricade": 0.0}

	# Apply Challenge Mode special rules (v1.3.0)!
	match active_challenge_id:
		"elem_only":
			allowed_towers = ["fire_tower", "ice_tower", "lightning_tower", "acid_tower"]
		"turbo_blitz":
			gold_mult += 0.45
		"economy_crunch":
			max_towers = 6
		"hybrid_master":
			base_tower_dmg_mult = 0.75
			hybrid_dmg_mult += 0.45

	# Clear synergies
	active_synergies.clear()
	syn_dmg_bonus = 0.0
	syn_spd_bonus = 0.0
	syn_rng_bonus = 0.0
	syn_splash_bonus = 0.0
	syn_crit_bonus = 0.0
	syn_pierce_bonus = 0.0

	gold_changed.emit(gold)
	lives_changed.emit(lives, max_lives)
	wave_changed.emit(0, level_waves_total, current_level_name + " • Hazırlık", false)
	synergies_changed.emit(active_synergies)
	streak_changed.emit(0, 0, 0.0)
	for tid in trap_cooldowns.keys():
		trap_cooldown_changed.emit(tid, 0.0, GameData.TRAPS[tid]["cooldown"])

func update_synergies(towers: Array) -> void:
	var has_fire := false
	var has_ice := false
	var storm_cnt := 0
	var has_acid := false
	var has_ballista := false
	var siege_cnt := 0
	var has_rune := false
	var total_cnt := 0
	var type_counts: Dictionary = {}

	for t_node in towers:
		if not is_instance_valid(t_node):
			continue
		total_cnt += 1
		var tid: String = t_node.tower_id
		var inf: String = t_node.infused_id
		type_counts[tid] = int(type_counts.get(tid, 0)) + 1

		if tid in ["fire_tower", "magma_fissure", "inferno_catapult", "acid_inferno"] or inf == "fire_tower":
			has_fire = true
		if tid in ["ice_tower", "frost_storm", "frost_ballista"] or inf == "ice_tower":
			has_ice = true
		if tid in ["lightning_tower", "frost_storm", "storm_ballista"] or inf == "lightning_tower":
			storm_cnt += 1
		if tid in ["acid_tower", "plague_catapult", "acid_inferno"] or inf == "acid_tower":
			has_acid = true
		if tid in ["ballista_tower", "storm_ballista", "frost_ballista"] or inf == "ballista_tower":
			has_ballista = true
		if tid in ["catapult_tower", "seismic_tower", "magma_fissure", "plague_catapult", "inferno_catapult"] or inf in ["catapult_tower", "seismic_tower"]:
			siege_cnt += 1
		if tid in ["rune_tower", "arcane_citadel"] or inf == "rune_tower":
			has_rune = true

	var has_triple := false
	for k in type_counts.keys():
		if int(type_counts[k]) >= 3:
			has_triple = true
			break

	active_synergies.clear()
	syn_dmg_bonus = 0.0
	syn_spd_bonus = 0.0
	syn_rng_bonus = 0.0
	syn_splash_bonus = 0.0
	syn_crit_bonus = 0.0
	syn_pierce_bonus = 0.0

	for syn in GameData.SYNERGIES:
		var sid: String = syn["id"]
		var active := false
		match sid:
			"thermal_shock":
				if has_fire and has_ice:
					active = true; syn_dmg_bonus += 0.14
			"storm_front":
				if storm_cnt >= 2:
					active = true; syn_spd_bonus += 0.14
			"armor_breakers":
				if has_acid and has_ballista:
					active = true; syn_pierce_bonus += 0.22
			"siege_corps":
				if siege_cnt >= 2:
					active = true; syn_splash_bonus += 0.22
			"guild_mastery":
				if has_triple:
					active = true; syn_crit_bonus += 0.15
			"rune_council":
				if has_rune and total_cnt >= 4:
					active = true; syn_rng_bonus += 0.12
		if active:
			active_synergies.append(syn)

	synergies_changed.emit(active_synergies)
	stats_changed.emit()

func is_tower_allowed(tid: String) -> bool:
	if allowed_towers.is_empty():
		return true
	return tid in allowed_towers

func record_victory_stars() -> int:
	var ratio := float(lives) / maxf(1.0, float(max_lives))
	var stars := 3 if ratio >= 0.85 else (2 if ratio >= 0.45 else 1)
	var dcfg: Dictionary = GameData.DIFFICULTIES[difficulty_id]
	var total_stars := mini(3, stars)
	if save_mgr != null:
		save_mgr.record_level_stars(current_level_id, total_stars, difficulty_id)
		save_mgr.try_unlock_achievement("first_win")
		if lives >= max_lives:
			save_mgr.try_unlock_achievement("flawless")
		if difficulty_id == "hard" or difficulty_id == "nightmare":
			save_mgr.try_unlock_achievement("hard_victory")
		if current_level_id == "1-5":
			save_mgr.try_unlock_achievement("region1_clear")
		if current_region_idx == 1:
			save_mgr.try_unlock_achievement("region2_win")
		if current_region_idx == 2:
			save_mgr.try_unlock_achievement("region3_win")
		if current_region_idx == 3:
			save_mgr.try_unlock_achievement("region4_win")
		if not active_challenge_id.is_empty():
			save_mgr.record_challenge_clear(active_challenge_id)
	return total_stars + int(dcfg["bonus_stars"])

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	total_gold_earned += amount
	gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

func damage_castle(amount: int) -> void:
	if is_game_over:
		return
	lives = maxi(0, lives - amount)
	lives_changed.emit(lives, max_lives)
	if lives <= 0:
		is_game_over = true
		game_ended.emit(false)

func heal_castle(amount: int) -> void:
	lives = mini(max_lives, lives + amount)
	lives_changed.emit(lives, max_lives)

func tick_traps(delta: float) -> void:
	for tid in trap_cooldowns.keys():
		var rem: float = trap_cooldowns[tid]
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			trap_cooldowns[tid] = rem
			var tot: float = GameData.TRAPS[tid]["cooldown"] * trap_cd_mult
			trap_cooldown_changed.emit(tid, rem, maxf(1.0, tot))

func get_streak_bonus_pct(count: int = -1) -> int:
	var c := kill_streak if count < 0 else count
	if c >= 35: return 20
	if c >= 20: return 14
	if c >= 10: return 8
	if c >= 5: return 4
	return 0

func register_kill_streak() -> Dictionary:
	kill_streak += 1
	if kill_streak > max_kill_streak:
		max_kill_streak = kill_streak
	streak_timer = STREAK_WINDOW
	var bonus_pct := get_streak_bonus_pct(kill_streak)
	var milestone := kill_streak in [5, 10, 20, 35, 50]
	streak_changed.emit(kill_streak, bonus_pct, 1.0)
	return {"streak": kill_streak, "bonus_pct": bonus_pct, "milestone": milestone}

func tick_streak(delta: float) -> void:
	if kill_streak <= 0:
		return
	streak_timer = maxf(0.0, streak_timer - delta)
	if streak_timer <= 0.0:
		kill_streak = 0
		streak_changed.emit(0, 0, 0.0)
	else:
		streak_changed.emit(kill_streak, get_streak_bonus_pct(kill_streak), streak_timer / STREAK_WINDOW)

func is_trap_ready(trap_id: String) -> bool:
	return trap_cooldowns.get(trap_id, 999.0) <= 0.0

func trigger_trap_cooldown(trap_id: String) -> void:
	var tot: float = maxf(3.0, GameData.TRAPS[trap_id]["cooldown"] * trap_cd_mult)
	trap_cooldowns[trap_id] = tot
	trap_cooldown_changed.emit(trap_id, tot, tot)

func roll_draft_cards() -> Array[Dictionary]:
	var commons: Array[Dictionary] = []
	var rares: Array[Dictionary] = []
	var specials: Array[Dictionary] = []
	for c in GameData.DRAFT_CARDS:
		match c["rarity"]:
			"common": commons.append(c)
			"rare": rares.append(c)
			_: specials.append(c)
	commons.shuffle()
	rares.shuffle()
	specials.shuffle()

	var picked: Array[Dictionary] = []
	if not commons.is_empty(): picked.append(commons.pop_back())
	if not rares.is_empty(): picked.append(rares.pop_back())
	if not specials.is_empty() and (randf() < 0.72 or current_wave >= 2):
		picked.append(specials.pop_back())
	elif not rares.is_empty():
		picked.append(rares.pop_back())
	picked.shuffle()
	return picked

func apply_draft_card(card: Dictionary) -> void:
	cards_collected.append(card)
	var stat: String = card["stat"]
	var val: float = float(card["val"])
	match stat:
		"dmg_mult": dmg_mult += val
		"spd_mult": spd_mult += val
		"rng_mult": rng_mult += val
		"instant_gold": add_gold(int(val))
		"heal_lives": heal_castle(int(val))
		"trap_cd_mult": trap_cd_mult = maxf(0.35, trap_cd_mult * (1.0 - val))
		"crit_chance": crit_chance = minf(0.75, crit_chance + val)
		"splash_mult": splash_mult += val
		"gold_mult": gold_mult += val
		"combo_mult": combo_mult += val
		"chain_bonus":
			chain_bonus += int(val)
			dmg_mult += 0.08
		"cc_mult": cc_mult += val
		"legendary_seal":
			dmg_mult += 0.20
			spd_mult += 0.14
			add_gold(90)
		"rune_double":
			rune_aura_mult += 0.75
			rng_mult += 0.15
		"royal_treasury":
			add_gold(int(val))
			heal_castle(4)
		"cursed_dmg":
			dmg_mult += val
			lives = maxi(1, lives - 3)
			lives_changed.emit(lives, max_lives)
		"cursed_haste":
			spd_mult += val
			gold_mult += 0.28
			enemy_speed_mult += 0.12
	stats_changed.emit()
