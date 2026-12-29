extends RefCounted
## Missions (the next thing to aim for) and gear stars (what duplicate pieces build up to).
## Preloaded rather than a class_name, so an update pack needs no new global class.

const SLOTS := 3

# what a mission counts (a key of gear.st), how much of it the full-sized one asks, and its words
const KINDS := [
	["rock", 30000, "Break %s rocks"],
	["gold", 5000, "Dig up %s gold nuggets"],
	["m", 1000, "Dig %s m"],
	["lvl", 120, "Buy %s weapon levels"],
	["crate", 20, "Open %s crates"],
	["fall", 24, "Make %s collapses"],
	["over", 4, "Start Overdrive %s times"],
	["pow", 2, "Use %s power-up"],
	["bossk", 1, "Beat %s boss"],
	["wisp", 1, "Catch %s treasure wisp"],
]
const DAILY_SIZE := 3.0   # the daily one asks this much more, and pays:
const DAILY_BOLTS := 5    # this many missions' bolts
const DAILY_COPIES := 3   # and this many gear pieces towards stars
const EVERY := 5          # and every fifth ordinary mission pays one too

# ---- gear stars ----
const STAR_AT := [5, 20, 45, 80, 130]  # copies of one piece that earn its 1st to 5th star
const STAR_X := 0.02                 # what each star on a worn piece adds
const STAR_WHAT := ["damage to rock", "gold", "XP", "bolts from dives"]  # by slot: drill, hull, core, engine

static func copies(s, slot: int, k: int) -> int:
	return int(s.gear.copies.get(str(slot * 8 + k), 0))

static func stars(s, slot: int, k: int) -> int:
	var c := copies(s, slot, k)
	var n := 0
	for at in STAR_AT:
		if c >= at:
			n += 1
	return n

## the boost from the stars on the piece worn in a slot, as a multiplier
static func boost(s, slot: int) -> float:
	return 1.0 + STAR_X * stars(s, slot, int(s.gear.eq[slot]))

## one more copy of an owned piece that has room for it; empty when every star is in
static func add_copy(s) -> Dictionary:
	var open := []
	for i in 4:
		for k in Data.PIECES:
			if s.has_piece(i, k) and copies(s, i, k) < STAR_AT[-1]:
				open.append(Vector2i(i, k))
	if open.is_empty():
		return {}
	var p: Vector2i = open[int(s.r_() * open.size())]
	var was := stars(s, p.x, p.y)
	s.gear.copies[str(p.x * 8 + p.y)] = copies(s, p.x, p.y) + 1
	var now := stars(s, p.x, p.y)
	return {"slot": p.x, "k": p.y, "stars": now, "up": now > was}

# ---- missions ----
static func _kind(k: String) -> Array:
	for e in KINDS:
		if e[0] == k:
			return e
	return KINDS[0]

static func _value(s, k: String) -> int:
	return int(s.gear.st.get(k, 0))

static func _make(s, taken: Array, size: float) -> Dictionary:
	var open := KINDS.filter(func(e): return not taken.has(e[0]))
	var e: Array = open[int(s.r_() * open.size())]
	return {"k": e[0], "goal": maxi(1, roundi(e[1] * size)), "base": _value(s, e[0])}

## the first missions are small, so the first payout comes quickly
static func _size(done: int) -> float:
	return clampf(0.2 + 0.1 * done, 0.2, 1.0)

## makes sure three missions and today's are there
static func ensure(s, day: String) -> void:
	var g: Dictionary = s.gear.missions
	if not g.has("list"):
		g.list = []
		g.done = 0
	while g.list.size() < SLOTS:
		g.list.append(_make(s, g.list.map(func(m): return m.k), _size(int(g.done) + g.list.size())))
	if str(g.get("day", "")) != day:  # a new day brings a new one; a missed day costs nothing
		g.day = day
		var d := _make(s, ["wisp"], DAILY_SIZE)
		d.done = false
		g.daily = d

static func have(s, q: Dictionary) -> int:
	return clampi(_value(s, q.k) - int(q.base), 0, int(q.goal))

static func part(s, q: Dictionary) -> float:
	return float(have(s, q)) / maxf(1.0, float(q.goal))

static func words(q: Dictionary) -> String:
	var t: String = _kind(q.k)[2] % Data.commas(int(q.goal))
	if int(q.goal) != 1 and q.k in ["bossk", "wisp", "pow"]:
		t += "es" if q.k == "bossk" else "s"
	return t

static func reward(s) -> int:
	return 15 + int(s.gear.best) / 40

## a word or two for the chip on the dig screen
const SHORT := {"rock": "Rocks", "gold": "Nuggets", "m": "Depth", "lvl": "Levels", "crate": "Crates", "fall": "Collapses", "over": "Overdrive", "pow": "Power-ups", "bossk": "Boss", "wisp": "Wisp"}

## the mission nearest to done, which the dig screen shows
static func nearest(s) -> Dictionary:
	var best := {}
	for q in s.gear.missions.get("list", []):
		if best.is_empty() or part(s, q) > part(s, best):
			best = q
	return best

## pays whatever is finished and replaces it; one line of news for each
static func check(s) -> Array:
	var out := []
	var g: Dictionary = s.gear.missions
	var list: Array = g.get("list", [])
	for i in list.size():
		var q: Dictionary = list[i]
		if have(s, q) < int(q.goal):
			continue
		var bolts := reward(s)
		s.gear.parts += bolts
		g.done = int(g.done) + 1
		var line := {"words": words(q), "pay": "+%d bolts" % bolts, "daily": false}
		if int(g.done) % EVERY == 0 and not add_copy(s).is_empty():
			line.pay += " and a piece"
		out.append(line)
		var taken := list.map(func(m): return m.k)  # the finished kind is not dealt straight back
		list[i] = _make(s, taken, _size(int(g.done) + SLOTS - 1))
	var d: Dictionary = g.get("daily", {})
	if not d.is_empty() and not d.done and have(s, d) >= int(d.goal):
		d.done = true
		var bolts := reward(s) * DAILY_BOLTS
		s.gear.parts += bolts
		var got := 0
		for i in DAILY_COPIES:
			if not add_copy(s).is_empty():
				got += 1
		out.append({"words": words(d), "pay": "+%d bolts" % bolts, "daily": true})
	return out
