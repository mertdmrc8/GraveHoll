class_name UiTheme
extends RefCounted

# ==============================================================================
# GRAVEHOLL UNIFIED MEDIEVAL FANTASY DESIGN SYSTEM
# Single source of truth for 9-slice hand-painted panels, riveted forged-bronze
# buttons, parchment scrolls, fantasy serif typography, and restrained palette.
# ==============================================================================

const COL_PARCHMENT := Color(0.96, 0.91, 0.80)
const COL_PARCHMENT_DIM := Color(0.82, 0.75, 0.63)
const COL_GOLD := Color(0.98, 0.82, 0.34)
const COL_INK := Color(0.14, 0.09, 0.05)
const COL_OUTLINE := Color(0.08, 0.05, 0.03, 0.92)
const COL_CRIMSON := Color(0.95, 0.42, 0.36)
const COL_EMERALD := Color(0.56, 0.92, 0.56)
const COL_SAPPHIRE := Color(0.52, 0.88, 1.0)

static var _tex_cache: Dictionary = {}
static var _font_display: Font = null
static var _font_body: Font = null
static var _font_symbols: FontFile = null

static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

static func _get_symbols_font() -> FontFile:
	if _font_symbols == null and ResourceLoader.exists("res://assets/fonts/symbols_fallback.ttf"):
		_font_symbols = load("res://assets/fonts/symbols_fallback.ttf") as FontFile
	return _font_symbols

static func font_display() -> Font:
	if _font_display == null:
		if ResourceLoader.exists("res://assets/fonts/medieval_display.ttf"):
			var base: FontFile = load("res://assets/fonts/medieval_display.ttf") as FontFile
			var fv := FontVariation.new()
			fv.base_font = base
			var sym := _get_symbols_font()
			if sym != null:
				base.fallbacks = [sym]
			_font_display = fv
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Cambria", "serif"])
			sf.font_weight = 700
			_font_display = sf
	return _font_display

static func font_body() -> Font:
	if _font_body == null:
		if ResourceLoader.exists("res://assets/fonts/medieval_body.ttf"):
			var base: FontFile = load("res://assets/fonts/medieval_body.ttf") as FontFile
			var fv := FontVariation.new()
			fv.base_font = base
			var sym := _get_symbols_font()
			if sym != null:
				base.fallbacks = [sym]
			_font_body = fv
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Cambria", "serif"])
			sf.font_weight = 600
			_font_body = sf
	return _font_body

static func style_label(lbl: Label, size: int = 16, col: Color = COL_PARCHMENT, is_title: bool = false, outline_sz: int = 3) -> void:
	lbl.add_theme_font_override("font", font_display() if is_title else font_body())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
		lbl.add_theme_constant_override("outline_size", outline_sz)

static func style_parchment_label(lbl: Label, size: int = 22) -> void:
	lbl.add_theme_font_override("font", font_display())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", Color(0.22, 0.13, 0.06))
	lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.94, 0.80, 0.65))
	lbl.add_theme_constant_override("outline_size", 2)

# Hand-painted 9-slice Carved Dark Oak & Riveted Gold Panel
static func panel_wood(compact: bool = false, tint: Color = Color.WHITE, pad_h: int = 16, pad_v: int = 12) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = _tex("res://assets/sprites/ui/panel_wood_sm.png" if compact else "res://assets/sprites/ui/panel_wood_gold.png")
	var m := 22.0 if compact else 44.0
	st.texture_margin_left = m
	st.texture_margin_right = m
	st.texture_margin_top = m
	st.texture_margin_bottom = m
	var min_p := 12.0 if compact else 34.0
	st.content_margin_left = maxf(float(pad_h), min_p)
	st.content_margin_right = maxf(float(pad_h), min_p)
	st.content_margin_top = maxf(float(pad_v), min_p)
	st.content_margin_bottom = maxf(float(pad_v), min_p)
	st.modulate_color = tint
	return st

# Hand-painted 9-slice Chiseled Stone & Iron Plaque
static func panel_stone(compact: bool = false, tint: Color = Color.WHITE, pad_h: int = 14, pad_v: int = 10) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = _tex("res://assets/sprites/ui/panel_stone_sm.png" if compact else "res://assets/sprites/ui/panel_stone_iron.png")
	var m := 21.0 if compact else 42.0
	st.texture_margin_left = m
	st.texture_margin_right = m
	st.texture_margin_top = m
	st.texture_margin_bottom = m
	st.content_margin_left = float(pad_h)
	st.content_margin_right = float(pad_h)
	st.content_margin_top = float(pad_v)
	st.content_margin_bottom = float(pad_v)
	st.modulate_color = tint
	return st

# Hand-painted 9-slice Royal Parchment Scroll Banner (compact finial margins so center parchment is always lush & tall!)
static func panel_parchment(pad_h: int = 56, pad_v: int = 24) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = _tex("res://assets/sprites/ui/banner_parchment_sm.png")
	st.texture_margin_left = 46.0
	st.texture_margin_right = 46.0
	st.texture_margin_top = 34.0
	st.texture_margin_bottom = 34.0
	st.content_margin_left = float(pad_h)
	st.content_margin_right = float(pad_h)
	st.content_margin_top = float(pad_v)
	st.content_margin_bottom = float(pad_v)
	return st

# Subtle recessed dark timber slot (for inner rows/cards inside big modals)
static func panel_recessed(border_tint: Color = Color(0.56, 0.44, 0.24, 0.72), pad_h: int = 10, pad_v: int = 8) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.09, 0.08, 0.88)
	st.border_color = border_tint
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = float(pad_h)
	st.content_margin_right = float(pad_h)
	st.content_margin_top = float(pad_v)
	st.content_margin_bottom = float(pad_v)
	return st

static func _btn_box(tint: Color, compact: bool = true) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = _tex("res://assets/sprites/ui/btn_bronze_sm.png" if compact else "res://assets/sprites/ui/btn_bronze.png")
	var m := 16.0 if compact else 34.0
	st.texture_margin_left = m
	st.texture_margin_right = m
	st.texture_margin_top = m
	st.texture_margin_bottom = m
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 5.0
	st.content_margin_bottom = 5.0
	st.modulate_color = tint
	return st

# Unified Riveted Forged-Bronze Button Styling
# Variants: "bronze" (default), "stone" (quiet), "crimson" (primary CTA/sell), "emerald" (upgrade/confirm), "sapphire" (merge/magic), "gold" (active/featured)
static func style_button(btn: Button, variant: String = "bronze", font_size: int = 14, large: bool = false) -> void:
	var n_tint := Color(0.86, 0.78, 0.70)
	var h_tint := Color(1.06, 0.96, 0.84)
	var p_tint := Color(0.68, 0.60, 0.50)
	var f_col := COL_PARCHMENT

	match variant:
		"stone":
			n_tint = Color(0.64, 0.62, 0.62)
			h_tint = Color(0.84, 0.80, 0.76)
			p_tint = Color(0.50, 0.48, 0.48)
		"crimson":
			n_tint = Color(1.12, 0.48, 0.40)
			h_tint = Color(1.32, 0.62, 0.50)
			p_tint = Color(0.86, 0.34, 0.28)
			f_col = Color(1.0, 0.95, 0.84)
		"emerald":
			n_tint = Color(0.62, 0.96, 0.60)
			h_tint = Color(0.78, 1.15, 0.74)
			p_tint = Color(0.46, 0.76, 0.44)
			f_col = Color(0.98, 1.0, 0.90)
		"sapphire":
			n_tint = Color(0.62, 0.82, 1.12)
			h_tint = Color(0.78, 0.98, 1.30)
			p_tint = Color(0.46, 0.64, 0.90)
			f_col = Color(0.94, 0.98, 1.0)
		"gold":
			n_tint = Color(1.18, 1.00, 0.62)
			h_tint = Color(1.32, 1.14, 0.74)
			p_tint = Color(0.92, 0.76, 0.44)
			f_col = Color(1.0, 0.97, 0.86)

	var compact := not large
	btn.add_theme_stylebox_override("normal", _btn_box(n_tint, compact))
	btn.add_theme_stylebox_override("hover", _btn_box(h_tint, compact))
	btn.add_theme_stylebox_override("pressed", _btn_box(p_tint, compact))
	btn.add_theme_stylebox_override("focus", _btn_box(h_tint * Color(1.06, 1.02, 0.90), compact))
	btn.add_theme_stylebox_override("disabled", _btn_box(Color(0.42, 0.40, 0.38, 0.75), compact))

	btn.add_theme_font_override("font", font_display())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", f_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.58, 0.55, 0.50))
	btn.add_theme_color_override("font_outline_color", COL_OUTLINE)
	btn.add_theme_constant_override("outline_size", 3)

# Style a recessed carved stone card button (used for the 9 Tower Dock slots & spell cards!)
static func style_slot_button(btn: Button, selected: bool = false, accent: Color = COL_GOLD) -> void:
	var n_tint := Color(0.96, 0.92, 0.86) if not selected else Color.WHITE.lerp(accent, 0.38)
	var h_tint := Color(1.12, 1.06, 0.96) if not selected else Color.WHITE.lerp(accent, 0.50)
	var p_tint := Color(0.78, 0.72, 0.64)
	btn.add_theme_stylebox_override("normal", panel_stone(true, n_tint, 8, 6))
	btn.add_theme_stylebox_override("hover", panel_stone(true, h_tint, 8, 6))
	btn.add_theme_stylebox_override("pressed", panel_stone(true, p_tint, 8, 6))
	btn.add_theme_stylebox_override("focus", panel_stone(true, h_tint, 8, 6))
	btn.add_theme_stylebox_override("disabled", panel_stone(true, Color(0.48, 0.46, 0.46, 0.75), 8, 6))

# Build a clean medieval root Theme so ScrollBars, HSliders, CheckButtons, VSeparators match!
static func make_root_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font_body()
	th.default_font_size = 15

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.14, 0.11, 0.09, 0.9)
	sb_track.border_color = Color(0.54, 0.40, 0.22)
	sb_track.set_border_width_all(1)
	sb_track.set_corner_radius_all(5)
	sb_track.content_margin_top = 4; sb_track.content_margin_bottom = 4

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.84, 0.64, 0.24)
	sb_fill.set_corner_radius_all(5)

	th.set_stylebox("slider", "HSlider", sb_track)
	th.set_stylebox("grabber_area", "HSlider", sb_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", sb_fill)
	th.set_stylebox("background", "ProgressBar", sb_track)
	th.set_stylebox("fill", "ProgressBar", sb_fill)
	th.set_font("font", "Label", font_body())
	th.set_font("font", "Button", font_display())
	th.set_font("font", "CheckButton", font_body())
	th.set_font("font", "ProgressBar", font_display())
	th.set_color("font_color", "Label", COL_PARCHMENT)
	th.set_color("font_color", "CheckButton", COL_PARCHMENT)
	th.set_color("font_hover_color", "CheckButton", COL_GOLD)
	th.set_color("font_pressed_color", "CheckButton", COL_GOLD)
	th.set_color("font_hover_pressed_color", "CheckButton", COL_GOLD)
	th.set_color("font_outline_color", "CheckButton", COL_OUTLINE)
	th.set_constant("outline_size", "CheckButton", 2)
	return th
