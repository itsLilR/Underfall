extends SceneTree
## Plays on its own and reports every level-up: was the pop-up there, and for how long. -- <picture folder> --bench

var main: Node
var frames := 0
var was := false
var since := 0
var seen := 0
var t0 := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	if frames == 3:
		main.sim.seed_ = 1234
		t0 = Time.get_ticks_msec()
	var p: bool = main.sim.picking
	if p and not was:
		since = Time.get_ticks_msec()
	if p and was and Time.get_ticks_msec() - since > 300 and seen == 0:
		seen = 1
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/natural.png")
	if was and not p:
		print("level ", main.sim.lvl, " at ", (Time.get_ticks_msec() - t0) / 1000, " s: pop-up up for ", Time.get_ticks_msec() - since, " ms, on screen ", main.ui.pick == null)
	if p and main.ui.pick == null:
		print("picking with NO pop-up, open=", main.open)
	was = p
	if Time.get_ticks_msec() - t0 > 75000:
		print("end: level ", main.sim.lvl, " depth ", main.sim.front, " perks ", main.sim.have)
		quit()
