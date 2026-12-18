class_name UpdateManager
extends Node

signal check_started()
signal up_to_date(current_ver: String)
signal update_available(latest_ver: String, current_ver: String, size_mb: float, notes: String)
signal download_started(latest_ver: String, total_mb: float)
signal download_progress(pct: float, downloaded_mb: float, total_mb: float)
signal download_cancelled()
signal update_ready_to_restart(target_exe: String, latest_ver: String)
signal error_occurred(msg: String)

const DEFAULT_REPO := "mertdmrc8/GraveHoll"
const DEFAULT_ASSET := "GraveHoll.exe"
const FALLBACK_VERSION := "1.3.1"
const STALL_TIMEOUT_MS := 35000
const MIN_VALID_EXE_BYTES := 10 * 1024 * 1024

var current_version: String = FALLBACK_VERSION
var repo_slug: String = DEFAULT_REPO
var asset_name: String = DEFAULT_ASSET

var latest_version: String = ""
var latest_download_url: String = ""
var latest_size_bytes: int = 0
var latest_notes: String = ""

var _http_api: HTTPRequest
var _http_dl: HTTPRequest
var _is_checking: bool = false
var _is_downloading: bool = false
var _download_target_path: String = ""
var _final_exe_path: String = ""
var _last_progress_bytes: int = 0
var _last_progress_time_ms: int = 0

static func is_exported_build() -> bool:
	# Godot 4 uses "template" (Godot 3's "standalone" feature tag was removed in Godot 4).
	return OS.has_feature("template") or (not OS.has_feature("editor") and not OS.has_feature("editor_runtime"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_local_version()

	_http_api = HTTPRequest.new()
	_http_api.use_threads = true
	_http_api.timeout = 15.0
	_http_api.max_redirects = 8
	_http_api.request_completed.connect(_on_api_completed)
	add_child(_http_api)

	_http_dl = HTTPRequest.new()
	_http_dl.use_threads = true
	_http_dl.timeout = 0.0
	_http_dl.accept_gzip = false
	_http_dl.max_redirects = 10
	_http_dl.download_chunk_size = 262144
	_http_dl.request_completed.connect(_on_download_completed)
	add_child(_http_dl)

func _load_local_version() -> void:
	# Always trust embedded res://version.json first so a stale external version.json
	# next to a manually replaced GraveHoll.exe never reports an outdated version.
	var loaded := false
	if FileAccess.file_exists("res://version.json"):
		loaded = _parse_version_file("res://version.json")

	var ext_path := ""
	if is_exported_build():
		ext_path = OS.get_executable_path().get_base_dir().path_join("version.json")
		if not loaded and FileAccess.file_exists(ext_path):
			loaded = _parse_version_file(ext_path)
		elif loaded:
			_sync_external_version_json(ext_path)

func _parse_version_file(path: String) -> bool:
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		current_version = str(parsed.get("version", FALLBACK_VERSION)).strip_edges()
		repo_slug = str(parsed.get("repo", DEFAULT_REPO)).strip_edges()
		asset_name = str(parsed.get("asset_name", DEFAULT_ASSET)).strip_edges()
		return true
	return false

func _sync_external_version_json(ext_path: String) -> void:
	if ext_path.is_empty():
		return
	if FileAccess.file_exists(ext_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ext_path))
		if parsed is Dictionary and str(parsed.get("version", "")).strip_edges() == current_version:
			return
	var vf := FileAccess.open(ext_path, FileAccess.WRITE)
	if vf != null:
		vf.store_string(JSON.stringify({
			"version": current_version,
			"repo": repo_slug,
			"asset_name": asset_name,
		}, "  ") + "\n")
		vf.close()

func is_busy() -> bool:
	return _is_checking or _is_downloading

func is_downloading() -> bool:
	return _is_downloading

func get_releases_url() -> String:
	return "https://github.com/%s/releases/latest" % repo_slug

func open_releases_page() -> void:
	OS.shell_open(get_releases_url())

func resolve_target_exe_path(exported: bool, exe_path: String, asset: String) -> String:
	if exported:
		return exe_path
	var build_dir := ProjectSettings.globalize_path("res://build")
	return build_dir.path_join(asset)

func check_for_updates() -> void:
	if is_busy():
		return
	_load_local_version()
	_is_checking = true
	check_started.emit()
	var url := "https://api.github.com/repos/%s/releases/latest" % repo_slug
	var headers := PackedStringArray([
		"User-Agent: GraveHollUpdater/1.3",
		"Accept: application/vnd.github+json",
	])
	var err := _http_api.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_checking = false
		error_occurred.emit(Loc.t("İnternet isteği başlatılamadı (Hata %d)." % err, "Could not start network request (Error %d)." % err))

func _on_api_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		error_occurred.emit(Loc.t("GitHub sunucusuna bağlanılamadı. İnternet bağlantını kontrol et.", "Could not reach GitHub. Check your internet connection."))
		return
	if response_code != 200:
		error_occurred.emit(Loc.t("GitHub Release bilgisi alınamadı (HTTP %d)." % response_code, "Failed to fetch GitHub Release info (HTTP %d)." % response_code))
		return

	var txt := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		error_occurred.emit(Loc.t("Sunucu yanıtı okunamadı.", "Could not parse server response."))
		return

	var data: Dictionary = parsed
	var tag := str(data.get("tag_name", "")).strip_edges()
	if tag.begins_with("v") or tag.begins_with("V"):
		tag = tag.substr(1)
	if tag.is_empty():
		error_occurred.emit(Loc.t("Geçerli bir sürüm etiketi bulunamadı.", "No valid version tag found."))
		return

	latest_version = tag
	latest_notes = str(data.get("body", "")).strip_edges()
	latest_download_url = ""
	latest_size_bytes = 0

	var assets: Array = data.get("assets", [])
	for a in assets:
		if a is Dictionary and str(a.get("name", "")) == asset_name:
			latest_download_url = str(a.get("browser_download_url", ""))
			latest_size_bytes = int(a.get("size", 0))
			break

	if _is_newer_version(latest_version, current_version):
		if latest_download_url.is_empty():
			error_occurred.emit(Loc.t("Yeni sürüm (v%s) bulundu ama içinde %s yok!" % [latest_version, asset_name], "Found v%s but %s asset is missing!" % [latest_version, asset_name]))
			return
		var size_mb := float(latest_size_bytes) / (1024.0 * 1024.0)
		update_available.emit(latest_version, current_version, size_mb, latest_notes)
	else:
		up_to_date.emit(current_version)

func _check_dir_writable(dir_path: String) -> bool:
	var probe := dir_path.path_join(".graveholl_upd_probe")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("ok")
	f.close()
	DirAccess.remove_absolute(probe)
	return true

func start_download_and_apply() -> void:
	if is_busy() or latest_download_url.is_empty():
		return

	var exported := is_exported_build()
	_final_exe_path = resolve_target_exe_path(exported, OS.get_executable_path(), asset_name)
	var target_dir := _final_exe_path.get_base_dir()
	if not exported:
		DirAccess.make_dir_recursive_absolute(target_dir)

	if not _check_dir_writable(target_dir):
		error_occurred.emit(Loc.t(
			"Oyun klasörüne yazma izni yok (%s). Yönetici olarak çalıştır veya 'TARAYICIDA İNDİR' kullan." % target_dir,
			"No write permission in game folder (%s). Run as Admin or use 'DOWNLOAD IN BROWSER'." % target_dir
		))
		return

	_download_target_path = _final_exe_path + ".new"
	if FileAccess.file_exists(_download_target_path):
		DirAccess.remove_absolute(_download_target_path)

	_is_downloading = true
	_last_progress_bytes = 0
	_last_progress_time_ms = Time.get_ticks_msec()
	_http_dl.download_file = _download_target_path
	var total_mb := float(latest_size_bytes) / (1024.0 * 1024.0)
	download_started.emit(latest_version, total_mb)

	var headers := PackedStringArray(["User-Agent: GraveHollUpdater/1.3"])
	var err := _http_dl.request(latest_download_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_downloading = false
		error_occurred.emit(Loc.t("İndirme başlatılamadı (Hata %d)." % err, "Could not start download (Error %d)." % err))

func cancel_download() -> void:
	if not _is_downloading:
		return
	_is_downloading = false
	_http_dl.cancel_request()
	if not _download_target_path.is_empty() and FileAccess.file_exists(_download_target_path):
		DirAccess.remove_absolute(_download_target_path)
	download_cancelled.emit()

func _process(_delta: float) -> void:
	if not _is_downloading:
		return
	var got := _http_dl.get_downloaded_bytes()
	var now_ms := Time.get_ticks_msec()
	if got > _last_progress_bytes:
		_last_progress_bytes = got
		_last_progress_time_ms = now_ms
	elif now_ms - _last_progress_time_ms > STALL_TIMEOUT_MS:
		_is_downloading = false
		_http_dl.cancel_request()
		if not _download_target_path.is_empty() and FileAccess.file_exists(_download_target_path):
			DirAccess.remove_absolute(_download_target_path)
		error_occurred.emit(Loc.t(
			"İndirme zaman aşımına uğradı (bağlantı durdu). Tekrar dene veya 'TARAYICIDA İNDİR' kullan.",
			"Download stalled (connection timed out). Retry or use 'DOWNLOAD IN BROWSER'."
		))
		return

	var tot := _http_dl.get_body_size()
	if tot <= 0:
		tot = latest_size_bytes
	var pct := clampf(float(got) / maxf(1.0, float(tot)) * 100.0, 0.0, 100.0)
	download_progress.emit(pct, float(got) / (1024.0 * 1024.0), float(tot) / (1024.0 * 1024.0))

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if not _is_downloading:
		return
	_is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if FileAccess.file_exists(_download_target_path):
			DirAccess.remove_absolute(_download_target_path)
		error_occurred.emit(Loc.t(
			"İndirme başarısız oldu (Kod: %d / HTTP %d). Tekrar dene veya 'TARAYICIDA İNDİR' kullan." % [result, response_code],
			"Download failed (Code: %d / HTTP %d). Retry or use 'DOWNLOAD IN BROWSER'." % [result, response_code]
		))
		return

	# Sanity check file size (> 10 MB for a valid Godot .exe)
	var f := FileAccess.open(_download_target_path, FileAccess.READ)
	var fsize := f.get_length() if f != null else 0
	if f != null:
		f.close()
	if fsize < MIN_VALID_EXE_BYTES:
		DirAccess.remove_absolute(_download_target_path)
		error_occurred.emit(Loc.t("İndirilen dosya bozuk veya eksik görünüyor.", "Downloaded file appears corrupted or incomplete."))
		return

	download_progress.emit(100.0, float(fsize) / (1024.0 * 1024.0), float(fsize) / (1024.0 * 1024.0))
	_apply_downloaded_update()

static func _ps_quote(s: String) -> String:
	return "'" + s.replace("'", "''") + "'"

static func build_windows_updater_ps1(pid: int, new_exe: String, final_exe: String, ver_path: String, ver_json: String, log_path: String) -> String:
	var q_new := _ps_quote(new_exe.replace("/", "\\"))
	var q_exe := _ps_quote(final_exe.replace("/", "\\"))
	var q_dir := _ps_quote(final_exe.get_base_dir().replace("/", "\\"))
	var q_ver := _ps_quote(ver_path.replace("/", "\\"))
	var q_json := _ps_quote(ver_json)
	var q_log := _ps_quote(log_path.replace("/", "\\"))
	var lines := PackedStringArray([
		"$ErrorActionPreference = 'Stop'",
		"$targetPid = %d" % pid,
		"$newExe = %s" % q_new,
		"$finalExe = %s" % q_exe,
		"$exeDir = %s" % q_dir,
		"$verPath = %s" % q_ver,
		"$verJson = %s" % q_json,
		"$logPath = %s" % q_log,
		"try {",
		"  if ($targetPid -gt 0) {",
		"    try { Wait-Process -Id $targetPid -Timeout 15 -ErrorAction SilentlyContinue } catch {}",
		"  }",
		"  Start-Sleep -Milliseconds 600",
		"  $swapped = $false",
		"  for ($i = 0; $i -lt 30; $i++) {",
		"    try {",
		"      Move-Item -LiteralPath $newExe -Destination $finalExe -Force",
		"      $swapped = $true",
		"      break",
		"    } catch {",
		"      Start-Sleep -Milliseconds 500",
		"    }",
		"  }",
		"  if (-not $swapped) {",
		"    Copy-Item -LiteralPath $newExe -Destination $finalExe -Force",
		"    Remove-Item -LiteralPath $newExe -Force -ErrorAction SilentlyContinue",
		"  }",
		"  [System.IO.File]::WriteAllText($verPath, $verJson, (New-Object System.Text.UTF8Encoding($false)))",
		"  Start-Process -FilePath $finalExe -WorkingDirectory $exeDir",
		"  if (Test-Path -LiteralPath $logPath) { Remove-Item -LiteralPath $logPath -Force -ErrorAction SilentlyContinue }",
		"  Remove-Item -LiteralPath $MyInvocation.MyCommand.Path -Force -ErrorAction SilentlyContinue",
		"} catch {",
		"  [System.IO.File]::WriteAllText($logPath, $_.Exception.ToString(), (New-Object System.Text.UTF8Encoding($false)))",
		"  exit 1",
		"}",
	])
	return "\r\n".join(lines) + "\r\n"

static func write_utf8_bom_file(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
	f.store_buffer(text.to_utf8_buffer())
	f.close()
	return true

func _apply_downloaded_update() -> void:
	var exe_dir := _final_exe_path.get_base_dir()
	var ver_path := exe_dir.path_join("version.json")
	var ver_json := JSON.stringify({
		"version": latest_version,
		"repo": repo_slug,
		"asset_name": asset_name,
	}, "  ") + "\n"

	if is_exported_build() and OS.get_name() == "Windows":
		# Write UTF-8 BOM PowerShell swapper (handles Turkish chars, waits on exact PID, no timeout stdin error)
		var ps1_path := exe_dir.path_join("_apply_update.ps1")
		var log_path := exe_dir.path_join("_update_error.log")
		var ps1_src := build_windows_updater_ps1(OS.get_process_id(), _download_target_path, _final_exe_path, ver_path, ver_json, log_path)
		if write_utf8_bom_file(ps1_path, ps1_src):
			var ps_pid := OS.create_process("powershell.exe", PackedStringArray([
				"-NoProfile",
				"-ExecutionPolicy", "Bypass",
				"-WindowStyle", "Hidden",
				"-File", ps1_path.replace("/", "\\"),
			]))
			if ps_pid > 0:
				update_ready_to_restart.emit(_final_exe_path, latest_version)
				get_tree().quit(0)
				return

		# Fallback: UTF-8 cmd.exe swapper using ping (never fails on non-interactive stdin)
		var bat_path := exe_dir.path_join("_apply_update.bat")
		var win_new := _download_target_path.replace("/", "\\")
		var win_exe := _final_exe_path.replace("/", "\\")
		var bat := "@echo off\r\n"
		bat += "chcp 65001 >nul\r\n"
		bat += "ping 127.0.0.1 -n 3 >nul\r\n"
		bat += "set /a tries=0\r\n"
		bat += ":retry\r\n"
		bat += "move /Y \"%s\" \"%s\" >nul 2>&1\r\n" % [win_new, win_exe]
		bat += "if errorlevel 1 (\r\n"
		bat += "  set /a tries+=1\r\n"
		bat += "  if %tries% GEQ 30 goto fail\r\n"
		bat += "  ping 127.0.0.1 -n 2 >nul\r\n"
		bat += "  goto retry\r\n"
		bat += ")\r\n"
		bat += "start \"\" \"%s\"\r\n" % win_exe
		bat += "del \"%~f0\"\r\n"
		bat += "exit /b 0\r\n"
		bat += ":fail\r\n"
		bat += "exit /b 1\r\n"
		var bf := FileAccess.open(bat_path, FileAccess.WRITE)
		if bf != null:
			bf.store_string(bat)
			bf.close()
			var vf := FileAccess.open(ver_path, FileAccess.WRITE)
			if vf != null:
				vf.store_string(ver_json)
				vf.close()
			var cmd_pid := OS.create_process("cmd.exe", PackedStringArray(["/c", bat_path.replace("/", "\\")]))
			if cmd_pid > 0:
				update_ready_to_restart.emit(_final_exe_path, latest_version)
				get_tree().quit(0)
				return
		error_occurred.emit(Loc.t("Güncelleme betiği başlatılamadı.", "Could not launch updater script."))
	else:
		# Dev / editor mode: move directly into build/GraveHoll.exe without killing editor!
		if FileAccess.file_exists(_final_exe_path):
			DirAccess.remove_absolute(_final_exe_path)
		DirAccess.rename_absolute(_download_target_path, _final_exe_path)
		var vf := FileAccess.open(ver_path, FileAccess.WRITE)
		if vf != null:
			vf.store_string(ver_json)
			vf.close()
		current_version = latest_version
		update_ready_to_restart.emit(_final_exe_path, latest_version)

static func _is_newer_version(remote_v: String, local_v: String) -> bool:
	var rp := remote_v.split(".")
	var lp := local_v.split(".")
	var n := maxi(rp.size(), lp.size())
	for i in n:
		var rv := int(rp[i]) if i < rp.size() else 0
		var lv := int(lp[i]) if i < lp.size() else 0
		if rv > lv:
			return true
		if rv < lv:
			return false
	return false
