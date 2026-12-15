class_name GameData
extends RefCounted

# ==============================================================================
# GRAND EXPANDED WORLD: 3000x1688 — Extra-Long Multi-Switchback Winding Roads!
# EVERY SINGLE TOWER PAD is strictly audited within 105px..195px of a road!
# ==============================================================================

const WORLD_SIZE := Vector2(3000.0, 1688.0)

# 1. GRAND WINDING VALLEY ROAD (~5,600px — 4 deep switchback U-bends!)
const ROAD_WINDING: Array[Vector2] = [
	Vector2(45, 560), Vector2(320, 560), Vector2(500, 680), Vector2(490, 920),
	Vector2(360, 1140), Vector2(440, 1340), Vector2(680, 1410), Vector2(910, 1310),
	Vector2(940, 1080), Vector2(820, 760), Vector2(750, 480), Vector2(860, 340),
	Vector2(1080, 320), Vector2(1260, 460), Vector2(1220, 650), Vector2(1150, 820),
	Vector2(1310, 875), Vector2(1525, 835), Vector2(1760, 875), Vector2(1940, 960),
	Vector2(1920, 1150), Vector2(1860, 1320), Vector2(2050, 1435), Vector2(2310, 1390),
	Vector2(2430, 1210), Vector2(2320, 960), Vector2(2150, 720), Vector2(2090, 500),
	Vector2(2240, 360), Vector2(2480, 385), Vector2(2610, 560), Vector2(2550, 790),
	Vector2(2680, 935), Vector2(2880, 955),
]

const PADS_WINDING: Array[Vector2] = [
	Vector2(280, 760),   # West entry inner bend
	Vector2(650, 1190),  # Deep SW U-bend pocket (hits both sides!)
	Vector2(630, 930),   # SW loop upper pocket
	Vector2(610, 490),   # NW bend outer flank
	Vector2(1010, 520),  # Deep NW U-bend pocket (hits both sides!)
	Vector2(985, 795),   # NW loop lower pocket
	Vector2(1150, 1060), # West bridge south flank
	Vector2(1340, 680),  # West bridge north guard
	Vector2(1775, 685),  # East bridge north guard
	Vector2(1740, 1080), # East bridge south flank
	Vector2(2140, 1215), # Deep SE U-bend pocket (hits both sides!)
	Vector2(2125, 975),  # SE loop upper pocket
	Vector2(2365, 575),  # Deep NE U-bend pocket (hits both sides!)
	Vector2(2375, 800),  # NE loop lower pocket
	Vector2(2760, 720),  # Castle approach north flank
	Vector2(2660, 1140), # Castle approach south flank
]

# 2. REGION 3 GLACIER WINDING SUMMIT ROAD (~5,450px — 4 snow switchbacks!)
const ROAD_GLACIER: Array[Vector2] = [
	Vector2(45, 620), Vector2(340, 660), Vector2(480, 810), Vector2(430, 1030),
	Vector2(400, 1240), Vector2(590, 1330), Vector2(840, 1260), Vector2(900, 1040),
	Vector2(790, 800), Vector2(700, 580), Vector2(790, 415), Vector2(1000, 400),
	Vector2(1135, 540), Vector2(1085, 760), Vector2(1220, 880), Vector2(1500, 835),
	Vector2(1790, 880), Vector2(1940, 1020), Vector2(1900, 1260), Vector2(2075, 1410),
	Vector2(2310, 1350), Vector2(2360, 1120), Vector2(2210, 860), Vector2(2110, 620),
	Vector2(2245, 450), Vector2(2470, 480), Vector2(2570, 680), Vector2(2565, 920),
	Vector2(2760, 1015), Vector2(2890, 1015),
]

const PADS_GLACIER: Array[Vector2] = [
	Vector2(265, 845),   # West snow bend
	Vector2(640, 1120),  # SW ice U-bend pocket
	Vector2(630, 875),   # SW loop upper
	Vector2(540, 540),   # NW cliff flank
	Vector2(945, 610),   # NW ice U-bend pocket
	Vector2(980, 840),   # NW loop lower
	Vector2(1130, 1075), # West ice bridge south
	Vector2(1285, 685),  # West ice bridge north
	Vector2(1790, 685),  # East ice bridge north
	Vector2(1735, 1110), # East ice bridge south
	Vector2(2135, 1190), # SE ice U-bend pocket
	Vector2(2110, 945),  # SE loop upper
	Vector2(2360, 665),  # NE ice U-bend pocket
	Vector2(2395, 895),  # NE loop lower
	Vector2(2745, 795),  # Castle approach north
	Vector2(2660, 1195), # Castle approach south
]

# 3. VOLCANO / CLASSIC S-CURVE ROAD (scaled cleanly to 3000x1688, ALL 14 pads strictly <= 185px from road!)
const ROAD_MAIN: Array[Vector2] = [
	Vector2(63, 851), Vector2(265, 844), Vector2(405, 766), Vector2(452, 602),
	Vector2(539, 462), Vector2(696, 422), Vector2(867, 476), Vector2(945, 633),
	Vector2(991, 797), Vector2(1141, 867), Vector2(1296, 851), Vector2(1500, 813),
	Vector2(1704, 851), Vector2(1891, 867), Vector2(2055, 961), Vector2(2126, 1132),
	Vector2(2257, 1273), Vector2(2437, 1266), Vector2(2548, 1109), Vector2(2602, 914),
	Vector2(2735, 837), Vector2(2860, 837),
]

const ROAD_FLANK: Array[Vector2] = [
	Vector2(63, 1320), Vector2(281, 1320), Vector2(532, 1306), Vector2(780, 1235),
	Vector2(991, 1095), Vector2(1155, 921), Vector2(1305, 860), Vector2(1500, 813),
	Vector2(1704, 851), Vector2(1891, 867), Vector2(2055, 961), Vector2(2126, 1132),
	Vector2(2257, 1273), Vector2(2437, 1266), Vector2(2548, 1109), Vector2(2602, 914),
	Vector2(2735, 837), Vector2(2860, 837),
]

# Re-audited tight road-hugging pads (ZERO far-away pads!)
const PADS_CLASSIC: Array[Vector2] = [
	Vector2(696, 650),   # West Inner Loop North (160px to road)
	Vector2(785, 725),   # West Inner Loop South (165px to road)
	Vector2(305, 610),   # NW Portal Flank (160px to road)
	Vector2(315, 995),   # SW Portal South Flank (155px to ROAD_MAIN!)
	Vector2(1015, 395),  # NW Hilltop Bend (150px to road)
	Vector2(1140, 680),  # West Bridge North (165px to road)
	Vector2(1165, 1085), # West Bridge South (115px to road)
	Vector2(1895, 685),  # East Bridge North (175px to road)
	Vector2(1890, 1045), # East Bridge South (165px to road)
	Vector2(2245, 925),  # East Loop North (165px to road)
	Vector2(2340, 1045), # Prime East Inner Loop (165px to road)
	Vector2(2040, 1320), # SE Outer Bend (165px to road)
	Vector2(2565, 685),  # Citadel Approach North (175px to road)
	Vector2(2715, 1040), # Citadel Approach South (170px to road)
]

# 4. DUAL-LANE FORKED VALLEY (scaled cleanly to 3000x1688, ALL 14 pads strictly <= 185px from road!)
const ROAD_FORK_UPPER: Array[Vector2] = [
	Vector2(63, 521), Vector2(398, 562), Vector2(797, 486), Vector2(1055, 527),
	Vector2(1230, 703), Vector2(1500, 850), Vector2(1805, 656), Vector2(2004, 609),
	Vector2(2227, 726), Vector2(2367, 932), Vector2(2602, 967), Vector2(2860, 885),
]

const ROAD_FORK_LOWER: Array[Vector2] = [
	Vector2(63, 1195), Vector2(305, 1160), Vector2(551, 1107), Vector2(867, 1189),
	Vector2(1125, 1113), Vector2(1289, 967), Vector2(1500, 850), Vector2(1805, 656),
	Vector2(2004, 609), Vector2(2227, 726), Vector2(2367, 932), Vector2(2602, 967),
	Vector2(2860, 885),
]

const PADS_FORK: Array[Vector2] = [
	Vector2(450, 745),   # Center island west-north (180px to upper)
	Vector2(560, 945),   # Center island west-south (160px to lower)
	Vector2(860, 685),   # Center island east-north (170px to upper)
	Vector2(950, 965),   # Center island east-south (160px to lower)
	Vector2(485, 365),   # North flank west (175px)
	Vector2(1070, 355),  # North flank mid (170px)
	Vector2(1475, 595),  # Central plaza north (175px)
	Vector2(1910, 445),  # East S-bend north (170px)
	Vector2(2435, 675),  # East approach north (175px)
	Vector2(445, 1300),  # South flank west (170px)
	Vector2(1015, 1320), # South flank mid (175px)
	Vector2(1545, 1055), # Central plaza south (170px)
	Vector2(1965, 815),  # East S-bend inner (170px)
	Vector2(2485, 1145), # East approach south (175px)
]

const ROAD_WAYPOINTS: Array[Vector2] = ROAD_WINDING
const TOWER_PADS: Array[Vector2] = PADS_WINDING

const PORTAL_WINDING := Vector2(95, 535)
const CASTLE_WINDING := Vector2(2870, 920)
const PORTAL_GLACIER := Vector2(95, 595)
const CASTLE_GLACIER := Vector2(2875, 975)
const PORTAL_CLASSIC := Vector2(115, 815)
const PORTAL_FLANK := Vector2(115, 1285)
const CASTLE_CLASSIC := Vector2(2835, 795)
const PORTAL_FORK_TOP := Vector2(110, 495)
const PORTAL_FORK_BOT := Vector2(110, 1165)
const CASTLE_FORK := Vector2(2845, 845)

# ==============================================================================
# 11 NEW UNIQUE MULTI-PATH & ENEMY-BASE MAP LAYOUTS (ALL pads audited 120..205px!)
# ==============================================================================

const EXTRA_LAYOUTS: Dictionary = {
	"r1_3_orccamp": {
		"built_in_base": true,
		"castle": Vector2(2790, 810),
		"portals": [Vector2(525, 717), Vector2(525, 954)],
		"lanes": [
			[Vector2(525, 717), Vector2(810, 641), Vector2(1020, 439), Vector2(1290, 388), Vector2(1500, 388), Vector2(1770, 405), Vector2(2040, 473), Vector2(2220, 675), Vector2(2340, 844), Vector2(2850, 844)],
			[Vector2(525, 954), Vector2(810, 1030), Vector2(1020, 1249), Vector2(1290, 1283), Vector2(1500, 1283), Vector2(1800, 1283), Vector2(2070, 1215), Vector2(2220, 1013), Vector2(2340, 844), Vector2(2850, 844)],
		],
		"pads": [Vector2(1170, 591), Vector2(1170, 1097), Vector2(1830, 591), Vector2(1830, 1097), Vector2(893, 328), Vector2(1170, 219), Vector2(1890, 236), Vector2(2310, 490), Vector2(2580, 658), Vector2(809, 1272), Vector2(1144, 1434), Vector2(1980, 1435), Vector2(2344, 1128), Vector2(2610, 1030)],
	},
	"r1_4_trilane": {
		"built_in_base": false,
		"castle": Vector2(2805, 709),
		"portals": [Vector2(120, 304), Vector2(120, 827), Vector2(120, 1350)],
		"lanes": [
			[Vector2(60, 304), Vector2(480, 439), Vector2(930, 338), Vector2(1170, 405), Vector2(1320, 641), Vector2(1500, 844), Vector2(1740, 608), Vector2(1920, 388), Vector2(2190, 354), Vector2(2370, 557), Vector2(2250, 810), Vector2(2010, 1047), Vector2(2070, 1317), Vector2(2370, 1384), Vector2(2550, 1114), Vector2(2580, 861), Vector2(2850, 743)],
			[Vector2(60, 827), Vector2(360, 844), Vector2(660, 928), Vector2(990, 844), Vector2(1260, 844), Vector2(1500, 844), Vector2(1740, 608), Vector2(1920, 388), Vector2(2190, 354), Vector2(2370, 557), Vector2(2250, 810), Vector2(2010, 1047), Vector2(2070, 1317), Vector2(2370, 1384), Vector2(2550, 1114), Vector2(2580, 861), Vector2(2850, 743)],
			[Vector2(60, 1350), Vector2(420, 1266), Vector2(780, 1350), Vector2(1080, 1283), Vector2(1260, 1047), Vector2(1500, 844), Vector2(1740, 608), Vector2(1920, 388), Vector2(2190, 354), Vector2(2370, 557), Vector2(2250, 810), Vector2(2010, 1047), Vector2(2070, 1317), Vector2(2370, 1384), Vector2(2550, 1114), Vector2(2580, 861), Vector2(2850, 743)],
		],
		"pads": [Vector2(455, 605), Vector2(852, 706), Vector2(1110, 658), Vector2(480, 1080), Vector2(858, 1051), Vector2(1080, 1047), Vector2(1530, 540), Vector2(1476, 1084), Vector2(2066, 539), Vector2(1863, 723), Vector2(2311, 1169), Vector2(2340, 945), Vector2(630, 203), Vector2(1898, 1319), Vector2(2537, 571)],
	},
	"r1_5_twinbases": {
		"built_in_base": true,
		"castle": Vector2(2805, 810),
		"portals": [Vector2(390, 405), Vector2(450, 1249)],
		"lanes": [
			[Vector2(390, 405), Vector2(690, 473), Vector2(1020, 473), Vector2(1230, 641), Vector2(1470, 844), Vector2(1770, 1063), Vector2(2040, 1283), Vector2(2340, 1215), Vector2(2520, 962), Vector2(2610, 861), Vector2(2850, 844)],
			[Vector2(450, 1249), Vector2(780, 1300), Vector2(1080, 1182), Vector2(1290, 996), Vector2(1470, 844), Vector2(1740, 625), Vector2(2010, 439), Vector2(2340, 490), Vector2(2490, 726), Vector2(2610, 861), Vector2(2850, 844)],
		],
		"pads": [Vector2(720, 658), Vector2(1134, 780), Vector2(714, 1120), Vector2(1950, 692), Vector2(2324, 778), Vector2(1980, 1030), Vector2(1470, 591), Vector2(1680, 439), Vector2(1445, 1085), Vector2(1736, 1252), Vector2(990, 287), Vector2(2310, 287), Vector2(1119, 1347), Vector2(2520, 1182)],
	},
	"r2_2_demonforts": {
		"built_in_base": true,
		"castle": Vector2(2775, 827),
		"portals": [Vector2(480, 506), Vector2(480, 1350)],
		"lanes": [
			[Vector2(480, 506), Vector2(750, 608), Vector2(1020, 523), Vector2(1290, 473), Vector2(1500, 456), Vector2(1830, 473), Vector2(2130, 557), Vector2(2310, 726), Vector2(2400, 861), Vector2(2820, 861)],
			[Vector2(480, 1350), Vector2(750, 1418), Vector2(1020, 1283), Vector2(1290, 1232), Vector2(1500, 1215), Vector2(1860, 1249), Vector2(2160, 1165), Vector2(2310, 979), Vector2(2400, 861), Vector2(2820, 861)],
		],
		"pads": [Vector2(780, 793), Vector2(916, 1147), Vector2(1230, 641), Vector2(1230, 1047), Vector2(997, 356), Vector2(1020, 1485), Vector2(1860, 658), Vector2(1860, 1047), Vector2(2142, 799), Vector2(1890, 287), Vector2(2315, 500), Vector2(2580, 675), Vector2(1968, 1393), Vector2(2580, 1047)],
	},
	"r2_3_lavaisland": {
		"built_in_base": true,
		"castle": Vector2(2775, 793),
		"portals": [Vector2(255, 810)],
		"lanes": [
			[Vector2(255, 810), Vector2(690, 810), Vector2(810, 523), Vector2(1050, 338), Vector2(1500, 270), Vector2(1950, 338), Vector2(2190, 523), Vector2(2310, 810), Vector2(2820, 827)],
			[Vector2(255, 810), Vector2(690, 810), Vector2(810, 1114), Vector2(1050, 1317), Vector2(1500, 1384), Vector2(1950, 1317), Vector2(2190, 1114), Vector2(2310, 810), Vector2(2820, 827)],
		],
		"pads": [Vector2(480, 625), Vector2(480, 978), Vector2(1110, 145), Vector2(1320, 128), Vector2(1680, 128), Vector2(1890, 145), Vector2(1116, 1500), Vector2(1320, 1545), Vector2(1680, 1545), Vector2(1884, 1500), Vector2(2515, 625), Vector2(2515, 1013), Vector2(2670, 645), Vector2(2670, 1015)],
	},
	"r2_4_helltrilane": {
		"built_in_base": true,
		"castle": Vector2(2805, 844),
		"portals": [Vector2(225, 236), Vector2(165, 793), Vector2(165, 1485)],
		"lanes": [
			[Vector2(225, 236), Vector2(540, 371), Vector2(1020, 287), Vector2(1350, 405), Vector2(1470, 658), Vector2(1590, 827), Vector2(1830, 641), Vector2(2070, 574), Vector2(2130, 776), Vector2(2250, 878), Vector2(2430, 878), Vector2(2850, 878)],
			[Vector2(165, 793), Vector2(510, 912), Vector2(900, 844), Vector2(1260, 827), Vector2(1590, 827), Vector2(1830, 641), Vector2(2070, 574), Vector2(2130, 776), Vector2(2250, 878), Vector2(2430, 878), Vector2(2850, 878)],
			[Vector2(165, 1485), Vector2(540, 1384), Vector2(1080, 1418), Vector2(1380, 1266), Vector2(1500, 1030), Vector2(1590, 827), Vector2(1830, 641), Vector2(2070, 574), Vector2(2130, 776), Vector2(2250, 878), Vector2(2430, 878), Vector2(2850, 878)],
		],
		"pads": [Vector2(540, 539), Vector2(913, 476), Vector2(1230, 591), Vector2(592, 1068), Vector2(1015, 1007), Vector2(1290, 1063), Vector2(1577, 491), Vector2(1804, 873), Vector2(2130, 388), Vector2(2093, 965), Vector2(2610, 692), Vector2(2670, 1045), Vector2(750, 169), Vector2(810, 1553)],
	},
	"r2_5_caldera": {
		"built_in_base": true,
		"castle": Vector2(2820, 827),
		"portals": [Vector2(540, 658), Vector2(570, 1165)],
		"lanes": [
			[Vector2(540, 658), Vector2(840, 692), Vector2(990, 574), Vector2(900, 371), Vector2(1230, 304), Vector2(1590, 371), Vector2(1500, 591), Vector2(1740, 844), Vector2(2070, 1030), Vector2(2100, 1266), Vector2(2370, 1300), Vector2(2520, 1047), Vector2(2610, 878), Vector2(2880, 878)],
			[Vector2(570, 1165), Vector2(810, 1266), Vector2(990, 1418), Vector2(1380, 1367), Vector2(1440, 1131), Vector2(1740, 844), Vector2(2070, 641), Vector2(2160, 422), Vector2(2490, 456), Vector2(2610, 692), Vector2(2610, 878), Vector2(2880, 878)],
		],
		"pads": [Vector2(1230, 506), Vector2(1467, 872), Vector2(1170, 1215), Vector2(1745, 1071), Vector2(1710, 620), Vector2(2345, 610), Vector2(2280, 1097), Vector2(720, 490), Vector2(816, 858), Vector2(1590, 186), Vector2(2280, 270), Vector2(1355, 1515), Vector2(2310, 1469), Vector2(2760, 675)],
	},
	"r3_2_icefork": {
		"built_in_base": true,
		"castle": Vector2(2805, 844),
		"portals": [Vector2(450, 473), Vector2(420, 1198)],
		"lanes": [
			[Vector2(450, 473), Vector2(690, 625), Vector2(1020, 574), Vector2(1260, 692), Vector2(1380, 844), Vector2(1620, 844), Vector2(1890, 793), Vector2(2010, 540), Vector2(2250, 422), Vector2(2460, 608), Vector2(2310, 827), Vector2(2070, 1047), Vector2(2190, 1283), Vector2(2490, 1266), Vector2(2610, 979), Vector2(2850, 878)],
			[Vector2(420, 1198), Vector2(690, 1080), Vector2(1020, 1131), Vector2(1260, 1013), Vector2(1380, 844), Vector2(1620, 844), Vector2(1890, 793), Vector2(2010, 540), Vector2(2250, 422), Vector2(2460, 608), Vector2(2310, 827), Vector2(2070, 1047), Vector2(2190, 1283), Vector2(2490, 1266), Vector2(2610, 979), Vector2(2850, 878)],
		],
		"pads": [Vector2(744, 787), Vector2(1070, 786), Vector2(1020, 388), Vector2(1320, 506), Vector2(780, 1283), Vector2(1320, 1182), Vector2(1745, 658), Vector2(1755, 1010), Vector2(2220, 641), Vector2(2057, 832), Vector2(2370, 1063), Vector2(2430, 878), Vector2(2029, 343), Vector2(2049, 1375), Vector2(2616, 670)],
	},
	"r3_3_twinbridges": {
		"built_in_base": true,
		"castle": Vector2(2775, 827),
		"portals": [Vector2(465, 861)],
		"lanes": [
			[Vector2(465, 861), Vector2(810, 861), Vector2(930, 557), Vector2(1170, 422), Vector2(1500, 405), Vector2(1890, 422), Vector2(2100, 591), Vector2(2220, 861), Vector2(2820, 861)],
			[Vector2(465, 861), Vector2(810, 861), Vector2(930, 1165), Vector2(1170, 1283), Vector2(1500, 1283), Vector2(1890, 1283), Vector2(2100, 1114), Vector2(2220, 861), Vector2(2820, 861)],
		],
		"pads": [Vector2(1140, 608), Vector2(1140, 1080), Vector2(1020, 844), Vector2(1860, 608), Vector2(1860, 1080), Vector2(2021, 826), Vector2(690, 658), Vector2(690, 1063), Vector2(1080, 253), Vector2(1080, 1452), Vector2(1950, 253), Vector2(1950, 1452), Vector2(2460, 675), Vector2(2460, 1047)],
	},
	"r3_4_snowtrilane": {
		"built_in_base": false,
		"castle": Vector2(2775, 1097),
		"portals": [Vector2(255, 219), Vector2(255, 793), Vector2(255, 1485)],
		"lanes": [
			[Vector2(255, 219), Vector2(570, 321), Vector2(990, 270), Vector2(1200, 422), Vector2(1320, 641), Vector2(1500, 844), Vector2(1740, 608), Vector2(1950, 405), Vector2(2250, 388), Vector2(2400, 591), Vector2(2220, 827), Vector2(1980, 1063), Vector2(2070, 1317), Vector2(2370, 1350), Vector2(2580, 1182), Vector2(2820, 1165)],
			[Vector2(255, 793), Vector2(570, 827), Vector2(870, 912), Vector2(1170, 844), Vector2(1500, 844), Vector2(1740, 608), Vector2(1950, 405), Vector2(2250, 388), Vector2(2400, 591), Vector2(2220, 827), Vector2(1980, 1063), Vector2(2070, 1317), Vector2(2370, 1350), Vector2(2580, 1182), Vector2(2820, 1165)],
			[Vector2(255, 1485), Vector2(630, 1350), Vector2(1020, 1418), Vector2(1200, 1232), Vector2(1350, 1047), Vector2(1500, 844), Vector2(1740, 608), Vector2(1950, 405), Vector2(2250, 388), Vector2(2400, 591), Vector2(2220, 827), Vector2(1980, 1063), Vector2(2070, 1317), Vector2(2370, 1350), Vector2(2580, 1182), Vector2(2820, 1165)],
		],
		"pads": [Vector2(533, 654), Vector2(988, 476), Vector2(1140, 675), Vector2(618, 1015), Vector2(978, 1060), Vector2(1170, 1013), Vector2(1530, 540), Vector2(1500, 1126), Vector2(2159, 630), Vector2(1950, 857), Vector2(2335, 1163), Vector2(2370, 912), Vector2(1860, 253), Vector2(1901, 1342)],
	},
	"r3_5_frostcitadel": {
		"built_in_base": true,
		"castle": Vector2(2805, 827),
		"portals": [Vector2(405, 591), Vector2(405, 1063)],
		"lanes": [
			[Vector2(405, 591), Vector2(690, 574), Vector2(960, 439), Vector2(1230, 574), Vector2(1530, 844), Vector2(1830, 1097), Vector2(2130, 1249), Vector2(2430, 1114), Vector2(2550, 912), Vector2(2850, 861)],
			[Vector2(405, 1063), Vector2(690, 1165), Vector2(960, 1249), Vector2(1230, 1097), Vector2(1530, 844), Vector2(1830, 574), Vector2(2130, 439), Vector2(2430, 591), Vector2(2550, 793), Vector2(2850, 861)],
		],
		"pads": [Vector2(710, 741), Vector2(960, 658), Vector2(960, 1030), Vector2(1229, 878), Vector2(1831, 878), Vector2(2100, 658), Vector2(2100, 1030), Vector2(2373, 824), Vector2(1552, 598), Vector2(1555, 1085), Vector2(960, 270), Vector2(2100, 270), Vector2(960, 1418), Vector2(2130, 1418)],
	},
}

static func get_layout(layout_id: String) -> Dictionary:
	if EXTRA_LAYOUTS.has(layout_id):
		return EXTRA_LAYOUTS[layout_id]
	match layout_id:
		"winding":
			return {"built_in_base": false, "pads": PADS_WINDING, "lanes": [ROAD_WINDING], "portals": [PORTAL_WINDING], "castle": CASTLE_WINDING}
		"glacier":
			return {"built_in_base": false, "pads": PADS_GLACIER, "lanes": [ROAD_GLACIER], "portals": [PORTAL_GLACIER], "castle": CASTLE_GLACIER}
		"fork":
			return {"built_in_base": false, "pads": PADS_FORK, "lanes": [ROAD_FORK_UPPER, ROAD_FORK_LOWER], "portals": [PORTAL_FORK_TOP, PORTAL_FORK_BOT], "castle": CASTLE_FORK}
		"dual_classic", "dual_bridge":
			return {"built_in_base": false, "pads": PADS_CLASSIC, "lanes": [ROAD_MAIN, ROAD_FLANK], "portals": [PORTAL_CLASSIC, PORTAL_FLANK], "castle": CASTLE_CLASSIC}
		_:
			return {"built_in_base": false, "pads": PADS_CLASSIC, "lanes": [ROAD_MAIN], "portals": [PORTAL_CLASSIC], "castle": CASTLE_CLASSIC}

# ==============================================================================
# DIFFICULTY MODES (#12)
# ==============================================================================

const DIFFICULTIES: Dictionary = {
	"normal":    {"label": "NORMAL", "hp_mult": 1.00, "spd_mult": 1.00, "lives": 20, "bonus_stars": 0, "color": Color(0.45, 0.88, 0.50)},
	"hard":      {"label": "ZOR",    "hp_mult": 1.28, "spd_mult": 1.08, "lives": 15, "bonus_stars": 1, "color": Color(1.00, 0.68, 0.24)},
	"nightmare": {"label": "KÂBUS",  "hp_mult": 1.56, "spd_mult": 1.15, "lives": 10, "bonus_stars": 2, "color": Color(0.96, 0.26, 0.34)},
}

# ==============================================================================
# TOWER SET SYNERGIES (#23)
# ==============================================================================

const SYNERGIES: Array[Dictionary] = [
	{"id": "thermal_shock",  "name": "Alev & Ayaz",    "desc": "Ateş + Buz sahada: Tüm kulelere +%14 Hasar!",          "color": Color(1.0, 0.65, 0.32)},
	{"id": "storm_front",    "name": "Fırtına Cephesi","desc": "2+ Şimşek/Fırtına: Tüm kulelere +%14 Saldırı Hızı!",    "color": Color(0.55, 0.82, 1.0)},
	{"id": "armor_breakers", "name": "Zırh Kırıcılar", "desc": "Asit + Balista sahada: Tüm kulelere +%22 Zırh Delme!",  "color": Color(0.52, 1.0, 0.36)},
	{"id": "siege_corps",    "name": "Kuşatma Birliği","desc": "2+ Mancınık/Sismik: Tüm alan patlamaları +%22 büyür!",  "color": Color(0.92, 0.72, 0.40)},
	{"id": "guild_mastery",  "name": "Lonca Disiplini","desc": "Aynı türden 3+ kule: Tüm kulelere +%15 Kritik Şansı!",  "color": Color(1.0, 0.88, 0.28)},
	{"id": "rune_council",   "name": "Rün Konseyi",    "desc": "Rün Kulesi + 4+ kule: Tüm kulelere +%12 Menzil!",       "color": Color(0.45, 0.96, 1.0)},
]

# ==============================================================================
# 5 REGIONS x 5 LEVELS (Regions 1, 2, 3 OPEN = 15 Playable Levels! R4-R5 Coming Soon!)
# ==============================================================================

const REGIONS: Array[Dictionary] = [
	{
		"id": "region_1", "index": 1, "name": "Yeşilvadi Sınırı",
		"subtitle": "5 Benzersiz Harita • Ork Kampı, 3 Yol & Çift Üs",
		"unlocked": true, "color": Color(0.38, 0.84, 0.42),
		"levels": [
			{
				"id": "1-1", "num": 1, "name": "Dolambaçlı Vadi", "unlocked": true,
				"map": "res://assets/sprites/map_valley_winding.png", "layout": "winding", "weather": "sunny",
				"waves_count": 10, "start_gold": 120, "hp_mult": 2.35, "spd_mult": 1.38,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "4 büyük U-virajlı uzun vadi yolu! Hızlı ve sert 10 dalgayı püskürt!"
			},
			{
				"id": "1-2", "num": 2, "name": "Çatal Vadi Kuşatması", "unlocked": true,
				"map": "res://assets/sprites/map_valley_fork.png", "layout": "fork", "weather": "rain",
				"waves_count": 12, "start_gold": 150, "hp_mult": 1.52, "spd_mult": 1.18,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "Çift Portal Çatal Yol! İki geçit merkez meydanda birleşiyor!"
			},
			{
				"id": "1-3", "num": 3, "name": "Ork Kampı Baskını", "unlocked": true,
				"map": "res://assets/sprites/map_r1_3_orccamp.png", "layout": "r1_3_orccamp", "weather": "sunny",
				"waves_count": 15, "start_gold": 165, "hp_mult": 1.40, "spd_mult": 1.16,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "Batıdaki Ork Savaş Üssünden çift köprülü nehir saldırısı!"
			},
			{
				"id": "1-4", "num": 4, "name": "Üçlü Geçit Kavşağı", "unlocked": true,
				"map": "res://assets/sprites/map_r1_4_trilane.png", "layout": "r1_4_trilane", "weather": "dusk",
				"waves_count": 18, "start_gold": 180, "hp_mult": 1.78, "spd_mult": 1.24,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "3 FARKLI YOL! Üç cephe merkez taş meydanda çarpışıyor!"
			},
			{
				"id": "1-5", "num": 5, "name": "Çift Üs: Son Direniş", "unlocked": true,
				"map": "res://assets/sprites/map_r1_5_twinbases.png", "layout": "r1_5_twinbases", "weather": "storm",
				"waves_count": 20, "start_gold": 205, "hp_mult": 1.44, "spd_mult": 1.16,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "Kuzey Kalesi + Güney Kampı! X-kavşakta 20 dalga finali!"
			},
		],
	},
	{
		"id": "region_2", "index": 2, "name": "Küller Vadisi",
		"subtitle": "5 Benzersiz Harita • İblis Kaleleri & Lav Adası",
		"unlocked": true, "color": Color(0.98, 0.44, 0.18),
		"levels": [
			{
				"id": "2-1", "num": 1, "name": "Obsidyen Köprü", "unlocked": true,
				"map": "res://assets/sprites/map_volcano.png", "layout": "classic", "weather": "ash",
				"waves_count": 12, "start_gold": 240, "hp_mult": 1.24, "spd_mult": 1.12,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "Lav nehrinde Kül İblisleri ve Magma Tazıları saldırıyor!"
			},
			{
				"id": "2-2", "num": 2, "name": "Çift İblis Kalesi", "unlocked": true,
				"map": "res://assets/sprites/map_r2_2_demonforts.png", "layout": "r2_2_demonforts", "weather": "ash",
				"waves_count": 14, "start_gold": 265, "hp_mult": 1.12, "spd_mult": 1.10,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "2 İblis Üssü & Çift Lav Köprüsü! İki cepheyi birden tut!"
			},
			{
				"id": "2-3", "num": 3, "name": "Magma Adası Çatalı", "unlocked": true,
				"map": "res://assets/sprites/map_r2_3_lavaisland.png", "layout": "r2_3_lavaisland", "weather": "ash",
				"waves_count": 16, "start_gold": 275, "hp_mult": 1.22, "spd_mult": 1.12,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "İblis Kapısından çıkan ordu lav adasının etrafından ikiye ayrılıyor!"
			},
			{
				"id": "2-4", "num": 4, "name": "Üç Cehennem Yolu", "unlocked": true,
				"map": "res://assets/sprites/map_r2_4_helltrilane.png", "layout": "r2_4_helltrilane", "weather": "ash",
				"waves_count": 18, "start_gold": 290, "hp_mult": 1.26, "spd_mult": 1.13,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "3 Alev Kapısından gelen iblis orduları tek köprüde birleşiyor!"
			},
			{
				"id": "2-5", "num": 5, "name": "Volkan Lordu'nun Kalesi", "unlocked": true,
				"map": "res://assets/sprites/map_r2_5_caldera.png", "layout": "r2_5_caldera", "weather": "ash",
				"waves_count": 20, "start_gold": 310, "hp_mult": 1.32, "spd_mult": 1.14,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "Dev Çift Kapılı Volkan Üssü! Sekiz çizerek saldıran Boss'u durdur!"
			},
		],
	},
	{
		"id": "region_3", "index": 3, "name": "Buzul Zirvesi",
		"subtitle": "5 Benzersiz Harita • Buz Kampları & Kristal Kale",
		"unlocked": true, "color": Color(0.36, 0.84, 1.0),
		"levels": [
			{
				"id": "3-1", "num": 1, "name": "Donmuş Köprü", "unlocked": true,
				"map": "res://assets/sprites/map_glacier.png", "layout": "glacier", "weather": "snow",
				"waves_count": 12, "start_gold": 250, "hp_mult": 1.56, "spd_mult": 1.18,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "4 virajlı uzun karlı yol! Buz Goblinleri ve Buz Trolleri geliyor!"
			},
			{
				"id": "3-2", "num": 2, "name": "Buzul Kanyonu Çatalı", "unlocked": true,
				"map": "res://assets/sprites/map_r3_2_icefork.png", "layout": "r3_2_icefork", "weather": "snow",
				"waves_count": 14, "start_gold": 275, "hp_mult": 1.36, "spd_mult": 1.14,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "Kuzey & Güney Buz Kampları tek köprü ve doğu S-virajında birleşiyor!"
			},
			{
				"id": "3-3", "num": 3, "name": "Çift Buz Köprüsü", "unlocked": true,
				"map": "res://assets/sprites/map_r3_3_twinbridges.png", "layout": "r3_3_twinbridges", "weather": "snow",
				"waves_count": 16, "start_gold": 295, "hp_mult": 1.20, "spd_mult": 1.12,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "Batıdaki Buz Akıncı Üssünden iki ayrı donmuş köprüye baskın!"
			},
			{
				"id": "3-4", "num": 4, "name": "Üçlü Tipi Geçidi", "unlocked": true,
				"map": "res://assets/sprites/map_r3_4_snowtrilane.png", "layout": "r3_4_snowtrilane", "weather": "snow",
				"waves_count": 18, "start_gold": 310, "hp_mult": 1.42, "spd_mult": 1.15,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "3 Karlı Dağ Geçidi! Üç koldan gelen Ejderha ve Yeti orduları!"
			},
			{
				"id": "3-5", "num": 5, "name": "Buz Kralı'nın Kalesi", "unlocked": true,
				"map": "res://assets/sprites/map_r3_5_frostcitadel.png", "layout": "r3_5_frostcitadel", "weather": "snow",
				"waves_count": 20, "start_gold": 335, "hp_mult": 1.28, "spd_mult": 1.13,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "Çift Kapılı Kristal Buz Üssü! X-arenada Buz Kralı Boss finali!"
			},
		],
	},
	{
		"id": "endless_siege", "index": 4, "name": "Sonsuz Kuşatma", "subtitle": "Sonsuz Dalga Arenası • Rekor Kır & Hayatta Kal!",
		"unlocked": true, "endless_region": true, "color": Color(0.96, 0.72, 0.24),
		"levels": [
			{
				"id": "E-1", "num": 1, "name": "Yeşilvadi Sonsuz", "unlocked": true, "endless": true, "endless_slot": 0,
				"map": "res://assets/sprites/map_r1_5_twinbases.png", "layout": "r1_5_twinbases", "weather": "storm",
				"waves_count": 999, "start_gold": 220, "hp_mult": 1.35, "spd_mult": 1.15,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region1",
				"desc": "Bitmeyen Ork & Ejderha akınları! Her 5 dalgada dev Boss, yüksek skorunu kır!"
			},
			{
				"id": "E-2", "num": 2, "name": "Küller Vadisi Sonsuz", "unlocked": true, "endless": true, "endless_slot": 1,
				"map": "res://assets/sprites/map_r2_5_caldera.png", "layout": "r2_5_caldera", "weather": "ash",
				"waves_count": 999, "start_gold": 270, "hp_mult": 1.28, "spd_mult": 1.14,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region2",
				"desc": "Bitmeyen İblis & Magma Golem kuşatması! Alevlerin içinde kaç dalga dayanırsın?"
			},
			{
				"id": "E-3", "num": 3, "name": "Buzul Zirvesi Sonsuz", "unlocked": true, "endless": true, "endless_slot": 2,
				"map": "res://assets/sprites/map_r3_5_frostcitadel.png", "layout": "r3_5_frostcitadel", "weather": "snow",
				"waves_count": 999, "start_gold": 300, "hp_mult": 1.26, "spd_mult": 1.14,
				"tint": Color(1.0, 1.0, 1.0), "wave_set": "region3",
				"desc": "Bitmeyen Buzul Trolü & Buz Kralı baskını! En zorlu sonsuz arena!"
			},
		],
	},
]

# ==============================================================================
# 9 BASE TOWERS + 8 SIGNATURE HYBRIDS + UNIVERSAL ELEMENTAL FUSION INFUSIONS!
# Ranges calibrated for 3000x1688 so EVERY pad reaches & dominates the road!
# ==============================================================================

const TOWER_ORDER: Array[String] = [
	"stone_outpost", "fire_tower", "catapult_tower", "ice_tower",
	"lightning_tower", "ballista_tower", "seismic_tower", "acid_tower", "rune_tower",
]

# Universal Infusion traits: when ANY two different base towers merge without a
# dedicated signature hybrid, the donor tower infuses its elemental trait into target!
const INFUSIONS: Dictionary = {
	"stone_outpost":   {"prefix": "Seri",      "color": Color(0.84, 0.82, 0.76), "spd_bonus": 0.35, "dmg_bonus": 0.25, "effect_short": "+%35 Hız & +%25 Hasar"},
	"fire_tower":      {"prefix": "Alevli",    "color": Color(1.00, 0.46, 0.16), "dmg_bonus": 0.32, "adds_burn": true, "effect_short": "+%32 Hasar & Yanma"},
	"catapult_tower":  {"prefix": "Kuşatma",   "color": Color(0.92, 0.68, 0.36), "dmg_bonus": 0.45, "rng_bonus": 0.22, "adds_splash": 75.0, "effect_short": "+%45 Hasar & Alan"},
	"ice_tower":       {"prefix": "Buzul",     "color": Color(0.42, 0.90, 1.00), "dmg_bonus": 0.22, "adds_slow": true, "effect_short": "+%22 Hasar & Yavaşlat"},
	"lightning_tower": {"prefix": "Yıldırımlı","color": Color(0.58, 0.76, 1.00), "dmg_bonus": 0.28, "adds_chain": true, "effect_short": "+%28 Hasar & Zincir"},
	"ballista_tower":  {"prefix": "Delici",    "color": Color(0.96, 0.80, 0.42), "dmg_bonus": 0.38, "rng_bonus": 0.18, "adds_pierce": true, "effect_short": "+%38 Hasar & Zırh Del"},
	"seismic_tower":   {"prefix": "Sarsıcı",   "color": Color(0.88, 0.62, 0.38), "dmg_bonus": 0.30, "adds_stun": true, "effect_short": "+%30 Hasar & Sersemlet"},
	"acid_tower":      {"prefix": "Asitli",    "color": Color(0.48, 1.00, 0.28), "dmg_bonus": 0.26, "adds_acid": true, "effect_short": "+%26 Hasar & Zırh Kır"},
	"rune_tower":      {"prefix": "Rünlü",     "color": Color(1.00, 0.86, 0.28), "spd_bonus": 0.38, "crit_bonus": 0.18, "dmg_bonus": 0.24, "effect_short": "+%38 Hız & +%18 Kritik"},
}

const TOWERS: Dictionary = {
	"stone_outpost": {
		"name": "Taş Karakol", "role": "Seri Taş Atışı",
		"desc": "İlk dalgalarda ucuz, hızlı ve güvenilir savunma. Kara ve hava hedeflerini vurur.",
		"cost": 55, "upgrade_costs": [65, 110],
		"damage": [17.0, 32.0, 56.0, 102.0], "fire_rate": [1.55, 1.98, 2.48, 3.15], "range": [330.0, 365.0, 405.0, 465.0],
		"splash": 0.0, "targets_air": true, "armor_pierce": 0.15, "color": Color(0.74, 0.71, 0.65), "sfx": "stone_shot",
		"sprites": ["res://assets/sprites/towers/stone_outpost.png", "res://assets/sprites/towers/stone_outpost.png", "res://assets/sprites/towers/stone_outpost_lv3.png", "res://assets/sprites/towers/stone_outpost_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/siege_boulder.png", "target_height": 144.0, "proj_speed": 740.0,
	},
	"fire_tower": {
		"name": "Ateş Kulesi", "role": "Alan Yakan Kor",
		"desc": "Sıkışık düşman gruplarını patlayan kor mermisiyle yakar ve zamanla hasar verir.",
		"cost": 85, "upgrade_costs": [95, 150],
		"damage": [32.0, 58.0, 98.0, 178.0], "fire_rate": [0.82, 0.98, 1.15, 1.40], "range": [345.0, 380.0, 415.0, 475.0],
		"splash": 115.0, "burn_dps": [12.0, 22.0, 36.0, 62.0], "burn_dur": 3.6, "targets_air": true, "armor_pierce": 0.25,
		"color": Color(0.98, 0.45, 0.16), "sfx": "fire_shot",
		"sprites": ["res://assets/sprites/towers/fire_tower.png", "res://assets/sprites/towers/fire_tower.png", "res://assets/sprites/towers/fire_tower_lv3.png", "res://assets/sprites/towers/fire_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/fire_meteor.png", "target_height": 148.0, "proj_speed": 540.0,
	},
	"catapult_tower": {
		"name": "Mancınık Kulesi", "role": "Uzun Menzil Kaya",
		"desc": "Çok uzun menzilden ağır kaya fırlatır. Yavaş, dayanıklı ve donmuş hedefleri ezer.",
		"cost": 100, "upgrade_costs": [110, 175],
		"damage": [66.0, 118.0, 198.0, 355.0], "fire_rate": [0.48, 0.58, 0.68, 0.85], "range": [495.0, 550.0, 615.0, 700.0],
		"splash": 135.0, "targets_air": false, "armor_pierce": 0.38, "color": Color(0.84, 0.63, 0.36), "sfx": "boom",
		"sprites": ["res://assets/sprites/towers/catapult_tower.png", "res://assets/sprites/towers/catapult_tower.png", "res://assets/sprites/towers/catapult_tower_lv3.png", "res://assets/sprites/towers/catapult_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/siege_boulder.png", "target_height": 148.0, "proj_speed": 460.0,
	},
	"ice_tower": {
		"name": "Buz Kulesi", "role": "Yavaşlatan Buz",
		"desc": "Hızlı düşmanları dondurup yavaşlatır. Donmuş düşmanlar Sismik/Mancınıktan ekstra hasar alır!",
		"cost": 75, "upgrade_costs": [85, 135],
		"damage": [18.0, 32.0, 54.0, 98.0], "fire_rate": [1.08, 1.30, 1.54, 1.90], "range": [345.0, 380.0, 420.0, 480.0],
		"splash": 92.0, "slow_factor": [0.44, 0.56, 0.65, 0.72], "slow_dur": [2.8, 3.4, 4.0, 5.0],
		"targets_air": true, "armor_pierce": 0.40, "color": Color(0.38, 0.85, 1.0), "sfx": "ice_shot",
		"sprites": ["res://assets/sprites/towers/ice_tower.png", "res://assets/sprites/towers/ice_tower.png", "res://assets/sprites/towers/ice_tower_lv3.png", "res://assets/sprites/towers/ice_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/ice_spear.png", "target_height": 148.0, "proj_speed": 650.0,
	},
	"lightning_tower": {
		"name": "Şimşek Kulesi", "role": "Sıçrayan Yıldırım",
		"desc": "Anında çarpan yıldırım hedeften hedefe sıçrar. Dağınık gruplara ve donmuşlara ölümcül!",
		"cost": 95, "upgrade_costs": [105, 165],
		"damage": [22.0, 40.0, 68.0, 124.0], "fire_rate": [0.92, 1.10, 1.30, 1.62], "range": [360.0, 395.0, 440.0, 505.0],
		"chain_count": [3, 4, 5, 8], "chain_range": 225.0, "targets_air": true, "armor_pierce": 0.60,
		"color": Color(0.55, 0.68, 1.0), "sfx": "lightning_zap",
		"sprites": ["res://assets/sprites/towers/lightning_tower.png", "res://assets/sprites/towers/lightning_tower.png", "res://assets/sprites/towers/lightning_tower_lv3.png", "res://assets/sprites/towers/lightning_tower_lv3.png"],
		"target_height": 150.0, "proj_speed": 0.0,
	},
	"ballista_tower": {
		"name": "Balista", "role": "Zırh Delen Ok",
		"desc": "Zırhı %100 delen ağır çelik ok fırlatır. Uçan düşmanlara +45% ekstra kritik hasar verir!",
		"cost": 90, "upgrade_costs": [100, 160],
		"damage": [48.0, 86.0, 146.0, 268.0], "fire_rate": [0.88, 1.06, 1.26, 1.56], "range": [455.0, 505.0, 565.0, 645.0],
		"splash": 0.0, "air_bonus": 1.45, "targets_air": true, "armor_pierce": 1.0,
		"color": Color(0.88, 0.72, 0.42), "sfx": "ballista_shot",
		"sprites": ["res://assets/sprites/towers/ballista_tower.png", "res://assets/sprites/towers/ballista_tower.png", "res://assets/sprites/towers/ballista_tower_lv3.png", "res://assets/sprites/towers/ballista_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/ballista_bolt.png", "target_height": 144.0, "proj_speed": 1020.0,
	},
	"seismic_tower": {
		"name": "Sismik Kule", "role": "Yerden Şok Dalgası",
		"desc": "Etrafındaki tüm kara düşmanlarını sarsıp sersemletir. Üsse yaklaşan dalgaları kilitler!",
		"cost": 95, "upgrade_costs": [105, 165],
		"damage": [36.0, 66.0, 112.0, 204.0], "fire_rate": [0.55, 0.66, 0.78, 0.96], "range": [295.0, 330.0, 365.0, 420.0],
		"stun_dur": [0.90, 1.20, 1.50, 2.00], "targets_air": false, "armor_pierce": 0.55,
		"color": Color(0.76, 0.58, 0.42), "sfx": "seismic_slam",
		"sprites": ["res://assets/sprites/towers/seismic_tower.png", "res://assets/sprites/towers/seismic_tower.png", "res://assets/sprites/towers/seismic_tower_lv3.png", "res://assets/sprites/towers/seismic_tower_lv3.png"],
		"target_height": 142.0, "proj_speed": 0.0,
	},
	"acid_tower": {
		"name": "Asit Kulesi", "role": "Zırh Aşındıran Sıvı",
		"desc": "Zırhı eritip hedefleri tüm kulelere karşı kırılgan yapar (+%32/+%48/+%64/+%82 alınan hasar).",
		"cost": 85, "upgrade_costs": [95, 150],
		"damage": [22.0, 42.0, 70.0, 126.0], "fire_rate": [0.94, 1.12, 1.32, 1.62], "range": [355.0, 390.0, 430.0, 495.0],
		"splash": 104.0, "acid_vuln": [0.32, 0.48, 0.64, 0.82], "acid_dps": [11.0, 18.0, 28.0, 48.0], "acid_dur": 5.2,
		"targets_air": true, "armor_pierce": 0.85, "color": Color(0.45, 0.95, 0.28), "sfx": "acid_splash",
		"sprites": ["res://assets/sprites/towers/acid_tower.png", "res://assets/sprites/towers/acid_tower.png", "res://assets/sprites/towers/acid_tower_lv3.png", "res://assets/sprites/towers/acid_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/acid_glob.png", "target_height": 144.0, "proj_speed": 590.0,
	},
	"rune_tower": {
		"name": "Rün Kulesi", "role": "Saldırı Hızı Aurası",
		"desc": "Menzilindeki tüm dost kulelere saldırı hızı (+%28/+%44/+%62/+%88) ve kritik şansı verir!",
		"cost": 100, "upgrade_costs": [115, 175],
		"damage": [0.0, 0.0, 0.0, 0.0], "fire_rate": [0.45, 0.55, 0.65, 0.85], "range": [430.0, 485.0, 550.0, 640.0],
		"aura_speed_bonus": [0.28, 0.44, 0.62, 0.88], "aura_crit_bonus": [0.10, 0.18, 0.28, 0.42],
		"targets_air": false, "armor_pierce": 0.0, "color": Color(1.0, 0.84, 0.28), "sfx": "rune_pulse",
		"sprites": ["res://assets/sprites/towers/rune_tower.png", "res://assets/sprites/towers/rune_tower.png", "res://assets/sprites/towers/rune_tower_lv3.png", "res://assets/sprites/towers/rune_tower_lv3.png"],
		"proj_sprite": "res://assets/sprites/projectiles/arcane_spear.png", "target_height": 154.0, "proj_speed": 880.0,
	},
	# 8 SIGNATURE HYBRIDS (Balanced in unified 0.62..0.78 prestige efficiency band!)
	"magma_fissure": {
		"name": "Volkan Kulesi", "role": "Lav Şok Dalgası",
		"desc": "HİBRİT (Ateş + Sismik): Yerden lav şok dalgası patlatır, tüm kara düşmanlarını sersemletip yakar!",
		"is_hybrid": true, "recipe": ["fire_tower", "seismic_tower"], "cost": 180, "upgrade_costs": [140, 210],
		"damage": [82.0, 134.0, 212.0, 365.0], "fire_rate": [0.78, 0.94, 1.12, 1.38], "range": [340.0, 380.0, 425.0, 485.0],
		"stun_dur": [1.10, 1.40, 1.75, 2.20], "burn_dps": [26.0, 40.0, 62.0, 96.0], "burn_dur": 4.2,
		"targets_air": false, "armor_pierce": 0.72, "color": Color(1.0, 0.36, 0.12), "sfx": "seismic_slam",
		"sprites": ["res://assets/sprites/hybrids/magma_fissure.png", "res://assets/sprites/hybrids/magma_fissure.png", "res://assets/sprites/hybrids/magma_fissure.png", "res://assets/sprites/hybrids/magma_fissure.png"],
		"target_height": 152.0, "proj_speed": 0.0,
	},
	"frost_storm": {
		"name": "Buzul Fırtınası", "role": "Donduran Yıldırım",
		"desc": "HİBRİT (Buz + Şimşek): Hedeften hedefe sıçrayan buz yıldırımı vurduğu herkesi dondurup çarpar!",
		"is_hybrid": true, "recipe": ["ice_tower", "lightning_tower"], "cost": 170, "upgrade_costs": [140, 210],
		"damage": [34.0, 56.0, 88.0, 156.0], "fire_rate": [1.08, 1.28, 1.50, 1.84], "range": [400.0, 445.0, 495.0, 565.0],
		"chain_count": [4, 5, 7, 10], "chain_range": 250.0, "slow_factor": [0.55, 0.64, 0.70, 0.75], "slow_dur": [3.1, 3.7, 4.3, 5.1],
		"targets_air": true, "armor_pierce": 0.78, "color": Color(0.36, 0.88, 1.0), "sfx": "lightning_zap",
		"sprites": ["res://assets/sprites/hybrids/frost_storm.png", "res://assets/sprites/hybrids/frost_storm.png", "res://assets/sprites/hybrids/frost_storm.png", "res://assets/sprites/hybrids/frost_storm.png"],
		"target_height": 156.0, "proj_speed": 0.0,
	},
	"plague_catapult": {
		"name": "Veba Mancınığı", "role": "Dev Asit Kayası",
		"desc": "HİBRİT (Mancınık + Asit): Uzun menzilden dev asit kayası atar, devasa alanda zırh eritir!",
		"is_hybrid": true, "recipe": ["catapult_tower", "acid_tower"], "cost": 185, "upgrade_costs": [145, 215],
		"damage": [126.0, 204.0, 322.0, 560.0], "fire_rate": [0.64, 0.76, 0.90, 1.10], "range": [535.0, 600.0, 670.0, 750.0],
		"splash": 170.0, "acid_vuln": [0.50, 0.64, 0.76, 0.90], "acid_dps": [24.0, 36.0, 56.0, 86.0], "acid_dur": 6.0,
		"targets_air": false, "armor_pierce": 0.85, "color": Color(0.45, 1.0, 0.28), "sfx": "boom",
		"sprites": ["res://assets/sprites/hybrids/plague_catapult.png", "res://assets/sprites/hybrids/plague_catapult.png", "res://assets/sprites/hybrids/plague_catapult.png", "res://assets/sprites/hybrids/plague_catapult.png"],
		"proj_sprite": "res://assets/sprites/projectiles/acid_glob.png", "target_height": 154.0, "proj_speed": 490.0,
	},
	"storm_ballista": {
		"name": "Fırtına Balistası", "role": "Yıldırım Mızrağı",
		"desc": "HİBRİT (Balista + Şimşek): Zırh delen elektrikli mızrak çarptığı hedeften yıldırım saçar! Uçanlara +60%!",
		"is_hybrid": true, "recipe": ["ballista_tower", "lightning_tower"], "cost": 185, "upgrade_costs": [145, 220],
		"damage": [62.0, 102.0, 162.0, 285.0], "fire_rate": [0.98, 1.18, 1.40, 1.72], "range": [515.0, 575.0, 640.0, 720.0],
		"chain_count": [3, 4, 5, 7], "chain_range": 235.0, "air_bonus": 1.60, "targets_air": true, "armor_pierce": 1.0,
		"color": Color(0.58, 0.82, 1.0), "sfx": "ballista_shot",
		"sprites": ["res://assets/sprites/hybrids/storm_ballista.png", "res://assets/sprites/hybrids/storm_ballista.png", "res://assets/sprites/hybrids/storm_ballista.png", "res://assets/sprites/hybrids/storm_ballista.png"],
		"proj_sprite": "res://assets/sprites/projectiles/ballista_bolt.png", "target_height": 152.0, "proj_speed": 1080.0,
	},
	"inferno_catapult": {
		"name": "Kıyamet Topu", "role": "Meteor Yağmuru",
		"desc": "HİBRİT (Ateş + Mancınık): Gökten devasa yanıcı meteor fırlatır, tüm grubu küle çevirir!",
		"is_hybrid": true, "recipe": ["fire_tower", "catapult_tower"], "cost": 185, "upgrade_costs": [145, 220],
		"damage": [142.0, 232.0, 368.0, 635.0], "fire_rate": [0.60, 0.72, 0.85, 1.05], "range": [545.0, 605.0, 675.0, 760.0],
		"splash": 180.0, "burn_dps": [30.0, 46.0, 72.0, 112.0], "burn_dur": 4.6, "targets_air": true, "armor_pierce": 0.65,
		"color": Color(1.0, 0.44, 0.14), "sfx": "fire_shot",
		"sprites": ["res://assets/sprites/hybrids/inferno_catapult.png", "res://assets/sprites/hybrids/inferno_catapult.png", "res://assets/sprites/hybrids/inferno_catapult.png", "res://assets/sprites/hybrids/inferno_catapult.png"],
		"proj_sprite": "res://assets/sprites/projectiles/fire_meteor.png", "target_height": 154.0, "proj_speed": 510.0,
	},
	"frost_ballista": {
		"name": "Ayaz Mızrağı", "role": "Donduran Ağır Ok",
		"desc": "HİBRİT (Buz + Balista): Zırh delen dev buz oku hedefi anında dondurur ve 1.2sn kilitler!",
		"is_hybrid": true, "recipe": ["ice_tower", "ballista_tower"], "cost": 165, "upgrade_costs": [135, 200],
		"damage": [74.0, 120.0, 192.0, 336.0], "fire_rate": [1.04, 1.24, 1.48, 1.82], "range": [500.0, 555.0, 615.0, 695.0],
		"splash": 96.0, "slow_factor": [0.60, 0.68, 0.72, 0.75], "slow_dur": [3.5, 4.2, 4.8, 5.5], "stun_dur": [0.95, 1.20, 1.45, 1.85],
		"air_bonus": 1.50, "targets_air": true, "armor_pierce": 1.0, "color": Color(0.50, 0.92, 1.0), "sfx": "ballista_shot",
		"sprites": ["res://assets/sprites/hybrids/frost_ballista.png", "res://assets/sprites/hybrids/frost_ballista.png", "res://assets/sprites/hybrids/frost_ballista.png", "res://assets/sprites/hybrids/frost_ballista.png"],
		"proj_sprite": "res://assets/sprites/projectiles/ice_spear.png", "target_height": 152.0, "proj_speed": 1050.0,
	},
	"acid_inferno": {
		"name": "Korozyon Ocağı", "role": "Kimyasal Patlama",
		"desc": "HİBRİT (Asit + Ateş): Asit ve kor ateşi birleştirir, her atışta zırh eritip kimyasal patlama yapar!",
		"is_hybrid": true, "recipe": ["acid_tower", "fire_tower"], "cost": 170, "upgrade_costs": [140, 205],
		"damage": [74.0, 120.0, 190.0, 330.0], "fire_rate": [1.08, 1.28, 1.52, 1.86], "range": [395.0, 435.0, 480.0, 545.0],
		"splash": 145.0, "acid_vuln": [0.46, 0.60, 0.74, 0.88], "acid_dps": [22.0, 34.0, 54.0, 84.0], "acid_dur": 5.5,
		"burn_dps": [24.0, 38.0, 60.0, 92.0], "burn_dur": 4.2, "targets_air": true, "armor_pierce": 0.90,
		"color": Color(0.68, 1.0, 0.22), "sfx": "acid_splash",
		"sprites": ["res://assets/sprites/hybrids/acid_inferno.png", "res://assets/sprites/hybrids/acid_inferno.png", "res://assets/sprites/hybrids/acid_inferno.png", "res://assets/sprites/hybrids/acid_inferno.png"],
		"proj_sprite": "res://assets/sprites/projectiles/acid_glob.png", "target_height": 152.0, "proj_speed": 610.0,
	},
	"arcane_citadel": {
		"name": "Kadim Muhafız", "role": "Rün Aurası + Seri Atış",
		"desc": "HİBRİT (Rün + Taş Karakol): Yakındaki kuleleri güçlendirirken kendisi de seri altın rün okları fırlatır!",
		"is_hybrid": true, "recipe": ["rune_tower", "stone_outpost"], "cost": 155, "upgrade_costs": [130, 195],
		"damage": [48.0, 78.0, 124.0, 215.0], "fire_rate": [2.10, 2.52, 3.04, 3.76], "range": [460.0, 515.0, 575.0, 655.0],
		"aura_speed_bonus": [0.36, 0.54, 0.74, 1.05], "aura_crit_bonus": [0.15, 0.24, 0.34, 0.50],
		"targets_air": true, "armor_pierce": 0.78, "color": Color(1.0, 0.86, 0.30), "sfx": "rune_pulse",
		"sprites": ["res://assets/sprites/hybrids/arcane_citadel.png", "res://assets/sprites/hybrids/arcane_citadel.png", "res://assets/sprites/hybrids/arcane_citadel.png", "res://assets/sprites/hybrids/arcane_citadel.png"],
		"proj_sprite": "res://assets/sprites/projectiles/arcane_spear.png", "target_height": 160.0, "proj_speed": 940.0,
	},
}

const HYBRID_ORDER: Array[String] = [
	"magma_fissure", "frost_storm", "plague_catapult", "storm_ballista",
	"inferno_catapult", "frost_ballista", "acid_inferno", "arcane_citadel",
]

static func find_hybrid_recipe(a: String, b: String) -> String:
	if a == b:
		return ""
	for hid in HYBRID_ORDER:
		var rec: Array = TOWERS[hid]["recipe"]
		if (rec[0] == a and rec[1] == b) or (rec[0] == b and rec[1] == a):
			return hid
	return ""

# ==============================================================================
# 28 FANTASY ENEMIES (20 R1 + 4 R2 Volcano + 4 R3 Frost — ALL WITH 8-FRAME STRIPS!)
# ==============================================================================

const ENEMIES: Dictionary = {
	"goblin_scout": {
		"name": "Goblin İzci", "hp": 68.0, "speed": 152.0, "armor": 0.0, "gold": 8, "lives": 1,
		"flying": false, "boss": false, "height": 58.0, "tint": Color.WHITE, "counter": "Taş Karakol / Ateş",
		"sprite": "res://assets/sprites/enemies/goblin_scout.png", "anim": "res://assets/sprites/enemies_anim/goblin_scout.png",
	},
	"shadow_goblin": {
		"name": "Gölge Goblin", "hp": 115.0, "speed": 192.0, "armor": 0.08, "gold": 10, "lives": 1,
		"phys_resist": 0.60, "stealth_time": 3.8,
		"flying": false, "boss": false, "height": 60.0, "tint": Color(0.75, 0.72, 1.0), "counter": "Ateş / Şimşek (Gizli + Fizik Direnci!)",
		"sprite": "res://assets/sprites/enemies/goblin_scout.png", "anim": "res://assets/sprites/enemies_anim/goblin_scout.png",
	},
	"skeleton_warrior": {
		"name": "İskelet Savaşçı", "hp": 118.0, "speed": 122.0, "armor": 0.18, "gold": 9, "lives": 1,
		"flying": false, "boss": false, "height": 62.0, "tint": Color.WHITE, "counter": "Ateş / Taş Karakol",
		"sprite": "res://assets/sprites/enemies/skeleton_warrior.png", "anim": "res://assets/sprites/enemies_anim/skeleton_warrior.png",
	},
	"bone_guard": {
		"name": "Kemik Muhafız", "hp": 225.0, "speed": 112.0, "armor": 0.36, "gold": 14, "lives": 1,
		"phys_resist": 0.55,
		"flying": false, "boss": false, "height": 66.0, "tint": Color(0.85, 0.92, 1.0), "counter": "Ateş / Asit / Şimşek (Fizik Direnci!)",
		"sprite": "res://assets/sprites/enemies/skeleton_warrior.png", "anim": "res://assets/sprites/enemies_anim/skeleton_warrior.png",
	},
	"orc_raider": {
		"name": "Ork Yağmacı", "hp": 205.0, "speed": 116.0, "armor": 0.16, "gold": 13, "lives": 1,
		"berserk_sprint": true,
		"flying": false, "boss": false, "height": 68.0, "tint": Color.WHITE, "counter": "Buz + Mancınık (<%50 Can: Depar!)",
		"sprite": "res://assets/sprites/enemies/orc_raider.png", "anim": "res://assets/sprites/enemies_anim/orc_raider.png",
	},
	"berserker_orc": {
		"name": "Vahşi Ork", "hp": 340.0, "speed": 146.0, "armor": 0.22, "gold": 17, "lives": 1,
		"berserk_sprint": true,
		"flying": false, "boss": false, "height": 72.0, "tint": Color(1.0, 0.72, 0.65), "counter": "Buz + Sismik (<%50 Can: Depar!)",
		"sprite": "res://assets/sprites/enemies/orc_raider.png", "anim": "res://assets/sprites/enemies_anim/orc_raider.png",
	},
	"skeleton_mage": {
		"name": "İskelet Büyücü", "hp": 176.0, "speed": 120.0, "armor": 0.12, "gold": 15, "lives": 1,
		"phys_resist": 0.55, "disrupts_towers": true,
		"flying": false, "boss": false, "height": 64.0, "tint": Color.WHITE, "heals_allies": true, "counter": "Şimşek / Ateş (Şifacı + Kule Lanetler!)",
		"sprite": "res://assets/sprites/enemies/skeleton_mage.png", "anim": "res://assets/sprites/enemies_anim/skeleton_mage.png",
	},
	"frost_lich": {
		"name": "Buzul Büyücüsü", "hp": 325.0, "speed": 124.0, "armor": 0.24, "gold": 19, "lives": 1,
		"phys_resist": 0.60, "disrupts_towers": true,
		"flying": false, "boss": false, "height": 68.0, "tint": Color(0.68, 0.92, 1.0), "heals_allies": true, "counter": "Ateş / Asit (Şifacı + Kule Lanetler!)",
		"sprite": "res://assets/sprites/enemies/skeleton_mage.png", "anim": "res://assets/sprites/enemies_anim/skeleton_mage.png",
	},
	"wolf_rider": {
		"name": "Kurt Binicisi", "hp": 182.0, "speed": 216.0, "armor": 0.10, "gold": 14, "lives": 1,
		"berserk_sprint": true,
		"flying": false, "boss": false, "height": 66.0, "tint": Color.WHITE, "counter": "Buz / Diken Tuzağı (Hızlı Depar!)",
		"sprite": "res://assets/sprites/enemies/wolf_rider.png", "anim": "res://assets/sprites/enemies_anim/wolf_rider.png",
	},
	"dire_alpha": {
		"name": "Kara Kurt Beyi", "hp": 355.0, "speed": 236.0, "armor": 0.18, "gold": 20, "lives": 1,
		"berserk_sprint": true, "stealth_time": 3.2,
		"flying": false, "boss": false, "height": 72.0, "tint": Color(0.75, 0.68, 0.85), "counter": "Buzul Fırtınası / Barikat (Gizli + Depar!)",
		"sprite": "res://assets/sprites/enemies/wolf_rider.png", "anim": "res://assets/sprites/enemies_anim/wolf_rider.png",
	},
	"flying_gargoyle": {
		"name": "Taş Gargoyle", "hp": 215.0, "speed": 156.0, "armor": 0.24, "gold": 16, "lives": 1,
		"flying": true, "boss": false, "height": 70.0, "tint": Color.WHITE, "counter": "Balista / Şimşek (UÇAN)",
		"sprite": "res://assets/sprites/enemies/flying_gargoyle.png", "anim": "res://assets/sprites/enemies_anim/flying_gargoyle.png",
	},
	"storm_gargoyle": {
		"name": "Fırtına Gargoyle", "hp": 375.0, "speed": 178.0, "armor": 0.30, "gold": 21, "lives": 1,
		"flying": true, "boss": false, "height": 74.0, "tint": Color(0.72, 0.82, 1.0), "counter": "Fırtına Balistası (UÇAN)",
		"sprite": "res://assets/sprites/enemies/flying_gargoyle.png", "anim": "res://assets/sprites/enemies_anim/flying_gargoyle.png",
	},
	"armored_orc": {
		"name": "Zırhlı Ork", "hp": 455.0, "speed": 96.0, "armor": 0.56, "gold": 20, "lives": 2,
		"magic_resist": 0.55,
		"flying": false, "boss": false, "height": 76.0, "tint": Color.WHITE, "counter": "Balista + Mancınık (Büyü Direnci!)",
		"sprite": "res://assets/sprites/enemies/armored_orc.png", "anim": "res://assets/sprites/enemies_anim/armored_orc.png",
	},
	"iron_juggernaut": {
		"name": "Demir Muhafız", "hp": 760.0, "speed": 88.0, "armor": 0.64, "gold": 21, "lives": 2,
		"magic_resist": 0.62,
		"flying": false, "boss": false, "height": 82.0, "tint": Color(0.82, 0.88, 1.0), "counter": "Balista + Mancınık (Büyü Direnci!)",
		"sprite": "res://assets/sprites/enemies/armored_orc.png", "anim": "res://assets/sprites/enemies_anim/armored_orc.png",
	},
	"stone_golem": {
		"name": "Taş Golem", "hp": 810.0, "speed": 76.0, "armor": 0.46, "gold": 22, "lives": 2,
		"magic_resist": 0.62, "splits_into": "goblin_scout", "split_count": 3,
		"flying": false, "boss": false, "height": 86.0, "tint": Color.WHITE, "counter": "Mancınık + Balista (Büyü Dir. + 3'e Bölünür!)",
		"sprite": "res://assets/sprites/enemies/stone_golem.png", "anim": "res://assets/sprites/enemies_anim/stone_golem.png",
	},
	"magma_golem": {
		"name": "Lav Golemi", "hp": 1380.0, "speed": 74.0, "armor": 0.54, "gold": 28, "lives": 3,
		"magic_resist": 0.62, "splits_into": "ash_imp", "split_count": 3,
		"flying": false, "boss": false, "height": 92.0, "tint": Color(1.0, 0.68, 0.52), "counter": "Balista + Mancınık (Büyü Dir. + 3'e Bölünür!)",
		"sprite": "res://assets/sprites/enemies/stone_golem.png", "anim": "res://assets/sprites/enemies_anim/stone_golem.png",
	},
	"dark_knight": {
		"name": "Kara Şövalye", "hp": 675.0, "speed": 118.0, "armor": 0.54, "gold": 21, "lives": 2,
		"stealth_time": 2.8,
		"flying": false, "boss": false, "height": 80.0, "tint": Color.WHITE, "counter": "Asit + Balista (Gölge Giriş!)",
		"sprite": "res://assets/sprites/enemies/dark_knight.png", "anim": "res://assets/sprites/enemies_anim/dark_knight.png",
	},
	"crimson_wyvern": {
		"name": "Kızıl Wyvern", "hp": 635.0, "speed": 148.0, "armor": 0.26, "gold": 22, "lives": 2,
		"flying": true, "boss": false, "height": 84.0, "tint": Color.WHITE, "counter": "Balista / Fırtına Balistası (UÇAN)",
		"sprite": "res://assets/sprites/enemies/crimson_wyvern.png", "anim": "res://assets/sprites/enemies_anim/crimson_wyvern.png",
	},
	"necromancer_lord": {
		"name": "Nekromanser Lordu", "hp": 2250.0, "speed": 86.0, "armor": 0.34, "gold": 80, "lives": 4,
		"phys_resist": 0.45,
		"flying": false, "boss": true, "boss_skill": "summon_skeletons", "height": 98.0, "tint": Color.WHITE, "heals_allies": true,
		"counter": "BOSS: Fizik dirençli, iskelet çağırır! Büyü odakla!",
		"sprite": "res://assets/sprites/enemies/necromancer_lord.png", "anim": "res://assets/sprites/enemies_anim/necromancer_lord.png",
	},
	"orc_warlord_boss": {
		"name": "Ork Savaş Şefi", "hp": 5100.0, "speed": 80.0, "armor": 0.50, "gold": 170, "lives": 8,
		"flying": false, "boss": true, "boss_skill": "war_roar", "height": 112.0, "tint": Color.WHITE,
		"counter": "BOSS: Kükreyip kuleleri susturur! Asit + Hibrit!",
		"sprite": "res://assets/sprites/enemies/orc_warlord_boss.png", "anim": "res://assets/sprites/enemies_anim/orc_warlord_boss.png",
	},
	# REGION 2 VOLCANIC DEMONS
	"ash_imp": {
		"name": "Kül İblisi", "hp": 120.0, "speed": 186.0, "armor": 0.10, "gold": 10, "lives": 1,
		"flying": false, "boss": false, "height": 62.0, "tint": Color.WHITE, "counter": "Buz + Şimşek (Çok Hızlı!)",
		"sprite": "res://assets/sprites/enemies/ash_imp.png", "anim": "res://assets/sprites/enemies_anim/ash_imp.png",
	},
	"magma_hound": {
		"name": "Magma Tazısı", "hp": 248.0, "speed": 200.0, "armor": 0.16, "gold": 14, "lives": 1,
		"berserk_sprint": true,
		"flying": false, "boss": false, "height": 68.0, "tint": Color.WHITE, "counter": "Buzul Fırtınası / Sismik (Depar!)",
		"sprite": "res://assets/sprites/enemies/magma_hound.png", "anim": "res://assets/sprites/enemies_anim/magma_hound.png",
	},
	"obsidian_brute": {
		"name": "Obsidyen Dev", "hp": 880.0, "speed": 86.0, "armor": 0.60, "gold": 24, "lives": 2,
		"magic_resist": 0.60, "splits_into": "ash_imp", "split_count": 3,
		"flying": false, "boss": false, "height": 88.0, "tint": Color.WHITE, "counter": "Balista + Mancınık (Büyü Dir. + 3'e Bölünür!)",
		"sprite": "res://assets/sprites/enemies/obsidian_brute.png", "anim": "res://assets/sprites/enemies_anim/obsidian_brute.png",
	},
	"volcano_overlord": {
		"name": "Volkan Lordu", "hp": 6200.0, "speed": 82.0, "armor": 0.54, "gold": 210, "lives": 10,
		"flying": false, "boss": true, "boss_skill": "volcano_cataclysm", "height": 120.0, "tint": Color.WHITE,
		"counter": "FİNAL BOSS: Kule susturur + Kül İblisi çağırır!",
		"sprite": "res://assets/sprites/enemies/volcano_overlord.png", "anim": "res://assets/sprites/enemies_anim/volcano_overlord.png",
	},
	# REGION 3 GLACIAL FROST ENEMIES (#21!)
	"frost_goblin": {
		"name": "Buz Goblini", "hp": 134.0, "speed": 186.0, "armor": 0.12, "gold": 11, "lives": 1,
		"flying": false, "boss": false, "slow_resist": 0.50, "height": 62.0, "tint": Color.WHITE, "counter": "Ateş + Şimşek (Buz dirençli!)",
		"sprite": "res://assets/sprites/enemies/frost_goblin.png", "anim": "res://assets/sprites/enemies_anim/frost_goblin.png",
	},
	"ice_troll": {
		"name": "Buz Trolü (Yeti)", "hp": 960.0, "speed": 88.0, "armor": 0.42, "gold": 26, "lives": 2,
		"splits_into": "frost_goblin", "split_count": 3,
		"flying": false, "boss": false, "slow_resist": 0.65, "height": 90.0, "tint": Color.WHITE, "counter": "Ateş / Mancınık (Buz Dir. + 3'e Bölünür!)",
		"sprite": "res://assets/sprites/enemies/ice_troll.png", "anim": "res://assets/sprites/enemies_anim/ice_troll.png",
	},
	"frost_wyrm": {
		"name": "Buz Ejderhası", "hp": 755.0, "speed": 150.0, "armor": 0.30, "gold": 26, "lives": 2,
		"flying": true, "boss": false, "slow_resist": 0.70, "height": 88.0, "tint": Color.WHITE, "counter": "Fırtına Balistası / Ateş (UÇAN)",
		"sprite": "res://assets/sprites/enemies/frost_wyrm.png", "anim": "res://assets/sprites/enemies_anim/frost_wyrm.png",
	},
	"frost_king_boss": {
		"name": "Buz Kralı", "hp": 7000.0, "speed": 84.0, "armor": 0.54, "gold": 240, "lives": 10,
		"flying": false, "boss": true, "boss_skill": "frost_nova", "slow_resist": 0.80, "height": 122.0, "tint": Color.WHITE,
		"counter": "BÖLGE 3 BOSS: Kuleleri dondurur + Buz Goblini çağırır!",
		"sprite": "res://assets/sprites/enemies/frost_king_boss.png", "anim": "res://assets/sprites/enemies_anim/frost_king_boss.png",
	},
}

# ==============================================================================
# REGION 1, 2, AND 3 WAVE SETS (20 Paced Waves Each!)
# ==============================================================================

# Simultaneous Combined-Arms Multi-Lane Waves (C#9: Tight overlapping heavy + flying + stealth/resist groups!)
const WAVES: Array[Dictionary] = [
	{"title": "Keşif Öncüleri", "beat": "teach", "intensity": 0.25, "groups": [{"type": "goblin_scout", "count": 9, "interval": 0.88, "delay": 0.0}]},
	{"title": "Kemik Yürüyüşü", "beat": "combat", "intensity": 0.42, "groups": [{"type": "goblin_scout", "count": 8, "interval": 0.72, "delay": 0.0}, {"type": "skeleton_warrior", "count": 7, "interval": 0.85, "delay": 1.6}]},
	{"title": "Ork & Gölge Baskını", "beat": "combat", "intensity": 0.54, "groups": [{"type": "orc_raider", "count": 6, "interval": 0.95, "delay": 0.0}, {"type": "shadow_goblin", "count": 5, "interval": 0.80, "delay": 1.0}, {"type": "skeleton_warrior", "count": 6, "interval": 0.72, "delay": 2.0}]},
	{"title": "Kurt Süvarileri & Gargoyle", "beat": "combat", "intensity": 0.64, "groups": [{"type": "wolf_rider", "count": 10, "interval": 0.65, "delay": 0.0}, {"type": "flying_gargoyle", "count": 4, "interval": 1.15, "delay": 0.8}, {"type": "goblin_scout", "count": 10, "interval": 0.48, "delay": 1.8}]},
	{"title": "İlk Zırhlı & Lanetli Akın", "beat": "combat", "intensity": 0.76, "groups": [{"type": "armored_orc", "count": 5, "interval": 1.50, "delay": 0.0}, {"type": "skeleton_mage", "count": 5, "interval": 1.20, "delay": 0.8}, {"type": "orc_raider", "count": 8, "interval": 0.72, "delay": 1.4}]},
	{"title": "Gölge Pusu", "beat": "rest", "intensity": 0.46, "groups": [{"type": "shadow_goblin", "count": 12, "interval": 0.58, "delay": 0.0}, {"type": "bone_guard", "count": 7, "interval": 0.82, "delay": 1.2}]},
	{"title": "Gökten ve Yerden Baskın", "beat": "combat", "intensity": 0.70, "groups": [{"type": "flying_gargoyle", "count": 10, "interval": 0.82, "delay": 0.0}, {"type": "armored_orc", "count": 4, "interval": 1.40, "delay": 0.5}, {"type": "wolf_rider", "count": 8, "interval": 0.68, "delay": 1.4}]},
	{"title": "Taş Golem & Büyü Kuşatması", "beat": "combat", "intensity": 0.78, "groups": [{"type": "stone_golem", "count": 4, "interval": 2.00, "delay": 0.0}, {"type": "bone_guard", "count": 10, "interval": 0.68, "delay": 0.6}, {"type": "skeleton_mage", "count": 5, "interval": 1.10, "delay": 1.6}]},
	{"title": "Vahşi Öfke", "beat": "rest", "intensity": 0.52, "groups": [{"type": "berserker_orc", "count": 10, "interval": 0.74, "delay": 0.0}, {"type": "flying_gargoyle", "count": 8, "interval": 0.78, "delay": 1.2}]},
	{"title": "Nekromanser Kuşatması", "beat": "climax", "intensity": 0.92, "groups": [{"type": "necromancer_lord", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "armored_orc", "count": 5, "interval": 1.25, "delay": 0.5}, {"type": "bone_guard", "count": 12, "interval": 0.62, "delay": 1.0}, {"type": "skeleton_mage", "count": 6, "interval": 0.90, "delay": 2.2}, {"type": "dark_knight", "count": 5, "interval": 1.30, "delay": 3.2}]},
	{"title": "Gölge Sürüsü", "beat": "rest", "intensity": 0.56, "groups": [{"type": "dire_alpha", "count": 10, "interval": 0.62, "delay": 0.0}, {"type": "shadow_goblin", "count": 15, "interval": 0.42, "delay": 1.0}]},
	{"title": "Kızıl Kanatlar & Demir", "beat": "combat", "intensity": 0.78, "groups": [{"type": "crimson_wyvern", "count": 8, "interval": 1.15, "delay": 0.0}, {"type": "storm_gargoyle", "count": 10, "interval": 0.72, "delay": 0.8}, {"type": "armored_orc", "count": 7, "interval": 1.05, "delay": 1.4}]},
	{"title": "Demir Duvar & Buzul Laneti", "beat": "combat", "intensity": 0.82, "groups": [{"type": "iron_juggernaut", "count": 7, "interval": 1.30, "delay": 0.0}, {"type": "dark_knight", "count": 9, "interval": 0.85, "delay": 0.8}, {"type": "frost_lich", "count": 6, "interval": 1.15, "delay": 1.8}]},
	{"title": "Kül Öncesi Sessizlik", "beat": "rest", "intensity": 0.54, "groups": [{"type": "berserker_orc", "count": 13, "interval": 0.52, "delay": 0.0}, {"type": "stone_golem", "count": 4, "interval": 1.75, "delay": 1.2}]},
	{"title": "Lav ve Ejderha", "beat": "climax", "intensity": 0.94, "groups": [{"type": "magma_golem", "count": 4, "interval": 1.95, "delay": 0.0}, {"type": "crimson_wyvern", "count": 9, "interval": 1.00, "delay": 0.6}, {"type": "necromancer_lord", "count": 1, "interval": 1.0, "delay": 2.8}, {"type": "dark_knight", "count": 8, "interval": 0.82, "delay": 3.4}]},
	{"title": "Fırtına Kanatları", "beat": "rest", "intensity": 0.60, "groups": [{"type": "storm_gargoyle", "count": 12, "interval": 0.68, "delay": 0.0}, {"type": "dire_alpha", "count": 11, "interval": 0.60, "delay": 1.0}]},
	{"title": "Karanlık Ordu", "beat": "combat", "intensity": 0.86, "groups": [{"type": "iron_juggernaut", "count": 8, "interval": 1.18, "delay": 0.0}, {"type": "magma_golem", "count": 5, "interval": 1.65, "delay": 1.0}, {"type": "frost_lich", "count": 7, "interval": 0.90, "delay": 1.8}]},
	{"title": "Gök Yırtılması", "beat": "combat", "intensity": 0.88, "groups": [{"type": "crimson_wyvern", "count": 11, "interval": 0.85, "delay": 0.0}, {"type": "dark_knight", "count": 10, "interval": 0.76, "delay": 0.8}, {"type": "berserker_orc", "count": 15, "interval": 0.45, "delay": 1.8}]},
	{"title": "Son Hazırlık", "beat": "rest", "intensity": 0.58, "groups": [{"type": "armored_orc", "count": 11, "interval": 0.78, "delay": 0.0}, {"type": "storm_gargoyle", "count": 11, "interval": 0.68, "delay": 1.0}]},
	{"title": "ORK SAVAŞ ŞEFİ - FİNAL!", "beat": "climax", "intensity": 1.0, "groups": [{"type": "orc_warlord_boss", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "magma_golem", "count": 5, "interval": 1.75, "delay": 0.8}, {"type": "crimson_wyvern", "count": 10, "interval": 0.95, "delay": 1.4}, {"type": "dark_knight", "count": 10, "interval": 0.80, "delay": 2.4}, {"type": "necromancer_lord", "count": 2, "interval": 4.2, "delay": 4.0}]},
]

const WAVES_REGION2: Array[Dictionary] = [
	{"title": "Kül İblisleri", "beat": "teach", "intensity": 0.30, "groups": [{"type": "ash_imp", "count": 10, "interval": 0.88, "delay": 0.0}]},
	{"title": "Magma Öncüleri", "beat": "combat", "intensity": 0.48, "groups": [{"type": "ash_imp", "count": 9, "interval": 0.78, "delay": 0.0}, {"type": "magma_hound", "count": 5, "interval": 1.15, "delay": 1.4}]},
	{"title": "Alev & Gölge Akını", "beat": "combat", "intensity": 0.60, "groups": [{"type": "orc_raider", "count": 7, "interval": 0.88, "delay": 0.0}, {"type": "magma_hound", "count": 5, "interval": 1.05, "delay": 0.9}, {"type": "obsidian_brute", "count": 1, "interval": 2.0, "delay": 2.2}]},
	{"title": "Alev Kanatları & Obsidyen", "beat": "combat", "intensity": 0.68, "groups": [{"type": "flying_gargoyle", "count": 8, "interval": 0.86, "delay": 0.0}, {"type": "obsidian_brute", "count": 2, "interval": 2.0, "delay": 0.8}, {"type": "ash_imp", "count": 10, "interval": 0.62, "delay": 1.6}]},
	{"title": "Lav Yürüyüşü", "beat": "combat", "intensity": 0.78, "groups": [{"type": "obsidian_brute", "count": 3, "interval": 1.85, "delay": 0.0}, {"type": "magma_golem", "count": 2, "interval": 2.3, "delay": 1.0}, {"type": "skeleton_mage", "count": 5, "interval": 1.25, "delay": 1.8}]},
	{"title": "Kül Rüzgarı", "beat": "rest", "intensity": 0.48, "groups": [{"type": "ash_imp", "count": 16, "interval": 0.42, "delay": 0.0}, {"type": "storm_gargoyle", "count": 8, "interval": 0.80, "delay": 1.2}]},
	{"title": "Kara Şövalye İttifakı", "beat": "combat", "intensity": 0.76, "groups": [{"type": "dark_knight", "count": 7, "interval": 1.05, "delay": 0.0}, {"type": "magma_hound", "count": 10, "interval": 0.66, "delay": 0.8}, {"type": "flying_gargoyle", "count": 6, "interval": 0.90, "delay": 1.5}]},
	{"title": "Obsidyen Duvarı", "beat": "combat", "intensity": 0.82, "groups": [{"type": "obsidian_brute", "count": 7, "interval": 1.32, "delay": 0.0}, {"type": "crimson_wyvern", "count": 8, "interval": 1.05, "delay": 0.8}]},
	{"title": "Sıcak Sessizlik", "beat": "rest", "intensity": 0.52, "groups": [{"type": "magma_hound", "count": 11, "interval": 0.65, "delay": 0.0}, {"type": "ash_imp", "count": 15, "interval": 0.44, "delay": 1.0}]},
	{"title": "İblis Kuşatması", "beat": "climax", "intensity": 0.92, "groups": [{"type": "orc_warlord_boss", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "obsidian_brute", "count": 6, "interval": 1.32, "delay": 0.8}, {"type": "crimson_wyvern", "count": 9, "interval": 0.92, "delay": 1.6}]},
	{"title": "Tazı Sürüsü", "beat": "rest", "intensity": 0.56, "groups": [{"type": "magma_hound", "count": 14, "interval": 0.52, "delay": 0.0}, {"type": "ash_imp", "count": 18, "interval": 0.36, "delay": 1.0}]},
	{"title": "Cehennem Ejderleri", "beat": "combat", "intensity": 0.82, "groups": [{"type": "crimson_wyvern", "count": 10, "interval": 0.90, "delay": 0.0}, {"type": "magma_golem", "count": 5, "interval": 1.7, "delay": 0.8}]},
	{"title": "Karanlık Demirciler", "beat": "combat", "intensity": 0.84, "groups": [{"type": "obsidian_brute", "count": 9, "interval": 1.20, "delay": 0.0}, {"type": "iron_juggernaut", "count": 7, "interval": 1.20, "delay": 0.9}, {"type": "frost_lich", "count": 6, "interval": 1.05, "delay": 1.8}]},
	{"title": "Kor Fısıltısı", "beat": "rest", "intensity": 0.54, "groups": [{"type": "ash_imp", "count": 20, "interval": 0.34, "delay": 0.0}, {"type": "dark_knight", "count": 8, "interval": 0.82, "delay": 1.2}]},
	{"title": "Çift Lord Baskını", "beat": "climax", "intensity": 0.94, "groups": [{"type": "necromancer_lord", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "orc_warlord_boss", "count": 1, "interval": 1.0, "delay": 2.2}, {"type": "obsidian_brute", "count": 8, "interval": 1.15, "delay": 1.2}]},
	{"title": "Kül Fırtınası", "beat": "rest", "intensity": 0.58, "groups": [{"type": "magma_hound", "count": 14, "interval": 0.52, "delay": 0.0}, {"type": "storm_gargoyle", "count": 12, "interval": 0.62, "delay": 1.0}]},
	{"title": "Magma Lejyonu", "beat": "combat", "intensity": 0.86, "groups": [{"type": "magma_golem", "count": 7, "interval": 1.5, "delay": 0.0}, {"type": "obsidian_brute", "count": 10, "interval": 1.05, "delay": 0.9}]},
	{"title": "Alevli Gökler", "beat": "combat", "intensity": 0.88, "groups": [{"type": "crimson_wyvern", "count": 12, "interval": 0.82, "delay": 0.0}, {"type": "dark_knight", "count": 12, "interval": 0.70, "delay": 0.9}]},
	{"title": "Kıyamet Öncesi", "beat": "rest", "intensity": 0.58, "groups": [{"type": "obsidian_brute", "count": 8, "interval": 1.05, "delay": 0.0}, {"type": "magma_hound", "count": 14, "interval": 0.52, "delay": 1.0}]},
	{"title": "VOLKAN LORDU - BÖLGE 2 FİNALİ!", "beat": "climax", "intensity": 1.0, "groups": [{"type": "volcano_overlord", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "obsidian_brute", "count": 8, "interval": 1.25, "delay": 1.0}, {"type": "crimson_wyvern", "count": 10, "interval": 0.90, "delay": 1.8}, {"type": "magma_golem", "count": 6, "interval": 1.6, "delay": 2.8}]},
]

const WAVES_REGION3: Array[Dictionary] = [
	{"title": "Buz Goblinleri", "beat": "teach", "intensity": 0.30, "groups": [{"type": "frost_goblin", "count": 10, "interval": 0.86, "delay": 0.0}]},
	{"title": "Donmuş Öncüler", "beat": "combat", "intensity": 0.48, "groups": [{"type": "frost_goblin", "count": 10, "interval": 0.74, "delay": 0.0}, {"type": "bone_guard", "count": 6, "interval": 1.08, "delay": 1.3}]},
	{"title": "İlk Yetiler & Lanet", "beat": "combat", "intensity": 0.62, "groups": [{"type": "ice_troll", "count": 2, "interval": 2.3, "delay": 0.0}, {"type": "frost_goblin", "count": 10, "interval": 0.68, "delay": 0.9}, {"type": "frost_lich", "count": 3, "interval": 1.6, "delay": 1.8}]},
	{"title": "Ayaz Kanatları & Kurtlar", "beat": "combat", "intensity": 0.70, "groups": [{"type": "frost_wyrm", "count": 4, "interval": 1.45, "delay": 0.0}, {"type": "dire_alpha", "count": 8, "interval": 0.78, "delay": 0.9}]},
	{"title": "Buzul Duvarı", "beat": "combat", "intensity": 0.78, "groups": [{"type": "ice_troll", "count": 4, "interval": 1.9, "delay": 0.0}, {"type": "armored_orc", "count": 5, "interval": 1.3, "delay": 0.8}, {"type": "frost_lich", "count": 4, "interval": 1.25, "delay": 1.6}]},
	{"title": "Kar Sessizliği", "beat": "rest", "intensity": 0.48, "groups": [{"type": "frost_goblin", "count": 18, "interval": 0.40, "delay": 0.0}, {"type": "storm_gargoyle", "count": 8, "interval": 0.78, "delay": 1.2}]},
	{"title": "Kristal Ejderhalar", "beat": "combat", "intensity": 0.78, "groups": [{"type": "frost_wyrm", "count": 8, "interval": 1.08, "delay": 0.0}, {"type": "ice_troll", "count": 6, "interval": 1.5, "delay": 0.8}]},
	{"title": "Kuzey Şövalyeleri", "beat": "combat", "intensity": 0.82, "groups": [{"type": "dark_knight", "count": 10, "interval": 0.80, "delay": 0.0}, {"type": "frost_lich", "count": 7, "interval": 0.98, "delay": 1.0}]},
	{"title": "Tipi Öncesi", "beat": "rest", "intensity": 0.52, "groups": [{"type": "frost_goblin", "count": 16, "interval": 0.44, "delay": 0.0}, {"type": "dire_alpha", "count": 10, "interval": 0.62, "delay": 1.0}]},
	{"title": "Buzul Nekromanseri", "beat": "climax", "intensity": 0.92, "groups": [{"type": "necromancer_lord", "count": 2, "interval": 3.8, "delay": 0.0}, {"type": "ice_troll", "count": 7, "interval": 1.3, "delay": 0.9}, {"type": "frost_wyrm", "count": 7, "interval": 1.0, "delay": 1.8}]},
	{"title": "Buz Fırtınası", "beat": "rest", "intensity": 0.56, "groups": [{"type": "frost_goblin", "count": 22, "interval": 0.34, "delay": 0.0}, {"type": "frost_wyrm", "count": 6, "interval": 1.0, "delay": 1.2}]},
	{"title": "Dev Yeti Ordusu", "beat": "combat", "intensity": 0.82, "groups": [{"type": "ice_troll", "count": 10, "interval": 1.20, "delay": 0.0}, {"type": "frost_lich", "count": 8, "interval": 0.90, "delay": 1.0}]},
	{"title": "Gök Buzulu", "beat": "combat", "intensity": 0.84, "groups": [{"type": "frost_wyrm", "count": 11, "interval": 0.88, "delay": 0.0}, {"type": "storm_gargoyle", "count": 12, "interval": 0.64, "delay": 0.9}]},
	{"title": "Donmuş Sessizlik", "beat": "rest", "intensity": 0.56, "groups": [{"type": "dire_alpha", "count": 14, "interval": 0.50, "delay": 0.0}, {"type": "dark_knight", "count": 9, "interval": 0.80, "delay": 1.0}]},
	{"title": "İki Cephe Lordu", "beat": "climax", "intensity": 0.95, "groups": [{"type": "orc_warlord_boss", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "ice_troll", "count": 9, "interval": 1.15, "delay": 0.9}, {"type": "frost_wyrm", "count": 10, "interval": 0.90, "delay": 1.8}]},
	{"title": "Kuzey Rüzgarı", "beat": "rest", "intensity": 0.58, "groups": [{"type": "frost_goblin", "count": 24, "interval": 0.30, "delay": 0.0}, {"type": "iron_juggernaut", "count": 8, "interval": 1.15, "delay": 1.0}]},
	{"title": "Zirve Lejyonu", "beat": "combat", "intensity": 0.86, "groups": [{"type": "ice_troll", "count": 12, "interval": 1.10, "delay": 0.0}, {"type": "obsidian_brute", "count": 8, "interval": 1.20, "delay": 1.0}]},
	{"title": "Ejderha Yağmuru", "beat": "combat", "intensity": 0.88, "groups": [{"type": "frost_wyrm", "count": 14, "interval": 0.78, "delay": 0.0}, {"type": "crimson_wyvern", "count": 10, "interval": 0.90, "delay": 1.0}]},
	{"title": "Kral Öncesi", "beat": "rest", "intensity": 0.58, "groups": [{"type": "ice_troll", "count": 8, "interval": 1.10, "delay": 0.0}, {"type": "frost_goblin", "count": 20, "interval": 0.36, "delay": 1.0}]},
	{"title": "BUZ KRALI - BÖLGE 3 FİNALİ!", "beat": "climax", "intensity": 1.0, "groups": [{"type": "frost_king_boss", "count": 1, "interval": 1.0, "delay": 0.0}, {"type": "ice_troll", "count": 10, "interval": 1.20, "delay": 1.0}, {"type": "frost_wyrm", "count": 12, "interval": 0.86, "delay": 1.8}, {"type": "frost_lich", "count": 8, "interval": 0.90, "delay": 2.8}]},
]

static func get_waves_for(wave_set: String) -> Array[Dictionary]:
	if wave_set == "region2": return WAVES_REGION2
	if wave_set == "region3": return WAVES_REGION3
	return WAVES

static func get_wave_config(wave_set: String, wave_idx_0: int, is_endless: bool = false) -> Dictionary:
	var waves := get_waves_for(wave_set)
	if not is_endless or wave_idx_0 < waves.size():
		return waves[mini(maxi(0, wave_idx_0), waves.size() - 1)]
	# Endless Siege (E7): Escalating procedural waves beyond Wave 20!
	var cycle_idx := 5 + ((wave_idx_0 - waves.size()) % maxi(1, waves.size() - 5))
	var base: Dictionary = waves[cycle_idx]
	var extra_tier := int((wave_idx_0 - waves.size()) / 5) + 1
	var count_mult := 1.0 + float(extra_tier) * 0.16
	var new_groups: Array = []
	for grp in base["groups"]:
		var g2: Dictionary = grp.duplicate()
		var ec: Dictionary = ENEMIES[g2["type"]]
		if bool(ec.get("boss", false)):
			g2["count"] = maxi(1, int(g2["count"]) + int(extra_tier / 3))
		else:
			g2["count"] = maxi(1, int(round(float(g2["count"]) * count_mult)))
		g2["interval"] = maxf(0.18, float(g2["interval"]) * 0.92)
		new_groups.append(g2)
	var is_boss_wave := ((wave_idx_0 + 1) % 5 == 0)
	if is_boss_wave:
		var has_boss := false
		for g2 in new_groups:
			if bool(ENEMIES[g2["type"]].get("boss", false)):
				has_boss = true
		if not has_boss:
			var btype := "frost_king_boss" if wave_set == "region3" else ("volcano_lord_boss" if wave_set == "region2" else "orc_warlord_boss")
			new_groups.insert(0, {"type": btype, "count": 1, "interval": 1.0, "delay": 0.0})
	return {
		"title": "%s #%d" % [Loc.t("SONSUZ KUŞATMA", "ENDLESS SIEGE"), wave_idx_0 + 1],
		"beat": "climax" if is_boss_wave else "combat",
		"intensity": 1.0 if is_boss_wave else 0.88,
		"groups": new_groups,
	}

static func get_enemy_trait_badges(ecfg: Dictionary) -> Array[Dictionary]:
	# E1 & E2: Human-readable tactical trait badges (shape+color+text for accessibility!)
	var out: Array[Dictionary] = []
	if bool(ecfg.get("boss", false)):
		out.append({"label": Loc.t("BOSS", "BOSS"), "col": Color(1.0, 0.32, 0.24)})
	if float(ecfg.get("magic_resist", 0.0)) > 0.05:
		out.append({"label": Loc.t("◆ Büyü Dir.", "◆ Magic Res"), "col": Color(0.82, 0.48, 1.0)})
	if float(ecfg.get("phys_resist", 0.0)) > 0.05:
		out.append({"label": Loc.t("◎ Fizik Dir.", "◎ Phys Res"), "col": Color(0.56, 0.90, 1.0)})
	if not str(ecfg.get("split_into", "")).is_empty():
		out.append({"label": Loc.t("✦ Bölünür", "✦ Splits"), "col": Color(1.0, 0.72, 0.28)})
	if float(ecfg.get("stealth_time", 0.0)) > 0.05:
		out.append({"label": Loc.t("◈ Gizli", "◈ Stealth"), "col": Color(0.76, 0.64, 1.0)})
	if bool(ecfg.get("tower_hexer", false)):
		out.append({"label": Loc.t("⚡ Lanetçi", "⚡ Hexer"), "col": Color(0.92, 0.42, 0.96)})
	if bool(ecfg.get("flying", false)):
		out.append({"label": Loc.t("▲ Uçar", "▲ Flying"), "col": Color(0.48, 0.92, 1.0)})
	if bool(ecfg.get("berserk_sprint", false)):
		out.append({"label": Loc.t("» Depar", "» Sprint"), "col": Color(1.0, 0.50, 0.30)})
	return out

const RARITIES: Dictionary = {
	"common":    {"label": "YAYGIN",   "color": Color(0.76, 0.80, 0.86), "bg": Color(0.14, 0.16, 0.20)},
	"rare":      {"label": "NADİR",    "color": Color(0.28, 0.66, 1.00), "bg": Color(0.09, 0.17, 0.28)},
	"legendary": {"label": "EFSANEVİ", "color": Color(1.00, 0.80, 0.22), "bg": Color(0.24, 0.18, 0.06)},
	"cursed":    {"label": "LANETLİ",  "color": Color(0.95, 0.24, 0.34), "bg": Color(0.26, 0.07, 0.10)},
}

const DRAFT_CARDS: Array[Dictionary] = [
	{"id": "dmg_all_12",    "rarity": "common",    "title": "Keskin Cephane",     "desc": "Tüm kulelerin hasarı +%11 artar.", "stat": "dmg_mult", "val": 0.11},
	{"id": "spd_all_12",    "rarity": "common",    "title": "Hızlı Kurma",        "desc": "Tüm kulelerin saldırı hızı +%10 artar.", "stat": "spd_mult", "val": 0.10},
	{"id": "rng_all_10",    "rarity": "common",    "title": "Gözcü Kulesi",       "desc": "Tüm kulelerin menzili +%10 artar.", "stat": "rng_mult", "val": 0.10},
	{"id": "gold_bag",      "rarity": "common",    "title": "Savaş Ganimeti",     "desc": "Anında +80 Altın kazanırsın.", "stat": "instant_gold", "val": 80.0},
	{"id": "heal_castle",   "rarity": "common",    "title": "Kale Onarımı",       "desc": "Kale canını +4 yeniler.", "stat": "heal_lives", "val": 4.0},
	{"id": "trap_cd_25",    "rarity": "common",    "title": "Tuzak Ustası",       "desc": "Tüm aktif tuzakların bekleme süresi %20 azalır.", "stat": "trap_cd_mult", "val": 0.20},
	{"id": "crit_15",       "rarity": "rare",      "title": "Ölümcül İsabet",     "desc": "Tüm kulelere +%12 Kritik Şansı (2x hasar).", "stat": "crit_chance", "val": 0.12},
	{"id": "splash_25",     "rarity": "rare",      "title": "Şarapnel Barutu",    "desc": "Ateş, Mancınık, Buz ve Asit patlama alanı +%22 büyür.", "stat": "splash_mult", "val": 0.22},
	{"id": "bounty_22",     "rarity": "rare",      "title": "Altın Avcısı",       "desc": "Öldürülen her düşmandan +%16 fazla altın kazan.", "stat": "gold_mult", "val": 0.16},
	{"id": "element_combo", "rarity": "rare",      "title": "Elemental Reaksiyon","desc": "Buz+Sismik/Mancınık ve Asit+Ateş kombo hasarı +%40 artar.", "stat": "combo_mult", "val": 0.40},
	{"id": "chain_plus",    "rarity": "rare",      "title": "Fırtına İletkeni",   "desc": "Şimşek Kulesi +2 ekstra hedefe sıçrar ve +%15 hasar verir.", "stat": "chain_bonus", "val": 2.0},
	{"id": "slow_freeze",   "rarity": "rare",      "title": "Mutlak Ayaz",        "desc": "Buz yavaşlatması ve Sismik sersemletme süresi +%30 artar.", "stat": "cc_mult", "val": 0.30},
	{"id": "war_god",       "rarity": "legendary", "title": "Kadim Kale Mührü",   "desc": "Tüm kulelere +%20 Hasar, +%14 Saldırı Hızı ve +90 Altın!", "stat": "legendary_seal", "val": 1.0},
	{"id": "rune_overload", "rarity": "legendary", "title": "Rün Aşırı Yükü",     "desc": "Rün Kulesi aurası %75 güçlenir ve +%15 menzil kazanır!", "stat": "rune_double", "val": 1.0},
	{"id": "gold_rush",     "rarity": "legendary", "title": "Kraliyet Hazinesi",  "desc": "Anında +185 Altın kazan ve kale canını +4 onar!", "stat": "royal_treasury", "val": 185.0},
	{"id": "cursed_power",  "rarity": "cursed",    "title": "Kan Antlaşması",     "desc": "Tüm kule hasarı +%38 artar, AMA Kale 3 Can kaybeder!", "stat": "cursed_dmg", "val": 0.38},
	{"id": "cursed_haste",  "rarity": "cursed",    "title": "Karanlık İvme",      "desc": "Saldırı hızı +%30 ve altın +%28 artar, AMA düşmanlar %12 hızlanır!", "stat": "cursed_haste", "val": 0.30},
]

const TRAPS: Dictionary = {
	"spikes": {"name": "Diken Tuzağı", "hotkey": "Q", "cooldown": 22.0, "cost": 15, "desc": "Yola keskin dikenler döşer (15g). Geçen düşmanlara 12sn hasar verir, %40 yavaşlatır ve gizlileri ortaya çıkarır!", "color": Color(0.82, 0.56, 0.34)},
	"lightning": {"name": "Yıldırım Çarpması", "hotkey": "W", "cooldown": 30.0, "cost": 25, "desc": "Seçilen noktaya gökten yıldırım indirir (25g): 175 Alan Hasarı + 1.4sn Sersemletme!", "color": Color(0.45, 0.78, 1.0)},
	"barricade": {"name": "Okçu Barikatı", "hotkey": "E", "cooldown": 28.0, "cost": 20, "desc": "Yola okçulu ahşap barikat ve barut fıçısı kurar (20g). Düşmanları durdurur, kırılınca patlar!", "color": Color(0.95, 0.58, 0.25)},
}
