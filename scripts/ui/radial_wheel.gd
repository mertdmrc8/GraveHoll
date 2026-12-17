class_name RadialWheel
extends Control

# Kingdom-Rush-style Radial Quick-Menu (#14) rendered right around clicked Pads & Towers!
signal build_picked(pad_idx: int, tower_id: String)
signal action_picked(action_id: String)

var _ring_root: Control
var _pad_idx: int = -1
var _mode: String = "" # "build" | "tower"
var _gs: GameState

static var _icon_cache: Dictionary = {}

func setup(gs: GameState) -> void:
	_gs = gs
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.make_root_theme()
	visible = false

	_ring_root = Control.new()
	_ring_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring_root)

func _get_icon(path: String) -> Texture2D:
	if not _icon_cache.has(path):
		_icon_cache[path] = load(path)
	return _icon_cache[path]

func _make_round_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(bw)
	st.set_corner_radius_all(30)
	st.shadow_color = Color(0.04, 0.02, 0.01, 0.72)
	st.shadow_size = 7
	return st

func open_build_wheel(screen_pos: Vector2, pad_idx: int) -> void:
	_clear_ring()
	_pad_idx = pad_idx
	_mode = "build"
	var clamped := Vector2(clampf(screen_pos.x, 165.0, 1755.0), clampf(screen_pos.y, 200.0, 820.0))
	_ring_root.position = clamped
	visible = true

	var rad := 108.0
	var allowed: Array[String] = []
	for t_cand in GameData.TOWER_ORDER:
		if _gs == null or _gs.is_tower_allowed(t_cand):
			allowed.append(t_cand)
	var n := allowed.size()
	for i in n:
		var tid: String = allowed[i]
		var cfg: Dictionary = GameData.TOWERS[tid]
		var col: Color = cfg["color"]
		var cost: int = int(cfg["cost"])
		var ang := -PI * 0.5 + float(i) * (TAU / float(n))
		var pos := Vector2(cos(ang), sin(ang)) * rad

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(58, 58)
		btn.size = Vector2(58, 58)
		btn.position = pos - Vector2(29, 29)
		btn.tooltip_text = "%s (%dg) — %s" % [Loc.tr_str(cfg["name"]), cost, Loc.tr_str(cfg["role"])]
		var affordable := _gs.gold >= cost
		var st_n := _make_round_style(Color(0.15, 0.11, 0.09, 0.96), Color(0.86, 0.68, 0.30) if affordable else Color(0.55, 0.25, 0.22), 3)
		var st_h := _make_round_style(Color(0.28, 0.20, 0.14, 0.98), Color(1.0, 0.88, 0.36), 3)
		btn.add_theme_stylebox_override("normal", st_n)
		btn.add_theme_stylebox_override("hover", st_h)
		btn.add_theme_stylebox_override("pressed", st_h)

		var ic := TextureRect.new()
		ic.texture = _get_icon(cfg["sprites"][0])
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 7; ic.offset_right = -7; ic.offset_top = 4; ic.offset_bottom = -14
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)

		var cl := Label.new()
		cl.text = "%dg" % cost
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		cl.offset_top = -17
		UiTheme.style_label(cl, 11, UiTheme.COL_GOLD if affordable else UiTheme.COL_CRIMSON, true, 2)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cl)

		btn.pressed.connect(func():
			close_wheel()
			build_picked.emit(_pad_idx, tid)
		)
		_ring_root.add_child(btn)

	_animate_open()

func open_tower_wheel(screen_pos: Vector2, tower: TowerEntity, has_merge: bool) -> void:
	_clear_ring()
	_pad_idx = tower.pad_index
	_mode = "tower"
	var clamped := Vector2(clampf(screen_pos.x, 145.0, 1775.0), clampf(screen_pos.y, 175.0, 845.0))
	_ring_root.position = clamped
	visible = true

	var actions: Array[Dictionary] = [
		{
			"id": "upgrade",
			"pos": Vector2(0, -86),
			"label": ("▲ %dg" % tower.get_upgrade_cost()) if tower.can_upgrade() else Loc.t("MAKS", "MAX"),
			"col": Color(0.45, 0.96, 0.42),
			"disabled": (not tower.can_upgrade()) or (_gs.gold < tower.get_upgrade_cost()),
		},
		{
			"id": "merge",
			"pos": Vector2(98, 0),
			"label": Loc.t("BİRLEŞ", "MERGE"),
			"col": Color(0.46, 0.94, 1.0),
			"disabled": not has_merge,
		},
		{
			"id": "sell",
			"pos": Vector2(0, 82),
			"label": "+%dg" % tower.get_sell_value(),
			"col": Color(1.0, 0.42, 0.34),
			"disabled": false,
		},
		{
			"id": "target",
			"pos": Vector2(-98, 0),
			"label": tower.get_target_mode_label(),
			"col": Color(0.60, 0.80, 1.0),
			"disabled": tower.tower_id == "rune_tower",
		},
	]

	for act in actions:
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = act["label"]
		btn.disabled = bool(act["disabled"])
		btn.custom_minimum_size = Vector2(104, 42)
		btn.size = Vector2(104, 42)
		btn.position = act["pos"] - Vector2(52, 21)
		var aid: String = act["id"]
		var v := "emerald" if aid == "upgrade" else ("sapphire" if aid == "merge" else ("crimson" if aid == "sell" else "bronze"))
		UiTheme.style_button(btn, v, 12)
		btn.pressed.connect(func():
			action_picked.emit(aid)
			if aid != "target":
				close_wheel()
		)
		_ring_root.add_child(btn)

	_animate_open()

func _animate_open() -> void:
	_ring_root.scale = Vector2(0.55, 0.55)
	_ring_root.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_ring_root, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_ring_root, "modulate:a", 1.0, 0.14)

func close_wheel() -> void:
	visible = false
	_clear_ring()

func _clear_ring() -> void:
	for c in _ring_root.get_children():
		c.queue_free()
