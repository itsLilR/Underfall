extends Node2D
## Game loop, input, saving and which screen is open. The screens themselves are in ui.gd.

const View := preload("res://scripts/view.gd")
const Goals := preload("res://scripts/goals.gd")
const Sfx := preload("res://scripts/sfx.gd")
const SAVE := "user://save.json"

var sim := Sim.new()
var view := View.new()
var sfx := Sfx.new()
var ui := UI.new()
var layer_ := CanvasLayer.new()
var up := Updater.new()
var drawn := 0
var paused := false
var acc := 0.0
var picked_ms := 0.0  # game time the perk choice has been up
var shown_ms := 0.0
var press = null  # where the finger went down
var save_in := 5.0
var bench := false
var touched := false

# 0 dig, 2 gear, 3 away reward, 4 settings, 5 skills, 6 awards, 7 end dive, 8 move save, 9 update, 10 damage,
# 11 warp, 12 dive summary, 13 boss lost, 14 what's new
var open := 0
var rdy := 0
var haul = null
var told = null
var told_at := -100000
var check_tick := 0
var left_at := 0.0
var from_ver := ""

func _ready() -> void:
	bench = OS.get_cmdline_user_args().has("--bench")
	var was := 0.0 if bench else _load()
	Meta.trim_tree(sim)
	view.sim = sim
	add_child(view)
	add_child(sfx)
	add_child(layer_)
	layer_.add_child(ui)
	_fill_screen()
	ui.setup(self)
	ui.paint_speed()  # the button shows the speed the save was left at
	sfx.on = bool(sim.gear.snd)
	volumes()
	sfx.music(bool(sim.gear.mus))
	sim.sound.connect(sfx.ping)
	sim.gold_ting.connect(func(f): if open == 0: sfx.ting(f))
	sim.moment.connect(_moment)
	sim.dealt.connect(_deal)
	sfx.stream(sim.pit(11), 0.3, 0.1, "triangle", 0.0)  # the perk pop-up sounds, made ahead
	sfx.stream(sim.pit(16), 0.4, 0.12, "triangle", 0.0)
	sim.piece_found.connect(_piece)
	_check()
	ui.paint_nav()
	add_child(up)
	up.changed.connect(_update_changed)
	if not bench:
		up.check()
	if int(sim.gear.warp_due):  # closed on the summary: the warp is still to come
		sim.retried = int(sim.gear.warp_due) == 2
		sim.gear.away_due = float(sim.gear.away_due) + was
		_dive_done()
	elif was + float(sim.gear.away_due) > 1.0 / 12:
		var h := was + float(sim.gear.away_due)
		sim.gear.away_due = 0.0
		_away(h)

## A screen longer than the 300 x 640 game would show black bars: use the whole height instead.
## The extra goes under the bottom bar and buttons, which move down to the true bottom.
func _fill_screen() -> void:
	sim.stick_at = Vector2(150, 475)
	var s := Vector2(DisplayServer.window_get_size())
	if s.y * 300.0 <= s.x * 640.0:
		return
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	ui.HT = 360.0 * s.y / s.x
	ui.TOP = floorf((ui.HT - 768.0) / 2.0)
	sim.stick_at.y = ui.HT * 300.0 / 360.0 - 165.0  # just above the level bar on a tall screen

## returns the hours since the save was written
func _load() -> float:
	if not FileAccess.file_exists(SAVE):
		sim.gear.news_seen = Data.VER  # a new install has nothing to catch up on
		return 0.0
	var q = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not q is Dictionary:
		DirAccess.copy_absolute(SAVE, SAVE + ".unread")  # never just overwrite a save that cannot be read
		return 0.0
	sim.from_save(q)
	touched = true
	return (Time.get_unix_time_from_system() * 1000 - float(q.get("seen", Time.get_unix_time_from_system() * 1000))) / 3.6e6 if q.get("dive") else 0.0

func store() -> void:
	# half way through a warp the save from before it is kept, so closing the game warps again
	# rather than coming back with the bosses on the way left behind
	if bench or haul != null or sim.warping:
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(sim.to_save()))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		left_at = Time.get_unix_time_from_system()
		store()
	elif what == NOTIFICATION_APPLICATION_RESUMED and left_at > 0:
		var h := (Time.get_unix_time_from_system() - left_at) / 3600.0
		left_at = 0
		if up.last_check >= 0 and Time.get_ticks_msec() / 1000.0 - up.last_check > 900:
			up.check()
		if h > 1.0 / 12:
			if open in [0, 2, 4, 5, 6]:
				_away(h)
			else:  # paid once back at the game: see _process
				sim.gear.away_due = float(sim.gear.away_due) + h
				store()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if open == 7:
			open_screen(2)
		elif open == 8:
			open_screen(4)
		elif open == 9:
			later()
		elif open == 12:
			keep_digging()
		elif open == 14:
			seen_news()
		elif open == 10 or open in [2, 4, 5, 6]:
			close()
		elif open == 0 and paused:
			set_paused(false)
		elif open == 0:
			store()
			get_tree().quit()

# ---- screens ----
func close() -> void:
	open_screen(0)

func open_screen(o: int) -> void:
	if sim.picking or open == 11 or (open == 3 and haul != null) or (open == 13 and sim.boss_lost):
		return
	if o == 10 and open != 0:
		return
	if open != o:
		ping(6, 0.18, 0.04, true)
	var fresh := open != o
	open = o
	press = null
	sim.drop_stick()
	sim.held = null
	sim.quiet = open in [2, 4, 5, 6]
	ui.close_screen()
	ui.hide_toast()
	match o:
		2:
			ui.gear_tab = 0
			ui.view_k = int(sim.gear.eq[ui.sel])
			ui.show_gear()
		4: ui.show_settings()
		5: ui.open_tree()
		6:
			_check()
			ui.show_awards(0)
		7: ui.show_end()
		13: ui.show_lost()
		14: ui.show_news()
		8: ui.show_move()
		9: ui.show_update()
		10: ui.show_damage()
	if fresh and ui.screen:
		ui.appear(ui.screen)
	ui.paint_nav()

func _away(h: float, sample := false) -> void:
	haul = Meta.haul(sim, h, sample)
	open = 3
	sim.drop_stick()
	sim.held = null
	sim.quiet = false
	ui.hide_pick()
	ui.show_away(haul)
	ui.paint_nav()

func collect() -> void:
	if haul == null:
		return
	touched = true
	sim.gear.parts += haul.parts
	sim.xp += haul.xp
	sim.xp_t = 8
	sim.stat("ore", haul.ore)
	sim.stat("coin2", sim.seen(haul.ore))
	sim.stat("hours", haul.h)
	for i in 24:
		var a := i / 24.0 * TAU
		sim.loot.append({"x": sim.ship.x + cos(a) * 60, "y": sim.ship.y + sin(a) * 60, "a": cos(a) * 0.8, "b": sin(a) * 0.8, "l": 0, "s": 3.6, "v": haul.ore / 24, "c": Color("ffd98a")})
	haul = null
	chord(4, 0.07)
	close()
	if sim.picking:
		_deal(sim.options)
	store()

func end_dive() -> void:
	sum_prev = sim.gear.sum.duplicate()
	var now := {"depth": sim.front, "rocks": int(sim.gear.st.rock) - sim.rock0 if sim.rock0 >= 0 else -1, "bolts": sim.scrap(), "boost": sim.gain(), "record": sim.front > int(sim.gear.best0)}
	sim.end_dive()
	sim.gear.sum = now
	sim.gear.warp_due = 2 if sim.retried else 1
	set_paused(false)
	_dive_done()
	sfx.cue("best" if now.record else "end")
	store()

## the summary of the dive just ended; the warp waits for Keep digging
func _dive_done() -> void:
	open = 12
	press = null
	sim.drop_stick()
	sim.held = null
	sim.quiet = true
	ui.hide_toast()
	ui.show_summary(sim.gear.sum, sum_prev)
	ui.paint_nav()

func keep_digging() -> void:
	if int(sim.gear.warp_due):
		_warp_start()
	else:
		close()


# ---- time warp: a new dive skips the part where the drill flies down ----
var sum_prev := {}  # the dive before the one just ended, for the summary
const WARP_WINDOW := 600  # ticks between speed checks (10 s of digging)
const WARP_MAX := 36000   # never skip more than 10 minutes of digging
const WARP_S := 5.0       # how long the warp screen shows
var warp_s := 0.0
var warp_done := false
var warp_jumped := false
var warp_ticks := 0
var warp_from := 0

func _warp_start() -> void:
	open_screen(0)
	open = 11
	warp_ticks = 0
	warp_from = 0
	sim.held = null
	sim.quiet = true
	sim.warping = true
	warp_s = 0.0
	warp_done = false
	# a boss from last dive is where the warp stops: nothing to dig behind the screen
	if sim.retried:  # a retry is already where it starts
		warp_done = true
		warp_jumped = sim.front > 0
	else:
		warp_done = sim.boss_jump()
		warp_jumped = warp_done or sim.warp_jump()
	sim.gear.warp_due = 0  # a save made from here on must not warp a second time
	warp_from = sim.front
	ui.show_warp()
	sfx.cue("warp")

## digs on behind the warp screen until a window is slower than Sim.FAST. It is always over after
## WARP_S, wherever it has got to; the next warp carries on from there
func _warp(delta: float) -> void:
	warp_s += delta
	var t0 := Time.get_ticks_msec()
	while not warp_done and Time.get_ticks_msec() - t0 < 24:
		sim.step()
		warp_ticks += 1
		if warp_ticks % WARP_WINDOW == 0:
			var pace := (sim.front - warp_from) * 3600 / WARP_WINDOW
			warp_from = sim.front
			warp_done = (pace < Sim.FAST and warp_ticks >= WARP_WINDOW * 2) or warp_ticks >= WARP_MAX
	var nothing := warp_done and not warp_jumped and sim.front < 100
	if nothing or warp_s >= WARP_S:
		_warp_end()
		return
	ui.warp_frame(warp_s, sim.front)

func _warp_end() -> void:
	sim.quiet = false
	sim.warping = false
	if not sim.start_boss and not sim.retried:  # a boss warp or retry leaves the ordinary warp's record alone
		sim.warp_done_at()
		sim.warp_note()
	sfx.cue("land")
	buzz(60)
	sim.txt = []
	sim.banner_text = "%d m" % sim.front
	sim.note = "Try again" if sim.retried else "Warped ahead"
	sim.banner = 110
	open = 0
	ui.close_screen()
	ui.paint_nav()
	store()

# ---- sound and buzz ----
func ping(i: int, d: float, v: float, sine := false) -> void:
	sfx.ping(sim.pit(i), d, v, "sine" if sine else "triangle", 0)

func chord(count: int, v: float) -> void:
	for i in count:
		get_tree().create_timer(i * 0.08).timeout.connect(func(): ping(9 + i * 2, 0.4, v, true))

## the Settings sliders have moved
func volumes() -> void:
	sfx.vol = float(sim.gear.vol_snd)
	sfx.music_vol = float(sim.gear.vol_mus)

func _moment(k: String) -> void:
	if k == "lost":
		sfx.dying = true  # the fight tune runs down with the drill
	sfx.cue(k)

## the tune that fits: none while the drill is lost, a boss goes up or the ship warps
func _mood() -> void:
	if open == 11 or sim.boss_lost or sim.boom != null:
		sfx.mood(Sfx.HUSH)
	elif open == 12:
		sfx.mood(Sfx.DIG, true)
	else:
		sfx.mood(Sfx.FIGHT if sim.boss_at else Sfx.DIG)

func buzz(ms: int) -> void:
	if sim.gear.vib:
		Input.vibrate_handheld(ms)

func set_paused(v: bool) -> void:
	paused = v
	ui.paint_pause()

const SPEEDS := [1.0, 1.5, 2.0]

func toggle_speed() -> void:
	sim.speed = SPEEDS[(SPEEDS.find(sim.speed) + 1) % SPEEDS.size()]
	ui.paint_speed()

# ---- awards and crates ----
func claim(k: String) -> int:
	var q := Meta.pay(sim, k, Meta.ready(sim, k))
	var c := Meta.claim(sim, k)
	if c:
		chord(3, 0.06)
		buzz(35)
		sim.txt.append({"x": clampf(sim.ship.x, 80, 220), "y": sim.ship.y + 100, "l": 110, "s": "+" + q, "c": Color("ffe3b0"), "big": false})
		_check()
		store()
	return c

## twice a second: count the day, count what is ready, and mention a newly reached one now and then
func _check() -> void:
	var day := Time.get_date_string_from_system()
	if str(sim.gear.day) != day:
		sim.gear.day = day
		sim.stat("days")
	Goals.ensure(sim, day)
	var line := 0
	for q in Goals.check(sim):
		line += 1
		sim.txt.append({"x": 150.0, "y": sim.ship.y + 92 + line * 16, "l": 120, "s": "%s %s" % ["Daily done:" if q.daily else "Mission:", q.pay], "c": Color("a9e08a"), "big": false})
		if not sim.quiet:
			chord(4 if q.daily else 3, 0.06)
			buzz(35)
		Goals.ensure(sim, day)
		store()
	rdy = 0
	var now := {}
	var hit := ""
	for k in Meta.feat_keys():
		var c := Meta.ready(sim, k)
		if not c:
			continue
		rdy += c
		var id: String = k + str(Meta.got(sim, k) + c)
		now[id] = true
		if told != null and not told.has(id):
			hit = k
	if hit != "" and open == 0 and sim.tick - told_at > 1800 * sim.speed and not ui.toast.visible:
		told_at = sim.tick
		ping(11, 0.45, 0.06, true)
		var z: Dictionary = ui.data.feats[hit]
		var key := hit
		ui.tell("Achievement", z.n, Meta.desc(key, Meta.goal(key, Meta.got(sim, key) + Meta.ready(sim, key) - 1)), Color(z.c), z.i, "Collect", 6.0, func(): claim(key))
	told = now

func _piece(slot: int, k: int) -> void:
	if open != 2:
		ui.sel = slot
	var z: Array = ui.data.slots[slot].it[k]
	var worn: Array = ui.data.slots[slot].it[int(sim.gear.eq[slot])]
	if int(z[2]) > int(worn[2]) and open == 0:
		ui.tell("New %s piece, %s" % [ui.data.slots[slot].n.to_lower(), str(Data.RAR[int(z[2])][0]).to_lower()], z[0], z[1], Color(Data.piece_colour(slot, k)), z[4] if z.size() > 4 else ui.data.slots[slot].i, "Use it", 8.0, func():
			sim.gear.eq[slot] = k
			sim.fresh.erase(slot * 8 + k)
			ping(12, 0.35, 0.08, true)
			store())
	else:
		sim.txt.append({"x": clampf(sim.ship.x, 80, 220), "y": sim.ship.y + 100, "l": 110, "s": "Crate: %s" % z[0], "c": Color("ffe3b0"), "big": false})
	store()

# ---- perks ----
func _deal(options: Array) -> void:
	picked_ms = 0
	shown_ms = 0
	press = null
	sim.drop_stick()
	if open == 10:
		close()
	ui.show_pick(options)

func tap_perk(k: String) -> void:
	if shown_ms > 450:  # so a tapping spree can't pick a card by accident
		touched = true
		_choose(k)

func _choose(k: String) -> void:
	sim.choose(k)
	ui.hide_pick()

# ---- updates ----
## what a pop-up would offer: the newer APK first, otherwise the downloaded game update
func offer() -> String:
	if not up.app.is_empty():
		return "app " + str(up.app.name)
	return "game " + up.ver if up.status == "new" else ""

func _update_changed() -> void:
	if open == 9:
		ui.show_update()
	elif open == 4:
		ui.show_settings()

func seen_news() -> void:
	sim.gear.news_seen = Data.VER
	close()
	store()

func later() -> void:
	up.later(offer())
	close()

## start again, so boot.gd can swap the downloaded update in
func restart() -> void:
	store()
	OS.set_restart_on_exit(true)
	get_tree().quit()

# ---- loop ----
func _process(delta: float) -> void:
	_mood()
	if open == 11:
		_warp(delta)
		return
	var ms := delta * 1000.0
	# a perk card drops the drag: pick it up again if the finger is still down
	if drag_at != null:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			drag_at = null
		elif sim.held == null and not sim.picking and open == 0 and not paused:
			sim.held = drag_at
	sim.pinned = (press != null or sim.stick != null) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if sim.stick != null and (open != 0 or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		sim.drop_stick()
	var running := not paused and open in [0, 2, 4, 5, 6]
	acc = minf(50 * sim.speed, acc + ms * sim.speed) if running else 0.0
	while acc >= 16.6:
		acc -= 16.6
		if not sim.picking:
			sim.step()
			if sim.tick - check_tick >= 30:
				check_tick = sim.tick
				_check()
	if sim.picking and not paused and open == 0:
		shown_ms += ms
		if sim.gear.pick:
			picked_ms += ms  # real time: a faster game gives you no less time to read
			ui.pick_progress(picked_ms / sim.pick_ms)
			if picked_ms > sim.pick_ms:
				_choose(sim.fav)
	drawn += 1
	if drawn == 120:
		up.started()
	# time away that found a screen in the way
	if open == 0 and not sim.picking and float(sim.gear.away_due) > 1.0 / 12:
		var h := float(sim.gear.away_due)
		sim.gear.away_due = 0.0
		_away(h)
	if sim.boss_lost and sim.lost_t >= Sim.DIE_SHOW and open != 13 and open != 11 and open != 3 and not sim.picking:
		open_screen(13)
	# once after an update, when nothing else is waiting
	if open == 0 and not paused and drawn > 30 and not sim.picking and not bench and str(sim.gear.news_seen) != Data.VER:
		open_screen(14)
	if open == 0 and not paused and drawn > 60 and not sim.picking and offer() != "" and not up.was_later(offer()):
		open_screen(9)
	if open == 0 or open == 10:
		view.refresh()
	ui.update_hud(delta)
	save_in -= delta
	if save_in <= 0:
		save_in = 5.0
		store()

# ---- input: a tap fires at once; dragging past 9 px aims the beam; the joystick steers it while held ----
var drag_at = null  # where the dragging finger last was

func _on_stick(p: Vector2) -> bool:
	return sim.gear.aim == "stick" and absf(p.x - sim.stick_at.x) <= Sim.STICK_R + 25.0 and absf(p.y - sim.stick_at.y) <= 34.0

## the knob sits under the thumb, and its place is the beam's angle
func _turn(p: Vector2) -> void:
	var knob := clampf(p.x - sim.stick_at.x, -Sim.STICK_R, Sim.STICK_R)
	sim.stick = {"angle": knob / Sim.STICK_R * Sim.STICK_MOST}
	sim.look = null

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if paused or sim.picking or open != 0:
				return
			var p: Vector2 = view.to_local(e.position)
			if sim.tap_cap(p) or sim.tap_slot(p) or sim.tap_wisp(p):  # a tap on a power-up leaves the aim alone
				return
			press = p
			drag_at = null
			touched = true
			if _on_stick(p):  # the joystick steers and nothing else: no shot, no jump of the aim
				_turn(p)
				return
			sim.fire(p.x, p.y + sim.cam)
			buzz(50 if sim.taps % 6 == 0 else 28)
		else:
			press = null
			drag_at = null
			if sim.stick != null:
				sim.drop_stick()
			else:
				sim.release()
	elif e is InputEventScreenTouch and e.pressed and e.index > 0:  # a second finger, while the first is aiming
		if not paused and not sim.picking and open == 0:
			var p: Vector2 = view.to_local(e.position)
			if not sim.tap_cap(p) and not sim.tap_slot(p):
				sim.tap_wisp(p)
	elif e is InputEventMouseMotion and press != null and not sim.picking:
		var p: Vector2 = view.to_local(e.position)
		if sim.stick != null:
			_turn(p)
			return
		if sim.held == null:
			if p.distance_to(press) < 9:
				return
			sim.look = null
		sim.held = p
		drag_at = p

# ---- moving a save: the same base64 text as the HTML version ----
func save_code() -> String:
	return Marshalls.utf8_to_base64(JSON.stringify(sim.to_save()))

const SAVE_NAME := "underfall-save.txt"

func can_pick_files() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)

## the system's own file picker; "then" gets a line to show, and the save found when loading
func pick_save(saving: bool, then: Callable) -> void:
	var done := func(ok: bool, paths: PackedStringArray, _filter: int):
		if ok and paths.size():
			_picked.call_deferred(saving, paths[0], then)
	DisplayServer.file_dialog_show("Save" if saving else "Load", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), SAVE_NAME if saving else "", false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if saving else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.txt;Underfall save;text/plain"]), done)

func _picked(saving: bool, path: String, then: Callable) -> void:
	if open != 8 or not then.is_valid():
		return
	if saving:
		then.call("Saved to the file." if write_save_file(path) else "Couldn't write that file. Try another place, or use a code.", null)
		return
	var q = read_code(FileAccess.get_file_as_string(path))
	then.call("That file isn't an Underfall save." if q == null else "Best %d m, %d bolts. This replaces the save here." % [int(q.get("best", 0)), int(q.get("parts", 0))], q)

func write_save_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var code := save_code()
	f.store_string(code)
	f.close()
	return FileAccess.get_file_as_string(path) == code

func read_code(text: String):
	var clean := text.strip_edges().replace("\n", "").replace(" ", "")
	if clean == "":
		return null
	var raw := Marshalls.base64_to_utf8(clean)
	var json := JSON.new()
	if raw == "" or json.parse(raw) != OK or not json.data is Dictionary:
		return null
	var q: Dictionary = json.data
	if int(q.get("v", 0)) != 2:
		return null
	for k in ["lv", "eq", "own"]:
		if not q.get(k) is Array or q[k].size() != 4:
			return null
	return q

func load_code(q: Dictionary) -> void:
	DirAccess.copy_absolute(SAVE, SAVE + ".before-load")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(q))
		f.close()
		bench = true  # stop anything else writing before the reload
		get_tree().reload_current_scene.call_deferred()
		if OS.get_cmdline_user_args().has("--bench"):
			return
