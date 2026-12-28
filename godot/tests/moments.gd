extends SceneTree
## Plays every big moment and checks the cue, the tune and the volume sliders:
## godot --fixed-fps 60 -s tests/moments.gd -- --bench   (needs a window or xvfb: it uses real input events)

var main: Node
var f := 0
var heard: Array = []
var bad := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _ok(what: String, good: bool) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += 0 if good else 1

## the last cue tune started (whether it still plays depends on the real clock, not on the frames)
func _cue() -> String:
	for k in main.sfx.cue_streams:
		if main.sfx.cue_tune.stream == main.sfx.cue_streams[k]:
			return k
	return ""

func _state() -> String:
	var s = main.sfx
	return "cue %s, dig %.2f, fight %.2f, pitch %.2f" % [_cue(), s.gain[0], s.gain[1], s.tunes[1].pitch_scale]

func _find(n: Node, text: String) -> Label:
	for c in n.get_children():
		if c is Label and c.text == text:
			return c
		var got := _find(c, text)
		if got:
			return got
	return null

func _mouse(p: Vector2, kind: int) -> void:  # 1 down, 0 move, -1 up
	var e: InputEventMouse
	if kind == 0:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = kind == 1
	e.position = root.get_final_transform() * p
	Input.parse_input_event(e)

var spot := Vector2.ZERO

func _bar(title: String) -> Rect2:
	var row := _find(main.ui.screen, title).get_parent().get_parent()
	return (row.get_child(1).get_child(0) as Control).get_global_rect()

func _frame() -> void:
	f += 1
	var sim = main.sim
	var s = main.sfx
	match f:
		3:
			sim.gear.pick = true
			sim.gear.auto = true
			s.on = true
			s.music(true)
		120:
			_ok("digging tune plays: " + _state(), s.gain[0] == 1.0 and s.gain[1] == 0.0)
			sim.seed_ = 1234
			sim.quiet = true
			sim.warping = true  # dig to just above a boss without a fight
			while sim.front < 505:
				sim.step()
				if sim.picking:
					sim.choose(sim.fav)
			sim.quiet = false
			sim.warping = false
			main.ui.hide_pick()
		150:
			_ok("boss: " + _state(), sim.boss_at > 0 and _cue() == "boss" and s.gain[0] == 0.0)
		240:
			_ok("fight tune: " + _state(), s.gain[1] == 1.0)
			sim.boss_hp = 0.0
		270:
			_ok("quiet while it blows: " + _state(), sim.boom != null and s.gain[1] == 0.0 and _cue() == "boss")
		320:
			_ok("boss broken: " + _state(), _cue() == "win" and s.cue_fx.stream == s.cue_streams.boom)
		620:
			_ok("digging tune is back: " + _state(), s.gain[0] == 1.0)
			sim.quiet = true
			sim.warping = true
			while sim.front < 1005:  # the second boss, so the retry has a first one to warp to
				sim.step()
				if sim.picking:
					sim.choose(sim.fav)
			sim.quiet = false
			sim.warping = false
			main.ui.hide_pick()
		740:
			_ok("second fight: " + _state(), s.gain[1] == 1.0)
			sim.boss_t = int(sim.boss_time()) + 10
		755:
			_ok("drill lost, tune runs down: " + _state(), sim.boss_lost > 0 and s.gain[1] < 1.0 and s.tunes[1].pitch_scale < 1.0)
		790:
			_ok("strike: " + _state(), _cue() == "lose")
		920:
			_ok("lost screen is silent: " + _state(), main.open == 13 and s.gain[1] == 0.0 and s.gain[0] == 0.0)
			main.end_dive()
		930:
			_ok("dive ends: " + _state(), main.open == 12 and _cue() in ["end", "best"])
		1200:
			_ok("soft tune on the summary: " + _state(), is_equal_approx(s.gain[0], s.M_SOFT))
			main.keep_digging()
		1230:
			_ok("warp: " + _state(), main.open == 11 and _cue() == "warp" and s.gain[0] == 0.0)
		1520:
			_ok("arrived: " + _state(), main.open == 0 and _cue() == "land")
		1700:
			_ok("digging tune again: " + _state(), s.gain[0] == 1.0)
			s.on = false
			s.cue_fx.stop()
			s.cue("boom")
			_ok("effects off: no blast", not s.cue_fx.playing)
			s.cue("win")
			_ok("effects off, music on: the fanfare still plays", _cue() == "win")
			s.music(false)
			s.cue_tune.stop()
			s.cue("win")
			_ok("both off: silence", not s.cue_tune.playing and not s.tunes[0].playing)
			sim.picking = false
			main.ui.hide_pick()
			main.open = 0
			main.open_screen(4)
		1730:
			var r := _bar("Effects")
			spot = r.position + Vector2(r.size.x * 0.3, r.size.y / 2)
			_mouse(spot, 1)
		1732:
			_mouse(spot + Vector2(10, 0), 0)
		1734:
			_mouse(spot + Vector2(r_w() * 0.8, 0), 0)
		1736:
			_mouse(spot + Vector2(r_w() * 0.8, 0), -1)
		1740:
			_ok("dragging Effects past the end sets 100%% and switches it on (%s, %s)" % [sim.gear.vol_snd, sim.gear.snd], sim.gear.vol_snd == 1.0 and sim.gear.snd and s.vol == 1.0)
			var r := _bar("Music")
			spot = r.get_center()
			_mouse(spot, 1)
		1742:
			_mouse(spot + Vector2(0, -40), 0)
		1744:
			_mouse(spot + Vector2(0, -40), -1)
		1750:
			_ok("an up and down drag leaves Music alone (%s)" % sim.gear.vol_mus, sim.gear.vol_mus == 0.7 and not sim.gear.mus)
			spot = _bar("Music").get_center()
			_mouse(spot, 1)
		1752:
			_mouse(spot, -1)
		1760:
			_ok("a tap sets Music (%s) and leaves Effects at 100%%" % sim.gear.vol_mus, sim.gear.vol_mus == 0.5 and sim.gear.mus and s.tunes.size() == 2 and sim.gear.vol_snd == 1.0)
			var again := Sim.new()
			again.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
			_ok("volumes are saved", again.gear.vol_mus == 0.5 and again.gear.vol_snd == 1.0)
			print("all good" if bad == 0 else "%d wrong" % bad)
			quit(bad)

func r_w() -> float:
	return _bar("Effects").size.x
