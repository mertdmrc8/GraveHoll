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

# Floating Corner Medieval HUD Clusters
var _top_bar: PanelContainer       # Top-Left War-Crest Plaque (Map, Lives, Gold, Wave)
var _top_right_bar: PanelContainer # Top-Right Forged Utility Plaque (Books, Speed, Menu)
var _tactical_tray: PanelContainer # Bottom-Left Carved Oak Spells & Wave Call Tray
var _synergy_bar: HBoxContainer
var _lbl_lives: Label
var _lbl_gold: Label
var _lbl_wave: Label
var _lbl_wave_title: Label
var _btn_wave: Button
var _btn_auto: Button
var _btn_speed: Button
var _btn_mute: Button
var _trap_buttons: Dictionary = {} # tid -> {btn, badge_lbl, icon_rect}

# Bottom-Right Carved Oak & Gold 9-Tower Arsenal
var _bottom_dock: PanelContainer
var _tower_buttons: Dictionary = {}

# Tooltip & Carved Oak Inspector
var _tooltip_panel: PanelContainer
var _tooltip_title: Label
var _tooltip_body: Label
var _inspector_panel: PanelContainer
var _insp_icon: TextureRect
var _insp_title: Label
var _insp_stats: Label
var _insp_dps: Label
var _btn_upgrade: Button
var _btn_merge: Button
var _btn_target: Button
var _btn_sell: Button

# Dedicated Title Main Menu + Campaign Overlay + Modals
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

const TRAP_ICONS: Dictionary = {
	"spikes": "res://assets/sprites/ui/icon_trap_spikes.png",
	"lightning": "res://assets/sprites/ui/icon_spell_lightning.png",
	"barricade": "res://assets/sprites/ui/icon_trap_barricade.png",
}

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
	if is_inside_tree():
		get_tree().paused = _recipe_overlay.visible or (_draft_overlay != null and _draft_overlay.visible)

func is_point_in_dock(screen_pos: Vector2) -> bool:
	if _bottom_dock != null and _bottom_dock.visible and _bottom_dock.get_global_rect().has_point(screen_pos):
		return true
	if _tactical_tray != null and _tactical_tray.visible and _tactical_tray.get_global_rect().has_point(screen_pos):
		return true
	return false

func _get_icon(path: String) -> Texture2D:
	if not _icon_cache.has(path):
		_icon_cache[path] = load(path)
	return _icon_cache[path]

func _make_divider() -> ColorRect:
	var sep := ColorRect.new()
	sep.color = Color(0.76, 0.58, 0.28, 0.45)
	sep.custom_minimum_size = Vector2(2, 34)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make_root_theme()
	add_child(root)

	# Radial Wheel layer (#14) sits cleanly behind HUD plaques
	radial_wheel = RadialWheel.new()
	radial_wheel.setup(_gs)
	root.add_child(radial_wheel)

	# =========================================================================
	# 1A. TOP-LEFT FLOATING STONE & GOLD WAR-CREST PLAQUE
	# =========================================================================
	_top_bar = PanelContainer.new()
	_top_bar.anchor_left = 0.0; _top_bar.anchor_right = 0.0
	_top_bar.anchor_top = 0.0; _top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 14; _top_bar.offset_top = 10
	_top_bar.custom_minimum_size = Vector2(540, 68)
	_top_bar.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE, 14, 8))
	root.add_child(_top_bar)

	var tl_h := HBoxContainer.new()
	tl_h.add_theme_constant_override("separation", 10)
	tl_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_bar.add_child(tl_h)

	var btn_reg := Button.new()
	btn_reg.text = "HARİTA"
	btn_reg.custom_minimum_size = Vector2(84, 42)
	UiTheme.style_button(btn_reg, "bronze", 13)
	btn_reg.pressed.connect(func(): return_to_map_pressed.emit())
	tl_h.add_child(btn_reg)

	tl_h.add_child(_make_divider())

	# Lives Crest
	var lives_h := HBoxContainer.new()
	lives_h.add_theme_constant_override("separation", 5)
	lives_h.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_h.add_child(lives_h)
	var ic_heart := TextureRect.new()
	ic_heart.texture = _get_icon("res://assets/sprites/ui/icon_heart.png")
	ic_heart.custom_minimum_size = Vector2(30, 30)
	ic_heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lives_h.add_child(ic_heart)
	_lbl_lives = Label.new()
	UiTheme.style_label(_lbl_lives, 19, Color(1.0, 0.88, 0.84), true, 3)
	lives_h.add_child(_lbl_lives)

	tl_h.add_child(_make_divider())

	# Gold Pouch Crest
	var gold_h := HBoxContainer.new()
	gold_h.add_theme_constant_override("separation", 5)
	gold_h.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_h.add_child(gold_h)
	var ic_gold := TextureRect.new()
	ic_gold.texture = _get_icon("res://assets/sprites/ui/icon_gold.png")
	ic_gold.custom_minimum_size = Vector2(30, 30)
	ic_gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_gold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_h.add_child(ic_gold)
	_lbl_gold = Label.new()
	UiTheme.style_label(_lbl_gold, 19, UiTheme.COL_GOLD, true, 3)
	gold_h.add_child(_lbl_gold)

	tl_h.add_child(_make_divider())

	# Wave Shield Crest
	var wave_row := HBoxContainer.new()
	wave_row.add_theme_constant_override("separation", 7)
	wave_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_h.add_child(wave_row)
	var ic_wave := TextureRect.new()
	ic_wave.texture = _get_icon("res://assets/sprites/ui/icon_wave.png")
	ic_wave.custom_minimum_size = Vector2(30, 30)
	ic_wave.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_wave.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wave_row.add_child(ic_wave)

	var wave_box := VBoxContainer.new()
	wave_box.add_theme_constant_override("separation", 0)
	wave_box.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_row.add_child(wave_box)
	_lbl_wave = Label.new()
	UiTheme.style_label(_lbl_wave, 15, UiTheme.COL_PARCHMENT, true, 3)
	wave_box.add_child(_lbl_wave)
	_lbl_wave_title = Label.new()
	UiTheme.style_label(_lbl_wave_title, 11, UiTheme.COL_PARCHMENT_DIM, false, 2)
	wave_box.add_child(_lbl_wave_title)

	# =========================================================================
	# 1B. TOP-RIGHT FLOATING STONE & BRONZE UTILITY PLAQUE (Cohesive — ZERO Rainbow!)
	# =========================================================================
	_top_right_bar = PanelContainer.new()
	_top_right_bar.anchor_left = 1.0; _top_right_bar.anchor_right = 1.0
	_top_right_bar.anchor_top = 0.0; _top_right_bar.anchor_bottom = 0.0
	_top_right_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_top_right_bar.offset_right = -14; _top_right_bar.offset_top = 10
	_top_right_bar.custom_minimum_size = Vector2(540, 68)
	_top_right_bar.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE, 14, 8))
	root.add_child(_top_right_bar)

	var tr_h := HBoxContainer.new()
	tr_h.add_theme_constant_override("separation", 6)
	tr_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_right_bar.add_child(tr_h)

	var btn_rec := Button.new()
	btn_rec.text = "Tarif [M]"
	btn_rec.custom_minimum_size = Vector2(92, 42)
	UiTheme.style_button(btn_rec, "bronze", 13)
	btn_rec.pressed.connect(toggle_recipe_book)
	tr_h.add_child(btn_rec)

	var btn_best := Button.new()
	btn_best.text = "Düşman [B]"
	btn_best.custom_minimum_size = Vector2(102, 42)
	UiTheme.style_button(btn_best, "bronze", 13)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	tr_h.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.text = "Yardım [H]"
	btn_help.custom_minimum_size = Vector2(96, 42)
	UiTheme.style_button(btn_help, "bronze", 13)
	btn_help.pressed.connect(func(): modals.open_help(true))
	tr_h.add_child(btn_help)

	tr_h.add_child(_make_divider())

	_btn_auto = Button.new()
	_btn_auto.text = "Oto: K"
	_btn_auto.custom_minimum_size = Vector2(68, 42)
	UiTheme.style_button(_btn_auto, "stone", 12)
	_btn_auto.pressed.connect(func():
		var nxt := not _gs.auto_wave
		auto_wave_toggled.emit(nxt)
		_btn_auto.text = "Oto: A" if nxt else "Oto: K"
		UiTheme.style_button(_btn_auto, "gold" if nxt else "stone", 12)
	)
	tr_h.add_child(_btn_auto)

	_btn_speed = Button.new()
	_btn_speed.text = "1x"
	_btn_speed.custom_minimum_size = Vector2(52, 42)
	UiTheme.style_button(_btn_speed, "stone", 13)
	_btn_speed.pressed.connect(func(): speed_cycled.emit())
	tr_h.add_child(_btn_speed)

	_btn_mute = Button.new()
	_btn_mute.text = "Ses"
	_btn_mute.custom_minimum_size = Vector2(58, 42)
	UiTheme.style_button(_btn_mute, "stone", 12)
	_btn_mute.pressed.connect(func(): mute_toggled.emit())
	tr_h.add_child(_btn_mute)

	var btn_esc := Button.new()
	btn_esc.text = "Menü"
	btn_esc.custom_minimum_size = Vector2(68, 42)
	UiTheme.style_button(btn_esc, "bronze", 13)
	btn_esc.pressed.connect(func(): modals.toggle_pause_settings(true))
	tr_h.add_child(btn_esc)

	# Active Tower Set Synergies Strip (#23)
	_synergy_bar = HBoxContainer.new()
	_synergy_bar.anchor_left = 0.0; _synergy_bar.anchor_right = 0.0
	_synergy_bar.offset_left = 16; _synergy_bar.offset_right = 1100
	_synergy_bar.offset_top = 84; _synergy_bar.offset_bottom = 118
	_synergy_bar.add_theme_constant_override("separation", 8)
	_synergy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_bar.visible = false
	root.add_child(_synergy_bar)

	# Royal Parchment Scroll Wave Announcement Banner (Top-Center Open Sky!)
	_wave_banner = PanelContainer.new()
	_wave_banner.anchor_left = 0.5; _wave_banner.anchor_right = 0.5
	_wave_banner.offset_left = -280; _wave_banner.offset_right = 280
	_wave_banner.offset_top = 6; _wave_banner.offset_bottom = 114
	_wave_banner.visible = false
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.add_theme_stylebox_override("panel", UiTheme.panel_parchment(56, 26))
	root.add_child(_wave_banner)

	_wave_banner_lbl = Label.new()
	_wave_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(_wave_banner_lbl, 20)
	_wave_banner.add_child(_wave_banner_lbl)

	# =========================================================================
	# 2A. BOTTOM-LEFT CARVED OAK TACTICAL SPELL & WAVE-CALL TRAY
	# =========================================================================
	_tactical_tray = PanelContainer.new()
	_tactical_tray.anchor_left = 0.0; _tactical_tray.anchor_right = 0.0
	_tactical_tray.anchor_top = 1.0; _tactical_tray.anchor_bottom = 1.0
	_tactical_tray.offset_left = 14; _tactical_tray.offset_right = 410
	_tactical_tray.offset_top = -118; _tactical_tray.offset_bottom = -8
	_tactical_tray.add_theme_stylebox_override("panel", UiTheme.panel_wood(true, Color.WHITE, 12, 10))
	root.add_child(_tactical_tray)

	var tac_h := HBoxContainer.new()
	tac_h.add_theme_constant_override("separation", 6)
	tac_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_tactical_tray.add_child(tac_h)

	for tid in ["spikes", "lightning", "barricade"]:
		var tcfg: Dictionary = GameData.TRAPS[tid]
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(68, 84)
		UiTheme.style_slot_button(tb, false, tcfg["color"])

		var tv := VBoxContainer.new()
		tv.set_anchors_preset(Control.PRESET_FULL_RECT)
		tv.offset_left = 4; tv.offset_right = -4; tv.offset_top = 4; tv.offset_bottom = -4
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 1)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(tv)

		var ic := TextureRect.new()
		ic.texture = _get_icon(TRAP_ICONS[tid])
		ic.custom_minimum_size = Vector2(46, 46)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(ic)

		var b_lbl := Label.new()
		b_lbl.text = "[%s]" % tcfg["hotkey"]
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(b_lbl, 12, UiTheme.COL_GOLD, true, 2)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(b_lbl)

		var c: Color = tcfg["color"]
		tb.pressed.connect(func(): trap_selected.emit(tid))
		tb.mouse_entered.connect(func(): _show_tooltip("[%s] %s" % [tcfg["hotkey"], tcfg["name"]], tcfg["desc"], c))
		tb.mouse_exited.connect(_hide_tooltip)
		tac_h.add_child(tb)
		_trap_buttons[tid] = {"btn": tb, "badge": b_lbl, "icon": ic}

	_btn_wave = Button.new()
	_btn_wave.text = "DALGA 1\nBAŞLAT"
	_btn_wave.custom_minimum_size = Vector2(146, 84)
	_btn_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_button(_btn_wave, "crimson", 15)
	_btn_wave.pressed.connect(func(): start_wave_pressed.emit())
	tac_h.add_child(_btn_wave)

	# =========================================================================
	# 2B. BOTTOM-RIGHT CARVED OAK & RIVETED GOLD 9-TOWER ARSENAL
	# =========================================================================
	_bottom_dock = PanelContainer.new()
	_bottom_dock.anchor_left = 1.0; _bottom_dock.anchor_right = 1.0
	_bottom_dock.anchor_top = 1.0; _bottom_dock.anchor_bottom = 1.0
	_bottom_dock.offset_left = -1482; _bottom_dock.offset_right = -14
	_bottom_dock.offset_top = -118; _bottom_dock.offset_bottom = -8
	_bottom_dock.add_theme_stylebox_override("panel", UiTheme.panel_wood(true, Color.WHITE, 12, 9))
	root.add_child(_bottom_dock)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 6)
	dock_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_dock.add_child(dock_h)

	for i in GameData.TOWER_ORDER.size():
		var tid: String = GameData.TOWER_ORDER[i]
		var tcfg: Dictionary = GameData.TOWERS[tid]
		var col: Color = tcfg["color"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(154, 86)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_slot_button(btn, false, col)

		var inner := HBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 6; inner.offset_right = -6; inner.offset_top = 6; inner.offset_bottom = -6
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 5)
		btn.add_child(inner)

		var icon_rect := TextureRect.new()
		icon_rect.texture = _get_icon(tcfg["sprites"][0])
		icon_rect.custom_minimum_size = Vector2(46, 62)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon_rect)

		var txt_v := VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_v.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_v.add_theme_constant_override("separation", 2)
		txt_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(txt_v)

		var l_name := Label.new()
		l_name.text = tcfg["name"].replace(" Kulesi", "")
		l_name.clip_text = true
		UiTheme.style_label(l_name, 13, UiTheme.COL_PARCHMENT, true, 2)
		l_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(l_name)

		var cost_row := HBoxContainer.new()
		cost_row.add_theme_constant_override("separation", 4)
		cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(cost_row)

		var elem_dot := ColorRect.new()
		elem_dot.color = col
		elem_dot.custom_minimum_size = Vector2(8, 8)
		elem_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elem_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(elem_dot)

		var l_cost := Label.new()
		l_cost.text = "%dg" % int(tcfg["cost"])
		UiTheme.style_label(l_cost, 14, UiTheme.COL_GOLD, true, 2)
		l_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(l_cost)

		var l_key := Label.new()
		l_key.text = "[%d]" % (i + 1)
		UiTheme.style_label(l_key, 11, UiTheme.COL_PARCHMENT_DIM, false, 2)
		l_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(l_key)

		btn.button_down.connect(func(): tower_dock_drag_started.emit(tid))
		btn.pressed.connect(func(): tower_build_selected.emit(tid))
		btn.pivot_offset = Vector2(77, 43)
		btn.mouse_entered.connect(func():
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var air_txt := "Kara + Hava" if bool(tcfg["targets_air"]) else ("Destek Aurası" if tid == "rune_tower" else "Sadece Kara")
			var body := "%s\nMaliyet: %dg  |  Hedef: %s  |  Menzil: %d" % [tcfg["desc"], int(tcfg["cost"]), air_txt, int(tcfg["range"][0])]
			_show_tooltip("[%d] %s" % [i + 1, tcfg["name"]], body, col)
		)
		btn.mouse_exited.connect(func():
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
			_hide_tooltip()
		)
		dock_h.add_child(btn)
		_tower_buttons[tid] = {"btn": btn, "cost_lbl": l_cost, "color": col}

	# =========================================================================
	# 3. CARVED STONE TOOLTIP & CARVED OAK TOWER INSPECTOR
	# =========================================================================
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.anchor_left = 0.5; _tooltip_panel.anchor_right = 0.5
	_tooltip_panel.anchor_top = 1.0; _tooltip_panel.anchor_bottom = 1.0
	_tooltip_panel.offset_left = -320; _tooltip_panel.offset_right = 320
	_tooltip_panel.offset_top = -224; _tooltip_panel.offset_bottom = -128
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE, 16, 10))
	root.add_child(_tooltip_panel)

	var tip_v := VBoxContainer.new()
	tip_v.add_theme_constant_override("separation", 3)
	_tooltip_panel.add_child(tip_v)
	_tooltip_title = Label.new()
	UiTheme.style_label(_tooltip_title, 17, UiTheme.COL_GOLD, true, 3)
	tip_v.add_child(_tooltip_title)
	_tooltip_body = Label.new()
	_tooltip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(_tooltip_body, 13, UiTheme.COL_PARCHMENT, false, 2)
	tip_v.add_child(_tooltip_body)

	_inspector_panel = PanelContainer.new()
	_inspector_panel.anchor_left = 1.0; _inspector_panel.anchor_right = 1.0
	_inspector_panel.anchor_top = 1.0; _inspector_panel.anchor_bottom = 1.0
	_inspector_panel.offset_left = -496; _inspector_panel.offset_right = -14
	_inspector_panel.offset_top = -302; _inspector_panel.offset_bottom = -126
	_inspector_panel.visible = false
	_inspector_panel.add_theme_stylebox_override("panel", UiTheme.panel_wood(true, Color.WHITE, 16, 12))
	root.add_child(_inspector_panel)

	var insp_v := VBoxContainer.new()
	insp_v.add_theme_constant_override("separation", 8)
	_inspector_panel.add_child(insp_v)

	var insp_top := HBoxContainer.new()
	insp_top.add_theme_constant_override("separation", 12)
	insp_v.add_child(insp_top)

	var insp_portrait_bg := PanelContainer.new()
	insp_portrait_bg.custom_minimum_size = Vector2(68, 74)
	insp_portrait_bg.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE, 6, 6))
	insp_top.add_child(insp_portrait_bg)

	_insp_icon = TextureRect.new()
	_insp_icon.custom_minimum_size = Vector2(54, 60)
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	insp_portrait_bg.add_child(_insp_icon)

	var insp_meta := VBoxContainer.new()
	insp_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_meta.alignment = BoxContainer.ALIGNMENT_CENTER
	insp_meta.add_theme_constant_override("separation", 2)
	insp_top.add_child(insp_meta)

	_insp_title = Label.new()
	UiTheme.style_label(_insp_title, 18, UiTheme.COL_GOLD, true, 3)
	insp_meta.add_child(_insp_title)

	_insp_stats = Label.new()
	UiTheme.style_label(_insp_stats, 13, UiTheme.COL_PARCHMENT, false, 2)
	insp_meta.add_child(_insp_stats)

	_insp_dps = Label.new()
	UiTheme.style_label(_insp_dps, 12, UiTheme.COL_EMERALD, false, 2)
	insp_meta.add_child(_insp_dps)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	insp_v.add_child(btn_row)

	_btn_upgrade = Button.new()
	_btn_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_upgrade.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_btn_upgrade, "emerald", 13)
	_btn_upgrade.pressed.connect(func(): tower_upgrade_pressed.emit())
	btn_row.add_child(_btn_upgrade)

	_btn_merge = Button.new()
	_btn_merge.text = "Birleştir"
	_btn_merge.custom_minimum_size = Vector2(96, 44)
	UiTheme.style_button(_btn_merge, "sapphire", 13)
	_btn_merge.pressed.connect(func(): tower_merge_mode_pressed.emit())
	btn_row.add_child(_btn_merge)

	_btn_target = Button.new()
	_btn_target.custom_minimum_size = Vector2(104, 44)
	UiTheme.style_button(_btn_target, "bronze", 12)
	_btn_target.pressed.connect(func(): tower_target_cycled.emit())
	btn_row.add_child(_btn_target)

	_btn_sell = Button.new()
	_btn_sell.custom_minimum_size = Vector2(86, 44)
	UiTheme.style_button(_btn_sell, "crimson", 13)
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
	_main_menu_overlay.color = Color(0.03, 0.02, 0.02, 0.56)
	root.add_child(_main_menu_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(660, 760)
	card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 36, 28))
	center.add_child(card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 12)
	card.add_child(mv)

	# Heraldic Castle + Hybrid Towers Crest
	var crest_row := HBoxContainer.new()
	crest_row.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_row.add_theme_constant_override("separation", 20)
	mv.add_child(crest_row)
	for path in [
		"res://assets/sprites/hybrids/frost_storm.png",
		"res://assets/sprites/structures/castle_keep.png",
		"res://assets/sprites/hybrids/magma_fissure.png",
	]:
		var ic := TextureRect.new()
		ic.texture = _get_icon(path)
		ic.custom_minimum_size = Vector2(116 if path.contains("castle") else 78, 92 if path.contains("castle") else 84)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_row.add_child(ic)

	# Royal Parchment Title Ribbon
	var title_scroll := PanelContainer.new()
	title_scroll.custom_minimum_size = Vector2(540, 144)
	title_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_scroll.add_theme_stylebox_override("panel", UiTheme.panel_parchment(60, 28))
	mv.add_child(title_scroll)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 0)
	title_scroll.add_child(title_v)

	var title := Label.new()
	title.text = "GRAVEHOLL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(title, 38)
	title_v.add_child(title)

	var sub := Label.new()
	sub.text = "K A L E   S A V U N M A S I"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(sub, 13)
	title_v.add_child(sub)

	_mm_stats_lbl = Label.new()
	_mm_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_mm_stats_lbl, 14, UiTheme.COL_GOLD, false, 2)
	mv.add_child(_mm_stats_lbl)

	# Primary Crimson Wax-Sealed War CTA
	var b_play := Button.new()
	b_play.text = "OYNA  —  BÖLGE SEÇ"
	b_play.custom_minimum_size = Vector2(430, 66)
	b_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(b_play, "crimson", 21, true)
	b_play.pressed.connect(func():
		_audio.play("build", -5.0, 0.05)
		show_campaign_map(true)
	)
	mv.add_child(b_play)

	# Unified Forged Bronze Navigation Grid (ZERO clashing rainbow!)
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 12)
	mv.add_child(row1)

	_mm_skill_btn = Button.new()
	_mm_skill_btn.text = "Yetenek Ağacı (0 ★)"
	_mm_skill_btn.custom_minimum_size = Vector2(209, 48)
	UiTheme.style_button(_mm_skill_btn, "gold", 14)
	_mm_skill_btn.pressed.connect(func(): modals.open_skill_tree())
	row1.add_child(_mm_skill_btn)

	var b_best := Button.new()
	b_best.text = "Düşman Ansiklopedisi"
	b_best.custom_minimum_size = Vector2(209, 48)
	UiTheme.style_button(b_best, "bronze", 14)
	b_best.pressed.connect(func(): modals.open_bestiary())
	row1.add_child(b_best)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	mv.add_child(row2)

	var b_ach := Button.new()
	b_ach.text = "Başarımlar"
	b_ach.custom_minimum_size = Vector2(209, 48)
	UiTheme.style_button(b_ach, "bronze", 14)
	b_ach.pressed.connect(func(): modals.open_achievements())
	row2.add_child(b_ach)

	var b_rec := Button.new()
	b_rec.text = "Hibrit Tarifleri"
	b_rec.custom_minimum_size = Vector2(209, 48)
	UiTheme.style_button(b_rec, "bronze", 14)
	b_rec.pressed.connect(toggle_recipe_book)
	row2.add_child(b_rec)

	var b_upd := Button.new()
	b_upd.text = "Güncellemeleri Denetle"
	b_upd.custom_minimum_size = Vector2(430, 46)
	b_upd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(b_upd, "sapphire", 15)
	b_upd.pressed.connect(func(): modals.open_update_checker(true, false))
	mv.add_child(b_upd)

	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 10)
	mv.add_child(row3)

	var b_help := Button.new()
	b_help.text = "Yardım [H]"
	b_help.custom_minimum_size = Vector2(136, 46)
	UiTheme.style_button(b_help, "stone", 14)
	b_help.pressed.connect(func(): modals.open_help(false))
	row3.add_child(b_help)

	var b_set := Button.new()
	b_set.text = "Ayarlar"
	b_set.custom_minimum_size = Vector2(136, 46)
	UiTheme.style_button(b_set, "stone", 14)
	b_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	row3.add_child(b_set)

	var b_quit := Button.new()
	b_quit.text = "Çıkış"
	b_quit.custom_minimum_size = Vector2(136, 46)
	UiTheme.style_button(b_quit, "crimson", 14)
	b_quit.pressed.connect(func():
		_save.save_data()
		quit_game_pressed.emit()
	)
	row3.add_child(b_quit)

	var ver := Label.new()
	var ver_str := ("v" + _updater.current_version) if _updater != null else "v1.0.3"
	ver.text = "%s • 15 Benzersiz Harita • Evrensel Merge • 6 Sinerji • 28 Düşman" % ver_str
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(ver, 12, UiTheme.COL_PARCHMENT_DIM, false, 2)
	mv.add_child(ver)

func _build_campaign_overlay(root: Control) -> void:
	_campaign_overlay = ColorRect.new()
	_campaign_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_campaign_overlay.color = Color(0.03, 0.02, 0.02, 0.68)
	root.add_child(_campaign_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_campaign_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1520, 800)
	card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 32, 26))
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	cv.add_child(hdr)

	var btn_back := Button.new()
	btn_back.text = "← Ana Menü"
	btn_back.custom_minimum_size = Vector2(134, 46)
	UiTheme.style_button(btn_back, "stone", 14)
	btn_back.pressed.connect(func(): show_main_menu(true))
	hdr.add_child(btn_back)

	var title := Label.new()
	title.text = "BÖLGE & SEVİYE SEÇİMİ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_label(title, 28, UiTheme.COL_GOLD, true, 4)
	hdr.add_child(title)

	_btn_skills = Button.new()
	_btn_skills.custom_minimum_size = Vector2(184, 46)
	UiTheme.style_button(_btn_skills, "gold", 14)
	_btn_skills.pressed.connect(func(): modals.open_skill_tree())
	hdr.add_child(_btn_skills)

	var btn_ach := Button.new()
	btn_ach.text = "Başarımlar"
	btn_ach.custom_minimum_size = Vector2(124, 46)
	UiTheme.style_button(btn_ach, "bronze", 14)
	btn_ach.pressed.connect(func(): modals.open_achievements())
	hdr.add_child(btn_ach)

	var btn_best := Button.new()
	btn_best.text = "Ansiklopedi"
	btn_best.custom_minimum_size = Vector2(124, 46)
	UiTheme.style_button(btn_best, "bronze", 14)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	hdr.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.text = "Yardım"
	btn_help.custom_minimum_size = Vector2(96, 46)
	UiTheme.style_button(btn_help, "stone", 14)
	btn_help.pressed.connect(func(): modals.open_help(false))
	hdr.add_child(btn_help)

	var btn_set := Button.new()
	btn_set.text = "Ayarlar"
	btn_set.custom_minimum_size = Vector2(102, 46)
	UiTheme.style_button(btn_set, "stone", 14)
	btn_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	hdr.add_child(btn_set)

	# Difficulty Selector Row
	var diff_h := HBoxContainer.new()
	diff_h.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_h.add_theme_constant_override("separation", 10)
	cv.add_child(diff_h)

	var dlbl := Label.new()
	dlbl.text = "Zorluk Modu:"
	UiTheme.style_label(dlbl, 15, UiTheme.COL_PARCHMENT_DIM, true, 2)
	diff_h.add_child(dlbl)

	for did in ["normal", "hard", "nightmare"]:
		var dcfg: Dictionary = GameData.DIFFICULTIES[did]
		var db := Button.new()
		var extra := (" (+%d★)" % int(dcfg["bonus_stars"])) if int(dcfg["bonus_stars"]) > 0 else ""
		db.text = "%s (%d Can)%s" % [dcfg["label"], int(dcfg["lives"]), extra]
		db.custom_minimum_size = Vector2(198, 40)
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
		rbtn.custom_minimum_size = Vector2(0, 68)
		var tag := "5 Seviye Açık" if bool(reg["unlocked"]) else "Coming Soon"
		rbtn.text = "Bölge %d: %s\n%s" % [int(reg["index"]), reg["name"], tag]
		rbtn.pressed.connect(func(): _select_region_tab(r_idx))
		tabs_h.add_child(rbtn)
		_region_tabs.append(rbtn)

	_region_header_lbl = Label.new()
	_region_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_region_header_lbl, 20, UiTheme.COL_GOLD, true, 3)
	cv.add_child(_region_header_lbl)

	_levels_row = HBoxContainer.new()
	_levels_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_row.add_theme_constant_override("separation", 12)
	cv.add_child(_levels_row)

	var foot := Label.new()
	foot.text = "Boş Pede Tıkla: Hızlı Çark  •  Kuleyi Sürükle: Taşı / Değiştir / Birleştir  •  [M] Tarifler  •  [B] Düşmanlar  •  [ESC] Ayarlar"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(foot, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
	cv.add_child(foot)

	_select_difficulty("normal")
	_select_region_tab(0)

func _select_difficulty(did: String) -> void:
	_gs.difficulty_id = did
	for k in _diff_buttons.keys():
		var b: Button = _diff_buttons[k]
		if k == did:
			var v := "emerald" if k == "normal" else ("gold" if k == "hard" else "crimson")
			UiTheme.style_button(b, v, 14)
		else:
			UiTheme.style_button(b, "stone", 13)

func _refresh_campaign_header() -> void:
	if _save == null:
		return
	var avail := _save.get_available_stars()
	var tot := _save.get_total_earned_stars()
	if _btn_skills != null:
		_btn_skills.text = "Yetenek Ağacı (%d ★)" % avail
	if _mm_skill_btn != null:
		_mm_skill_btn.text = "Yetenek Ağacı (%d ★)" % avail
	if _mm_stats_lbl != null:
		_mm_stats_lbl.text = "★ Toplam Yıldız: %d  •  Başarım: %d / %d  •  Yenilen Düşman: %d" % [
			tot, _save.unlocked_achievements.size(), SaveManager.ACHIEVEMENTS.size(), _save.total_kills_all_time
		]

func _select_region_tab(r_idx: int) -> void:
	_selected_region_idx = r_idx
	_refresh_campaign_header()
	for i in _region_tabs.size():
		var reg: Dictionary = GameData.REGIONS[i]
		var unlocked: bool = bool(reg["unlocked"])
		if i == r_idx:
			UiTheme.style_button(_region_tabs[i], "gold" if unlocked else "bronze", 14)
		else:
			UiTheme.style_button(_region_tabs[i], "bronze" if unlocked else "stone", 13)

	var active_reg: Dictionary = GameData.REGIONS[r_idx]
	var rcol: Color = active_reg["color"]
	if bool(active_reg["unlocked"]):
		_region_header_lbl.text = "BÖLGE %d: %s  —  %s" % [int(active_reg["index"]), active_reg["name"], active_reg["subtitle"]]
		UiTheme.style_label(_region_header_lbl, 20, UiTheme.COL_GOLD, true, 3)
	else:
		_region_header_lbl.text = "BÖLGE %d: %s  —  COMING SOON" % [int(active_reg["index"]), active_reg["name"]]
		UiTheme.style_label(_region_header_lbl, 20, UiTheme.COL_PARCHMENT_DIM, true, 3)

	for c in _levels_row.get_children():
		c.queue_free()

	var levels: Array = active_reg["levels"]
	for l_idx in levels.size():
		var lcfg: Dictionary = levels[l_idx]
		var is_open: bool = bool(lcfg["unlocked"])
		var lcard := PanelContainer.new()
		lcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lcard.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE if is_open else Color(0.68, 0.66, 0.66, 0.85), 16, 14))
		_levels_row.add_child(lcard)

		var lv := VBoxContainer.new()
		lv.alignment = BoxContainer.ALIGNMENT_CENTER
		lv.add_theme_constant_override("separation", 10)
		lcard.add_child(lv)

		var l_num := Label.new()
		l_num.text = "SEVİYE %s" % lcfg["id"]
		l_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(l_num, 14, rcol.lightened(0.28) if is_open else UiTheme.COL_PARCHMENT_DIM, true, 2)
		lv.add_child(l_num)

		var l_title := Label.new()
		l_title.text = lcfg["name"] if is_open else "COMING SOON"
		l_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(l_title, 19, UiTheme.COL_PARCHMENT if is_open else UiTheme.COL_PARCHMENT_DIM, true, 3)
		lv.add_child(l_title)

		if is_open:
			var stars: int = int(_save.level_stars.get(lcfg["id"], 0)) if _save != null else 0
			var star_lbl := Label.new()
			star_lbl.text = ("★".repeat(stars) + "☆".repeat(3 - stars))
			star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UiTheme.style_label(star_lbl, 22, UiTheme.COL_GOLD, true, 2)
			lv.add_child(star_lbl)

			var info := Label.new()
			info.text = "%d Dalga  •  %dg Altın\nZorluk: x%.2f\n\n%s" % [
				int(lcfg["waves_count"]), int(lcfg["start_gold"]), float(lcfg["hp_mult"]), lcfg["desc"]
			]
			info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UiTheme.style_label(info, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
			lv.add_child(info)

			var play_b := Button.new()
			play_b.text = "OYNA"
			play_b.custom_minimum_size = Vector2(158, 46)
			play_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UiTheme.style_button(play_b, "crimson", 16)
			play_b.pressed.connect(func(): level_selected.emit(r_idx, l_idx))
			lv.add_child(play_b)
		else:
			var lock_desc := Label.new()
			lock_desc.text = "\nYeni harita, yeni düşmanlar\nve bölge bossları yakında\nekleniyor!"
			lock_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UiTheme.style_label(lock_desc, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
			lv.add_child(lock_desc)

			var soon_b := Button.new()
			soon_b.text = "YAKINDA"
			soon_b.disabled = true
			soon_b.custom_minimum_size = Vector2(150, 42)
			soon_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UiTheme.style_button(soon_b, "stone", 14)
			lv.add_child(soon_b)

func _build_recipe_book(root: Control) -> void:
	_recipe_overlay = ColorRect.new()
	_recipe_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recipe_overlay.color = Color(0.03, 0.02, 0.02, 0.78)
	_recipe_overlay.visible = false
	root.add_child(_recipe_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recipe_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1240, 780)
	panel.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 30, 24))
	center.add_child(panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	pv.add_child(hdr_row)

	var grimoire_ic := TextureRect.new()
	grimoire_ic.texture = _get_icon("res://assets/sprites/ui/icon_grimoire.png")
	grimoire_ic.custom_minimum_size = Vector2(44, 44)
	grimoire_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grimoire_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr_row.add_child(grimoire_ic)

	var title := Label.new()
	title.text = "BİRLEŞTİRME & HİBRİT KİTABI"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_label(title, 26, UiTheme.COL_GOLD, true, 4)
	hdr_row.add_child(title)

	_recipe_progress_lbl = Label.new()
	UiTheme.style_label(_recipe_progress_lbl, 17, UiTheme.COL_SAPPHIRE, true, 2)
	hdr_row.add_child(_recipe_progress_lbl)

	var close_btn := Button.new()
	close_btn.text = "Kapat [M]"
	close_btn.custom_minimum_size = Vector2(120, 44)
	UiTheme.style_button(close_btn, "crimson", 14)
	close_btn.pressed.connect(toggle_recipe_book)
	hdr_row.add_child(close_btn)

	var rule_lbl := Label.new()
	rule_lbl.text = "Herhangi iki kuleyi birbirine sürükle: Aynı kule → Üst Seviye (Sv.4 Efsanevi!)  •  8 Özel Hibrit savaşta keşfedildikçe açılır  •  Diğer tüm ikililer Elemental Füzyon oluşturur!  (Shift+Sürükle = Yer Değiştir)"
	rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(rule_lbl, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
	pv.add_child(rule_lbl)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 2
	_recipe_grid.add_theme_constant_override("h_separation", 14)
	_recipe_grid.add_theme_constant_override("v_separation", 10)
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
		var col: Color = hcfg["color"] if unlocked else UiTheme.COL_PARCHMENT_DIM

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(560, 126)
		card.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE if unlocked else Color(0.70, 0.68, 0.70), 12, 8))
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
					UiTheme.style_label(sym, 22, UiTheme.COL_GOLD, true, 2)
					row.add_child(sym)
				else:
					var ic := TextureRect.new()
					ic.texture = _get_icon(pair["sprites"][0])
					ic.custom_minimum_size = Vector2(60 if pair == hcfg else 46, 80 if pair == hcfg else 64)
					ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					row.add_child(ic)
		else:
			var ic_a := TextureRect.new()
			ic_a.texture = _get_icon(a_cfg["sprites"][0])
			ic_a.custom_minimum_size = Vector2(46, 64)
			ic_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic_a)

			var sym_p := Label.new()
			sym_p.text = "+"
			UiTheme.style_label(sym_p, 22, UiTheme.COL_PARCHMENT_DIM, true, 2)
			row.add_child(sym_p)

			var sym_q := Label.new()
			sym_q.text = "?"
			sym_q.custom_minimum_size = Vector2(46, 64)
			sym_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sym_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			UiTheme.style_label(sym_q, 30, UiTheme.COL_SAPPHIRE, true, 2)
			row.add_child(sym_q)

			var sym_a := Label.new()
			sym_a.text = "→"
			UiTheme.style_label(sym_a, 22, UiTheme.COL_PARCHMENT_DIM, true, 2)
			row.add_child(sym_a)

			var ic_h := TextureRect.new()
			ic_h.texture = _get_icon(hcfg["sprites"][0])
			ic_h.modulate = Color(0.06, 0.05, 0.06, 0.94)
			ic_h.custom_minimum_size = Vector2(60, 80)
			ic_h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic_h)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(info_v)

		var hn := Label.new()
		hn.text = ("%s (%s + %s)" % [hcfg["name"], a_cfg["name"], b_cfg["name"]]) if unlocked else "???  —  Keşfedilmedi"
		UiTheme.style_label(hn, 15, col.lightened(0.18) if unlocked else UiTheme.COL_PARCHMENT_DIM, true, 2)
		info_v.add_child(hn)

		var hd := Label.new()
		hd.text = (hcfg["desc"].replace("HİBRİT (", "").split("): ")[-1]) if unlocked else ("İpucu: %s + ??? kulelerini birleştirerek keşfet!" % a_cfg["name"])
		hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(hd, 12, UiTheme.COL_PARCHMENT if unlocked else UiTheme.COL_PARCHMENT_DIM, false, 2)
		info_v.add_child(hd)

func _build_draft_and_end_overlays(root: Control) -> void:
	_draft_overlay = ColorRect.new()
	_draft_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draft_overlay.color = Color(0.03, 0.02, 0.02, 0.76)
	_draft_overlay.visible = false
	root.add_child(_draft_overlay)

	var d_center := CenterContainer.new()
	d_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draft_overlay.add_child(d_center)

	var d_wrap := VBoxContainer.new()
	d_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	d_wrap.add_theme_constant_override("separation", 22)
	d_center.add_child(d_wrap)

	var d_scroll := PanelContainer.new()
	d_scroll.custom_minimum_size = Vector2(760, 116)
	d_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d_scroll.add_theme_stylebox_override("panel", UiTheme.panel_parchment(60, 26))
	d_wrap.add_child(d_scroll)

	var d_hdr := Label.new()
	d_hdr.text = "DALGA TEMİZLENDİ — BİR GÜÇLENDİRME SEÇ"
	d_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(d_hdr, 24)
	d_scroll.add_child(d_hdr)

	_draft_cards_box = HBoxContainer.new()
	_draft_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft_cards_box.add_theme_constant_override("separation", 24)
	_draft_cards_box.custom_minimum_size = Vector2(1060, 390)
	d_wrap.add_child(_draft_cards_box)

	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.03, 0.02, 0.02, 0.78)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var e_center := CenterContainer.new()
	e_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(e_center)

	var e_card := PanelContainer.new()
	e_card.custom_minimum_size = Vector2(720, 440)
	e_card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 36, 28))
	e_center.add_child(e_card)

	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 18)
	e_card.add_child(ev)

	var e_scroll := PanelContainer.new()
	e_scroll.custom_minimum_size = Vector2(560, 116)
	e_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	e_scroll.add_theme_stylebox_override("panel", UiTheme.panel_parchment(56, 26))
	ev.add_child(e_scroll)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(_end_title, 28)
	e_scroll.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_end_stats, 16, UiTheme.COL_PARCHMENT, false, 2)
	ev.add_child(_end_stats)

	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 16)
	ev.add_child(erow)

	var btn_retry := Button.new()
	btn_retry.text = "Tekrar Oyna"
	btn_retry.custom_minimum_size = Vector2(195, 52)
	UiTheme.style_button(btn_retry, "emerald", 17)
	btn_retry.pressed.connect(func(): restart_game_pressed.emit())
	erow.add_child(btn_retry)

	var btn_map := Button.new()
	btn_map.text = "Bölgeler"
	btn_map.custom_minimum_size = Vector2(175, 52)
	UiTheme.style_button(btn_map, "bronze", 17)
	btn_map.pressed.connect(func(): return_to_map_pressed.emit())
	erow.add_child(btn_map)

	var btn_mm := Button.new()
	btn_mm.text = "Ana Menü"
	btn_mm.custom_minimum_size = Vector2(165, 52)
	UiTheme.style_button(btn_mm, "stone", 17)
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
		pill.add_theme_stylebox_override("panel", UiTheme.panel_recessed(Color(0.84, 0.68, 0.30, 0.85), 10, 4))
		_synergy_bar.add_child(pill)
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 6)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(sh)
		var dot := ColorRect.new()
		dot.color = scol
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(dot)
		var lbl := Label.new()
		lbl.text = syn["name"]
		UiTheme.style_label(lbl, 12, UiTheme.COL_PARCHMENT, true, 2)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(lbl)

func _on_gold_changed(gold: int) -> void:
	_lbl_gold.text = "%dg" % gold
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var cost: int = int(GameData.TOWERS[tid]["cost"])
		var lbl: Label = info["cost_lbl"]
		lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if gold >= cost else UiTheme.COL_CRIMSON)

func _on_lives_changed(lives: int, max_lives: int) -> void:
	_lbl_lives.text = "%d/%d" % [lives, max_lives]

func _on_wave_changed(wave_idx: int, total: int, title: String, active: bool) -> void:
	_lbl_wave.text = "DALGA %d / %d" % [wave_idx, total]
	_lbl_wave_title.text = title
	_btn_wave.disabled = active or wave_idx >= total
	_btn_wave.text = "SAVAŞ\nSÜRÜYOR" if active else ("DALGA %d\nBAŞLAT" % (wave_idx + 1))

func _on_trap_cd_changed(trap_id: String, rem: float, _tot: float) -> void:
	if not _trap_buttons.has(trap_id):
		return
	var entry: Dictionary = _trap_buttons[trap_id]
	var btn: Button = entry["btn"]
	var b_lbl: Label = entry["badge"]
	var ic: TextureRect = entry["icon"]
	var cfg: Dictionary = GameData.TRAPS[trap_id]
	if rem > 0.05:
		btn.disabled = true
		ic.modulate = Color(0.45, 0.45, 0.45, 0.85)
		b_lbl.text = "%ds" % int(ceil(rem))
		b_lbl.add_theme_color_override("font_color", UiTheme.COL_CRIMSON)
	else:
		btn.disabled = false
		ic.modulate = Color.WHITE
		b_lbl.text = "[%s]" % cfg["hotkey"]
		b_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)

func set_speed_label(spd: float) -> void:
	_btn_speed.text = "%dx" % int(spd)
	UiTheme.style_button(_btn_speed, "gold" if spd > 1.5 else "stone", 13)

func set_mute_label(muted: bool) -> void:
	_btn_mute.text = "Sessiz" if muted else "Ses"
	UiTheme.style_button(_btn_mute, "crimson" if muted else "stone", 12)

func highlight_build_tower(tower_id: String) -> void:
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var btn: Button = info["btn"]
		var col: Color = info["color"]
		UiTheme.style_slot_button(btn, tid == tower_id, col)

func highlight_trap(trap_id: String) -> void:
	for tid in _trap_buttons.keys():
		var entry: Dictionary = _trap_buttons[tid]
		var btn: Button = entry["btn"]
		var col: Color = GameData.TRAPS[tid]["color"]
		UiTheme.style_slot_button(btn, tid == trap_id, col)

func show_inspector(tower: TowerEntity, has_merge_partner: bool = false, merge_mode_active: bool = false) -> void:
	if tower == null:
		_inspector_panel.visible = false
		return
	var cfg: Dictionary = GameData.TOWERS[tower.tower_id]
	var sprites: Array = cfg["sprites"]
	_insp_icon.texture = _get_icon(sprites[mini(tower.level, sprites.size() - 1)])

	var tier_tag := "Efsanevi Sv.4 ★" if tower.is_legendary_tier() else ("Sv.%d" % (tower.level + 1))
	var hyb_tag := "[Hibrit] " if tower.is_hybrid() else ("[Füzyon] " if tower.is_infused() else "")
	_insp_title.text = "%s%s (%s)" % [hyb_tag, tower.get_display_name(), tier_tag]
	var tcol: Color = UiTheme.COL_GOLD
	if tower.is_hybrid():
		tcol = UiTheme.COL_SAPPHIRE
	elif tower.is_infused():
		tcol = (GameData.INFUSIONS[tower.infused_id]["color"] as Color).lightened(0.18)
	_insp_title.add_theme_color_override("font_color", tcol)

	if tower.tower_id == "rune_tower" and not tower.is_infused():
		var sp_pct := int(round(float(cfg["aura_speed_bonus"][tower.level]) * _gs.rune_aura_mult * 100.0))
		var cr_pct := int(round(float(cfg["aura_crit_bonus"][tower.level]) * _gs.rune_aura_mult * 100.0))
		_insp_stats.text = "Aura Hız: +%d%%  |  Kritik: +%d%%" % [sp_pct, cr_pct]
		_insp_dps.text = "Bağlı Kule: %d  •  Sürükle: Taşı / Birleştir" % tower.rune_links.size()
		_btn_target.visible = false
	else:
		var buff_txt := " (Rün +%d%%)" % int(round(tower.aura_speed_bonus * 100.0)) if tower.aura_speed_bonus > 0.0 else ""
		_insp_stats.text = "Hasar: %d  |  Hız: %.2f/sn%s  |  Menzil: %d" % [
			int(round(tower.get_damage())), tower.get_fire_rate(), buff_txt, int(round(tower.get_range()))
		]
		_insp_dps.text = "Toplam Hasar: %d  |  DPS: %.1f  |  Öldürme: %d" % [
			int(round(tower.total_damage_dealt)), tower.get_dps(), tower.total_kills
		]
		_btn_target.visible = true
		_btn_target.text = tower.get_target_mode_label()

	if tower.can_upgrade():
		var ucost := tower.get_upgrade_cost()
		_btn_upgrade.text = "Geliştir (%dg)" % ucost
		_btn_upgrade.disabled = _gs.gold < ucost
	elif tower.level == 2:
		_btn_upgrade.text = "Merge → Sv.4"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "Maks Sv.4"
		_btn_upgrade.disabled = true

	_btn_merge.disabled = not has_merge_partner
	_btn_merge.text = "Hedef Seç..." if merge_mode_active else "Birleştir"
	_btn_sell.text = "+%dg" % tower.get_sell_value()
	_inspector_panel.visible = true

func announce_wave(wave_num: int, title: String) -> void:
	_wave_banner_lbl.text = "DALGA %d  —  %s" % [wave_num, title.to_upper()]
	_wave_banner.visible = true
	_wave_banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_wave_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.0)
	tw.tween_property(_wave_banner, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): _wave_banner.visible = false)

func _set_battle_hud_visible(vis: bool) -> void:
	_top_bar.visible = vis
	_top_right_bar.visible = vis
	_tactical_tray.visible = vis
	_bottom_dock.visible = vis
	if not vis and _synergy_bar != null:
		_synergy_bar.visible = false

func show_main_menu(vis: bool) -> void:
	_main_menu_overlay.visible = vis
	if vis:
		_refresh_campaign_header()
		_campaign_overlay.visible = false
		_set_battle_hud_visible(false)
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
	_set_battle_hud_visible(not vis)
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
		if is_inside_tree():
			get_tree().paused = false

func show_card_draft(cards: Array) -> void:
	if radial_wheel != null:
		radial_wheel.close_wheel()
	for c in _draft_cards_box.get_children():
		c.queue_free()
	_draft_overlay.visible = true
	if is_inside_tree():
		get_tree().paused = true

	for i in cards.size():
		var card: Dictionary = cards[i]
		var rinfo: Dictionary = GameData.RARITIES[card["rarity"]]
		var rcol: Color = rinfo["color"]

		var card_panel := PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_panel.custom_minimum_size = Vector2(325, 368)
		var frame_tint: Color = Color.WHITE.lerp(rcol, 0.28)
		card_panel.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, frame_tint, 26, 22))
		_draft_cards_box.add_child(card_panel)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 14)
		card_panel.add_child(cv)

		var badge := Label.new()
		badge.text = "✦  %s  ✦" % rinfo["label"]
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(badge, 15, rcol.lightened(0.12), true, 3)
		cv.add_child(badge)

		var title := Label.new()
		title.text = card["title"]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(title, 24, UiTheme.COL_PARCHMENT, true, 3)
		cv.add_child(title)

		var desc := Label.new()
		desc.text = card["desc"]
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(250, 110)
		UiTheme.style_label(desc, 15, UiTheme.COL_PARCHMENT_DIM, false, 2)
		cv.add_child(desc)

		var pick_btn := Button.new()
		pick_btn.text = "Bu Kartı Seç"
		pick_btn.custom_minimum_size = Vector2(204, 48)
		pick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var b_var := "gold" if card["rarity"] == "legendary" else ("sapphire" if card["rarity"] == "rare" else ("emerald" if card["rarity"] == "epic" else "bronze"))
		UiTheme.style_button(pick_btn, b_var, 16)
		pick_btn.pressed.connect(func():
			_draft_overlay.visible = false
			if is_inside_tree():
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
	_end_title.text = "ZAFER! %s TEMİZLENDİ" % _gs.current_level_id if won else "KALE DÜŞTÜ..."
	var mvp_part := ("\nMVP Kule: " + mvp_line) if not mvp_line.is_empty() else ""
	_end_stats.text = "Seviye: %s (%s)%s\nDalga: %d / %d  |  Yenilen Düşman: %d\nElemental Kombo: %d  |  Kart: %d%s" % [
		_gs.current_level_name, GameData.DIFFICULTIES[_gs.difficulty_id]["label"], stars_txt,
		_gs.current_wave, _gs.level_waves_total, _gs.enemies_killed, _gs.combos_triggered, _gs.cards_collected.size(), mvp_part
	]

func _show_tooltip(title: String, body: String, col: Color) -> void:
	_tooltip_title.text = title
	_tooltip_title.add_theme_color_override("font_color", col.lightened(0.24))
	_tooltip_body.text = body
	_tooltip_panel.visible = true

func _hide_tooltip() -> void:
	_tooltip_panel.visible = false
