extends SceneTree

# Headless Multi-Resolution UI Layout Verification (godot-ui-control skill!)
# Checks Main Menu + Active Battle HUD stay completely inside viewport bounds on 16:9 AND 21:9 Ultrawide!

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080)]

func _initialize() -> void:
	var failed := 0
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

		# Check 1: Main Menu bounds
		var screen := Rect2(Vector2(-2, -2), Vector2(sz) + Vector2(4, 4))
		if hud._main_menu_overlay.visible:
			for ch in hud._main_menu_overlay.find_children("*", "PanelContainer", true, false):
				var c := ch as Control
				if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
					failed += 1
					push_error("[UI %s] MainMenu panel off-screen: %s" % [sz, c.get_global_rect()])

		# Check 2: Active Battle Floating HUD Clusters + Kill Streak Pill bounds + ZERO overlap!
		gs.is_in_menu = false
		hud.show_campaign_map(false)
		for _s in 12:
			gs.register_kill_streak()
		await process_frame
		await process_frame
		for panel in [hud._top_bar, hud._top_right_bar, hud._streak_panel, hud._tactical_tray, hud._bottom_dock]:
			if panel != null and panel.is_visible_in_tree():
				if not screen.encloses(panel.get_global_rect()):
					failed += 1
					push_error("[UI %s] Battle cluster off-screen: %s" % [sz, panel.get_global_rect()])

		if hud._top_bar.get_global_rect().intersects(hud._top_right_bar.get_global_rect()):
			failed += 1
			push_error("[UI %s] Top-Left & Top-Right clusters overlap!" % sz)
		if hud._streak_panel != null and hud._streak_panel.is_visible_in_tree():
			if hud._streak_panel.get_global_rect().intersects(hud._top_right_bar.get_global_rect()):
				failed += 1
				push_error("[UI %s] Streak pill overlaps Top-Right bar!" % sz)
		if hud._tactical_tray.get_global_rect().intersects(hud._bottom_dock.get_global_rect()):
			failed += 1
			push_error("[UI %s] Bottom-Left Tactical Tray & Bottom-Right Dock overlap!" % sz)

		print("[UI LAYOUT] %dx%d checked (TL=%s, TR=%s, Tac=%s, Dock=%s)" % [
			sz.x, sz.y,
			hud._top_bar.get_global_rect().size,
			hud._top_right_bar.get_global_rect().size,
			hud._tactical_tray.get_global_rect().size,
			hud._bottom_dock.get_global_rect().size,
		])
		vp.queue_free()
		await process_frame

	if failed == 0:
		print("=== UI LAYOUT VERIFICATION PASSED (ALL RESOLUTIONS) ===")
		quit(0)
	else:
		printerr("UI LAYOUT FAILURES: ", failed)
		quit(1)
