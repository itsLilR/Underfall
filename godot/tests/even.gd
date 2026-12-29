extends SceneTree
## The four weapons sharing rock damage: godot --headless -s tests/even.gd

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _init() -> void:
	var a := Sim.new()
	for i in 60:  # the laser does ten times the others, whatever it is turned down to
		for k in 4:
			a.even_got[k] = a.even[k] * (10.0 if k == 0 else 1.0)
		a._even_out()
	var got := range(4).map(func(k): return a.even[k] * (10.0 if k == 0 else 1.0))
	_ok("a strong laser is brought level: " + str(got), got.max() < got.min() * 1.05)
	_ok("bosses: the three weapons and an unaimed laser match", Sim.BOSS_ARC == Sim.BOSS_MORTAR and Sim.BOSS_ARC == Sim.BOSS_DRONE and is_equal_approx(Sim.SWEEP_SHARE * (1.0 / Sim.BOSS_QUICK - 1.0 / Sim.BOSS_LONG), Sim.BOSS_ARC / Sim.BOSS_LONG))
	var b := Sim.new()
	for k in 4:  # each set's weapon gets 25% more and it does not count against it
		b.gear.eq = Data.SETS[Sim.SET_OF[k]].at.duplicate()
		var gun: int = k
		b.even_got.fill(0)
		b.row(60).t[3] = 1
		b.row(60).h[3] = 1e9
		b.by = gun
		b.dmg(3, 60, 100.0)
		_ok("%s: set does more, evening out does not see it" % Data.GUNS[gun].n, is_equal_approx(1e9 - b.row(60).h[3], 125.0 * b.even[gun]) and is_equal_approx(b.even_got[gun], 125.0 * b.even[gun] / (1.25 * b.four_x(gun))))
	b.by = 0
	b.even[0] = 0.5  # the laser turned down, then aimed by hand
	b.row(60).h[3] = 1e9
	b.dmg(3, 60, 100.0)
	var auto: float = 1e9 - b.row(60).h[3]
	b.held = Vector2.ZERO
	b.row(60).h[3] = 1e9
	b.dmg(3, 60, 100.0)
	_ok("an aimed laser is never turned down", is_equal_approx(1e9 - b.row(60).h[3], auto * 2.0))
	var w := Sim.new()  # a wall: nothing broken for 10 s softens it in big steps
	w._run_up()
	_ok("a solid wall gives way fast", is_equal_approx(w.lift, Sim.LIFT_STUCK))
	var f := Sim.new()
	f.boss_at = 500
	f.even_got = PackedFloat64Array([10, 10, 0, 0])
	f._even_out()
	_ok("a boss fight does not move the levelling", Array(f.even) == [1.0, 1.0, 1.0, 1.0])
	quit(1 if bad else 0)
