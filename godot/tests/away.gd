extends SceneTree
## Away gold against real digging: godot --headless -s tests/away.gd -- <stage 0-2> <seed>
## Digs with bosses off, then says how many minutes of that digging an hour away pays. No stage: the quick checks only.

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _late(sim: Sim, k: int) -> void:
	if k == 0:
		return
	for s in Data.TREE:
		if s == "deep":
			sim.gear.tree[s] = [0, 0, 12][k]
		elif s != "root" and s != "a1" and (k == 2 or Data.TREE[s].c in ["T1", "T2"]):
			sim.gear.tree[s] = mini([0, 4, 10][k], Data.TREE[s].m)
	sim.gear.lv = [0, [6, 6, 6, 6], [30, 30, 30, 30]][k]
	sim.gear.pow = [0, 60, 300][k]
	sim.gear.push = [0, 1000, 6000][k]
	if k == 2:
		sim.gear.own = [63, 63, 63, 63]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		_quick()
	else:
		_dig(int(a[0]), int(a[1]))
	quit(1 if bad else 0)

func _quick() -> void:
	var s := Sim.new()
	s.front = 800
	var one: float = Meta.haul(s, 1.0).ore
	_ok("ten hours pay ten times one", is_equal_approx(Meta.haul(s, 10.0).ore, one * 10))
	_ok("storage still stops at 10 hours", is_equal_approx(Meta.haul(s, 30.0).ore, one * 10))
	s.gear.tree.a1 = 10
	_ok("the away skill still adds 150%", is_equal_approx(Meta.haul(s, 1.0).ore, one * 2.5))
	s.gear.tree.a1 = 0
	s.gear.log["1"] = {"n": 30, "best": 12.0, "deep": 3000, "paid": Sim.mastery(30)}
	_ok("the Fang wyrm trophy counts while away", is_equal_approx(Meta.haul(s, 1.0).ore, one * 1.1))
	s.have.gold = 5
	_ok("so does Golden touch", Meta.haul(s, 1.0).ore > one * 3)
	s.guns = [36, 36, 36, 36]
	var was: Array = s.guns.duplicate()
	s.ore = Meta.haul(s, 10.0).ore
	while s.ore >= s.price(s.target()):
		s.buy(s.target(), true)
	print("a full store at 800 m, weapons %s -> %s" % [was, s.guns])

func _dig(k: int, seed_: int) -> void:
	var sim := Sim.new()
	sim.rng.seed = seed_
	sim.seed_ = 1000 + seed_
	_late(sim, k)
	sim.boss_done = 100000000
	var d0 := 0.0
	for i in 15 * 3600:
		sim.step()
		if sim.picking:
			sim.choose(sim.fav)
		if i % 9000 == 8999:
			var a_min := (float(sim.gear.st.ore) - d0) / 2.5
			d0 = float(sim.gear.st.ore)
			var full: float = Meta.haul(sim, 10.0).ore
			var g := sim.guns.duplicate()
			var keep := sim.ore
			sim.ore = full
			while sim.ore >= sim.price(sim.target()):
				var b := sim.target()
				sim.ore -= sim.price(b)
				sim.guns[b] += 1
			var up := sim.guns.duplicate()
			sim.guns.assign(g)
			sim.ore = keep
			print("stage %d seed %d min %.1f: %d m, pace %d, nuggets x%.1f, an hour away = %.1f min of digging; full store %s -> %s" % [k, seed_, (i + 1) / 3600.0, sim.front, sim.pace(), sim.nugget_x(), full / 10 / a_min, g, up])
