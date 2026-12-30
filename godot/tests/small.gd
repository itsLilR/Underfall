extends SceneTree
## Closing the game in a fight or a warp, and Set memory's hint: godot --headless -s tests/small.gd

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _init() -> void:
	var a := Sim.new()
	a.over = 300
	a.over_full = 420
	a.over_room = 200
	a.boss_at = 500
	a.boss_hp = 100.0
	a.boss_stray = 0.08
	var b := Sim.new()
	b.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	_ok("Overdrive comes back", b.over == 300 and b.over_full == 420 and b.over_room == 200)
	_ok("so does what blasts have taken of a boss", is_equal_approx(b.boss_stray, 0.08))
	var old: Dictionary = JSON.parse_string(JSON.stringify(a.to_save()))
	old.dive.erase("od")
	old.dive.boss.resize(13)
	var c := Sim.new()
	c.from_save(old)
	_ok("an older save opens", c.over == 0 and c.boss_stray == 0.0 and c.boss_at == 500)

	var d := Sim.new()
	_ok("no hint before every piece is found", not d.memory_waiting())
	d.gear.own = [63, 63, 63, 63]
	_ok("hint while nothing is picked", d.memory_waiting())
	d.gear.memory = Data.TEMPEST
	_ok("none once picked", not d.memory_waiting())
	quit(1 if bad else 0)
