extends SceneTree
## Depth after 5, 10 and 15 minutes on a few seeds: godot --headless -s tests/pace.gd
func _init() -> void:
	for s in [7, 21, 99]:
		var sim := Sim.new()
		sim.rng.seed = s
		sim.seed_ = 1000 + s
		var line := "seed %d:" % s
		for i in 15 * 3600:
			sim.step()
			if sim.picking:
				sim.choose(sim.fav)
			if i % 18000 == 17999:
				line += " %dm(twin %d)" % [sim.front, sim.n("twin")]
		print(line)
	quit()
