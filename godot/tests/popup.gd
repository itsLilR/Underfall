extends SceneTree
## Numbers only for gold blocks, and the right ones: godot --headless -s tests/popup.gd

var bad := 0

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

## breaks one block of a kind, waits for the pop-up, and returns what was paid and what was said
func _break(t: int) -> Array:
	var sim := Sim.new()
	sim.row(50).t[3] = t
	var paid: float = sim.seen(sim.kill(3, 50))
	sim.tick = 21
	sim.step()
	return [paid, sim.txt.filter(func(x): return x.s.begins_with("+")).map(func(x): return x.s)]

func _init() -> void:
	for t in [1, 3, 4, 5]:
		var r := _break(t)
		_ok("kind %d shows no number: %s" % [t, str(r[1])], r[1].is_empty())
	var g := _break(2)
	_ok("a gold block shows what it paid: %s for %f" % [str(g[1]), g[0]], g[1] == ["+" + Data.fmt(g[0])])
	quit(1 if bad else 0)
