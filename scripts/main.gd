extends Node2D

# GraveHoll: Kale Savunması — Full 15-Feature Battleground Orchestrator (Godot 4.7)
# Multi-Lane Maps, Region 1 & Region 2, Weather, Dynamic Boss Music, Boss Abilities,
# Tower DPS/MVP, Portal Wave Preview, Radial Wheel, Save/SkillTree/Achievements/Settings!

var _save: SaveManager
var _state: GameState
var _audio: AudioManager
var _camera: CameraFeel
var _updater: UpdateManager
var _hud: HudController
var _weather: WeatherFx

var _world: Node2D
var _map_bg: Sprite2D
var _pads_layer: Node2D
var _road_chevrons: _RoadChevrons
var _entities_layer: Node2D
var _proj_layer: Node2D
var _vfx_layer: Node2D
var _preview_layer: _PlacementPreview
var _portal_banner: _PortalWavePreview
var _drag_ghost: Sprite2D
var _atmo_mat: ShaderMaterial
var _early_call_timer: float = 0.0
const EARLY_CALL_WINDOW := 28.0

# Active map geometry (dynamically switches for Single, Dual-Bridge, and Forked maps!)
var _active_pads: Array[Vector2] = []
var _active_lanes: Array = [] # Array of Array[Vector2]
var _active_portal_positions: Array[Vector2] = []
var _active_castle_pos := Vector2(2395, 674)

var _pad_nodes: Array[Sprite2D] = []
var _portal_sprites: Array[Sprite2D] = []
var _castle_sprite: Sprite2D
var _castle_shake_tween: Tween = null
var _current_wave_has_boss: bool = false
var _pad_towers: Dictionary = {}
var _selected_tower: TowerEntity = null
var _build_tower_id: String = ""
var _active_trap_id: String = ""
var _click_merge_source: TowerEntity = null
var _hovered_pad: int = -1
var _mouse_world := Vector2.ZERO

# Drag-and-Drop State
var _dock_drag_id: String = ""
var _dock_dragging: bool = false
var _pad_press_idx: int = -1
var _pad_press_pos := Vector2.ZERO
var _pad_dragging: bool = false

# Wave Spawner & Active Battle State
var _has_active_battle: bool = false
var _boss_killed_this_wave: bool = false
var _hitstop_active: bool = false
var _hit_stop_id: int = 0
var _spawn_queue: Array[Dictionary] = []
var _wave_elapsed: float = 0.0
var _auto_wave_timer: float = 0.0
var _insp_refresh_t: float = 0.0

static var _tex_cache: Dictionary = {}

func _ready() -> void:
	_register_input_actions()
	_save = SaveManager.new()
	add_child(_save)

	_state = GameState.new()
	_state.save_mgr = _save
	add_child(_state)

	_audio = AudioManager.new()
	add_child(_audio)

	_camera = CameraFeel.new()
	_camera.shake_strength = float(_save.settings.get("shake_strength", 1.0))
	_camera.reduce_flash = bool(_save.settings.get("reduce_flash", false))
	add_child(_camera)

	_updater = UpdateManager.new()
	add_child(_updater)

	_build_world()

	_hud = HudController.new()
	add_child(_hud)
	_hud.setup(_state, _audio, _save, _camera, _updater)
	_connect_hud()

	_state.game_ended.connect(_on_game_ended)
	_state.stats_changed.connect(_recompute_rune_auras)
	_apply_level_layout(GameData.REGIONS[0]["levels"][0])
	_state.start_level(0, 0)
	_state.is_in_menu = true
	_camera.pan_enabled = false
	_audio.play_music("menu")

	if OS.get_cmdline_user_args().has("--verify-shots"):
		call_deferred("_run_visual_verification_capture")

func _register_input_actions() -> void:
	# E6 + Ç1 + E10b + E16: Named InputMap actions using physical_keycode (layout-independent, zero W/WASD conflict!)
	var bindings: Dictionary = {
		"cam_left": [KEY_LEFT],
		"cam_right": [KEY_RIGHT],
		"cam_up": [KEY_UP],
		"cam_down": [KEY_DOWN],
		"start_wave": [KEY_SPACE],
		"cycle_speed": [KEY_F, KEY_TAB],
		"trap_spikes": [KEY_Q],
		"trap_lightning": [KEY_W],
		"trap_barricade": [KEY_E],
		"tower_upgrade": [KEY_U],
		"tower_target": [KEY_T],
		"tower_sell": [KEY_DELETE, KEY_BACKSPACE],
		"toggle_recipes": [KEY_M],
		"toggle_bestiary": [KEY_B],
		"toggle_help": [KEY_H],
	}
	for i in 9:
		bindings["tower_%d" % (i + 1)] = [KEY_1 + i]
	for act_name in bindings.keys():
		if not InputMap.has_action(act_name):
			InputMap.add_action(act_name)
		if InputMap.action_get_events(act_name).is_empty():
			for pk in bindings[act_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = pk
				InputMap.action_add_event(act_name, ev)

func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)

	_map_bg = Sprite2D.new()
	_map_bg.centered = false
	_map_bg.z_index = -100
	_world.add_child(_map_bg)

	_pads_layer = Node2D.new()
	_pads_layer.z_index = 2
	_world.add_child(_pads_layer)

	_road_chevrons = _RoadChevrons.new()
	_road_chevrons.z_index = 3
	_world.add_child(_road_chevrons)

	_entities_layer = Node2D.new()
	_world.add_child(_entities_layer)

	_castle_sprite = Sprite2D.new()
	var castle_tex: Texture2D = load("res://assets/sprites/structures/castle_keep.png")
	_castle_sprite.texture = castle_tex
	var csc := 260.0 / maxf(1.0, float(castle_tex.get_height()))
	_castle_sprite.scale = Vector2(csc, csc)
	_entities_layer.add_child(_castle_sprite)

	_proj_layer = Node2D.new()
	_world.add_child(_proj_layer)

	_vfx_layer = Node2D.new()
	_world.add_child(_vfx_layer)

	_weather = WeatherFx.new()
	_weather.z_index = 104
	_world.add_child(_weather)

	_portal_banner = _PortalWavePreview.new()
	_portal_banner.z_index = 108
	_world.add_child(_portal_banner)

	_preview_layer = _PlacementPreview.new()
	_preview_layer.z_index = 110
	_world.add_child(_preview_layer)

	_drag_ghost = Sprite2D.new()
	_drag_ghost.visible = false
	_drag_ghost.z_index = 115
	_drag_ghost.modulate = Color(1.0, 1.0, 1.0, 0.78)
	_world.add_child(_drag_ghost)

	# Full-screen Atmospheric Biome Vignette & Color Grade Layer (Package #1!)
	var atmo_layer := CanvasLayer.new()
	atmo_layer.layer = 10
	add_child(atmo_layer)
	var atmo_rect := ColorRect.new()
	atmo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmo_mat = ShaderMaterial.new()
	_atmo_mat.shader = load("res://shaders/atmosphere_grade.gdshader")
	atmo_rect.material = _atmo_mat
	atmo_layer.add_child(atmo_rect)

func _apply_level_layout(lcfg: Dictionary) -> void:
	var map_path: String = str(lcfg.get("map", "res://assets/sprites/map_valley.png"))
	var mtex: Texture2D = _get_tex(map_path)
	_map_bg.texture = mtex
	_map_bg.scale = Vector2(GameData.WORLD_SIZE.x / float(mtex.get_width()), GameData.WORLD_SIZE.y / float(mtex.get_height()))
	_map_bg.modulate = lcfg.get("tint", Color.WHITE)

	var layout_id: String = str(lcfg.get("layout", "winding"))
	var lay: Dictionary = GameData.get_layout(layout_id)
	_active_pads.clear()
	for pt in lay["pads"]:
		_active_pads.append(pt)
	_active_lanes.clear()
	for lane in lay["lanes"]:
		var typed_lane: Array[Vector2] = []
		for wp in lane:
			typed_lane.append(wp)
		_active_lanes.append(typed_lane)
	_active_portal_positions.clear()
	for pp in lay["portals"]:
		_active_portal_positions.append(pp)
	_active_castle_pos = lay["castle"]
	var built_in_base: bool = bool(lay.get("built_in_base", false))

	# Rebuild Pads
	for c in _pads_layer.get_children():
		c.queue_free()
	_pad_nodes.clear()
	var pad_tex: Texture2D = _get_tex("res://assets/sprites/structures/tower_pad.png")
	for p in _active_pads:
		var sp := Sprite2D.new()
		sp.texture = pad_tex
		var sc := 134.0 / maxf(1.0, float(pad_tex.get_width()))
		sp.scale = Vector2(sc, sc)
		sp.position = p
		_pads_layer.add_child(sp)
		_pad_nodes.append(sp)

	# Rebuild Portals / Enemy Base Gate Markers (1, 2, or 3 lanes!)
	for ps in _portal_sprites:
		if is_instance_valid(ps):
			ps.queue_free()
	_portal_sprites.clear()
	if not built_in_base:
		var ptex: Texture2D = _get_tex("res://assets/sprites/structures/war_portal.png")
		var psc := 210.0 / maxf(1.0, float(ptex.get_height()))
		for ppos in _active_portal_positions:
			var psp := Sprite2D.new()
			psp.texture = ptex
			psp.scale = Vector2(psc, psc)
			psp.position = ppos
			psp.z_index = int(ppos.y / 10.0) + 4
			_entities_layer.add_child(psp)
			_portal_sprites.append(psp)

	_castle_sprite.position = _active_castle_pos
	_castle_sprite.z_index = int(_active_castle_pos.y / 10.0) + 5

	var wmode: String = str(lcfg.get("weather", "sunny"))
	_weather.set_weather(wmode, _active_portal_positions)
	_road_chevrons.set_lanes(_active_lanes)
	_road_chevrons.visible = true

	if _atmo_mat != null:
		match wmode:
			"ash":
				_atmo_mat.set_shader_parameter("vignette_strength", 0.34)
				_atmo_mat.set_shader_parameter("vignette_color", Color(0.10, 0.03, 0.02, 1.0))
				_atmo_mat.set_shader_parameter("ambient_wash", Color(1.0, 0.62, 0.28, 0.04))
			"snow":
				_atmo_mat.set_shader_parameter("vignette_strength", 0.26)
				_atmo_mat.set_shader_parameter("vignette_color", Color(0.03, 0.08, 0.14, 1.0))
				_atmo_mat.set_shader_parameter("ambient_wash", Color(0.68, 0.90, 1.0, 0.04))
			"storm", "rain":
				_atmo_mat.set_shader_parameter("vignette_strength", 0.32)
				_atmo_mat.set_shader_parameter("vignette_color", Color(0.03, 0.04, 0.09, 1.0))
				_atmo_mat.set_shader_parameter("ambient_wash", Color(0.55, 0.72, 0.96, 0.03))
			_:
				_atmo_mat.set_shader_parameter("vignette_strength", 0.22)
				_atmo_mat.set_shader_parameter("vignette_color", Color(0.04, 0.06, 0.03, 1.0))
				_atmo_mat.set_shader_parameter("ambient_wash", Color(1.0, 0.94, 0.74, 0.03))

func _connect_hud() -> void:
	_hud.level_selected.connect(_on_level_selected)
	_hud.return_to_map_pressed.connect(_on_return_to_campaign_map)
	_hud.return_to_main_menu_pressed.connect(_on_return_to_main_menu)
	_hud.quit_game_pressed.connect(func(): get_tree().quit(0))
	_hud.restart_game_pressed.connect(_on_restart_game)
	_hud.start_wave_pressed.connect(_start_next_wave)
	_hud.tower_build_selected.connect(_on_select_build_tower)
	_hud.tower_dock_drag_started.connect(_on_dock_drag_started)
	_hud.trap_selected.connect(_on_select_trap)
	_hud.speed_cycled.connect(_on_cycle_speed)
	_hud.auto_wave_toggled.connect(func(v: bool): _state.auto_wave = v)
	_hud.mute_toggled.connect(func():
		var m := _audio.toggle_mute()
		_hud.set_mute_label(m)
	)
	_hud.tower_upgrade_pressed.connect(_on_upgrade_selected_tower)
	_hud.tower_merge_mode_pressed.connect(_on_toggle_click_merge_mode)
	_hud.tower_sell_pressed.connect(_on_sell_selected_tower)
	_hud.tower_target_cycled.connect(_on_cycle_selected_target)
	_hud.draft_card_chosen.connect(_on_draft_card_chosen)
	_hud.resume_battle_pressed.connect(_on_resume_active_battle)
	_hud.language_changed.connect(_on_language_changed)

	# Radial Wheel connections (#14)
	_hud.radial_wheel.build_picked.connect(func(p_idx: int, tid: String):
		_try_build_tower(p_idx, tid)
	)
	_hud.radial_wheel.action_picked.connect(func(aid: String):
		match aid:
			"upgrade": _on_upgrade_selected_tower()
			"merge": _on_toggle_click_merge_mode()
			"sell": _on_sell_selected_tower()
			"target":
				_on_cycle_selected_target()
				if _selected_tower != null and is_instance_valid(_selected_tower):
					_hud.radial_wheel.open_tower_wheel(_world_to_screen(_selected_tower.position), _selected_tower, _has_any_merge_partner(_selected_tower))
	)

func _world_to_screen(wpos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * wpos

func _biome_for_wave_set(ws: String) -> String:
	match ws:
		"region2": return "volcano"
		"region3": return "glacier"
		"region4": return "swamp"
		_: return "valley"

func _on_level_selected(region_idx: int, level_idx: int) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	_state.game_speed = 1.0
	_hud.set_speed_label(1.0)
	_clear_battlefield()
	_early_call_timer = 0.0
	var lcfg := _state.start_level(region_idx, level_idx)
	_apply_level_layout(lcfg)
	_has_active_battle = true
	_state.is_in_menu = false
	_camera.reset_view()
	_camera.pan_enabled = true
	_hud.show_campaign_map(false, false)
	_hud.refresh_challenge_ui(_pad_towers.size())
	_audio.play("wave_horn", -7.0, 0.04)
	_audio.play_music("battle")
	_audio.play_ambient(_biome_for_wave_set(_state.current_wave_set))
	_refresh_portal_preview()

func _on_return_to_campaign_map() -> void:
	# Preserve active battle if one is running so player can return with ZERO progress lost!
	var keep_battle := _has_active_battle and not _state.is_game_over
	if not keep_battle:
		Engine.time_scale = 1.0
		_state.game_speed = 1.0
		_hud.set_speed_label(1.0)
		_clear_battlefield()
		_camera.reset_view()
	else:
		_cancel_all_modes()
	_state.is_in_menu = true
	_camera.pan_enabled = false
	_portal_banner.hide_preview()
	_hud.show_campaign_map(true, keep_battle)
	get_tree().paused = keep_battle
	if not keep_battle:
		_audio.play_music("menu")
		_audio.play_ambient("")

func _on_return_to_main_menu() -> void:
	var keep_battle := _has_active_battle and not _state.is_game_over
	if not keep_battle:
		Engine.time_scale = 1.0
		_state.game_speed = 1.0
		_hud.set_speed_label(1.0)
		_clear_battlefield()
		_camera.reset_view()
	else:
		_cancel_all_modes()
	_state.is_in_menu = true
	_camera.pan_enabled = false
	_portal_banner.hide_preview()
	_hud.show_main_menu(true, keep_battle)
	get_tree().paused = keep_battle
	if not keep_battle:
		_audio.play_music("menu")
		_audio.play_ambient("")

func _on_resume_active_battle() -> void:
	if not _has_active_battle or _state.is_game_over:
		return
	get_tree().paused = false
	_state.is_in_menu = false
	Engine.time_scale = _state.game_speed
	_camera.pan_enabled = true
	_hud.show_campaign_map(false, false)
	if not _state.wave_active:
		_refresh_portal_preview()
	_audio.play_music("boss" if (_state.wave_active and _current_wave_has_boss) else "battle")
	_audio.play_ambient(_biome_for_wave_set(_state.current_wave_set))

func _on_language_changed() -> void:
	_refresh_selected_inspector()
	if not _state.is_in_menu and not _state.wave_active:
		_refresh_portal_preview()

func _on_restart_game() -> void:
	_on_level_selected(_state.current_region_idx, _state.current_level_idx)

func _on_game_ended(won: bool) -> void:
	_has_active_battle = false
	_portal_banner.hide_preview()
	_hud.update_boss_bar(null)
	_hud.update_enemy_hover(null, Vector2.ZERO)
	_hud.update_wave_progress(0, 0)
	_audio.play_jingle(won)

	var new_endless_record := false
	if _state.is_endless and _state.endless_slot >= 0 and _save != null:
		new_endless_record = _save.record_endless_wave(_state.endless_slot, _state.current_wave)

	# E11: Sort ALL towers by damage dealt for MVP plaque + Top-3 Breakdown Bars!
	var ranked: Array[TowerEntity] = []
	for t_raw in _pad_towers.values():
		var t: TowerEntity = t_raw as TowerEntity
		if is_instance_valid(t) and t.total_damage_dealt > 0.0:
			ranked.append(t)
	ranked.sort_custom(func(a: TowerEntity, b: TowerEntity): return a.total_damage_dealt > b.total_damage_dealt)

	var mvp_info: Dictionary = {"top_towers": [], "new_endless_record": new_endless_record}
	var top_list: Array[Dictionary] = []
	for i in mini(3, ranked.size()):
		var rt: TowerEntity = ranked[i]
		var rcfg: Dictionary = GameData.TOWERS[rt.tower_id]
		var rsprites: Array = rcfg["sprites"]
		var rcol: Color = rcfg["color"]
		if rt.is_infused() and GameData.INFUSIONS.has(rt.infused_id):
			rcol = GameData.INFUSIONS[rt.infused_id]["color"]
		var entry := {
			"name": rt.get_display_name(),
			"sprite": rsprites[mini(rt.level, rsprites.size() - 1)],
			"level": rt.level + 1,
			"damage": int(round(rt.total_damage_dealt)),
			"kills": rt.total_kills,
			"is_hybrid": rt.is_hybrid(),
			"is_infused": rt.is_infused(),
			"color": rcol,
		}
		top_list.append(entry)
		if i == 0:
			for k in entry.keys():
				mvp_info[k] = entry[k]
	mvp_info["top_towers"] = top_list
	_hud.show_end_screen(won, mvp_info)

func _clear_battlefield() -> void:
	_early_call_timer = 0.0
	_hitstop_active = false
	_hit_stop_id += 1
	_current_wave_has_boss = false
	Engine.time_scale = _state.game_speed
	_hud.update_boss_bar(null)
	_hud.update_enemy_hover(null, Vector2.ZERO)
	_hud.update_wave_progress(0, 0)
	if _castle_shake_tween != null and _castle_shake_tween.is_valid():
		_castle_shake_tween.kill()
	_castle_shake_tween = null
	if _castle_sprite != null and is_instance_valid(_castle_sprite):
		_castle_sprite.position = _active_castle_pos
		_castle_sprite.modulate = Color.WHITE
	for t in _pad_towers.values():
		if is_instance_valid(t):
			t.queue_free()
	_pad_towers.clear()
	_state.update_synergies([])
	_cancel_all_modes()
	_spawn_queue.clear()
	for node in get_tree().get_nodes_in_group("enemies"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("traps"):
		node.queue_free()
	ProjectileEntity.clear_pool(false)
	for c in _proj_layer.get_children():
		c.queue_free()
	VfxBurst.clear_pools(false)
	for c in _vfx_layer.get_children():
		c.queue_free()

func _exit_tree() -> void:
	ProjectileEntity.clear_pool(true)
	VfxBurst.clear_pools(true)
	_tex_cache.clear()

func _cancel_all_modes() -> void:
	if _pad_press_idx >= 0 and _pad_towers.has(_pad_press_idx) and is_instance_valid(_pad_towers[_pad_press_idx]):
		_pad_towers[_pad_press_idx].modulate.a = 1.0
	_dock_drag_id = ""
	_dock_dragging = false
	_pad_press_idx = -1
	_pad_dragging = false
	_build_tower_id = ""
	_active_trap_id = ""
	_click_merge_source = null
	_drag_ghost.visible = false
	_hud.radial_wheel.close_wheel()
	_hud.highlight_build_tower("")
	_hud.highlight_trap("")
	_deselect_tower()

func _notify_wave_tower_locked(pos: Vector2) -> void:
	_audio.play("base_hit", -14.0, 0.04, 1.35)
	VfxBurst.spawn_popup(_vfx_layer, pos + Vector2(0, -40), Loc.t("Dalga aktifken kulelere müdahale edilemez!", "Towers locked during active wave!"), Color(1.0, 0.42, 0.34), 19, true)

func _on_dock_drag_started(tid: String) -> void:
	if _state.is_in_menu or _state.is_game_over or _hud.is_any_modal_open():
		return
	if _state.wave_active:
		_notify_wave_tower_locked(_mouse_world)
		return
	if not _state.is_tower_allowed(tid):
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_popup(_vfx_layer, _mouse_world + Vector2(0, -32), Loc.t("BU MEYDAN OKUMADA KİLİTLİ!", "LOCKED IN THIS CHALLENGE!"), Color(1.0, 0.42, 0.34), 18, true)
		return
	_hud.radial_wheel.close_wheel()
	_active_trap_id = ""
	_click_merge_source = null
	_hud.highlight_trap("")
	_dock_drag_id = tid
	_dock_dragging = true
	_setup_ghost_for_tower(tid, 0)

func _on_select_build_tower(tid: String) -> void:
	if _state.is_in_menu or _state.is_game_over:
		return
	if _state.wave_active:
		_notify_wave_tower_locked(_mouse_world)
		return
	if not _state.is_tower_allowed(tid):
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_popup(_vfx_layer, _mouse_world + Vector2(0, -32), Loc.t("BU MEYDAN OKUMADA KİLİTLİ!", "LOCKED IN THIS CHALLENGE!"), Color(1.0, 0.42, 0.34), 18, true)
		return
	_hud.radial_wheel.close_wheel()
	_active_trap_id = ""
	_click_merge_source = null
	_hud.highlight_trap("")
	_deselect_tower()
	_build_tower_id = "" if _build_tower_id == tid else tid
	_hud.highlight_build_tower(_build_tower_id)

func _on_select_trap(tid: String) -> void:
	if _state.is_in_menu or _state.is_game_over or not _state.is_trap_ready(tid):
		return
	var tcost: int = int(GameData.TRAPS[tid].get("cost", 0))
	if _state.gold < tcost:
		_audio.play("base_hit", -14.0, 0.04, 1.35)
		VfxBurst.spawn_popup(_vfx_layer, _mouse_world + Vector2(0, -32), Loc.t("Yetersiz Altın! (%dg)", "Need %dg!") % tcost, Color(1.0, 0.40, 0.32), 18, false)
		return
	_hud.radial_wheel.close_wheel()
	_build_tower_id = ""
	_click_merge_source = null
	_hud.highlight_build_tower("")
	_deselect_tower()
	_active_trap_id = "" if _active_trap_id == tid else tid
	_hud.highlight_trap(_active_trap_id)

func _on_cycle_speed() -> void:
	if _state.game_speed < 1.5: _state.game_speed = 2.0
	elif _state.game_speed < 2.5: _state.game_speed = 3.0
	else: _state.game_speed = 1.0
	Engine.time_scale = _state.game_speed
	_hud.set_speed_label(_state.game_speed)

func _deselect_tower() -> void:
	if _selected_tower != null and is_instance_valid(_selected_tower):
		_selected_tower.is_selected = false
		_selected_tower._update_outline_shader()
		_selected_tower.queue_redraw()
	_selected_tower = null
	_click_merge_source = null
	_hud.show_inspector(null)

func _select_tower(t: TowerEntity, open_wheel: bool = false) -> void:
	_deselect_tower()
	_build_tower_id = ""
	_active_trap_id = ""
	_hud.highlight_build_tower("")
	_hud.highlight_trap("")
	_selected_tower = t
	_selected_tower.is_selected = true
	_selected_tower._update_outline_shader()
	_selected_tower.queue_redraw()
	_refresh_selected_inspector()
	if open_wheel and not _state.wave_active:
		_hud.radial_wheel.open_tower_wheel(_world_to_screen(t.position), t, _has_any_merge_partner(t))

func _has_any_merge_partner(t: TowerEntity) -> bool:
	if t == null or not is_instance_valid(t):
		return false
	for other in _pad_towers.values():
		if is_instance_valid(other) and other != t:
			if t.get_merge_info(other)["valid"]:
				return true
	return false

func _refresh_selected_inspector() -> void:
	if _selected_tower != null and is_instance_valid(_selected_tower):
		_hud.show_inspector(_selected_tower, _has_any_merge_partner(_selected_tower), _click_merge_source == _selected_tower)
	else:
		_hud.show_inspector(null)

func _on_toggle_click_merge_mode() -> void:
	if _state.wave_active:
		_notify_wave_tower_locked(_selected_tower.position if is_instance_valid(_selected_tower) else _mouse_world)
		return
	if _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	if _click_merge_source == _selected_tower:
		_click_merge_source = null
	elif _has_any_merge_partner(_selected_tower):
		_click_merge_source = _selected_tower
	_refresh_selected_inspector()

func _on_upgrade_selected_tower() -> void:
	if _state.wave_active:
		_notify_wave_tower_locked(_selected_tower.position if is_instance_valid(_selected_tower) else _mouse_world)
		return
	if _selected_tower == null or not is_instance_valid(_selected_tower) or not _selected_tower.can_upgrade():
		return
	var cost := _selected_tower.get_upgrade_cost()
	if not _state.spend_gold(cost):
		return
	_selected_tower.upgrade()
	_recompute_rune_auras()
	_refresh_selected_inspector()

func _on_sell_selected_tower() -> void:
	if _state.wave_active:
		_notify_wave_tower_locked(_selected_tower.position if is_instance_valid(_selected_tower) else _mouse_world)
		return
	if _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	var refund := _selected_tower.get_sell_value()
	var p_idx := _selected_tower.pad_index
	_state.add_gold(refund)
	_audio.play("coin", -5.0, 0.08)
	VfxBurst.spawn_popup(_vfx_layer, _selected_tower.position + Vector2(0, -40), "+%dg" % refund, Color(1.0, 0.88, 0.28), 20, true)
	_pad_towers.erase(p_idx)
	_selected_tower.queue_free()
	_selected_tower = null
	_click_merge_source = null
	_hud.show_inspector(null)
	_hud.radial_wheel.close_wheel()
	_recompute_rune_auras()
	_state.update_synergies(_pad_towers.values())
	_hud.refresh_challenge_ui(_pad_towers.size())

func _on_cycle_selected_target() -> void:
	if _state.wave_active:
		_notify_wave_tower_locked(_selected_tower.position if is_instance_valid(_selected_tower) else _mouse_world)
		return
	if _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	_selected_tower.cycle_target_mode()
	_refresh_selected_inspector()

func _on_draft_card_chosen(card: Dictionary) -> void:
	_state.apply_draft_card(card)
	_audio.play("card_pick", -4.0, 0.04)
	_refresh_selected_inspector()

func _recompute_rune_auras() -> void:
	for t in _pad_towers.values():
		if is_instance_valid(t):
			t.aura_speed_bonus = 0.0; t.aura_crit_bonus = 0.0; t.rune_links.clear()
	for t in _pad_towers.values():
		if is_instance_valid(t) and t.is_aura_provider():
			var cfg: Dictionary = GameData.TOWERS[t.tower_id]
			var rng: float = t.get_range()
			var sp_b: float = float(cfg["aura_speed_bonus"][t.level]) * _state.rune_aura_mult
			var cr_b: float = float(cfg["aura_crit_bonus"][t.level]) * _state.rune_aura_mult
			for other in _pad_towers.values():
				if is_instance_valid(other) and other != t and not other.is_aura_provider():
					if other.position.distance_to(t.position) <= rng:
						other.aura_speed_bonus = maxf(other.aura_speed_bonus, sp_b)
						other.aura_crit_bonus = maxf(other.aura_crit_bonus, cr_b)
						t.rune_links.append(other.position)
			t.queue_redraw()
	_refresh_selected_inspector()

func _setup_ghost_for_tower(tid: String, lvl: int) -> void:
	var cfg: Dictionary = GameData.TOWERS[tid]
	var sprites: Array = cfg["sprites"]
	var tex: Texture2D = _get_tex(sprites[mini(lvl, sprites.size() - 1)])
	_drag_ghost.texture = tex
	var target_h: float = float(cfg["target_height"]) * (1.0 + float(lvl) * 0.075)
	var sc := target_h / maxf(1.0, float(tex.get_height()))
	_drag_ghost.scale = Vector2(sc, sc)

func _execute_pad_drop(src_idx: int, dst_idx: int) -> void:
	if src_idx == dst_idx or not _pad_towers.has(src_idx):
		return
	var src_tower: TowerEntity = _pad_towers[src_idx]
	if not is_instance_valid(src_tower):
		return
	if _state.wave_active:
		src_tower.modulate.a = 1.0
		_notify_wave_tower_locked(_active_pads[dst_idx])
		return

	if not _pad_towers.has(dst_idx):
		_pad_towers.erase(src_idx)
		_pad_towers[dst_idx] = src_tower
		src_tower.pad_index = dst_idx
		src_tower.position = _active_pads[dst_idx]
		src_tower.z_index = int(src_tower.position.y / 10.0) + 2
		src_tower.modulate.a = 1.0
		src_tower._play_pop_anim()
		_audio.play("build", -6.0, 0.08)
		VfxBurst.spawn_ring(_vfx_layer, src_tower.position, 68.0, Color(0.42, 0.96, 0.50, 0.85), 0.28, 3.5)
		_recompute_rune_auras()
		_select_tower(src_tower)
		return

	var dst_tower: TowerEntity = _pad_towers[dst_idx]
	var force_swap := Input.is_key_pressed(KEY_SHIFT)
	if not force_swap:
		var minfo := src_tower.get_merge_info(dst_tower)
		if minfo["valid"]:
			var merge_cost: int = int(minfo.get("cost", 0))
			if merge_cost > 0 and not _state.spend_gold(merge_cost):
				src_tower.modulate.a = 1.0
				_audio.play("base_hit", -14.0, 0.04, 1.35)
				VfxBurst.spawn_ring(_vfx_layer, _active_pads[dst_idx], 64.0, Color(1.0, 0.34, 0.28, 0.85), 0.30, 3.5)
				VfxBurst.spawn_popup(_vfx_layer, _active_pads[dst_idx] + Vector2(0, -42), Loc.t("Birleştirme için %dg gerekli!", "Need %dg to merge!") % merge_cost, Color(1.0, 0.42, 0.32), 19, true)
				return
			var donor_inv := src_tower.total_invested + merge_cost
			dst_tower.total_damage_dealt += src_tower.total_damage_dealt
			dst_tower.total_kills += src_tower.total_kills
			_pad_towers.erase(src_idx)
			src_tower.queue_free()
			dst_tower.apply_merge_result(minfo["result_id"], int(minfo["result_level"]), donor_inv, str(minfo.get("infusion_id", "")))
			_spawn_merge_celebration(dst_tower, str(minfo.get("kind", "tier")), minfo["color"])
			_recompute_rune_auras()
			_state.update_synergies(_pad_towers.values())
			_select_tower(dst_tower)
			return
		# Strict No-Silent-Swap Guard: snap back with clear reason (Swap = Shift + Drag only!)
		src_tower.modulate.a = 1.0
		var reason: String = str(minfo.get("reason", Loc.t("BİRLEŞTİRİLEMEZ", "CANNOT MERGE")))
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_ring(_vfx_layer, _active_pads[dst_idx], 64.0, Color(1.0, 0.34, 0.28, 0.85), 0.30, 3.5)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[dst_idx] + Vector2(0, -48), "✖ %s" % reason, Color(1.0, 0.44, 0.34), 18, true)
		return

	_pad_towers[src_idx] = dst_tower
	_pad_towers[dst_idx] = src_tower
	src_tower.pad_index = dst_idx
	dst_tower.pad_index = src_idx
	src_tower.position = _active_pads[dst_idx]
	dst_tower.position = _active_pads[src_idx]
	src_tower.z_index = int(src_tower.position.y / 10.0) + 2
	dst_tower.z_index = int(dst_tower.position.y / 10.0) + 2
	src_tower.modulate.a = 1.0
	src_tower._play_pop_anim()
	dst_tower._play_pop_anim()
	_audio.play("build", -6.0, 0.08)
	_recompute_rune_auras()
	_select_tower(src_tower)

func _try_dock_merge(pad_idx: int, tid: String) -> void:
	# Direct Dock-to-Tower One-Step Merge (builds & merges in one drop — works even when all pads are full!)
	if _state.wave_active:
		_notify_wave_tower_locked(_active_pads[pad_idx])
		return
	if not _state.is_tower_allowed(tid):
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -48), Loc.t("BU MEYDAN OKUMADA KİLİTLİ!", "LOCKED IN THIS CHALLENGE!"), Color(1.0, 0.42, 0.34), 18, true)
		return
	if not _pad_towers.has(pad_idx):
		return
	var dst_tower: TowerEntity = _pad_towers[pad_idx]
	if not is_instance_valid(dst_tower):
		return
	var minfo := TowerEntity.compute_merge_preview(tid, 0, "", dst_tower, _state)
	if not bool(minfo.get("valid", false)):
		var reason: String = str(minfo.get("reason", Loc.t("BİRLEŞTİRİLEMEZ", "CANNOT MERGE")))
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_ring(_vfx_layer, _active_pads[pad_idx], 64.0, Color(1.0, 0.34, 0.28, 0.85), 0.30, 3.5)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -48), "✖ %s" % reason, Color(1.0, 0.44, 0.34), 18, true)
		return
	var base_cost: int = int(GameData.TOWERS[tid]["cost"])
	var forge_cost: int = int(minfo.get("cost", 0))
	var total_cost := base_cost + forge_cost
	if not _state.spend_gold(total_cost):
		_audio.play("base_hit", -14.0, 0.04, 1.35)
		VfxBurst.spawn_ring(_vfx_layer, _active_pads[pad_idx], 64.0, Color(1.0, 0.34, 0.28, 0.85), 0.30, 3.5)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -48), Loc.t("Kur+Merge için %dg gerekli!", "Need %dg to build & merge!") % total_cost, Color(1.0, 0.42, 0.32), 18, true)
		return
	dst_tower.apply_merge_result(minfo["result_id"], int(minfo["result_level"]), total_cost, str(minfo.get("infusion_id", "")))
	_spawn_merge_celebration(dst_tower, str(minfo.get("kind", "tier")), minfo["color"])
	_recompute_rune_auras()
	_state.update_synergies(_pad_towers.values())
	_select_tower(dst_tower)

func _spawn_merge_celebration(t: TowerEntity, kind: String, col: Color) -> void:
	var pop_txt := ""
	if t.is_legendary_tier():
		pop_txt = Loc.t("★ EFSANEVİ SV.4! ★", "★ LEGENDARY LV.4! ★")
		_trigger_hitstop(0.045)
	elif kind == "hybrid":
		pop_txt = "★ %s: %s!" % [Loc.t("HİBRİT", "HYBRID"), t.get_display_name().to_upper()]
		_trigger_hitstop(0.040)
	elif kind == "infusion":
		pop_txt = "✦ %s: %s!" % [Loc.t("FÜZYON", "FUSION"), t.get_display_name()]
	else:
		pop_txt = "▲ %s SV.%d!" % [Loc.t("EVRİM", "EVOLVED"), t.level + 1]
	VfxBurst.spawn_popup(_vfx_layer, t.position + Vector2(0, -112), pop_txt, col.lightened(0.22), 23, true)

func _refresh_portal_preview() -> void:
	if _state.wave_active or _state.current_wave >= _state.level_waves_total:
		_portal_banner.hide_preview()
		_road_chevrons.visible = false
		return
	_road_chevrons.visible = true
	var wcfg: Dictionary = GameData.get_wave_config(_state.current_wave_set, _state.current_wave, _state.is_endless)
	var items: Array[Dictionary] = []
	var has_boss := false
	var trait_map: Dictionary = {}
	var trait_badges: Array[Dictionary] = []
	for grp in wcfg["groups"]:
		var ec: Dictionary = GameData.ENEMIES[grp["type"]]
		if bool(ec["boss"]): has_boss = true
		items.append({
			"name": ec["name"],
			"sprite": ec["sprite"],
			"tint": ec["tint"],
			"count": int(grp["count"]),
			"boss": bool(ec["boss"]),
			"flying": bool(ec["flying"]),
		})
		for tb in GameData.get_enemy_trait_badges(ec):
			var lbl: String = str(tb["label"])
			if not trait_map.has(lbl) and trait_badges.size() < 4:
				trait_map[lbl] = true
				trait_badges.append(tb)
	var bonus_g := _calc_early_call_gold()
	_portal_banner.show_preview(_active_portal_positions, _state.current_wave + 1, items, has_boss, bonus_g, _early_call_timer / EARLY_CALL_WINDOW, trait_badges)

func _calc_early_call_gold() -> int:
	if _state.current_wave <= 0 or _early_call_timer <= 0.5:
		return 0
	return maxi(8, int(round(lerpf(8.0, 32.0, clampf(_early_call_timer / EARLY_CALL_WINDOW, 0.0, 1.0)))))

func _start_next_wave() -> void:
	if _state.is_in_menu or _state.is_game_over or _state.wave_active:
		return
	if not _state.is_endless and _state.current_wave >= _state.level_waves_total:
		return
	var early_bonus := _calc_early_call_gold()
	if early_bonus > 0:
		_state.add_gold(early_bonus)
		_audio.play("coin", -4.0, 0.05)
		if not _active_portal_positions.is_empty():
			VfxBurst.spawn_popup(_vfx_layer, _active_portal_positions[0] + Vector2(90, -55), Loc.t("+%dg ERKEN ÇAĞIR!", "+%dg EARLY CALL!") % early_bonus, Color(1.0, 0.90, 0.28), 22, true)
	_early_call_timer = 0.0
	if _pad_press_idx >= 0 and _pad_towers.has(_pad_press_idx) and is_instance_valid(_pad_towers[_pad_press_idx]):
		_pad_towers[_pad_press_idx].modulate.a = 1.0
	_dock_drag_id = ""
	_dock_dragging = false
	_pad_press_idx = -1
	_pad_dragging = false
	_build_tower_id = ""
	_click_merge_source = null
	_drag_ghost.visible = false
	_hud.highlight_build_tower("")
	_hud.radial_wheel.close_wheel()
	_portal_banner.hide_preview()
	_road_chevrons.visible = false
	_state.current_wave += 1
	_state.wave_active = true
	_refresh_selected_inspector()
	_state.leaked_this_wave = false
	_boss_killed_this_wave = false
	var wcfg: Dictionary = GameData.get_wave_config(_state.current_wave_set, _state.current_wave - 1, _state.is_endless)
	_state.wave_changed.emit(_state.current_wave, _state.level_waves_total, _state.current_level_name + " • " + wcfg["title"], true)
	_hud.announce_wave(_state.current_wave, wcfg["title"])
	_audio.play("wave_horn", -5.0, 0.04)

	_spawn_queue.clear()
	_wave_elapsed = 0.0
	var has_boss := false
	var lane_cursor := 0
	for grp in wcfg["groups"]:
		if bool(GameData.ENEMIES[grp["type"]]["boss"]):
			has_boss = true
		var cnt: int = int(grp["count"])
		var iv: float = float(grp["interval"])
		var dl: float = float(grp["delay"])
		for i in cnt:
			_spawn_queue.append({
				"time": dl + float(i) * iv,
				"type": grp["type"],
				"lane": lane_cursor % maxi(1, _active_lanes.size()),
			})
			lane_cursor += 1
	_spawn_queue.sort_custom(func(a, b): return float(a["time"]) < float(b["time"]))
	_state.wave_enemies_total = _spawn_queue.size()
	_state.wave_enemies_remaining = _spawn_queue.size()
	_hud.update_wave_progress(_state.wave_enemies_remaining, _state.wave_enemies_total)
	_current_wave_has_boss = has_boss
	_audio.play_music("boss" if has_boss else "battle")

func _spawn_enemy(enemy_id: String, lane_idx: int = 0, custom_pos: Vector2 = Vector2.INF, custom_wp: int = -1, custom_lane: Array = [], split_child: bool = false) -> void:
	var e := EnemyEntity.new()
	e.is_split_child = split_child
	var wave_scale := pow(1.094, float(maxi(0, _state.current_wave - 1))) * _state.level_hp_mult
	if split_child:
		wave_scale *= 0.62
	var lane_pts: Array[Vector2] = custom_lane if not custom_lane.is_empty() else _active_lanes[lane_idx % _active_lanes.size()]
	e.setup(enemy_id, lane_pts, wave_scale, _state, _vfx_layer)
	if split_child:
		e.gold_reward = 3
	if custom_pos != Vector2.INF:
		e.position = custom_pos + Vector2(randf_range(-28, 28), randf_range(-22, 22))
		e._wp_idx = maxi(1, custom_wp)
	e.add_to_group("enemies")
	e.died.connect(_on_enemy_died)
	e.reached_castle.connect(_on_enemy_reached_castle)
	e.boss_summon_requested.connect(_on_boss_summon)
	e.boss_silence_requested.connect(_on_boss_silence)
	e.enemy_split_requested.connect(_on_enemy_split)
	e.tower_hex_requested.connect(_on_tower_hex)
	_entities_layer.add_child(e)
	if e.is_boss and not split_child:
		_audio.play_boss_entrance()
		_camera.add_trauma(0.55)
		_hud.show_boss_entrance_banner(e.display_name, str(GameData.ENEMIES[enemy_id].get("counter", "")))

func _on_enemy_split(pos: Vector2, wp_idx: int, waypoints: Array[Vector2], child_type: String, count: int) -> void:
	_audio.play("acid_splash", -7.0, 0.10)
	_state.wave_enemies_total += count
	for _i in count:
		_spawn_enemy(child_type, 0, pos, wp_idx, waypoints, true)

func _on_tower_hex(pos: Vector2, radius: float, duration: float) -> void:
	var best_t: TowerEntity = null
	var best_d: float = radius
	for t_raw in _pad_towers.values():
		var t: TowerEntity = t_raw as TowerEntity
		if is_instance_valid(t) and t.silence_timer <= 0.1:
			var d: float = t.position.distance_to(pos)
			if d < best_d:
				best_d = d
				best_t = t
	if best_t != null:
		best_t.apply_silence(duration)
		_audio.play("rune_pulse", -6.0, 0.08, 0.72)
		VfxBurst.spawn_lightning_chain(_vfx_layer, [pos + Vector2(0, -34), best_t.position + Vector2(0, -56)], Color(0.76, 0.30, 1.0))
		VfxBurst.spawn_popup(_vfx_layer, best_t.position + Vector2(0, -96), Loc.t("LANETLENDİ!", "HEXED!"), Color(0.84, 0.44, 1.0), 18, true)

func _on_boss_summon(pos: Vector2, wp_idx: int, waypoints: Array[Vector2], enemy_type: String, count: int) -> void:
	_audio.play("rune_pulse", -4.0, 0.12)
	_state.wave_enemies_total += count
	for _i in count:
		_spawn_enemy(enemy_type, 0, pos, wp_idx, waypoints)

func _on_boss_silence(pos: Vector2, radius: float, duration: float) -> void:
	_audio.play("base_hit", -4.0, 0.1)
	_camera.add_trauma(0.55)
	_camera.add_kick(Vector2(0.0, 1.0), 16.0)
	for t in _pad_towers.values():
		if is_instance_valid(t) and t.position.distance_to(pos) <= radius:
			t.apply_silence(duration)

func _trigger_hitstop(duration_sec: float = 0.055) -> void:
	# E5: Overlapping-safe hit-stop ID pattern (game-feel skill!)
	if not is_inside_tree():
		return
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	_hitstop_active = true
	Engine.time_scale = 0.08
	var tm := get_tree().create_timer(duration_sec, true, false, true)
	tm.timeout.connect(func():
		if my_id != _hit_stop_id:
			return
		_hitstop_active = false
		if not _state.is_in_menu:
			Engine.time_scale = _state.game_speed
	)

func _on_enemy_died(e: EnemyEntity, gold_reward: int) -> void:
	_state.enemies_killed += 1
	_save.total_kills_all_time += 1
	var st: Dictionary = _state.register_kill_streak()
	var streak_cnt: int = int(st["streak"])
	var bonus_pct: int = int(st["bonus_pct"])
	var is_milestone: bool = bool(st["milestone"])
	var total_reward := maxi(1, int(round(float(gold_reward) * (1.0 + float(bonus_pct) / 100.0))))
	_state.add_gold(total_reward)

	# Ascending harmonic coin chime as kill streak climbs!
	var coin_pitch := clampf(1.0 + float(mini(streak_cnt, 24)) * 0.022, 1.0, 1.52)
	_audio.play("coin", -11.5, 0.05, coin_pitch)

	var epos: Vector2 = e.position if (e != null and is_instance_valid(e)) else _active_castle_pos
	if e != null and e.is_boss:
		_boss_killed_this_wave = true
		_trigger_hitstop(0.06)
		_camera.add_trauma(0.75)
		_camera.add_kick(Vector2(0.0, -1.0), 22.0)
		_audio.play("card_pick", -3.0, 0.03)
		VfxBurst.spawn_ring(_vfx_layer, epos, 210.0, Color(1.0, 0.88, 0.24, 0.96), 0.55, 7.5)
		VfxBurst.spawn_popup(_vfx_layer, epos + Vector2(0, -56), "%s +%dg!" % [Loc.t("BOSS YOK EDİLDİ!", "BOSS SLAIN!"), total_reward], Color(1.0, 0.92, 0.28), 26, true)
	elif e != null and e.is_golden:
		_audio.play("upgrade", -5.0, 0.04, 1.18)
		_camera.add_trauma(0.32)
		VfxBurst.spawn_popup(_vfx_layer, epos + Vector2(0, -34), "+%dg %s!" % [total_reward, Loc.t("HAZİNE", "JACKPOT")], Color(1.0, 0.94, 0.24), 23, true)
	else:
		var pop_txt := ("+%dg" % total_reward) if bonus_pct <= 0 else ("+%dg (+%d%%)" % [total_reward, bonus_pct])
		VfxBurst.spawn_popup(_vfx_layer, epos + Vector2(0, -18), pop_txt, Color(1.0, 0.92, 0.32) if bonus_pct > 0 else Color(1.0, 0.86, 0.28), 18, false)

	if is_milestone and bonus_pct > 0:
		_audio.play("upgrade", -6.0, 0.04, 1.0 + float(bonus_pct) * 0.009)
		VfxBurst.spawn_popup(_vfx_layer, epos + Vector2(0, -70), "★ %dx %s! +%d%% %s" % [streak_cnt, Loc.t("SERİ", "STREAK"), bonus_pct, Loc.t("ALTIN", "GOLD")], Color(1.0, 0.72, 0.18), 22, true)

func _on_enemy_reached_castle(_e: EnemyEntity, lives_dmg: int) -> void:
	_state.leaked_this_wave = true
	_state.damage_castle(lives_dmg)
	_audio.play("base_hit", -3.0, 0.05)
	_camera.add_trauma(0.72)
	_camera.add_kick(Vector2(1.0, 0.0), 22.0)
	if _castle_sprite != null and is_instance_valid(_castle_sprite):
		if _castle_shake_tween != null and _castle_shake_tween.is_valid():
			_castle_shake_tween.kill()
		var c_base := _active_castle_pos
		_castle_sprite.position = c_base
		_castle_shake_tween = create_tween()
		_castle_shake_tween.tween_property(_castle_sprite, "modulate", Color(1.5, 0.45, 0.40), 0.06)
		_castle_shake_tween.parallel().tween_property(_castle_sprite, "position", c_base + Vector2(12.0, 0.0), 0.06)
		_castle_shake_tween.tween_property(_castle_sprite, "position", c_base + Vector2(-10.0, 0.0), 0.06)
		_castle_shake_tween.tween_property(_castle_sprite, "position", c_base, 0.12)
		_castle_shake_tween.parallel().tween_property(_castle_sprite, "modulate", Color.WHITE, 0.18)
	VfxBurst.spawn_ring(_vfx_layer, _active_castle_pos, 145.0, Color(1.0, 0.25, 0.22, 0.92), 0.45, 7.0)
	VfxBurst.spawn_popup(_vfx_layer, _active_castle_pos + Vector2(0, -100), "-%d %s!" % [lives_dmg, Loc.t("CAN", "HP")], Color(1.0, 0.28, 0.25), 26, true)

func _process(delta: float) -> void:
	var t_now := Time.get_ticks_msec() * 0.0025
	for psp in _portal_sprites:
		if is_instance_valid(psp):
			psp.modulate = Color(1.0, 0.92 + 0.08 * sin(t_now * 2.0), 0.92 + 0.08 * cos(t_now * 2.0))

	if _state.is_in_menu or _state.is_game_over:
		return

	_state.tick_traps(delta)
	_state.tick_streak(delta)
	_update_hover_and_drag_preview()

	# Refresh selected tower live DPS display every 0.35s
	if _selected_tower != null and is_instance_valid(_selected_tower):
		_insp_refresh_t += delta
		if _insp_refresh_t >= 0.35:
			_insp_refresh_t = 0.0
			_refresh_selected_inspector()

	if _state.wave_active:
		_wave_elapsed += delta
		while not _spawn_queue.is_empty() and float(_spawn_queue[0]["time"]) <= _wave_elapsed:
			var item: Dictionary = _spawn_queue.pop_front()
			_spawn_enemy(item["type"], int(item["lane"]))

		var active_enemies := get_tree().get_nodes_in_group("enemies")
		# E14: Live Remaining Enemies Counter + Wave Progress Bar
		_state.wave_enemies_remaining = _spawn_queue.size() + active_enemies.size()
		_hud.update_wave_progress(_state.wave_enemies_remaining, _state.wave_enemies_total)

		# E8 (Top-HUD Boss Health Bar) & E2 (Enemy Hover Tooltip)
		var active_boss: EnemyEntity = null
		var hovered_enemy: EnemyEntity = null
		var best_hover_d: float = 52.0
		var allow_hover := not _hud.is_any_modal_open() and not _dock_dragging and not _pad_dragging
		for e_node in active_enemies:
			var en: EnemyEntity = e_node as EnemyEntity
			if is_instance_valid(en) and not en.is_dead:
				if en.is_boss and (active_boss == null or en.max_hp > active_boss.max_hp):
					active_boss = en
				if allow_hover:
					var hd: float = (en.position + Vector2(0.0, -28.0)).distance_to(_mouse_world)
					if hd < best_hover_d:
						best_hover_d = hd
						hovered_enemy = en
		_hud.update_boss_bar(active_boss)
		if hovered_enemy != null:
			_hud.update_enemy_hover(hovered_enemy, _world_to_screen(hovered_enemy.position + Vector2(0.0, -76.0)))
		else:
			_hud.update_enemy_hover(null, Vector2.ZERO)

		if _spawn_queue.is_empty() and active_enemies.is_empty():
			_on_wave_cleared()
	else:
		_hud.update_boss_bar(null)
		_hud.update_enemy_hover(null, Vector2.ZERO)
		if _state.current_wave > 0 and (_state.is_endless or _state.current_wave < _state.level_waves_total) and not _hud.is_any_modal_open():
			if _early_call_timer > 0.0:
				_early_call_timer = maxf(0.0, _early_call_timer - delta)
				var eb := _calc_early_call_gold()
				_portal_banner.update_early_bonus(eb, _early_call_timer / EARLY_CALL_WINDOW)
				_hud.update_wave_countdown(_state.current_wave + 1, _early_call_timer, eb)
				if _early_call_timer <= 0.0:
					_start_next_wave()
					return
			if _state.auto_wave:
				_auto_wave_timer -= delta
				if _auto_wave_timer <= 0.0:
					_start_next_wave()

func _on_wave_cleared() -> void:
	_state.wave_active = false
	_current_wave_has_boss = false
	_hud.update_boss_bar(null)
	_hud.update_wave_progress(0, 0)
	_refresh_selected_inspector()
	if _state.is_endless and _state.endless_slot >= 0 and _save != null:
		_save.record_endless_wave(_state.endless_slot, _state.current_wave)
	var base_bonus := 18 + _state.current_wave * 3
	var is_perfect := not _state.leaked_this_wave
	var perfect_bonus := (12 + _state.current_wave * 2) if is_perfect else 0
	var interest_bonus := mini(20, int(floor(float(_state.gold) * 0.03)))
	var total_bonus := base_bonus + perfect_bonus + interest_bonus
	if is_perfect:
		_state.perfect_waves += 1
	_state.add_gold(total_bonus)
	_audio.play("card_pick" if is_perfect else "upgrade", -4.5, 0.04)
	_audio.play_music("battle")

	# Celebratory Castle Coin Fountain & Reward Breakdown Popup!
	var castle_pop_x := minf(_active_castle_pos.x - 190.0, 2120.0)
	VfxBurst.spawn_gold_fountain(_vfx_layer, _active_castle_pos + Vector2(-46, -42), 12 if is_perfect else 6, is_perfect)
	if is_perfect:
		VfxBurst.spawn_ring(_vfx_layer, _active_castle_pos, 165.0, Color(1.0, 0.88, 0.26, 0.92), 0.50, 5.5)
		VfxBurst.spawn_popup(_vfx_layer, Vector2(castle_pop_x, _active_castle_pos.y - 125.0), "★ %s +%dg!" % [Loc.t("KUSURSUZ DALGA!", "PERFECT WAVE!"), total_bonus], Color(1.0, 0.92, 0.30), 24, true)
	else:
		VfxBurst.spawn_popup(_vfx_layer, Vector2(castle_pop_x + 30.0, _active_castle_pos.y - 110.0), "%s +%dg" % [Loc.t("DALGA TEMİZ!", "WAVE CLEAR!"), total_bonus], Color(0.58, 0.98, 0.54), 21, true)
	if interest_bonus > 0:
		VfxBurst.spawn_popup(_vfx_layer, Vector2(castle_pop_x + 70.0, _active_castle_pos.y - 80.0), "+%dg %s" % [interest_bonus, Loc.t("Faiz", "Interest")], Color(0.95, 0.84, 0.42), 17, false)

	if not _state.is_endless and _state.current_wave >= _state.level_waves_total:
		_state.is_game_over = true
		_state.game_ended.emit(true)
		return

	var next_wcfg: Dictionary = GameData.get_wave_config(_state.current_wave_set, _state.current_wave, _state.is_endless)
	var next_title: String = str(next_wcfg["title"])
	_state.wave_changed.emit(_state.current_wave, _state.level_waves_total, Loc.t("Sıradaki: ", "Next: ") + next_title, false)
	_early_call_timer = EARLY_CALL_WINDOW
	_refresh_portal_preview()
	_auto_wave_timer = 2.6

	# Strategic Draft Card Cadence: Wave 1 + every 2 waves (W1, W3, W5...) OR instant celebration card after any Boss Kill!
	if _state.current_wave % 2 == 1 or _boss_killed_this_wave:
		var cards := _state.roll_draft_cards()
		_state.card_draft_requested.emit(cards)

func _find_pad_near(pos: Vector2, radius: float = 78.0) -> int:
	var best_idx := -1
	var best_d := radius
	for i in _active_pads.size():
		var d := pos.distance_to(_active_pads[i])
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx

func _update_hover_and_drag_preview() -> void:
	_mouse_world = get_global_mouse_position()
	_hovered_pad = _find_pad_near(_mouse_world, 78.0)

	if _pad_press_idx >= 0 and not _pad_dragging and not _state.wave_active:
		if _mouse_world.distance_to(_pad_press_pos) > 8.0 and _pad_towers.has(_pad_press_idx):
			_pad_dragging = true
			_hud.radial_wheel.close_wheel()
			var src_t: TowerEntity = _pad_towers[_pad_press_idx]
			src_t.modulate.a = 0.42
			_setup_ghost_for_tower(src_t.tower_id, src_t.level)

	var active_drag_src: TowerEntity = null
	if _pad_dragging and _pad_towers.has(_pad_press_idx):
		active_drag_src = _pad_towers[_pad_press_idx]
		_drag_ghost.visible = true
		var snap := _active_pads[_hovered_pad] if _hovered_pad >= 0 else _mouse_world
		_drag_ghost.position = snap + Vector2(0.0, -46.0)
	elif _dock_dragging and not _dock_drag_id.is_empty():
		var outside_dock := not _hud.is_point_in_dock(get_viewport().get_mouse_position())
		_drag_ghost.visible = outside_dock
		var snap := _active_pads[_hovered_pad] if _hovered_pad >= 0 else _mouse_world
		_drag_ghost.position = snap + Vector2(0.0, -46.0)
	else:
		_drag_ghost.visible = false

	var active_merge_src: TowerEntity = active_drag_src if active_drag_src != null else _click_merge_source
	var effective_build_id := _dock_drag_id if (_dock_dragging and _drag_ghost.visible) else _build_tower_id

	for i in _pad_nodes.size():
		var sp := _pad_nodes[i]
		if i == _hovered_pad and not _pad_towers.has(i) and (not effective_build_id.is_empty() or active_drag_src != null):
			sp.modulate = Color(1.28, 1.32, 0.92)
		elif i == _hovered_pad:
			sp.modulate = Color(1.12, 1.12, 1.05)
		else:
			sp.modulate = Color.WHITE

	_preview_layer.update_preview(
		_active_pads, effective_build_id, _active_trap_id, _hovered_pad,
		_mouse_world, _pad_towers, _state, active_merge_src, active_drag_src != null
	)

func _input(event: InputEvent) -> void:
	if _state.is_in_menu or _state.is_game_over:
		return

	# Intercept SPACE before Godot GUI focus can accidentally trigger a clicked tower button!
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if not _hud.is_any_modal_open() and not _hud._draft_overlay.visible:
			get_viewport().set_input_as_handled()
			_start_next_wave()
			return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _dock_dragging:
			var tid := _dock_drag_id
			var was_outside := not _hud.is_point_in_dock(event.position)
			_dock_drag_id = ""
			_dock_dragging = false
			_drag_ghost.visible = false
			if was_outside:
				var drop_pad := _find_pad_near(get_global_mouse_position(), 88.0)
				if drop_pad >= 0:
					if not _pad_towers.has(drop_pad):
						_try_build_tower(drop_pad, tid)
					else:
						_try_dock_merge(drop_pad, tid)
					_build_tower_id = ""
					_hud.highlight_build_tower("")
			return

		if _pad_press_idx >= 0:
			var src_idx := _pad_press_idx
			var was_dragging := _pad_dragging
			_pad_press_idx = -1
			_pad_dragging = false
			_drag_ghost.visible = false
			if _pad_towers.has(src_idx) and is_instance_valid(_pad_towers[src_idx]):
				_pad_towers[src_idx].modulate.a = 1.0
			if was_dragging:
				var drop_pad := _find_pad_near(get_global_mouse_position(), 92.0)
				if drop_pad >= 0 and drop_pad != src_idx:
					_execute_pad_drop(src_idx, drop_pad)
			elif _pad_towers.has(src_idx):
				_select_tower(_pad_towers[src_idx], true)
			return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _hud.is_any_modal_open():
				if _hud._recipe_overlay.visible: _hud.toggle_recipe_book()
				else: _hud.modals.close_all()
			elif _state.is_in_menu and _has_active_battle and not _state.is_game_over:
				_on_resume_active_battle()
			elif not _state.is_in_menu and not _state.is_game_over:
				if not _build_tower_id.is_empty() or not _active_trap_id.is_empty() or _hud.radial_wheel.visible:
					_cancel_all_modes()
				else:
					_hud.modals.toggle_pause_settings(true)
			return

	if _state.is_in_menu or _state.is_game_over:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action("toggle_recipes"):
			_hud.toggle_recipe_book()
			return
		if event.is_action("toggle_bestiary"):
			if _hud.modals.is_any_open(): _hud.modals.close_all()
			else: _hud.modals.open_bestiary()
			return
		if event.is_action("toggle_help"):
			_hud.modals.open_help(true)
			return
		if _hud.is_any_modal_open():
			return
		# E10b: Speed toggle hotkey (F / Tab)
		if event.is_action("cycle_speed"):
			_on_cycle_speed()
			return
		# E16: Selected tower quick shortcuts (U Upgrade, T Target, Del/Backspace Sell)
		if event.is_action("tower_upgrade"):
			_on_upgrade_selected_tower()
			return
		if event.is_action("tower_target"):
			_on_cycle_selected_target()
			return
		if event.is_action("tower_sell"):
			_hud.trigger_sell_shortcut()
			return
		if event.is_action("trap_spikes"):
			_on_select_trap("spikes")
			return
		if event.is_action("trap_lightning"):
			_on_select_trap("lightning")
			return
		if event.is_action("trap_barricade"):
			_on_select_trap("barricade")
			return
		if event.is_action("start_wave"):
			_start_next_wave()
			return
		for ti in 9:
			if event.is_action("tower_%d" % (ti + 1)):
				_on_select_build_tower(GameData.TOWER_ORDER[ti])
				return

	if _hud.is_any_modal_open():
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_all_modes()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_world_press(get_global_mouse_position())

func _handle_world_press(pos: Vector2) -> void:
	# 0. Clicking the Portal Wave Preview Banner launches next wave immediately (#10)!
	if _portal_banner.visible and _portal_banner.hit_test(pos):
		_start_next_wave()
		return

	# 1. Deploy Active Trap
	if not _active_trap_id.is_empty():
		_deploy_trap(_active_trap_id, pos)
		_active_trap_id = ""
		_hud.highlight_trap("")
		return

	var clicked_pad := _find_pad_near(pos, 78.0)

	# 2. One-click Merge Mode
	if _click_merge_source != null and is_instance_valid(_click_merge_source):
		if clicked_pad >= 0 and _pad_towers.has(clicked_pad):
			var dst_t: TowerEntity = _pad_towers[clicked_pad]
			if _click_merge_source.get_merge_info(dst_t)["valid"]:
				var src_idx := _click_merge_source.pad_index
				_click_merge_source = null
				_execute_pad_drop(src_idx, clicked_pad)
				return
		_click_merge_source = null
		_refresh_selected_inspector()

	# 3. Clicked on a Pad
	if clicked_pad >= 0:
		if _pad_towers.has(clicked_pad):
			if _state.wave_active:
				_select_tower(_pad_towers[clicked_pad], false)
				return
			_pad_press_idx = clicked_pad
			_pad_press_pos = pos
			_pad_dragging = false
			return
		if _state.wave_active:
			_notify_wave_tower_locked(_active_pads[clicked_pad])
			return
		if not _build_tower_id.is_empty():
			_try_build_tower(clicked_pad, _build_tower_id)
			return
		# Open Radial Build Wheel right around empty pad (#14)!
		_deselect_tower()
		_hud.radial_wheel.open_build_wheel(_world_to_screen(_active_pads[clicked_pad]), clicked_pad)
		return

	_hud.radial_wheel.close_wheel()
	_deselect_tower()

func _try_build_tower(pad_idx: int, tid: String) -> void:
	if _state.wave_active:
		_notify_wave_tower_locked(_active_pads[pad_idx])
		return
	if not _state.is_tower_allowed(tid):
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -32), Loc.t("BU MEYDAN OKUMADA KİLİTLİ!", "LOCKED IN THIS CHALLENGE!"), Color(1.0, 0.42, 0.34), 18, true)
		return
	if _state.max_towers > 0 and _pad_towers.size() >= _state.max_towers:
		_audio.play("base_hit", -15.0, 0.04, 1.38)
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -42), Loc.t("MAKS %d KULE! (BİRLEŞTİREREK GÜÇLEN)", "MAX %d TOWERS! (MERGE TO POWER UP)") % _state.max_towers, Color(1.0, 0.56, 0.24), 18, true)
		return
	var cost: int = int(GameData.TOWERS[tid]["cost"])
	if not _state.spend_gold(cost):
		VfxBurst.spawn_popup(_vfx_layer, _active_pads[pad_idx] + Vector2(0, -32), "Yetersiz Altın!", Color(1.0, 0.35, 0.30), 19, false)
		return
	var tower := TowerEntity.new()
	tower.position = _active_pads[pad_idx]
	tower.setup(tid, pad_idx, _state, _audio, _vfx_layer, _proj_layer, _camera)
	_entities_layer.add_child(tower)
	_pad_towers[pad_idx] = tower
	_audio.play("build", -4.5, 0.06)
	VfxBurst.spawn_ring(_vfx_layer, tower.position, 68.0, GameData.TOWERS[tid]["color"], 0.32, 4.0)
	_recompute_rune_auras()
	_state.update_synergies(_pad_towers.values())
	_hud.refresh_challenge_ui(_pad_towers.size())
	_select_tower(tower)

func _deploy_trap(tid: String, pos: Vector2) -> void:
	if not _state.is_trap_ready(tid):
		return
	var tcost: int = int(GameData.TRAPS[tid].get("cost", 0))
	if tcost > 0 and not _state.spend_gold(tcost):
		_audio.play("base_hit", -14.0, 0.04, 1.35)
		VfxBurst.spawn_popup(_vfx_layer, pos + Vector2(0, -32), Loc.t("Yetersiz Altın! (%dg)", "Need %dg!") % tcost, Color(1.0, 0.40, 0.32), 18, false)
		return
	_state.trigger_trap_cooldown(tid)

	if tid == "lightning":
		VfxBurst.spawn_sky_lightning(_vfx_layer, pos, 2.0)
		VfxBurst.spawn_sky_lightning(_vfx_layer, pos + Vector2(-48, 18), 1.55)
		VfxBurst.spawn_sky_lightning(_vfx_layer, pos + Vector2(48, 14), 1.55)
		VfxBurst.spawn_ring(_vfx_layer, pos, 180.0, Color(0.45, 0.84, 1.0, 0.95), 0.42, 6.0)
		_audio.play("lightning_zap", -2.0, 0.05)
		_audio.play("boom", -6.0, 0.06)
		_camera.add_trauma(0.68)
		_camera.add_kick(Vector2(0.0, 1.0), 20.0)
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyEntity and not node.is_dead:
				var en: EnemyEntity = node
				if en.position.distance_to(pos) <= 180.0:
					en.reveal_stealth()
					en.take_damage(175.0 * _state.dmg_mult, 0.85, "lightning", true)
					if not en.is_dead:
						en.apply_stun(1.4)
		return

	var snap_pos := _nearest_road_point(pos)
	var trap := TrapEntity.new()
	trap.setup(tid, snap_pos, _state, _audio, _vfx_layer, _camera)
	trap.add_to_group("traps")
	_entities_layer.add_child(trap)

func _nearest_road_point(p: Vector2) -> Vector2:
	var first_lane: Array = _active_lanes[0]
	var best_pt: Vector2 = first_lane[0]
	var best_d := 1.0e9
	for lane in _active_lanes:
		for i in range(lane.size() - 1):
			var pt: Vector2 = Geometry2D.get_closest_point_to_segment(p, lane[i], lane[i + 1])
			var d: float = p.distance_to(pt)
			if d < best_d:
				best_d = d
				best_pt = pt
	return best_pt

func _run_visual_verification_capture() -> void:
	var out_dir := "C:/Users/Bilgi_Islem_2/.gemini/antigravity/brain/f92b6c63-e880-474b-80b1-f83436cd617f/scratch/godot_shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var saved_hybrids := _save.discovered_hybrids.duplicate()

	# Shot 18: 1-3 Ork Kampı Baskını (Painted Enemy Orc Base + Twin Bridges!)
	_on_level_selected(0, 2)
	_state.add_gold(1500)
	_try_build_tower(0, "fire_tower")
	_try_build_tower(1, "ice_tower")
	_try_build_tower(2, "lightning_tower")
	_try_build_tower(3, "ballista_tower")
	_deselect_tower()
	_spawn_enemy("orc_raider", 0)
	_spawn_enemy("wolf_rider", 1)
	_spawn_enemy("orc_warlord_boss", 0)
	_state.wave_active = true
	for _i in 28: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/18_r1_3_orccamp.png")

	# Shot 19: 1-4 Üçlü Geçit Kavşağı (3-Lane Converging Plaza!)
	_on_level_selected(0, 3)
	_state.add_gold(1500)
	_try_build_tower(1, "catapult_tower")
	_try_build_tower(4, "acid_tower")
	_try_build_tower(6, "lightning_tower")
	_try_build_tower(7, "ice_tower")
	_deselect_tower()
	_spawn_enemy("goblin_scout", 0)
	_spawn_enemy("skeleton_warrior", 1)
	_spawn_enemy("armored_orc", 2)
	_state.wave_active = true
	for _i in 28: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/19_r1_4_trilane.png")

	# Shot 20: 2-5 Volkan Lordu'nun Kalesi (Boss Enemy Citadel + Figure-8 Lava Lanes!)
	_on_level_selected(1, 4)
	_state.add_gold(1500)
	_try_build_tower(0, "ice_tower")
	_try_build_tower(1, "ballista_tower")
	_try_build_tower(2, "acid_tower")
	_try_build_tower(4, "lightning_tower")
	_deselect_tower()
	_spawn_enemy("obsidian_brute", 0)
	_spawn_enemy("magma_hound", 1)
	_spawn_enemy("volcano_overlord", 0)
	_state.wave_active = true
	for _i in 28: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/20_r2_5_caldera.png")

	# Shot 21: 3-5 Buz Kralı'nın Kalesi (Twin-Gated Ice Citadel + Crystal X-Arena!)
	_on_level_selected(2, 4)
	_state.add_gold(1500)
	_try_build_tower(0, "fire_tower")
	_try_build_tower(1, "ballista_tower")
	_try_build_tower(3, "acid_tower")
	_try_build_tower(8, "lightning_tower")
	_deselect_tower()
	_spawn_enemy("frost_goblin", 0)
	_spawn_enemy("ice_troll", 1)
	_spawn_enemy("frost_king_boss", 0)
	_state.wave_active = true
	for _i in 28: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/21_r3_5_frostcitadel.png")

	# Shot 26: v1.0.3 UNIFIED MEDIEVAL UI — Main Menu (Carved Oak + Royal Parchment Ribbon + Forged Bronze Buttons)
	_hud.show_main_menu(true)
	for _i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/26_v103_main_menu.png")

	# Shot 27: v1.0.3 UNIFIED MEDIEVAL UI — Campaign Region Selection
	_hud.show_campaign_map(true)
	for _i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/27_v103_campaign_map.png")

	# Shot 24: v1.0.3 FULL MEDIEVAL HUD OVERHAUL — Floating Stone/Oak Clusters + Spell Icons + Parchment Wave Scroll + Unified 9 Towers!
	_on_level_selected(0, 3) # 1-4 Three-Lane Crossroads!
	_state.current_wave = 2
	_early_call_timer = 11.5
	_refresh_portal_preview()
	_state.add_gold(2000)
	_try_build_tower(0, "stone_outpost")
	_try_build_tower(1, "fire_tower")
	_try_build_tower(2, "catapult_tower")
	_try_build_tower(4, "seismic_tower")
	_try_build_tower(6, "lightning_tower")
	_try_build_tower(7, "ice_tower")
	_select_tower(_pad_towers[1])
	_hud.announce_wave(1, "Ork Öncüleri")
	for _i in 18: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/24_v102_hud_chevrons_earlycall.png")

	# Shot 25: v1.0.2 COMBAT WEAPONS & SHADERS — Volcano Citadel + Mid-Air Weapon Trails + Muzzle Flash + Shielded Boss GPU Outline + Gate Embers!
	_on_level_selected(1, 4) # 2-5 Volcano Overlord Citadel!
	_state.add_gold(2200)
	_try_build_tower(0, "fire_tower")
	_try_build_tower(1, "ice_tower")
	_try_build_tower(2, "acid_tower")
	_try_build_tower(3, "ballista_tower")
	_try_build_tower(7, "catapult_tower")
	_try_build_tower(8, "seismic_tower")
	_select_tower(_pad_towers[0])
	_spawn_enemy("volcano_overlord", 0)
	_spawn_enemy("obsidian_brute", 1)
	_spawn_enemy("magma_hound", 0)
	_spawn_enemy("ash_imp", 1)
	_state.wave_active = true
	_road_chevrons.visible = false
	_portal_banner.hide_preview()
	for _i in 45: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/25_v102_shaders_boss_shield.png")

	# Shot 28: v1.0.4 ENGLISH MODE + RETURN TO BATTLE FROM REGIONS!
	Loc.set_lang("en")
	_hud._on_language_toggled()
	_on_return_to_campaign_map()
	for _i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/28_v104_en_campaign_resume.png")
	_on_resume_active_battle()
	for _i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/29_v104_en_battle_hud.png")
	Loc.set_lang("tr")
	_hud._on_language_toggled()

	# Shot 32: v1.0.6 DOPAMINE REWARDS — Kill Streak Pill + Golden Treasure Enemy + Bouncing Gold Coin Fountain + Combo Callout!
	_on_level_selected(0, 3)
	_state.add_gold(2000)
	_try_build_tower(0, "fire_tower")
	_try_build_tower(1, "ice_tower")
	_try_build_tower(2, "lightning_tower")
	_try_build_tower(4, "acid_tower")
	_deselect_tower()
	_state.wave_active = true
	_road_chevrons.visible = false
	_portal_banner.hide_preview()
	for _k in 14:
		_state.register_kill_streak()
	_spawn_enemy("orc_raider", 0)
	var en_list := get_tree().get_nodes_in_group("enemies")
	if not en_list.is_empty():
		var ge: EnemyEntity = en_list[en_list.size() - 1]
		ge.is_golden = true
		ge._shader_mat.set_shader_parameter("outline_strength", 0.96)
		ge._shader_mat.set_shader_parameter("outline_px", 2.8)
		ge._shader_mat.set_shader_parameter("outline_color", Color(1.0, 0.88, 0.22))
		ge.position = Vector2(980, 560)
		VfxBurst.spawn_gold_fountain(_vfx_layer, Vector2(1260, 590), 14, true)
		VfxBurst.spawn_ring(_vfx_layer, Vector2(1260, 590), 125.0, Color(1.0, 0.88, 0.22, 0.95), 0.48, 5.5)
		VfxBurst.spawn_popup(_vfx_layer, Vector2(1220, 530), "+48g HAZİNE!", Color(1.0, 0.94, 0.24), 24, true)
		VfxBurst.spawn_popup(_vfx_layer, Vector2(1060, 470), "BUZ KIRILDI! +5g", Color(0.52, 0.96, 1.0), 20, true)
		VfxBurst.spawn_popup(_vfx_layer, Vector2(minf(_active_castle_pos.x - 190.0, 2120.0), _active_castle_pos.y - 125.0), "★ KUSURSUZ DALGA! +78g!", Color(1.0, 0.92, 0.30), 24, true)
	for _i in 12: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/32_v106_dopamine_rewards.png")

	# Shot 33: v1.0.7 ICON-RICH ANIMATED VICTORY SHOWCASE + MVP TOWER PORTRAIT!
	_state.current_wave = _state.level_waves_total
	_state.enemies_killed = 162
	_state.max_kill_streak = 23
	_state.perfect_waves = 10
	_state.combos_triggered = 119
	_state.total_gold_earned = 2946
	_state.cards_collected = [{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}, {"id": "e"}]
	_hud.show_end_screen(true, {
		"name": "Buzul Ateş Kulesi",
		"sprite": "res://assets/sprites/towers/fire_tower.png",
		"level": 3,
		"damage": 44433,
		"kills": 59,
		"is_hybrid": false,
		"is_infused": true,
		"color": Color(0.48, 0.90, 1.0),
	})
	await get_tree().create_timer(1.25).timeout
	get_viewport().get_texture().get_image().save_png(out_dir + "/33_v107_victory_showcase.png")

	_save.discovered_hybrids = saved_hybrids
	_save.save_data()
	print("VERIFY_V102_DONE:", out_dir)
	get_tree().quit(0)

class _RoadChevrons extends Node2D:
	var _samples: Array[Dictionary] = []
	var _t: float = 0.0

	func set_lanes(lanes: Array) -> void:
		_samples.clear()
		var lane_cols := [
			Color(1.0, 0.84, 0.30),
			Color(0.42, 0.92, 1.0),
			Color(1.0, 0.56, 0.24),
		]
		for li in lanes.size():
			var lane: Array = lanes[li]
			var col: Color = lane_cols[li % lane_cols.size()]
			var accum := 0.0
			var step := 135.0
			for i in range(lane.size() - 1):
				var a: Vector2 = lane[i]
				var b: Vector2 = lane[i + 1]
				var seg := b - a
				var L := seg.length()
				if L < 1.0:
					continue
				var dir := seg / L
				var d := step - fmod(accum, step)
				while d < L:
					_samples.append({"pos": a + dir * d, "ang": dir.angle(), "phase": (accum + d) * 0.008, "col": col})
					d += step
				accum += L
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			_t += delta * 4.4
			queue_redraw()

	func _draw() -> void:
		if not visible:
			return
		for s in _samples:
			var wave := 0.5 + 0.5 * sin(_t - float(s["phase"]))
			var alpha := 0.18 + 0.62 * pow(wave, 2.0)
			var c: Color = s["col"]
			var p: Vector2 = s["pos"]
			var ang: float = float(s["ang"])
			draw_set_transform(p, ang, Vector2.ONE)
			var pts := PackedVector2Array([Vector2(-10, -13), Vector2(8, 0), Vector2(-10, 13)])
			draw_polyline(pts, Color(c.r, c.g, c.b, alpha * 0.45), 9.0, true)
			draw_polyline(pts, Color(1.0, 0.96, 0.78, alpha), 3.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

class _PortalWavePreview extends Node2D:
	var positions: Array[Vector2] = []
	var wave_num: int = 1
	var items: Array[Dictionary] = []
	var trait_badges: Array[Dictionary] = []
	var is_boss_wave: bool = false
	var early_gold: int = 0
	var early_frac: float = 0.0
	var _t: float = 0.0
	var _skull_tex: Texture2D = null
	var _icon_cache: Dictionary = {}

	func show_preview(p_list: Array[Vector2], w_num: int, enemy_items: Array[Dictionary], boss_flag: bool, bonus_g: int = 0, frac: float = 0.0, badges: Array[Dictionary] = []) -> void:
		positions = p_list
		wave_num = w_num
		items = enemy_items
		trait_badges = badges
		is_boss_wave = boss_flag
		early_gold = bonus_g
		early_frac = clampf(frac, 0.0, 1.0)
		if _skull_tex == null and ResourceLoader.exists("res://assets/sprites/ui/icon_early_skull.png"):
			_skull_tex = load("res://assets/sprites/ui/icon_early_skull.png")
		for it in items:
			var sp: String = it["sprite"]
			if not _icon_cache.has(sp) and ResourceLoader.exists(sp):
				_icon_cache[sp] = load(sp)
		visible = true
		queue_redraw()

	func update_early_bonus(bonus_g: int, frac: float) -> void:
		early_gold = bonus_g
		early_frac = clampf(frac, 0.0, 1.0)

	func hide_preview() -> void:
		visible = false

	func hit_test(wpos: Vector2) -> bool:
		for p in positions:
			var c := p + Vector2(65.0, -70.0)
			if c.distance_to(wpos) <= 58.0:
				return true
			if Rect2(c.x + 48.0, c.y - 42.0, 290.0, 84.0).has_point(wpos):
				return true
		return false

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if not visible or positions.is_empty():
			return
		var font := UiTheme.font_display()
		var bob := sin(_t * 4.2) * 5.0
		var ring_col := Color(1.0, 0.28, 0.22) if is_boss_wave else Color(1.0, 0.84, 0.26)

		for idx in positions.size():
			var center := positions[idx] + Vector2(65.0, -70.0 + bob)
			# Glowing Golden Skull Call-Wave Medallion!
			var pulse := 0.82 + 0.18 * sin(_t * 5.0)
			draw_circle(center, 44.0 * pulse, Color(ring_col.r, ring_col.g, ring_col.b, 0.22))
			draw_circle(center, 36.0, Color(0.10, 0.08, 0.07, 0.94))
			draw_arc(center, 36.0, 0.0, TAU, 36, ring_col, 4.0, true)
			if early_frac > 0.01 and idx == 0:
				draw_arc(center, 41.0, -PI * 0.5, -PI * 0.5 + TAU * early_frac, 36, Color(0.45, 0.98, 0.52), 4.5, true)
			if _skull_tex != null:
				draw_texture_rect(_skull_tex, Rect2(center - Vector2(24, 24), Vector2(48, 48)), false)

			if idx == 0:
				var sub_txt := ("+%dg ÇAĞIR" % early_gold) if early_gold > 0 else ("DALGA %d" % wave_num)
				var ssz := font.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
				draw_rect(Rect2(center.x - ssz.x * 0.5 - 7, center.y + 34, ssz.x + 14, 22), Color(0.08, 0.06, 0.06, 0.94))
				draw_rect(Rect2(center.x - ssz.x * 0.5 - 7, center.y + 34, ssz.x + 14, 22), ring_col, false, 1.8)
				draw_string(font, Vector2(center.x - ssz.x * 0.5, center.y + 50), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.92, 0.44))
			else:
				var lane_txt := "%s %d" % [Loc.t("CEPHE", "LANE"), idx + 1]
				var lsz := font.get_string_size(lane_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
				draw_rect(Rect2(center.x - lsz.x * 0.5 - 6, center.y + 34, lsz.x + 12, 20), Color(0.08, 0.06, 0.06, 0.92))
				draw_rect(Rect2(center.x - lsz.x * 0.5 - 6, center.y + 34, lsz.x + 12, 20), ring_col, false, 1.6)
				draw_string(font, Vector2(center.x - lsz.x * 0.5, center.y + 49), lane_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.88, 0.44))
			if idx == 0:

				# Illustrated Enemy Preview Card + E1 Trait Badges strip right next to the skull medallion!
				var show_cnt := mini(items.size(), 4)
				var has_badges := not trait_badges.is_empty()
				var card_w := maxf(210.0, float(show_cnt) * 68.0 + 24.0)
				if has_badges:
					var bw_sum := 18.0
					for tb in trait_badges:
						bw_sum += font.get_string_size(str(tb["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 18.0
					card_w = maxf(card_w, bw_sum)
				var card_h := 112.0 if has_badges else 84.0
				var card_r := Rect2(center.x + 48.0, center.y - 42.0, card_w, card_h)
				draw_rect(card_r, Color(0.09, 0.08, 0.08, 0.94))
				draw_rect(card_r, Color(0.76, 0.62, 0.30), false, 2.5)
				for k in show_cnt:
					var it: Dictionary = items[k]
					var sx := card_r.position.x + 12.0 + float(k) * 68.0
					var sy := card_r.position.y + 6.0
					var tex: Texture2D = _icon_cache.get(it["sprite"], null)
					if tex != null:
						draw_texture_rect(tex, Rect2(sx, sy, 52.0, 52.0), false, it["tint"])
					var cnt_txt := "x%d" % int(it["count"])
					var c_col := Color(1.0, 0.38, 0.30) if bool(it["boss"]) else (Color(0.50, 0.92, 1.0) if bool(it["flying"]) else Color(1.0, 0.94, 0.78))
					draw_string(font, Vector2(sx + 14.0, sy + 72.0), cnt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c_col)
				if has_badges:
					var bx := card_r.position.x + 10.0
					var by := card_r.position.y + 84.0
					for tb in trait_badges:
						var tlbl: String = str(tb["label"])
						var tcol: Color = tb["col"]
						var tw_sz := font.get_string_size(tlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12.0
						if bx + tw_sz > card_r.end.x - 6.0:
							break
						draw_rect(Rect2(bx, by, tw_sz, 20.0), Color(tcol.r * 0.22, tcol.g * 0.22, tcol.b * 0.24, 0.94))
						draw_rect(Rect2(bx, by, tw_sz, 20.0), tcol, false, 1.4)
						draw_string(font, Vector2(bx + 6.0, by + 14.0), tlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tcol.lightened(0.25))
						bx += tw_sz + 6.0

class _PlacementPreview extends Node2D:
	var pads: Array[Vector2] = []
	var build_id: String = ""
	var trap_id: String = ""
	var pad_idx: int = -1
	var mouse_pos := Vector2.ZERO
	var valid_pad: bool = false
	var can_afford: bool = true
	var range_val: float = 0.0
	var preview_col := Color.WHITE
	var merge_highlights: Array[Dictionary] = []
	var drag_tether_from := Vector2.INF
	var drag_tether_to := Vector2.INF
	var drag_tether_col := Color(0.45, 0.94, 1.0)

	func update_preview(p_list: Array[Vector2], b_id: String, t_id: String, p_idx: int, m_pos: Vector2, pad_towers: Dictionary, gs: GameState, merge_src: TowerEntity, show_move_swap: bool) -> void:
		pads = p_list
		build_id = b_id
		trap_id = t_id
		pad_idx = p_idx
		mouse_pos = m_pos
		merge_highlights.clear()
		drag_tether_from = Vector2.INF
		drag_tether_to = Vector2.INF
		var force_swap := Input.is_key_pressed(KEY_SHIFT)

		if merge_src != null and is_instance_valid(merge_src):
			if show_move_swap:
				drag_tether_from = merge_src.position + Vector2(0, -36)
				drag_tether_to = pads[p_idx] if p_idx >= 0 else m_pos
				drag_tether_col = Color(0.62, 0.80, 1.0) if force_swap else Color(0.45, 0.96, 1.0)
			for i in pads.size():
				if i == merge_src.pad_index:
					continue
				if pad_towers.has(i) and is_instance_valid(pad_towers[i]):
					var dst: TowerEntity = pad_towers[i]
					if force_swap and show_move_swap:
						if gs.wave_active:
							if i == p_idx:
								merge_highlights.append({"pos": pads[i], "col": Color(1.0, 0.34, 0.28), "label": Loc.t("DALGA AKTİF • KİLİTLİ", "WAVE ACTIVE • LOCKED"), "sub": ""})
								drag_tether_col = Color(1.0, 0.34, 0.28)
						else:
							merge_highlights.append({"pos": pads[i], "col": Color(0.62, 0.80, 1.0), "label": Loc.t("⇄ YER DEĞİŞTİR [Shift]", "⇄ SWAP [Shift]") if i == p_idx else "", "sub": ""})
					else:
						var minfo := merge_src.get_merge_info(dst)
						if minfo["valid"]:
							var mcost: int = int(minfo.get("cost", 0))
							var affordable := gs.gold >= mcost
							var mcol: Color = minfo["color"] if affordable else Color(1.0, 0.34, 0.28)
							var show_lbl: String = minfo["label"] if (i == p_idx or not show_move_swap) else ""
							var show_sub: String = str(minfo.get("stat_preview", "")) if i == p_idx else ""
							merge_highlights.append({"pos": pads[i], "col": mcol, "label": show_lbl, "sub": show_sub})
							if i == p_idx and show_move_swap:
								drag_tether_col = mcol
						elif i == p_idx and show_move_swap:
							var reason: String = str(minfo.get("reason", Loc.t("BİRLEŞTİRİLEMEZ", "CANNOT MERGE")))
							merge_highlights.append({"pos": pads[i], "col": Color(1.0, 0.34, 0.28), "label": "✖ " + reason, "sub": Loc.t("Yer değiştirmek için Shift + Sürükle", "Hold Shift + Drag to Swap")})
							drag_tether_col = Color(1.0, 0.34, 0.28)
				elif show_move_swap:
					if gs.wave_active:
						if i == p_idx:
							merge_highlights.append({"pos": pads[i], "col": Color(1.0, 0.34, 0.28), "label": Loc.t("DALGA AKTİF • TAŞINAMAZ", "WAVE ACTIVE • LOCKED"), "sub": ""})
							drag_tether_col = Color(1.0, 0.34, 0.28)
					else:
						merge_highlights.append({"pos": pads[i], "col": Color(0.40, 0.95, 0.48), "label": Loc.t("TAŞI", "MOVE") if i == p_idx else "", "sub": ""})

		if not build_id.is_empty():
			var cfg: Dictionary = GameData.TOWERS[build_id]
			var base_cost: int = int(cfg["cost"])
			preview_col = cfg["color"]
			range_val = float(cfg["range"][0]) * gs.rng_mult
			can_afford = gs.gold >= base_cost
			valid_pad = pad_idx >= 0 and not pad_towers.has(pad_idx)
			# Direct Dock-to-Tower Merge Preview on ALL occupied pads!
			for i in pads.size():
				if pad_towers.has(i) and is_instance_valid(pad_towers[i]):
					var dst: TowerEntity = pad_towers[i]
					var minfo := TowerEntity.compute_merge_preview(build_id, 0, "", dst, gs)
					if minfo["valid"]:
						var tot_cost := base_cost + int(minfo.get("cost", 0))
						var aff := gs.gold >= tot_cost
						var mcol: Color = minfo["color"] if aff else Color(1.0, 0.34, 0.28)
						var lbl := ""
						var sub := ""
						if i == p_idx:
							lbl = "%s  (%s: -%dg)" % [str(minfo["label"]).split(" (-")[0], Loc.t("Kur+Merge", "Build+Merge"), tot_cost]
							sub = str(minfo.get("stat_preview", ""))
						merge_highlights.append({"pos": pads[i], "col": mcol, "label": lbl, "sub": sub})
					elif i == p_idx:
						var reason: String = str(minfo.get("reason", Loc.t("BİRLEŞTİRİLEMEZ", "CANNOT MERGE")))
						merge_highlights.append({"pos": pads[i], "col": Color(1.0, 0.34, 0.28), "label": "✖ " + reason, "sub": ""})
		elif merge_src != null and is_instance_valid(merge_src) and show_move_swap:
			preview_col = GameData.TOWERS[merge_src.tower_id]["color"]
			range_val = merge_src.get_range()
			can_afford = true
			valid_pad = pad_idx >= 0
		elif not trap_id.is_empty():
			preview_col = GameData.TRAPS[trap_id]["color"]
			range_val = 180.0 if trap_id == "lightning" else 74.0
		else:
			range_val = 0.0
		queue_redraw()

	func _draw() -> void:
		var font := UiTheme.font_display()
		if drag_tether_from != Vector2.INF and drag_tether_to != Vector2.INF:
			draw_line(drag_tether_from, drag_tether_to, Color(drag_tether_col.r, drag_tether_col.g, drag_tether_col.b, 0.45), 7.0, true)
			draw_line(drag_tether_from, drag_tether_to, drag_tether_col, 2.8, true)
		for h in merge_highlights:
			var p: Vector2 = h["pos"]
			var c: Color = h["col"]
			var lbl: String = h["label"]
			draw_set_transform(p, 0.0, Vector2(1.0, 0.65))
			draw_circle(Vector2.ZERO, 66.0, Color(c.r, c.g, c.b, 0.20))
			draw_arc(Vector2.ZERO, 66.0, 0.0, TAU, 40, Color(c.r, c.g, c.b, 0.95), 4.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if not lbl.is_empty():
				var sub: String = str(h.get("sub", ""))
				var sz := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
				var ssz := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, 13) if not sub.is_empty() else Vector2.ZERO
				var box_w := maxf(sz.x, ssz.x) + 22.0
				var box_h := 48.0 if not sub.is_empty() else 28.0
				var bg_r := Rect2(p.x - box_w * 0.5, p.y - 78.0 - box_h, box_w, box_h)
				draw_rect(bg_r, Color(0.06, 0.06, 0.09, 0.95))
				draw_rect(bg_r, c, false, 2.2)
				draw_string(font, Vector2(p.x - sz.x * 0.5, bg_r.position.y + 20.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
				if not sub.is_empty():
					draw_string(font, Vector2(p.x - ssz.x * 0.5, bg_r.position.y + 40.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.94, 0.86))

		if not build_id.is_empty():
			var cpos := pads[pad_idx] if valid_pad else mouse_pos
			var col := preview_col if (can_afford and valid_pad) else Color(1.0, 0.30, 0.28)
			draw_circle(cpos, range_val, Color(col.r, col.g, col.b, 0.12))
			draw_arc(cpos, range_val, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.78), 3.0, true)
			if valid_pad:
				draw_arc(cpos, 64.0, 0.0, TAU, 36, Color(1.0, 0.94, 0.42, 0.95), 4.0, true)
		elif range_val > 0.0 and trap_id.is_empty() and valid_pad:
			var cpos := pads[pad_idx]
			draw_circle(cpos, range_val, Color(preview_col.r, preview_col.g, preview_col.b, 0.10))
			draw_arc(cpos, range_val, 0.0, TAU, 56, Color(preview_col.r, preview_col.g, preview_col.b, 0.72), 2.8, true)
		elif not trap_id.is_empty():
			draw_circle(mouse_pos, range_val, Color(preview_col.r, preview_col.g, preview_col.b, 0.18))
			draw_arc(mouse_pos, range_val, 0.0, TAU, 48, Color(preview_col.r, preview_col.g, preview_col.b, 0.9), 3.5, true)
