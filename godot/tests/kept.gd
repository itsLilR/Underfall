extends SceneTree
## What a jump, a warp or a restart must not give or take: godot --headless -s tests/kept.gd

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _init() -> void:
	var a := Sim.new()
	a.front = 2001
	a.lift = 500.0
	a.gear.boss = {"r0": 2000, "ore": 0.0, "xp": 0.0, "lvl": 20, "charge": 0, "g": [50, 50, 50, 50], "have": {}}
	a.end_dive()
	var dug := float(a.gear.st.get("m", 0))
	_ok("a boss jump keeps the run-up", a.boss_jump() and a.lift == 500.0)
	_ok("a boss jump digs no metres", float(a.gear.st.get("m", 0)) == dug)
	a.gear.warp = {"front": 900, "ore": 0.0, "xp": 0.0, "lvl": 10, "charge": 0, "g": [20, 20, 20, 20], "have": {}}
	_ok("a warp digs no metres", a.warp_jump() and float(a.gear.st.get("m", 0)) == dug)
	var b := Sim.new()
	b.xp = b.need() + 3.0
	b.deal()
	var c := Sim.new()
	c.from_save(JSON.parse_string(JSON.stringify(b.to_save())))
	_ok("a level being picked survives the app closing", b.picking and c.lvl == b.lvl and is_equal_approx(c.xp, c.need() + 3.0))
	quit(1 if bad else 0)
