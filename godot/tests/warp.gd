extends SceneTree
## Starts a warp and checks its streaks and rings are really on screen, not behind the night sky:
## godot --fixed-fps 60 -s tests/warp.gd -- <folder for pictures> --bench   (needs a window or xvfb)

var main: Node
var out := ""
var f := 0
var bad := 0

func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

## how many of the sampled points are brighter than the night sky ever is
func _lit(img: Image) -> int:
	var n := 0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			if img.get_pixel(x, y).get_luminance() > 0.5:
				n += 1
	return n

func _frame() -> void:
	f += 1
	if f == 10:
		main.sim.gear.warp = {"front": 800, "ore": 0.0, "xp": 0.0, "lvl": 1, "charge": 0.0, "g": main.sim.guns.duplicate(), "have": main.sim.have.duplicate()}
		main._warp_start()
	elif f in [70, 130, 190, 250]:
		var img := root.get_texture().get_image()
		if out != "" and not out.begins_with("--"):
			img.save_png("%s/warp-%d.png" % [out, f])
		if f == 190:
			_ok("the warp is still running", main.sim.warping)
			var fx := _lit(img)
			main.ui.warp_fx.visible = false
			await process_frame
			await process_frame
			var bare := _lit(root.get_texture().get_image())
			main.ui.warp_fx.visible = true
			print("bright points: %d with the effect, %d without" % [fx, bare])
			_ok("the streaks show over the night sky", fx > bare + 200)
	elif f == 360:
		_ok("the warp ended by itself", not main.sim.warping and main.ui.screen == null)
		quit(1 if bad else 0)
