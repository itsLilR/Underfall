extends SceneTree
## Missions, gear stars, treasure wisps and bundled perks: godot --headless -s tests/goals.gd
const Goals := preload("res://scripts/goals.gd")
var bad := 0

func ok(c: bool, what: String) -> void:
	if not c:
		bad += 1
		printerr("FAIL: " + what)

func _init() -> void:
	var s := Sim.new()
	s.rng.seed = 5
	# missions
	Goals.ensure(s, "2026-12-29")
	var g: Dictionary = s.gear.missions
	ok(g.list.size() == 3 and not g.daily.done, "three missions and a daily one")
	ok(g.list[0].k != g.list[1].k and g.list[1].k != g.list[2].k and g.list[0].k != g.list[2].k, "all different")
	var q: Dictionary = g.list[0]
	var bolts := float(s.gear.parts)
	s.stat(q.k, q.goal)
	var out := Goals.check(s)
	ok(out.size() >= 1 and float(s.gear.parts) > bolts and int(g.done) >= 1, "a finished mission pays and is replaced")
	ok(Goals.check(s).is_empty(), "and only once")
	s.stat(g.daily.k, g.daily.goal)
	Goals.check(s)
	ok(g.daily.done and s.gear.copies.size() > 0, "the daily one gives gear copies")
	var daily: Dictionary = g.daily.duplicate()
	Goals.ensure(s, "2026-12-29")
	ok(g.daily.done, "same day, same daily")
	Goals.ensure(s, "2026-12-31")
	ok(not g.daily.done, "a new day brings a new one")
	# stars
	s.gear.copies = {}
	for i in Goals.STAR_AT[-1] * 4:
		Goals.add_copy(s)  # only the four starter pieces are owned
	ok(Goals.stars(s, 0, 0) == 5 and Goals.add_copy(s).is_empty(), "five stars is the most")
	ok(is_equal_approx(Goals.boost(s, 0), 1.1), "five stars add 10%")
	s.gear.eq[0] = 1
	ok(is_equal_approx(Goals.boost(s, 0), 1.0), "only the worn piece counts")
	s.gear.eq[0] = 0
	# bundled perks
	s = Sim.new()
	s.rng.seed = 9
	s.xp = s.need()
	s.deal()
	var k: String = s.options[0][0]
	var want := Data.perk_step(k, s.n(k))
	s.choose(k)
	var total := 0
	for v in s.have.values():
		total += int(v)
	ok(s.lvl == 4 and total == 3 and s.n(k) >= want and s.xp < 1.0, "one pick gives three levels")
	for d in Data.DECK:
		ok(Data.perk_text(d[0], 0, s) != "", "text for " + d[0])
	# wisps
	s = Sim.new()
	s.rng.seed = 3
	s.front = 200
	s.wisp_in = 0.0
	s._wisp()
	ok(s.wisp != null, "a wisp comes")
	s.wisp.kind = 0
	var near := Vector2(s.wisp.x + 40.0, s.wisp.y - s.cam)
	ok(s.tap_wisp(near), "a tap a little wide of it still lands")
	ok(not s.tap_wisp(near + Vector2(40, 0)), "a tap far off does not")
	var stood := Vector2(s.wisp.x, s.wisp.y - s.ship.y)
	s._wisp()
	ok(Vector2(s.wisp.x, s.wisp.y - s.ship.y).distance_to(stood) < 0.1, "it hangs still after a hit")
	s.wisp.hp = Sim.WISP_HP
	var had := float(s.gear.st.ore)
	for i in Sim.WISP_HP:
		ok(s.tap_wisp(Vector2(s.wisp.x, s.wisp.y - s.cam)), "tap %d lands" % i)
	ok(s.wisp == null and int(s.gear.st.wisp) == 1 and float(s.gear.st.ore) > had, "caught, and it paid")
	s.wisp_in = 0.0
	s._wisp()
	s.wisp.kind = 1
	for i in Sim.WISP_HP:
		s._wisp_hit()
	ok(s.gear.copies.size() > 0, "a crystal wisp carries gear")
	s.wisp_in = 0.0
	s._wisp()
	s.boss_at = 500
	s._wisp()
	ok(s.wisp == null, "none during a boss fight")
	# an old save has neither missions nor copies
	s = Sim.new()
	s.rng.seed = 7
	for i in 1800:
		s.step()
		if s.picking:
			s.choose(s.fav)
	var saved = JSON.parse_string(JSON.stringify(s.to_save()))
	saved.erase("copies")
	saved.erase("missions")
	for n in ["bossk", "pow", "wisp"]:
		saved.st.erase(n)
	var again := Sim.new()
	again.from_save(saved)
	Goals.ensure(again, "2026-12-29")
	ok(again.front == s.front and again.gear.missions.list.size() == 3 and again.gear.copies.is_empty(), "an old save loads")
	# and a new one comes back whole
	Goals.add_copy(again)
	var third := Sim.new()
	third.from_save(JSON.parse_string(JSON.stringify(again.to_save())))
	Goals.ensure(third, "2026-12-29")
	ok(third.gear.copies.size() == 1 and third.gear.missions.list[0].k == again.gear.missions.list[0].k, "kept in the save")
	print("goals ok" if bad == 0 else "%d failed" % bad)
	quit(1 if bad else 0)
