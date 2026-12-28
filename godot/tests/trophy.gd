extends SceneTree
## Trophies and Set memory: godot --headless -s tests/trophy.gd
## With a folder it saves pictures of both pages too: godot -s tests/trophy.gd -- <folder> --bench

var bad := 0
var main: Node
var f := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _beat(sim: Sim, k: int, times: int) -> void:
	sim.gear.log[str(k)] = {"n": times, "best": 12.0, "deep": 3000, "paid": Sim.mastery(times)}

func _gold(sim: Sim) -> float:  # what one plain block pays
	sim.row(50).t[3] = 1
	return sim.kill(3, 50)

func _drop_wait(sim: Sim) -> int:
	sim.cap_in = 60.0
	sim.cap = null
	var t := 0
	while sim.cap == null and t < 9999:
		sim._powers()
		t += 1
	return t

func _over(sim: Sim) -> int:
	sim.over = 0
	sim.charge = 99
	sim.row(52).t[3] = 4
	sim.kill(3, 52)
	return sim.over

func _init() -> void:
	var a := Sim.new()
	var b := Sim.new()
	b.seed_ = a.seed_
	for k in 5:
		_beat(a, k, 29)
		_beat(b, k, 30)
		_ok("%s: trophy at 30, not 29" % Data.BOSSES[k].name, not a.trophy(k) and b.trophy(k))
	_ok("clock 45 s, then 50", a.boss_time() == 2700 and b.boss_time() == 3000)
	_ok("rock 5% softer", is_equal_approx(b.rock_tough(700), a.rock_tough(700) * 0.95) and is_equal_approx(b.row(60).h[5], a.row(60).h[5] * 0.95))
	_ok("boss health the same", is_equal_approx(a.boss_max(500), b.boss_max(500)))
	_ok("gold 10% up", is_equal_approx(_gold(b), _gold(a) * 1.1))
	_ok("capsules 15% sooner", absf(float(_drop_wait(a)) / _drop_wait(b) - 1.15) < 0.01)
	_ok("Overdrive 2 s longer", _over(b) - _over(a) == 120)

	var c := Sim.new()
	_beat(c, 0, 29)
	c.boss_at = 500
	c._boss_break(500)
	_ok("the 30th win says so and is paid: " + c.banner_text + ", " + c.note, c.trophy(0) and c.banner_text == "Shellback trophy")

	var d := Sim.new()
	d.gear.memory = Data.TEMPEST
	d.gear.own = [63, 63, 63, 31]
	_ok("memory shut with a piece missing", not d.has_set(Data.TEMPEST, 2))
	d.gear.own = [63, 63, 63, 63]
	_ok("memory gives the two-piece bonus only", d.set_x(1) == 1.25 and d.has_set(Data.TEMPEST, 2) and not d.has_set(Data.TEMPEST, 4))
	d.gear.eq = [3, 1, 2, 3]
	_ok("worn as well, it does not add up", d.set_x(1) == 1.25)
	var e := Sim.new()
	e.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
	_ok("kept in the save", e.memory() == Data.TEMPEST)
	var old: Dictionary = JSON.parse_string(JSON.stringify(b.to_save()))
	old.erase("memory")
	var g := Sim.new()
	g.from_save(old)
	_ok("an older save opens, with trophies already earned", g.memory() == -1 and g.trophy(4))

	if OS.get_cmdline_user_args().is_empty():
		_end()
		return
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _shot(n: String) -> void:
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + n + ".png")

func _frame() -> void:
	f += 1
	match f:
		5:
			main.open_screen(2)
			main.ui.gear_tab = 1
			main.ui.show_gear()
		30: _shot("memory-shut")
		31:
			main.sim.gear.own = [63, 63, 63, 63]
			main.sim.gear.memory = Data.TEMPEST
			main.sim.gear.eq = [1, 4, 1, 1]
			main.ui.show_gear()
		60:
			_shot("memory")
			_ok("the Sets page fits the screen", main.ui.screen.get_combined_minimum_size().x <= main.ui.screen.size.x + 0.5)
		61:
			_beat(main.sim, 0, 31)
			_beat(main.sim, 1, 30)
			_beat(main.sim, 2, 17)
			_beat(main.sim, 3, 4)
			main.ui.award_tab = 1
			main.open_screen(6)
		90:
			_shot("trophies")
			_end()

func _end() -> void:
	print("all good" if bad == 0 else "%d WRONG" % bad)
	quit(1 if bad else 0)
