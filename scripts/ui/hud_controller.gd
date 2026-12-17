class_name HudController
extends CanvasLayer

signal level_selected(region_idx: int, level_idx: int)
signal return_to_map_pressed()
signal return_to_main_menu_pressed()
signal resume_battle_pressed()
signal language_changed()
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

var _root: Control
var radial_wheel: RadialWheel
var modals: ModalsController

# Floating Corner Medieval HUD Clusters
var _top_bar: PanelContainer       # Top-Left War-Crest Plaque
var _top_right_bar: PanelContainer # Top-Right Forged Utility Plaque
var _tactical_tray: PanelContainer # Bottom-Left Carved Oak Spells & Wave Call Tray
var _synergy_bar: HBoxContainer
var _streak_panel: PanelContainer
var _streak_lbl: Label
var _streak_bar: ProgressBar
var _last_streak_count: int = 0
var _last_gold_val: int = -1
var _lbl_lives: Label
var _lbl_gold: Label
var _lbl_wave: Label
var _lbl_wave_title: Label
var _wave_prog_bar: ProgressBar
var _wave_rem_lbl: Label
var _boss_bar_panel: PanelContainer
var _boss_bar_icon: TextureRect
var _boss_bar_name: Label
var _boss_bar_hp: ProgressBar
var _boss_bar_hp_lbl: Label
var _boss_bar_badge: Label
var _boss_intro_panel: PanelContainer
var _boss_intro_title: Label
var _boss_intro_sub: Label
var _boss_intro_tween: Tween = null
var _challenge_banner_panel: PanelContainer
var _challenge_banner_lbl: Label
var _enemy_hover_panel: PanelContainer
var _enemy_hover_title: Label
var _enemy_hover_stats: Label
var _enemy_hover_traits: Label
var _low_hp_vignette: Panel
var _low_hp_pulse_t: float = 0.0
var _btn_wave: Button
var _btn_auto: Button
var _btn_speed: Button
var _btn_mute: Button
var _trap_buttons: Dictionary = {} # tid -> {btn, badge, icon}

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
var _insp_upgrade_preview: Label
var _insp_current_tower: TowerEntity = null
var _sell_confirm_tower: TowerEntity = null
var _sell_confirm_timer: float = 0.0
var _btn_upgrade: Button
var _btn_merge: Button
var _btn_target: Button
var _btn_sell: Button

# Dedicated Title Main Menu + Campaign Overlay + Modals
var _main_menu_overlay: Control
var _mm_stats_lbl: Label
var _mm_skill_btn: Button
var _btn_mm_resume: Button
var _campaign_overlay: Control
var _btn_camp_resume: Button
var _region_tabs: Array[Button] = []
var _diff_buttons: Dictionary = {}
var _btn_skills: Button
var _region_header_lbl: Label
var _levels_row: HBoxContainer
var _selected_region_idx: int = 0
var _can_resume_battle: bool = false

var _draft_overlay: Control
var _draft_cards_box: HBoxContainer
var _recipe_overlay: Control
var _recipe_progress_lbl: Label
var _recipe_grid: GridContainer
var _end_overlay: Control
var _end_card: PanelContainer
var _end_title: Label
var _end_subtitle: Label
var _end_stars_row: HBoxContainer
var _end_stats_grid: GridContainer
var _end_mvp_panel: PanelContainer
var _end_mvp_icon: TextureRect
var _end_mvp_name: Label
var _end_mvp_dmg: Label
var _end_mvp_kills: Label
var _end_top3_box: VBoxContainer
var _wave_banner: PanelContainer
var _wave_banner_lbl: Label

var _last_wave_idx: int = 0
var _last_wave_total: int = 10
var _last_wave_title: String = ""
var _last_wave_active: bool = false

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
	show_main_menu(true, false)

func is_any_modal_open() -> bool:
	return (_recipe_overlay != null and _recipe_overlay.visible) or (_draft_overlay != null and _draft_overlay.visible) or (_end_overlay != null and _end_overlay.visible) or (modals != null and modals.is_any_open())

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
		get_tree().paused = _recipe_overlay.visible or (_draft_overlay != null and _draft_overlay.visible) or (_can_resume_battle and (_campaign_overlay.visible or _main_menu_overlay.visible))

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

func _toggle_language_from_hud() -> void:
	var nxt := "en" if not Loc.is_en() else "tr"
	Loc.set_lang(nxt)
	if _save != null:
		_save.settings["language"] = nxt
		_save.save_data()
	_on_language_toggled()

func _on_language_toggled() -> void:
	var was_main := _main_menu_overlay != null and _main_menu_overlay.visible
	var was_camp := _campaign_overlay != null and _campaign_overlay.visible
	var was_battle := _top_bar != null and _top_bar.visible
	var was_pause := modals != null and modals._pause_overlay != null and modals._pause_overlay.visible
	var was_pause_battle := modals != null and modals._pause_battle_btns != null and modals._pause_battle_btns.visible
	var keep_resume := _can_resume_battle

	# Rebuild HUD controls cleanly in the newly selected language!
	if _root != null:
		_root.queue_free()
	_trap_buttons.clear()
	_tower_buttons.clear()
	_region_tabs.clear()
	_diff_buttons.clear()
	_build_ui()

	_on_gold_changed(_gs.gold)
	_on_lives_changed(_gs.lives, _gs.max_lives)
	_on_wave_changed(_last_wave_idx, _last_wave_total, _last_wave_title, _last_wave_active)
	set_speed_label(_gs.game_speed)
	if _audio != null:
		set_mute_label(_audio.muted)

	if was_main:
		show_main_menu(true, keep_resume)
	elif was_camp:
		show_campaign_map(true, keep_resume)
	elif was_battle:
		_main_menu_overlay.visible = false
		_campaign_overlay.visible = false
		_set_battle_hud_visible(true)
	if was_pause and modals != null:
		modals.toggle_pause_settings(was_pause_battle)
	language_changed.emit()

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.make_root_theme()
	add_child(_root)
	var root := _root

	# Radial Wheel layer (#14) sits cleanly behind HUD plaques
	if radial_wheel == null or not is_instance_valid(radial_wheel):
		radial_wheel = RadialWheel.new()
		radial_wheel.setup(_gs)
		add_child(radial_wheel)
	else:
		radial_wheel.close_wheel()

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
	btn_reg.focus_mode = Control.FOCUS_NONE
	btn_reg.text = Loc.t("HARİTA", "MAP")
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
	_lbl_wave_title.custom_minimum_size = Vector2(185, 0)
	_lbl_wave_title.clip_text = true
	_lbl_wave_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_lbl_wave_title, 11, UiTheme.COL_PARCHMENT_DIM, false, 2)
	wave_box.add_child(_lbl_wave_title)

	# E14: Compact Wave Enemy Progress Bar & Remaining Counter inside Wave Crest
	var wp_row := HBoxContainer.new()
	wp_row.add_theme_constant_override("separation", 6)
	wp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_box.add_child(wp_row)

	_wave_prog_bar = ProgressBar.new()
	_wave_prog_bar.custom_minimum_size = Vector2(118, 7)
	_wave_prog_bar.max_value = 1.0
	_wave_prog_bar.value = 0.0
	_wave_prog_bar.show_percentage = false
	_wave_prog_bar.visible = false
	var wp_bg := StyleBoxFlat.new()
	wp_bg.bg_color = Color(0.10, 0.08, 0.07, 0.90)
	wp_bg.set_corner_radius_all(3)
	var wp_fill := StyleBoxFlat.new()
	wp_fill.bg_color = Color(0.95, 0.34, 0.24, 0.96)
	wp_fill.set_corner_radius_all(3)
	_wave_prog_bar.add_theme_stylebox_override("background", wp_bg)
	_wave_prog_bar.add_theme_stylebox_override("fill", wp_fill)
	wp_row.add_child(_wave_prog_bar)

	_wave_rem_lbl = Label.new()
	_wave_rem_lbl.visible = false
	UiTheme.style_label(_wave_rem_lbl, 11, Color(1.0, 0.80, 0.62), true, 2)
	wp_row.add_child(_wave_rem_lbl)

	# =========================================================================
	# 1B. TOP-RIGHT FLOATING STONE & BRONZE UTILITY PLAQUE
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
	btn_rec.focus_mode = Control.FOCUS_NONE
	btn_rec.text = Loc.t("Tarif [M]", "Recipes [M]")
	btn_rec.custom_minimum_size = Vector2(104, 42)
	UiTheme.style_button(btn_rec, "bronze", 13)
	btn_rec.pressed.connect(toggle_recipe_book)
	tr_h.add_child(btn_rec)

	var btn_best := Button.new()
	btn_best.focus_mode = Control.FOCUS_NONE
	btn_best.text = Loc.t("Düşman [B]", "Bestiary [B]")
	btn_best.custom_minimum_size = Vector2(114, 42)
	UiTheme.style_button(btn_best, "bronze", 13)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	tr_h.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.focus_mode = Control.FOCUS_NONE
	btn_help.text = Loc.t("Yardım [H]", "Help [H]")
	btn_help.custom_minimum_size = Vector2(102, 42)
	UiTheme.style_button(btn_help, "bronze", 13)
	btn_help.pressed.connect(func(): modals.open_help(true))
	tr_h.add_child(btn_help)

	tr_h.add_child(_make_divider())

	_btn_auto = Button.new()
	_btn_auto.focus_mode = Control.FOCUS_NONE
	_btn_auto.text = Loc.t("Oto: A", "Auto: On") if _gs.auto_wave else Loc.t("Oto: K", "Auto: Off")
	_btn_auto.custom_minimum_size = Vector2(84, 42)
	UiTheme.style_button(_btn_auto, "gold" if _gs.auto_wave else "stone", 12)
	_btn_auto.pressed.connect(func():
		var nxt := not _gs.auto_wave
		auto_wave_toggled.emit(nxt)
		_btn_auto.text = Loc.t("Oto: A", "Auto: On") if nxt else Loc.t("Oto: K", "Auto: Off")
		UiTheme.style_button(_btn_auto, "gold" if nxt else "stone", 12)
	)
	tr_h.add_child(_btn_auto)

	_btn_speed = Button.new()
	_btn_speed.focus_mode = Control.FOCUS_NONE
	_btn_speed.text = "1x [F]"
	_btn_speed.custom_minimum_size = Vector2(72, 42)
	UiTheme.style_button(_btn_speed, "stone", 12)
	_btn_speed.pressed.connect(func(): speed_cycled.emit())
	tr_h.add_child(_btn_speed)

	_btn_mute = Button.new()
	_btn_mute.focus_mode = Control.FOCUS_NONE
	_btn_mute.text = Loc.t("Ses", "SFX")
	_btn_mute.custom_minimum_size = Vector2(68, 42)
	UiTheme.style_button(_btn_mute, "stone", 12)
	_btn_mute.pressed.connect(func(): mute_toggled.emit())
	tr_h.add_child(_btn_mute)

	var btn_esc := Button.new()
	btn_esc.focus_mode = Control.FOCUS_NONE
	btn_esc.text = Loc.t("Menü", "Menu")
	btn_esc.custom_minimum_size = Vector2(74, 42)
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

	# Live Kill Streak & Gold Multiplier Pill (Top-Right right under utility plaque!)
	_streak_panel = PanelContainer.new()
	_streak_panel.anchor_left = 1.0; _streak_panel.anchor_right = 1.0
	_streak_panel.anchor_top = 0.0; _streak_panel.anchor_bottom = 0.0
	_streak_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_streak_panel.offset_right = -16; _streak_panel.offset_top = 86
	_streak_panel.custom_minimum_size = Vector2(248, 52)
	_streak_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_panel.visible = false
	_streak_panel.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color(1.0, 0.94, 0.78), 14, 7))
	root.add_child(_streak_panel)

	var st_v := VBoxContainer.new()
	st_v.add_theme_constant_override("separation", 4)
	st_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_panel.add_child(st_v)

	_streak_lbl = Label.new()
	_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_streak_lbl, 15, UiTheme.COL_GOLD, true, 3)
	_streak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_v.add_child(_streak_lbl)

	_streak_bar = ProgressBar.new()
	_streak_bar.custom_minimum_size = Vector2(214, 8)
	_streak_bar.max_value = 1.0
	_streak_bar.value = 1.0
	_streak_bar.show_percentage = false
	_streak_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.10, 0.08, 0.07, 0.92)
	sb_bg.set_corner_radius_all(4)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(1.0, 0.78, 0.16, 0.98)
	sb_fill.set_corner_radius_all(4)
	_streak_bar.add_theme_stylebox_override("background", sb_bg)
	_streak_bar.add_theme_stylebox_override("fill", sb_fill)
	st_v.add_child(_streak_bar)

	# Royal Parchment Scroll Wave Announcement Banner (Top-Center Open Sky!)
	_wave_banner = PanelContainer.new()
	_wave_banner.anchor_left = 0.5; _wave_banner.anchor_right = 0.5
	_wave_banner.offset_left = -310; _wave_banner.offset_right = 310
	_wave_banner.offset_top = 8; _wave_banner.offset_bottom = 114
	_wave_banner.visible = false
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.add_theme_stylebox_override("panel", UiTheme.panel_parchment(64, 24))
	root.add_child(_wave_banner)

	_wave_banner_lbl = Label.new()
	_wave_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_banner_lbl.clip_text = true
	_wave_banner_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_parchment_label(_wave_banner_lbl, 19)
	_wave_banner.add_child(_wave_banner_lbl)

	# E8: Top-Center Boss Health Bar Plaque (visible whenever a Boss is on the battlefield!)
	_boss_bar_panel = PanelContainer.new()
	_boss_bar_panel.anchor_left = 0.5; _boss_bar_panel.anchor_right = 0.5
	_boss_bar_panel.anchor_top = 0.0; _boss_bar_panel.anchor_bottom = 0.0
	_boss_bar_panel.offset_left = -265; _boss_bar_panel.offset_right = 265
	_boss_bar_panel.offset_top = 12; _boss_bar_panel.offset_bottom = 78
	_boss_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_panel.visible = false
	_boss_bar_panel.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color(1.0, 0.78, 0.72), 14, 8))
	root.add_child(_boss_bar_panel)

	var bb_h := HBoxContainer.new()
	bb_h.add_theme_constant_override("separation", 10)
	bb_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bb_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_panel.add_child(bb_h)

	_boss_bar_icon = TextureRect.new()
	_boss_bar_icon.custom_minimum_size = Vector2(44, 44)
	_boss_bar_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_bar_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_bar_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_h.add_child(_boss_bar_icon)

	var bb_v := VBoxContainer.new()
	bb_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb_v.add_theme_constant_override("separation", 4)
	bb_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_h.add_child(bb_v)

	var bb_top := HBoxContainer.new()
	bb_top.add_theme_constant_override("separation", 8)
	bb_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_v.add_child(bb_top)

	_boss_bar_name = Label.new()
	_boss_bar_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_bar_name.clip_text = true
	_boss_bar_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_boss_bar_name, 15, Color(1.0, 0.42, 0.34), true, 3)
	bb_top.add_child(_boss_bar_name)

	_boss_bar_badge = Label.new()
	UiTheme.style_label(_boss_bar_badge, 12, UiTheme.COL_GOLD, true, 2)
	bb_top.add_child(_boss_bar_badge)

	_boss_bar_hp_lbl = Label.new()
	UiTheme.style_label(_boss_bar_hp_lbl, 13, UiTheme.COL_PARCHMENT, true, 2)
	bb_top.add_child(_boss_bar_hp_lbl)

	_boss_bar_hp = ProgressBar.new()
	_boss_bar_hp.custom_minimum_size = Vector2(0, 14)
	_boss_bar_hp.max_value = 100.0
	_boss_bar_hp.value = 100.0
	_boss_bar_hp.show_percentage = false
	_boss_bar_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bhp_bg := StyleBoxFlat.new()
	bhp_bg.bg_color = Color(0.12, 0.04, 0.05, 0.96)
	bhp_bg.set_corner_radius_all(5)
	var bhp_fill := StyleBoxFlat.new()
	bhp_fill.bg_color = Color(0.92, 0.16, 0.16, 0.98)
	bhp_fill.set_corner_radius_all(5)
	_boss_bar_hp.add_theme_stylebox_override("background", bhp_bg)
	_boss_bar_hp.add_theme_stylebox_override("fill", bhp_fill)
	bb_v.add_child(_boss_bar_hp)

	# v1.3.0 Dramatic Boss Entrance Banner (non-blocking top-center flash banner)
	_boss_intro_panel = PanelContainer.new()
	_boss_intro_panel.anchor_left = 0.5; _boss_intro_panel.anchor_right = 0.5
	_boss_intro_panel.anchor_top = 0.0; _boss_intro_panel.anchor_bottom = 0.0
	_boss_intro_panel.offset_left = -330; _boss_intro_panel.offset_right = 330
	_boss_intro_panel.offset_top = 92; _boss_intro_panel.offset_bottom = 176
	_boss_intro_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_panel.visible = false
	_boss_intro_panel.add_theme_stylebox_override("panel", UiTheme.panel_wood(true, Color(1.0, 0.56, 0.48), 22, 10))
	root.add_child(_boss_intro_panel)

	var bi_v := VBoxContainer.new()
	bi_v.alignment = BoxContainer.ALIGNMENT_CENTER
	bi_v.add_theme_constant_override("separation", 3)
	bi_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_panel.add_child(bi_v)

	_boss_intro_title = Label.new()
	_boss_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_title.clip_text = true
	UiTheme.style_label(_boss_intro_title, 22, Color(1.0, 0.36, 0.26), true, 4)
	bi_v.add_child(_boss_intro_title)

	_boss_intro_sub = Label.new()
	_boss_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_sub.clip_text = true
	UiTheme.style_label(_boss_intro_sub, 13, UiTheme.COL_PARCHMENT, false, 2)
	bi_v.add_child(_boss_intro_sub)

	# v1.3.0 Active Challenge Rule Pill (top-left under synergy bar)
	_challenge_banner_panel = PanelContainer.new()
	_challenge_banner_panel.anchor_left = 0.0; _challenge_banner_panel.anchor_right = 0.0
	_challenge_banner_panel.offset_left = 16; _challenge_banner_panel.offset_right = 640
	_challenge_banner_panel.offset_top = 122; _challenge_banner_panel.offset_bottom = 156
	_challenge_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_challenge_banner_panel.visible = false
	_challenge_banner_panel.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color(1.0, 0.62, 0.80), 12, 5))
	root.add_child(_challenge_banner_panel)

	_challenge_banner_lbl = Label.new()
	_challenge_banner_lbl.clip_text = true
	_challenge_banner_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_challenge_banner_lbl, 13, Color(1.0, 0.86, 0.92), true, 2)
	_challenge_banner_panel.add_child(_challenge_banner_lbl)

	# E2: Live Enemy Hover Mini-Card (non-blocking, clamped inside viewport)
	_enemy_hover_panel = PanelContainer.new()
	_enemy_hover_panel.custom_minimum_size = Vector2(230, 0)
	_enemy_hover_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_hover_panel.visible = false
	_enemy_hover_panel.z_index = 45
	_enemy_hover_panel.add_theme_stylebox_override("panel", UiTheme.panel_recessed(Color(0.86, 0.72, 0.36, 0.92), 10, 7))
	root.add_child(_enemy_hover_panel)

	var eh_v := VBoxContainer.new()
	eh_v.add_theme_constant_override("separation", 2)
	eh_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_hover_panel.add_child(eh_v)

	_enemy_hover_title = Label.new()
	UiTheme.style_label(_enemy_hover_title, 14, UiTheme.COL_GOLD, true, 2)
	eh_v.add_child(_enemy_hover_title)

	_enemy_hover_stats = Label.new()
	UiTheme.style_label(_enemy_hover_stats, 12, UiTheme.COL_PARCHMENT, false, 2)
	eh_v.add_child(_enemy_hover_stats)

	_enemy_hover_traits = Label.new()
	UiTheme.style_label(_enemy_hover_traits, 11, Color(0.82, 0.68, 1.0), true, 2)
	eh_v.add_child(_enemy_hover_traits)

	# E10a: Low Castle HP (<= 5) Pulsing Crimson Edge Vignette
	_low_hp_vignette = Panel.new()
	_low_hp_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_vignette.visible = false
	var vig_sb := StyleBoxFlat.new()
	vig_sb.bg_color = Color(0.75, 0.04, 0.04, 0.04)
	vig_sb.border_color = Color(0.95, 0.10, 0.10, 0.58)
	vig_sb.set_border_width_all(22)
	_low_hp_vignette.add_theme_stylebox_override("panel", vig_sb)
	root.add_child(_low_hp_vignette)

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
		tb.focus_mode = Control.FOCUS_NONE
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
		var t_cost: int = int(tcfg.get("cost", 0))
		b_lbl.text = "[%s] %dg" % [tcfg["hotkey"], t_cost] if t_cost > 0 else "[%s]" % tcfg["hotkey"]
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(b_lbl, 11, UiTheme.COL_GOLD, true, 2)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(b_lbl)

		var c: Color = tcfg["color"]
		tb.pressed.connect(func(): trap_selected.emit(tid))
		tb.mouse_entered.connect(func(): _show_tooltip("[%s] %s" % [tcfg["hotkey"], Loc.tr_str(tcfg["name"])], Loc.tr_str(tcfg["desc"]), c))
		tb.mouse_exited.connect(_hide_tooltip)
		tac_h.add_child(tb)
		_trap_buttons[tid] = {"btn": tb, "badge": b_lbl, "icon": ic}

	_btn_wave = Button.new()
	_btn_wave.focus_mode = Control.FOCUS_NONE
	_btn_wave.text = Loc.t("DALGA 1\nBAŞLAT", "START\nWAVE 1")
	_btn_wave.custom_minimum_size = Vector2(146, 84)
	_btn_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_button(_btn_wave, "crimson", 14)
	_btn_wave.pressed.connect(func(): start_wave_pressed.emit())
	tac_h.add_child(_btn_wave)

	# =========================================================================
	# 2B. BOTTOM-RIGHT CARVED OAK & RIVETED GOLD 9-TOWER ARSENAL
	# =========================================================================
	_bottom_dock = PanelContainer.new()
	_bottom_dock.anchor_left = 1.0; _bottom_dock.anchor_right = 1.0
	_bottom_dock.anchor_top = 1.0; _bottom_dock.anchor_bottom = 1.0
	_bottom_dock.offset_left = -1494; _bottom_dock.offset_right = -14
	_bottom_dock.offset_top = -118; _bottom_dock.offset_bottom = -8
	_bottom_dock.add_theme_stylebox_override("panel", UiTheme.panel_wood(true, Color.WHITE, 12, 9))
	root.add_child(_bottom_dock)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 5)
	dock_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_dock.add_child(dock_h)

	for i in GameData.TOWER_ORDER.size():
		var tid: String = GameData.TOWER_ORDER[i]
		var tcfg: Dictionary = GameData.TOWERS[tid]
		var col: Color = tcfg["color"]

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(156, 86)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_slot_button(btn, false, col)

		var inner := HBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 8; inner.offset_right = -8; inner.offset_top = 7; inner.offset_bottom = -7
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 4)
		btn.add_child(inner)

		var icon_rect := TextureRect.new()
		icon_rect.texture = _get_icon(tcfg["sprites"][0])
		icon_rect.custom_minimum_size = Vector2(44, 60)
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
		var disp_nm := Loc.tr_str(tcfg["name"]).replace(" Kulesi", "").replace(" Tower", "")
		l_name.text = disp_nm
		l_name.clip_text = true
		l_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(l_name, 12, UiTheme.COL_PARCHMENT, true, 2)
		l_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(l_name)

		var cost_row := HBoxContainer.new()
		cost_row.add_theme_constant_override("separation", 3)
		cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(cost_row)

		var elem_dot := ColorRect.new()
		elem_dot.color = col
		elem_dot.custom_minimum_size = Vector2(7, 7)
		elem_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elem_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(elem_dot)

		var l_cost := Label.new()
		l_cost.text = "%dg" % int(tcfg["cost"])
		UiTheme.style_label(l_cost, 13, UiTheme.COL_GOLD, true, 2)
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
			var air_txt := Loc.t("Kara + Hava", "Ground + Air") if bool(tcfg["targets_air"]) else (Loc.t("Destek Aurası", "Support Aura") if tid == "rune_tower" else Loc.t("Sadece Kara", "Ground Only"))
			var body := "%s\n%s: %dg  |  %s: %s  |  %s: %d" % [
				Loc.tr_str(tcfg["desc"]),
				Loc.t("Maliyet", "Cost"), int(tcfg["cost"]),
				Loc.t("Hedef", "Target"), air_txt,
				Loc.t("Menzil", "Range"), int(tcfg["range"][0])
			]
			_show_tooltip("[%d] %s" % [i + 1, Loc.tr_str(tcfg["name"])], body, col)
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
	_inspector_panel.offset_left = -560; _inspector_panel.offset_right = -14
	_inspector_panel.offset_top = -336; _inspector_panel.offset_bottom = -126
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
	_insp_title.clip_text = true
	_insp_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_insp_title, 17, UiTheme.COL_GOLD, true, 3)
	insp_meta.add_child(_insp_title)

	_insp_stats = Label.new()
	_insp_stats.clip_text = true
	_insp_stats.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_insp_stats, 13, UiTheme.COL_PARCHMENT, false, 2)
	insp_meta.add_child(_insp_stats)

	_insp_dps = Label.new()
	_insp_dps.clip_text = true
	_insp_dps.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_insp_dps, 12, UiTheme.COL_EMERALD, false, 2)
	insp_meta.add_child(_insp_dps)

	# E13: Before -> After Upgrade Stat Preview Line
	_insp_upgrade_preview = Label.new()
	_insp_upgrade_preview.clip_text = true
	_insp_upgrade_preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_insp_upgrade_preview.visible = false
	UiTheme.style_label(_insp_upgrade_preview, 12, Color(0.56, 0.98, 0.68), true, 2)
	insp_v.add_child(_insp_upgrade_preview)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	insp_v.add_child(btn_row)

	_btn_upgrade = Button.new()
	_btn_upgrade.focus_mode = Control.FOCUS_NONE
	_btn_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_upgrade.custom_minimum_size = Vector2(140, 44)
	UiTheme.style_button(_btn_upgrade, "emerald", 13)
	_btn_upgrade.pressed.connect(func(): tower_upgrade_pressed.emit())
	btn_row.add_child(_btn_upgrade)

	_btn_merge = Button.new()
	_btn_merge.focus_mode = Control.FOCUS_NONE
	_btn_merge.text = Loc.t("Birleştir", "Merge")
	_btn_merge.custom_minimum_size = Vector2(106, 44)
	UiTheme.style_button(_btn_merge, "sapphire", 13)
	_btn_merge.pressed.connect(func(): tower_merge_mode_pressed.emit())
	btn_row.add_child(_btn_merge)

	_btn_target = Button.new()
	_btn_target.focus_mode = Control.FOCUS_NONE
	_btn_target.custom_minimum_size = Vector2(114, 44)
	UiTheme.style_button(_btn_target, "bronze", 12)
	_btn_target.pressed.connect(func(): tower_target_cycled.emit())
	btn_row.add_child(_btn_target)

	_btn_sell = Button.new()
	_btn_sell.focus_mode = Control.FOCUS_NONE
	_btn_sell.custom_minimum_size = Vector2(106, 44)
	UiTheme.style_button(_btn_sell, "crimson", 12)
	_btn_sell.pressed.connect(trigger_sell_shortcut)
	btn_row.add_child(_btn_sell)

	# =========================================================================
	# 4. MAIN MENU, CAMPAIGN MAP, RECIPE BOOK, DRAFT, END SCREEN & MODALS
	# =========================================================================
	_build_main_menu_overlay(root)
	_build_campaign_overlay(root)
	_build_recipe_book(root)
	_build_draft_and_end_overlays(root)

	if modals == null or not is_instance_valid(modals):
		modals = ModalsController.new()
		modals.setup(_save, _audio, _camera, _updater)
		modals.restart_pressed.connect(func(): restart_game_pressed.emit())
		modals.return_to_map_pressed.connect(func(): return_to_map_pressed.emit())
		modals.return_to_main_menu_pressed.connect(func(): return_to_main_menu_pressed.emit())
		modals.quit_game_pressed.connect(func(): quit_game_pressed.emit())
		modals.language_toggled.connect(_on_language_toggled)
		add_child(modals)
	else:
		modals.rebuild_for_language()
		move_child(modals, get_child_count() - 1)

func _build_main_menu_overlay(root: Control) -> void:
	_main_menu_overlay = ColorRect.new()
	_main_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.color = Color(0.03, 0.02, 0.02, 0.56)
	root.add_child(_main_menu_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 790)
	card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 36, 30))
	center.add_child(card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 10)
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
		ic.custom_minimum_size = Vector2(110 if path.contains("castle") else 74, 88 if path.contains("castle") else 78)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_row.add_child(ic)

	# Royal Parchment Title Ribbon
	var title_scroll := PanelContainer.new()
	title_scroll.custom_minimum_size = Vector2(540, 140)
	title_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_scroll.add_theme_stylebox_override("panel", UiTheme.panel_parchment(60, 26))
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
	sub.text = Loc.t("K A L E   S A V U N M A S I", "C A S T L E   D E F E N S E")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(sub, 13)
	title_v.add_child(sub)

	_mm_stats_lbl = Label.new()
	_mm_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_mm_stats_lbl, 14, UiTheme.COL_GOLD, false, 2)
	mv.add_child(_mm_stats_lbl)

	# Resume Active Battle Button (visible ONLY when a battle is paused in background!)
	_btn_mm_resume = Button.new()
	_btn_mm_resume.text = Loc.t("← DEVAM EDEN OYUNA DÖN", "← RESUME ACTIVE BATTLE")
	_btn_mm_resume.custom_minimum_size = Vector2(500, 52)
	_btn_mm_resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_mm_resume.visible = false
	UiTheme.style_button(_btn_mm_resume, "emerald", 17)
	_btn_mm_resume.pressed.connect(func(): resume_battle_pressed.emit())
	mv.add_child(_btn_mm_resume)

	# Primary Crimson Wax-Sealed War CTA
	var b_play := Button.new()
	b_play.text = Loc.t("OYNA  —  BÖLGE SEÇ", "PLAY  —  SELECT REGION")
	b_play.custom_minimum_size = Vector2(500, 62)
	b_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(b_play, "crimson", 20, true)
	b_play.pressed.connect(func():
		_audio.play("build", -5.0, 0.05)
		show_campaign_map(true, _can_resume_battle)
	)
	mv.add_child(b_play)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 12)
	mv.add_child(row1)

	_mm_skill_btn = Button.new()
	_mm_skill_btn.text = Loc.t("Yetenek Ağacı (0 ★)", "Skill Tree (0 ★)")
	_mm_skill_btn.custom_minimum_size = Vector2(244, 46)
	UiTheme.style_button(_mm_skill_btn, "gold", 14)
	_mm_skill_btn.pressed.connect(func(): modals.open_skill_tree())
	row1.add_child(_mm_skill_btn)

	var b_best := Button.new()
	b_best.text = Loc.t("Düşman Ansiklopedisi", "Enemy Bestiary")
	b_best.custom_minimum_size = Vector2(244, 46)
	UiTheme.style_button(b_best, "bronze", 14)
	b_best.pressed.connect(func(): modals.open_bestiary())
	row1.add_child(b_best)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	mv.add_child(row2)

	var b_ach := Button.new()
	b_ach.text = Loc.t("Başarımlar", "Achievements")
	b_ach.custom_minimum_size = Vector2(244, 46)
	UiTheme.style_button(b_ach, "bronze", 14)
	b_ach.pressed.connect(func(): modals.open_achievements())
	row2.add_child(b_ach)

	var b_rec := Button.new()
	b_rec.text = Loc.t("Hibrit Tarifleri", "Hybrid Recipes")
	b_rec.custom_minimum_size = Vector2(244, 46)
	UiTheme.style_button(b_rec, "bronze", 14)
	b_rec.pressed.connect(toggle_recipe_book)
	row2.add_child(b_rec)

	# Language Switch + Updates Row
	var row_util := HBoxContainer.new()
	row_util.alignment = BoxContainer.ALIGNMENT_CENTER
	row_util.add_theme_constant_override("separation", 12)
	mv.add_child(row_util)

	var b_lang := Button.new()
	b_lang.text = Loc.t("Dil: Türkçe (EN)", "Language: English (TR)")
	b_lang.custom_minimum_size = Vector2(244, 44)
	UiTheme.style_button(b_lang, "gold", 13)
	b_lang.pressed.connect(_toggle_language_from_hud)
	row_util.add_child(b_lang)

	var b_upd := Button.new()
	b_upd.text = Loc.t("Güncellemeleri Denetle", "Check Updates")
	b_upd.custom_minimum_size = Vector2(244, 44)
	UiTheme.style_button(b_upd, "sapphire", 13)
	b_upd.pressed.connect(func(): modals.open_update_checker(true, false))
	row_util.add_child(b_upd)

	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 12)
	mv.add_child(row3)

	var b_help := Button.new()
	b_help.text = Loc.t("Yardım [H]", "Help [H]")
	b_help.custom_minimum_size = Vector2(158, 44)
	UiTheme.style_button(b_help, "stone", 14)
	b_help.pressed.connect(func(): modals.open_help(false))
	row3.add_child(b_help)

	var b_set := Button.new()
	b_set.text = Loc.t("Ayarlar", "Settings")
	b_set.custom_minimum_size = Vector2(158, 44)
	UiTheme.style_button(b_set, "stone", 14)
	b_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	row3.add_child(b_set)

	var b_quit := Button.new()
	b_quit.text = Loc.t("Çıkış", "Quit")
	b_quit.custom_minimum_size = Vector2(158, 44)
	UiTheme.style_button(b_quit, "crimson", 14)
	b_quit.pressed.connect(func():
		_save.save_data()
		quit_game_pressed.emit()
	)
	row3.add_child(b_quit)

	var ver := Label.new()
	var ver_str := ("v" + _updater.current_version) if _updater != null else "v1.3.0"
	ver.text = "%s • %s" % [ver_str, Loc.t("20 Harita • 32 Düşman • 8 Hibrit İmza • 6 Meydan Okuma", "20 Maps • 32 Enemies • 8 Hybrid Skills • 6 Challenges")]
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	card.custom_minimum_size = Vector2(1580, 810)
	card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 34, 34))
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	cv.add_child(hdr)

	_btn_camp_resume = Button.new()
	_btn_camp_resume.text = Loc.t("← Oyuna Dön", "← Return to Battle")
	_btn_camp_resume.custom_minimum_size = Vector2(186, 46)
	_btn_camp_resume.visible = false
	UiTheme.style_button(_btn_camp_resume, "emerald", 13)
	_btn_camp_resume.pressed.connect(func(): resume_battle_pressed.emit())
	hdr.add_child(_btn_camp_resume)

	var btn_back := Button.new()
	btn_back.text = Loc.t("← Ana Menü", "← Main Menu")
	btn_back.custom_minimum_size = Vector2(142, 46)
	UiTheme.style_button(btn_back, "stone", 13)
	btn_back.pressed.connect(func(): show_main_menu(true, _can_resume_battle))
	hdr.add_child(btn_back)

	var title := Label.new()
	title.text = Loc.t("BÖLGE & SEVİYE SEÇİMİ", "REGION & LEVEL SELECT")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(title, 22, UiTheme.COL_GOLD, true, 4)
	hdr.add_child(title)

	_btn_skills = Button.new()
	_btn_skills.custom_minimum_size = Vector2(192, 46)
	UiTheme.style_button(_btn_skills, "gold", 13)
	_btn_skills.pressed.connect(func(): modals.open_skill_tree())
	hdr.add_child(_btn_skills)

	var btn_ach := Button.new()
	btn_ach.text = Loc.t("Başarımlar", "Achievements")
	btn_ach.custom_minimum_size = Vector2(138, 46)
	UiTheme.style_button(btn_ach, "bronze", 13)
	btn_ach.pressed.connect(func(): modals.open_achievements())
	hdr.add_child(btn_ach)

	var btn_best := Button.new()
	btn_best.text = Loc.t("Ansiklopedi", "Bestiary")
	btn_best.custom_minimum_size = Vector2(124, 46)
	UiTheme.style_button(btn_best, "bronze", 13)
	btn_best.pressed.connect(func(): modals.open_bestiary())
	hdr.add_child(btn_best)

	var btn_help := Button.new()
	btn_help.text = Loc.t("Yardım", "Help")
	btn_help.custom_minimum_size = Vector2(92, 46)
	UiTheme.style_button(btn_help, "stone", 13)
	btn_help.pressed.connect(func(): modals.open_help(false))
	hdr.add_child(btn_help)

	var btn_set := Button.new()
	btn_set.text = Loc.t("Ayarlar", "Settings")
	btn_set.custom_minimum_size = Vector2(102, 46)
	UiTheme.style_button(btn_set, "stone", 13)
	btn_set.pressed.connect(func(): modals.toggle_pause_settings(false))
	hdr.add_child(btn_set)

	# Difficulty Selector Row
	var diff_h := HBoxContainer.new()
	diff_h.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_h.add_theme_constant_override("separation", 10)
	cv.add_child(diff_h)

	var dlbl := Label.new()
	dlbl.text = Loc.t("Zorluk Modu:", "Difficulty:")
	UiTheme.style_label(dlbl, 15, UiTheme.COL_PARCHMENT_DIM, true, 2)
	diff_h.add_child(dlbl)

	for did in ["normal", "hard", "nightmare"]:
		var dcfg: Dictionary = GameData.DIFFICULTIES[did]
		var db := Button.new()
		var extra := (" (+%d★)" % int(dcfg["bonus_stars"])) if int(dcfg["bonus_stars"]) > 0 else ""
		db.text = "%s (%d %s)%s" % [Loc.tr_str(dcfg["label"]), int(dcfg["lives"]), Loc.t("Can", "HP"), extra]
		db.custom_minimum_size = Vector2(236, 42)
		db.pressed.connect(func(): _select_difficulty(did))
		diff_h.add_child(db)
		_diff_buttons[did] = db

	# 6 Region & Mode Tabs Row
	var tabs_h := HBoxContainer.new()
	tabs_h.add_theme_constant_override("separation", 8)
	cv.add_child(tabs_h)

	_region_tabs.clear()
	for r_idx in GameData.REGIONS.size():
		var reg: Dictionary = GameData.REGIONS[r_idx]
		var rbtn := Button.new()
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.custom_minimum_size = Vector2(0, 66)
		rbtn.clip_text = true
		var is_endless_reg: bool = bool(reg.get("endless_region", false))
		var is_chal_reg: bool = bool(reg.get("challenge_region", false))
		var tag := ""
		var prefix_lbl := ""
		if is_endless_reg:
			tag = Loc.t("∞ 4 Arena", "∞ 4 Arenas")
			prefix_lbl = Loc.t("MOD", "MODE")
		elif is_chal_reg:
			tag = Loc.t("⚡ 6 Görev (+3★)", "⚡ 6 Trials (+3★)")
			prefix_lbl = Loc.t("MOD", "MODE")
		else:
			tag = Loc.t("5 Seviye", "5 Levels") if bool(reg["unlocked"]) else "Soon"
			prefix_lbl = "%s %d" % [Loc.t("Bölge", "Reg"), int(reg["index"])]
		rbtn.text = "%s: %s\n%s" % [prefix_lbl, Loc.tr_str(reg["name"]), tag]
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
	foot.text = Loc.t(
		"Boş Pede Tıkla: Hızlı Çark  •  Kuleyi Sürükle: Taşı / Değiştir / Birleştir  •  [M] Tarifler  •  [B] Düşmanlar  •  [ESC] Geri/Ayarlar",
		"Click Empty Pad: Radial Wheel  •  Drag Tower: Move / Swap / Merge  •  [M] Recipes  •  [B] Bestiary  •  [ESC] Back/Settings"
	)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(foot, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
	cv.add_child(foot)

	_select_difficulty(_gs.difficulty_id)
	_select_region_tab(_selected_region_idx)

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
		_btn_skills.text = "%s (%d ★)" % [Loc.t("Yetenek Ağacı", "Skill Tree"), avail]
	if _mm_skill_btn != null:
		_mm_skill_btn.text = "%s (%d ★)" % [Loc.t("Yetenek Ağacı", "Skill Tree"), avail]
	if _mm_stats_lbl != null:
		_mm_stats_lbl.text = "★ %s: %d  •  %s: %d / %d  •  %s: %d" % [
			Loc.t("Toplam Yıldız", "Total Stars"), tot,
			Loc.t("Başarım", "Achievements"), _save.unlocked_achievements.size(), SaveManager.ACHIEVEMENTS.size(),
			Loc.t("Yenilen Düşman", "Enemies Slain"), _save.total_kills_all_time
		]

func _select_region_tab(r_idx: int) -> void:
	_selected_region_idx = r_idx
	_refresh_campaign_header()
	for i in _region_tabs.size():
		var reg: Dictionary = GameData.REGIONS[i]
		var unlocked: bool = bool(reg["unlocked"])
		if i == r_idx:
			UiTheme.style_button(_region_tabs[i], "gold" if unlocked else "bronze", 12)
		else:
			UiTheme.style_button(_region_tabs[i], "bronze" if unlocked else "stone", 11)

	var active_reg: Dictionary = GameData.REGIONS[r_idx]
	var rcol: Color = active_reg["color"]
	var is_endless_reg: bool = bool(active_reg.get("endless_region", false))
	var is_chal_reg: bool = bool(active_reg.get("challenge_region", false))
	if is_endless_reg:
		_region_header_lbl.text = "∞  %s  —  %s" % [Loc.tr_str(active_reg["name"]), Loc.tr_str(active_reg["subtitle"])]
		UiTheme.style_label(_region_header_lbl, 20, UiTheme.COL_GOLD, true, 3)
	elif is_chal_reg:
		_region_header_lbl.text = "⚡  %s  —  %s" % [Loc.tr_str(active_reg["name"]), Loc.tr_str(active_reg["subtitle"])]
		UiTheme.style_label(_region_header_lbl, 20, Color(1.0, 0.52, 0.74), true, 3)
	elif bool(active_reg["unlocked"]):
		_region_header_lbl.text = "%s %d: %s  —  %s" % [Loc.t("BÖLGE", "REGION"), int(active_reg["index"]), Loc.tr_str(active_reg["name"]), Loc.tr_str(active_reg["subtitle"])]
		UiTheme.style_label(_region_header_lbl, 20, UiTheme.COL_GOLD, true, 3)
	else:
		_region_header_lbl.text = "%s %d: %s  —  COMING SOON" % [Loc.t("BÖLGE", "REGION"), int(active_reg["index"]), Loc.tr_str(active_reg["name"])]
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
		l_num.text = "%s %s" % [Loc.t("SEVİYE", "LEVEL"), lcfg["id"]]
		l_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(l_num, 14, rcol.lightened(0.28) if is_open else UiTheme.COL_PARCHMENT_DIM, true, 2)
		lv.add_child(l_num)

		var l_title := Label.new()
		l_title.text = Loc.tr_str(lcfg["name"]) if is_open else "COMING SOON"
		l_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(l_title, 19, UiTheme.COL_PARCHMENT if is_open else UiTheme.COL_PARCHMENT_DIM, true, 3)
		lv.add_child(l_title)

		if is_open:
			var is_endless_lvl: bool = bool(lcfg.get("endless", false))
			var cid: String = str(lcfg.get("challenge_id", ""))
			var is_chal_lvl: bool = not cid.is_empty()
			if is_endless_lvl:
				var rec_w: int = _save.get_endless_record(int(lcfg.get("endless_slot", 0))) if _save != null else 0
				var rec_lbl := Label.new()
				rec_lbl.text = ("%s: %s %d" % [Loc.t("REKOR", "BEST"), Loc.t("Dalga", "Wave"), rec_w]) if rec_w > 0 else Loc.t("Henüz Rekor Yok", "No Record Yet")
				rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				UiTheme.style_label(rec_lbl, 16, UiTheme.COL_GOLD if rec_w > 0 else UiTheme.COL_PARCHMENT_DIM, true, 2)
				lv.add_child(rec_lbl)
			elif is_chal_lvl:
				var cleared := _save != null and _save.is_challenge_completed(cid)
				var c_badge := Label.new()
				c_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				c_badge.text = Loc.t("★ TAMAMLANDI (+3★)", "★ CLEARED (+3★)") if cleared else Loc.t("⚡ ÖDÜL: +3 BONUS ★", "⚡ REWARD: +3 BONUS ★")
				UiTheme.style_label(c_badge, 14, UiTheme.COL_EMERALD if cleared else UiTheme.COL_GOLD, true, 2)
				lv.add_child(c_badge)
			else:
				var stars: int = int(_save.level_stars.get(lcfg["id"], 0)) if _save != null else 0
				var star_lbl := Label.new()
				star_lbl.text = ("★".repeat(stars) + "☆".repeat(3 - stars))
				star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				UiTheme.style_label(star_lbl, 22, UiTheme.COL_GOLD, true, 2)
				lv.add_child(star_lbl)

				# E12: Gleaming Hard / Nightmare Completion Skull Badge!
				var best_d: String = str(_save.level_best_diff.get(lcfg["id"], "")) if _save != null else ""
				if best_d == "nightmare" or best_d == "hard":
					var d_badge := Label.new()
					d_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					d_badge.text = Loc.t("☠ KÂBUS FATİHİ", "☠ NIGHTMARE CLEAR") if best_d == "nightmare" else Loc.t("☠ ZOR TAMAMLANDI", "☠ HARD CLEAR")
					UiTheme.style_label(d_badge, 12, Color(1.0, 0.84, 0.24) if best_d == "nightmare" else Color(0.82, 0.88, 0.96), true, 2)
					lv.add_child(d_badge)

			var info := Label.new()
			var w_str := "∞ %s" % Loc.t("Dalga", "Waves") if is_endless_lvl else ("%d %s" % [int(lcfg["waves_count"]), Loc.t("Dalga", "Waves")])
			info.text = "%s  •  %dg %s\n%s: x%.2f\n\n%s" % [
				w_str,
				int(lcfg["start_gold"]), Loc.t("Altın", "Gold"),
				Loc.t("Zorluk", "Scale"), float(lcfg["hp_mult"]),
				lcfg["desc"] if not Loc.is_en() else str(lcfg.get("rule_short", ""))
			]
			info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UiTheme.style_label(info, 12 if is_chal_lvl else 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
			lv.add_child(info)

			var play_b := Button.new()
			play_b.text = Loc.t("SONSUZ OYNA", "PLAY ENDLESS") if is_endless_lvl else (Loc.t("BAŞLAT", "START TRIAL") if is_chal_lvl else Loc.t("OYNA", "PLAY"))
			play_b.custom_minimum_size = Vector2(150 if is_chal_lvl else 168, 44)
			play_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UiTheme.style_button(play_b, "gold" if is_endless_lvl else ("emerald" if is_chal_lvl else "crimson"), 14 if is_chal_lvl else 15)
			play_b.pressed.connect(func(): level_selected.emit(r_idx, l_idx))
			lv.add_child(play_b)
		else:
			var lock_desc := Label.new()
			lock_desc.text = Loc.t("\nYeni harita, yeni düşmanlar\nve bölge bossları yakında\nekleniyor!", "\nNew maps, new enemies\nand region bosses\ncoming soon!")
			lock_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UiTheme.style_label(lock_desc, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
			lv.add_child(lock_desc)

			var soon_b := Button.new()
			soon_b.text = Loc.t("YAKINDA", "SOON")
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
	panel.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 34, 30))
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
	title.text = Loc.t("BİRLEŞTİRME & HİBRİT KİTABI", "MERGE & HYBRID RECIPE BOOK")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_label(title, 26, UiTheme.COL_GOLD, true, 4)
	hdr_row.add_child(title)

	_recipe_progress_lbl = Label.new()
	UiTheme.style_label(_recipe_progress_lbl, 17, UiTheme.COL_SAPPHIRE, true, 2)
	hdr_row.add_child(_recipe_progress_lbl)

	var close_btn := Button.new()
	close_btn.text = Loc.t("Kapat [M]", "Close [M]")
	close_btn.custom_minimum_size = Vector2(120, 44)
	UiTheme.style_button(close_btn, "crimson", 14)
	close_btn.pressed.connect(toggle_recipe_book)
	hdr_row.add_child(close_btn)

	var rule_lbl := Label.new()
	rule_lbl.text = Loc.t(
		"Herhangi iki kuleyi birbirine sürükle: Aynı kule → Üst Seviye (Sv.4 Efsanevi!)  •  8 Özel Hibrit savaşta keşfedildikçe açılır  •  Diğer tüm ikililer Elemental Füzyon oluşturur!  (Shift+Sürükle = Yer Değiştir)",
		"Drag any two towers together: Same Tower → Tier Up (Lv.4 Legendary!)  •  8 Signature Hybrids unlock as you discover them  •  All other pairs create Elemental Fusions!  (Shift+Drag = Swap)"
	)
	rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(rule_lbl, 13, UiTheme.COL_PARCHMENT_DIM, false, 2)
	pv.add_child(rule_lbl)

	# E15: Elemental Combos Quick-Reference Strip inside Recipe Book!
	var combo_box := HBoxContainer.new()
	combo_box.add_theme_constant_override("separation", 10)
	pv.add_child(combo_box)
	var combo_defs := [
		{"t": Loc.t("❄ + 💥 BUZ KIRILMASI (+%60)", "❄ + 💥 SHATTER (+60%)"), "s": Loc.t("Buz yavaşlatması + Sismik / Mancınık", "Ice Slow + Seismic / Catapult"), "c": Color(0.50, 0.94, 1.0)},
		{"t": Loc.t("☣ + 🔥 ASİT PATLAMASI (+%55)", "☣ + 🔥 MELTDOWN (+55%)"), "s": Loc.t("Asit zırh kırıcı + Ateş Kulesi", "Acid Vuln + Fire Tower"), "c": Color(0.76, 1.0, 0.30)},
		{"t": Loc.t("❄ + ⚡ SÜPER İLETKEN (+%45)", "❄ + ⚡ OVERLOAD (+45%)"), "s": Loc.t("Buz yavaşlatması + Şimşek (+0.45s Sersem)", "Ice Slow + Lightning (+0.45s Stun)"), "c": Color(0.72, 0.86, 1.0)},
	]
	for cd in combo_defs:
		var cp := PanelContainer.new()
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.add_theme_stylebox_override("panel", UiTheme.panel_recessed(cd["c"], 10, 6))
		combo_box.add_child(cp)
		var cv2 := VBoxContainer.new()
		cv2.add_theme_constant_override("separation", 1)
		cp.add_child(cv2)
		var cl1 := Label.new()
		cl1.text = cd["t"]
		cl1.clip_text = true
		cl1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(cl1, 13, cd["c"], true, 2)
		cv2.add_child(cl1)
		var cl2 := Label.new()
		cl2.text = cd["s"]
		cl2.clip_text = true
		cl2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(cl2, 11, UiTheme.COL_PARCHMENT_DIM, false, 2)
		cv2.add_child(cl2)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 2
	_recipe_grid.add_theme_constant_override("h_separation", 14)
	_recipe_grid.add_theme_constant_override("v_separation", 8)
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
		_recipe_progress_lbl.text = "%s: %d / %d   " % [Loc.t("Keşfedilen", "Discovered"), disc_count, GameData.HYBRID_ORDER.size()]

	for hid in GameData.HYBRID_ORDER:
		var unlocked: bool = (_save != null and _save.is_hybrid_discovered(hid))
		var hcfg: Dictionary = GameData.TOWERS[hid]
		var rec: Array = hcfg["recipe"]
		var a_cfg: Dictionary = GameData.TOWERS[rec[0]]
		var b_cfg: Dictionary = GameData.TOWERS[rec[1]]
		var col: Color = hcfg["color"] if unlocked else UiTheme.COL_PARCHMENT_DIM

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(560, 110)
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
		hn.text = ("%s (%s + %s)" % [Loc.tr_str(hcfg["name"]), Loc.tr_str(a_cfg["name"]), Loc.tr_str(b_cfg["name"])]) if unlocked else Loc.t("???  —  Keşfedilmedi", "???  —  Undiscovered")
		hn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(hn, 14, col.lightened(0.18) if unlocked else UiTheme.COL_PARCHMENT_DIM, true, 2)
		info_v.add_child(hn)

		var hd := Label.new()
		hd.text = (Loc.tr_str(hcfg["role"]) if Loc.is_en() else hcfg["desc"].replace("HİBRİT (", "").split("): ")[-1]) if unlocked else (Loc.t("İpucu: %s + ??? kulelerini birleştirerek keşfet!", "Hint: Merge %s + ??? to discover this hybrid!") % Loc.tr_str(a_cfg["name"]))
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
	d_hdr.text = Loc.t("DALGA TEMİZLENDİ — BİR GÜÇLENDİRME SEÇ", "WAVE CLEARED — CHOOSE AN UPGRADE")
	d_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_parchment_label(d_hdr, 22)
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

	_end_card = PanelContainer.new()
	_end_card.custom_minimum_size = Vector2(860, 680)
	_end_card.add_theme_stylebox_override("panel", UiTheme.panel_wood(false, Color.WHITE, 36, 30))
	e_center.add_child(_end_card)

	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 12)
	_end_card.add_child(ev)

	var e_scroll := PanelContainer.new()
	e_scroll.custom_minimum_size = Vector2(680, 108)
	e_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	e_scroll.add_theme_stylebox_override("panel", UiTheme.panel_parchment(62, 22))
	ev.add_child(e_scroll)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_title.clip_text = true
	_end_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_parchment_label(_end_title, 25)
	e_scroll.add_child(_end_title)

	_end_subtitle = Label.new()
	_end_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_end_subtitle, 15, UiTheme.COL_PARCHMENT_DIM, true, 2)
	ev.add_child(_end_subtitle)

	_end_stars_row = HBoxContainer.new()
	_end_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_stars_row.add_theme_constant_override("separation", 14)
	_end_stars_row.custom_minimum_size = Vector2(0, 56)
	ev.add_child(_end_stars_row)

	# 3x2 Icon-Rich Carved Stone Stat Cards Grid
	_end_stats_grid = GridContainer.new()
	_end_stats_grid.columns = 3
	_end_stats_grid.add_theme_constant_override("h_separation", 12)
	_end_stats_grid.add_theme_constant_override("v_separation", 10)
	_end_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev.add_child(_end_stats_grid)

	# Featured Gilded MVP Tower Showcase Plaque (Actual Tower Art + Animated Stats!)
	_end_mvp_panel = PanelContainer.new()
	_end_mvp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_mvp_panel.custom_minimum_size = Vector2(0, 118)
	_end_mvp_panel.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color(1.06, 0.99, 0.86), 18, 12))
	ev.add_child(_end_mvp_panel)

	var mvp_h := HBoxContainer.new()
	mvp_h.alignment = BoxContainer.ALIGNMENT_CENTER
	mvp_h.add_theme_constant_override("separation", 18)
	_end_mvp_panel.add_child(mvp_h)

	var mvp_frame := PanelContainer.new()
	mvp_frame.custom_minimum_size = Vector2(88, 94)
	mvp_frame.add_theme_stylebox_override("panel", UiTheme.panel_recessed(Color(0.98, 0.82, 0.30, 0.95), 6, 6))
	mvp_h.add_child(mvp_frame)

	_end_mvp_icon = TextureRect.new()
	_end_mvp_icon.custom_minimum_size = Vector2(72, 78)
	_end_mvp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_mvp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mvp_frame.add_child(_end_mvp_icon)

	var mvp_v := VBoxContainer.new()
	mvp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvp_v.alignment = BoxContainer.ALIGNMENT_CENTER
	mvp_v.add_theme_constant_override("separation", 6)
	mvp_h.add_child(mvp_v)

	var mvp_tag := Label.new()
	mvp_tag.text = Loc.t("★  SAVAŞIN MVP KULESİ  ★", "★  MVP TOWER OF THE BATTLE  ★")
	UiTheme.style_label(mvp_tag, 12, UiTheme.COL_GOLD, true, 2)
	mvp_v.add_child(mvp_tag)

	_end_mvp_name = Label.new()
	_end_mvp_name.clip_text = true
	_end_mvp_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.style_label(_end_mvp_name, 20, UiTheme.COL_PARCHMENT, true, 3)
	mvp_v.add_child(_end_mvp_name)

	var mvp_pills := HBoxContainer.new()
	mvp_pills.add_theme_constant_override("separation", 18)
	mvp_v.add_child(mvp_pills)

	var dmg_h := HBoxContainer.new()
	dmg_h.add_theme_constant_override("separation", 6)
	mvp_pills.add_child(dmg_h)
	var dmg_ic := TextureRect.new()
	dmg_ic.texture = _get_icon("res://assets/sprites/ui/icon_trap_spikes.png")
	dmg_ic.custom_minimum_size = Vector2(22, 22)
	dmg_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dmg_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dmg_h.add_child(dmg_ic)
	_end_mvp_dmg = Label.new()
	UiTheme.style_label(_end_mvp_dmg, 15, Color(1.0, 0.72, 0.36), true, 2)
	dmg_h.add_child(_end_mvp_dmg)

	var kill_h := HBoxContainer.new()
	kill_h.add_theme_constant_override("separation", 6)
	mvp_pills.add_child(kill_h)
	var kill_ic := TextureRect.new()
	kill_ic.texture = _get_icon("res://assets/sprites/ui/icon_early_skull.png")
	kill_ic.custom_minimum_size = Vector2(22, 22)
	kill_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kill_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kill_h.add_child(kill_ic)
	_end_mvp_kills = Label.new()
	UiTheme.style_label(_end_mvp_kills, 15, UiTheme.COL_EMERALD, true, 2)
	kill_h.add_child(_end_mvp_kills)

	# E11: Top-3 Tower Damage Breakdown Bars right below MVP plaque!
	_end_top3_box = VBoxContainer.new()
	_end_top3_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_top3_box.add_theme_constant_override("separation", 4)
	ev.add_child(_end_top3_box)

	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 16)
	ev.add_child(erow)

	var btn_retry := Button.new()
	btn_retry.text = Loc.t("Tekrar Oyna", "Play Again")
	btn_retry.custom_minimum_size = Vector2(204, 52)
	UiTheme.style_button(btn_retry, "emerald", 17)
	btn_retry.pressed.connect(func():
		_end_overlay.visible = false
		restart_game_pressed.emit()
	)
	erow.add_child(btn_retry)

	var btn_map := Button.new()
	btn_map.text = Loc.t("Bölgeler", "Regions")
	btn_map.custom_minimum_size = Vector2(186, 52)
	UiTheme.style_button(btn_map, "bronze", 17)
	btn_map.pressed.connect(func(): return_to_map_pressed.emit())
	erow.add_child(btn_map)

	var btn_mm := Button.new()
	btn_mm.text = Loc.t("Ana Menü", "Main Menu")
	btn_mm.custom_minimum_size = Vector2(186, 52)
	UiTheme.style_button(btn_mm, "stone", 17)
	btn_mm.pressed.connect(func(): return_to_main_menu_pressed.emit())
	erow.add_child(btn_mm)

func _connect_state_signals() -> void:
	_gs.gold_changed.connect(_on_gold_changed)
	_gs.lives_changed.connect(_on_lives_changed)
	_gs.wave_changed.connect(_on_wave_changed)
	_gs.synergies_changed.connect(_on_synergies_changed)
	_gs.streak_changed.connect(_on_streak_changed)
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
		lbl.text = Loc.tr_str(syn["name"])
		UiTheme.style_label(lbl, 12, UiTheme.COL_PARCHMENT, true, 2)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(lbl)

func _on_streak_changed(count: int, bonus_pct: int, timer_ratio: float) -> void:
	if _streak_panel == null or not is_instance_valid(_streak_panel):
		return
	if count < 3 or _gs.is_in_menu or _top_bar == null or not _top_bar.visible:
		_streak_panel.visible = false
		_last_streak_count = count
		return
	_streak_panel.visible = true
	var bonus_str := ("  •  +%d%% %s" % [bonus_pct, Loc.t("ALTIN", "GOLD")]) if bonus_pct > 0 else ""
	_streak_lbl.text = "★ %dx %s%s" % [count, Loc.t("SERİ", "STREAK"), bonus_str]
	var col := Color(1.0, 0.86, 0.28)
	if count >= 35: col = Color(1.0, 0.42, 0.18)
	elif count >= 20: col = Color(1.0, 0.62, 0.16)
	elif count >= 10: col = Color(1.0, 0.78, 0.20)
	_streak_lbl.add_theme_color_override("font_color", col)
	_streak_bar.value = clampf(timer_ratio, 0.0, 1.0)
	var fill_sb := _streak_bar.get_theme_stylebox("fill")
	if fill_sb is StyleBoxFlat:
		(fill_sb as StyleBoxFlat).bg_color = col
	if count > _last_streak_count:
		_streak_panel.pivot_offset = _streak_panel.size * 0.5
		_streak_panel.scale = Vector2(1.16, 1.16) if count in [5, 10, 20, 35, 50] else Vector2(1.06, 1.06)
		var tw := create_tween()
		tw.tween_property(_streak_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_last_streak_count = count

func _on_gold_changed(gold: int) -> void:
	_lbl_gold.text = "%dg" % gold
	if _last_gold_val >= 0 and (gold - _last_gold_val) >= 25 and _lbl_gold.visible:
		_lbl_gold.pivot_offset = _lbl_gold.size * 0.5
		_lbl_gold.scale = Vector2(1.26, 1.26)
		var tw := create_tween()
		tw.tween_property(_lbl_gold, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_last_gold_val = gold
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var cost: int = int(GameData.TOWERS[tid]["cost"])
		var lbl: Label = info["cost_lbl"]
		lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if gold >= cost else UiTheme.COL_CRIMSON)
	for tid in _trap_buttons.keys():
		if _gs.is_trap_ready(tid):
			var entry: Dictionary = _trap_buttons[tid]
			var b_lbl: Label = entry["badge"]
			var t_cost: int = int(GameData.TRAPS[tid].get("cost", 0))
			b_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if gold >= t_cost else UiTheme.COL_CRIMSON)

func _on_lives_changed(lives: int, max_lives: int) -> void:
	_lbl_lives.text = "%d/%d" % [lives, max_lives]

func _on_wave_changed(wave_idx: int, total: int, title: String, active: bool) -> void:
	_last_wave_idx = wave_idx
	_last_wave_total = total
	_last_wave_title = title
	_last_wave_active = active
	_lbl_wave.text = ("%s %d (∞)" % [Loc.t("DALGA", "WAVE"), wave_idx]) if (_gs != null and _gs.is_endless) else ("%s %d / %d" % [Loc.t("DALGA", "WAVE"), wave_idx, total])
	_lbl_wave_title.text = Loc.tr_str(title)
	_btn_wave.disabled = active or (not (_gs != null and _gs.is_endless) and wave_idx >= total)
	_btn_wave.text = Loc.t("SAVAŞ\nSÜRÜYOR", "BATTLE\nACTIVE") if active else (Loc.t("DALGA %d\nBAŞLAT", "START\nWAVE %d") % (wave_idx + 1))
	if _bottom_dock != null:
		_bottom_dock.modulate = Color(0.68, 0.65, 0.62) if active else Color.WHITE
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var btn: Button = info["btn"]
		var allowed := _gs == null or _gs.is_tower_allowed(tid)
		btn.disabled = active or (not allowed)
		btn.modulate = Color(0.45, 0.42, 0.44, 0.65) if not allowed else Color.WHITE

func refresh_challenge_ui(tower_count: int = 0) -> void:
	if _gs == null:
		return
	for tid in _tower_buttons.keys():
		var info: Dictionary = _tower_buttons[tid]
		var btn: Button = info["btn"]
		var allowed := _gs.is_tower_allowed(tid)
		btn.disabled = _gs.wave_active or (not allowed)
		btn.modulate = Color(0.45, 0.42, 0.44, 0.65) if not allowed else Color.WHITE
	if _challenge_banner_panel != null:
		var has_chal := (not _gs.is_in_menu) and (not _gs.active_challenge_id.is_empty())
		_challenge_banner_panel.visible = has_chal
		if has_chal:
			var extra := ("  •  %s: %d/%d" % [Loc.t("KULE", "TOWERS"), tower_count, _gs.max_towers]) if _gs.max_towers > 0 else ""
			_challenge_banner_lbl.text = "⚡ %s%s" % [_gs.challenge_rule_short, extra]

func show_boss_entrance_banner(boss_name: String, subtitle: String) -> void:
	if _boss_intro_panel == null:
		return
	if _boss_intro_tween != null and _boss_intro_tween.is_valid():
		_boss_intro_tween.kill()
	_boss_intro_title.text = "☠  %s  ☠" % Loc.tr_str(boss_name).to_upper()
	_boss_intro_sub.text = subtitle
	_boss_intro_panel.visible = true
	_boss_intro_panel.modulate.a = 0.0
	_boss_intro_tween = create_tween()
	_boss_intro_tween.tween_property(_boss_intro_panel, "modulate:a", 1.0, 0.25)
	_boss_intro_tween.tween_interval(2.4)
	_boss_intro_tween.tween_property(_boss_intro_panel, "modulate:a", 0.0, 0.45)
	_boss_intro_tween.tween_callback(func(): _boss_intro_panel.visible = false)

func update_wave_countdown(next_wave: int, rem_sec: float, early_bonus: int) -> void:
	if _btn_wave == null or _btn_wave.disabled:
		return
	var sec := maxi(1, int(ceil(rem_sec)))
	if early_bonus > 0:
		_btn_wave.text = "%s %d\n%ds (+%dg)" % [Loc.t("DALGA", "WAVE"), next_wave, sec, early_bonus]
	else:
		_btn_wave.text = "%s %d\n%ds" % [Loc.t("DALGA", "WAVE"), next_wave, sec]

func _on_trap_cd_changed(trap_id: String, rem: float, _tot: float) -> void:
	if not _trap_buttons.has(trap_id):
		return
	var entry: Dictionary = _trap_buttons[trap_id]
	var btn: Button = entry["btn"]
	var b_lbl: Label = entry["badge"]
	var ic: TextureRect = entry["icon"]
	var cfg: Dictionary = GameData.TRAPS[trap_id]
	var t_cost: int = int(cfg.get("cost", 0))
	if rem > 0.05:
		btn.disabled = true
		ic.modulate = Color(0.45, 0.45, 0.45, 0.85)
		b_lbl.text = "%ds" % int(ceil(rem))
		b_lbl.add_theme_color_override("font_color", UiTheme.COL_CRIMSON)
	else:
		btn.disabled = false
		ic.modulate = Color.WHITE
		b_lbl.text = "[%s] %dg" % [cfg["hotkey"], t_cost] if t_cost > 0 else "[%s]" % cfg["hotkey"]
		b_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if _gs.gold >= t_cost else UiTheme.COL_CRIMSON)

func set_speed_label(spd: float) -> void:
	_btn_speed.text = "%dx [F]" % int(spd)
	UiTheme.style_button(_btn_speed, "gold" if spd > 1.5 else "stone", 12)

func set_mute_label(muted: bool) -> void:
	_btn_mute.text = Loc.t("Sessiz", "Muted") if muted else Loc.t("Ses", "SFX")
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

func _process(delta: float) -> void:
	# E3: Expire high-tier sell confirmation after 3.5s
	if _sell_confirm_timer > 0.0:
		_sell_confirm_timer = maxf(0.0, _sell_confirm_timer - delta)
		if _sell_confirm_timer <= 0.0:
			_sell_confirm_tower = null
			if _insp_current_tower != null and is_instance_valid(_insp_current_tower) and _inspector_panel.visible:
				_btn_sell.text = "+%dg" % _insp_current_tower.get_sell_value()
				UiTheme.style_button(_btn_sell, "crimson", 12)

	# E10a: Smooth Low Castle HP (<= 5) pulsing red edge vignette
	if _low_hp_vignette != null and _gs != null:
		var danger := (not _gs.is_in_menu) and (not _gs.is_game_over) and _gs.lives > 0 and _gs.lives <= 5
		_low_hp_vignette.visible = danger
		if danger:
			var reduce_f := (_camera != null and _camera.reduce_flash)
			if reduce_f:
				_low_hp_vignette.modulate.a = 0.42
			else:
				_low_hp_pulse_t += delta * 4.5
				_low_hp_vignette.modulate.a = 0.35 + 0.50 * (0.5 + 0.5 * sin(_low_hp_pulse_t))

func update_wave_progress(remaining: int, total: int) -> void:
	# E14: Live Remaining Enemies Counter + Wave Progress Bar
	if _wave_prog_bar == null or _wave_rem_lbl == null:
		return
	var active := _gs != null and _gs.wave_active and total > 0
	_wave_prog_bar.visible = active
	_wave_rem_lbl.visible = active
	if active:
		var done := clampi(total - remaining, 0, total)
		_wave_prog_bar.value = float(done) / float(maxi(1, total))
		_wave_rem_lbl.text = "%s: %d/%d" % [Loc.t("Kalan", "Left"), maxi(0, remaining), total]

func update_boss_bar(boss: EnemyEntity) -> void:
	# E8: Top-HUD Boss Health & Enrage Bar
	if _boss_bar_panel == null:
		return
	if boss == null or not is_instance_valid(boss) or boss.is_dead:
		_boss_bar_panel.visible = false
		return
	var ec: Dictionary = GameData.ENEMIES.get(boss.enemy_id, {})
	_boss_bar_panel.visible = true
	_boss_bar_icon.texture = _get_icon(str(ec.get("sprite", "res://assets/sprites/ui/icon_early_skull.png")))
	_boss_bar_name.text = "☠ %s" % Loc.tr_str(str(ec.get("name", "BOSS")))
	if boss.phylactery_timer > 0.0:
		_boss_bar_badge.text = Loc.t("🛡 FİLAKTERİ KALKANI!", "🛡 PHYLACTERY!")
	elif boss.boss_skill == "lich_phylactery" and boss._lich_phase >= 3:
		_boss_bar_badge.text = Loc.t("☠ FAZ 3: ÖLÜM FIRTINASI", "☠ PHASE 3: DEATH STORM")
	else:
		_boss_bar_badge.text = Loc.t("🔥 ÖFKELİ!", "🔥 ENRAGED!") if boss.is_enraged else Loc.t("BOSS", "BOSS")
	var pct := clampf(boss.hp / maxf(1.0, boss.max_hp) * 100.0, 0.0, 100.0)
	_boss_bar_hp.value = pct
	_boss_bar_hp_lbl.text = "%d / %d" % [maxi(0, int(ceil(boss.hp))), int(ceil(boss.max_hp))]

func update_enemy_hover(enemy: EnemyEntity, screen_pos: Vector2) -> void:
	# E2: Live Enemy Hover Mini-Card (Name, HP, Armor, Traits)
	if _enemy_hover_panel == null:
		return
	if enemy == null or not is_instance_valid(enemy) or enemy.is_dead:
		_enemy_hover_panel.visible = false
		return
	var ec: Dictionary = GameData.ENEMIES.get(enemy.enemy_id, {})
	_enemy_hover_title.text = Loc.tr_str(str(ec.get("name", enemy.enemy_id)))
	var arm_pct := int(round(enemy.armor * 100.0))
	_enemy_hover_stats.text = "%s: %d / %d  •  %s: %%%d" % [
		Loc.t("Can", "HP"), maxi(0, int(ceil(enemy.hp))), int(ceil(enemy.max_hp)),
		Loc.t("Zırh", "Armor"), arm_pct
	]
	var badges := GameData.get_enemy_trait_badges(ec)
	if badges.is_empty():
		_enemy_hover_traits.visible = false
	else:
		var parts: PackedStringArray = []
		for b in badges:
			parts.append(str(b["label"]))
		_enemy_hover_traits.text = "  •  ".join(parts)
		_enemy_hover_traits.visible = true
	_enemy_hover_panel.visible = true
	var vp := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1920.0, 1080.0)
	var psz := _enemy_hover_panel.get_combined_minimum_size()
	var px := clampf(screen_pos.x - psz.x * 0.5, 16.0, vp.x - psz.x - 16.0)
	var py := clampf(screen_pos.y - psz.y - 12.0, 86.0, vp.y - psz.y - 130.0)
	_enemy_hover_panel.position = Vector2(px, py)

func trigger_sell_shortcut() -> void:
	# E3 + E16: High-tier (Sv.3+ / Hybrid) 2-click sell confirmation guard!
	if _gs == null or _gs.wave_active or _insp_current_tower == null or not is_instance_valid(_insp_current_tower):
		return
	var needs_confirm := (_insp_current_tower.level >= 2 or _insp_current_tower.is_hybrid())
	if needs_confirm and (_sell_confirm_tower != _insp_current_tower or _sell_confirm_timer <= 0.0):
		_sell_confirm_tower = _insp_current_tower
		_sell_confirm_timer = 3.5
		_btn_sell.text = Loc.t("EMİN MİSİN?", "CONFIRM?")
		UiTheme.style_button(_btn_sell, "gold", 12)
		if _audio != null:
			_audio.play("hit", -14.0, 0.02, 1.35)
		return
	_sell_confirm_tower = null
	_sell_confirm_timer = 0.0
	tower_sell_pressed.emit()

func show_inspector(tower: TowerEntity, has_merge_partner: bool = false, merge_mode_active: bool = false) -> void:
	if tower == null:
		_insp_current_tower = null
		_sell_confirm_tower = null
		_sell_confirm_timer = 0.0
		_inspector_panel.visible = false
		return
	if _insp_current_tower != tower:
		_sell_confirm_tower = null
		_sell_confirm_timer = 0.0
	_insp_current_tower = tower
	var cfg: Dictionary = GameData.TOWERS[tower.tower_id]
	var sprites: Array = cfg["sprites"]
	_insp_icon.texture = _get_icon(sprites[mini(tower.level, sprites.size() - 1)])

	var tier_tag := Loc.t("Efsanevi Sv.4 ★", "Legendary Lv.4 ★") if tower.is_legendary_tier() else ("%s%d" % [Loc.t("Sv.", "Lv."), tower.level + 1])
	var hyb_tag := Loc.t("[Hibrit] ", "[Hybrid] ") if tower.is_hybrid() else (Loc.t("[Füzyon] ", "[Fusion] ") if tower.is_infused() else "")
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
		_insp_stats.text = "%s: +%d%%  |  %s: +%d%%" % [Loc.t("Aura Hız", "Aura Spd"), sp_pct, Loc.t("Kritik", "Crit"), cr_pct]
		_insp_dps.text = "%s: %d  •  %s" % [Loc.t("Bağlı Kule", "Linked"), tower.rune_links.size(), Loc.t("Sürükle: Taşı / Birleştir", "Drag: Move / Merge")]
		_btn_target.visible = false
	else:
		var buff_txt := (" (%s +%d%%)" % [Loc.t("Rün", "Rune"), int(round(tower.aura_speed_bonus * 100.0))]) if tower.aura_speed_bonus > 0.0 else ""
		_insp_stats.text = "%s: %d  |  %s: %.2f/s%s  |  %s: %d" % [
			Loc.t("Hasar", "Dmg"), int(round(tower.get_damage())),
			Loc.t("Hız", "Spd"), tower.get_fire_rate(), buff_txt,
			Loc.t("Menzil", "Rng"), int(round(tower.get_range()))
		]
		_insp_dps.text = "%s: %d  |  DPS: %.1f  |  %s: %d" % [
			Loc.t("Toplam Hasar", "Total Dmg"), int(round(tower.total_damage_dealt)),
			tower.get_dps(), Loc.t("Öldürme", "Kills"), tower.total_kills
		]
		_btn_target.visible = true
		_btn_target.text = "%s [T]" % tower.get_target_mode_label()

	# E13: Before -> After Upgrade Stat Preview!
	if _insp_upgrade_preview != null:
		if tower.can_upgrade():
			var nxt := tower.level + 1
			if tower.tower_id == "rune_tower" and not tower.is_infused():
				var sp0 := int(round(float(cfg["aura_speed_bonus"][tower.level]) * _gs.rune_aura_mult * 100.0))
				var sp1 := int(round(float(cfg["aura_speed_bonus"][nxt]) * _gs.rune_aura_mult * 100.0))
				var r0 := int(round(tower.get_range()))
				var r1 := int(round(float(cfg["range"][nxt]) * (_gs.rng_mult + _gs.syn_rng_bonus)))
				_insp_upgrade_preview.text = "▲ %s: +%d%%→+%d%% %s  •  %s %d→%d" % [Loc.t("Sonraki", "Next"), sp0, sp1, Loc.t("Aura", "Aura"), Loc.t("Menzil", "Rng"), r0, r1]
			else:
				var d0 := int(round(tower.get_damage()))
				var base_d0 := maxf(1.0, float(cfg["damage"][tower.level]))
				var d1 := int(round(tower.get_damage() * (float(cfg["damage"][nxt]) / base_d0)))
				var f0 := tower.get_fire_rate()
				var base_f0 := maxf(0.01, float(cfg["fire_rate"][tower.level]))
				var f1 := f0 * (float(cfg["fire_rate"][nxt]) / base_f0)
				var r0 := int(round(tower.get_range()))
				var base_r0 := maxf(1.0, float(cfg["range"][tower.level]))
				var r1 := int(round(tower.get_range() * (float(cfg["range"][nxt]) / base_r0)))
				_insp_upgrade_preview.text = "▲ %s: %s %d→%d  •  %s %.2f→%.2f/s  •  %s %d→%d" % [
					Loc.t("Sonraki", "Next"), Loc.t("Hasar", "Dmg"), d0, d1,
					Loc.t("Hız", "Spd"), f0, f1, Loc.t("Menzil", "Rng"), r0, r1
				]
			_insp_upgrade_preview.visible = true
		else:
			_insp_upgrade_preview.visible = false

	var locked := _gs.wave_active
	if locked:
		_btn_upgrade.text = Loc.t("Kilitli (Dalga)", "Locked (Wave)")
		_btn_upgrade.disabled = true
		_btn_merge.text = Loc.t("Kilitli", "Locked")
		_btn_merge.disabled = true
		_btn_target.disabled = true
		_btn_sell.disabled = true
	else:
		if tower.can_upgrade():
			var ucost := tower.get_upgrade_cost()
			_btn_upgrade.text = "%s [U] (%dg)" % [Loc.t("Geliştir", "Upgrade"), ucost]
			_btn_upgrade.disabled = _gs.gold < ucost
		elif tower.level == 2:
			_btn_upgrade.text = Loc.t("Merge → Sv.4", "Merge → Lv.4")
			_btn_upgrade.disabled = true
		else:
			_btn_upgrade.text = Loc.t("Maks Sv.4", "Max Lv.4")
			_btn_upgrade.disabled = true

		_btn_merge.disabled = not has_merge_partner
		_btn_merge.text = Loc.t("Hedef Seç...", "Pick Target...") if merge_mode_active else Loc.t("Birleştir", "Merge")
		_btn_target.disabled = false
		_btn_sell.disabled = false
	if _sell_confirm_tower == tower and _sell_confirm_timer > 0.0 and not locked:
		_btn_sell.text = Loc.t("EMİN MİSİN?", "CONFIRM?")
		UiTheme.style_button(_btn_sell, "gold", 12)
	else:
		_btn_sell.text = "+%dg" % tower.get_sell_value()
		UiTheme.style_button(_btn_sell, "crimson", 12)
	_inspector_panel.visible = true

func announce_wave(wave_num: int, title: String) -> void:
	_wave_banner_lbl.text = "%s %d  —  %s" % [Loc.t("DALGA", "WAVE"), wave_num, title.to_upper()]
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
	if not vis and _streak_panel != null:
		_streak_panel.visible = false
	if not vis and _challenge_banner_panel != null:
		_challenge_banner_panel.visible = false
	if not vis and _boss_intro_panel != null:
		_boss_intro_panel.visible = false

func show_main_menu(vis: bool, can_resume: bool = false) -> void:
	_can_resume_battle = can_resume
	if _btn_mm_resume != null:
		_btn_mm_resume.visible = can_resume
	if _btn_camp_resume != null:
		_btn_camp_resume.visible = can_resume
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
		if is_inside_tree() and not can_resume:
			get_tree().paused = false

func show_campaign_map(vis: bool, can_resume: bool = false) -> void:
	_can_resume_battle = can_resume
	if _btn_camp_resume != null:
		_btn_camp_resume.visible = can_resume
	if _btn_mm_resume != null:
		_btn_mm_resume.visible = can_resume
	_main_menu_overlay.visible = false
	_campaign_overlay.visible = vis
	_set_battle_hud_visible(not vis)
	_inspector_panel.visible = false
	_draft_overlay.visible = false
	_recipe_overlay.visible = false
	_end_overlay.visible = false
	if radial_wheel != null:
		radial_wheel.close_wheel()
	if modals != null:
		modals.close_all()
	if vis:
		_select_region_tab(_selected_region_idx)
		if is_inside_tree() and not can_resume:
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
		badge.text = "✦  %s  ✦" % Loc.tr_str(rinfo["label"])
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
		pick_btn.text = Loc.t("Bu Kartı Seç", "Pick This Card")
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

func show_end_screen(won: bool, mvp_info: Dictionary = {}) -> void:
	if radial_wheel != null:
		radial_wheel.close_wheel()
	_draft_overlay.visible = false
	_recipe_overlay.visible = false
	_inspector_panel.visible = false
	_end_overlay.visible = true

	_end_title.text = (Loc.t("ZAFER! %s TEMİZLENDİ", "VICTORY! %s CLEARED") % _gs.current_level_id) if won else Loc.t("KALE DÜŞTÜ...", "THE KEEP HAS FALLEN...")
	_end_subtitle.text = "%s  •  %s" % [Loc.tr_str(_gs.current_level_name), Loc.tr_str(GameData.DIFFICULTIES[_gs.difficulty_id]["label"])]

	# Card entrance pop animation
	_end_card.pivot_offset = _end_card.size * 0.5
	_end_card.scale = Vector2(0.84, 0.84)
	_end_card.modulate.a = 0.0
	var card_tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	card_tw.tween_property(_end_card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	card_tw.tween_property(_end_card, "modulate:a", 1.0, 0.24)

	# 1. Animated Sequential Star Showcase (★ ★ ★ + Difficulty Bonus Badge!)
	for ch in _end_stars_row.get_children():
		ch.queue_free()
	var earned_total := _gs.record_victory_stars() if won else 0
	var base_stars := mini(3, earned_total)
	var bonus_stars := maxi(0, earned_total - 3)
	for si in 3:
		var lit := si < base_stars
		var st_lbl := Label.new()
		st_lbl.text = "★" if lit else "☆"
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		st_lbl.custom_minimum_size = Vector2(54, 54)
		UiTheme.style_label(st_lbl, 44, UiTheme.COL_GOLD if lit else Color(0.45, 0.42, 0.38, 0.65), true, 4)
		_end_stars_row.add_child(st_lbl)
		if lit:
			st_lbl.pivot_offset = Vector2(27, 27)
			st_lbl.scale = Vector2(0.15, 0.15)
			st_lbl.modulate.a = 0.0
			var delay := 0.22 + float(si) * 0.22
			var stw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			stw.tween_interval(delay)
			stw.tween_callback(func():
				if _audio != null:
					_audio.play("card_pick" if si == base_stars - 1 else "coin", -5.0, 0.03, 1.0 + float(si) * 0.14)
			)
			stw.tween_property(st_lbl, "modulate:a", 1.0, 0.08)
			stw.parallel().tween_property(st_lbl, "scale", Vector2(1.28, 1.28), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			stw.tween_property(st_lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if bonus_stars > 0:
		var b_pill := PanelContainer.new()
		b_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_pill.add_theme_stylebox_override("panel", UiTheme.panel_recessed(UiTheme.COL_GOLD, 12, 5))
		_end_stars_row.add_child(b_pill)
		var b_lbl := Label.new()
		b_lbl.text = "+%d★ %s" % [bonus_stars, Loc.t("ZORLUK", "DIFFICULTY")]
		UiTheme.style_label(b_lbl, 13, UiTheme.COL_GOLD, true, 2)
		b_pill.add_child(b_lbl)

	# 2. 6 Animated Icon-Rich Stat Cards (3x2 Grid with Live Count-Up Numbers!)
	for ch in _end_stats_grid.get_children():
		ch.queue_free()

	var stat_items: Array[Dictionary] = [
		{"icon": "res://assets/sprites/ui/icon_wave.png", "label": Loc.t("DALGA", "WAVES"), "target": _gs.current_wave, "fmt": "wave", "col": UiTheme.COL_PARCHMENT},
		{"icon": "res://assets/sprites/ui/icon_early_skull.png", "label": Loc.t("YENİLEN DÜŞMAN", "ENEMIES SLAIN"), "target": _gs.enemies_killed, "fmt": "int", "col": Color(1.0, 0.56, 0.42)},
		{"icon": "res://assets/sprites/ui/icon_spell_lightning.png", "label": Loc.t("EN YÜKSEK SERİ", "BEST STREAK"), "target": _gs.max_kill_streak, "fmt": "streak", "col": UiTheme.COL_GOLD},
		{"icon": "res://assets/sprites/ui/icon_heart.png", "label": Loc.t("KUSURSUZ DALGA", "PERFECT WAVES"), "target": _gs.perfect_waves, "fmt": "int", "col": UiTheme.COL_EMERALD},
		{"icon": "res://assets/sprites/ui/icon_grimoire.png", "label": Loc.t("ELEMENTAL KOMBO", "ELEM. COMBOS"), "target": _gs.combos_triggered, "fmt": "int", "col": UiTheme.COL_SAPPHIRE},
		{"icon": "res://assets/sprites/ui/icon_gold.png", "label": Loc.t("ALTIN & KART", "GOLD & CARDS"), "target": _gs.total_gold_earned, "fmt": "gold_cards", "col": UiTheme.COL_GOLD},
	]

	for i in stat_items.size():
		var it: Dictionary = stat_items[i]
		var scard := PanelContainer.new()
		scard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scard.custom_minimum_size = Vector2(240, 74)
		scard.add_theme_stylebox_override("panel", UiTheme.panel_stone(true, Color.WHITE, 12, 8))
		_end_stats_grid.add_child(scard)

		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 10)
		sh.alignment = BoxContainer.ALIGNMENT_CENTER
		scard.add_child(sh)

		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(44, 44)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", UiTheme.panel_recessed(Color(0.72, 0.56, 0.26, 0.78), 4, 4))
		sh.add_child(ic_box)

		var ic := TextureRect.new()
		ic.texture = _get_icon(str(it["icon"]))
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_box.add_child(ic)

		var sv := VBoxContainer.new()
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 1)
		sh.add_child(sv)

		var l_lbl := Label.new()
		l_lbl.text = str(it["label"])
		l_lbl.clip_text = true
		l_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(l_lbl, 11, UiTheme.COL_PARCHMENT_DIM, true, 2)
		sv.add_child(l_lbl)

		var v_lbl := Label.new()
		v_lbl.clip_text = true
		v_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiTheme.style_label(v_lbl, 18, it["col"], true, 3)
		sv.add_child(v_lbl)

		var target_val: int = int(it["target"])
		var fmt_mode: String = str(it["fmt"])
		var tot_w := _gs.level_waves_total
		var cards_n := _gs.cards_collected.size()
		var set_txt := func(cur: int):
			if not is_instance_valid(v_lbl):
				return
			match fmt_mode:
				"wave": v_lbl.text = "%d / %d" % [cur, tot_w]
				"streak": v_lbl.text = "%dx" % cur
				"gold_cards": v_lbl.text = "%dg • %d %s" % [cur, cards_n, Loc.t("Kart", "Cards")]
				_: v_lbl.text = str(cur)
		set_txt.call(0 if target_val > 0 else target_val)

		# Staggered card pop-in + smooth number count-up (bound to scard so freeing kills tween cleanly!)
		scard.modulate.a = 0.0
		var ctw := scard.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ctw.tween_interval(0.10 + float(i) * 0.07)
		ctw.tween_property(scard, "modulate:a", 1.0, 0.18)
		if target_val > 0:
			ctw.parallel().tween_method(func(v: float): set_txt.call(int(round(v))), 0.0, float(target_val), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 3. Featured MVP Tower Portrait Card with Actual Tower Sprite & Live Count-Up!
	if not mvp_info.has("name"):
		_end_mvp_panel.visible = false
	else:
		_end_mvp_panel.visible = true
		_end_mvp_icon.texture = _get_icon(str(mvp_info.get("sprite", "res://assets/sprites/towers/stone_outpost.png")))
		var t_col: Color = mvp_info.get("color", UiTheme.COL_GOLD)
		var lvl_n: int = int(mvp_info.get("level", 1))
		_end_mvp_name.text = "%s (%s%d)" % [str(mvp_info.get("name", "")), Loc.t("Sv.", "Lv."), lvl_n]
		_end_mvp_name.add_theme_color_override("font_color", t_col.lightened(0.22))

		var dmg_val: int = int(mvp_info.get("damage", 0))
		var kills_val: int = int(mvp_info.get("kills", 0))
		var dmg_word := Loc.t("Hasar", "Damage")
		var kill_word := Loc.t("Öldürme", "Kills")
		_end_mvp_dmg.text = "0 %s" % dmg_word
		_end_mvp_kills.text = "0 %s" % kill_word

		_end_mvp_panel.modulate.a = 0.0
		var mtw := _end_mvp_panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		mtw.tween_interval(0.36)
		mtw.tween_property(_end_mvp_panel, "modulate:a", 1.0, 0.24)
		mtw.parallel().tween_method(func(v: float):
			if is_instance_valid(_end_mvp_dmg): _end_mvp_dmg.text = "%d %s" % [int(round(v)), dmg_word]
		, 0.0, float(dmg_val), 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		mtw.parallel().tween_method(func(v: float):
			if is_instance_valid(_end_mvp_kills): _end_mvp_kills.text = "%d %s" % [int(round(v)), kill_word]
		, 0.0, float(kills_val), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		# Subtle celebratory portrait bounce!
		_end_mvp_icon.pivot_offset = Vector2(36, 39)
		_end_mvp_icon.scale = Vector2(0.55, 0.55)
		var ptw := _end_mvp_panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ptw.tween_interval(0.38)
		ptw.tween_property(_end_mvp_icon, "scale", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ptw.tween_property(_end_mvp_icon, "scale", Vector2.ONE, 0.16)

	# E11: Top-3 Tower Damage Breakdown Bars!
	if _end_top3_box != null:
		for ch in _end_top3_box.get_children():
			ch.queue_free()
		var top_list: Array = mvp_info.get("top_towers", [])
		if top_list.size() >= 2:
			_end_top3_box.visible = true
			var max_d: float = maxf(1.0, float(top_list[0].get("damage", 1)))
			var bar_cols := [Color(1.0, 0.80, 0.24), Color(0.42, 0.88, 0.98), Color(0.56, 0.94, 0.50)]
			for ti in mini(3, top_list.size()):
				var td: Dictionary = top_list[ti]
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				_end_top3_box.add_child(row)

				var r_lbl := Label.new()
				r_lbl.text = "#%d %s (%s%d)" % [ti + 1, str(td.get("name", "")), Loc.t("Sv.", "Lv."), int(td.get("level", 1))]
				r_lbl.custom_minimum_size = Vector2(210, 0)
				r_lbl.clip_text = true
				r_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				UiTheme.style_label(r_lbl, 12, bar_cols[ti], true, 2)
				row.add_child(r_lbl)

				var pb := ProgressBar.new()
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.custom_minimum_size = Vector2(0, 12)
				pb.max_value = 100.0
				pb.value = clampf(float(td.get("damage", 0)) / max_d * 100.0, 4.0, 100.0)
				pb.show_percentage = false
				var bg_s := StyleBoxFlat.new()
				bg_s.bg_color = Color(0.10, 0.08, 0.07, 0.90)
				bg_s.set_corner_radius_all(4)
				var fl_s := StyleBoxFlat.new()
				fl_s.bg_color = bar_cols[ti]
				fl_s.set_corner_radius_all(4)
				pb.add_theme_stylebox_override("background", bg_s)
				pb.add_theme_stylebox_override("fill", fl_s)
				row.add_child(pb)

				var val_l := Label.new()
				val_l.text = "%d %s • %d" % [int(td.get("damage", 0)), Loc.t("Hsr", "Dmg"), int(td.get("kills", 0))]
				val_l.custom_minimum_size = Vector2(138, 0)
				val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				UiTheme.style_label(val_l, 12, UiTheme.COL_PARCHMENT, false, 2)
				row.add_child(val_l)
		else:
			_end_top3_box.visible = false

func _show_tooltip(title: String, body: String, col: Color) -> void:
	_tooltip_title.text = title
	_tooltip_title.add_theme_color_override("font_color", col.lightened(0.24))
	_tooltip_body.text = body
	_tooltip_panel.visible = true

func _hide_tooltip() -> void:
	_tooltip_panel.visible = false
