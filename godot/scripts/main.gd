extends Node2D
## Game loop, input, saving and the on-screen controls.

const View := preload("res://scripts/view.gd")
const Sfx := preload("res://scripts/sfx.gd")
const SAVE := "user://save.json"

var sim := Sim.new()
var view := View.new()
var sfx := Sfx.new()
var ui := CanvasLayer.new()
var paused := false
var acc := 0.0
var picked_ms := 0.0  # game time the perk choice has been up
var shown_ms := 0.0
var press = null  # where the finger went down
var save_in := 5.0
var bench := false

var gold_l: Label
var depth_l: Label
var layer_l: Label
var od_bar: ColorRect
var od_l: Label
var xp_bar: ColorRect
var xp_l: Label
var pause_b: Button
var speed_b: Button
var sound_b: Button
var end_b: Button
var weapon_b: Array[Button] = []
var pick_box: Control
var cards := HBoxContainer.new()
var fill_bars: Array[ColorRect] = []
var end_hold := 0.0

func _ready() -> void:
	bench = OS.get_cmdline_user_args().has("--bench")
	if not bench:
		_load()
	view.sim = sim
	add_child(view)
	add_child(sfx)
	add_child(ui)
	sfx.on = bool(sim.gear.snd)
	sim.sound.connect(sfx.ping)
	sim.gold_ting.connect(sfx.ting)
	sim.dealt.connect(_deal)
	_build_ui()

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var q = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if q is Dictionary:
		sim.from_save(q)
	else:
		DirAccess.copy_absolute(SAVE, SAVE + ".unread")  # never just overwrite a save that cannot be read

func _store() -> void:
	if bench:
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(sim.to_save()))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_store()

# ---- loop ----
func _process(delta: float) -> void:
	var ms := delta * 1000.0
	acc = 0.0 if paused else minf(50 * sim.speed, acc + ms * sim.speed)
	while acc >= 16.6:
		acc -= 16.6
		if not sim.picking:
			sim.step()
	if sim.picking and not paused:
		shown_ms += ms
		if sim.gear.pick:
			picked_ms += ms * sim.speed
			var f := cards.get_node_or_null("fav/fill") as ColorRect
			if f:
				f.scale.y = minf(1, picked_ms / sim.pick_ms)
			if picked_ms > sim.pick_ms:
				_choose(sim.fav)
	view.refresh()
	_hud()
	if end_hold > 0 and end_b.button_pressed:
		end_hold += delta
		if end_hold > 1.1:
			end_hold = 0
			sim.end_dive()
			_set_paused(false)
			_store()
	save_in -= delta
	if save_in <= 0:
		save_in = 5.0
		_store()

# ---- input: a tap fires at once; dragging past 9 px aims the beam ----
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if paused or sim.picking:
				return
			var p: Vector2 = view.to_local(e.position)
			press = p
			sim.fire(p.x, p.y + sim.cam)
			if sim.gear.vib:
				Input.vibrate_handheld(50 if sim.taps % 6 == 0 else 28)
		else:
			press = null
			sim.release()
	elif e is InputEventMouseMotion and press != null and not sim.picking:
		var p: Vector2 = view.to_local(e.position)
		if sim.held == null:
			if p.distance_to(press) < 9:
				return
			sim.look = null
		sim.held = p

# ---- controls ----
static func _box(bg: Color, radius := 12, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	return s

func _label(at: Rect2, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = at.position
	l.size = at.size
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else ui).add_child(l)
	return l

func _button(at: Rect2, text: String, bg := Color("1c1219d0"), size := 14) -> Button:
	var b := Button.new()
	b.position = at.position
	b.size = at.size
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, _box(bg.lightened(0.12) if st.contains("pressed") else bg))
	ui.add_child(b)
	return b

func _rect(at: Rect2, col: Color, parent: Node = null) -> ColorRect:
	var r := ColorRect.new()
	r.position = at.position
	r.size = at.size
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else ui).add_child(r)
	return r

func _build_ui() -> void:
	gold_l = _label(Rect2(14, 10, 110, 30), 22, Data.RAR[0][1].lerp(Color.WHITE, 0.6))
	_label(Rect2(14, 38, 110, 18), 13, Color("e2d5cc")).text = "gold"
	depth_l = _label(Rect2(196, 10, 90, 30), 22, Color("fdf1dc"), HORIZONTAL_ALIGNMENT_RIGHT)
	layer_l = _label(Rect2(166, 38, 120, 18), 13, Color("e2d5cc"), HORIZONTAL_ALIGNMENT_RIGHT)
	pause_b = _button(Rect2(100, 13, 36, 40), "II")
	speed_b = _button(Rect2(138, 13, 36, 40), "×1")
	pause_b.pressed.connect(func(): _set_paused(not paused))
	speed_b.pressed.connect(func():
		sim.speed = 1.0 if sim.speed > 1 else 2.0
		speed_b.text = "×%d" % int(sim.speed))
	_rect(Rect2(16, 68, 268, 5), Color(1, 1, 1, 0.11))
	od_bar = _rect(Rect2(16, 68, 0, 5), Color("8ff5ff"))
	od_l = _label(Rect2(0, 75, 300, 16), 12, Color("bfefff"), HORIZONTAL_ALIGNMENT_CENTER)

	_rect(Rect2(12, 498, 276, 20), Color("1c1219e0"))
	xp_bar = _rect(Rect2(12, 498, 0, 20), Color("8450dc"))
	xp_l = _label(Rect2(12, 498, 276, 20), 12, Color("fdf1dc"), HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		var b := _button(Rect2(8 + i * 72, 522, 68, 56), "", Color("1c1219e8"), 13)
		b.pressed.connect(func():
			if sim.buy(i):
				Input.vibrate_handheld(35))
		weapon_b.append(b)
		var f := _rect(Rect2(0, 0, 0, 56), Color(Data.GUNS[i].c, 0.2), b)
		fill_bars.append(f)

	sound_b = _button(Rect2(8, 590, 90, 40), "")
	sound_b.pressed.connect(func():
		sfx.on = not sfx.on
		sim.gear.snd = sfx.on
		_store())
	end_b = _button(Rect2(104, 590, 188, 40), "Hold to end dive", Color("36272f"))
	end_b.button_down.connect(func(): end_hold = 0.001)
	end_b.button_up.connect(func(): end_hold = 0.0)

	pick_box = Control.new()
	pick_box.size = Vector2(300, 640)
	pick_box.visible = false
	ui.add_child(pick_box)
	var dim := _rect(Rect2(0, 62, 300, 578), Color("0b060bcc"), pick_box)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_label(Rect2(0, 170, 300, 40), 30, Color("fdf1dc"), HORIZONTAL_ALIGNMENT_CENTER, pick_box).text = "Level up"
	cards.position = Vector2(9, 220)
	cards.size = Vector2(282, 210)
	cards.add_theme_constant_override("separation", 7)
	pick_box.add_child(cards)

func _set_paused(v: bool) -> void:
	paused = v
	pause_b.text = "▶" if v else "II"

func _hud() -> void:
	gold_l.text = Data.fmt(sim.ore)
	depth_l.text = "%d m" % sim.front
	layer_l.text = Data.LAYERS[sim.layer % 5][0]
	var full := 4.2 + (sim.n("over") + sim.pc(2, 3)) * 1.8
	od_bar.size.x = 268 * clampf(sim.over / full / 100.0 if sim.over else float(sim.charge) / sim.cells_needed(), 0, 1)
	od_l.text = "Overdrive %d s, gold ×2" % ceili(sim.over * 0.0166 / sim.speed) if sim.over else ("Overdrive: %d of %d blue cells" % [sim.charge, sim.cells_needed()] if sim.charge else "")
	xp_bar.size.x = 276 * (1.0 if sim.picking else minf(1, sim.xp / sim.need()))
	xp_l.text = "Level up" if sim.picking else "Level %d: %s / %s XP to next perk" % [sim.lvl, Data.fmt(sim.xp), Data.fmt(sim.need())]
	for i in 4:
		weapon_b[i].text = "%s\nLv %d\n%s" % [Data.GUNS[i].n, sim.guns[i], Data.fmt(sim.price(i))]
		weapon_b[i].modulate = Color.WHITE if sim.ore >= sim.price(i) else Color(0.78, 0.74, 0.76)
		fill_bars[i].size.x = 68 * (minf(1, sim.up_t / maxf(4, sim.upt() / sim.rush)) if i == sim.up_i and sim.gear.auto else 0.0)
	sound_b.text = "Sound on" if sfx.on else "Sound off"
	if pick_box.visible and not sim.picking:
		pick_box.visible = false

func _deal(options: Array) -> void:
	picked_ms = 0
	shown_ms = 0
	press = null
	for c in cards.get_children():
		cards.remove_child(c)
		c.queue_free()
	for d in options:
		var col: Color = Data.RAR[d[3]][1]
		var b := Button.new()
		b.name = "fav" if d[0] == sim.fav and sim.gear.pick else d[0]
		b.custom_minimum_size = Vector2(89, 200)
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, _box(Color("1c1219").lerp(col, 0.26), 18, col, 2))
		if b.name == "fav":
			var f := ColorRect.new()
			f.name = "fill"
			f.color = Color(col, 0.22)
			f.position = Vector2(2, 2)
			f.size = Vector2(85, 196)
			f.scale.y = 0
			f.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(f)
		var box := VBoxContainer.new()
		box.position = Vector2(6, 14)
		box.size = Vector2(77, 176)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 8)
		b.add_child(box)
		for row in [[d[1], 15, Color("fdf1dc")], [Data.perk_text(d[0], sim.n(d[0]), sim), 12, Color("e6dad2")], ["Have %d" % sim.n(d[0]) if sim.n(d[0]) else Data.RAR[d[3]][0], 12, col]]:
			var l := _label(Rect2(0, 0, 77, 0), row[1], row[2], HORIZONTAL_ALIGNMENT_CENTER, box)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 77
			l.text = row[0]
		var key: String = d[0]
		b.pressed.connect(func():
			if shown_ms > 450:  # so a tapping spree can't pick a card by accident
				_choose(key))
		cards.add_child(b)
	pick_box.visible = true

func _choose(k: String) -> void:
	sim.choose(k)
	pick_box.visible = false
