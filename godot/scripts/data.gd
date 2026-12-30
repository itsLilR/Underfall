class_name Data
## Fixed game tables and helpers, copied from the HTML version (concept/drill.html).

const VER := "2.35"
const NEWS := ["Auto pick gives you the same time to read at every speed", "Overdrive is kept when you close the game", "Closing the game during a warp no longer leaves a boss behind", "A dot on Gear reminds you to pick your Set memory"]
const W := 300.0
const H := 640.0
const CS := 9.0
const C := 34

# the creatures at every 500 m: one letter a pixel, "." is clear
const BOSS_PIX := 4.0
const CRAB := [
	"..rrr.................rrr..",
	".rr..r...............r..rr.",
	"rr..r.................r..rr",
	"rrr.rr...ww.....ww...rr.rrr",
	"rrrrrr...wk.....kw...rrrrrr",
	".rRRRr....r.....r....rRRRr.",
	"..RRR.....r.....r.....RRR..",
	"...RR..rrrrrrrrrrrrr..RR...",
	"....RRrrlllllllllllrrRR....",
	".....rrlllllllllllllrr.....",
	"...RRrrrrrrrrrrrrrrrrrRR...",
	"..R..rrrrrrrrrrrrrrrrr..R..",
	".R..R.RRRRRRRRRRRRRRR.R..R.",
	"R..R..R...R.....R...R..R..R",
	"..R..R...R.......R...R..R..",
]
const WYRM := [
	"....hh........................",
	".....hh........f..............",
	"....gggg......fff.............",
	"..gggggggg...ggggg............",
	".ggkygggggg.ggggggg......f....",
	"ggggggggggggggggggggg...fff...",
	"gtgtgtgggggggGGGggggg..ggggg..",
	"........ggggGG..GGgggggggggg..",
	"........gggGG....GGggggggggg..",
	"gtgtgtggggG.......GGGGGG.Gggg.",
	".ggggggggG.........GGGG...Ggg.",
	"..GGGGGGG..................Gg.",
	"...........................G..",
]
const TITAN := [
	".........sssssss.........",
	"........sSSSSSSSs........",
	"........sSooSooSs........",
	"...ssss.sSSSSSSSs.ssss...",
	".ssSSSSsssSSSSSsssSSSSss.",
	"sSSSSSSsSSSSSSSSSsSSSSSSs",
	"sSSS.SSsSSSSSSSSSsSS.SSSs",
	"sSS...sSSSSSSSSSSSs...SSs",
	"sSS...sSSSSSSSSSSSs...SSs",
	"sSSs...sSSSSSSSSSs...sSSs",
	"SSSSs..sSSsssssSSs..sSSSS",
	"SSSSS..sSSs...sSSs..SSSSS",
	".SSS...sSSs...sSSs...SSS.",
	"......sSSSs...sSSSs......",
]
const MOTH := [
	"........p.........p........",
	".........p.......p.........",
	"pppp......p.....p......pppp",
	"pPPPpp.....p.m.p.....ppPPPp",
	"pPyyPPpp...mmmmm...ppPPyyPp",
	"pPyyPPPPpp.mkmkm.ppPPPPyyPp",
	".pPPPPPPPPpmmmmmpPPPPPPPPp.",
	"..pPPPPPPPPpmmmpPPPPPPPPp..",
	"...pppPPPPPpmmmpPPPPPppp...",
	"....pPPPPpp.mmm.ppPPPPp....",
	"...pPPyPPp..mmm..pPPyPPp...",
	"...pPPPPp...mmm...pPPPPp...",
	"....pppp.....m.....pppp....",
]
const JELLY := [
	".......ccccccc.......",
	".....ccCCCCCCCcc.....",
	"...ccCCCCCCCCCCCcc...",
	"..cCCwwCCCCCCCwwCCc..",
	".cCCwwCCCCCCCCCwwCCc.",
	".cCCCCCCCCCCCCCCCCCc.",
	"cCCCCCCCCCCCCCCCCCCCc",
	"cCCCkkCCCCCCCCCkkCCCc",
	"ccccccccccccccccccccc",
	".c..c..c..c..c..c..c.",
	".c..c..c..c..c..c..c.",
	"..c..c..c...c..c..c..",
	"..c..c..c...c..c..c..",
	".c..c..c.....c..c..c.",
	".c.....c.....c.....c.",
]
# the sixth: a gold sentinel with a floating plate each side, a seal set in each
const WARDEN := [
	"..........a..a..a..........",
	"..........aa.a.aa..........",
	"..........aaaaaaa..........",
	"........AAaaaaaaaAA........",
	".......AaaaaaaaaaaaA.......",
	".ttt..AaaaAeeeeeAaaaA..ttt.",
	"ttttt.AaaAeeekeeeAaaA.ttttt",
	"ttTtt.AaaAeekkkeeAaaA.ttTtt",
	"tTsTt.AaaAeeekeeeAaaA.tTsTt",
	"ttTtt.AaaaAeeeeeAaaaA.ttTtt",
	"ttttt..AaaaaaaaaaaaA..ttttt",
	".ttt....AAaaaaaaaAA....ttt.",
	"..........AAaaaAA..........",
	"...........A.a.A...........",
	".............a.............",
]
## one every 500 m, in this order, then round again. "core" lists the blocks of the weak spot
const BOSSES := [
	{"name": "Shellback", "move": "Scuttles and dashes from side to side", "art": CRAB,
		"ink": {"r": Color("e8553d"), "R": Color("9c2f2a"), "l": Color("ff8f66"), "w": Color("ffffff"), "k": Color("14101a")},
		"core": [Vector2i(11, 7), Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7), Vector2i(15, 7), Vector2i(12, 8), Vector2i(13, 8), Vector2i(14, 8)], "glow": Color("ff4fd8")},
	{"name": "Fang wyrm", "move": "Snakes through the cave in a wide wave", "art": WYRM,
		"ink": {"g": Color("4fbf5a"), "G": Color("24763b"), "h": Color("f1e3b0"), "f": Color("b8f06a"), "k": Color("14101a"), "y": Color("ffe14a"), "t": Color("fff6dc")},
		"core": [Vector2i(14, 3), Vector2i(15, 3), Vector2i(16, 3), Vector2i(14, 4), Vector2i(15, 4), Vector2i(16, 4)], "glow": Color("ff8a3d")},
	{"name": "Stone titan", "move": "Takes slow, stomping steps", "art": TITAN,
		"ink": {"s": Color("a5a1b4"), "S": Color("6a6678"), "o": Color("ff9a2e")},
		"core": [Vector2i(11, 0), Vector2i(12, 0), Vector2i(13, 0), Vector2i(11, 1), Vector2i(12, 1), Vector2i(13, 1)], "glow": Color("ffb03a")},
	{"name": "Gloom moth", "move": "Flutters, then darts somewhere else", "art": MOTH,
		"ink": {"p": Color("8a4fd6"), "P": Color("b98cff"), "y": Color("ffd166"), "m": Color("6b4a86"), "k": Color("ffffff")},
		"core": [Vector2i(13, 3), Vector2i(12, 4), Vector2i(13, 4), Vector2i(14, 4)], "glow": Color("ffd166")},
	{"name": "Abyss jelly", "move": "Pulses up, then sinks slowly", "art": JELLY,
		"ink": {"c": Color("3fb8e8"), "C": Color("8fe9ff"), "w": Color("ffffff"), "k": Color("14101a")},
		"core": [Vector2i(9, 0), Vector2i(10, 0), Vector2i(11, 0), Vector2i(8, 1), Vector2i(9, 1), Vector2i(10, 1), Vector2i(11, 1), Vector2i(12, 1)], "glow": Color("ff5ab4")},
	{"name": "Vault warden", "move": "Drifts in a figure of eight and raises a shield", "art": WARDEN,
		"ink": {"a": Color("e8b84a"), "A": Color("8a6420"), "e": Color("f4fbff"), "k": Color("14101a"), "t": Color("2f9c96"), "T": Color("63d6c8"), "s": Color("c9fff4")},
		"core": [Vector2i(13, 6), Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7), Vector2i(13, 8)], "glow": Color("ff5a5a"),
		"seals": [Vector2i(2, 8), Vector2i(24, 8)], "seal_glow": Color("5affd0")},
]
const WARDEN_KIND := 5  # its place in BOSSES: every sixth boss, so every 3,000 m

## a creature as a picture, one pixel a block, for the boss log; "flat" paints it as a shadow
static func boss_image(k: int, flat = null) -> Image:
	var z: Dictionary = BOSSES[k]
	var art: Array = z.art
	var img := Image.create(art[0].length(), art.size(), false, Image.FORMAT_RGBA8)
	for y in art.size():
		for x in art[y].length():
			var ink = z.ink.get(art[y][x])
			if ink != null:
				img.set_pixel(x, y, ink if flat == null else flat)
	if flat == null:
		for c in z.core:
			img.set_pixel(c.x, c.y, z.glow)
	return img

const OX := -3.0

## power-ups: name, what it says on use, colour, 9x9 icon ("." is clear)
const POWERS := [
	["Frenzy", "All damage x2.5", Color("ff6a4d"), ["....##...", "...##....", "..##.....", ".#####...", "...##....", "..##.....", "..#......", ".#.......", "........."]],
	["Drone swarm", "4 extra drones", Color("9fd04f"), [".........", "##.....##", ".#.....#.", "..#####..", "..#.#.#..", "..#####..", "...#.#...", ".........", "........."]],
	["Big bang", "Blasts a big round crater", Color("ffb84d"), ["....#....", ".#..#..#.", "..#.#.#..", "...###...", "####.####", "...###...", "..#.#.#..", ".#..#..#.", "....#...."]],
	["Time stop", "Boss clock frozen", Color("8ff5ff"), [".#######.", "..#...#..", "..#...#..", "...###...", "....#....", "...#.#...", "..#.#.#..", "..#####..", ".#######."]],
]

# name, colour, and what the layer is good for
const LAYERS := [["Rust shelf", 10.0, ""], ["Cobalt deep", 222.0, "more blue cells"], ["Moss vault", 165.0, "more gold"], ["Rose quartz", 322.0, "more red gems"], ["Amber root", 34.0, "more power-ups"]]
const LAY := 100

const GUNS := [
	{"n": "Laser", "b": 9.0, "cost": 150.0, "c": Color("ffb057")},
	{"n": "Arc", "b": 7.0, "cost": 105.0, "c": Color("8ff5ff")},
	{"n": "Mortar", "b": 13.0, "cost": 125.0, "c": Color("ff7a55")},
	{"n": "Drones", "b": 13.0, "cost": 85.0, "c": Color("c9f27b")},
]
## damage balance: lance, arc, mortar, drones, explosions, falling rock
const BAL := [3.22, 9.8, 7.95, 1.21, 3.9, 2.0]  # the four weapons come out about even, the laser a little ahead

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
	"k1": {"m": 5, "up": ["s5"], "c": "T3"}, "k2": {"m": 5, "up": ["h5"], "c": "T3"},
	"slot2": {"m": 1, "up": ["k2"], "c": "slot"},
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

## kept for good once a boss has been beaten Sim.TROPHY_AT times, in the order of BOSSES
const TROPHIES := ["5 s more on every boss clock", "10% more gold", "All rock is 5% softer", "Power-ups come 15% sooner", "Overdrive lasts 2 s longer"]

const PIECES := 6  # per gear slot
const INFERNO := 0
const TEMPEST := 1
const PROSPECT := 2
const HUNTER := 3
const SWARM_SET := 4
## gear sets: "at" is the piece in each slot (drill, hull, core, engine); "two" and "four" are what wearing that many gives
const SETS := [
	{"n": "Inferno", "c": "ff7a5a", "at": [1, 4, 1, 1], "two": "Mortar does 25% more damage", "four": "Every mortar shell bursts twice"},
	{"n": "Tempest", "c": "8fb0ff", "at": [3, 1, 2, 3], "two": "Arc lightning does 25% more damage", "four": "Lightning strikes 30% more often"},
	{"n": "Prospector", "c": "ffd35c", "at": [2, 3, 3, 2], "two": "15% more gold", "four": "Overdrive gives gold ×3 instead of ×2"},
	{"n": "Hunter", "c": "c99bff", "at": [4, 2, 5, 4], "two": "Laser does 25% more damage", "four": "15% more boss damage and 3 s more on the boss clock"},
	{"n": "Swarm", "c": "c8f07a", "at": [5, 5, 4, 5], "two": "Drones do 25% more damage", "four": "One extra drone"},
]
const PLAIN := "c4bbaa"  # the four starter pieces belong to no set

## a piece is coloured by its set, on the gear page and on the drill
static func piece_colour(slot: int, k: int) -> String:
	for s in SETS:
		if s.at[slot] == k:
			return s.c
	return PLAIN

## what follows a number divided by a thousand this many times
static func unit_of(u: int) -> String:
	if u < 5:
		return ["", "K", "M", "B", "T"][u]
	return char(65 + int((u - 5) / 26)) + char(65 + (u - 5) % 26)

static func commas(n: int) -> String:
	var s := str(n)
	return s if s.length() < 4 else s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)

## rounded to a whole number, in the smallest unit that keeps it to four figures: 940, 4,713, 47K, 1,412K
static func whole(n: float) -> String:
	if is_inf(n):
		return "∞"
	var u := 0
	while n >= 9999.5:
		n /= 1e3
		u += 1
	return commas(roundi(n)) + unit_of(u)

static func fmt(n: float) -> String:
	if not n >= 1e4:
		return commas(int(floor(n)))
	if is_inf(n):
		return "∞"
	var u := 1
	n /= 1e3
	while snappedf(n, 0.1) >= 1e3:
		n /= 1e3
		u += 1
	var unit := unit_of(u)
	var t := ""
	if u < 2 or n >= 99.995:
		t = "%.1f" % n
	else:
		t = "%.2f" % n
	return t + unit

## how many levels of a perk one pick gives: as many as it has room for, up to Sim.BUNDLE
static func perk_step(k: String, l: int) -> int:
	for d in DECK + REPEAT:
		if d[0] == k:
			return clampi(int(d[2]) - l, 0, Sim.BUNDLE)
	return 0

static func perk_text(k: String, l: int, sim) -> String:
	var up := perk_step(k, l)
	var t: int = l + up
	match k:
		"twin": return "Lasers: %d » %d" % [sim.lances(l), sim.lances(t)]
		"deep": return "Beam reach: +%d » +%d cells" % [l * 5, t * 5]
		"fork": return "Lightning branches: %d » %d" % [l + sim.pc(2, 2), t + sim.pc(2, 2)]
		"storm": return "Lightning on every tap, and it strikes 50% more often"
		"shell": return "Mortar shells: %d » %d" % [3 + l * 2, 3 + t * 2]
		"big": return "Mortar: blast and damage +%d%% » +%d%%" % [l * 20, t * 20]
		"drone":
			var base: int = 2 + l + sim.bay() + sim.pc(2, 4) + (1 if sim.has_set(SWARM_SET, 4) else 0)
			return "Drones: %d » %d" % [base, base + up]
		"vol": return "Chance broken rock explodes: %.1f%% » %.1f%%" % [l * 0.6, t * 0.6]
		"gold": return "Gold nugget value: +%d%% » +%d%%" % [roundi((pow(1.6, l) - 1) * 100), roundi((pow(1.6, t) - 1) * 100)]
		"grind": return "Beam width: +%d%% » +%d%%" % [l * 30, t * 30]
		"power": return "All damage: +%d%% » +%d%%" % [l * 3, t * 3]
		"riches": return "Gold earned: +%d%% » +%d%%" % [l * 5, t * 5]
		"cache": return "+%d bolts now" % (sim.cache_bolts() * up)
		"over": return "Overdrive: %d s » %d s" % [7 + 3 * (l + sim.pc(2, 3)), 7 + 3 * (t + sim.pc(2, 3))]
	return ""
