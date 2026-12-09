class_name UpdateManager
extends Node

signal check_started()
signal up_to_date(current_ver: String)
signal update_available(latest_ver: String, current_ver: String, size_mb: float, notes: String)
signal download_started(latest_ver: String, total_mb: float)
signal download_progress(pct: float, downloaded_mb: float, total_mb: float)
signal update_ready_to_restart(target_exe: String, latest_ver: String)
signal error_occurred(msg: String)

const DEFAULT_REPO := "mertdmrc8/GraveHoll"
const DEFAULT_ASSET := "GraveHoll.exe"
const FALLBACK_VERSION := "1.0.1"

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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_local_version()

	_http_api = HTTPRequest.new()
	_http_api.use_threads = true
	_http_api.timeout = 15.0
	_http_api.request_completed.connect(_on_api_completed)
	add_child(_http_api)

	_http_dl = HTTPRequest.new()
	_http_dl.use_threads = true
	_http_dl.timeout = 0.0
	_http_dl.request_completed.connect(_on_download_completed)
	add_child(_http_dl)

func _load_local_version() -> void:
	# Prefer external version.json next to GraveHoll.exe in standalone mode, else res://version.json
	var candidates: Array[String] = []
	if OS.has_feature("standalone"):
		candidates.append(OS.get_executable_path().get_base_dir().path_join("version.json"))
	candidates.append("res://version.json")

	for path in candidates:
		if FileAccess.file_exists(path):
			var txt := FileAccess.get_file_as_string(path)
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				current_version = str(parsed.get("version", FALLBACK_VERSION)).strip_edges()
				repo_slug = str(parsed.get("repo", DEFAULT_REPO)).strip_edges()
				asset_name = str(parsed.get("asset_name", DEFAULT_ASSET)).strip_edges()
				return

func is_busy() -> bool:
	return _is_checking or _is_downloading

func check_for_updates() -> void:
	if is_busy():
		return
	_load_local_version()
	_is_checking = true
	check_started.emit()
	var url := "https://api.github.com/repos/%s/releases/latest" % repo_slug
	var headers := PackedStringArray([
		"User-Agent: GraveHollUpdater/1.0",
		"Accept: application/vnd.github+json",
	])
	var err := _http_api.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_checking = false
		error_occurred.emit("İnternet isteği başlatılamadı (Hata %d)." % err)

func _on_api_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		error_occurred.emit("GitHub sunucusuna bağlanılamadı. İnternet bağlantını kontrol et.")
		return
	if response_code != 200:
		error_occurred.emit("GitHub Release bilgisi alınamadı (HTTP %d)." % response_code)
		return

	var txt := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		error_occurred.emit("Sunucu yanıtı okunamadı.")
		return

	var data: Dictionary = parsed
	var tag := str(data.get("tag_name", "")).strip_edges()
	if tag.begins_with("v") or tag.begins_with("V"):
		tag = tag.substr(1)
	if tag.is_empty():
		error_occurred.emit("Geçerli bir sürüm etiketi bulunamadı.")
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
			error_occurred.emit("Yeni sürüm (v%s) bulundu ama içinde %s yok!" % [latest_version, asset_name])
			return
		var size_mb := float(latest_size_bytes) / (1024.0 * 1024.0)
		update_available.emit(latest_version, current_version, size_mb, latest_notes)
	else:
		up_to_date.emit(current_version)

func start_download_and_apply() -> void:
	if is_busy() or latest_download_url.is_empty():
		return

	if OS.has_feature("standalone"):
		_final_exe_path = OS.get_executable_path()
		_download_target_path = _final_exe_path + ".new"
	else:
		var build_dir := ProjectSettings.globalize_path("res://build")
		DirAccess.make_dir_recursive_absolute(build_dir)
		_final_exe_path = build_dir.path_join(asset_name)
		_download_target_path = _final_exe_path + ".new"

	_is_downloading = true
	_http_dl.download_file = _download_target_path
	var total_mb := float(latest_size_bytes) / (1024.0 * 1024.0)
	download_started.emit(latest_version, total_mb)

	var headers := PackedStringArray(["User-Agent: GraveHollUpdater/1.0"])
	var err := _http_dl.request(latest_download_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_is_downloading = false
		error_occurred.emit("İndirme başlatılamadı (Hata %d)." % err)

func _process(_delta: float) -> void:
	if not _is_downloading:
		return
	var got := _http_dl.get_downloaded_bytes()
	var tot := _http_dl.get_body_size()
	if tot <= 0:
		tot = latest_size_bytes
	var pct := clampf(float(got) / maxf(1.0, float(tot)) * 100.0, 0.0, 100.0)
	download_progress.emit(pct, float(got) / (1024.0 * 1024.0), float(tot) / (1024.0 * 1024.0))

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if FileAccess.file_exists(_download_target_path):
			DirAccess.remove_absolute(_download_target_path)
		error_occurred.emit("İndirme başarısız oldu (Kod: %d / HTTP %d)." % [result, response_code])
		return

	# Sanity check file size (> 10 MB for a valid Godot .exe)
	var f := FileAccess.open(_download_target_path, FileAccess.READ)
	var fsize := f.get_length() if f != null else 0
	if f != null:
		f.close()
	if fsize < 10 * 1024 * 1024:
		DirAccess.remove_absolute(_download_target_path)
		error_occurred.emit("İndirilen dosya bozuk veya eksik görünüyor.")
		return

	download_progress.emit(100.0, float(fsize) / (1024.0 * 1024.0), float(fsize) / (1024.0 * 1024.0))
	_apply_downloaded_update()

func _apply_downloaded_update() -> void:
	var exe_dir := _final_exe_path.get_base_dir()
	var ver_path := exe_dir.path_join("version.json")
	var ver_json := JSON.stringify({
		"version": latest_version,
		"repo": repo_slug,
		"asset_name": asset_name,
	}, "  ")
	var vf := FileAccess.open(ver_path, FileAccess.WRITE)
	if vf != null:
		vf.store_string(ver_json + "\n")
		vf.close()

	if OS.has_feature("standalone") and OS.get_name() == "Windows":
		# Write self-deleting swap & relaunch batch script next to GraveHoll.exe
		var bat_path := exe_dir.path_join("_apply_update.bat")
		var win_new := _download_target_path.replace("/", "\\")
		var win_exe := _final_exe_path.replace("/", "\\")
		var bat := "@echo off\r\n"
		bat += "timeout /t 2 /nobreak >nul\r\n"
		bat += ":retry\r\n"
		bat += "move /Y \"%s\" \"%s\" >nul 2>&1\r\n" % [win_new, win_exe]
		bat += "if errorlevel 1 (\r\n"
		bat += "  timeout /t 1 /nobreak >nul\r\n"
		bat += "  goto retry\r\n"
		bat += ")\r\n"
		bat += "start \"\" \"%s\"\r\n" % win_exe
		bat += "del \"%%~f0\"\r\n"
		var bf := FileAccess.open(bat_path, FileAccess.WRITE)
		if bf != null:
			bf.store_string(bat)
			bf.close()
			update_ready_to_restart.emit(_final_exe_path, latest_version)
			OS.create_process("cmd.exe", PackedStringArray(["/c", bat_path.replace("/", "\\")]))
			get_tree().quit(0)
			return
		error_occurred.emit("Güncelleme betiği yazılamadı.")
	else:
		# Dev / editor mode: move directly into build/GraveHoll.exe without killing editor!
		if FileAccess.file_exists(_final_exe_path):
			DirAccess.remove_absolute(_final_exe_path)
		DirAccess.rename_absolute(_download_target_path, _final_exe_path)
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
