class_name ModalsController
extends Control

# Clean modular container for:
# - #2 Permanent Star Skill Tree (Yetenek Ağacı)
# - #15 Enemy Bestiary (Düşman Ansiklopedisi — all 28 enemies!)
# - #18 Achievements Panel + Live Toast Popup (Başarımlar + Hibrit Keşif Bildirimi)
# - #19 Pause & Settings Menu (ESC: Volume sliders, Fullscreen, Damage numbers, Pan speed)
# - Help & Mechanics Guide ([H] YARDIM)

signal settings_changed()
signal language_toggled()
signal resume_pressed()
signal restart_pressed()
signal return_to_map_pressed()
signal return_to_main_menu_pressed()
signal quit_game_pressed()

var _save: SaveManager
var _audio: AudioManager
var _camera: CameraFeel
var _updater: UpdateManager

var _skill_overlay: ColorRect
var _skill_stars_lbl: Label
var _skill_grid: GridContainer

var _bestiary_overlay: ColorRect
var _ach_overlay: ColorRect
var _ach_grid: GridContainer
var _help_overlay: ColorRect

var _update_overlay: ColorRect
var _upd_ver_lbl: Label
var _upd_status_lbl: Label
var _upd_notes_lbl: Label
var _upd_bar: ProgressBar
var _upd_btn_install: Button
var _upd_btn_cancel: Button
var _upd_btn_browser: Button
var _upd_btn_check: Button
var _upd_btn_close: Button

var _pause_overlay: ColorRect
var _pause_title_lbl: Label
var _pause_battle_btns: HBoxContainer
var _music_slider: HSlider
var _sfx_slider: HSlider
var _pan_slider: HSlider
var _chk_fullscreen: CheckButton
var _chk_dmg_nums: CheckButton
var _chk_screen_shake: CheckButton
var _btn_lang: Button

var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_desc: Label

static var _icon_cache: Dictionary = {}

func setup(save_mgr: SaveManager, audio: AudioManager, cam: CameraFeel, updater: UpdateManager = null) -> void:
	_save = save_mgr
	_audio = audio
	_camera = cam
	_updater = updater
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiTheme.make_root_theme()

	_build_skill_tree()
	_build_bestiary()
	_build_achievements()
	_build_help_modal()
	_build_update_modal()
	_build_pause_settings()
	_build_toast()

	_save.achievement_unlocked.connect(_show_achievement_toast)
	_save.hybrid_discovered.connect(_show_hybrid_discovered_toast)
	_connect_updater_signals()
	_apply_saved_settings()

func _get_icon(path: String) -> Texture2D:
	if not _icon_cache.has(path):
		_icon_cache[path] = load(path)
	return _icon_cache[path]

func _make_style(bg: Color, border: Color, bw: int = 2, radius: int = 12) -> StyleBox:
	if bw >= 3 or radius >= 16:
		return UiTheme.panel_wood(false, Color.WHITE, 28, 22)
	var tint := Color.WHITE
	if bg.g > bg.r + 0.04 and bg.g > bg.b + 0.04:
		tint = Color(0.86, 1.04, 0.86)
	elif border.r > 0.85 and border.g > 0.72 and border.b < 0.40:
		tint = Color(1.06, 1.00, 0.88)
	return UiTheme.panel_stone(true, tint, 14, 10)

func _style_btn(btn: Button, bg: Color, _hover: Color, _border: Color, fs: int = 15) -> void:
	var variant := "bronze"
	if bg.r > bg.g + 0.16 and bg.r > bg.b + 0.16:
		variant = "crimson"
	elif bg.g > bg.r + 0.08 and bg.g > bg.b + 0.08:
		variant = "emerald"
	elif bg.b > bg.r + 0.10:
		variant = "sapphire"
	elif bg.r > 0.36 and bg.g > 0.26 and bg.b < 0.18:
		variant = "gold"
	elif bg.r < 0.24 and bg.g < 0.24 and bg.b < 0.26:
		variant = "stone"
	UiTheme.style_button(btn, variant, fs)

func is_any_open() -> bool:
	return _skill_overlay.visible or _bestiary_overlay.visible or _ach_overlay.visible or _pause_overlay.visible or _help_overlay.visible or _update_overlay.visible

func close_all() -> void:
	if _updater != null and _updater.is_busy():
		return
	_skill_overlay.visible = false
	_bestiary_overlay.visible = false
	_ach_overlay.visible = false
	_help_overlay.visible = false
	_update_overlay.visible = false
	_pause_overlay.visible = false
	if _toast_panel != null:
		_toast_panel.visible = false
	if is_inside_tree():
		get_tree().paused = false

func hide_toast() -> void:
	if _toast_panel != null:
		_toast_panel.visible = false

func open_skill_tree() -> void:
	close_all()
	_refresh_skill_tree()
	_skill_overlay.visible = true

func open_bestiary() -> void:
	close_all()
	_bestiary_overlay.visible = true
	get_tree().paused = true

func open_achievements() -> void:
	close_all()
	_refresh_achievements()
	_ach_overlay.visible = true

func open_help(pause_world: bool = true) -> void:
	if _help_overlay.visible:
		close_all()
		return
	close_all()
	_help_overlay.visible = true
	if pause_world:
		get_tree().paused = true

func open_update_checker(auto_check: bool = true, pause_world: bool = false) -> void:
	if _updater != null and _updater.is_busy():
		_update_overlay.visible = true
		return
	close_all()
	_update_overlay.visible = true
	if pause_world:
		get_tree().paused = true
	if _updater != null:
		_upd_ver_lbl.text = Loc.t("Mevcut Sürüm: v%s  •  GitHub: %s" % [_updater.current_version, _updater.repo_slug], "Current Version: v%s  •  GitHub: %s" % [_updater.current_version, _updater.repo_slug])
		if auto_check:
			_updater.check_for_updates()
		else:
			_upd_status_lbl.text = Loc.t("Güncellemeleri kontrol etmek için 'TEKRAR DENETLE' butonuna bas.", "Press 'CHECK AGAIN' to look for updates.")
			_upd_status_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
			_upd_notes_lbl.text = ""
			_upd_bar.visible = false
			_upd_btn_install.visible = false
			_upd_btn_cancel.visible = false
			_upd_btn_browser.visible = true

func toggle_pause_settings(in_battle: bool) -> void:
	if _pause_overlay.visible:
		_pause_overlay.visible = false
		if is_inside_tree():
			get_tree().paused = false
		return
	close_all()
	_pause_title_lbl.text = Loc.t("OYUN MENÜSÜ & AYARLAR", "GAME MENU & SETTINGS") if in_battle else Loc.t("AYARLAR", "SETTINGS")
	_pause_battle_btns.visible = in_battle
	_pause_overlay.visible = true
	if in_battle and is_inside_tree():
		get_tree().paused = true

func rebuild_for_language() -> void:
	var was_pause := _pause_overlay != null and _pause_overlay.visible
	var was_battle_pause := _pause_battle_btns != null and _pause_battle_btns.visible
	for ch in get_children():
		ch.queue_free()
	_build_skill_tree()
	_build_bestiary()
	_build_achievements()
	_build_help_modal()
	_build_update_modal()
	_build_pause_settings()
	_build_toast()
	if was_pause:
		_pause_title_lbl.text = Loc.t("OYUN MENÜSÜ & AYARLAR", "GAME MENU & SETTINGS") if was_battle_pause else Loc.t("AYARLAR", "SETTINGS")
		_pause_battle_btns.visible = was_battle_pause
		_pause_overlay.visible = true

# ==============================================================================
# 1. PERMANENT STAR SKILL TREE (#2)
# ==============================================================================

func _build_skill_tree() -> void:
	_skill_overlay = ColorRect.new()
	_skill_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_skill_overlay.color = Color(0.03, 0.04, 0.06, 0.82)
	_skill_overlay.visible = false
	add_child(_skill_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_skill_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1180, 740)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.09, 0.11, 0.97), Color(1.0, 0.84, 0.26), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)

	var ttl := Label.new()
	ttl.text = Loc.t("YETENEK AĞACI — KALICI YILDIZ YÜKSELTMELERİ", "SKILL TREE — PERMANENT STAR UPGRADES")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.clip_text = true
	ttl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(ttl, 24, UiTheme.COL_GOLD, true, 3)
	hdr.add_child(ttl)

	_skill_stars_lbl = Label.new()
	UiTheme.style_label(_skill_stars_lbl, 20, UiTheme.COL_GOLD, true, 3)
	hdr.add_child(_skill_stars_lbl)

	var reset_b := Button.new()
	reset_b.text = Loc.t("SIFIRLA", "RESET")
	reset_b.custom_minimum_size = Vector2(114, 42)
	_style_btn(reset_b, Color(0.32, 0.22, 0.14), Color(0.48, 0.32, 0.18), Color(1.0, 0.72, 0.30), 14)
	reset_b.pressed.connect(func():
		_save.reset_skills()
		_audio.play("coin", -5.0, 0.05)
		_refresh_skill_tree()
	)
	hdr.add_child(reset_b)

	var cls := Button.new()
	cls.text = Loc.t("KAPAT", "CLOSE")
	cls.custom_minimum_size = Vector2(108, 42)
	_style_btn(cls, Color(0.50, 0.16, 0.14), Color(0.70, 0.22, 0.18), Color(1.0, 0.55, 0.40), 14)
	cls.pressed.connect(close_all)
	hdr.add_child(cls)

	_skill_grid = GridContainer.new()
	_skill_grid.columns = 2
	_skill_grid.add_theme_constant_override("h_separation", 16)
	_skill_grid.add_theme_constant_override("v_separation", 12)
	_skill_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_skill_grid)

func _refresh_skill_tree() -> void:
	var avail := _save.get_available_stars()
	var tot := _save.get_total_earned_stars()
	_skill_stars_lbl.text = "★ %d / %d  " % [avail, tot]

	for ch in _skill_grid.get_children():
		ch.queue_free()

	for sk in SaveManager.SKILLS:
		var sid: String = sk["id"]
		var owned: bool = bool(_save.unlocked_skills.get(sid, false))
		var cost: int = int(sk["cost"])
		var can_buy := (not owned) and (avail >= cost)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(510, 108)
		card.add_theme_stylebox_override("panel", _make_style(
			Color(0.13, 0.20, 0.12, 0.96) if owned else Color(0.12, 0.12, 0.15, 0.95),
			Color(0.48, 0.96, 0.44) if owned else (Color(1.0, 0.84, 0.28) if can_buy else Color(0.35, 0.35, 0.42)),
			2, 12
		))
		_skill_grid.add_child(card)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(tv)

		var n_lbl := Label.new()
		n_lbl.text = "[%s]  %s" % [Loc.tr_str(sk["branch"]), Loc.tr_str(sk["name"])]
		n_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(n_lbl, 16, UiTheme.COL_EMERALD if owned else UiTheme.COL_GOLD, true, 2)
		tv.add_child(n_lbl)

		var d_lbl := Label.new()
		d_lbl.text = Loc.tr_str(sk["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(d_lbl, 13, UiTheme.COL_PARCHMENT, false, 2)
		tv.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 48)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if owned:
			btn.text = Loc.t("AÇILDI ✓", "UNLOCKED ✓")
			btn.disabled = true
			_style_btn(btn, Color(0.16, 0.36, 0.16), Color(0.16, 0.36, 0.16), Color(0.45, 0.92, 0.45), 14)
		else:
			btn.text = "%s (%d ★)" % [Loc.t("AÇ", "BUY"), cost]
			btn.disabled = not can_buy
			_style_btn(btn, Color(0.50, 0.36, 0.10), Color(0.68, 0.48, 0.14), Color(1.0, 0.86, 0.28), 15)
			btn.pressed.connect(func():
				if _save.unlock_skill(sid):
					_audio.play("upgrade", -4.0, 0.04)
					_refresh_skill_tree()
			)
		h.add_child(btn)

# ==============================================================================
# 2. ENEMY BESTIARY (#15 — All 28 Enemies across Regions 1, 2 & 3!)
# ==============================================================================

func _build_bestiary() -> void:
	_bestiary_overlay = ColorRect.new()
	_bestiary_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bestiary_overlay.color = Color(0.03, 0.04, 0.06, 0.84)
	_bestiary_overlay.visible = false
	add_child(_bestiary_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bestiary_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1320, 780)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.08, 0.10, 0.97), Color(0.95, 0.56, 0.28), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)

	var ttl := Label.new()
	ttl.text = Loc.t("DÜŞMAN ANSİKLOPEDİSİ — %d DÜŞMAN TÜRÜ & KARŞI TAKTİKLER", "ENEMY BESTIARY — %d ENEMIES & COUNTERS") % GameData.ENEMIES.size()
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.clip_text = true
	ttl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(ttl, 23, UiTheme.COL_GOLD, true, 3)
	hdr.add_child(ttl)

	var cls := Button.new()
	cls.text = Loc.t("KAPAT [B]", "CLOSE [B]")
	cls.custom_minimum_size = Vector2(130, 42)
	_style_btn(cls, Color(0.50, 0.16, 0.14), Color(0.70, 0.22, 0.18), Color(1.0, 0.55, 0.40), 14)
	cls.pressed.connect(close_all)
	hdr.add_child(cls)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)

	for eid in GameData.ENEMIES.keys():
		var ec: Dictionary = GameData.ENEMIES[eid]
		var is_boss: bool = bool(ec["boss"])
		var is_fly: bool = bool(ec["flying"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(360, 114)
		card.add_theme_stylebox_override("panel", _make_style(
			Color(0.20, 0.10, 0.10, 0.96) if is_boss else Color(0.13, 0.13, 0.16, 0.96),
			Color(1.0, 0.34, 0.26) if is_boss else (Color(0.45, 0.82, 1.0) if is_fly else Color(0.44, 0.42, 0.38)),
			2, 10
		))
		grid.add_child(card)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		card.add_child(h)

		var ic := TextureRect.new()
		ic.texture = _get_icon(ec["sprite"])
		ic.modulate = ec["tint"]
		ic.custom_minimum_size = Vector2(68, 82)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(ic)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(iv)

		var tags: Array[String] = []
		if is_boss: tags.append("BOSS")
		if is_fly: tags.append(Loc.t("UÇAN", "AIR"))
		if float(ec.get("magic_resist", 0.0)) >= 0.4: tags.append(Loc.t("BÜYÜ DİR.", "MAG RES"))
		if float(ec.get("phys_resist", 0.0)) >= 0.4: tags.append(Loc.t("FİZİK DİR.", "PHY RES"))
		if int(ec.get("split_count", 0)) > 0: tags.append(Loc.t("BÖLÜNÜR", "SPLIT"))
		if float(ec.get("stealth_time", 0.0)) > 0.0: tags.append(Loc.t("GİZLİ", "STEALTH"))
		if bool(ec.get("disrupts_towers", false)): tags.append(Loc.t("LANETÇİ", "HEX"))
		var tag := (" [" + "/".join(tags.slice(0, 2)) + "]") if not tags.is_empty() else ""
		var nl := Label.new()
		nl.text = Loc.tr_str(ec["name"]) + tag
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(nl, 15, UiTheme.COL_CRIMSON if is_boss else UiTheme.COL_GOLD, true, 2)
		iv.add_child(nl)

		var sl := Label.new()
		sl.text = "%s: %d | %s: %%%d | %s: %d | +%dg" % [
			Loc.t("Can", "HP"), int(ec["hp"]),
			Loc.t("Zırh", "Arm"), int(round(float(ec["armor"]) * 100.0)),
			Loc.t("Hız", "Spd"), int(ec["speed"]), int(ec["gold"])
		]
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(sl, 12, UiTheme.COL_PARCHMENT, false, 2)
		iv.add_child(sl)

		var cl := Label.new()
		cl.text = Loc.t("Karşı: ", "Counter: ") + str(ec.get("counter", "Genel"))
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(cl, 12, UiTheme.COL_EMERALD, false, 2)
		iv.add_child(cl)

# ==============================================================================
# 3. HELP & MECHANICS GUIDE ([H] YARDIM)
# ==============================================================================

func _build_help_modal() -> void:
	_help_overlay = ColorRect.new()
	_help_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.color = Color(0.03, 0.04, 0.06, 0.84)
	_help_overlay.visible = false
	add_child(_help_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1260, 770)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.10, 0.12, 0.97), Color(0.38, 0.92, 0.84), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)

	var ttl := Label.new()
	ttl.text = Loc.t("YARDIM & OYUN REHBERİ — GRAVEHOLL: KALE SAVUNMASI", "HELP & GAME GUIDE — GRAVEHOLL: CASTLE DEFENSE")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.clip_text = true
	ttl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(ttl, 23, UiTheme.COL_SAPPHIRE, true, 3)
	hdr.add_child(ttl)

	var cls := Button.new()
	cls.text = Loc.t("KAPAT [H]", "CLOSE [H]")
	cls.custom_minimum_size = Vector2(130, 42)
	_style_btn(cls, Color(0.50, 0.16, 0.14), Color(0.70, 0.22, 0.18), Color(1.0, 0.55, 0.40), 14)
	cls.pressed.connect(close_all)
	hdr.add_child(cls)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)

	var sections := [
		{
			"title": "1. SÜRÜKLE-BIRAK & EVRİMSEL BİRLEŞTİRME (MERGE)",
			"col": Color(0.45, 0.94, 1.0),
			"body": "• ALT ÇUBUKTAN DİREKT MERGE: Alt bardan kuleyi doğrudan mevcut kulenin üstüne sürükleyerek tek hamlede birleştir!\n• AYNI SEVİYE + AYNI KULE (20g/35g/55g): Sv.1+1→Sv.2 • Sv.2+2→Sv.3 (Yeni Evrim!) • Sv.3+3→SV.4 EFSANEVİ!\n• 8 ÖZEL HİBRİT (45g): Uyumlu iki kuleyi birleştir → Eşsiz Hibrit doğar, eşit seviyede +1 kademe atlar!\n• ELEMENTAL FÜZYON (30g): Farklı kule elementini aktarır (mevcut elementi asla silmez, net güç katar!).\n• SHIFT + SÜRÜKLE: İki kulenin yerini değiştirir (normal sürüklemede birleşemeyen kulede uyarı verir)."
		},
		{
			"title": "2. KONTROLLER, TUZAKLAR & KAMERA",
			"col": Color(1.0, 0.88, 0.34),
			"body": "• BOŞ PEDE TIKLA: 9 Kuleli Hızlı İnşa Çarkını açar  |  ALT ÇUBUKTAN SÜRÜKLE: Doğrudan kur.\n• [1 - 9]: Kule seç  |  [Q] Diken (15g)  •  [W] Gök Yıldırımı (25g)  •  [E] Barikat (20g)\n• SEÇİLİ KULE KISAYOLLARI: [U] Geliştir  •  [T] Hedef Değiştir  •  [Del] Sat (Sv.3+ çift onaylı)\n• [SPACE]: Sonraki dalga  •  [F / Tab]: 1x/2x/3x Hız  •  [Ok Tuşları / Orta Tık]: Haritada gez\n• [Fare Tekerleği]: Yakınlaştır  •  [M] Tarifler & Kombolar  •  [B] Düşmanlar  •  [H] Yardım  •  [ESC] Menü"
		},
		{
			"title": "3. KULE SET SİNERJİLERİ (PASİF TAKIM BONUSLARI)",
			"col": Color(0.54, 0.98, 0.56),
			"body": "Sahada belirli kule kombinasyonları bulunduğunda sol üstte Sinerji Rozeti yanar:\n• Alev & Ayaz (Ateş + Buz): Tüm kulelere +%14 Hasar!\n• Fırtına Cephesi (2+ Şimşek/Fırtına): +%14 Saldırı Hızı!\n• Zırh Kırıcılar (Asit + Balista): Tüm kulelere +%22 Zırh Delme!\n• Kuşatma Birliği (2+ Mancınık/Sismik): Alan patlamaları +%22 büyür!\n• Lonca Disiplini (Aynı türden 3+ kule): +%15 Kritik Şansı!\n• Rün Konseyi (Rün + 4+ kule): Tüm kulelere +%12 Menzil!"
		},
		{
			"title": "4. ELEMENTAL KOMBOLAR, UÇANLAR & BOSSLAR",
			"col": Color(1.0, 0.58, 0.34),
			"body": "• BÜYÜ / FİZİK DİRENCİ: Mor elmaslı Golem/Zırhlılar büyüye (%60), mavi halkalı Gölge/Büyücüler fiziğe (%60) dirençlidir — karma kule kur!\n• BÖLÜNENLER & GİZLİLER: Golem/Yeti ölünce 3 hızlı yaratığa bölünür; Gölge birimleri ilk 3.8sn gizlenir (Diken/Yıldırım açığa çıkarır!).\n• ELİT LANETÇİ & DEPAR: Büyücüler yakındaki kuleyi geçici susturur; Orklar ve Kurtlar <%50 canda depar atar!\n• 28SN HAZIRLIK SAYACI: 1. dalgadan sonra süre bitince sıradaki dalga otomatik gelir (erken çağırırsan bonus altın!)."
		},
	]

	for sec in sections:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sc_col: Color = sec["col"]
		card.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.12, 0.15, 0.96), sc_col.darkened(0.22), 2, 12))
		grid.add_child(card)

		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 8)
		card.add_child(sv)

		var st := Label.new()
		st.text = sec["title"]
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(st, 15, sc_col, true, 2)
		sv.add_child(st)

		var sb := Label.new()
		sb.text = sec["body"]
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UiTheme.style_label(sb, 13, UiTheme.COL_PARCHMENT, false, 2)
		sv.add_child(sb)

# ==============================================================================
# 3B. AUTO-UPDATER MODAL (GÜNCELLEMELERİ DENETLE)
# ==============================================================================

func _build_update_modal() -> void:
	_update_overlay = ColorRect.new()
	_update_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_update_overlay.color = Color(0.03, 0.04, 0.06, 0.84)
	_update_overlay.visible = false
	add_child(_update_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_update_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(760, 520)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.10, 0.13, 0.98), Color(0.36, 0.88, 1.0), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(716, 476)
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	# Header row with title + always-reachable top-right close X button
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	v.add_child(hrow)

	var spacer_l := Control.new()
	spacer_l.custom_minimum_size = Vector2(40, 0)
	hrow.add_child(spacer_l)

	var ttl := Label.new()
	ttl.text = Loc.t("GÜNCELLEME MERKEZİ", "UPDATE CENTER")
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_label(ttl, 26, UiTheme.COL_SAPPHIRE, true, 3)
	hrow.add_child(ttl)

	var btn_x := Button.new()
	btn_x.text = "✕"
	btn_x.custom_minimum_size = Vector2(40, 38)
	_style_btn(btn_x, Color(0.46, 0.14, 0.14), Color(0.66, 0.20, 0.18), Color(1.0, 0.52, 0.42), 16)
	btn_x.pressed.connect(func():
		if _upd_btn_close != null and not _upd_btn_close.disabled:
			close_all()
	)
	hrow.add_child(btn_x)

	_upd_ver_lbl = Label.new()
	_upd_ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_upd_ver_lbl, 14, UiTheme.COL_PARCHMENT_DIM, false, 2)
	v.add_child(_upd_ver_lbl)

	_upd_status_lbl = Label.new()
	_upd_status_lbl.text = Loc.t("GitHub kontrol ediliyor...", "Checking GitHub...")
	_upd_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upd_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_upd_status_lbl.custom_minimum_size = Vector2(650, 0)
	UiTheme.style_label(_upd_status_lbl, 18, UiTheme.COL_GOLD, true, 2)
	v.add_child(_upd_status_lbl)

	# Fixed-height scrollable changelog box — NEVER stretches the modal off-screen!
	var notes_panel := PanelContainer.new()
	notes_panel.custom_minimum_size = Vector2(660, 220)
	notes_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.07, 0.09, 0.94), Color(0.28, 0.36, 0.46), 1, 10))
	v.add_child(notes_panel)

	var notes_scroll := ScrollContainer.new()
	notes_scroll.custom_minimum_size = Vector2(636, 198)
	notes_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notes_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	notes_panel.add_child(notes_scroll)

	_upd_notes_lbl = Label.new()
	_upd_notes_lbl.text = ""
	_upd_notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_upd_notes_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upd_notes_lbl.custom_minimum_size = Vector2(610, 0)
	UiTheme.style_label(_upd_notes_lbl, 13, UiTheme.COL_PARCHMENT, false, 2)
	notes_scroll.add_child(_upd_notes_lbl)

	_upd_bar = ProgressBar.new()
	_upd_bar.min_value = 0.0
	_upd_bar.max_value = 100.0
	_upd_bar.value = 0.0
	_upd_bar.custom_minimum_size = Vector2(0, 26)
	_upd_bar.visible = false
	v.add_child(_upd_bar)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 10)
	v.add_child(brow)

	_upd_btn_install = Button.new()
	_upd_btn_install.text = Loc.t("GÜNCELLE & BAŞLAT", "UPDATE & RESTART")
	_upd_btn_install.custom_minimum_size = Vector2(215, 48)
	_upd_btn_install.visible = false
	_style_btn(_upd_btn_install, Color(0.16, 0.50, 0.22), Color(0.24, 0.66, 0.30), Color(0.58, 0.98, 0.48), 14)
	_upd_btn_install.pressed.connect(func():
		if _updater != null:
			_updater.start_download_and_apply()
	)
	brow.add_child(_upd_btn_install)

	_upd_btn_cancel = Button.new()
	_upd_btn_cancel.text = Loc.t("İNDİRMEYİ İPTAL ET", "CANCEL DOWNLOAD")
	_upd_btn_cancel.custom_minimum_size = Vector2(205, 48)
	_upd_btn_cancel.visible = false
	_style_btn(_upd_btn_cancel, Color(0.56, 0.20, 0.14), Color(0.74, 0.26, 0.18), Color(1.0, 0.56, 0.40), 14)
	_upd_btn_cancel.pressed.connect(func():
		if _updater != null:
			_updater.cancel_download()
	)
	brow.add_child(_upd_btn_cancel)

	_upd_btn_browser = Button.new()
	_upd_btn_browser.text = Loc.t("TARAYICIDA İNDİR", "OPEN GITHUB")
	_upd_btn_browser.custom_minimum_size = Vector2(165, 48)
	_upd_btn_browser.visible = false
	_style_btn(_upd_btn_browser, Color(0.42, 0.30, 0.12), Color(0.58, 0.42, 0.16), Color(1.0, 0.84, 0.36), 13)
	_upd_btn_browser.pressed.connect(func():
		if _updater != null:
			_updater.open_releases_page()
	)
	brow.add_child(_upd_btn_browser)

	_upd_btn_check = Button.new()
	_upd_btn_check.text = Loc.t("TEKRAR DENETLE", "CHECK AGAIN")
	_upd_btn_check.custom_minimum_size = Vector2(155, 48)
	_style_btn(_upd_btn_check, Color(0.14, 0.30, 0.44), Color(0.20, 0.42, 0.62), Color(0.46, 0.88, 1.0), 13)
	_upd_btn_check.pressed.connect(func():
		if _updater != null:
			_updater.check_for_updates()
	)
	brow.add_child(_upd_btn_check)

	_upd_btn_close = Button.new()
	_upd_btn_close.text = Loc.t("KAPAT", "CLOSE")
	_upd_btn_close.custom_minimum_size = Vector2(110, 48)
	_style_btn(_upd_btn_close, Color(0.48, 0.16, 0.14), Color(0.66, 0.22, 0.18), Color(1.0, 0.52, 0.40), 14)
	_upd_btn_close.pressed.connect(close_all)
	brow.add_child(_upd_btn_close)

func _connect_updater_signals() -> void:
	if _updater == null:
		return
	_updater.check_started.connect(func():
		_upd_status_lbl.text = Loc.t("GitHub'da yeni sürüm aranıyor...", "Checking GitHub for updates...")
		_upd_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
		_upd_notes_lbl.text = Loc.t("Bağlanılıyor: github.com/%s/releases/latest" % _updater.repo_slug, "Connecting: github.com/%s/releases/latest" % _updater.repo_slug)
		_upd_bar.visible = false
		_upd_btn_install.visible = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = false
		_upd_btn_check.disabled = true
	)
	_updater.up_to_date.connect(func(ver: String):
		_upd_status_lbl.text = Loc.t("Oyun zaten en güncel sürümde! (v%s)" % ver, "Game is already up to date! (v%s)" % ver)
		_upd_status_lbl.add_theme_color_override("font_color", Color(0.48, 0.98, 0.52))
		_upd_notes_lbl.text = Loc.t("Tüm yeni haritalar, kuleler ve düzeltmeler yüklü. İyi oyunlar!", "All latest maps, towers, and fixes are installed. Enjoy!")
		_upd_bar.visible = false
		_upd_btn_install.visible = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = false
		_upd_btn_check.disabled = false
		_upd_btn_close.disabled = false
	)
	_updater.update_available.connect(func(new_v: String, cur_v: String, size_mb: float, notes: String):
		_upd_status_lbl.text = Loc.t("YENİ GÜNCELLEME BULUNDU: v%s  (%.1f MB)" % [new_v, size_mb], "NEW UPDATE AVAILABLE: v%s  (%.1f MB)" % [new_v, size_mb])
		_upd_status_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 1.0))
		_upd_notes_lbl.text = Loc.t("Mevcut: v%s  →  Yeni: v%s\n\n%s" % [cur_v, new_v, notes if not notes.is_empty() else "Yeni sürüm indirilmeye hazır!"], "Current: v%s  →  Latest: v%s\n\n%s" % [cur_v, new_v, notes if not notes.is_empty() else "Ready to download!"])
		_upd_bar.visible = false
		_upd_btn_install.visible = true
		_upd_btn_install.disabled = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = true
		_upd_btn_check.disabled = false
		_upd_btn_close.disabled = false
	)
	_updater.download_started.connect(func(new_v: String, total_mb: float):
		_upd_status_lbl.text = Loc.t("v%s indiriliyor... (%.1f MB) — Lütfen bekle!" % [new_v, total_mb], "Downloading v%s... (%.1f MB) — Please wait!" % [new_v, total_mb])
		_upd_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
		_upd_bar.value = 0.0
		_upd_bar.visible = true
		_upd_btn_install.visible = false
		_upd_btn_cancel.visible = true
		_upd_btn_cancel.disabled = false
		_upd_btn_browser.visible = false
		_upd_btn_check.disabled = true
		_upd_btn_close.disabled = true
	)
	_updater.download_progress.connect(func(pct: float, got_mb: float, tot_mb: float):
		_upd_bar.value = pct
		_upd_status_lbl.text = Loc.t("İndiriliyor: %%%d  (%.1f / %.1f MB)" % [int(round(pct)), got_mb, tot_mb], "Downloading: %d%%  (%.1f / %.1f MB)" % [int(round(pct)), got_mb, tot_mb])
	)
	_updater.download_cancelled.connect(func():
		_upd_status_lbl.text = Loc.t("İndirme iptal edildi.", "Download cancelled.")
		_upd_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
		_upd_bar.visible = false
		_upd_btn_install.visible = not _updater.latest_download_url.is_empty()
		_upd_btn_install.disabled = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = true
		_upd_btn_check.disabled = false
		_upd_btn_close.disabled = false
	)
	_updater.update_ready_to_restart.connect(func(exe_path: String, new_v: String):
		_upd_ver_lbl.text = Loc.t("Mevcut Sürüm: v%s  •  GitHub: %s" % [new_v, _updater.repo_slug], "Current Version: v%s  •  GitHub: %s" % [new_v, _updater.repo_slug])
		_upd_status_lbl.text = Loc.t("v%s indirildi! Oyun yeniden başlatılıyor..." % new_v, "v%s downloaded! Restarting game..." % new_v)
		_upd_status_lbl.add_theme_color_override("font_color", Color(0.48, 0.98, 0.52))
		_upd_btn_install.visible = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = false
		_upd_btn_check.disabled = false
		_upd_btn_close.disabled = false
	)
	_updater.error_occurred.connect(func(msg: String):
		_upd_status_lbl.text = Loc.t("Hata: " + msg, "Error: " + msg)
		_upd_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
		_upd_bar.visible = false
		_upd_btn_install.visible = not _updater.latest_download_url.is_empty()
		_upd_btn_install.disabled = false
		_upd_btn_cancel.visible = false
		_upd_btn_browser.visible = true
		_upd_btn_check.disabled = false
		_upd_btn_close.disabled = false
	)

# ==============================================================================
# 4. ACHIEVEMENTS PANEL & TOAST (#18 + Hybrid Discovery Toast)
# ==============================================================================

func _build_achievements() -> void:
	_ach_overlay = ColorRect.new()
	_ach_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ach_overlay.color = Color(0.03, 0.04, 0.06, 0.82)
	_ach_overlay.visible = false
	add_child(_ach_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ach_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1100, 740)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.09, 0.11, 0.97), Color(0.95, 0.76, 0.28), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)

	var ttl := Label.new()
	ttl.text = Loc.t("BAŞARIMLAR & ÖZEL GÖREVLER (+YILDIZ ÖDÜLLÜ)", "ACHIEVEMENTS & FEATS (+STAR REWARDS)")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.clip_text = true
	ttl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(ttl, 23, UiTheme.COL_GOLD, true, 3)
	hdr.add_child(ttl)

	var cls := Button.new()
	cls.text = Loc.t("KAPAT", "CLOSE")
	cls.custom_minimum_size = Vector2(114, 42)
	_style_btn(cls, Color(0.50, 0.16, 0.14), Color(0.70, 0.22, 0.18), Color(1.0, 0.55, 0.40), 14)
	cls.pressed.connect(close_all)
	hdr.add_child(cls)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)

	_ach_grid = GridContainer.new()
	_ach_grid.columns = 2
	_ach_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ach_grid.add_theme_constant_override("h_separation", 14)
	_ach_grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(_ach_grid)

func _refresh_achievements() -> void:
	for ch in _ach_grid.get_children():
		ch.queue_free()
	for ach in SaveManager.ACHIEVEMENTS:
		var done: bool = bool(_save.unlocked_achievements.get(ach["id"], false))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(460, 96)
		card.add_theme_stylebox_override("panel", _make_style(
			Color(0.15, 0.20, 0.12, 0.96) if done else Color(0.12, 0.12, 0.15, 0.92),
			Color(1.0, 0.86, 0.28) if done else Color(0.35, 0.35, 0.40), 2, 12
		))
		_ach_grid.add_child(card)

		var iv := VBoxContainer.new()
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(iv)

		var tl := Label.new()
		tl.text = ("%s  %s  (+%d ★)" % ["★" if done else "✦", Loc.tr_str(ach["title"]), int(ach["bonus_stars"])])
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(tl, 16, UiTheme.COL_GOLD if done else UiTheme.COL_PARCHMENT_DIM, true, 2)
		iv.add_child(tl)

		var dl := Label.new()
		dl.text = Loc.tr_str(ach["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(dl, 13, UiTheme.COL_PARCHMENT if done else UiTheme.COL_PARCHMENT_DIM, false, 2)
		iv.add_child(dl)

func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = 84
	_toast_panel.offset_bottom = 162
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.15, 0.12, 0.05, 0.96), Color(1.0, 0.86, 0.24), 3, 14))
	add_child(_toast_panel)

	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	_toast_panel.add_child(tv)

	_toast_title = Label.new()
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(_toast_title, 17, UiTheme.COL_GOLD, true, 3)
	tv.add_child(_toast_title)

	_toast_desc = Label.new()
	_toast_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(_toast_desc, 13, UiTheme.COL_PARCHMENT, false, 2)
	tv.add_child(_toast_desc)

func _show_toast(title_txt: String, desc_txt: String, border_col: Color) -> void:
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.10, 0.08, 0.96), border_col, 3, 14))
	_toast_title.add_theme_color_override("font_color", border_col.lightened(0.16))
	_toast_title.text = title_txt
	_toast_desc.text = desc_txt
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	_audio.play("card_pick", -3.0, 0.04)
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_toast_panel, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.0)
	tw.tween_property(_toast_panel, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): _toast_panel.visible = false)

func _show_achievement_toast(ach: Dictionary) -> void:
	_show_toast("%s: %s (+%d ★)" % [Loc.t("BAŞARIM AÇILDI", "ACHIEVEMENT UNLOCKED"), Loc.tr_str(ach["title"]), int(ach["bonus_stars"])], Loc.tr_str(ach["desc"]), Color(1.0, 0.86, 0.24))

func _show_hybrid_discovered_toast(hid: String) -> void:
	if not GameData.TOWERS.has(hid):
		return
	var hcfg: Dictionary = GameData.TOWERS[hid]
	_show_toast("%s: %s!" % [Loc.t("YENİ HİBRİT KEŞFEDİLDİ", "NEW HYBRID DISCOVERED"), Loc.tr_str(hcfg["name"])], Loc.t("Tarif Kitabına ([M]) kalıcı olarak eklendi!", "Permanently added to your Recipe Book ([M])!"), Color(0.42, 0.94, 1.0))

# ==============================================================================
# 5. PAUSE & SETTINGS MENU (#19 — ESC)
# ==============================================================================

func _build_pause_settings() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.03, 0.04, 0.06, 0.78)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(c)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(650, 660)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.10, 0.12, 0.97), Color(0.92, 0.76, 0.30), 3, 18))
	c.add_child(p)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 11)
	p.add_child(v)

	_pause_title_lbl = Label.new()
	_pause_title_lbl.text = Loc.t("OYUN MENÜSÜ & AYARLAR", "GAME MENU & SETTINGS")
	_pause_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_pause_title_lbl, 26, UiTheme.COL_GOLD, true, 3)
	v.add_child(_pause_title_lbl)

	_music_slider = _add_slider_row(v, Loc.t("Müzik Sesi", "Music Volume"), 0.0, 1.0, 0.05, float(_save.settings["music_vol"]), func(val: float):
		_save.settings["music_vol"] = val
		_audio.set_music_volume(val)
		_save.save_data()
	)
	_sfx_slider = _add_slider_row(v, Loc.t("Efekt Sesi", "SFX Volume"), 0.0, 1.0, 0.05, float(_save.settings["sfx_vol"]), func(val: float):
		_save.settings["sfx_vol"] = val
		_audio.set_sfx_volume(val)
		_save.save_data()
	)
	_pan_slider = _add_slider_row(v, Loc.t("Kamera Hızı", "Camera Speed"), 0.5, 2.0, 0.1, float(_save.settings["pan_speed"]), func(val: float):
		_save.settings["pan_speed"] = val
		_camera.pan_speed_mult = val
		_save.save_data()
	)

	_chk_fullscreen = CheckButton.new()
	_chk_fullscreen.text = Loc.t("Tam Ekran Modu", "Fullscreen Mode")
	_chk_fullscreen.button_pressed = bool(_save.settings["fullscreen"])
	_chk_fullscreen.add_theme_font_size_override("font_size", 15)
	_chk_fullscreen.toggled.connect(func(on: bool):
		_save.settings["fullscreen"] = on
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		_save.save_data()
	)
	v.add_child(_chk_fullscreen)

	_chk_dmg_nums = CheckButton.new()
	_chk_dmg_nums.text = Loc.t("Hasar Sayılarını Göster", "Show Damage Numbers")
	_chk_dmg_nums.button_pressed = bool(_save.settings["show_damage_nums"])
	_chk_dmg_nums.add_theme_font_size_override("font_size", 15)
	_chk_dmg_nums.toggled.connect(func(on: bool):
		_save.settings["show_damage_nums"] = on
		_save.save_data()
		settings_changed.emit()
	)
	v.add_child(_chk_dmg_nums)

	_chk_screen_shake = CheckButton.new()
	_chk_screen_shake.text = Loc.t("Ekran Sarsıntısı (Screen Shake)", "Screen Shake")
	_chk_screen_shake.button_pressed = bool(_save.settings.get("screen_shake", true))
	_chk_screen_shake.add_theme_font_size_override("font_size", 15)
	_chk_screen_shake.toggled.connect(func(on: bool):
		_save.settings["screen_shake"] = on
		_camera.shake_enabled = on
		if on:
			_camera.add_trauma(0.45)
		_save.save_data()
	)
	v.add_child(_chk_screen_shake)

	# E5: Screen Shake Strength 0-100% Slider + Reduce Flash Accessibility Toggle
	_add_slider_row(v, Loc.t("Sarsıntı Şiddeti", "Shake Strength"), 0.0, 1.0, 0.05, float(_save.settings.get("shake_strength", 1.0)), func(val: float):
		_save.settings["shake_strength"] = val
		_camera.shake_strength = val
		_camera.shake_enabled = val > 0.01
		_save.save_data()
	)

	var chk_flash := CheckButton.new()
	chk_flash.text = Loc.t("Flaş / Nabız Efektlerini Azalt", "Reduce Flashing Effects")
	chk_flash.button_pressed = bool(_save.settings.get("reduce_flash", false))
	chk_flash.add_theme_font_size_override("font_size", 15)
	chk_flash.toggled.connect(func(on: bool):
		_save.settings["reduce_flash"] = on
		_camera.reduce_flash = on
		_save.save_data()
	)
	v.add_child(chk_flash)

	_btn_lang = Button.new()
	_btn_lang.text = Loc.t("Dil / Language: Türkçe (TR → EN)", "Language / Dil: English (EN → TR)")
	_btn_lang.custom_minimum_size = Vector2(390, 42)
	_btn_lang.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(_btn_lang, "gold", 14)
	_btn_lang.pressed.connect(func():
		var nxt := "en" if not Loc.is_en() else "tr"
		Loc.set_lang(nxt)
		_save.settings["language"] = nxt
		_save.save_data()
		language_toggled.emit()
	)
	v.add_child(_btn_lang)

	_pause_battle_btns = HBoxContainer.new()
	_pause_battle_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_battle_btns.add_theme_constant_override("separation", 10)
	v.add_child(_pause_battle_btns)

	var b_rst := Button.new()
	b_rst.text = Loc.t("YENİDEN", "RESTART")
	b_rst.custom_minimum_size = Vector2(130, 44)
	_style_btn(b_rst, Color(0.45, 0.32, 0.14), Color(0.60, 0.44, 0.18), Color(1.0, 0.80, 0.34), 14)
	b_rst.pressed.connect(func():
		close_all()
		restart_pressed.emit()
	)
	_pause_battle_btns.add_child(b_rst)

	var b_map := Button.new()
	b_map.text = Loc.t("BÖLGELER", "REGIONS")
	b_map.custom_minimum_size = Vector2(130, 44)
	_style_btn(b_map, Color(0.20, 0.30, 0.44), Color(0.28, 0.42, 0.60), Color(0.58, 0.84, 1.0), 14)
	b_map.pressed.connect(func():
		close_all()
		return_to_map_pressed.emit()
	)
	_pause_battle_btns.add_child(b_map)

	var b_menu := Button.new()
	b_menu.text = Loc.t("ANA MENÜ", "MAIN MENU")
	b_menu.custom_minimum_size = Vector2(130, 44)
	_style_btn(b_menu, Color(0.36, 0.22, 0.36), Color(0.50, 0.30, 0.50), Color(0.86, 0.62, 1.0), 14)
	b_menu.pressed.connect(func():
		close_all()
		return_to_main_menu_pressed.emit()
	)
	_pause_battle_btns.add_child(b_menu)

	var b_upd := Button.new()
	b_upd.text = Loc.t("GÜNCELLEMELERİ DENETLE", "CHECK FOR UPDATES")
	b_upd.custom_minimum_size = Vector2(390, 42)
	b_upd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(b_upd, Color(0.12, 0.28, 0.42), Color(0.18, 0.40, 0.60), Color(0.45, 0.88, 1.0), 14)
	b_upd.pressed.connect(func():
		open_update_checker(true, _pause_battle_btns.visible)
	)
	v.add_child(b_upd)

	var brow2 := HBoxContainer.new()
	brow2.alignment = BoxContainer.ALIGNMENT_CENTER
	brow2.add_theme_constant_override("separation", 12)
	v.add_child(brow2)

	var b_res := Button.new()
	b_res.text = Loc.t("DEVAM ET", "RESUME")
	b_res.custom_minimum_size = Vector2(190, 48)
	_style_btn(b_res, Color(0.18, 0.48, 0.22), Color(0.26, 0.62, 0.30), Color(0.65, 0.96, 0.48), 16)
	b_res.pressed.connect(func():
		close_all()
		resume_pressed.emit()
	)
	brow2.add_child(b_res)

	var b_quit := Button.new()
	b_quit.text = Loc.t("OYUNDAN ÇIK", "QUIT GAME")
	b_quit.custom_minimum_size = Vector2(180, 48)
	_style_btn(b_quit, Color(0.48, 0.14, 0.14), Color(0.68, 0.20, 0.18), Color(1.0, 0.48, 0.38), 15)
	b_quit.pressed.connect(func():
		_save.save_data()
		quit_game_pressed.emit()
	)
	brow2.add_child(b_quit)

func _add_slider_row(parent: VBoxContainer, label_txt: String, mn: float, mx: float, step: float, val: float, cb: Callable) -> HSlider:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	parent.add_child(h)
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(165, 0)
	UiTheme.style_label(l, 15, UiTheme.COL_PARCHMENT, true, 2)
	h.add_child(l)
	var sl := HSlider.new()
	sl.min_value = mn; sl.max_value = mx; sl.step = step; sl.value = val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	h.add_child(sl)
	return sl

func _apply_saved_settings() -> void:
	_audio.set_music_volume(float(_save.settings.get("music_vol", 0.55)))
	_audio.set_sfx_volume(float(_save.settings.get("sfx_vol", 0.80)))
	_camera.pan_speed_mult = float(_save.settings.get("pan_speed", 1.0))
	_camera.shake_enabled = bool(_save.settings.get("screen_shake", true))
	Loc.set_lang(str(_save.settings.get("language", "tr")))
