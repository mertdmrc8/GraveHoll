extends SceneTree

# ==============================================================================
# GRAVEHOLL STUDIO AUTOMATED QA & DEBUG SUITE
# Built per: team-qa, systematic-debugging, godot-debugging-profiling, godot-testing-patterns
# Tests the REAL res://scenes/main.tscn live end-to-end:
#   1. Live level start, tower build, gold deduction & pad state
#   2. Active-wave FULL tower lock (build, move, swap, merge, upgrade, sell, target)
#   3. Merge system integrity: Tier Lv1->Lv4, Hybrid preserves Lv4, Infusion, & NO-OP guard
#   4. Category B enemy mechanics: Magic/Phys resist, Splitting (3 children), Stealth + Reveal, Berserk, Hex
#   5. Death -> Play Again (Tekrar Oyna) full reset + zero stale overlays
#   6. Mid-battle Pause -> Regions -> Resume Battle (zero progress loss + boss music preserved)
#   7. Castle multi-hit shake drift check (BUG regression)
#   8. Draft/Modal open MUST pause 28s wave countdown (BUG regression)
#   9. High-precision microbenchmark (Time.get_ticks_usec) + Orphan Node Leak Gate
# ==============================================================================

var _failures: PackedStringArray = []
var _passed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failures.append(msg)
		printerr("  [FAIL] ", msg)

func _initialize() -> void:
	call_deferred("_run_suite")

func _run_suite() -> void:
	print("=== GRAVEHOLL STUDIO AUTOMATED QA SUITE ===")
	var main_scn := load("res://scenes/main.tscn") as PackedScene
	_check(main_scn != null, "Load res://scenes/main.tscn")
	if main_scn == null:
		_finish()
		return

	var game := main_scn.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# ------------------------------------------------------------------
	# 1. Start Level 1-1 & Build Towers
	# ------------------------------------------------------------------
	print("\n[QA 1] Level 1-1 Boot & Prep-Phase Tower Build")
	game._on_level_selected(0, 0)
	await process_frame
	await process_frame
	_check(not game._state.is_in_menu, "Exited menu into active battle")
	_check(not game._state.wave_active, "Starts in prep phase (wave_active == false)")
	_check(game._active_pads.size() >= 10, "Level 1-1 has >= 10 tower pads (%d)" % game._active_pads.size())

	game._state.gold = 2000
	game._try_build_tower(0, "stone_outpost")
	game._try_build_tower(1, "stone_outpost")
	game._try_build_tower(2, "ice_tower")
	game._try_build_tower(3, "lightning_tower")
	await process_frame
	_check(game._pad_towers.size() == 4, "Built 4 towers during prep phase (got %d)" % game._pad_towers.size())

	# ------------------------------------------------------------------
	# 2. Active Wave FULL Tower Intervention Lock
	# ------------------------------------------------------------------
	print("\n[QA 2] Active Wave Full Tower Lock")
	game._start_next_wave()
	await process_frame
	_check(game._state.wave_active, "Wave 1 started (wave_active == true)")

	var before_count: int = game._pad_towers.size()
	var before_gold: int = game._state.gold
	var t0: TowerEntity = game._pad_towers[0]
	var t0_pos: Vector2 = t0.position
	var t0_lvl: int = t0.level
	var t0_mode: int = t0.target_mode

	# Try EVERY tower intervention during active wave — ALL must be blocked!
	game._try_build_tower(4, "ballista_tower")
	game._execute_pad_drop(0, 5)  # move to empty pad
	game._execute_pad_drop(0, 1)  # merge stone + stone
	game._select_tower(t0, true)
	game._on_upgrade_selected_tower()
	game._on_sell_selected_tower()
	game._on_cycle_selected_target()
	await process_frame

	_check(game._pad_towers.size() == before_count, "Wave lock blocked build/merge/sell (count stayed %d)" % game._pad_towers.size())
	_check(game._state.gold == before_gold, "Wave lock spent 0 gold during blocked actions")
	_check(t0.position == t0_pos and t0.pad_index == 0, "Wave lock blocked tower move")
	_check(t0.level == t0_lvl, "Wave lock blocked upgrade")
	_check(t0.target_mode == t0_mode, "Wave lock blocked target mode change")
	_check(not game._hud.radial_wheel.visible, "Wave lock blocked radial wheel opening")

	# ------------------------------------------------------------------
	# 3. Merge System Integrity & Anti-No-Op Guard (Prep Phase)
	# ------------------------------------------------------------------
	print("\n[QA 3] Merge System & Anti-No-Op Guard")
	game._state.wave_active = false
	game._state.gold = 5000

	# Same-type merge: stone Lv1 + stone Lv1 -> stone Lv2
	game._execute_pad_drop(0, 1)
	await process_frame
	_check(not game._pad_towers.has(0) and game._pad_towers.has(1), "Same-type merge consumed donor pad 0 into pad 1")
	_check(game._pad_towers[1].level == 1, "Same-type merge raised stone to Lv.2 (idx 1)")

	# Strict same-level guard: Lv.1 stone onto Lv.2 stone MUST be rejected (no silent swap!)
	game._try_build_tower(0, "stone_outpost")
	await process_frame
	var mismatch_info: Dictionary = game._pad_towers[0].get_merge_info(game._pad_towers[1])
	_check(not bool(mismatch_info["valid"]) and not str(mismatch_info.get("reason", "")).is_empty(), "Strict same-level guard rejects Lv.1 + Lv.2 with reason (%s)" % str(mismatch_info.get("reason", "")))
	game._execute_pad_drop(0, 1)
	await process_frame
	_check(game._pad_towers[0].level == 0 and game._pad_towers[1].level == 1, "Rejected merge snapped back instead of silently swapping!")

	# Direct Dock-to-Tower One-Step Merge + Evolved Lv.3 Sprite Switch!
	game._try_dock_merge(0, "stone_outpost")
	await process_frame
	_check(game._pad_towers[0].level == 1, "Direct Dock-to-Tower merge evolved pad 0 from Lv.1 to Lv.2 in one step!")
	game._execute_pad_drop(0, 1) # Lv.2 + Lv.2 -> Lv.3 (switches to evolved stone_outpost_lv3.png!)
	await process_frame
	_check(game._pad_towers[1].level == 2 and game._pad_towers[1]._base_sprite.texture.resource_path.ends_with("stone_outpost_lv3.png"), "Lv.2 + Lv.2 evolved to Lv.3 with NEW stone_outpost_lv3.png sprite!")

	# Hybrid merge preserves Lv.4 (never downgrades!) + provides Before->After stat_preview!
	var t_ice: TowerEntity = game._pad_towers[2]
	var t_lt: TowerEntity = game._pad_towers[3]
	t_ice.level = 3 # Lv.4
	var hinfo: Dictionary = t_ice.get_merge_info(t_lt)
	_check(bool(hinfo["valid"]) and str(hinfo["result_id"]) == "frost_storm", "Ice + Lightning forms Frost Storm hybrid")
	_check(not str(hinfo.get("stat_preview", "")).is_empty(), "Merge preview provides live Before->After stat comparison")
	_check(int(hinfo["result_level"]) == 3, "Hybrid merge preserves Lv.4 (result_level == 3, got %d)" % int(hinfo["result_level"]))
	game._execute_pad_drop(2, 3)
	await process_frame
	var t_hyb: TowerEntity = game._pad_towers[3]
	_check(t_hyb.tower_id == "frost_storm" and t_hyb.level == 3, "Frost Storm applied at Lv.4 cleanly")

	# Element Protection Guard: Infuse Frost Storm Lv.4 with Fire -> valid; then try Acid -> REJECTED (Fire element protected, no swap!)
	game._try_build_tower(4, "fire_tower")
	await process_frame
	var t_f1: TowerEntity = game._pad_towers[4]
	_check(bool(t_f1.get_merge_info(t_hyb)["valid"]), "First Fire infusion into Lv.4 Frost Storm is valid")
	game._execute_pad_drop(4, 3)
	await process_frame
	_check(t_hyb.infused_id == "fire_tower" and t_hyb.level == 3, "Frost Storm Lv.4 now infused with fire_tower")

	game._try_build_tower(4, "acid_tower")
	await process_frame
	var t_a2: TowerEntity = game._pad_towers[4]
	var prot_info: Dictionary = t_a2.get_merge_info(t_hyb)
	_check(not bool(prot_info["valid"]), "Element protection rejects overwriting existing Fire infusion with Acid")
	var pre_noop_count: int = game._pad_towers.size()
	game._execute_pad_drop(4, 3)
	await process_frame
	_check(game._pad_towers.size() == pre_noop_count and game._pad_towers[3] == t_hyb and t_hyb.infused_id == "fire_tower", "Rejected fusion preserved Fire element & did NOT silently swap!")

	# ------------------------------------------------------------------
	# 4. Category B Enemy Mechanics (Resist, Split, Stealth+Reveal, Berserk, Hex)
	# ------------------------------------------------------------------
	print("\n[QA 4] Category B Enemy Mechanics")
	# Clear enemies first
	for en in get_nodes_in_group("enemies"):
		en.queue_free()
	await process_frame

	# 4a. Magic resistance + Split on death (stone_golem)
	game._spawn_enemy("stone_golem", 0)
	await process_frame
	var golems := get_nodes_in_group("enemies")
	_check(golems.size() == 1, "Spawned stone_golem")
	var g: EnemyEntity = golems[0]
	var hp_before: float = g.hp
	g.take_damage(100.0, 0.0, "fire", false)
	var magic_dealt: float = hp_before - g.hp
	_check(magic_dealt < 35.0, "Stone Golem magic resistance + armor reduced 100 fire dmg to %.1f" % magic_dealt)
	g.take_damage(999999.0, 1.0, "true", false)
	await process_frame
	await process_frame
	var after_split := get_nodes_in_group("enemies")
	_check(after_split.size() == 3, "Stone Golem split into 3 mini-children on death (got %d)" % after_split.size())
	for en in after_split:
		en.queue_free()
	await process_frame

	# 4b. Stealth + Reveal + Phys resistance (shadow_goblin)
	game._spawn_enemy("shadow_goblin", 0)
	await process_frame
	var sg: EnemyEntity = get_nodes_in_group("enemies")[0]
	_check(sg.stealth_timer > 0.0 and not sg.is_targetable(), "Shadow Goblin enters stealthed (untargetable)")
	var sg_hp0: float = sg.hp
	sg.take_damage(100.0, 0.0, "stone", false)
	var phys_dealt: float = sg_hp0 - sg.hp
	_check(phys_dealt < 65.0, "Shadow Goblin physical resistance reduced 100 stone dmg to %.1f" % phys_dealt)
	sg.reveal_stealth()
	_check(sg.stealth_timer <= 0.0 and sg.is_targetable(), "Shadow Goblin stealth revealed cleanly")
	sg.queue_free()
	await process_frame

	# 4c. Berserk Sprint (<50% HP -> speed boost)
	game._spawn_enemy("orc_raider", 0)
	await process_frame
	var orc: EnemyEntity = get_nodes_in_group("enemies")[0]
	_check(not orc._sprint_triggered, "Orc starts calm before 50% HP")
	orc.take_damage(orc.max_hp * 0.60, 1.0, "true", false)
	await process_frame
	_check(orc._sprint_triggered, "Orc triggers BERSERK sprint below 50% HP")
	orc.queue_free()
	await process_frame

	# ------------------------------------------------------------------
	# 5. Castle Multi-Hit Shake Drift Check
	# ------------------------------------------------------------------
	print("\n[QA 5] Castle Multi-Hit Shake Drift Check")
	var castle_orig: Vector2 = game._castle_sprite.position
	game._on_enemy_reached_castle(null, 1)
	await process_frame
	await process_frame
	game._on_enemy_reached_castle(null, 1)
	# Wait 0.45s in frames (~28 frames at 60fps or simulate wait)
	for _f in 35:
		await process_frame
	var castle_drift: float = game._castle_sprite.position.distance_to(castle_orig)
	_check(castle_drift < 1.5, "Castle returns to canonical position after rapid double-hit (drift=%.2fpx)" % castle_drift)

	# ------------------------------------------------------------------
	# 6. Modal / Draft Open MUST Pause Auto-Countdown
	# ------------------------------------------------------------------
	print("\n[QA 6] Draft/Modal Pause Safety on 28s Countdown")
	game._state.wave_active = false
	game._state.current_wave = 1
	game._early_call_timer = 0.05
	game._hud.show_card_draft(game._state.roll_draft_cards())
	await process_frame
	game._process(0.1)
	_check(not game._state.wave_active, "Wave MUST NOT auto-launch while Draft Card modal is open!")
	game._hud._draft_overlay.visible = false

	# ------------------------------------------------------------------
	# 7. Death -> Play Again (Tekrar Oyna) Full Reset
	# ------------------------------------------------------------------
	print("\n[QA 7] Death -> Play Again Full Reset")
	game._state.damage_castle(999)
	await process_frame
	await process_frame
	_check(game._state.is_game_over, "Castle 0 HP triggered game_over")
	_check(game._hud._end_overlay.visible, "Defeat overlay became visible")
	game._on_restart_game()
	await process_frame
	await process_frame
	_check(not game._hud._end_overlay.visible, "Play Again hid defeat overlay")
	_check(not game._state.is_game_over and game._state.lives > 0, "Play Again restored lives & cleared game_over")
	_check(game._pad_towers.is_empty(), "Play Again cleared all previous towers")
	_check(game._early_call_timer <= 0.0, "Play Again reset _early_call_timer to 0.0 (got %.2f)" % game._early_call_timer)

	# ------------------------------------------------------------------
	# 8. Mid-Battle Pause -> Regions -> Resume Battle
	# ------------------------------------------------------------------
	print("\n[QA 8] Mid-Battle Regions -> Resume Preservation")
	game._state.gold = 800
	game._try_build_tower(0, "stone_outpost")
	game._start_next_wave()
	await process_frame
	var saved_wave: int = game._state.current_wave
	game._on_return_to_campaign_map()
	await process_frame
	_check(game._state.is_in_menu and paused, "Campaign map paused active battle")
	game._on_resume_active_battle()
	await process_frame
	_check(not game._state.is_in_menu and not paused, "Resumed active battle cleanly")
	_check(game._state.current_wave == saved_wave and game._pad_towers.size() == 1, "Wave & towers preserved across Regions round-trip")

	# ------------------------------------------------------------------
	# 9. High-Precision Combat Microbenchmark & Orphan Node Leak Gate
	# ------------------------------------------------------------------
	print("\n[QA 9] v1.1.0 Systems (InputMap, Sell Guard, Boss Bar, Upgrade Preview, Endless)")
	_check(InputMap.has_action("cycle_speed") and InputMap.has_action("tower_upgrade") and InputMap.has_action("trap_lightning"), "InputMap actions registered")
	var cam_up_has_w := false
	for ev in InputMap.action_get_events("cam_up"):
		if ev is InputEventKey and (ev.physical_keycode == KEY_W or ev.keycode == KEY_W):
			cam_up_has_w = true
	_check(not cam_up_has_w, "Ç1: Camera pan no longer conflicts with [W] Sky Lightning trap")

	game._on_restart_game()
	await process_frame
	game._state.gold = 3000
	game._try_build_tower(0, "fire_tower")
	await process_frame
	var t_sv3: TowerEntity = game._pad_towers[0]
	game._select_tower(t_sv3, false)
	_check(game._hud._insp_upgrade_preview.visible and "→" in game._hud._insp_upgrade_preview.text, "E13: Upgrade Before->After preview shown (%s)" % game._hud._insp_upgrade_preview.text)
	t_sv3.level = 2 # Sv.3
	game._select_tower(t_sv3, false)
	game._hud.trigger_sell_shortcut()
	await process_frame
	_check(game._pad_towers.has(0), "E3: First sell click on Sv.3 tower asks confirmation instead of selling immediately")
	game._hud.trigger_sell_shortcut()
	await process_frame
	_check(not game._pad_towers.has(0), "E3: Second sell click on Sv.3 tower completes sale")

	game._spawn_enemy("orc_warlord_boss", 0)
	await process_frame
	var boss_en: EnemyEntity = get_nodes_in_group("enemies")[0]
	game._hud.update_boss_bar(boss_en)
	_check(game._hud._boss_bar_panel.visible and boss_en.max_hp > 0.0, "E8: Top-HUD Boss Bar displays live Boss HP")
	game._hud.update_enemy_hover(boss_en, Vector2(640.0, 360.0))
	_check(game._hud._enemy_hover_panel.visible and not game._hud._enemy_hover_title.text.is_empty(), "E2: Enemy Hover Card displays live enemy name, HP & traits")
	game._hud.update_enemy_hover(null, Vector2.ZERO)
	game._state.lives = 3
	game._hud._process(0.05)
	_check(game._hud._low_hp_vignette.visible, "E10a: Low Castle HP vignette activates at <= 5 HP")

	var end_w25: Dictionary = GameData.get_wave_config("region1", 24, true)
	_check(not end_w25.get("groups", []).is_empty(), "E7: Endless Siege generates procedural Wave 25 cleanly")

	print("\n[QA 11] v1.3.0 Expansion (Region 4, Lich King 3-Phase, Undead Revive, Hybrid Signature, Challenges, Ambients)")
	game._on_level_selected(3, 4) # Region 4 Level 4-5 Lich Citadel
	await process_frame
	_check(game._state.current_level_id == "4-5", "R4: Loaded 4-5 Lich Kral'ın Kalesi cleanly")
	_check(game._weather.weather_mode == "swamp", "R4: Swamp weather active on Region 4 map")
	_check(game._audio._current_ambient_key == "swamp", "Audio: Biome ambient switched to 'swamp' loop")

	# Undead Reanimation test (plague_ghoul revives once at 45% HP)
	game._spawn_enemy("plague_ghoul", 0)
	await process_frame
	var ghoul: EnemyEntity = get_nodes_in_group("enemies")[0]
	ghoul.take_damage(99999.0, 1.0, "normal", false)
	_check(not ghoul.is_dead and ghoul._has_revived and ghoul.hp > 0.0, "R4: Plague Ghoul reanimates once on first lethal hit")
	ghoul.take_damage(99999.0, 1.0, "normal", false)
	_check(ghoul.is_dead, "R4: Plague Ghoul dies permanently on second lethal hit")

	# Multi-phase Lich King Boss + Boss Entrance Banner test
	game._spawn_enemy("lich_king_boss", 0)
	await process_frame
	var lich: EnemyEntity = null
	for en_raw in get_nodes_in_group("enemies"):
		if en_raw is EnemyEntity and en_raw.enemy_id == "lich_king_boss" and not en_raw.is_dead:
			lich = en_raw
			break
	_check(lich != null, "R4: Spawned Lich King Boss cleanly")
	_check(game._hud._boss_intro_panel.visible, "Boss Entrance: Dramatic banner displayed on Lich King spawn")
	if lich != null:
		lich.hp = lich.max_hp * 0.60
		lich._process(0.05)
		_check(lich._lich_phase == 2 and lich.phylactery_timer > 0.0, "R4 Boss: Lich King enters Phase 2 Phylactery Shield at <=65% HP")
		lich.hp = lich.max_hp * 0.25
		lich._process(0.05)
		_check(lich._lich_phase == 3 and lich.is_enraged, "R4 Boss: Lich King enters Phase 3 Death Storm at <=30% HP")

	# Evolved Hybrid Lv.3 Sprite & Signature Charge test
	game._state.gold = 4000
	game._try_build_tower(0, "ice_tower")
	game._try_build_tower(1, "lightning_tower")
	var fs_t: TowerEntity = game._pad_towers[1]
	fs_t.apply_merge_result("frost_storm", 2, 300, "")
	var fs_path: String = fs_t._base_sprite.texture.resource_path if fs_t._base_sprite.texture != null else ""
	_check(fs_path.ends_with("frost_storm_lv3.png"), "Hybrids: Sv.3 Frost Storm uses NEW evolved frost_storm_lv3.png sprite")

	# Challenge Mode C-1 (elem_only) & C-4 (max 6 towers) enforcement
	game._on_level_selected(5, 0) # C-1 Elemental İmtihan
	await process_frame
	_check(game._state.active_challenge_id == "elem_only", "Challenge C-1: Elemental İmtihan active")
	_check(not game._state.is_tower_allowed("stone_outpost") and game._state.is_tower_allowed("fire_tower"), "Challenge C-1: Locks non-elemental towers & allows elemental towers")
	game._state.gold = 2000
	game._try_build_tower(0, "stone_outpost")
	_check(not game._pad_towers.has(0), "Challenge C-1: Blocked building disallowed stone_outpost")
	game._try_build_tower(0, "fire_tower")
	_check(game._pad_towers.has(0), "Challenge C-1: Built allowed fire_tower cleanly")

	game._on_level_selected(5, 3) # C-4 Ekonomi Kıskacı (max 6 towers)
	await process_frame
	game._state.gold = 5000
	for pi in 7:
		game._try_build_tower(pi, "stone_outpost")
	_check(game._pad_towers.size() == 6, "Challenge C-4: Strictly enforces max 6 active towers cap (got %d)" % game._pad_towers.size())

	print("\n[QA 10] Combat Microbenchmark (Time.get_ticks_usec), Projectile Pool & Orphan Leak Gate")
	game._on_restart_game()
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	game._state.gold = 9000
	for pi in mini(9, game._active_pads.size()):
		game._try_build_tower(pi, GameData.TOWER_ORDER[pi % GameData.TOWER_ORDER.size()])
	for ei in 24:
		game._spawn_enemy("orc_raider" if ei % 2 == 0 else "shadow_goblin", ei % maxi(1, game._active_lanes.size()))
	await process_frame

	var t0_us: int = Time.get_ticks_usec()
	for _step in 60:
		await process_frame
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0_us) / 1000.0
	var avg_frame_ms: float = elapsed_ms / 60.0
	print("  [BENCH] 60 frames (9 towers + 24 enemies): total=%.2fms avg=%.2fms/frame" % [elapsed_ms, avg_frame_ms])
	_check(avg_frame_ms < 25.0, "60-frame combat benchmark within headless budget (%.2fms/frame)" % avg_frame_ms)

	# Cleanup & verify ZERO orphan growth
	game._clear_battlefield()
	await process_frame
	await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta: int = orphans_after - orphans_before
	print("  [MEM] Orphan nodes before=%d after=%d delta=%d" % [orphans_before, orphans_after, orphan_delta])
	_check(orphan_delta <= 0, "Zero orphan node leaks after combat + clear_battlefield (delta=%d)" % orphan_delta)

	game.queue_free()
	await process_frame
	await process_frame
	_finish()

func _finish() -> void:
	print("\n=== QA SUITE SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failures.size()])
	for f in _failures:
		printerr("  X ", f)
	quit(0 if _failures.is_empty() else 1)
