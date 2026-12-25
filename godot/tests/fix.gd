extends SceneTree
## Perks after everything is maxed, beams that miss, Skills width, then two pictures: godot -s tests/fix.gd -- <folder> --bench
var main: Node
var frames := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	var s: Sim = main.sim
	var out: String = OS.get_cmdline_user_args()[0]
	if frames == 3:
		s.seed_ = 1234
		for i in 36000:
			s.step()
			if s.picking:
				s.choose(s.fav)
		for d in Data.DECK:
			s.have[d[0]] = d[2]
		var lv := s.lvl
		var bolts := float(s.gear.parts)
		var seen := {}
		for i in 60:
			s.xp = s.need()
			s.picking = false
			s.deal()
			seen[s.fav] = true
			s.choose(s.fav)
		print("after all maxed: levels %d -> %d, picked %s, power %d riches %d cache %d, bolts +%d" % [lv, s.lvl, str(seen.keys()), s.n("power"), s.n("riches"), s.n("cache"), int(s.gear.parts - bolts)])
		var miss := 0
		var total := 0
		for i in 3600:
			s.step()
			if s.picking:
				s.choose(s.fav)
			if i % 6 == 0:
				for e in s.fan(7):
					total += 1
					if not e.has("c"):
						miss += 1
		print("auto beams that hit nothing: %d of %d" % [miss, total])
		main.ui.hide_pick()
		s.xp = 0.0
	elif frames == 60:
		root.get_texture().get_image().save_png(out + "/dig_fix.png")
		main.ui.tv = "s3"
		s.gear.tree["s1"] = 1
		s.gear.tree["s2"] = 1
		s.gear.tree["s3"] = 1
		main.open_screen(5)
	elif frames == 70:
		main.ui.tv = "s3"
		main.ui.show_tree()
	elif frames == 90:
		root.get_texture().get_image().save_png(out + "/tree_fix.png")
		quit()
