extends SceneTree

# Comprehensive Mathematical Balance & Economy Auditor for GraveHoll (tower-defense skill!)

func _initialize() -> void:
	print("=== 1. TOWER DPS / GOLD EFFICIENCY & UPGRADE ROI ===")
	print("%-18s | %5s | %6s | %6s | %6s | %7s | %7s | %7s | %7s" % [
		"Tower", "Cost", "L1 DPS", "L2 DPS", "L3 DPS", "L1 D/g", "L2 D/g", "L3 D/g", "L4 D/g"
	])
	for tid in GameData.TOWER_ORDER + GameData.HYBRID_ORDER:
		var c: Dictionary = GameData.TOWERS[tid]
		var cost0: float = float(c["cost"])
		var uc: Array = c["upgrade_costs"]
		var cost1: float = cost0 + float(uc[0])
		var cost2: float = cost1 + float(uc[1])
		var cost3: float = cost2 * 2.0 # Merging two Lv.3 towers!
		var d0: float = float(c["damage"][0]) * float(c["fire_rate"][0])
		var d1: float = float(c["damage"][1]) * float(c["fire_rate"][1])
		var d2: float = float(c["damage"][2]) * float(c["fire_rate"][2])
		var d3: float = float(c["damage"][3]) * float(c["fire_rate"][3])
		# Account for burn/acid DoT + chain + splash multiplier roughly
		var mult := 1.0
		if c.has("chain_count"): mult = 1.0 + (float(c["chain_count"][0]) - 1.0) * 0.65
		elif float(c.get("splash", 0.0)) >= 90.0: mult = 1.45
		elif tid == "seismic_tower" or tid == "magma_fissure": mult = 1.80
		var e0 := d0 * mult
		var e1 := d1 * mult
		var e2 := d2 * mult
		var e3 := d3 * mult
		print("%-18s | %5d | %6.1f | %6.1f | %6.1f | %7.3f | %7.3f | %7.3f | %7.3f" % [
			tid, int(cost0), e0, e1, e2, e0/cost0, e1/cost1, e2/cost2, e3/cost3
		])

	print("\n=== 2. 15-LEVEL WAVE ECONOMY & PRESSURE AUDIT (Normal Difficulty, Base DPS/g=0.52, No Cards) ===")
	for reg in GameData.REGIONS:
		if not bool(reg["unlocked"]) or bool(reg.get("endless_region", false)): continue
		for lcfg in reg["levels"]:
			var layout := GameData.get_layout(lcfg["layout"])
			var lanes: Array = layout["lanes"]
			var avg_len := 0.0
			for lane in lanes:
				var ln := 0.0
				for i in range(lane.size() - 1):
					ln += (lane[i] as Vector2).distance_to(lane[i + 1] as Vector2)
				avg_len += ln
			avg_len /= float(lanes.size())

			var waves := GameData.get_waves_for(lcfg["wave_set"])
			var n_waves := mini(int(lcfg["waves_count"]), waves.size())
			var gold := float(lcfg["start_gold"])
			var hp_m := float(lcfg["hp_mult"])
			var spd_m := float(lcfg["spd_mult"])

			var max_p := 0.0
			var max_w := 0
			var min_p := 99.0
			var min_w := 0
			var w1_p := 0.0
			var walls: Array[String] = []
			var snoozes: Array[String] = []

			for wi in n_waves:
				var wcfg: Dictionary = waves[wi]
				var w_scale := pow(1.094, float(wi)) * hp_m
				var eff_hp := 0.0
				var bounty := 0.0
				var avg_spd := 0.0
				var total_cnt := 0
				var spawn_span := 0.0
				for grp in wcfg["groups"]:
					var ec: Dictionary = GameData.ENEMIES[grp["type"]]
					var cnt := int(grp["count"])
					var armor := float(ec["armor"])
					var shield_r := 0.24 if bool(ec["boss"]) else (0.28 if grp["type"] in ["dark_knight", "frost_lich", "obsidian_brute", "ice_troll", "storm_gargoyle"] else 0.0)
					# Average tower has ~40% armor pierce
					var arm_mult := 1.0 / maxf(0.25, 1.0 - armor * 0.60)
					eff_hp += float(cnt) * float(ec["hp"]) * w_scale * (1.0 + shield_r) * arm_mult
					bounty += float(cnt) * float(ec["gold"])
					avg_spd += float(cnt) * float(ec["speed"]) * spd_m
					total_cnt += cnt
					spawn_span = maxf(spawn_span, float(grp["delay"]) + float(cnt) * float(grp["interval"]))
				avg_spd /= float(maxi(1, total_cnt))
				# Travel time on this level's road + spawn duration
				var fight_time := (avg_len / maxf(40.0, avg_spd)) * 0.72 + spawn_span * 0.55
				# Owned DPS grows smoothly with gold (0.50 base DPS/gold + card/synergy curve ~1 + 0.075*wi)
				var card_mult := 1.0 + float(int((wi + 1) / 2)) * 0.10
				var owned_dps := gold * 0.50 * card_mult
				var needed_dps := eff_hp / maxf(8.0, fight_time)
				var pressure := needed_dps / maxf(1.0, owned_dps)
				if wi == 0: w1_p = pressure
				if pressure > max_p: max_p = pressure; max_w = wi + 1
				if pressure < min_p: min_p = pressure; min_w = wi + 1
				if pressure > 1.05: walls.append("W%d(%.2f)" % [wi + 1, pressure])
				if wi >= 2 and pressure < 0.32: snoozes.append("W%d(%.2f)" % [wi + 1, pressure])
				gold += bounty + float(18 + (wi + 1) * 3)

			print("%-4s %-22s | len=%4dpx | W1=%.2f | min=%.2f(W%2d) | max=%.2f(W%2d) | EndGold=%5d | Walls=%s | Easy=%s" % [
				lcfg["id"], lcfg["name"].substr(0, 22), int(avg_len), w1_p, min_p, min_w, max_p, max_w, int(gold),
				",".join(walls) if not walls.is_empty() else "-",
				str(snoozes.size())
			])

	quit(0)
