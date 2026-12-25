class_name Data
## Fixed game tables and helpers, copied from the HTML version (concept/drill.html).

const VER := "2.8.0"
const NEWS := ["Bosses can beat you: 45 seconds each", "Deeper bosses are tougher; your levels hit them harder", "Every loss makes you stronger against that boss"]
const W := 300.0
const H := 640.0
const CS := 9.0
const C := 34

# the creatures at every 500 m: one letter a pixel, "." is clear
const BOSS_PIX := 4.0
const CRAB := [
	"..cc...........cc..",
	".cwcc.........ccwc.",
	".cc.c...ccc...c.cc.",
	"..cc...cwwwc...cc..",
	"...dd.ddddddd.dd...",
	"....ddppppppppdd...",
	"...dpppp...ppppd...",
	"..dpppp.....ppppd..",
	"..dppppp...pppppd..",
	"...ddpppppppppdd...",
	"..dd.ddddddddd.dd..",
	".dd..d.......d..dd.",
]
const WORM := [
	".....ddddddd.....",
	"...ddoooooooodd..",
	"..dooyooooooyood.",
	".dooywoooooooyood",
	".doooo.....ooooOd",
	".dooo.......oooOd",
	".dooo.......oooOd",
	".doooo.....ooooOd",
	".dOooooooooooooOd",
	"..dOOoooooooOOOd.",
	"...ddOOOOOOOOdd..",
	".....dttdttdd....",
]
const EYE := [
	".....ggggggg.....",
	"...ggssssssssgg..",
	"..gssswwwwwsssg..",
	".gsswwwwwwwwwssg.",
	"gsswwwiiiiiwwwssg",
	"gswwwii...iiwwwsg",
	"gswwwii...iiwwwsg",
	"gsswwwiiiiiwwwssg",
	".gsswwwwwwwwwssg.",
	"..gssswwwwwsssg..",
	"...ggssssssssgg..",
	".....ggggggg.....",
]
const BOSS_ART := [CRAB, WORM, EYE]

const OX := -3.0

## power-ups: name, what it says on use, colour, 9x9 icon ("." is clear)
const POWERS := [
	["Frenzy", "All damage x2", Color("ff6a4d"), ["....##...", "...##....", "..##.....", ".#####...", "...##....", "..##.....", "..#......", ".#.......", "........."]],
	["Drone swarm", "4 extra drones", Color("9fd04f"), [".........", "##.....##", ".#.....#.", "..#####..", "..#.#.#..", "..#####..", "...#.#...", ".........", "........."]],
	["Big bang", "Blows a hole where you aim", Color("ffb84d"), ["....#....", ".#..#..#.", "..#.#.#..", "...###...", "####.####", "...###...", "..#.#.#..", ".#..#..#.", "....#...."]],
	["Time stop", "Boss clock frozen", Color("8ff5ff"), [".#######.", "..#...#..", "..#...#..", "...###...", "....#....", "...#.#...", "..#.#.#..", "..#####..", ".#######."]],
]

const LAYERS := [["Rust shelf", 10.0], ["Cobalt deep", 222.0], ["Moss vault", 165.0], ["Rose quartz", 322.0], ["Amber root", 34.0]]
const LAY := 100

const GUNS := [
	{"n": "Laser", "b": 9.0, "cost": 150.0, "c": Color("ffb057")},
	{"n": "Arc", "b": 7.0, "cost": 105.0, "c": Color("8ff5ff")},
	{"n": "Mortar", "b": 13.0, "cost": 125.0, "c": Color("ff7a55")},
	{"n": "Drones", "b": 13.0, "cost": 85.0, "c": Color("c9f27b")},
]
## damage balance: lance, arc, mortar, drones, explosions, falling rock
const BAL := [1.11, 2.06, 1.55, 4.4, 3.9, 8.5]
const HS := [1, 2, 4, 5, 7, 9]

## skills: m = most levels (999999 = no top), c = cost rule, up = any one of these opens it
const TREE := {
	"root": {"m": 1, "up": [], "c": "0"},
	"b1": {"m": 10, "up": ["root"], "c": "T1"}, "s1": {"m": 10, "up": ["root"], "c": "T1"},
	"h1": {"m": 10, "up": ["root"], "c": "T1"}, "a1": {"m": 10, "up": ["root"], "c": "T1"},
	"b2": {"m": 10, "up": ["b1"], "c": "T2"}, "s2": {"m": 10, "up": ["s1"], "c": "T2"},
	"h2": {"m": 10, "up": ["h1", "s1"], "c": "T2"}, "a2": {"m": 10, "up": ["a1"], "c": "T1"},
	"b3": {"m": 5, "up": ["b2", "s2"], "c": "T3"}, "s3": {"m": 5, "up": ["s2"], "c": "T3"},
	"h3": {"m": 5, "up": ["h2"], "c": "T3"}, "a3": {"m": 5, "up": ["a2", "h2"], "c": "T3"},
	"b4": {"m": 1, "up": ["b3"], "c": "8"}, "s4": {"m": 1, "up": ["s3"], "c": "8"},
	"h4": {"m": 1, "up": ["h3"], "c": "8"}, "a4": {"m": 1, "up": ["a3"], "c": "8"},
	"b5": {"m": 5, "up": ["b4"], "c": "T3"}, "s5": {"m": 5, "up": ["s4"], "c": "T3"},
	"h5": {"m": 5, "up": ["h4"], "c": "T3"}, "a5": {"m": 5, "up": ["a4"], "c": "T3"},
	"deep": {"m": 999999, "up": ["b4", "s4", "h4", "a4"], "c": "deep"},
}

## auto play priority: name, weapon weights, favourite perks
const PRIOS := {
	"balanced": ["Balanced", [1, 1, 1, 1], []], "beams": ["Beams", [3, 1, 1, 1], ["twin", "deep"]],
	"arcs": ["Lightning", [1, 3, 1, 1], ["fork", "storm", "over"]], "blasts": ["Blasts", [1, 1, 3, 1], ["shell", "big", "vol"]],
	"ore": ["Gold", [1, 1, 1, 3], ["gold", "drone"]],
}
const DPS := ["twin", "big", "shell", "drone", "grind", "fork", "storm"]
const RAR := [["Common", Color("b9d3c4")], ["Rare", Color("6fc3ff")], ["Epic", Color("ffb84d")]]

## perks: key, name, most copies, rarity
const DECK := [
	["twin", "Twin laser", 3, 1], ["deep", "Long tip", 3, 0], ["fork", "Forked arc", 4, 0], ["storm", "Storm tap", 1, 2],
	["shell", "Cluster shells", 3, 1], ["big", "Heavy shells", 3, 0], ["drone", "Extra drone", 5, 1], ["vol", "Volatile rock", 3, 2],
	["gold", "Golden touch", 5, 0], ["grind", "Wide beam", 3, 0], ["over", "Long overdrive", 3, 0],
]
## offered only when every perk above is maxed; no limit
const REPEAT := [["power", "Overcharge", 9999, 0], ["riches", "Rich veins", 9999, 0], ["cache", "Bolt cache", 9999, 0]]

const PIECES := 5  # per gear slot
const SLOT_COLOURS := [
	["c4bbaa", "ff7a5a", "9fc7ff", "ffd35c", "ff8fb0"], ["e0784e", "7d9cf0", "f0a04b", "8fc46a", "ff6b6b"],
	["ffb84d", "8ff5ff", "c9a2ff", "9be8a0", "c8f07a"], ["c4bbaa", "ff9a7a", "ffd35c", "b98aff", "7fe0c8"],
]

static func fmt(n: float) -> String:
	if not n >= 1e4:
		var s := str(int(floor(n)))
		if s.length() > 3:
			s = s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
		return s
	if is_inf(n):
		return "∞"
	var u := 1
	n /= 1e3
	while snappedf(n, 0.1) >= 1e3:
		n /= 1e3
		u += 1
	var unit := ""
	if u < 5:
		unit = " KMBT"[u]
	else:
		unit = char(65 + int((u - 5) / 26)) + char(65 + (u - 5) % 26)
	var t := ""
	if u < 2 or n >= 99.995:
		t = "%.1f" % n
	else:
		t = "%.2f" % n
	return t + unit

static func perk_text(k: String, l: int, sim) -> String:
	match k:
		"twin": return "Lasers: %d → %d" % [sim.lances(l), sim.lances(l + 1)]
		"deep": return "Beam reach: +%d → +%d cells" % [l * 5, l * 5 + 5]
		"fork": return "Lightning branches: %d → %d" % [l + sim.pc(2, 2), l + sim.pc(2, 2) + 1]
		"storm": return "Lightning on every tap, and it strikes 50% more often"
		"shell": return "Mortar shells: %d → %d" % [3 + l * 2, 5 + l * 2]
		"big": return "Mortar: blast and damage +%d%% → +%d%%" % [l * 20, l * 20 + 20]
		"drone": return "Drones: %d → %d" % [2 + l + sim.bay(), 3 + l + sim.bay()]
		"vol": return "Chance broken rock explodes: %.1f%% → %.1f%%" % [l * 1.2, l * 1.2 + 1.2]
		"gold": return "Gold nugget value: +%d%% → +%d%%" % [roundi((pow(1.6, l) - 1) * 100), roundi((pow(1.6, l + 1) - 1) * 100)]
		"grind": return "Beam width: +%d%% → +%d%%" % [l * 30, l * 30 + 30]
		"power": return "All damage: +%d%% → +%d%%" % [l * 3, l * 3 + 3]
		"riches": return "Gold earned: +%d%% → +%d%%" % [l * 5, l * 5 + 5]
		"cache": return "+%d bolts now" % sim.cache_bolts()
		"over": return "Overdrive: %d s → %d s" % [7 + 3 * (l + sim.pc(2, 3)), 10 + 3 * (l + sim.pc(2, 3))]
	return ""
