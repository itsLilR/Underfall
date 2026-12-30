extends SceneTree
## The Vault warden and the deep-rock cap: godot --headless -s tests/warden.gd
## "-- balance" prints how often auto play and a player who aims beat it, and the bosses either side

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

## a dive dropped just above the boss at r0, with the fight begun
func _at(r0: int, lv := 40, wins := 0, run := 1) -> Sim:
	var s := Sim.new()
	s.seed_ = run
	if wins:
		s.gear.log["5"] = {"n": wins, "best": 30.0, "deep": 3000, "paid": Sim.mastery(wins)}
	s.gear.push = maxi(0, r0 - 800)  # rock the guns can deal with
	s._land({"ore": 0, "xp": 0, "lvl": lv, "charge": 0, "g": [25, 25, 25, 25], "have": {}}, r0 - 8)
	s.boss_done = r0 - Sim.BOSS_EVERY + Sim.BOSS_ROWS - 1
	for i in 1200:
		if s.boss_at:
			break
		s.step()
	return s

## fights it out: with "aim", the finger follows whatever glows, after a short delay
func _fight(s: Sim, aim: bool) -> float:
	var late := 0
	var last := -1
	while s.boss_at and not s.boss_lost:
		if aim:
			var now := s.seal() if s.ward > 0 else 2
			late = 0 if now == last else late + 1
			if now == last or late > 24:  # 0.4 s to see it move
				last = now
				late = 0
				var kind := Sim.beast(s.boss_at)
				var spots: Array = s.spots(kind)
				var c: Vector2i = spots[spots.size() / 2]
				var art: Array = Data.BOSSES[kind].art
				var w: int = art[0].length()
				var x := (w - 1 - c.x if s.boss_flip() else c.x)
				var p := s.boss_spot() + (Vector2(x + 0.5, c.y + 0.5) - Vector2(w, art.size()) / 2.0) * Data.BOSS_PIX
				s.held = p - Vector2(0, s.cam)
		s.step()
	return -1.0 if s.boss_lost else s.boss_t / 60.0

func _init() -> void:
	if "balance" in OS.get_cmdline_user_args():
		_balance()
		quit()
		return
	_ok("every sixth boss, then the five again", [500, 2500, 3000, 3500, 6000].map(func(r): return Sim.beast(r)) == [0, 4, 5, 0, 5])

	var a := _at(3000)
	_ok("the fight starts at 3,000 m", a.boss_at == 3000 and a.warden() and a.boss_kind == 0 and a.ward == 0)
	_ok("60 s on the clock", a.boss_time() == 3600)
	var full := a.boss_max(3000)
	a._boss_hurt(full * 9.0, 0)
	_ok("one huge blow stops at the first shield", is_equal_approx(a.boss_hp, full * 0.75) and a.ward == Sim.WARD_NEED and a.wards == 1)
	a._boss_hurt(full * 9.0, 0)
	_ok("nothing gets through the shield", is_equal_approx(a.boss_hp, full * 0.75))
	var side := a.seal()
	a.boss_weak = true
	for i in Sim.WARD_NEED / 2:
		a._ward_tick()
	_ok("the seal jumps across halfway", a.seal() != side and a.spots(5) == [Data.BOSSES[5].seals[a.seal()]])
	for i in Sim.WARD_NEED / 2:
		a._ward_tick()
	_ok("aim breaks it and leaves it open", a.ward == 0 and a.exposed_t == Sim.EXPOSED_T and a.spots(5) == Data.BOSSES[5].core)

	a._boss_hurt(full * 9.0, 0)
	_ok("second shield at half", is_equal_approx(a.boss_hp, full * 0.5) and a.wards == 2)
	a.boss_weak = false
	a.stop = 100
	a._ward_tick()
	_ok("Time stop holds the shield's clock", a.ward_t == Sim.WARD_T)
	a.stop = 0
	for i in Sim.WARD_T:
		a._ward_tick()
	_ok("left alone it fades, with no opening", a.ward == 0 and a.exposed_t == 0)

	a._boss_hurt(full * 9.0, 0)
	var b := Sim.new()
	b.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	_ok("a shield survives closing the game", b.wards == 3 and b.ward == a.ward and b.ward_t == a.ward_t and b.warden())
	a.ward = 0
	a._boss_hurt(full * 9.0, 0)
	_ok("after three shields it can die", a.boss_hp <= 0.0)

	var parts: float = a.gear.parts
	a._boss_break(3000)
	_ok("a win pays three times the bolts and is logged", is_equal_approx(a.gear.parts - parts, 450.0) and a.beats(5) == 1 and a.rank() == 1)
	var c := _at(3000, 40, 1)
	_ok("harder once beaten", is_equal_approx(c.boss_hard, Sim.WARDEN_HARD + Sim.WARDEN_STEP) and c.ward_need() == Sim.WARD_NEED + Sim.WARD_GROW)
	var d := _at(3000, 40, 40)
	_ok("rank stops at five, and no trophy to index", d.rank() == 5 and d.trophy(5))
	d._boss_break(3000)
	var e := _at(3000, 40, Sim.TROPHY_AT - 1)
	e._boss_break(3000)
	_ok("the 30th win does not crash", e.beats(5) == Sim.TROPHY_AT)
	_ok("an older boss is untouched", _at(2500).warden() == false and _at(2500).boss_time() == 2700)

	var deep := Sim.new()
	for r in [20000, 70000, 200000, 5000000]:
		_ok("finite at %d m" % r, is_finite(deep.boss_max(r)) and is_finite(deep.mult(r)) and deep.boss_max(r) > 0)
	quit(1 if bad else 0)

func _balance() -> void:
	for lv in [20, 45]:
		for r0 in [2500, 3000, 3500]:
			for wins in ([0, 3, 5] if r0 == 3000 else [0]):
				for aim in [false, true]:
					var won := 0
					var secs := 0.0
					for run in 12:
						var t := _fight(_at(r0, lv, wins, run + 1), aim)
						if t >= 0:
							won += 1
							secs += t
					print("lv %d  %d m  rank %d  %s: %d/12 won, %.0f s" % [lv, r0, wins + 1, "aim " if aim else "auto", won, secs / maxi(1, won)])
