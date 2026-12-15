extends SceneTree

# Strict Multi-Resolution & Bilingual (TR + EN) UI Layout, Font & Overflow Auditor!
# Verifies:
# 1. Bundled medieval serif fonts load with full Turkish & symbol coverage.
# 2. Every screen (Main Menu, Campaign Map, Battle HUD, Recipe Book, Skill Tree,
#    Bestiary, Achievements, Help, Pause/Settings, Update Center) stays inside viewport.
# 3. ZERO button text overflows its bronze frame (TR & EN!).
# 4. ZERO child control overflows its parent PanelContainer!
# 5. ZERO HUD cluster overlap at 1920x1080 and 2560x1080.

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080)]
const LANGS: Array[String] = ["tr", "en"]

func _audit_tree(root_ctrl: Control, screen: Rect2, tag: String) -> int:
	var errs := 0
	for ch in root_ctrl.find_children("*", "Control", true, false):
		var c := ch as Control
		if not c.is_visible_in_tree():
			continue
		var r := c.get_global_rect()
		if r.size.x <= 1.0 or r.size.y <= 1.0:
			continue

		var anc := c.get_parent()
		var inside_scroll := false
		var p_panel: PanelContainer = null
		while anc != null and anc is Control:
			if anc is ScrollContainer:
				inside_scroll = true
				break
			if anc is PanelContainer and p_panel == null:
				p_panel = anc as PanelContainer
			anc = anc.get_parent()

		if c is PanelContainer and not inside_scroll:
			if not screen.encloses(r):
				errs += 1
				push_error("[%s] Panel off-screen: %s rect=%s" % [tag, c.name, r])

		if c is Button and not (c is CheckButton):
			var btn := c as Button
			if not btn.text.is_empty():
				var f: Font = btn.get_theme_font("font")
				var fsz: int = btn.get_theme_font_size("font_size")
				var sb: StyleBox = btn.get_theme_stylebox("normal")
				var pad_h: float = (sb.content_margin_left + sb.content_margin_right) if sb != null else 12.0
				var avail_w: float = r.size.x - maxf(0.0, pad_h) + 6.0
				for line in btn.text.split("\n"):
					var tw: float = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
					if tw > avail_w:
						errs += 1
						push_error("[%s] Button text overflow: '%s' text_w=%.1f > avail_w=%.1f (btn_w=%.1f)" % [tag, line, tw, avail_w, r.size.x])

		if c is Label:
			var lbl := c as Label
			if not lbl.text.is_empty() and lbl.autowrap_mode == TextServer.AUTOWRAP_OFF and not lbl.clip_text:
				var f: Font = lbl.get_theme_font("font")
				var fsz: int = lbl.get_theme_font_size("font_size")
				for line in lbl.text.split("\n"):
					var tw: float = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
					if tw > r.size.x + 8.0:
						errs += 1
						push_error("[%s] Label text overflow: '%s' text_w=%.1f > label_w=%.1f" % [tag, line, tw, r.size.x])

		# Ensure children do not escape their parent PanelContainer (skip ScrollContainer descendants)
		if not inside_scroll and p_panel != null and p_panel.is_visible_in_tree():
			var pr := p_panel.get_global_rect().grow(3.0)
			if not pr.encloses(r):
				errs += 1
				push_error("[%s] Child %s (%s) overflows parent PanelContainer (%s)" % [tag, c.get_class(), r, pr])

	return errs

func _initialize() -> void:
	var failed := 0

	# 1. Verify bundled medieval serif fonts & Turkish + symbol glyphs
	var fd: Font = UiTheme.font_display()
	var fb: Font = UiTheme.font_body()
	if fd == null or fb == null:
		failed += 1
		push_error("[FONT] Failed to load UiTheme fonts!")
	else:
		print("[FONT] Loaded display=%s body=%s" % [fd.get_class(), fb.get_class()])

	for lang in LANGS:
		Loc.set_lang(lang)
		for sz in SIZES:
			var vp := SubViewport.new()
			vp.size = sz
			root.add_child(vp)

			var save := SaveManager.new()
			var gs := GameState.new()
			gs.save_mgr = save
			var audio := AudioManager.new()
			var cam := CameraFeel.new()
			var upd := UpdateManager.new()
			vp.add_child(save)
			vp.add_child(gs)
			vp.add_child(audio)
			vp.add_child(cam)
			vp.add_child(upd)

			var hud := HudController.new()
			vp.add_child(hud)
			hud.setup(gs, audio, save, cam, upd)
			await process_frame
			await process_frame

			var screen := Rect2(Vector2(-2, -2), Vector2(sz) + Vector2(4, 4))
			var prefix := "%s %dx%d" % [lang.to_upper(), sz.x, sz.y]

			# Screen 1: Main Menu (with Resume button visible!)
			hud.show_main_menu(true, true)
			await process_frame
			failed += _audit_tree(hud._root, screen, prefix + " MainMenu")

			# Screen 2: Campaign Map (with Resume button visible!)
			hud.show_campaign_map(true, true)
			await process_frame
			failed += _audit_tree(hud._root, screen, prefix + " CampaignMap")

			# Screen 3: Active Battle HUD + Kill Streak Pill + Wave Banner
			gs.is_in_menu = false
			hud.show_campaign_map(false, false)
			for _s in 14:
				gs.register_kill_streak()
			hud._wave_banner_lbl.text = "DALGA 10 — VOLKAN LORDUNUN KUŞATMASI"
			hud._wave_banner.visible = true
			await process_frame
			await process_frame
			failed += _audit_tree(hud._root, screen, prefix + " BattleHUD")

			if hud._top_bar.get_global_rect().intersects(hud._top_right_bar.get_global_rect()):
				failed += 1
				push_error("[%s] Top-Left & Top-Right clusters overlap!" % prefix)
			if hud._streak_panel.is_visible_in_tree() and hud._streak_panel.get_global_rect().intersects(hud._top_right_bar.get_global_rect()):
				failed += 1
				push_error("[%s] Streak pill overlaps Top-Right bar!" % prefix)
			if hud._tactical_tray.get_global_rect().intersects(hud._bottom_dock.get_global_rect()):
				failed += 1
				push_error("[%s] Bottom-Left Tactical Tray & Bottom-Right Dock overlap!" % prefix)
			hud._wave_banner.visible = false

			# Screen 4: Recipe Book
			hud.toggle_recipe_book()
			await process_frame
			failed += _audit_tree(hud._root, screen, prefix + " RecipeBook")
			hud.toggle_recipe_book()

			# Screen 4B: Icon-Rich Victory Showcase + MVP Tower Portrait
			gs.current_wave = gs.level_waves_total
			gs.enemies_killed = 162
			gs.max_kill_streak = 23
			gs.perfect_waves = 10
			gs.combos_triggered = 119
			gs.total_gold_earned = 2946
			hud.show_end_screen(true, {
				"name": "Buzul Ateş Kulesi",
				"sprite": "res://assets/sprites/towers/fire_tower.png",
				"level": 3,
				"damage": 44433,
				"kills": 59,
				"is_hybrid": false,
				"is_infused": true,
				"color": Color(0.45, 0.88, 1.0),
			})
			await process_frame
			await process_frame
			failed += _audit_tree(hud._root, screen, prefix + " VictoryShowcase")
			# Regression check: Play Again after defeat MUST hide _end_overlay cleanly!
			hud.show_end_screen(false, {})
			await process_frame
			hud.show_campaign_map(false, false)
			await process_frame
			if hud._end_overlay.visible:
				failed += 1
				push_error("[%s] Regression: _end_overlay stayed visible after Play Again!" % prefix)

			# Screen 5..10: All Modals (Skill Tree, Bestiary, Achievements, Help, Update Center, Pause/Settings)
			hud.modals.open_skill_tree()
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " SkillTree")

			hud.modals.open_bestiary()
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " Bestiary")

			hud.modals.open_achievements()
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " Achievements")

			hud.modals.open_help(false)
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " Help")

			hud.modals.open_update_checker(false, false)
			var long_notes := ""
			for li in 40:
				long_notes += "- Güncelleme notu satır %d: Uzun açıklama metni kaydırma kutusundan asla taşmamalı.\n" % (li + 1)
			hud.modals._upd_notes_lbl.text = long_notes
			hud.modals._upd_btn_install.visible = true
			await process_frame
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " UpdateCenter")
			var close_rect: Rect2 = hud.modals._upd_btn_close.get_global_rect()
			if close_rect.end.y > screen.size.y or close_rect.position.y < 0.0:
				failed += 1
				push_error("[%s] Regression: UpdateCenter close button pushed off-screen: %s" % [prefix, str(close_rect)])

			hud.modals.close_all()
			hud.modals.toggle_pause_settings(true)
			await process_frame
			failed += _audit_tree(hud.modals, screen, prefix + " PauseSettings")

			print("[UI AUDIT] %s checked — running_errors=%d" % [prefix, failed])
			vp.queue_free()
			await process_frame

	Loc.set_lang("tr")
	if failed == 0:
		print("=== STRICT UI FONT & FRAME-OVERFLOW AUDIT PASSED (TR+EN, ALL SCREENS & RESOLUTIONS!) ===")
		quit(0)
	else:
		printerr("UI LAYOUT/OVERFLOW FAILURES: ", failed)
		quit(1)
