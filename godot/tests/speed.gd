extends SceneTree
## The chosen game speed comes back after leaving: godot --headless -s tests/speed.gd

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

func _back(q: Dictionary) -> float:
	var s := Sim.new()
	s.from_save(JSON.parse_string(JSON.stringify(q)))
	return s.speed

func _init() -> void:
	var a := Sim.new()
	for v in [1.0, 1.5, 2.0]:
		a.speed = v
		_ok("x%s comes back" % v, _back(a.to_save()) == v)
	var old := a.to_save()
	old.erase("speed")
	_ok("an older save starts at x1", _back(old) == 1.0)
	old.speed = 9.0
	_ok("a speed the button cannot set is ignored", _back(old) == 1.0)
	quit(1 if bad else 0)
