extends SceneTree
## Pictures the Gear screen with digging slowed right down: -- <folder> --bench

var main: Node
var frames := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	if frames == 5:
		main.sim.front = 1450
		main.sim.fast = 120
		main.sim.marks.assign([1400, 1405, 1410, 1415, 1420, 1425, 1430])
		main.open_screen(2)
	elif frames == 40:
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/notice.png")
		quit()
