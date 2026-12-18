extends SceneTree

var _passed := 0
var _failed := 0
var _ran := false
var _upd: UpdateManager

func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		printerr("[FAIL] ", label)

func _initialize() -> void:
	_upd = UpdateManager.new()
	root.add_child(_upd)

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	print("=== GRAVEHOLL UPDATER AUTOMATED TESTS ===")

	# 1. Version comparison edge cases
	_check(UpdateManager._is_newer_version("1.3.0", "1.0.7"), "1.3.0 > 1.0.7")
	_check(UpdateManager._is_newer_version("1.0.10", "1.0.9"), "1.0.10 > 1.0.9 (numeric, not lex)")
	_check(UpdateManager._is_newer_version("1.3.1", "1.3.0"), "1.3.1 > 1.3.0")
	_check(UpdateManager._is_newer_version("2.0", "1.9.9"), "2.0 > 1.9.9")
	_check(not UpdateManager._is_newer_version("1.3.0", "1.3.0"), "1.3.0 == 1.3.0")
	_check(not UpdateManager._is_newer_version("1.0.7", "1.3.0"), "1.0.7 < 1.3.0")

	# 2. Exported build detection & path resolution (the v1.0.7 standalone bug!)
	_check(not UpdateManager.is_exported_build(), "Headless editor runner reports is_exported_build() == false")
	_check(not _upd.current_version.is_empty(), "Loaded current_version from res://version.json: " + _upd.current_version)
	_check(_upd.repo_slug == "mertdmrc8/GraveHoll", "Repo slug matches mertdmrc8/GraveHoll")

	var tr_exe := "C:/Users/Örnek/Masaüstü/GraveHoll/GraveHoll.exe"
	var resolved_exp := _upd.resolve_target_exe_path(true, tr_exe, "GraveHoll.exe")
	_check(resolved_exp == tr_exe, "Exported mode targets exact running EXE path (not res://build!)")
	var resolved_dev := _upd.resolve_target_exe_path(false, tr_exe, "GraveHoll.exe")
	_check(resolved_dev.ends_with("/build/GraveHoll.exe"), "Dev mode targets build/GraveHoll.exe")

	# 3. HTTPRequest configuration sanity
	_check(_upd._http_dl != null and not _upd._http_dl.accept_gzip, "Download HTTPRequest disables gzip for binary EXE")
	_check(_upd._http_dl != null and _upd._http_dl.max_redirects >= 10, "Download HTTPRequest allows GitHub CDN redirects (>=10)")
	_check(_upd._http_dl != null and _upd._http_dl.download_chunk_size >= 262144, "Download chunk size >= 256 KB")

	# 4. Cancel download flow cleans partial .new file & emits signal
	var cancelled_flag := [false]
	_upd.download_cancelled.connect(func(): cancelled_flag[0] = true)
	var test_dir := ProjectSettings.globalize_path("res://").path_join("_tmp_upd_test_Masaüstü_İÖÜŞÇĞ")
	DirAccess.make_dir_recursive_absolute(test_dir)
	var partial_file := test_dir.path_join("partial.exe.new")
	var pf := FileAccess.open(partial_file, FileAccess.WRITE)
	pf.store_string("partial")
	pf.close()
	_upd._is_downloading = true
	_upd._download_target_path = partial_file
	_upd.cancel_download()
	_check(cancelled_flag[0], "cancel_download emits download_cancelled")
	_check(not _upd.is_downloading(), "cancel_download clears _is_downloading")
	_check(not FileAccess.file_exists(partial_file), "cancel_download removes partial .new file")

	# 5. Real Windows PowerShell UTF-8 BOM swap test inside a Turkish-character folder!
	if OS.get_name() == "Windows":
		var old_cmd := test_dir.path_join("DummyApp.cmd")
		var new_cmd := old_cmd + ".new"
		var ver_path := test_dir.path_join("version.json")
		var log_path := test_dir.path_join("_update_error.log")
		var ps1_path := test_dir.path_join("_apply_update.ps1")
		var ran_marker := test_dir.path_join("relaunched.ok")

		var f1 := FileAccess.open(old_cmd, FileAccess.WRITE)
		f1.store_string("@echo off\r\nexit /b 0\r\n")
		f1.close()

		var f2 := FileAccess.open(new_cmd, FileAccess.WRITE)
		f2.store_string("@echo off\r\necho NEW_VERSION_RAN > \"%~dp0relaunched.ok\"\r\nexit /b 0\r\n")
		f2.close()

		var ver_json := JSON.stringify({"version": "1.3.1", "repo": "mertdmrc8/GraveHoll", "asset_name": "GraveHoll.exe"}, "  ") + "\n"
		var ps1_src := UpdateManager.build_windows_updater_ps1(0, new_cmd, old_cmd, ver_path, ver_json, log_path)
		var wrote := UpdateManager.write_utf8_bom_file(ps1_path, ps1_src)
		_check(wrote, "UTF-8 BOM PowerShell updater script written to Turkish-char folder")

		var out := []
		var ec := OS.execute("powershell.exe", PackedStringArray([
			"-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", ps1_path.replace("/", "\\")
		]), out, true)
		_check(ec == 0, "PowerShell swapper exited cleanly (EC=%d)" % ec)

		var waited := 0
		while not FileAccess.file_exists(ran_marker) and waited < 3000:
			OS.delay_msec(100)
			waited += 100

		_check(not FileAccess.file_exists(new_cmd), "Swapper moved .new file into target (no leftover .new)")
		_check(not FileAccess.file_exists(log_path), "Swapper produced no error log")
		if FileAccess.file_exists(log_path):
			printerr("SWAPPER LOG: ", FileAccess.get_file_as_string(log_path))
		_check(not FileAccess.file_exists(ps1_path), "Swapper self-deleted _apply_update.ps1")
		var new_ver_txt := FileAccess.get_file_as_string(ver_path) if FileAccess.file_exists(ver_path) else ""
		_check(new_ver_txt.find("\"1.3.1\"") != -1, "Swapper atomically updated version.json to 1.3.1")
		_check(FileAccess.file_exists(ran_marker), "Swapper relaunched the updated binary inside Turkish-char path")

		for fname in ["DummyApp.cmd", "DummyApp.cmd.new", "version.json", "_update_error.log", "_apply_update.ps1", "relaunched.ok"]:
			var fp := test_dir.path_join(fname)
			if FileAccess.file_exists(fp):
				DirAccess.remove_absolute(fp)
		DirAccess.remove_absolute(test_dir)

	_upd.queue_free()
	print("=== UPDATER TESTS COMPLETE: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
	return true
