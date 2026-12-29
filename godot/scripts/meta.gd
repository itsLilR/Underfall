class_name Meta
## Rules behind the menus: skills, gear upgrades, awards and away rewards. Same numbers as the HTML version.

const CAP := 10
const LIKES := {"beams": ["b1", "b2", "b3", "b5"], "arcs": ["s1"], "blasts": ["s2"], "ore": ["h1", "h2", "h5"]}

# ---- skills ----
static func cost(k: String, l: int) -> int:
	match Data.TREE[k].c:
		"T1": return 1 + (l >> 1)
		"T2": return 2 + (l >> 1)
		"T3": return 3 + l
		"8": return 8
		"deep": return 6 + 2 * l
		"slot": return 60  # the second power-up slot: a big buy
	return 0

static func opened(s: Sim, k: String) -> bool:
	var up: Array = Data.TREE[k].up
	return s.sk(k) > 0 or up.all(func(u): return s.sk(u) > 0)

static func can_learn(s: Sim, k: String) -> bool:
	return k != "root" and opened(s, k) and s.sk(k) < Data.TREE[k].m and int(s.gear.sp) >= cost(k, s.sk(k))

## one level back; the last one stays while a learned skill hangs off it
static func can_unlearn(s: Sim, k: String) -> bool:
	if k == "root" or s.sk(k) == 0:
		return false
	return s.sk(k) > 1 or not Data.TREE.keys().any(func(c): return s.sk(c) > 0 and Data.TREE[c].up.has(k))

static func unlearn(s: Sim, k: String) -> void:
	var l := s.sk(k) - 1
	s.gear.sp = int(s.gear.sp) + cost(k, l)
	if l:
		s.gear.tree[k] = l
	else:
		s.gear.tree.erase(k)

static func value(k: String, l: int) -> String:
	match k:
		"b1", "s1", "h1", "b2": return "+%d%%" % (l * 10)
		"b5": return "+%d%% wider" % (l * 10)
		"s5": return "+%d s" % l
		"h5": return "+%d%%" % (l * 10)
		"a5": return "+%d m" % (l * 20)
		"a1", "a3": return "+%d%%" % (l * 15)
		"h2": return "+%d%%" % (l * 8)
		"s2": return "+%d%% damage, +%d%% wider" % [l * 10, l * 4]
		"a2": return "%d h" % (10 + l)
		"b3": return "%d%%" % (l * 5)
		"s3":
			var bay := ceili(l / 2.0)
			return "+%d drone%s, +%d%% damage" % [bay, "" if bay == 1 else "s", (l >> 1) * 15]
		"h3": return "+%d%%" % (l * 10)
		"deep": return "+%s%%" % Data.fmt((pow(1.08, l) - 1) * 100)
		"k1": return "%d s a boss" % (Sim.BOSS_TIME / 60 + l)
		"k2": return "+%d s" % l
	return ""

static func trim_tree(s: Sim) -> void:
	for k in s.gear.tree.keys():
		if Data.TREE.has(k):
			while s.sk(k) > Data.TREE[k].m:
				s.gear.tree[k] = s.sk(k) - 1
				s.gear.sp = int(s.gear.sp) + cost(k, s.sk(k))

## one level of every skill first, cheapest first, then levels, favouring what auto play likes
static func learn_all(s: Sim) -> Dictionary:
	var lv: Dictionary = s.gear.tree.duplicate()
	var o := {"lv": lv, "n": 0, "fresh": 0, "sum": 0, "next": ""}
	var like: Array = LIKES.get(s.gear.prio, [])
	var left := int(s.gear.sp)
	var of := func(k: String) -> int: return 1 if k == "root" else int(lv.get(k, 0))
	while true:
		var can := []
		var new_ := []
		for k in Data.TREE:  # the second slot costs so much that buying it is left to you
			if k != "root" and k != "slot2" and of.call(k) < Data.TREE[k].m and (of.call(k) > 0 or Data.TREE[k].up.all(func(u): return of.call(u) > 0)):
				can.append(k)
				if of.call(k) == 0:
					new_.append(k)
		var list: Array = new_ if new_.size() else can
		var best := ""
		var bw := 1e18
		for k in list:
			var c := cost(k, of.call(k))
			var w: float = c if new_.size() else float(c) / (3 if like.has(k) else 1) + of.call(k) * 0.01
			if w < bw:
				bw = w
				best = k
		var c := cost(best, of.call(best))
		if c > left:
			o.next = best
			return o
		left -= c
		o.sum += c
		o.n += 1
		if of.call(best) == 0:
			o.fresh += 1
		lv[best] = of.call(best) + 1
	return o

static func reset_tree(s: Sim) -> void:
	for k in s.gear.tree:
		for l in int(s.gear.tree[k]):
			s.gear.sp = int(s.gear.sp) + cost(k, l)
	s.gear.tree = {}

# ---- gear ----
const GEAR_STEEP := 30  # past this level the price of gear climbs far more slowly

## bolts to take a piece from level l to the next
static func gcost(l: int) -> int:
	if l <= GEAR_STEEP:
		return old_gcost(l)
	return roundi(old_gcost(GEAR_STEEP) * pow(float(l) / GEAR_STEEP, 2.0))

## the price before 2.10.0, still needed to convert bolts saved back then
static func old_gcost(l: int) -> int:
	return roundi(5.5 * pow(1.4, (l - 1) / 2.0))

## bolts held from before 2.10.0, turned into as many as buy the same levels at today's prices
static func convert_bolts(lv: Array, parts: float) -> float:
	var was: Array = lv.duplicate()
	var now: Array = lv.duplicate()
	var left := parts
	var worth := 0.0
	for step in 4000:
		var i := 0
		for j in 4:
			if int(was[j]) < int(was[i]):
				i = j
		var old := old_gcost(int(was[i]))
		if left < old:
			return floorf(worth + left / old * gcost(int(now[i])))  # the part of a level, kept as that part
		left -= old
		worth += gcost(int(now[i]))
		was[i] = int(was[i]) + 1
		now[i] = int(now[i]) + 1
	return floorf(worth)

static func all_up(s: Sim) -> Dictionary:
	var lv: Array = s.gear.lv.duplicate()
	var o := {"lv": lv, "n": 0, "sum": 0}
	var left := float(s.gear.parts)
	while true:
		var i := 0
		for j in 4:
			if int(lv[j]) < int(lv[i]):
				i = j
		var c := gcost(int(lv[i]))
		if left < c:
			return o
		left -= c
		o.sum += c
		lv[i] = int(lv[i]) + 1
		o.n += 1
	return o

static func bolts(v: float) -> String:
	return "%s bolt%s" % [Data.fmt(v), "" if floori(v) == 1 else "s"]

# ---- awards ----
static func nice(b: float, t: int) -> float:
	return b * [1, 2, 5][t % 3] * pow(10, t / 3)

static func trim(v: float) -> String:
	var t := Data.fmt(v)
	var re := RegEx.create_from_string("\\.0+(?=\\D|$)|(\\.\\d*?[1-9])0+(?=\\D|$)")
	return re.sub(t, "$1")

static func feat_keys() -> Array:
	return ["best", "m", "rock", "gold", "ore", "fall", "over", "slam", "crate", "card", "lvl", "days", "hours", "dives", "set", "big", "gun", "hand", "spec", "full", "core", "work"]

const STEADY := ["best", "work", "core"]

static func once(k: String) -> bool:
	return k in ["set", "big", "gun", "hand", "spec"]

static func skill_points(k: String) -> int:
	return {"days": 1, "set": 3, "big": 2, "gun": 2, "hand": 2, "spec": 2}.get(k, 0)

static func goal(k: String, t: int) -> float:
	match k:
		"best": return 100.0 * (t + 1)
		"m": return nice(500, t)
		"rock": return nice(5000, t)
		"gold": return nice(1000, t)
		"ore": return nice(4e3, t)
		"fall": return nice(20, t)
		"over", "slam", "card", "hours": return nice(10, t)
		"crate": return 5.0 * pow(2, t)
		"lvl": return nice(100, t)
		"days": return [2, 3, 5, 7, 10, 14, 21, 30][t] if t < 8 else 30 + 15 * (t - 7)
		"dives": return [1, 3, 5][t] if t < 3 else nice(10, t - 3)
		"set": return Data.PIECES * 4
		"big": return 1500
		"gun": return 60
		"hand": return 25
		"spec": return 10
		"full": return [1, 3, 5][t] if t < 3 else nice(10, t - 3)
		"core": return 5.0 * (t + 1)
		"work": return 20.0 * (t + 1)
	return 0

static func desc(k: String, g: float) -> String:
	var v := trim(g)
	match k:
		"best": return "Reach %s m in one dive" % v
		"m": return "Dig %s m in total" % v
		"rock": return "Break %s rocks" % v
		"gold": return "Dig up %s gold nuggets" % v
		"ore": return "Earn %s gold in total" % v
		"fall": return "Make %s collapses" % v
		"over": return "Start overdrive %s times" % v
		"slam": return "Aim by dragging for %s seconds" % v
		"crate": return "Open %s crates" % v
		"card": return "Pick %s perks" % v
		"lvl": return "Buy %s weapon levels" % v
		"days": return "Play on %s different days" % v
		"hours": return "Collect %s hours of away rewards" % v
		"dives": return "End %s dive%s at 50 m or deeper" % [v, "" if g == 1 else "s"]
		"set": return "Find all %s gear pieces" % v
		"big": return "Drop %s pieces in one collapse" % v
		"gun": return "Get a weapon to level %s in one dive" % v
		"hand": return "Hold %s perks in one dive" % v
		"spec": return "Get one skill to level %s" % v
		"full": return "End %s dive%s at full boost" % [v, "" if g == 1 else "s"]
		"core": return "Get Deep core to level %s" % v
		"work": return "Reach %s gear levels in total" % v
	return ""

static func progress(s: Sim, k: String) -> float:
	var st: Dictionary = s.gear.st
	match k:
		"best": return maxf(float(s.gear.best), s.front)
		"ore": return float(st.get("coin2", 0))
		"set":
			var n := 0
			for i in 4:
				for p in Data.PIECES:
					if s.has_piece(i, p):
						n += 1
			return n
		"gun":
			st.gun = maxf(float(st.get("gun", 0)), s.guns.max())
		"hand":
			var t := 0
			for v in s.have.values():
				t += int(v)
			st.hand = maxf(float(st.get("hand", 0)), t)
		"spec":
			for v in s.gear.tree.values():
				st.spec = maxf(float(st.get("spec", 0)), float(v))
		"core":
			st.core = maxf(float(st.get("core", 0)), s.sk("deep"))
		"work":
			var total := 0
			for v in s.gear.lv:
				total += int(v)
			st.work = maxf(float(st.get("work", 0)), total)
	return float(st.get(k, 0))

static func got(s: Sim, k: String) -> int:
	return int(s.gear.ach.get(k, 0))

static func ready(s: Sim, k: String) -> int:
	var v := progress(s, k)
	var c := 0
	while got(s, k) + c < (1 if once(k) else 999) and v >= goal(k, got(s, k) + c):
		c += 1
	return c

static func prize(s: Sim, k: String, c: int) -> int:
	var p := 0
	for i in c:
		if skill_points(k):
			p += skill_points(k)
		elif k in STEADY:  # goals that climb by the same amount each time pay 10, 20, 30...
			p += 10 * (got(s, k) + i + 1)
		else:
			p += roundi(10 * pow(1.5, got(s, k) + i))
	return p

static func pay(s: Sim, k: String, c: int) -> String:
	var p := prize(s, k, c)
	return "%d skill point%s" % [p, "s" if p > 1 else ""] if skill_points(k) else bolts(p)

static func claim(s: Sim, k: String) -> int:
	var c := ready(s, k)
	if c == 0:
		return 0
	var p := prize(s, k, c)
	if skill_points(k):
		s.gear.sp = int(s.gear.sp) + p
	else:
		s.gear.parts += p
	s.gear.ach[k] = got(s, k) + c
	s.stars += c
	return c

# ---- away rewards ----
## An hour away pays the gold of about 10 minutes of digging where you stopped: this many metres of it.
## Weapon prices climb 34% a level, so even a full store is only about a dozen levels each.
const AWAY_M := 1275.0
const ROCK_M := 34.0    # what a metre pays before boosts: its plain rock and the rest,
const NUGGET_M := 15.0  # and its gold nuggets (measured with tests/away.gd)

static func cap(s: Sim) -> int:
	return CAP + s.sk("a2")

static func haul(s: Sim, h: float, sample := false) -> Dictionary:
	var c := float(cap(s))
	var t := minf(c, h)
	return {"xp": 2 * Sim.level_need(s.lvl) * t / c if s.pool().size() else 0.0,
		"ore": AWAY_M * (ROCK_M + NUGGET_M * s.nugget_x()) * s.mult(s.front) * s.gold_x() * (1 + 0.15 * s.sk("a1")) * t,
		"h": 0.0 if sample else t,
		"parts": maxi(1, roundi((3 + float(s.gear.best) / 100) * 1.6 * (1 + 0.15 * s.sk("a1")) * t)),
		"hours": h, "bar": t / c}

# ---- digging speed, for the "time for a new dive" hint ----
static func pace(s: Sim) -> int:
	return s.pace()

static func maxed(s: Sim) -> bool:
	## this dive has all the boost one dive can give
	return s.gain() >= Sim.BOOST

static func recommend(s: Sim) -> bool:
	return maxed(s)
