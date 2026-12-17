class_name SaveManager
extends Node

signal achievement_unlocked(ach: Dictionary)
signal hybrid_discovered(hid: String)
signal save_updated()

const SAVE_PATH_USER := "user://graveholl_save.json"
const LEGACY_PATH_LOCAL := "res://graveholl_save.json"

const SKILLS: Array[Dictionary] = [
	{"id": "tower_dmg_1",  "branch": "Kule Gücü",  "name": "Çelik Mühimmat",     "cost": 2, "desc": "Tüm kulelerin hasarı kalıcı +%10 artar.", "stat": "dmg", "val": 0.10},
	{"id": "tower_spd_1",  "branch": "Kule Gücü",  "name": "Usta Mühendisler",   "cost": 2, "desc": "Tüm kulelerin saldırı hızı kalıcı +%10 artar.", "stat": "spd", "val": 0.10},
	{"id": "tower_rng_1",  "branch": "Kule Gücü",  "name": "Keskin Gözcüler",    "cost": 3, "desc": "Tüm kulelerin menzili kalıcı +%10 artar.", "stat": "rng", "val": 0.10},
	{"id": "tower_dmg_2",  "branch": "Kule Gücü",  "name": "Kraliyet Topçusu",   "cost": 4, "desc": "Tüm kulelerin hasarı kalıcı +%15 daha artar.", "stat": "dmg", "val": 0.15},
	{"id": "start_gold_1", "branch": "Ekonomi",    "name": "Kraliyet Hazinesi",  "cost": 2, "desc": "Her seviyeye +35 ekstra altınla başlarsın.", "stat": "start_gold", "val": 35.0},
	{"id": "bounty_1",     "branch": "Ekonomi",    "name": "Ganimet Vergisi",    "cost": 3, "desc": "Öldürülen düşmanlardan kalıcı +%12 altın kazan.", "stat": "gold", "val": 0.12},
	{"id": "castle_hp_1",  "branch": "Savunma",    "name": "Güçlendirilmiş Sur", "cost": 2, "desc": "Maksimum Kale Canı kalıcı +4 artar.", "stat": "lives", "val": 4.0},
	{"id": "trap_cd_1",    "branch": "Savunma",    "name": "Hızlı Tuzakçılar",   "cost": 3, "desc": "Tüm aktif tuzak bekleme süresi %18 azalır.", "stat": "trap_cd", "val": 0.18},
	{"id": "combo_pow_1",  "branch": "Sinerji",    "name": "Elemental Ustalık",  "cost": 3, "desc": "Tüm elemental kombo hasarları +%25 artar.", "stat": "combo", "val": 0.25},
	{"id": "hybrid_boost", "branch": "Sinerji",    "name": "Kadim Sentez",       "cost": 5, "desc": "Hibrit ve Sv.4 Efsanevi kuleler +%18 ekstra hasar verir!", "stat": "hybrid_dmg", "val": 0.18},
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_win",      "title": "İlk Zafer",          "desc": "Herhangi bir seviyeyi tamamla.",                    "bonus_stars": 1},
	{"id": "flawless",       "title": "Çiziksiz Kale",      "desc": "Hiç can kaybetmeden bir seviyeyi bitir.",           "bonus_stars": 2},
	{"id": "first_hybrid",   "title": "Simya Ustası",       "desc": "İlk kez bir Hibrit Kule sentezle.",                 "bonus_stars": 1},
	{"id": "three_hybrids",  "title": "Hibrit Mimarı",      "desc": "Tek maçta 3 farklı Hibrit Kule kur.",               "bonus_stars": 2},
	{"id": "legendary_4",    "title": "Efsanevi Güç",       "desc": "İki Sv.3 kuleyi birleştirip SVY 4 Efsanevi yap.",   "bonus_stars": 2},
	{"id": "combo_15",       "title": "Elemental Fırtına",  "desc": "Tek maçta 15 elemental kombo tetikle.",             "bonus_stars": 1},
	{"id": "boss_slayer",    "title": "Boss Avcısı",        "desc": "Bir Boss düşmanı yok et.",                          "bonus_stars": 1},
	{"id": "hard_victory",   "title": "Çelik İrade",        "desc": "Zor veya Kâbus modunda bir seviye kazan.",          "bonus_stars": 2},
	{"id": "region1_clear",  "title": "Yeşilvadi Kahramanı","desc": "1. Bölge finalini (1-5) tamamla.",                  "bonus_stars": 2},
	{"id": "region2_win",    "title": "Küllerin Efendisi",  "desc": "2. Bölge (Küller Vadisi) içinde bir seviye kazan.", "bonus_stars": 2},
	{"id": "region3_win",    "title": "Buzul Fatihi",       "desc": "3. Bölge (Buzul Zirvesi) içinde bir seviye kazan.", "bonus_stars": 2},
	{"id": "region4_win",    "title": "Bataklık Avcısı",    "desc": "4. Bölge (Lanetli Bataklık) içinde bir seviye kazan.", "bonus_stars": 2},
	{"id": "lich_slayer",    "title": "Filakteri Kıran",    "desc": "3 fazlı Lich Kral Boss'unu alt et.",                "bonus_stars": 2},
	{"id": "challenge_champ","title": "Meydan Okuma Ustası","desc": "En az 3 farklı Meydan Okuma görevini tamamla.",     "bonus_stars": 3},
]

var level_stars: Dictionary = {}
var level_best_diff: Dictionary = {} # level_id -> "normal" | "hard" | "nightmare" (E12 badges!)
var endless_records: Dictionary = {} # region_idx_str -> best_wave (E7 Endless Siege!)
var completed_challenges: Dictionary = {} # challenge_id -> true (v1.3.0 Challenge Mode!)
var unlocked_skills: Dictionary = {}
var unlocked_achievements: Dictionary = {}
var discovered_hybrids: Dictionary = {} # hybrid_id -> true (discovered as you merge!)
var total_kills_all_time: int = 0
var settings: Dictionary = {
	"music_vol": 0.55,
	"sfx_vol": 0.80,
	"fullscreen": false,
	"show_damage_nums": true,
	"screen_shake": true,
	"shake_strength": 1.0, # 0.0 .. 1.0 (E5)
	"reduce_flash": false, # E5 accessibility
	"language": "tr",
	"pan_speed": 1.0,
}

func _ready() -> void:
	load_data()

const SAVE_VERSION := 4

func _pick_save_path(for_write: bool) -> String:
	# Ç5: Strictly persist inside user:// (never clobbered by exe updates!).
	# On read, if no user:// save exists yet, gracefully migrate legacy res:// save once.
	if for_write:
		return SAVE_PATH_USER
	if FileAccess.file_exists(SAVE_PATH_USER) or FileAccess.file_exists(SAVE_PATH_USER + ".bak"):
		return SAVE_PATH_USER
	if FileAccess.file_exists(LEGACY_PATH_LOCAL) or FileAccess.file_exists(LEGACY_PATH_LOCAL + ".bak"):
		return LEGACY_PATH_LOCAL
	return ""

func _migrate_save(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	if v < 2:
		if not d.has("discovered_hybrids") or typeof(d["discovered_hybrids"]) != TYPE_DICTIONARY:
			d["discovered_hybrids"] = {}
		d["version"] = 2
		v = 2
	if v < 3:
		if not d.has("level_best_diff") or typeof(d["level_best_diff"]) != TYPE_DICTIONARY:
			d["level_best_diff"] = {}
		if not d.has("endless_records") or typeof(d["endless_records"]) != TYPE_DICTIONARY:
			d["endless_records"] = {}
		d["version"] = 3
		v = 3
	if v < 4:
		if not d.has("completed_challenges") or typeof(d["completed_challenges"]) != TYPE_DICTIONARY:
			d["completed_challenges"] = {}
		d["version"] = 4
	return d

func load_data(override_path: String = "") -> bool:
	var base := override_path if not override_path.is_empty() else _pick_save_path(false)
	if base.is_empty():
		return false
	var d: Dictionary = {}
	for candidate in [base, base + ".bak"]:
		if FileAccess.file_exists(candidate):
			var f := FileAccess.open(candidate, FileAccess.READ)
			if f == null:
				continue
			var jp := JSON.new()
			if jp.parse(f.get_as_text()) == OK and typeof(jp.data) == TYPE_DICTIONARY:
				var cand_dict: Dictionary = jp.data
				if int(cand_dict.get("version", 1)) <= SAVE_VERSION:
					d = _migrate_save(cand_dict)
					f.close()
					break
			f.close()
	if d.is_empty():
		return false
	if d.has("level_stars") and typeof(d["level_stars"]) == TYPE_DICTIONARY:
		level_stars = d["level_stars"]
	if d.has("level_best_diff") and typeof(d["level_best_diff"]) == TYPE_DICTIONARY:
		level_best_diff = d["level_best_diff"]
	if d.has("endless_records") and typeof(d["endless_records"]) == TYPE_DICTIONARY:
		endless_records = d["endless_records"]
	if d.has("completed_challenges") and typeof(d["completed_challenges"]) == TYPE_DICTIONARY:
		completed_challenges = d["completed_challenges"]
	if d.has("unlocked_skills") and typeof(d["unlocked_skills"]) == TYPE_DICTIONARY:
		unlocked_skills = d["unlocked_skills"]
	if d.has("unlocked_achievements") and typeof(d["unlocked_achievements"]) == TYPE_DICTIONARY:
		unlocked_achievements = d["unlocked_achievements"]
	if d.has("discovered_hybrids") and typeof(d["discovered_hybrids"]) == TYPE_DICTIONARY:
		discovered_hybrids = d["discovered_hybrids"]
	total_kills_all_time = int(d.get("total_kills_all_time", 0))
	if d.has("settings") and typeof(d["settings"]) == TYPE_DICTIONARY:
		for k in d["settings"].keys():
			settings[k] = d["settings"][k]
	if not settings.has("shake_strength"):
		settings["shake_strength"] = 1.0 if bool(settings.get("screen_shake", true)) else 0.0
	Loc.set_lang(str(settings.get("language", "tr")))
	# One-time migration if loaded from legacy res:// path
	if base == LEGACY_PATH_LOCAL and override_path.is_empty():
		save_data()
	return true

func save_data(override_path: String = "") -> Error:
	var path := override_path if not override_path.is_empty() else _pick_save_path(true)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var payload := {
		"version": SAVE_VERSION,
		"level_stars": level_stars,
		"level_best_diff": level_best_diff,
		"endless_records": endless_records,
		"completed_challenges": completed_challenges,
		"unlocked_skills": unlocked_skills,
		"unlocked_achievements": unlocked_achievements,
		"discovered_hybrids": discovered_hybrids,
		"total_kills_all_time": total_kills_all_time,
		"settings": settings,
	}
	var ok := f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	if not ok:
		return ERR_FILE_CANT_WRITE
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := abs_path + ".bak"
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(abs_path, abs_bak)
	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if override_path.is_empty():
		save_updated.emit()
	return err

func get_total_earned_stars() -> int:
	var total := 0
	for v in level_stars.values():
		total += int(v)
	for ach in ACHIEVEMENTS:
		if unlocked_achievements.get(ach["id"], false):
			total += int(ach["bonus_stars"])
	total += completed_challenges.size() * 3
	return total

func get_spent_stars() -> int:
	var spent := 0
	for sk in SKILLS:
		if unlocked_skills.get(sk["id"], false):
			spent += int(sk["cost"])
	return spent

func get_available_stars() -> int:
	return maxi(0, get_total_earned_stars() - get_spent_stars())

func record_level_stars(level_id: String, stars: int, diff_id: String = "normal") -> void:
	var prev := int(level_stars.get(level_id, 0))
	if stars > prev:
		level_stars[level_id] = stars
	var diff_rank := {"normal": 1, "hard": 2, "nightmare": 3}
	var prev_diff: String = str(level_best_diff.get(level_id, ""))
	if int(diff_rank.get(diff_id, 1)) > int(diff_rank.get(prev_diff, 0)):
		level_best_diff[level_id] = diff_id
	save_data()

func record_endless_wave(region_idx: int, wave_num: int) -> bool:
	var k := str(region_idx)
	var prev := int(endless_records.get(k, 0))
	if wave_num > prev:
		endless_records[k] = wave_num
		save_data()
		return true
	return false

func get_endless_record(region_idx: int) -> int:
	return int(endless_records.get(str(region_idx), 0))

func record_challenge_clear(challenge_id: String) -> bool:
	if challenge_id.is_empty():
		return false
	var first_clear := not bool(completed_challenges.get(challenge_id, false))
	completed_challenges[challenge_id] = true
	if completed_challenges.size() >= 3:
		try_unlock_achievement("challenge_champ")
	save_data()
	return first_clear

func is_challenge_completed(challenge_id: String) -> bool:
	return bool(completed_challenges.get(challenge_id, false))

func unlock_skill(skill_id: String) -> bool:
	if unlocked_skills.get(skill_id, false):
		return false
	for sk in SKILLS:
		if sk["id"] == skill_id:
			var cost: int = int(sk["cost"])
			if get_available_stars() < cost:
				return false
			unlocked_skills[skill_id] = true
			save_data()
			return true
	return false

func reset_skills() -> void:
	unlocked_skills.clear()
	save_data()

func is_hybrid_discovered(hid: String) -> bool:
	return bool(discovered_hybrids.get(hid, false))

func discover_hybrid(hid: String) -> bool:
	if discovered_hybrids.get(hid, false):
		return false
	discovered_hybrids[hid] = true
	save_data()
	hybrid_discovered.emit(hid)
	return true

func try_unlock_achievement(ach_id: String) -> bool:
	if unlocked_achievements.get(ach_id, false):
		return false
	for ach in ACHIEVEMENTS:
		if ach["id"] == ach_id:
			unlocked_achievements[ach_id] = true
			save_data()
			achievement_unlocked.emit(ach)
			return true
	return false

func get_skill_bonuses() -> Dictionary:
	var b := {
		"dmg": 0.0, "spd": 0.0, "rng": 0.0, "start_gold": 0.0,
		"gold": 0.0, "lives": 0.0, "trap_cd": 0.0, "combo": 0.0, "hybrid_dmg": 0.0,
	}
	for sk in SKILLS:
		if unlocked_skills.get(sk["id"], false):
			var st: String = sk["stat"]
			b[st] = float(b.get(st, 0.0)) + float(sk["val"])
	return b
