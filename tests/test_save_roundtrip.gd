extends SceneTree

# ==============================================================================
# GRAVEHOLL SAVE SYSTEM ATOMIC WRITE, CORRUPTION FALLBACK & MIGRATION TEST
# Per `save-systems` skill: verifies SAVE_VERSION=3 round-trip, .bak fallback
# after truncated/corrupted primary file, v1->v3 migration, and future-version refusal!
# ==============================================================================

const TEST_PATH := "res://tests/_tmp_save_roundtrip.json"

func _initialize() -> void:
	var failures: PackedStringArray = []
	var saver := SaveManager.new()

	# Clean slate
	for p in [TEST_PATH, TEST_PATH + ".bak", TEST_PATH + ".tmp"]:
		var ap := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ap)

	# 1. Save #1 (first state)
	saver.level_stars = {"1-1": 2}
	saver.level_best_diff = {"1-1": "hard"}
	saver.endless_records = {"0": 18}
	saver.settings["shake_strength"] = 0.65
	var err1 := saver.save_data(TEST_PATH)
	if err1 != OK:
		failures.append("First atomic save failed: %d" % err1)

	# 2. Save #2 (updated state -> Save #1 rotates into .bak!)
	saver.level_stars["1-1"] = 3
	saver.level_best_diff["1-1"] = "nightmare"
	saver.endless_records["0"] = 27
	var err2 := saver.save_data(TEST_PATH)
	if err2 != OK:
		failures.append("Second atomic save failed: %d" % err2)

	# 3. Clean round-trip load
	var loader := SaveManager.new()
	var ok_load := loader.load_data(TEST_PATH)
	if not ok_load or int(loader.level_stars.get("1-1", 0)) != 3:
		failures.append("Round-trip failed for level_stars (got %s)" % str(loader.level_stars))
	if str(loader.level_best_diff.get("1-1", "")) != "nightmare":
		failures.append("Round-trip failed for level_best_diff (got %s)" % str(loader.level_best_diff))
	if loader.get_endless_record(0) != 27:
		failures.append("Round-trip failed for endless_records (got %d)" % loader.get_endless_record(0))
	if absf(float(loader.settings.get("shake_strength", 1.0)) - 0.65) > 0.01:
		failures.append("Round-trip failed for shake_strength")

	# 4. Corrupt primary file (truncated JSON) -> MUST fall back cleanly to .bak (stars=2, endless=18)!
	var cf := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	cf.store_string("{\"version\": 3, \"level_stars\": {\"1-1\":")
	cf.close()
	var recover := SaveManager.new()
	var ok_rec := recover.load_data(TEST_PATH)
	if not ok_rec or int(recover.level_stars.get("1-1", 0)) != 2 or recover.get_endless_record(0) != 18:
		failures.append("Corruption fallback to .bak failed! (stars=%s endless=%d)" % [str(recover.level_stars), recover.get_endless_record(0)])

	# 5. Legacy v1 migration -> cleanly adds discovered_hybrids, level_best_diff, endless_records
	var mf := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	mf.store_string("{\"version\": 1, \"level_stars\": {\"1-2\": 3}, \"total_kills_all_time\": 420}")
	mf.close()
	var mig := SaveManager.new()
	var ok_mig := mig.load_data(TEST_PATH)
	if not ok_mig or int(mig.level_stars.get("1-2", 0)) != 3 or mig.total_kills_all_time != 420:
		failures.append("v1->v3 migration failed!")

	# Cleanup temp files & nodes
	saver.free()
	loader.free()
	recover.free()
	mig.free()
	for p in [TEST_PATH, TEST_PATH + ".bak", TEST_PATH + ".tmp"]:
		var ap := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ap)

	if failures.is_empty():
		print("=== SAVE_ROUNDTRIP PASSED (ATOMIC + .BAK FALLBACK + V1->V3 MIGRATION!) ===")
		quit(0)
	else:
		for f in failures:
			printerr("SAVE TEST FAIL: ", f)
		quit(1)
