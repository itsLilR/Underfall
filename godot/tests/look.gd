extends SceneTree
## The Rock look setting must change the drawn rock: godot -s tests/look.gd -- [folder for pictures]

var main: Node
var frames := 0
var shots := {}

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	if frames == 3:
		main.sim.seed_ = 1234
		for i in 2400:
			main.sim.step()
			if main.sim.picking:
				main.sim.choose(main.sim.fav)
		main.ui.hide_pick()
		main.close()
		main.process_mode = Node.PROCESS_MODE_DISABLED  # the same moment in both pictures
		_look("blocks")
	elif frames == 10:
		_take("blocks")
		_look("smooth")
	elif frames == 17:
		_take("smooth")
		var a: Image = shots.blocks
		var b: Image = shots.smooth
		var other := 0
		for y in a.get_height():
			for x in a.get_width():
				if a.get_pixel(x, y) != b.get_pixel(x, y):
					other += 1
		var part := float(other) / (a.get_width() * a.get_height())
		print("%s: Smooth changes %.1f%% of the picture" % ["ok" if part > 0.05 else "FAILED", part * 100])
		quit(0 if part > 0.05 else 1)

func _look(k: String) -> void:
	main.sim.gear.look = k
	main.view.refresh()

func _take(k: String) -> void:
	shots[k] = root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		shots[k].save_png(args[0] + "/look-" + k + ".png")
