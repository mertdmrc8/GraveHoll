class_name HudController
extends CanvasLayer

signal level_selected(region_idx: int, level_idx: int)
signal return_to_map_pressed()
signal return_to_main_menu_pressed()
signal quit_game_pressed()
signal restart_game_pressed()
signal start_wave_pressed()
signal tower_build_selected(tower_id: String)
signal tower_dock_drag_started(tower_id: String)
signal trap_selected(trap_id: String)
signal speed_cycled()
signal auto_wave_toggled(enabled: bool)
signal mute_toggled()
signal tower_upgrade_pressed()
signal tower_merge_mode_pressed()
signal tower_sell_pressed()
signal tower_target_cycled()
signal draft_card_chosen(card: Dictionary)

var _gs: GameState
var _audio: AudioManager
var _save: SaveManager
var _camera: CameraFeel
var _updater: UpdateManager

var radial_wheel: RadialWheel
var modals: ModalsController

# Top HUD controls
var _top_bar: PanelContainer
var _synergy_bar: HBoxContainer
var _lbl_lives: Label
var _lbl_gold: Label
var _lbl_wave: Label
var _lbl_wave_title: Label
var _btn_wave: Button
var _btn_auto: Button
var _btn_speed: Button
var _btn_mute: Button
var _trap_buttons: Dictionary = {}

# Bottom 9-Tower Dock
var _bottom_dock: PanelContainer
var _tower_buttons: Dictionary = {}

# Tooltip & Inspector
var _tooltip_panel: PanelContainer
var _tooltip_title: Label
var _tooltip_body: Label
var _inspector_panel: PanelContainer
var _insp_title: Label
var _insp_stats: Label
var _insp_dps: Label
var _btn_upgrade: Button
var _btn_merge: Button
var _btn_target: Button
var _btn_sell: Button

# Dedicated Title Main Menu + Campaign Overlay
var _main_menu_overlay: Control
var _mm_stats_lbl: Label
var _mm_skill_btn: Button
var _campaign_overlay: Control
var _region_tabs: Array[Button] = []
var _diff_buttons: Dictionary = {}
var _btn_skills: Button
var _region_header_lbl: Label
var _levels_row: HBoxContainer
var _selected_region_idx: int = 0

var _draft_overlay: Control
var _draft_cards_box: HBoxContainer
var _recipe_overlay: Control
var _recipe_progress_lbl: Label
var _recipe_grid: GridContainer
var _end_overlay: Control
var _end_title: Label
var _end_stats: Label
var _wave_banner: PanelContainer
var _wave_banner_lbl: Label

static var _icon_cache: Dictionary = {}

func setup(gs: GameState, audio: AudioManager, save_mgr: SaveManager, cam: CameraFeel, updater: UpdateManager = null) -> void:
	_gs = gs
	_audio = audio
	_save = save_mgr
	_camera = cam
	_updater = updater
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_connect_state_signals()
	_on_gold_changed(_gs.gold)
	_on_lives_changed(_gs.lives, _gs.max_lives)
	_on_wave_changed(0, _gs.level_waves_total, _gs.current_level_name, false)
	show_main_menu(true)

func is_any_modal_open() -> bool:
	return (_recipe_overlay != null and _recipe_overlay.visible) or (modals != null and modals.is_any_open())

func toggle_recipe_book() -> void:
	if _recipe_overlay == null:
		return
	if not _recipe_overlay.visible:
		if modals != null:
			modals.close_all()
			modals.hide_toast()
		_refresh_recipe_book()
	_recipe_overlay.visible = not _recipe_overlay.visible
	get_tree().paused = _recipe_overlay.visible or (_draft_overlay != null and _draft_overlay.visible)

func is_point_in_dock(screen_pos: Vector2) -> bool:
	return _bottom_dock != null and _bottom_dock.visible and _bottom_dock.get_global_rect().has_point(screen_pos)

func _make_panel_style(bg: Color, border: Color, bw: int = 2, radius: int = 10) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(bw)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 10; st.content_margin_right = 10
	st.content_margin_top = 6; st.content_margin_bottom = 6
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 6
	return st

func _style_button(btn: Button, bg: Color, hover: Color, border: Color, font_size: int = 15) -> void:
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, border, 2, 8))
	btn.add_theme_stylebox_override("hover", _make_panel_style(hover, border.lightened(0.2), 2, 8))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.2), Color(1.0, 0.86, 0.35), 2, 8))
	btn.add_theme_stylebox_override("focus", _make_panel_style(hover, Color(1.0, 0.90, 0.38), 3, 8))
	btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.14, 0.14, 0.16, 0.72), Color(0.32, 0.32, 0.36, 0.6), 2, 8))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(0.97, 0.95, 0.90))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.92))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.58))

func _get_icon(path: String) -> Texture2D:
	if not _icon_cache.has(path):
		_icon_cache[path] = load(path)
	return _icon_cache[path]

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Radial Wheel layer (#14) sits cleanly behind top/bottom bars
	radial_wheel = RadialWheel.new()
	radial_wheel.setup(_gs)
	root.add_child(radial_wheel)

	# =========================================================================
	# 1. TOP MEDIEVAL FORGED-IRON & GOLD HUD BAR (Package #3 Overhaul!)
	# =========================================================================
	_top_bar = PanelContainer.new()
	_top_bar.anchor_left = 0.0; _top_bar.anchor_right = 1.0
	_top_bar.offset_left = 12; _top_bar.offset_right = -12
	_top_bar.offset_top = 8; _top_bar.offset_bottom = 70
	var top_st := _make_panel_style(Color(0.11, 0.09, 0.08, 0.95), Color(0.88, 0.68, 0.28, 0.98), 3, 14)
	top_st.border_width_bottom = 4
	top_st.shadow_size = 10
	_top_bar.add_theme_stylebox_override("panel", top_st)
	root.add_child(_top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	_top_bar.add_child(top_h)

	var btn_reg := Button.new()
	btn_reg.text = "BÖLGELER"
	btn_reg.custom_minimum_size = Vector2(92, 42)
	_style_button(btn_reg, Color(0.20, 0.28, 0.16), Color(0.28, 0.42, 0.22), Color(0.76, 0.90, 0.46), 12)
	btn_reg.pressed.connect(func(): return_to_map_pressed.emit())
	top_h.add_child(btn_reg)

	# Lives Pill with Custom Ruby Heart Icon!
	var lives_pill := PanelContainer.new()
	lives_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.09, 0.09, 0.95), Color(0.92, 0.38, 0.34), 2, 10))
	top_h.add_child(lives_pill)
	var lives_h := HBoxContainer.new()
	lives_h.add_theme_constant_override("separation", 6)
	lives_pill.add_child(lives_h)
	var ic_heart := TextureRect.new()
	ic_heart.texture = _get_icon("res://assets/sprites/ui/icon_heart.png")
	ic_heart.custom_minimum_size = Vector2(28, 28)
	ic_heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lives_h.add_child(ic_heart)
	_lbl_lives = Label.new()
	_lbl_lives.add_theme_font_size_override("font_size", 18)
	_lbl_lives.add_theme_color_override("font_color", Color(1.0, 0.88, 0.86))
	lives_h.add_child(_lbl_lives)

	# Gold Pill with Custom Gold Coin Pouch Icon!
	var gold_pill := PanelContainer.new()
	gold_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.17, 0.07, 0.95), Color(0.98, 0.78, 0.26), 2, 10))
	top_h.add_child(gold_pill)
	var gold_h := HBoxContainer.new()
	gold_h.add_theme_constant_override("separation", 6)
	gold_pill.add_child(gold_h)
	var ic_gold := TextureRect.new()
	ic_gold.texture = _get_icon("res://assets/sprites/ui/icon_gold.png")
	ic_gold.custom_minimum_size = Vector2(28, 28)
	ic_gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_gold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_h.add_child(ic_gold)
	_lbl_gold = Label.new()
	_lbl_gold.add_theme_font_size_override("font_size", 18)
	_lbl_gold.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
	gold_h.add_child(_lbl_gold)

	# Wave Banner Pill with Heraldic Shield Icon!
	var wave_pill := PanelContainer.new()
	wave_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.12, 0.10, 0.95), Color(0.84, 0.64, 0.28), 2, 10))
	top_h.add_child(wave_pill)
	var wave_row := HBoxContainer.new()
	wave_row.add_theme_constant_override("separation", 6)
	wave_pill.add_child(wave_row)
	var ic_wave := TextureRect.new()
	ic_wave.texture = _get_icon("res://assets/sprites/ui/icon_wave.png")
	ic_wave.custom_minimum_size = Vector2(28, 28)
	ic_wave.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_wave.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wave_row.add_child(ic_wave)

	var wave_box := VBoxContainer.new()
	wave_box.add_theme_constant_override("separation", 0)
	wave_box.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_row.add_child(wave_box)

	_lbl_wave = Label.new()
	_lbl_wave.add_theme_font_size_override("font_size", 15)
	_lbl_wave.add_theme_color_override("font_color", Color(0.99, 0.95, 0.84))
	wave_box.add_child(_lbl_wave)

	_lbl_wave_title = Label.new()
	_lbl_wave_title.add_theme_font_size_override("font_size", 11)
	_lbl_wave_title.add_theme_color_override("font_color", Color(0.86, 0.78, 0.56))
	wave_box.add_child(_lbl_wave_title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(sp)

	for tid in ["spikes", "lightning", "barricade"]:
		var tcfg: Dictionary = GameData.TRAPS[tid]
		var tb := Button.new()
		tb.text = "[%s] %s" % [tcfg["hotkey"], tcfg["name"]]
		tb.custom_minimum_size = Vector2(130, 40)
		var c: Color = tcfg["color"]
		_style_button(tb, c.darkened(0.68), c.darkened(0.50), c, 12)
		tb.pressed.connect(func(): trap_selected.emit(tid))
		tb.mouse_entered.connect(func(): _show_tooltip(tcfg["name"], tcfg["desc"], c))
		tb.mouse_exited.connect(_hide_tooltip)
		top_h.add_child(tb)
		_trap_buttons[tid] = tb

	var btn_rec := Button.new()
	btn_rec.text = "[M] TARİF"
	btn_rec.custom_minimum_size = Vector2(88, 40)
	_style_button(btn_rec, Color(0.24, 0.16, 0.36), Color(0.36, 0.24, 0.52), Color(0.58, 0.90, 1.0), 12)
	btn_rec.pressed.connect(toggle_recipe_book)
	top_h.add_child(btn_rec)

	var btn_best := Button.new()
	btn_best.text = "[B] DÜŞMAN"
	btn_best.custom_minimum_size = Vector2(92, 40)
	_style_button(btn_best, Color(0.34, 0.18, 0.14), Color(0.48, 0.26, 0.18), Color(1.0, 0.62, 0.32), 12)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	top_h.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.text = "[H] YARDIM"
	btn_help.custom_minimum_size = Vector2(92, 40)
	_style_button(btn_help, Color(0.12, 0.32, 0.34), Color(0.18, 0.46, 0.48), Color(0.45, 0.96, 0.88), 12)
	btn_help.pressed.connect(func(): modals.open_help(true))
	top_h.add_child(btn_help)

	top_h.add_child(VSeparator.new())

	_btn_wave = Button.new()
	_btn_wave.text = "DALGA BAŞLAT"
	_btn_wave.custom_minimum_size = Vector2(142, 40)
	_style_button(_btn_wave, Color(0.58, 0.16, 0.12), Color(0.76, 0.22, 0.16), Color(1.0, 0.72, 0.28), 13)
	_btn_wave.pressed.connect(func(): start_wave_pressed.emit())
	top_h.add_child(_btn_wave)

	_btn_auto = Button.new()
	_btn_auto.text = "OTO: K"
	_btn_auto.custom_minimum_size = Vector2(72, 40)
	_style_button(_btn_auto, Color(0.18, 0.17, 0.16), Color(0.28, 0.26, 0.24), Color(0.55, 0.48, 0.34), 12)
	_btn_auto.pressed.connect(func():
		var nxt := not _gs.auto_wave
		auto_wave_toggled.emit(nxt)
		_btn_auto.text = "OTO: A" if nxt else "OTO: K"
	)
	top_h.add_child(_btn_auto)

	_btn_speed = Button.new()
	_btn_speed.text = "1x"
	_btn_speed.custom_minimum_size = Vector2(54, 40)
	_style_button(_btn_speed, Color(0.18, 0.22, 0.28), Color(0.25, 0.32, 0.42), Color(0.45, 0.68, 0.90), 13)
	_btn_speed.pressed.connect(func(): speed_cycled.emit())
	top_h.add_child(_btn_speed)

	_btn_mute = Button.new()
	_btn_mute.text = "SES"
	_btn_mute.custom_minimum_size = Vector2(58, 40)
	_style_button(_btn_mute, Color(0.18, 0.17, 0.16), Color(0.28, 0.26, 0.24), Color(0.55, 0.48, 0.34), 12)
	_btn_mute.pressed.connect(func(): mute_toggled.emit())
	top_h.add_child(_btn_mute)

	var btn_esc := Button.new()
	btn_esc.text = "MENÜ"
	btn_esc.custom_minimum_size = Vector2(68, 40)
	_style_button(btn_esc, Color(0.22, 0.20, 0.24), Color(0.32, 0.30, 0.36), Color(0.85, 0.78, 0.45), 12)
	btn_esc.pressed.connect(func(): modals.toggle_pause_settings(true))
	top_h.add_child(btn_esc)

	# Active Tower Set Synergies Bar (#23)
	_synergy_bar = HBoxContainer.new()
	_synergy_bar.anchor_left = 0.0; _synergy_bar.anchor_right = 0.0
	_synergy_bar.offset_left = 16; _synergy_bar.offset_right = 1200
	_synergy_bar.offset_top = 72; _synergy_bar.offset_bottom = 104
	_synergy_bar.add_theme_constant_override("separation", 8)
	_synergy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_bar.visible = false
	root.add_child(_synergy_bar)

	# Wave Banner
	_wave_banner = PanelContainer.new()
	_wave_banner.anchor_left = 0.5; _wave_banner.anchor_right = 0.5
	_wave_banner.offset_left = -260; _wave_banner.offset_right = 260
	_wave_banner.offset_top = 80; _wave_banner.offset_bottom = 132
	_wave_banner.visible = false
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.08, 0.06, 0.92), Color(1.0, 0.78, 0.28), 2, 12))
	root.add_child(_wave_banner)

	_wave_banner_lbl = Label.new()
	_wave_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_banner_lbl.add_theme_font_size_override("font_size", 22)
	_wave_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	_wave_banner.add_child(_wave_banner_lbl)

	# =========================================================================
	# 2. BOTTOM MEDIEVAL WOOD & GOLD 9-TOWER DOCK (Hover Lift + Element Gems!)
	# =========================================================================
	_bottom_dock = PanelContainer.new()
	_bottom_dock.anchor_left = 0.5; _bottom_dock.anchor_right = 0.5
	_bottom_dock.anchor_top = 1.0; _bottom_dock.anchor_bottom = 1.0
	_bottom_dock.offset_left = -895; _bottom_dock.offset_right = 895
	_bottom_dock.offset_top = -128; _bottom_dock.offset_bottom = -8
	var dock_st := _make_panel_style(Color(0.11, 0.08, 0.06, 0.96), Color(0.88, 0.68, 0.28, 0.98), 3, 16)
	dock_st.border_width_top = 4
	dock_st.shadow_size = 12
	_bottom_dock.add_theme_stylebox_override("panel", dock_st)
	root.add_child(_bottom_dock)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 8)
	dock_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_dock.add_child(dock_h)

	for i in GameData.TOWER_ORDER.size():
		var tid: String = GameData.TOWER_ORDER[i]
		var tcfg: Dictionary = GameData.TOWERS[tid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(186, 98)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: Color = tcfg["color"]
		_style_button(btn, Color(0.15, 0.14, 0.13, 0.96), Color(0.24, 0.22, 0.19, 0.98), col.darkened(0.25), 14)

		var inner := HBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 6; inner.offset_right = -6; inner.offset_top = 4; inner.offset_bottom = -4
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 6)
		btn.add_child(inner)

		# Element Corner Accent Strip
		var gem := ColorRect.new()
		gem.color = col
		gem.custom_minimum_size = Vector2(5, 0)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(gem)

		var icon_rect := TextureRect.new()
		icon_rect.texture = _get_icon(tcfg["sprites"][0])
		icon_rect.custom_minimum_size = Vector2(58, 68)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon_rect)

		var txt_v := VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_v.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_v.add_theme_constant_override("separation", 1)
		txt_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(txt_v)

		var l_name := Label.new()
		l_name.text = "[%d] %s" % [i + 1, tcfg["name"]]
		l_name.add_theme_font_size_override("font_size", 13)
		l_name.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
		l_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(l_name)

		var l_role := Label.new()
		l_role.text = tcfg["role"]
		l_role.add_theme_font_size_override("font_size", 11)
		l_role.add_theme_color_override("font_color", col.lightened(0.22))
		l_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(l_role)

		var l_cost := Label.new()
		l_cost.text = "%d Altın" % int(tcfg["cost"])
		l_cost.add_theme_font_size_override("font_size", 14)
		l_cost.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
		l_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(l_cost)

		btn.button_down.connect(func(): tower_dock_drag_started.emit(tid))
		btn.pressed.connect(func(): tower_build_selected.emit(tid))
		btn.pivot_offset = Vector2(93, 49)
		btn.mouse_entered.connect(func():
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var air_txt := "Kara + Hava" if bool(tcfg["targets_air"]) else ("Destek Aurası" if tid == "rune_tower" else "Sadece Kara")
			var body := "%s\nMaliyet: %dg  |  Hedef: %s  |  Menzil: %d" % [tcfg["desc"], int(tcfg["cost"]), air_txt, int(tcfg["range"][0])]
			_show_tooltip(tcfg["name"], body, col)
		)
		btn.mouse_exited.connect(func():
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
			_hide_tooltip()
		)
		dock_h.add_child(btn)
		_tower_buttons[tid] = {"btn": btn, "cost_lbl": l_cost, "color": col}

	# =========================================================================
	# 3. TOOLTIP & INSPECTOR (With Live DPS & Kills #8!)
	# =========================================================================
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.anchor_left = 0.5; _tooltip_panel.anchor_right = 0.5
	_tooltip_panel.anchor_top = 1.0; _tooltip_panel.anchor_bottom = 1.0
	_tooltip_panel.offset_left = -330; _tooltip_panel.offset_right = 330
	_tooltip_panel.offset_top = -228; _tooltip_panel.offset_bottom = -134
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.10, 0.95), Color(0.95, 0.78, 0.30), 2, 10))
	root.add_child(_tooltip_panel)

	var tip_v := VBoxContainer.new()
	_tooltip_panel.add_child(tip_v)
	_tooltip_title = Label.new()
	_tooltip_title.add_theme_font_size_override("font_size", 17)
	tip_v.add_child(_tooltip_title)
	_tooltip_body = Label.new()
	_tooltip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_body.add_theme_font_size_override("font_size", 14)
	_tooltip_body.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))
	tip_v.add_child(_tooltip_body)

	_inspector_panel = PanelContainer.new()
	_inspector_panel.anchor_left = 1.0; _inspector_panel.anchor_right = 1.0
	_inspector_panel.anchor_top = 1.0; _inspector_panel.anchor_bottom = 1.0
	_inspector_panel.offset_left = -465; _inspector_panel.offset_right = -24
	_inspector_panel.offset_top = -302; _inspector_panel.offset_bottom = -134
	_inspector_panel.visible = false
	_inspector_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.09, 0.08, 0.96), Color(1.0, 0.82, 0.28), 2, 12))
	root.add_child(_inspector_panel)

	var insp_v := VBoxContainer.new()
	insp_v.add_theme_constant_override("separation", 5)
	_inspector_panel.add_child(insp_v)

	_insp_title = Label.new()
	_insp_title.add_theme_font_size_override("font_size", 19)
	insp_v.add_child(_insp_title)

	_insp_stats = Label.new()
	_insp_stats.add_theme_font_size_override("font_size", 14)
	_insp_stats.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	insp_v.add_child(_insp_stats)

	_insp_dps = Label.new()
	_insp_dps.add_theme_font_size_override("font_size", 13)
	_insp_dps.add_theme_color_override("font_color", Color(0.55, 0.96, 0.72))
	insp_v.add_child(_insp_dps)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	insp_v.add_child(btn_row)

	_btn_upgrade = Button.new()
	_btn_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_upgrade.custom_minimum_size = Vector2(0, 42)
	_style_button(_btn_upgrade, Color(0.16, 0.44, 0.20), Color(0.22, 0.58, 0.28), Color(0.55, 0.95, 0.45), 13)
	_btn_upgrade.pressed.connect(func(): tower_upgrade_pressed.emit())
	btn_row.add_child(_btn_upgrade)

	_btn_merge = Button.new()
	_btn_merge.text = "BİRLEŞTİR"
	_btn_merge.custom_minimum_size = Vector2(96, 42)
	_style_button(_btn_merge, Color(0.24, 0.16, 0.44), Color(0.38, 0.24, 0.66), Color(0.52, 0.94, 1.0), 13)
	_btn_merge.pressed.connect(func(): tower_merge_mode_pressed.emit())
	btn_row.add_child(_btn_merge)

	_btn_target = Button.new()
	_btn_target.custom_minimum_size = Vector2(98, 42)
	_style_button(_btn_target, Color(0.18, 0.24, 0.34), Color(0.26, 0.36, 0.48), Color(0.52, 0.72, 0.96), 12)
	_btn_target.pressed.connect(func(): tower_target_cycled.emit())
	btn_row.add_child(_btn_target)

	_btn_sell = Button.new()
	_btn_sell.custom_minimum_size = Vector2(82, 42)
	_style_button(_btn_sell, Color(0.45, 0.16, 0.14), Color(0.62, 0.22, 0.18), Color(0.96, 0.45, 0.36), 13)
	_btn_sell.pressed.connect(func(): tower_sell_pressed.emit())
	btn_row.add_child(_btn_sell)

	# =========================================================================
	# 4. MAIN MENU, CAMPAIGN MAP, RECIPE BOOK, DRAFT, END SCREEN & MODALS
	# =========================================================================
	_build_main_menu_overlay(root)
	_build_campaign_overlay(root)
	_build_recipe_book(root)
	_build_draft_and_end_overlays(root)

	modals = ModalsController.new()
	modals.setup(_save, _audio, _camera, _updater)
	modals.restart_pressed.connect(func(): restart_game_pressed.emit())
	modals.return_to_map_pressed.connect(func(): return_to_map_pressed.emit())
	modals.return_to_main_menu_pressed.connect(func(): return_to_main_menu_pressed.emit())
	modals.quit_game_pressed.connect(func(): quit_game_pressed.emit())
	root.add_child(modals)

func _build_main_menu_overlay(root: Control) -> void:
	_main_menu_overlay = ColorRect.new()
	_main_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.color = Color(0.03, 0.04, 0.04, 0.52)
	root.add_child(_main_menu_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 740)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.09, 0.94), Color(0.98, 0.80, 0.28), 3, 22))
	center.add_child(card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 14)
	card.add_child(mv)

	# Decorative crest icons row (Castle + Hybrid Towers!)
	var crest_row := HBoxContainer.new()
	crest_row.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_row.add_theme_constant_override("separation", 18)
	mv.add_child(crest_row)
	for path in [
		"res://assets/sprites/hybrids/frost_storm.png",
		"res://assets/sprites/structures/castle_keep.png",
		"res://assets/sprites/hybrids/magma_fissure.png",
	]:
		var ic := TextureRect.new()
		ic.texture = _get_icon(path)
		ic.custom_minimum_size = Vector2(115 if path.contains("castle") else 78, 92 if path.contains("castle") else 84)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_row.add_child(ic)

	var title := Label.new()
	title.text = "GRAVEHOLL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	mv.add_child(title)

	var sub := Label.new()
	sub.text = "K A L E   S A V U N M A S I"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	mv.add_child(sub)

	_mm_stats_lbl = Label.new()
	_mm_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mm_stats_lbl.add_theme_font_size_override("font_size", 14)
	_mm_stats_lbl.add_theme_color_override("font_color", Color(0.68, 0.90, 0.76))
	mv.add_child(_mm_stats_lbl)

	# Primary Play Button
	var b_play := Button.new()
	b_play.text = "OYNA  —  BÖLGE SEÇ"
	b_play.custom_minimum_size = Vector2(400, 62)
	b_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_button(b_play, Color(0.62, 0.18, 0.12), Color(0.84, 0.24, 0.16), Color(1.0, 0.84, 0.30), 22)
	b_play.pressed.connect(func():
		_audio.play("build", -5.0, 0.05)
		show_campaign_map(true)
	)
	mv.add_child(b_play)

	# Skill Tree + Bestiary Row
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 12)
	mv.add_child(row1)

	_mm_skill_btn = Button.new()
	_mm_skill_btn.text = "YETENEK AĞACI (0 ★)"
	_mm_skill_btn.custom_minimum_size = Vector2(194, 48)
	_style_button(_mm_skill_btn, Color(0.42, 0.30, 0.08), Color(0.58, 0.42, 0.12), Color(1.0, 0.86, 0.26), 14)
	_mm_skill_btn.pressed.connect(func(): modals.open_skill_tree())
	row1.add_child(_mm_skill_btn)

	var b_best := Button.new()
	b_best.text = "ANSİKLOPEDİ (28)"
	b_best.custom_minimum_size = Vector2(194, 48)
	_style_button(b_best, Color(0.32, 0.16, 0.14), Color(0.46, 0.24, 0.18), Color(1.0, 0.58, 0.32), 14)
	b_best.pressed.connect(func(): modals.open_bestiary())
	row1.add_child(b_best)

	# Achievements + Recipe Book Row
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	mv.add_child(row2)

	var b_ach := Button.new()
	b_ach.text = "BAŞARIMLAR"
	b_ach.custom_minimum_size = Vector2(194, 48)
	_style_button(b_ach, Color(0.28, 0.20, 0.12), Color(0.42, 0.30, 0.16), Color(0.98, 0.76, 0.32), 14)
	b_ach.pressed.connect(func(): modals.open_achievements())
	row2.add_child(b_ach)

	var b_rec := Button.new()
	b_rec.text = "HİBRİT TARİFLERİ"
	b_rec.custom_minimum_size = Vector2(194, 48)
	_style_button(b_rec, Color(0.24, 0.16, 0.36), Color(0.36, 0.24, 0.52), Color(0.58, 0.90, 1.0), 14)
	b_rec.pressed.connect(toggle_recipe_book)
	row2.add_child(b_rec)

	# Check Updates Row
	var b_upd := Button.new()
	b_upd.text = "GÜNCELLEMELERİ DENETLE"
	b_upd.custom_minimum_size = Vector2(400, 46)
	b_upd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_button(b_upd, Color(0.12, 0.28, 0.42), Color(0.18, 0.40, 0.60), Color(0.46, 0.88, 1.0), 15)
	b_upd.pressed.connect(func(): modals.open_update_checker(true, false))
	mv.add_child(b_upd)

	# Help + Settings + Quit Row
	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 10)
	mv.add_child(row3)

	var b_help := Button.new()
	b_help.text = "YARDIM [H]"
	b_help.custom_minimum_size = Vector2(126, 48)
	_style_button(b_help, Color(0.12, 0.32, 0.34), Color(0.18, 0.46, 0.48), Color(0.46, 0.96, 0.88), 14)
	b_help.pressed.connect(func(): modals.open_help(false))
	row3.add_child(b_help)

	var b_set := Button.new()
	b_set.text = "AYARLAR"
	b_set.custom_minimum_size = Vector2(126, 48)
	_style_button(b_set, Color(0.20, 0.22, 0.28), Color(0.30, 0.32, 0.42), Color(0.74, 0.78, 0.92), 14)
	b_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	row3.add_child(b_set)

	var b_quit := Button.new()
	b_quit.text = "ÇIKIŞ"
	b_quit.custom_minimum_size = Vector2(126, 48)
	_style_button(b_quit, Color(0.42, 0.13, 0.13), Color(0.62, 0.18, 0.18), Color(0.98, 0.44, 0.36), 14)
	b_quit.pressed.connect(func():
		_save.save_data()
		quit_game_pressed.emit()
	)
	row3.add_child(b_quit)

	var ver := Label.new()
	var ver_str := ("v" + _updater.current_version) if _updater != null else "v1.0.1"
	ver.text = "%s • 15 Benzersiz Harita • Evrensel Merge • 6 Sinerji • 28 Düşman" % ver_str
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(0.62, 0.62, 0.68))
	mv.add_child(ver)

func _build_campaign_overlay(root: Control) -> void:
	_campaign_overlay = ColorRect.new()
	_campaign_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_campaign_overlay.color = Color(0.04, 0.05, 0.05, 0.68)
	root.add_child(_campaign_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_campaign_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1500, 780)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.09, 0.09, 0.96), Color(0.95, 0.78, 0.28), 3, 20))
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	# Header Row with Title + Skill Tree + Achievements + Bestiary + Settings!
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	cv.add_child(hdr)

	var btn_back := Button.new()
	btn_back.text = "← ANA MENÜ"
	btn_back.custom_minimum_size = Vector2(130, 44)
	_style_button(btn_back, Color(0.24, 0.20, 0.28), Color(0.36, 0.30, 0.42), Color(0.84, 0.72, 1.0), 14)
	btn_back.pressed.connect(func(): show_main_menu(true))
	hdr.add_child(btn_back)

	var title := Label.new()
	title.text = "BÖLGE & SEVİYE SEÇİMİ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	hdr.add_child(title)

	_btn_skills = Button.new()
	_btn_skills.custom_minimum_size = Vector2(175, 44)
	_style_button(_btn_skills, Color(0.42, 0.30, 0.08), Color(0.58, 0.42, 0.12), Color(1.0, 0.86, 0.26), 14)
	_btn_skills.pressed.connect(func(): modals.open_skill_tree())
	hdr.add_child(_btn_skills)

	var btn_ach := Button.new()
	btn_ach.text = "BAŞARIMLAR"
	btn_ach.custom_minimum_size = Vector2(128, 44)
	_style_button(btn_ach, Color(0.28, 0.20, 0.12), Color(0.42, 0.30, 0.16), Color(0.98, 0.76, 0.32), 14)
	btn_ach.pressed.connect(func(): modals.open_achievements())
	hdr.add_child(btn_ach)

	var btn_best := Button.new()
	btn_best.text = "ANSİKLOPEDİ"
	btn_best.custom_minimum_size = Vector2(124, 44)
	_style_button(btn_best, Color(0.32, 0.16, 0.14), Color(0.46, 0.24, 0.18), Color(1.0, 0.58, 0.32), 14)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	hdr.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.text = "YARDIM"
	btn_help.custom_minimum_size = Vector2(94, 44)
	_style_button(btn_help, Color(0.12, 0.32, 0.34), Color(0.18, 0.46, 0.48), Color(0.46, 0.96, 0.88), 14)
	btn_help.pressed.connect(func(): modals.open_help(false))
	hdr.add_child(btn_help)

	var btn_set := Button.new()
	btn_set.text = "AYARLAR"
	btn_set.custom_minimum_size = Vector2(106, 44)
	_style_button(btn_set, Color(0.20, 0.20, 0.24), Color(0.30, 0.30, 0.36), Color(0.74, 0.72, 0.84), 14)
	btn_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	hdr.add_child(btn_set)

	# Difficulty Selector Row (#12)
	var diff_h := HBoxContainer.new()
	diff_h.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_h.add_theme_constant_override("separation", 12)
	cv.add_child(diff_h)

	var dlbl := Label.new()
	dlbl.text = "ZORLUK MODU:"
	dlbl.add_theme_font_size_override("font_size", 15)
	dlbl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.78))
	diff_h.add_child(dlbl)

	for did in ["normal", "hard", "nightmare"]:
		var dcfg: Dictionary = GameData.DIFFICULTIES[did]
		var db := Button.new()
		var extra := (" (+%d★)" % int(dcfg["bonus_stars"])) if int(dcfg["bonus_stars"]) > 0 else ""
		db.text = "%s (%d Can)%s" % [dcfg["label"], int(dcfg["lives"]), extra]
		db.custom_minimum_size = Vector2(195, 38)
		db.pressed.connect(func(): _select_difficulty(did))
		diff_h.add_child(db)
		_diff_buttons[did] = db

	# 5 Region Tabs Row
	var tabs_h := HBoxContainer.new()
	tabs_h.add_theme_constant_override("separation", 10)
	cv.add_child(tabs_h)

	_region_tabs.clear()
	for r_idx in GameData.REGIONS.size():
		var reg: Dictionary = GameData.REGIONS[r_idx]
		var rbtn := Button.new()
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.custom_minimum_size = Vector2(0, 70)
		var tag := "AÇIK (5 Seviye)" if bool(reg["unlocked"]) else "COMING SOON"
		rbtn.text = "BÖLGE %d: %s\n%s" % [int(reg["index"]), reg["name"], tag]
		rbtn.pressed.connect(func(): _select_region_tab(r_idx))
		tabs_h.add_child(rbtn)
		_region_tabs.append(rbtn)

	_region_header_lbl = Label.new()
	_region_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_region_header_lbl.add_theme_font_size_override("font_size", 21)
	cv.add_child(_region_header_lbl)

	_levels_row = HBoxContainer.new()
	_levels_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_row.add_theme_constant_override("separation", 14)
	cv.add_child(_levels_row)

	var foot := Label.new()
	foot.text = "Boş Pede Tıkla: Hızlı Çark  •  Kuleyi Sürükle: Taşı/Değiştir/Birleştir  •  [M] Tarifler  •  [B] Düşmanlar  •  [ESC] Ayarlar"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 13)
	foot.add_theme_color_override("font_color", Color(0.65, 0.88, 0.78))
	cv.add_child(foot)

	_select_difficulty("normal")
	_select_region_tab(0)

func _select_difficulty(did: String) -> void:
	_gs.difficulty_id = did
	for k in _diff_buttons.keys():
		var b: Button = _diff_buttons[k]
		var col: Color = GameData.DIFFICULTIES[k]["color"]
		if k == did:
			_style_button(b, col.darkened(0.45), col.darkened(0.35), Color(1.0, 0.92, 0.35), 14)
		else:
			_style_button(b, Color(0.14, 0.14, 0.16), Color(0.22, 0.22, 0.26), col.darkened(0.45), 13)

func _refresh_campaign_header() -> void:
	if _save == null:
		return
	var avail := _save.get_available_stars()
	var tot := _save.get_total_earned_stars()
	if _btn_skills != null:
		_btn_skills.text = "YETENEK AĞACI (%d ★)" % avail
	if _mm_skill_btn != null:
		_mm_skill_btn.text = "YETENEK AĞACI (%d ★)" % avail
	if _mm_stats_lbl != null:
		_mm_stats_lbl.text = "★ Toplam Yıldız: %d  •  Başarım: %d / %d  •  Yenilen Düşman: %d" % [
			tot, _save.unlocked_achievements.size(), SaveManager.ACHIEVEMENTS.size(), _save.total_kills_all_time
		]

func _select_region_tab(r_idx: int) -> void:
	_selected_region_idx = r_idx
	_refresh_campaign_header()
	for i in _region_tabs.size():
		var reg: Dictionary = GameData.REGIONS[i]
		var col: Color = reg["color"]
		var unlocked: bool = bool(reg["unlocked"])
		if i == r_idx:
			_style_button(_region_tabs[i], col.darkened(0.55) if unlocked else Color(0.22, 0.20, 0.24), col.darkened(0.45), Color(1.0, 0.90, 0.34), 14)
		else:
			_style_button(_region_tabs[i], Color(0.14, 0.14, 0.15) if unlocked else Color(0.11, 0.11, 0.13, 0.85), Color(0.22, 0.22, 0.24), col.darkened(0.35) if unlocked else Color(0.35, 0.35, 0.40), 13)

	var active_reg: Dictionary = GameData.REGIONS[r_idx]
	var rcol: Color = active_reg["color"]
	if bool(active_reg["unlocked"]):
		_region_header_lbl.text = "BÖLGE %d: %s  —  %s" % [int(active_reg["index"]), active_reg["name"], active_reg["subtitle"]]
		_region_header_lbl.add_theme_color_override("font_color", rcol.lightened(0.22))
	else:
		_region_header_lbl.text = "BÖLGE %d: %s  —  COMING SOON" % [int(active_reg["index"]), active_reg["name"]]
		_region_header_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.80))

	for c in _levels_row.get_children():
		c.queue_free()

	var levels: Array = active_reg["levels"]
	for l_idx in levels.size():
		var lcfg: Dictionary = levels[l_idx]
		var is_open: bool = bool(lcfg["unlocked"])
		var lcard := PanelContainer.new()
		lcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lcard.add_theme_stylebox_override("panel", _make_panel_style(
			Color(0.13, 0.14, 0.12, 0.96) if is_open else Color(0.11, 0.11, 0.13, 0.88),
			rcol if is_open else Color(0.34, 0.34, 0.40), 2, 14
		))
		_levels_row.add_child(lcard)

		var lv := VBoxContainer.new()
		lv.alignment = BoxContainer.ALIGNMENT_CENTER
		lv.add_theme_constant_override("separation", 10)
		lcard.add_child(lv)

		var l_num := Label.new()
		l_num.text = "SEVİYE %s" % lcfg["id"]
		l_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_num.add_theme_font_size_override("font_size", 15)
		l_num.add_theme_color_override("font_color", rcol.lightened(0.25) if is_open else Color(0.58, 0.58, 0.65))
		lv.add_child(l_num)

		var l_title := Label.new()
		l_title.text = lcfg["name"] if is_open else "COMING SOON"
		l_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_title.add_theme_font_size_override("font_size", 20)
		l_title.add_theme_color_override("font_color", Color(0.99, 0.96, 0.88) if is_open else Color(0.62, 0.60, 0.68))
		lv.add_child(l_title)

		if is_open:
			var stars: int = int(_save.level_stars.get(lcfg["id"], 0)) if _save != null else 0
			var star_lbl := Label.new()
			star_lbl.text = ("★".repeat(stars) + "☆".repeat(3 - stars))
			star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			star_lbl.add_theme_font_size_override("font_size", 22)
			star_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25))
			lv.add_child(star_lbl)

			var info := Label.new()
			info.text = "%d Dalga  •  %dg Altın\nZorluk: x%.2f\n\n%s" % [
				int(lcfg["waves_count"]), int(lcfg["start_gold"]), float(lcfg["hp_mult"]), lcfg["desc"]
			]
			info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_vertical = Control.SIZE_EXPAND_FILL
			info.add_theme_font_size_override("font_size", 13)
			info.add_theme_color_override("font_color", Color(0.86, 0.88, 0.82))
			lv.add_child(info)

			var play_b := Button.new()
			play_b.text = "OYNA"
			play_b.custom_minimum_size = Vector2(150, 44)
			play_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_style_button(play_b, Color(0.58, 0.18, 0.12), Color(0.78, 0.25, 0.16), Color(1.0, 0.82, 0.30), 17)
			play_b.pressed.connect(func(): level_selected.emit(r_idx, l_idx))
			lv.add_child(play_b)
		else:
			var lock_desc := Label.new()
			lock_desc.text = "\nYeni harita, yeni düşmanlar\nve bölge bossları yakında\nekleniyor!"
			lock_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			lock_desc.add_theme_font_size_override("font_size", 14)
			lock_desc.add_theme_color_override("font_color", Color(0.56, 0.56, 0.64))
			lv.add_child(lock_desc)

			var soon_b := Button.new()
			soon_b.text = "COMING SOON"
			soon_b.disabled = true
			soon_b.custom_minimum_size = Vector2(150, 42)
			soon_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_style_button(soon_b, Color(0.16, 0.16, 0.19), Color(0.16, 0.16, 0.19), Color(0.36, 0.36, 0.42), 14)
			lv.add_child(soon_b)

func _build_recipe_book(root: Control) -> void:
	_recipe_overlay = ColorRect.new()
	_recipe_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recipe_overlay.color = Color(0.03, 0.04, 0.06, 0.82)
	_recipe_overlay.visible = false
	root.add_child(_recipe_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recipe_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1220, 770)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.09, 0.11, 0.97), Color(0.45, 0.90, 1.0), 3, 18))
	center.add_child(panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)

	var hdr_row := HBoxContainer.new()
	pv.add_child(hdr_row)

	var title := Label.new()
	title.text = "KEŞİF TABANLI BİRLEŞTİRME & HİBRİT KİTABI"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	hdr_row.add_child(title)

	_recipe_progress_lbl = Label.new()
	_recipe_progress_lbl.add_theme_font_size_override("font_size", 18)
	_recipe_progress_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 1.0))
	hdr_row.add_child(_recipe_progress_lbl)

	var close_btn := Button.new()
	close_btn.text = "KAPAT [M]"
	close_btn.custom_minimum_size = Vector2(120, 40)
	_style_button(close_btn, Color(0.50, 0.16, 0.14), Color(0.70, 0.22, 0.18), Color(1.0, 0.65, 0.42), 15)
	close_btn.pressed.connect(toggle_recipe_book)
	hdr_row.add_child(close_btn)

	var rule_lbl := Label.new()
	rule_lbl.text = "• EVRENSEL SÜRÜKLE-BİRLEŞTİR: Herhangi iki kuleyi birbirine sürükle! Aynı kule → Üst Seviye (Sv.4 Efsanevi!)  |  8 Özel Hibrit savaşta denedikçe burada açılır  |  Diğer tüm ikililer Elemental Füzyon oluşturur!  (Shift+Sürükle = Yer Değiştir)"
	rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule_lbl.add_theme_font_size_override("font_size", 14)
	rule_lbl.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
	pv.add_child(rule_lbl)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 2
	_recipe_grid.add_theme_constant_override("h_separation", 16)
	_recipe_grid.add_theme_constant_override("v_separation", 12)
	pv.add_child(_recipe_grid)
	_refresh_recipe_book()

func _refresh_recipe_book() -> void:
	if _recipe_grid == null:
		return
	for ch in _recipe_grid.get_children():
		ch.queue_free()

	var disc_count := 0
	for hid in GameData.HYBRID_ORDER:
		if _save != null and _save.is_hybrid_discovered(hid):
			disc_count += 1
	if _recipe_progress_lbl != null:
		_recipe_progress_lbl.text = "Keşfedilen: %d / %d   " % [disc_count, GameData.HYBRID_ORDER.size()]

	for hid in GameData.HYBRID_ORDER:
		var unlocked: bool = (_save != null and _save.is_hybrid_discovered(hid))
		var hcfg: Dictionary = GameData.TOWERS[hid]
		var rec: Array = hcfg["recipe"]
		var a_cfg: Dictionary = GameData.TOWERS[rec[0]]
		var b_cfg: Dictionary = GameData.TOWERS[rec[1]]
		var col: Color = hcfg["color"] if unlocked else Color(0.36, 0.38, 0.46)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(560, 128)
		card.add_theme_stylebox_override("panel", _make_panel_style(
			Color(0.13, 0.13, 0.16, 0.96) if unlocked else Color(0.08, 0.08, 0.11, 0.95),
			col.darkened(0.10), 2, 12
		))
		_recipe_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)

		if unlocked:
			for pair in [a_cfg, "+", b_cfg, "→", hcfg]:
				if pair is String:
					var sym := Label.new()
					sym.text = pair
					sym.add_theme_font_size_override("font_size", 24)
					sym.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
					row.add_child(sym)
				else:
					var ic := TextureRect.new()
					ic.texture = _get_icon(pair["sprites"][0])
					ic.custom_minimum_size = Vector2(64 if pair == hcfg else 48, 86 if pair == hcfg else 68)
					ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					row.add_child(ic)
		else:
			# Clue: show first base tower + "?" + dark silhouetted hybrid!
			var ic_a := TextureRect.new()
			ic_a.texture = _get_icon(a_cfg["sprites"][0])
			ic_a.custom_minimum_size = Vector2(48, 68)
			ic_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic_a)

			var sym_p := Label.new()
			sym_p.text = "+"
			sym_p.add_theme_font_size_override("font_size", 24)
			sym_p.add_theme_color_override("font_color", Color(0.65, 0.68, 0.78))
			row.add_child(sym_p)

			var sym_q := Label.new()
			sym_q.text = "?"
			sym_q.custom_minimum_size = Vector2(48, 68)
			sym_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sym_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			sym_q.add_theme_font_size_override("font_size", 32)
			sym_q.add_theme_color_override("font_color", Color(0.48, 0.88, 1.0))
			row.add_child(sym_q)

			var sym_a := Label.new()
			sym_a.text = "→"
			sym_a.add_theme_font_size_override("font_size", 24)
			sym_a.add_theme_color_override("font_color", Color(0.55, 0.58, 0.68))
			row.add_child(sym_a)

			var ic_h := TextureRect.new()
			ic_h.texture = _get_icon(hcfg["sprites"][0])
			ic_h.modulate = Color(0.06, 0.07, 0.11, 0.94)
			ic_h.custom_minimum_size = Vector2(64, 86)
			ic_h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic_h)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(info_v)

		var hn := Label.new()
		hn.text = ("%s (%s + %s)" % [hcfg["name"], a_cfg["name"], b_cfg["name"]]) if unlocked else "???  —  KEŞFEDİLMEDİ"
		hn.add_theme_font_size_override("font_size", 15)
		hn.add_theme_color_override("font_color", col.lightened(0.22) if unlocked else Color(0.66, 0.72, 0.84))
		info_v.add_child(hn)

		var hd := Label.new()
		hd.text = (hcfg["desc"].replace("HİBRİT (", "").split("): ")[-1]) if unlocked else ("İpucu: %s + ??? kulelerini sürükleyip birleştirerek bu özel hibriti keşfet!" % a_cfg["name"])
		hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hd.add_theme_font_size_override("font_size", 13)
		hd.add_theme_color_override("font_color", Color(0.90, 0.88, 0.84) if unlocked else Color(0.58, 0.62, 0.72))
		info_v.add_child(hd)

func _build_draft_and_end_overlays(root: Control) -> void:
	_draft_overlay = ColorRect.new()
	_draft_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draft_overlay.color = Color(0.04, 0.05, 0.07, 0.76)
	_draft_overlay.visible = false
	root.add_child(_draft_overlay)

	var d_center := CenterContainer.new()
	d_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draft_overlay.add_child(d_center)

	var d_wrap := VBoxContainer.new()
	d_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	d_wrap.add_theme_constant_override("separation", 22)
	d_center.add_child(d_wrap)

	var d_hdr := Label.new()
	d_hdr.text = "DALGA TEMİZLENDİ!  —  BİR GÜÇLENDİRME KARTI SEÇ"
	d_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_hdr.add_theme_font_size_override("font_size", 32)
	d_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	d_wrap.add_child(d_hdr)

	_draft_cards_box = HBoxContainer.new()
	_draft_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft_cards_box.add_theme_constant_override("separation", 26)
	_draft_cards_box.custom_minimum_size = Vector2(1060, 390)
	d_wrap.add_child(_draft_cards_box)

	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.04, 0.04, 0.06, 0.78)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var e_center := CenterContainer.new()
	e_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(e_center)

	var e_card := PanelContainer.new()
	e_card.custom_minimum_size = Vector2(680, 400)
	e_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.09, 0.08, 0.96), Color(1.0, 0.80, 0.28), 3, 16))
	e_center.add_child(e_card)

	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 18)
	e_card.add_child(ev)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	ev.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 17)
	_end_stats.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	ev.add_child(_end_stats)

	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 18)
	ev.add_child(erow)

	var btn_retry := Button.new()
	btn_retry.text = "TEKRAR OYNA"
	btn_retry.custom_minimum_size = Vector2(210, 52)
	_style_button(btn_retry, Color(0.20, 0.48, 0.22), Color(0.28, 0.62, 0.30), Color(0.75, 0.98, 0.55), 18)
	btn_retry.pressed.connect(func(): restart_game_pressed.emit())
	erow.add_child(btn_retry)

	var btn_map := Button.new()
	btn_map.text = "BÖLGELER"
	btn_map.custom_minimum_size = Vector2(180, 52)
	_style_button(btn_map, Color(0.22, 0.24, 0.34), Color(0.32, 0.36, 0.50), Color(0.65, 0.84, 1.0), 17)
	btn_map.pressed.connect(func(): return_to_map_pressed.emit())
	erow.add_child(btn_map)

	var btn_mm := Button.new()
	btn_mm.text = "ANA MENÜ"
	btn_mm.custom_minimum_size = Vector2(165, 52)
	_style_button(btn_mm, Color(0.32, 0.20, 0.34), Color(0.46, 0.28, 0.48), Color(0.84, 0.64, 1.0), 17)
	btn_mm.pressed.connect(func(): return_to_main_menu_pressed.emit())
	erow.add_child(btn_mm)

func _connect_state_signals() -> void:
	_gs.gold_changed.connect(_on_gold_changed)
	_gs.lives_changed.connect(_on_lives_changed)
	_gs.wave_changed.connect(_on_wave_changed)
	_gs.synergies_changed.connect(_on_synergies_changed)
	_gs.trap_cooldown_changed.connect(_on_trap_cd_changed)
	_gs.card_draft_requested.connect(show_card_draft)
	if _save != null:
		_save.save_updated.connect(_refresh_campaign_header)
		_save.hybrid_discovered.connect(func(_hid): _refresh_recipe_book())

func _on_synergies_changed(active: Array) -> void:
	if _synergy_bar == null:
		return
	for ch in _synergy_bar.get_children():
		ch.queue_free()
	if active.is_empty() or _gs.is_in_menu:
		_synergy_bar.visible = false
		return
	_synergy_bar.visible = true
	for syn in active:
		var scol: Color = syn["color"]
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.09, 0.11, 0.88), scol, 2, 10))
		_synergy_bar.add_child(pill)
		var lbl := Label.new()
		lbl.text = "✦ %s" % syn["name"]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", scol.lightened(0.18))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(lbl)

func _on_gold_changed(gold: int) -> void:
	_lbl_gold.text = "%dg" % gold
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var cost: int = int(GameData.TOWERS[tid]["cost"])
		var lbl: Label = info["cost_lbl"]
		lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if gold >= cost else Color(0.95, 0.35, 0.30))

func _on_lives_changed(lives: int, max_lives: int) -> void:
	_lbl_lives.text = "%d/%d" % [lives, max_lives]

func _on_wave_changed(wave_idx: int, total: int, title: String, active: bool) -> void:
	_lbl_wave.text = "DALGA %d / %d" % [wave_idx, total]
	_lbl_wave_title.text = title
	_btn_wave.disabled = active or wave_idx >= total
	_btn_wave.text = "SAVAŞ SÜRÜYOR..." if active else ("DALGA %d BAŞLAT" % (wave_idx + 1))

func _on_trap_cd_changed(trap_id: String, rem: float, _tot: float) -> void:
	if not _trap_buttons.has(trap_id):
		return
	var btn: Button = _trap_buttons[trap_id]
	var cfg: Dictionary = GameData.TRAPS[trap_id]
	if rem > 0.05:
		btn.disabled = true
		btn.text = "[%s] %ds" % [cfg["hotkey"], int(ceil(rem))]
	else:
		btn.disabled = false
		btn.text = "[%s] %s" % [cfg["hotkey"], cfg["name"]]

func set_speed_label(spd: float) -> void:
	_btn_speed.text = "%dx" % int(spd)

func set_mute_label(muted: bool) -> void:
	_btn_mute.text = "SESSİZ" if muted else "SES"

func highlight_build_tower(tower_id: String) -> void:
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var btn: Button = info["btn"]
		var col: Color = info["color"]
		if tid == tower_id:
			_style_button(btn, col.darkened(0.55), col.darkened(0.45), Color(1.0, 0.92, 0.38), 14)
		else:
			_style_button(btn, Color(0.15, 0.14, 0.13, 0.96), Color(0.24, 0.22, 0.19, 0.98), col.darkened(0.25), 14)

func highlight_trap(trap_id: String) -> void:
	for tid in _trap_buttons.keys():
		var btn: Button = _trap_buttons[tid]
		var col: Color = GameData.TRAPS[tid]["color"]
		if tid == trap_id:
			_style_button(btn, col.darkened(0.32), col.darkened(0.22), Color(1.0, 0.94, 0.38), 12)
		else:
			_style_button(btn, col.darkened(0.68), col.darkened(0.50), col, 12)

func show_inspector(tower: TowerEntity, has_merge_partner: bool = false, merge_mode_active: bool = false) -> void:
	if tower == null:
		_inspector_panel.visible = false
		return
	var cfg: Dictionary = GameData.TOWERS[tower.tower_id]
	var tier_tag := "EFSANEVİ SVY 4 ★" if tower.is_legendary_tier() else ("Seviye %d" % (tower.level + 1))
	var hyb_tag := "[HİBRİT] " if tower.is_hybrid() else ("[FÜZYON] " if tower.is_infused() else "")
	_insp_title.text = "%s%s  (%s)" % [hyb_tag, tower.get_display_name(), tier_tag]
	var tcol: Color = Color(1.0, 0.88, 0.35)
	if tower.is_legendary_tier():
		tcol = Color(1.0, 0.88, 0.25)
	elif tower.is_hybrid():
		tcol = Color(0.48, 0.96, 1.0)
	elif tower.is_infused():
		tcol = (GameData.INFUSIONS[tower.infused_id]["color"] as Color).lightened(0.15)
	_insp_title.add_theme_color_override("font_color", tcol)

	if tower.tower_id == "rune_tower" and not tower.is_infused():
		var sp_pct := int(round(float(cfg["aura_speed_bonus"][tower.level]) * _gs.rune_aura_mult * 100.0))
		var cr_pct := int(round(float(cfg["aura_crit_bonus"][tower.level]) * _gs.rune_aura_mult * 100.0))
		_insp_stats.text = "Aura Hız Takviyesi: +%d%%  |  Kritik: +%d%%" % [sp_pct, cr_pct]
		_insp_dps.text = "Bağlı Kule: %d  •  Sürükle: Taşı / Birleştir" % tower.rune_links.size()
		_btn_target.visible = false
	else:
		var buff_txt := " (RÜN +%d%%)" % int(round(tower.aura_speed_bonus * 100.0)) if tower.aura_speed_bonus > 0.0 else ""
		_insp_stats.text = "Hasar: %d  |  Hız: %.2f/sn%s  |  Menzil: %d" % [
			int(round(tower.get_damage())), tower.get_fire_rate(), buff_txt, int(round(tower.get_range()))
		]
		_insp_dps.text = "Toplam Hasar: %d  |  DPS: %.1f  |  Öldürme: %d" % [
			int(round(tower.total_damage_dealt)), tower.get_dps(), tower.total_kills
		]
		_btn_target.visible = true
		_btn_target.text = "Hedef: %s" % tower.get_target_mode_label()

	if tower.can_upgrade():
		var ucost := tower.get_upgrade_cost()
		_btn_upgrade.text = "GELİŞTİR (%dg)" % ucost
		_btn_upgrade.disabled = _gs.gold < ucost
	elif tower.level == 2:
		_btn_upgrade.text = "MERGE → SVY 4!"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "EFSANEVİ MAKS"
		_btn_upgrade.disabled = true

	_btn_merge.disabled = not has_merge_partner
	_btn_merge.text = "HEDEF SEÇ..." if merge_mode_active else "BİRLEŞTİR"
	_btn_sell.text = "SAT +%dg" % tower.get_sell_value()
	_inspector_panel.visible = true

func announce_wave(wave_num: int, title: String) -> void:
	_wave_banner_lbl.text = "DALGA %d:  %s" % [wave_num, title.to_upper()]
	_wave_banner.visible = true
	_wave_banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_wave_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.0)
	tw.tween_property(_wave_banner, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): _wave_banner.visible = false)

func show_main_menu(vis: bool) -> void:
	_main_menu_overlay.visible = vis
	if vis:
		_refresh_campaign_header()
		_campaign_overlay.visible = false
		_top_bar.visible = false
		if _synergy_bar != null: _synergy_bar.visible = false
		_bottom_dock.visible = false
		_inspector_panel.visible = false
		_draft_overlay.visible = false
		_recipe_overlay.visible = false
		_end_overlay.visible = false
		if radial_wheel != null: radial_wheel.close_wheel()
		if modals != null: modals.close_all()
		if is_inside_tree():
			get_tree().paused = false

func show_campaign_map(vis: bool) -> void:
	_main_menu_overlay.visible = false
	_campaign_overlay.visible = vis
	_top_bar.visible = not vis
	_bottom_dock.visible = not vis
	if _synergy_bar != null and vis:
		_synergy_bar.visible = false
	if radial_wheel != null:
		radial_wheel.close_wheel()
	if vis:
		_select_region_tab(_selected_region_idx)
		_inspector_panel.visible = false
		_draft_overlay.visible = false
		_recipe_overlay.visible = false
		_end_overlay.visible = false
		if modals != null:
			modals.close_all()
		get_tree().paused = false

func show_card_draft(cards: Array) -> void:
	if radial_wheel != null:
		radial_wheel.close_wheel()
	for c in _draft_cards_box.get_children():
		c.queue_free()
	_draft_overlay.visible = true
	get_tree().paused = true

	for i in cards.size():
		var card: Dictionary = cards[i]
		var rinfo: Dictionary = GameData.RARITIES[card["rarity"]]
		var rcol: Color = rinfo["color"]
		var rbg: Color = rinfo["bg"]

		var card_panel := PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_panel.custom_minimum_size = Vector2(320, 360)
		card_panel.add_theme_stylebox_override("panel", _make_panel_style(rbg, rcol, 4, 16))
		_draft_cards_box.add_child(card_panel)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 16)
		card_panel.add_child(cv)

		var badge := Label.new()
		badge.text = "★  %s  ★" % rinfo["label"]
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 16)
		badge.add_theme_color_override("font_color", rcol)
		cv.add_child(badge)

		var title := Label.new()
		title.text = card["title"]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
		cv.add_child(title)

		var desc := Label.new()
		desc.text = card["desc"]
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(260, 110)
		desc.add_theme_font_size_override("font_size", 17)
		desc.add_theme_color_override("font_color", Color(0.90, 0.88, 0.84))
		cv.add_child(desc)

		var pick_btn := Button.new()
		pick_btn.text = "BU KARTI SEÇ"
		pick_btn.custom_minimum_size = Vector2(210, 48)
		pick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_style_button(pick_btn, rcol.darkened(0.55), rcol.darkened(0.35), rcol, 17)
		pick_btn.pressed.connect(func():
			_draft_overlay.visible = false
			get_tree().paused = false
			draft_card_chosen.emit(card)
		)
		cv.add_child(pick_btn)

		card_panel.pivot_offset_ratio = Vector2(0.5, 0.5)
		card_panel.scale = Vector2(0.65, 0.65)
		card_panel.modulate.a = 0.0
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		tw.tween_property(card_panel, "scale", Vector2.ONE, 0.28).set_delay(float(i) * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card_panel, "modulate:a", 1.0, 0.22).set_delay(float(i) * 0.07)

func show_end_screen(won: bool, mvp_line: String = "") -> void:
	if radial_wheel != null:
		radial_wheel.close_wheel()
	_draft_overlay.visible = false
	_recipe_overlay.visible = false
	_inspector_panel.visible = false
	_end_overlay.visible = true
	var stars_txt := ""
	if won:
		var s := _gs.record_victory_stars()
		stars_txt = "\nKazanılan Yıldız: " + "★".repeat(mini(3, s)) + (" (+%d Zorluk Bonusu)" % maxi(0, s - 3) if s > 3 else "")
	_end_title.text = "ZAFER! %s TEMİZLENDİ!" % _gs.current_level_id if won else "KALE DÜŞTÜ..."
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if won else Color(0.96, 0.30, 0.28))
	var mvp_part := ("\nMVP Kule: " + mvp_line) if not mvp_line.is_empty() else ""
	_end_stats.text = "Seviye: %s (%s)%s\nDalga: %d / %d  |  Yenilen Düşman: %d\nElemental Kombo: %d  |  Kart: %d%s" % [
		_gs.current_level_name, GameData.DIFFICULTIES[_gs.difficulty_id]["label"], stars_txt,
		_gs.current_wave, _gs.level_waves_total, _gs.enemies_killed, _gs.combos_triggered, _gs.cards_collected.size(), mvp_part
	]

func _show_tooltip(title: String, body: String, col: Color) -> void:
	_tooltip_title.text = title
	_tooltip_title.add_theme_color_override("font_color", col.lightened(0.2))
	_tooltip_body.text = body
	_tooltip_panel.visible = true

func _hide_tooltip() -> void:
	_tooltip_panel.visible = false
