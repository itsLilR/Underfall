extends SceneTree
## Laser counts, skill point steps, and total damage with Twin laser forced to each level
func _init() -> void:
	var sim := Sim.new()
	for g in [0, 3]:
		sim.gear.eq[0] = g
		print("gear piece %d: lasers at twin 0-3 = %s" % [g, str([sim.lances(0), sim.lances(1), sim.lances(2), sim.lances(3)])])
	print("points at 49/50/109/110/180/500/1000/3000 m: ", [49, 50, 109, 110, 180, 500, 1000, 3000].map(func(m): return Sim.points_at(m)))
	quit()
