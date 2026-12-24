extends SceneTree
## Plays for a bit, then saves a picture of every screen: godot -s tests/shot.gd -- <folder> --bench

var main: Node
var out := ""
var steps: Array = []
var frames := 0

func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	steps = [
		["", func():
			main.sim.seed_ = 1234
			for i in 7200:
				main.sim.step()
				if main.sim.picking:
					main.sim.choose(main.sim.fav)
			main.ui.hide_pick()],
		["dig", func(): pass],
		["gear", func(): main.open_screen(2)],
		["tree", func(): main.open_screen(5)],
		["awards", func(): main.open_screen(6)],
		["settings", func(): main.open_screen(4)],
		["move", func(): main.open_screen(8)],
		["end", func():
			main.open_screen(4)
			main.open_screen(2)
			main.open_screen(7)],
		["damage", func():
			main.close()
			main.open_screen(10)],
		["away", func():
			main.close()
			main._away(3.0, true)],
		["pick", func():
			main.collect()
			main.sim.picking = false
			main.ui.hide_pick()
			main.sim.xp = main.sim.need()
			main.sim.deal()],
	]
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	if frames % 20 == 0:
		var i := frames / 20 - 1
		if i > 0 and steps[i][0] != "":
			root.get_texture().get_image().save_png(out + "/" + steps[i][0] + ".png")
		if i + 1 < steps.size():
			steps[i + 1][1].call()
		else:
			quit()
	elif frames == 3:
		steps[0][1].call()
