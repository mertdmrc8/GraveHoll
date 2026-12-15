class_name TrapEntity
extends Node2D

# Uses the user's CraftPix magic_traps pack natively!
# Supports: "spikes" (1 Spikes/4.png), "barricade" (2 Barricades + Archer facing LEFT toward enemies + 4 Barrel boom!)

var trap_type: String = "spikes"
var lifetime: float = 12.0
var hp: float = 420.0
var max_hp: float = 420.0
var _tick: float = 0.0
var _enemy_atk_tick: float = 0.0
var _anim_t: float = 0.0
var _archer_cd: float = 0.0
var _main_sprite: Sprite2D
var _archer_sprite: Sprite2D
var _barrel_sprite: Sprite2D
var _game_state: GameState
var _audio: AudioManager
var _vfx_parent: Node
var _camera: CameraFeel

func setup(p_type: String, pos: Vector2, gs: GameState, audio: AudioManager, vfx_p: Node, cam: CameraFeel) -> void:
	trap_type = p_type
	position = pos
	_game_state = gs
	_audio = audio
	_vfx_parent = vfx_p
	_camera = cam
	z_index = int(pos.y / 10.0) - 2

	if trap_type == "spikes":
		lifetime = 12.0
		_main_sprite = Sprite2D.new()
		_main_sprite.texture = load("res://assets/magic_traps/1 Spikes/4.png")
		_main_sprite.hframes = 6
		_main_sprite.frame = 3
		_main_sprite.scale = Vector2(2.6, 2.6)
		add_child(_main_sprite)
		_audio.play("build", -6.0, 0.1)
	elif trap_type == "barricade":
		lifetime = 20.0
		max_hp = 380.0 + float(gs.current_wave) * 35.0
		hp = max_hp

		# Intact tall wooden spiked barricade from S_4_Build (frame 5 = fully built wall!)
		# Flip horizontally so defensive spikes point LEFT toward incoming enemies!
		_main_sprite = Sprite2D.new()
		_main_sprite.texture = load("res://assets/magic_traps/2 Barricades/S_4_Build.png")
		_main_sprite.hframes = 6 # 216x64 -> 6 frames of 36x64
		_main_sprite.frame = 5
		_main_sprite.flip_h = true
		_main_sprite.scale = Vector2(1.75, 1.75)
		add_child(_main_sprite)

		# CraftPix Archer stands behind (RIGHT of) barricade, aiming LEFT (native orientation = flip_h false!)
		_archer_sprite = Sprite2D.new()
		_archer_sprite.texture = load("res://assets/magic_traps/2 Barricades/Archer/S_Attack.png")
		_archer_sprite.hframes = 6 # 288x48 -> 6 frames of 48x48
		_archer_sprite.flip_h = false
		_archer_sprite.scale = Vector2(1.5, 1.5)
		_archer_sprite.position = Vector2(30.0, -6.0)
		add_child(_archer_sprite)

		# CraftPix Powder Barrel tucked right in front (LEFT) of the barricade!
		_barrel_sprite = Sprite2D.new()
		_barrel_sprite.texture = load("res://assets/magic_traps/4 Barrel/1.png")
		_barrel_sprite.hframes = 4
		_barrel_sprite.scale = Vector2(1.3, 1.3)
		_barrel_sprite.position = Vector2(-22.0, 14.0)
		add_child(_barrel_sprite)

		_audio.play("build", -4.0, 0.05)

	scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if _game_state.is_game_over or _game_state.is_in_menu:
		return

	lifetime -= delta
	_anim_t += delta

	if trap_type == "spikes":
		_main_sprite.frame = int(_anim_t * 10.0) % 6
		_tick += delta
		if _tick >= 0.45:
			_tick = 0.0
			for node in get_tree().get_nodes_in_group("enemies"):
				if node is EnemyEntity and not node.is_dead and not node.is_flying:
					var en: EnemyEntity = node
					if en.position.distance_to(position) <= 64.0:
						en.reveal_stealth()
						en.take_damage(26.0 * _game_state.dmg_mult, 0.45, "normal", false)
						if not en.is_dead:
							en.apply_slow(0.42, 1.2)
		if lifetime <= 0.0:
			queue_free()

	elif trap_type == "barricade":
		var attackers: Array[EnemyEntity] = []
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyEntity and not node.is_dead and not node.is_flying:
				var en: EnemyEntity = node
				if en.position.distance_to(position) <= 58.0:
					en.blocked_by = self
					attackers.append(en)
				elif en.blocked_by == self:
					en.blocked_by = null

		# Trigger visible Enemy ATTACK Lunge + Slash Arc every 0.85s!
		if not attackers.is_empty():
			_enemy_atk_tick -= delta
			if _enemy_atk_tick <= 0.0:
				_enemy_atk_tick = 0.85
				for en in attackers:
					en.trigger_attack_lunge(position)
				hp -= float(attackers.size()) * 26.0
				_audio.play("hit", -11.0, 0.12)
				VfxBurst.spawn_hit_sparks(_vfx_parent, position + Vector2(-8, -10), Color(0.92, 0.72, 0.42))

		# Visual build/damage state (frames 5 -> 2 as HP drops)
		var hp_frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		_main_sprite.frame = clampi(2 + int(round(hp_frac * 3.0)), 2, 5)

		_archer_sprite.frame = int(_anim_t * 9.0) % 6
		_barrel_sprite.frame = int(_anim_t * 6.0) % 4
		_archer_cd -= delta
		if _archer_cd <= 0.0:
			var target: EnemyEntity = null
			var best_d := 240.0
			for node in get_tree().get_nodes_in_group("enemies"):
				if node is EnemyEntity and not node.is_dead:
					var enemy_node: EnemyEntity = node
					var d: float = enemy_node.position.distance_to(position)
					if d < best_d:
						best_d = d
						target = enemy_node
			if target != null:
				_archer_cd = 0.72
				# Face archer toward actual target (native texture faces LEFT, so flip_h=true faces RIGHT)
				_archer_sprite.flip_h = target.position.x > position.x
				target.take_damage(24.0 * _game_state.dmg_mult, 0.35, "normal", true)
				_audio.play("ballista_shot", -12.0, 0.15)
				VfxBurst.spawn_lightning_chain(_vfx_parent, [position + Vector2(20, -14), target.position + Vector2(0, -18)], Color(1.0, 0.90, 0.56))
				VfxBurst.spawn_shrapnel(_vfx_parent, target.position + Vector2(0, -18), Color(1.0, 0.9, 0.5))

		queue_redraw()
		if hp <= 0.0 or lifetime <= 0.0:
			_detonate_barrel()
			queue_free()

func _detonate_barrel() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyEntity:
			var en: EnemyEntity = node
			if en.blocked_by == self:
				en.blocked_by = null
			if not en.is_dead and en.position.distance_to(position) <= 135.0:
				en.take_damage(130.0 * _game_state.dmg_mult, 0.6, "fire", true)
				if not en.is_dead:
					en.apply_stun(0.9)
	VfxBurst.spawn_barrel_boom(_vfx_parent, position, 2.2)
	VfxBurst.spawn_fire_explosion(_vfx_parent, position, 1.1)
	VfxBurst.spawn_ring(_vfx_parent, position, 135.0, Color(1.0, 0.55, 0.15, 0.9), 0.38, 5.0)
	_audio.play("boom", -3.0, 0.05)
	_camera.add_trauma(0.52)
	_camera.add_kick(Vector2(0.0, -1.0), 14.0)

func _draw() -> void:
	if trap_type == "barricade":
		var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		draw_rect(Rect2(-28, -50, 56, 6), Color(0.08, 0.06, 0.06, 0.9))
		draw_rect(Rect2(-27, -49, 54 * ratio, 4), Color(0.95, 0.72, 0.25))
