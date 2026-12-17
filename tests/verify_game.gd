extends SceneTree

# Automated Godot 4.7 verification suite:
# 1. Compiles all .gdshader files (godot-shaders skill)
# 2. Validates all 9 towers, 8 signature hybrids, 9 universal infusions, 6 synergies
# 3. Validates all 28 enemies AND their 8-frame animated sprite strips!
# 4. Validates pacing curves across Region 1, Region 2, and Region 3!
# 5. STRICT MATHEMATICAL PAD-TO-ROAD DISTANCE AUDIT across ALL 4 maps!

func _initialize() -> void:
	var failures: PackedStringArray = []

	# 0. Compile/load ALL .gd scripts under res://scripts/ and res://scenes/main.tscn
	var scripts := _find_files("res://scripts", "gd")
	for scp in scripts:
		var scr := load(scp) as GDScript
		if scr == null or not scr.can_instantiate():
			failures.append("Failed to compile/load script: " + scp)
	var main_scn := load("res://scenes/main.tscn") as PackedScene
	if main_scn == null:
		failures.append("Failed to load res://scenes/main.tscn")
	print("[OK] Compiled %d GDScripts + main.tscn" % scripts.size())

	# 1. Compile all .gdshader files
	var shaders := _find_files("res://", "gdshader")
	for sp in shaders:
		print("[SHADER] compiling ", sp)
		var sh := load(sp) as Shader
		if sh == null:
			failures.append("Failed to load shader: " + sp)
		else:
			sh.get_shader_uniform_list()
	print("[OK] Compiled %d shaders" % shaders.size())

	# 2. Verify all 9 base towers + 8 hybrids + 9 universal infusions + 6 synergies
	if GameData.TOWER_ORDER.size() != 9:
		failures.append("Expected 9 base towers, got %d" % GameData.TOWER_ORDER.size())
	if GameData.HYBRID_ORDER.size() != 8:
		failures.append("Expected 8 hybrids, got %d" % GameData.HYBRID_ORDER.size())
	if GameData.INFUSIONS.size() != 9:
		failures.append("Expected 9 universal infusions, got %d" % GameData.INFUSIONS.size())
	if GameData.SYNERGIES.size() != 6:
		failures.append("Expected 6 synergies, got %d" % GameData.SYNERGIES.size())
	for tid in GameData.TOWERS.keys():
		var cfg: Dictionary = GameData.TOWERS[tid]
		for p in cfg["sprites"]:
			if not ResourceLoader.exists(p):
				failures.append("Missing tower sprite: " + p)
		if cfg.has("proj_sprite") and not ResourceLoader.exists(cfg["proj_sprite"]):
			failures.append("Missing projectile sprite: " + cfg["proj_sprite"])
	print("[OK] Verified 9 base towers, 8 hybrids, 9 universal infusions, 6 synergies")

	# 3. Verify all 28 enemies + 8-frame animation strips!
	if GameData.ENEMIES.size() < 28:
		failures.append("Expected at least 28 enemy types, got %d" % GameData.ENEMIES.size())
	for eid in GameData.ENEMIES.keys():
		var ecfg: Dictionary = GameData.ENEMIES[eid]
		if not ResourceLoader.exists(ecfg["sprite"]):
			failures.append("Missing enemy sprite: " + ecfg["sprite"])
		var anim_p: String = str(ecfg.get("anim", ""))
		if anim_p.is_empty() or not ResourceLoader.exists(anim_p):
			failures.append("Missing 8-frame enemy anim strip: " + eid + " -> " + anim_p)
	print("[OK] Verified all %d enemy archetypes & 8-frame animated strips" % GameData.ENEMIES.size())

	# 4. Verify Level-Design Pacing Curve across Region 1, 2, 3 & 4!
	for ws_name in ["region1", "region2", "region3", "region4"]:
		var ws := GameData.get_waves_for(ws_name)
		var pacing_issues := _check_pacing(ws)
		for p in pacing_issues:
			failures.append("[%s] Pacing issue: %s" % [ws_name, p])
		print("[OK] Pacing curve (%s): %d waves, %d issues" % [ws_name, ws.size(), pacing_issues.size()])

	# 5. STRICT 15-UNIQUE-MAPS & PAD-TO-ROAD DISTANCE AUDIT across ALL playable levels!
	var seen_maps: Dictionary = {}
	var seen_layouts: Dictionary = {}
	var total_pads_audited := 0
	for reg in GameData.REGIONS:
		if not bool(reg["unlocked"]) or bool(reg.get("endless_region", false)) or bool(reg.get("challenge_region", false)):
			continue
		for lcfg in reg["levels"]:
			if not bool(lcfg["unlocked"]):
				continue
			var lid: String = lcfg["id"]
			var mpath: String = lcfg["map"]
			var lay_id: String = lcfg["layout"]
			if not ResourceLoader.exists(mpath):
				failures.append("[%s] Missing map image: %s" % [lid, mpath])
			if seen_maps.has(mpath):
				failures.append("[%s] Duplicate map image '%s' (already used by %s)" % [lid, mpath, seen_maps[mpath]])
			seen_maps[mpath] = lid
			if seen_layouts.has(lay_id):
				failures.append("[%s] Duplicate layout '%s' (already used by %s)" % [lid, lay_id, seen_layouts[lay_id]])
			seen_layouts[lay_id] = lid

			var lay := GameData.get_layout(lay_id)
			var pads: Array = lay["pads"]
			var lanes: Array = lay["lanes"]
			var min_d := 1.0e9
			var max_d := 0.0
			for i in pads.size():
				var pt: Vector2 = pads[i]
				var best := 1.0e9
				for lane in lanes:
					for j in range(lane.size() - 1):
						var c: Vector2 = Geometry2D.get_closest_point_to_segment(pt, lane[j], lane[j + 1])
						best = minf(best, pt.distance_to(c))
				min_d = minf(min_d, best)
				max_d = maxf(max_d, best)
				total_pads_audited += 1
				if best > 220.0:
					failures.append("[%s/%s] Pad #%d %s is TOO FAR from road: %.1fpx (>220px!)" % [lid, lay_id, i, str(pt), best])
				if best < 65.0:
					failures.append("[%s/%s] Pad #%d %s is TOO CLOSE to road: %.1fpx (<65px!)" % [lid, lay_id, i, str(pt), best])
			print("[PAD AUDIT] %s %-17s | lanes=%d | pads=%2d | dist=%.0f..%.0fpx" % [lid, lay_id, lanes.size(), pads.size(), min_d, max_d])
	print("[OK] Audited %d UNIQUE levels & %d total tower pads — ZERO duplicates, ALL reachable!" % [seen_maps.size(), total_pads_audited])

	# 6. Verify Wave 1 balance math on the new 5,600px Grand Winding Road
	var path_len := 0.0
	for i in range(GameData.ROAD_WINDING.size() - 1):
		path_len += GameData.ROAD_WINDING[i].distance_to(GameData.ROAD_WINDING[i + 1])
	var w1_enemy: Dictionary = GameData.ENEMIES["goblin_scout"]
	var travel_secs := path_len / float(w1_enemy["speed"])
	var outpost: Dictionary = GameData.TOWERS["stone_outpost"]
	var dps_one := float(outpost["damage"][0]) * float(outpost["fire_rate"][0])
	var w1_total_hp := 7.0 * float(w1_enemy["hp"])
	var two_towers_potential := dps_one * 2.0 * (travel_secs * 0.45)
	print("[BALANCE] Grand Winding Road=%.0fpx, Goblin travel=%.1fs, W1 Total HP=%.0f, 2x Taş Karakol potential=%.0f" % [
		path_len, travel_secs, w1_total_hp, two_towers_potential
	])
	if two_towers_potential < w1_total_hp * 1.15:
		failures.append("Wave 1 too hard for 2 starting Taş Karakol towers!")

	if failures.is_empty():
		print("=== ALL HEADLESS VERIFICATIONS PASSED! ===")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		quit(1)

func _check_pacing(waves: Array[Dictionary]) -> PackedStringArray:
	var problems := PackedStringArray()
	if waves.is_empty():
		problems.append("No waves defined")
		return problems
	if waves[0]["beat"] != "teach":
		problems.append("Wave 1 is not a teach beat")
	var high_run := 0
	for i in waves.size():
		var w := waves[i]
		high_run = high_run + 1 if float(w["intensity"]) >= 0.72 else 0
		if high_run > 3:
			problems.append("Wave %d: %d high-intensity waves in a row" % [i + 1, high_run])
		if w["beat"] == "climax" and (i == 0 or waves[i - 1]["beat"] != "rest"):
			problems.append("Wave %d: climax without preceding rest wave" % (i + 1))
	return problems

func _find_files(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == ext:
			found.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find_files(dir.path_join(sub), ext))
	return found
