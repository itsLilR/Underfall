extends SceneTree
## Stores and uses power-ups with real input events, and saves pictures of the slot:
## godot --fixed-fps 60 -s tests/slot.gd -- <folder> --bench   (needs a window or xvfb)

var main: Node
var f := 0
var bad := 0
var out := ""

func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _tap(p: Vector2, second := false) -> void:
	for down in [true, false]:
		var e: InputEvent = InputEventScreenTouch.new() if second else InputEventMouseButton.new()
		if second:
			e.index = 1
		else:
			e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * main.view.to_global(p)
		Input.parse_input_event(e)

func _find(n: Node, text: String) -> Label:
	for c in n.get_children():
		if c is Label and c.text == text:
			return c
		var got := _find(c, text)
		if got:
			return got
	return null

func _shot(n: String) -> void:
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _capsule(k: int, t := 1.0) -> void:
	main.sim.cap = {"kind": k, "t": t, "x": 110.0}

func _dig_to(m: int) -> void:
	var sim = main.sim
	sim.quiet = true
	sim.warping = true
	while sim.front < m:
		sim.step()
		if sim.picking:
			sim.choose(sim.fav)
	sim.quiet = false
	sim.warping = false
	main.ui.hide_pick()

var was := 0
var hp := 0.0

func _frame() -> void:
	f += 1
	var sim = main.sim
	if sim.picking:
		sim.choose(sim.fav)
		main.ui.hide_pick()
	match f:
		3:
			sim.gear.auto = true
			sim.seed_ = 1234
			_dig_to(120)
		10: _capsule(0)
		20: _shot("empty")
		22: _tap(sim.cap_at())
		26: _shot("flying")
		60:
			_ok("a tapped capsule is stored, not used", sim.slot() == 0 and sim.cap == null and sim.frenzy == 0)
			_shot("stored")
		62: _capsule(1, 0.0)
		62 + 420: _shot("fading")
		62 + 500:
			_ok("one left alone fades away unused, with auto play on", sim.cap == null and sim.swarm == 0)
			_ok("auto play leaves the stored one alone", sim.slot() == 0 and sim.frenzy == 0)
			_capsule(1)
			_tap(sim.cap_at())
		570:
			_ok("with the slot full, a second one goes off at once", sim.swarm > 0 and sim.slot() == 0 and sim.cap == null)
			var again := Sim.new()
			again.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
			_ok("the slot is saved", again.slot() == 0)
			was = sim.taps
			_tap(sim.slot_at())
		575:
			_ok("a tap on the slot uses it and does not fire the drill", sim.slot() == -1 and sim.frenzy > 0 and sim.taps == was)
			_shot("used")
			_tap(sim.slot_at())
		580:
			_ok("an empty slot does not swallow the tap", sim.taps == was + 1)
			sim.gear.slot = 3
			_tap(sim.slot_at())
		585:
			_ok("Time stop is kept outside a fight", sim.slot() == 3 and sim.stop == 0)
			_capsule(2, 0.0)
			main.open_screen(4)
		1200:
			_ok("a capsule waits behind a menu", sim.cap != null)
			main.close()
			sim.cap = null
			sim.frenzy = 0
			sim.swarm = 0
			_dig_to(505)
		1260:
			_ok("in a boss fight", sim.boss_at > 0)
			sim.stick = {"angle": 0.2}
			_tap(sim.slot_at(), true)
		1265:
			_ok("a second finger uses the slot, and Time stop works in the fight", sim.stop > 0 and sim.slot() == -1 and sim.boss_pow)
			sim.gear.slot = 2
			hp = sim.boss_hp
		1275:
			_shot("boss")
			_tap(sim.slot_at(), true)
		1280:
			_ok("Big bang from the slot hits the boss (%.0f%%)" % ((hp - sim.boss_hp) / sim.boss_max(sim.boss_at) * 100), sim.slot() == -1 and hp - sim.boss_hp > sim.boss_max(sim.boss_at) * 0.4)
			_ok("damage reads as whole numbers: %s" % str(sim.hits.map(func(h): return h.s)), sim.hits.size() > 0 and sim.hits.all(func(h): return not "%" in h.s and not "." in h.s))
			_ok("and rounds", [0.6, 940.4, 4712.7, 47100.0, 1412300.0, 9999600.0, INF].map(Data.whole) == ["1", "940", "4,713", "47K", "1,412K", "10M", "∞"])
			_shot("damage")
			sim.gear.slot = 0
			sim.cap = null
			_ok("the slot starts on the right", sim.slot_at().x > 200)
			main.open_screen(4)
			main.ui.screen.get_meta("sc").set_deferred("scroll_vertical", 9999)
		1290:
			_shot("settings")
			var left := _find(main.ui.screen, "Left")
			_tap(main.view.to_local(left.get_global_rect().get_center()))
		1300:
			_ok("Settings moves it to the left", sim.gear.slot_side == "left" and sim.slot_at().x < 100)
			main.close()
		1310:
			_shot("left")
			sim.frenzy = 0
			_tap(sim.slot_at())
		1315:
			_ok("and it is used from there", sim.frenzy > 0 and sim.slot() == -1)
			sim.gear.slot = 0
			main.end_dive()
			_ok("a new dive keeps it", sim.slot() == 0)
			_ok("one slot without the skill", sim.slots() == 1)
			sim.gear.tree = {"k2": 1}
			sim.gear.sp = 59
			_ok("59 points are not enough", not Meta.can_learn(sim, "slot2"))
			_ok("Learn all leaves it to you", not Meta.learn_all(sim).lv.has("slot2"))
			sim.gear.sp = 60
			main.open_screen(5)
			main.ui.tv = "slot2"
			main.ui.show_picked = true
			main.ui.show_tree()
		1330:
			main.ui.screen.get_meta("tree").scroll_vertical = 9999
		1340:
			_shot("tree")
			_ok("60 points buy it", Meta.can_learn(sim, "slot2"))
			main.ui._learn()
			_ok("and are spent", sim.slots() == 2 and sim.gear.sp == 0)
			main.close()
			sim.gear.slot_side = "right"
		1350:
			_capsule(2)
			_tap(sim.cap_at())
		1390:
			_ok("a second capsule goes in the second slot", sim.slot(0) == 0 and sim.slot(1) == 2 and sim.cap == null)
			_shot("two")
			var again := Sim.new()
			again.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
			_ok("both are saved", again.slot(0) == 0 and again.slot(1) == 2 and again.slots() == 2)
			_capsule(1)
			_tap(sim.cap_at())
		1395:
			_ok("with both full, a third goes off at once", sim.swarm > 0 and sim.slot(0) == 0 and sim.slot(1) == 2)
			sim.frenzy = 0
			_tap(sim.slot_at(0))
		1400:
			_ok("using the lower one leaves the upper one", sim.frenzy > 0 and sim.slot(0) == -1 and sim.slot(1) == 2)
			_capsule(1)
			_tap(sim.cap_at())
		1430:
			_ok("the next fills the empty one", sim.slot(0) == 1 and sim.slot(1) == 2)
			_tap(sim.slot_at(1), true)
		1435:
			_ok("a second finger uses the upper one", sim.slot(1) == -1 and sim.slot(0) == 1)
			sim.cap = null
			sim.swarm = 0
			sim.stop = 0
			sim.gear.slot = 2
			sim.gear.slot2 = 2
			_dig_to(505)
		1500:
			hp = sim.boss_hp
			_tap(sim.slot_at(0))
		1505:
			_ok("the first stored Big bang hits", sim.boss_at > 0 and sim.slot(0) == -1 and hp - sim.boss_hp > sim.boss_max(sim.boss_at) * 0.4)
			hp = sim.boss_hp
			_tap(sim.slot_at(1))
		1510:
			_ok("the second is kept for later", sim.slot(1) == 2 and hp - sim.boss_hp < sim.boss_max(sim.boss_at) * 0.4)
			var again := Sim.new()
			again.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
			_ok("reopening the game does not reset that", again.slot_bang)
			print("wrong: ", bad)
			quit(bad)
