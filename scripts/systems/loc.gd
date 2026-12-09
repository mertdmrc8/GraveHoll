class_name Loc
extends RefCounted

# ==============================================================================
# GRAVEHOLL BILINGUAL LOCALIZATION (TR / EN)
# Switchable live at runtime from Main Menu & Settings — persisted in SaveManager!
# ==============================================================================

static var lang: String = "tr" # "tr" | "en"

static func is_en() -> bool:
	return lang == "en"

static func set_lang(code: String) -> void:
	lang = "en" if code == "en" else "tr"

static func t(tr_text: String, en_text: String) -> String:
	return en_text if lang == "en" else tr_text

# Dictionary lookup for data-driven GameData names/descriptions/labels when in EN mode
const EN_MAP: Dictionary = {
	# Difficulties
	"NORMAL": "NORMAL",
	"ZOR": "HARD",
	"KÂBUS": "NIGHTMARE",

	# Regions
	"Yeşilvadi Sınırı": "Greenvale Frontier",
	"5 Benzersiz Harita • Ork Kampı, 3 Yol & Çift Üs": "5 Unique Maps • Orc Camp, 3 Lanes & Twin Bases",
	"Küller Vadisi": "Ashen Caldera",
	"5 Volkanik Harita • İblis Kaleleri, Lav Adası & 3 Yol": "5 Volcanic Maps • Demon Forts, Lava Island & 3 Lanes",
	"Buzul Zirvesi": "Glacier Summit",
	"5 Buzul Harita • İkiz Köprüler, 3 Yol & Buz Kalesi": "5 Frost Maps • Twin Bridges, 3 Lanes & Ice Citadel",
	"Karanlık Bataklık": "Shadow Mire",
	"Lanetli Sular & Zehirli Bataklık (Yakında)": "Cursed Waters & Venom Fen (Coming Soon)",
	"Kara Hisar": "Obsidian Citadel",
	"Karanlık Lord'un Kalesi (Yakında)": "Dark Lord's Stronghold (Coming Soon)",

	# Level Names
	"Dolambaçlı Vadi": "Winding Valley",
	"Çatal Vadi Kuşatması": "Forked Valley Siege",
	"Ork Kampı Baskını": "Orc Camp Raid",
	"Üçlü Geçit Kavşağı": "Three-Lane Crossroads",
	"Çift Üs: Son Direniş": "Twin Bases: Last Stand",
	"Küller Sınırı": "Ashen Border",
	"İblis Kaleleri": "Demon Fortresses",
	"Lav Adası Kuşatması": "Lava Island Siege",
	"Üçlü Cehennem Geçidi": "Hell Tri-Lane",
	"Volkan Lordu'nun Kalesi": "Volcano Overlord's Keep",
	"Buzul Geçidi": "Glacier Pass",
	"Buz Çatalı": "Frost Fork",
	"İkiz Buz Köprüleri": "Twin Ice Bridges",
	"Üçlü Kar Geçidi": "Snow Tri-Lane",
	"Buz Kralı'nın Kalesi": "Frost King's Citadel",

	# Towers & Hybrids
	"Taş Karakol": "Stone Outpost",
	"Seri Taş Atışı": "Rapid Stone Sling",
	"Ateş Kulesi": "Fire Tower",
	"Alan Yakan Kor": "AoE Burning Embers",
	"Mancınık Kulesi": "Catapult Tower",
	"Uzun Menzil Kaya": "Long-Range Boulder",
	"Buz Kulesi": "Ice Tower",
	"Yavaşlatan Buz": "Slowing Frost",
	"Şimşek Kulesi": "Lightning Tower",
	"Sıçrayan Yıldırım": "Chain Lightning",
	"Balista": "Ballista",
	"Zırh Delen Ok": "Armor-Piercing Bolt",
	"Sismik Kule": "Seismic Tower",
	"Yerden Şok Dalgası": "Ground Shockwave",
	"Asit Kulesi": "Acid Tower",
	"Zırh Aşındıran Sıvı": "Armor-Melting Acid",
	"Rün Kulesi": "Rune Tower",
	"Saldırı Hızı Aurası": "Attack Speed Aura",
	"Volkan Kulesi": "Volcano Tower",
	"Lav Şok Dalgası": "Lava Shockwave",
	"Buzul Fırtınası": "Glacial Storm",
	"Donduran Yıldırım": "Freezing Lightning",
	"Veba Mancınığı": "Plague Catapult",
	"Dev Asit Kayası": "Giant Acid Boulder",
	"Fırtına Balistası": "Storm Ballista",
	"Yıldırım Mızrağı": "Thunder Spear",
	"Kıyamet Topu": "Doom Cannon",
	"Meteor Yağmuru": "Meteor Bombard",
	"Ayaz Mızrağı": "Frost Spear",
	"Donduran Ağır Ok": "Freezing Heavy Bolt",
	"Korozyon Ocağı": "Corrosion Furnace",
	"Kimyasal Patlama": "Chemical Blast",
	"Kadim Muhafız": "Arcane Citadel",
	"Rün Aurası + Seri Atış": "Rune Aura + Rapid Fire",

	# Tower Infusion Prefixes
	"Seri": "Rapid",
	"Alevli": "Blazing",
	"Kuşatma": "Siege",
	"Buzul": "Glacial",
	"Yıldırımlı": "Storm",
	"Delici": "Piercing",
	"Sarsıcı": "Quaking",
	"Asitli": "Venom",
	"Rünlü": "Runic",

	# Target Modes
	"Öndeki": "First",
	"En Güçlü": "Strongest",
	"En Zayıf": "Weakest",
	"En Yakın": "Closest",
	"En Zırhlı": "Armored",

	# Traps
	"Diken Tuzağı": "Spike Trap",
	"Yıldırım Çarpması": "Sky Lightning",
	"Okçu Barikatı": "Archer Barricade",

	# Synergies
	"Alev & Ayaz": "Fire & Frost",
	"Fırtına Cephesi": "Storm Front",
	"Zırh Kırıcılar": "Armor Breakers",
	"Kuşatma Birliği": "Siege Corps",
	"Lonca Disiplini": "Guild Mastery",
	"Rün Konseyi": "Rune Council",

	# Rarities
	"YAYGIN": "COMMON",
	"NADİR": "RARE",
	"EPİK": "EPIC",
	"EFSANEVİ": "LEGENDARY",

	# Enemies (all 28!)
	"Goblin İzci": "Goblin Scout",
	"Gölge Goblin": "Shadow Goblin",
	"İskelet Savaşçı": "Skeleton Warrior",
	"Kemik Muhafız": "Bone Guard",
	"Ork Yağmacı": "Orc Raider",
	"Vahşi Ork": "Berserker Orc",
	"İskelet Büyücü": "Skeleton Mage",
	"Buzul Büyücüsü": "Frost Lich",
	"Kurt Binicisi": "Wolf Rider",
	"Kara Kurt Beyi": "Dire Alpha",
	"Taş Gargoyle": "Stone Gargoyle",
	"Fırtına Gargoyle": "Storm Gargoyle",
	"Zırhlı Ork": "Armored Orc",
	"Demir Muhafız": "Iron Juggernaut",
	"Taş Golem": "Stone Golem",
	"Magma Golem": "Magma Golem",
	"Kara Şövalye": "Dark Knight",
	"Ölüm Şövalyesi": "Death Knight",
	"Lich Lordu (BOSS)": "Lich Lord (BOSS)",
	"Ork Savaş Lordu (BOSS)": "Orc Warlord (BOSS)",
	"Kül İblisi": "Ash Imp",
	"Lav Tazısı": "Magma Hound",
	"Obsidyen Dev": "Obsidian Brute",
	"Volkan Lordu (BOSS)": "Volcano Overlord (BOSS)",
	"Buz Goblini": "Frost Goblin",
	"Kar Kurdu": "Snow Warg",
	"Buzul Trolü": "Ice Troll",
	"Buz Kralı (BOSS)": "Frost King (BOSS)",

	# Skills & Branches
	"Kule Gücü": "Tower Might",
	"Ekonomi": "Economy",
	"Savunma": "Defense",
	"Sinerji": "Synergy",
	"Çelik Mühimmat": "Steel Munitions",
	"Usta Mühendisler": "Master Engineers",
	"Keskin Gözcüler": "Eagle-Eye Watchers",
	"Kraliyet Topçusu": "Royal Artillery",
	"Kraliyet Hazinesi": "Royal Treasury",
	"Ganimet Vergisi": "Bounty Tax",
	"Güçlendirilmiş Sur": "Reinforced Walls",
	"Hızlı Tuzakçılar": "Swift Trappers",
	"Elemental Ustalık": "Elemental Mastery",
	"Kadim Sentez": "Ancient Synthesis",

	# Achievements
	"İlk Zafer": "First Victory",
	"Çiziksiz Kale": "Flawless Keep",
	"Simya Ustası": "Master Alchemist",
	"Hibrit Mimarı": "Hybrid Architect",
	"Efsanevi Güç": "Legendary Power",
	"Elemental Fırtına": "Elemental Storm",
	"Boss Avcısı": "Boss Slayer",
	"Çelik İrade": "Iron Will",
	"Yeşilvadi Kahramanı": "Greenvale Hero",
	"Küllerin Efendisi": "Lord of Ashes",
	"Buzul Fatihi": "Glacier Conqueror",
}

const EN_DESC_MAP: Dictionary = {
	# Tower descriptions
	"İlk dalgalarda ucuz, hızlı ve güvenilir savunma. Kara ve hava hedeflerini vurur.": "Cheap, fast, reliable early-wave defense. Hits ground and air.",
	"Sıkışık düşman gruplarını patlayan kor mermisiyle yakar ve zamanla hasar verir.": "Scorches packed enemy groups with explosive embers and burn DoT.",
	"Çok uzun menzilden ağır kaya fırlatır. Yavaş, dayanıklı ve donmuş hedefleri ezer.": "Hurls heavy boulders from extreme range. Crushes heavy & frozen foes.",
	"Hızlı düşmanları dondurup yavaşlatır. Donmuş düşmanlar Sismik/Mancınıktan ekstra hasar alır!": "Chills and slows fast foes. Frozen enemies take bonus Siege/Seismic damage!",
	"Anında çarpan yıldırım hedeften hedefe sıçrar. Dağınık gruplara ve donmuşlara ölümcül!": "Instant chain lightning jumps between targets. Deadly vs scattered & chilled foes!",
	"Zırhı %100 delen ağır çelik ok fırlatır. Uçan düşmanlara +40% ekstra kritik hasar verir!": "Fires 100% armor-piercing steel bolts. +40% bonus damage to flying enemies!",
	"Etrafındaki tüm kara düşmanlarını sarsıp sersemletir. Üsse yaklaşan dalgaları kilitler!": "Slams the ground to stun all nearby ground foes. Locks down rushing waves!",
	"Zırhı eritip hedefleri tüm kulelere karşı kırılgan yapar (+%30/+%45/+%60/+%80 alınan hasar).": "Corrodes armor and amplifies damage taken from all towers (+30% to +80%).",
	"Menzilindeki tüm dost kulelere saldırı hızı (+%28/+%44/+%62/+%90) ve kritik şansı verir!": "Buffs all nearby towers with +28% to +90% attack speed and bonus crit chance!",
	# Traps
	"Yola diken tuzağı kurar. Üzerinden geçen düşmanlara hasar verir ve yavaşlatır (5 yük).": "Places road spikes that damage and slow passing ground enemies (5 charges).",
	"Seçtiğin alana gökten yıldırım indirir! Anında yüksek alan hasarı ve sersemletme.": "Calls down sky lightning on target area! Huge instant AoE damage & stun.",
	"Yola okçu barikatı kurar: Düşmanları durdurur VE yaklaşanlara zırh delen ok atar!": "Builds an archer barricade that blocks ground foes AND shoots armor-piercing arrows!",
	# Skills
	"Tüm kulelerin hasarı kalıcı +%10 artar.": "All towers permanently deal +10% damage.",
	"Tüm kulelerin saldırı hızı kalıcı +%10 artar.": "All towers permanently attack +10% faster.",
	"Tüm kulelerin menzili kalıcı +%10 artar.": "All towers permanently gain +10% range.",
	"Tüm kulelerin hasarı kalıcı +%15 daha artar.": "All towers permanently deal an extra +15% damage.",
	"Her seviyeye +35 ekstra altınla başlarsın.": "Start every level with +35 bonus gold.",
	"Öldürülen düşmanlardan kalıcı +%12 altın kazan.": "Earn +12% permanent bonus gold from kills.",
	"Maksimum Kale Canı kalıcı +4 artar.": "Permanently increases Max Castle Lives by +4.",
	"Tüm aktif tuzak bekleme süresi %18 azalır.": "Reduces all active trap cooldowns by 18%.",
	"Tüm elemental kombo hasarları +%25 artar.": "All elemental combo damage increased by +25%.",
	"Hibrit ve Sv.4 Efsanevi kuleler +%18 ekstra hasar verir!": "Hybrids & Lv.4 Legendary towers deal +18% bonus damage!",
	# Achievements
	"Herhangi bir seviyeyi tamamla.": "Complete any level.",
	"Hiç can kaybetmeden bir seviyeyi bitir.": "Finish a level without losing any lives.",
	"İlk kez bir Hibrit Kule sentezle.": "Synthesize a Hybrid Tower for the first time.",
	"Tek maçta 3 farklı Hibrit Kule kur.": "Build 3 different Hybrid Towers in one battle.",
	"İki Sv.3 kuleyi birleştirip SVY 4 Efsanevi yap.": "Merge two Lv.3 towers into a Lv.4 Legendary.",
	"Tek maçta 15 elemental kombo tetikle.": "Trigger 15 elemental combos in a single battle.",
	"Bir Boss düşmanı yok et.": "Defeat a Boss enemy.",
	"Zor veya Kâbus modunda bir seviye kazan.": "Win a level on Hard or Nightmare difficulty.",
	"1. Bölge finalini (1-5) tamamla.": "Clear Region 1 finale (Level 1-5).",
	"2. Bölge (Küller Vadisi) içinde bir seviye kazan.": "Win a level in Region 2 (Ashen Caldera).",
	"3. Bölge (Buzul Zirvesi) içinde bir seviye kazan.": "Win a level in Region 3 (Glacier Summit).",
}

static func tr_str(text: String) -> String:
	if lang != "en":
		return text
	if EN_MAP.has(text):
		return EN_MAP[text]
	if EN_DESC_MAP.has(text):
		return EN_DESC_MAP[text]
	return text
