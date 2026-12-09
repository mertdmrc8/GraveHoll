class_name CameraFeel
extends Camera2D

# Punchy Zoom-Compensated Screen Shake + Directional Kick + Smooth Pan & Zoom!
var trauma: float = 0.0
var decay: float = 2.4
var max_offset := Vector2(36.0, 28.0)
var max_roll: float = 0.022
var shake_enabled: bool = true
var _kick_offset := Vector2.ZERO
var _time: float = 0.0

var target_zoom: float = 0.64 # Exact full-map fit for 3000x1688 on 1920x1080!
const MIN_ZOOM := 0.64
const MAX_ZOOM := 1.45
var target_pos := Vector2(1500.0, 844.0)
var pan_enabled: bool = true
var pan_speed_mult: float = 1.0
var _mid_dragging: bool = false
var _last_drag_mouse := Vector2.ZERO

func _ready() -> void:
	position = target_pos
	zoom = Vector2(target_zoom, target_zoom)
	ignore_rotation = false

func _get_fit_zoom() -> float:
	var vp := get_viewport()
	if vp == null:
		return MIN_ZOOM
	var sz := vp.get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return MIN_ZOOM
	return maxf(sz.x / GameData.WORLD_SIZE.x, sz.y / GameData.WORLD_SIZE.y)

func reset_view() -> void:
	target_zoom = _get_fit_zoom()
	target_pos = GameData.WORLD_SIZE * 0.5
	zoom = Vector2(target_zoom, target_zoom)
	position = target_pos
	trauma = 0.0
	_kick_offset = Vector2.ZERO
	offset = Vector2.ZERO
	rotation = 0.0

func add_trauma(amount: float) -> void:
	if not shake_enabled:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)

func add_kick(dir: Vector2, strength: float = 16.0) -> void:
	if not shake_enabled:
		return
	var n := dir.normalized() if dir.length_squared() > 0.01 else Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_kick_offset = (_kick_offset + n * strength).limit_length(48.0)

func _unhandled_input(event: InputEvent) -> void:
	if not pan_enabled:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clampf(target_zoom + 0.10, MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clampf(target_zoom - 0.10, MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_mid_dragging = event.pressed
			_last_drag_mouse = event.position
	elif event is InputEventMouseMotion and _mid_dragging:
		var delta_m: Vector2 = event.position - _last_drag_mouse
		_last_drag_mouse = event.position
		target_pos -= delta_m / maxf(0.1, zoom.x)

func _process(delta: float) -> void:
	var unscaled_dt := delta / maxf(0.1, Engine.time_scale)

	# Smooth keyboard panning (WASD / Arrow Keys) when zoomed in
	if pan_enabled:
		var pan_dir := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): pan_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): pan_dir.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pan_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pan_dir.y += 1.0
		if pan_dir.length_squared() > 0.0:
			target_pos += pan_dir.normalized() * 760.0 * pan_speed_mult * unscaled_dt / maxf(0.5, zoom.x)

	var dyn_min := _get_fit_zoom()
	target_zoom = clampf(target_zoom, dyn_min, MAX_ZOOM)
	var z := lerpf(zoom.x, target_zoom, clampf(unscaled_dt * 12.0, 0.0, 1.0))
	zoom = Vector2(z, z)

	# Clamp camera strictly inside the 3000x1688 painted map on ANY aspect ratio!
	var vp_sz := get_viewport_rect().size if get_viewport() != null else Vector2(1920.0, 1080.0)
	var half_view := vp_sz * 0.5 / maxf(0.1, z)
	var min_x := minf(GameData.WORLD_SIZE.x * 0.5, half_view.x)
	var max_x := maxf(GameData.WORLD_SIZE.x * 0.5, GameData.WORLD_SIZE.x - half_view.x)
	var min_y := minf(GameData.WORLD_SIZE.y * 0.5, half_view.y)
	var max_y := maxf(GameData.WORLD_SIZE.y * 0.5, GameData.WORLD_SIZE.y - half_view.y)
	target_pos.x = clampf(target_pos.x, min_x, max_x)
	target_pos.y = clampf(target_pos.y, min_y, max_y)
	position = position.lerp(target_pos, clampf(unscaled_dt * 14.0, 0.0, 1.0))

	if not shake_enabled:
		trauma = 0.0
		_kick_offset = Vector2.ZERO
		offset = Vector2.ZERO
		rotation = 0.0
		return

	_kick_offset = _kick_offset.lerp(Vector2.ZERO, clampf(unscaled_dt * 18.0, 0.0, 1.0))

	if trauma <= 0.001 and _kick_offset.length_squared() < 0.05:
		offset = Vector2.ZERO
		rotation = 0.0
		return

	_time += unscaled_dt * 54.0
	var shake := pow(trauma, 1.45)
	var zoom_comp := 1.0 / maxf(0.45, zoom.x)
	var jitter := Vector2(
		max_offset.x * zoom_comp * shake * (sin(_time * 1.9 + 0.4) * 0.7 + cos(_time * 3.1) * 0.3),
		max_offset.y * zoom_comp * shake * (cos(_time * 2.5 + 1.1) * 0.7 + sin(_time * 3.7) * 0.3)
	)
	offset = jitter + _kick_offset * zoom_comp
	rotation = max_roll * shake * sin(_time * 1.5)
	trauma = maxf(0.0, trauma - decay * unscaled_dt)
