extends SceneTree
## Headless check of the rules: godot --headless -s tests/sim_test.gd -- <minutes>

func _init() -> void:
	var minutes := float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() else 2.0
	var sim := Sim.new()
	sim.rng.seed = 7
	sim.seed_ = 1234
	var t0 := Time.get_ticks_usec()
	var ticks := int(minutes * 3600)
	var stuck_in_rock := 0
	for i in ticks:
		sim.step()
		if sim.picking:
			sim.choose(sim.fav)
		if sim.in_rock(sim.ship.x, sim.ship.y):
			stuck_in_rock += 1
		if i % 3600 == 3599:
			print("min %d: depth %d, gold %s, weapons %s, perk level %d, perks %s" % [(i + 1) / 3600, sim.front, Data.fmt(sim.ore), str(sim.guns), sim.lvl, str(sim.have)])
	print("ms per tick: %.3f, ticks in rock: %d" % [(Time.get_ticks_usec() - t0) / 1000.0 / ticks, stuck_in_rock])
	var saved = JSON.parse_string(JSON.stringify(sim.to_save()))
	var again := Sim.new()
	again.from_save(saved)
	print("save round trip ok: ", again.front == sim.front and again.guns == sim.guns and again.seed_ == sim.seed_)
	sim.end_dive()
	print("after end dive: depth %d, boost %s%%, bolts %d" % [sim.front, str(sim.gear.pow), int(sim.gear.parts)])
	quit()
