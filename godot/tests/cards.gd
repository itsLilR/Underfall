extends SceneTree
## Shows every perk card at each level and reports any that does not fit: godot -s tests/cards.gd -- <folder> --bench
var main: Node
var frames := 0
var jobs: Array = []
var at := 0
var worst := 0.0
var bad := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for l in range(0, 6):
		for i in range(0, Data.DECK.size(), 3):
			jobs.append([l, Data.DECK.slice(i, i + 3)])
	process_frame.connect(_frame)

func _show(j: Array) -> void:
	for d in j[1]:
		main.sim.have[d[0]] = mini(j[0], d[2] - 1)
	main.ui.show_pick(j[1])

func _frame() -> void:
	frames += 1
	if frames < 5:
		return
	if frames % 4 == 1:
		if at < jobs.size():
			_show(jobs[at])
	elif frames % 4 == 0 and at < jobs.size():
		var row: Node = main.ui.pick.get_child(0).get_child(1)
		for b in row.get_children():
			var mc: Control = b.get_child(b.get_child_count() - 1)
			var need: float = mc.get_combined_minimum_size().y
			worst = maxf(worst, need)
			if need > b.size.y + 0.5:
				bad += 1
		at += 1
		if at == jobs.size():
			print("cards checked: %d sets, tallest needs %d of 230, too tall: %d" % [jobs.size(), ceili(worst), bad])
			_show([1, Data.DECK.filter(func(d): return d[0] in ["gold", "shell", "drone"])])
			frames = 1000
			at += 1
	elif at > jobs.size() and frames == 1020:
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/cards.png")
		quit()
