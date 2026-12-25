extends SceneTree
## When End dive is recommended: godot --headless -s tests/rule.gd
func _init() -> void:
	for c in [[1750, 200], [1750, 9], [500, 11], [500, 9], [250, 5]]:
		var sim := Sim.new()
		sim.front = c[0]
		sim.fast = 1002
		sim.marks.assign([0, 0, 0, 0, 0, 0, c[1]])
		print("%d m at %d m a minute: %s" % [c[0], c[1], "recommended" if Meta.recommend(sim) else "not yet"])
	quit()
