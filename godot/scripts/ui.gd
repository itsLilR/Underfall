class_name UI
extends Control
## Every screen, laid out with the same sizes and colours as the HTML version's CSS.
## It works in a 360 x 768 space (CSS pixels on a phone) and is scaled onto the 300 x 640 game.

const WD := 360.0
const Goals := preload("res://scripts/goals.gd")
var HT := 768.0  # taller on a screen longer than 300:640, see main.gd
var TOP := 0.0  # half the extra height: keeps the top clear of the camera
const INK := Color("fdf1dc")
const SOFT := Color("b9b0ad")
const PANEL := Color("2c1f29")
const BG := Color("1d131b")
const GOLD := Color("ffd08a")
const GO := Color("ffc27a")
const DARK := Color("33200a")
const GREEN := Color("a9e08a")
const DSRC := [["Laser", "ffb057"], ["Arc", "8ff5ff"], ["Mortar", "ff7a55"], ["Drones", "c9f27b"], ["Explosions", "ff5a7a"], ["Falling rock", "c9a2ff"]]

const COIN := '<circle cx="10" cy="10" r="8.5" fill="#ffc83d" stroke="#8f5a14" stroke-width="2"/><circle cx="10" cy="10" r="4.5" fill="none" stroke="#c98a1c" stroke-width="1.8"/>'
const BOLT := '<path d="M10 1.5l7.4 4.2v8.6L10 18.5l-7.4-4.2V5.7z" fill="#ffd08a"/><circle cx="10" cy="10" r="3.6" fill="#1d131b"/>'

var m  # main.gd
var sim: Sim
var data: Dictionary
var fonts := {}
var svgs := {}

# dig screen
var hud := Control.new()
var gold_l: Label
var depth_l: Label
var layer_l: Label
var od_fill: Panel
var od_l: Label
var pz: Button
var pz_icon: TextureRect
var x2: Button
var x2_l: Label
var db: Button
var xp_clip: Panel
var xp_fill: Panel
var xp_l: Label
var cards_w: Array = []
var nav := Control.new()
var tabs: Array = []
var screen: Control  # the open menu or pop-up
var pick: Control
var pick_fill: Panel
var toast: PanelContainer
var toast_t := 0.0
var toast_do: Callable

# menu state
var sel := 0
var view_k := 0
var tv := "b1"
var show_picked := false  # the next tree page scrolls to the picked skill
var scroll_was := 0
var award_tab := 0     # the Awards page: 0 missions, 1 achievements, 2 boss log, 3 records
var goal_bar: Button    # the next mission, on the dig screen
var goal_l: Label
var goal_n: Label
var goal_fill: Panel
var sure := false
var refresh_screen: Callable
var live_key := ""
var live_t := 0.0

# ---- building blocks ----
func font(weight := 400, pixel := false) -> Font:
	var key := str(weight)  # one typeface everywhere; "pixel" is kept so older calls still read
	if not fonts.has(key):
		var f := FontVariation.new()
		f.base_font = load("res://fonts/Rubik.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		var fall: Array[Font] = [ThemeDB.fallback_font]
		f.fallbacks = fall  # for arrows the two fonts lack
		fonts[key] = f
	return fonts[key]

static func box(bg: Color, radius := 12.0, border := Color(0, 0, 0, 0), bw := 0, pad := Vector4(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(radius))
	s.corner_detail = 6
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	if bw == 0 and radius >= 10 and bg.a > 0.5:  # a card: a thin light edge and a soft shadow lift it
		if bg.is_equal_approx(GO):  # the main buttons get a thicker lower edge, like a block
			s.border_color = GO.darkened(0.3)
			s.border_width_bottom = 4
		else:
			s.border_color = Color(1, 1, 1, 0.07)
			s.set_border_width_all(1)
			s.shadow_color = Color(0, 0, 0, 0.25)
			s.shadow_size = 3
			s.shadow_offset = Vector2(0, 2)
	return s

func lbl(text: String, size := 15, col := INK, weight := 400, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false, pixel := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", font(weight, pixel))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 10
	return l

func svg(body: String, vw: float, vh: float, size: Vector2) -> TextureRect:
	var key := "%s %s" % [body, size]
	if not svgs.has(key):
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [size.x * 4, size.y * 4, vw, vh, body])
		img.generate_mipmaps()
		svgs[key] = ImageTexture.create_from_image(img)
	var t := TextureRect.new()
	t.texture = svgs[key]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = size
	t.size = size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## a line drawing from the HTML version (52 x 52 box)
func icon(d: String, col: Color, px: float, width := 3.6) -> TextureRect:
	return svg('<path d="%s" fill="none" stroke="#%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % [d, col.to_html(false), width], 52, 52, Vector2(px, px))

static func at(c: Control, x: float, y: float, w: float, h: float) -> Control:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c

func panel(style: StyleBox) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func vbox(gap := 0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v

func hbox(gap := 0) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v

static func add(parent: Node, kids: Array) -> Node:
	for k in kids:
		parent.add_child(k)
	return parent

static func grow(c: Control, ratio := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c

static func center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c

## a button whose face is whatever is put inside it
func button(style: StyleBox, on_press: Callable = Callable(), inner: Control = null, pad := Vector4(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	restyle(b, style)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	b.button_down.connect(func(): _squash(b, 0.95))
	b.button_up.connect(func(): _squash(b, 1.0))
	if inner:
		var mc := MarginContainer.new()
		for s in [["left", pad.x], ["top", pad.y], ["right", pad.z], ["bottom", pad.w]]:
			mc.add_theme_constant_override("margin_" + s[0], int(s[1]))
		mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mc.add_child(inner)
		b.add_child(mc)
		mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# the height follows the text both ways: it is only known once the width is
		var fit := func():
			if not b.has_meta("base"):
				b.set_meta("base", b.custom_minimum_size.y)
			b.custom_minimum_size.y = maxf(b.get_meta("base"), mc.get_combined_minimum_size().y)
		mc.minimum_size_changed.connect(fit)
		fit.call_deferred()
	return b

static func _squash(b: Button, to: float) -> void:
	if b.is_inside_tree():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2.ONE * to, 0.07)

static func restyle(b: Button, style: StyleBox) -> void:
	for st in ["normal", "hover", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, style)
	var down := style.duplicate() as StyleBoxFlat
	if down:
		down.bg_color = down.bg_color.lightened(0.1)
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, down if down else style)

## the big orange or dark buttons, with an optional small second line
func go(title: String, small := "", on_press: Callable = Callable(), enabled := true, sub := false, h := 44.0) -> Button:
	var v := vbox()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var bg: Color = Color("36272f") if sub or not enabled else GO
	var fg: Color = SOFT if not enabled else (INK if sub else DARK)
	v.add_child(lbl(title, 15, fg, 600 if not sub else 500, HORIZONTAL_ALIGNMENT_CENTER))
	if small != "":
		v.add_child(lbl(small, 13, fg, 500, HORIZONTAL_ALIGNMENT_CENTER, true))
	var b := button(box(bg), on_press, v, Vector4(4, 5, 4, 5))
	b.custom_minimum_size.y = h
	return b

# ---- the dig screen ----
func setup(main: Node) -> void:
	m = main
	sim = main.sim
	sim.top_gap = TOP * 300.0 / WD
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))
	_warm.call_deferred()
	size = Vector2(WD, HT)
	scale = Vector2.ONE * (300.0 / WD)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # the game's blocks stay sharp; text must not
	theme = Theme.new()
	theme.default_font = font()
	var none := StyleBoxEmpty.new()
	none.content_margin_left = 2
	none.content_margin_right = 2
	theme.set_stylebox("scroll", "VScrollBar", none)
	var grip := box(Color(1, 1, 1, 0.2), 2)
	grip.content_margin_left = 2
	grip.content_margin_right = 2
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(st, "VScrollBar", grip)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_top()
	_goal_build()
	for c in hud.get_children():
		c.position.y += TOP
	var shade := _fade(Color(0.05, 0.03, 0.07, 0.72), Color(0.05, 0.03, 0.07, 0.0))
	hud.add_child(at(shade, 0, 0, WD, 132 + TOP))
	hud.move_child(shade, 0)
	_bottom()
	_toast_build()
	_nav()

var pause_cover: Control
var night: Control  # the sky behind the open menu
var night_t := 0.0
var pow_rows: Array = []  # a bar for each timed power-up running
var gear_tab := 0  # the Gear page: 0 pieces, 1 sets

## a top to bottom wash from one colour to another
func _fade(from_: Color, to: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, from_)
	g.set_color(1, to)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 128
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## the dig's starry sky, quietly, behind the menus
func _night() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.clip_contents = true
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var glow := GradientTexture2D.new()
	glow.gradient = g
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	c.draw.connect(func():
		var s := c.size
		c.draw_rect(Rect2(Vector2.ZERO, s), BG)
		c.draw_texture_rect(glow, Rect2(s.x - 230, -200, 420, 420), false, Color(1.0, 0.55, 0.3, 0.13))
		c.draw_texture_rect(glow, Rect2(-240, s.y - 330, 460, 460), false, Color(0.45, 0.35, 1.0, 0.13))
		var now := Time.get_ticks_msec() / 1000.0
		for i in 70:
			var spot := Vector2(floorf(Sim.hashf(i, 1, 9) * s.x), floorf(Sim.hashf(i, 2, 9) * s.y))
			var wink := 0.5 + 0.5 * sin(now * (0.8 + 1.8 * Sim.hashf(i, 4, 9)) + TAU * Sim.hashf(i, 5, 9))
			var big := i % 9 == 0
			var tint := Color("ffe9b8") if i % 3 == 0 else Color("bcd4ff")
			c.draw_rect(Rect2(spot, Vector2.ONE * (3.0 if big else 2.0)), Color(tint, (0.08 + 0.3 * wink) * (1.5 if big else 1.0))))
	night = c
	return c

func _process(delta: float) -> void:
	night_t += delta
	if night_t > 0.08 and is_instance_valid(night) and night.is_inside_tree():
		night_t = 0.0
		night.queue_redraw()

## a page fades in as it opens
func appear(c: Control) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.16)

## a bar slides to its new length
func _glide(c: Control, wide: float, delta: float) -> void:
	c.size.x = lerpf(c.size.x, wide, minf(1.0, delta * 14.0))

func _shadow(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 3)
	return l

func _put(l: Label, x: float, y: float, w: float, h: float) -> Label:
	hud.add_child(at(_shadow(l), x, y, w, h))
	return l

func _top() -> void:
	gold_l = _put(lbl("0", 24, INK, 600), 16, 12, 120, 29)
	hud.add_child(at(svg(COIN, 20, 20, Vector2(15, 15)), 16, 44, 15, 15))
	_put(lbl("gold", 13, Color("e2d5cc")), 35, 43, 60, 16)
	depth_l = _put(lbl("0 m", 24, INK, 600, HORIZONTAL_ALIGNMENT_RIGHT), 224, 12, 120, 29)
	layer_l = _put(lbl("", 13, Color("e2d5cc"), 400, HORIZONTAL_ALIGNMENT_RIGHT), 204, 43, 140, 16)
	hud.add_child(at(panel(box(Color(1, 1, 1, 0.11), 3)), 16, 68, 328, 5))
	od_fill = panel(box(Color("8ff5ff"), 3))
	hud.add_child(at(od_fill, 16, 68, 0, 5))
	od_l = _put(lbl("", 12, Color("bfefff"), 400, HORIZONTAL_ALIGNMENT_CENTER), 0, 75, 360, 16)
	for i in 3:
		var y := 94.0
		var track := panel(box(Color(1, 1, 1, 0.11), 3))
		var fill := panel(box(Color.WHITE, 3))
		hud.add_child(at(track, 16, y, 328, 5))
		hud.add_child(at(fill, 16, y, 0, 5))
		var words := _put(lbl("", 12, INK, 400, HORIZONTAL_ALIGNMENT_CENTER), 16, y + 5, 328, 15)
		for c in [track, fill, words]:
			c.visible = false
		pow_rows.append({"track": track, "fill": fill, "words": words})
	pz_icon = svg('<path d="M8 5v14M16 5v14" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/>', 24, 24, Vector2(22, 22))
	pz = button(box(Color("1c1219d0")), func(): m.set_paused(not m.paused))
	pz.mouse_filter = Control.MOUSE_FILTER_STOP  # or the tap would also fire the drill
	hud.add_child(at(pz, 162, 13, 36, 44))
	pz.add_child(at(pz_icon, 7, 11, 22, 22))
	x2_l = lbl("×1", 15, INK, 600, HORIZONTAL_ALIGNMENT_CENTER)
	x2 = button(box(Color("1c1219d0")), func(): m.toggle_speed())
	x2.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(at(x2, 124, 13, 36, 44))
	x2.add_child(at(x2_l, 0, 13, 36, 18))
	db = button(box(Color("1c1219d0")), func(): m.open_screen(10))
	db.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(at(db, 200, 13, 36, 44))
	db.add_child(at(svg('<path d="M5 20v-7M12 20V4M19 20v-11" fill="none" stroke="#ffd08a" stroke-width="4" stroke-linecap="round"/>', 24, 24, Vector2(22, 22)), 7, 11, 22, 22))

func paint_pause() -> void:
	var v: bool = m.paused
	var t := svg('<path d="M8 5l11 7-11 7z" fill="none" stroke="#33200a" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>' if v else '<path d="M8 5v14M16 5v14" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/>', 24, 24, Vector2(22, 22))
	pz_icon.texture = t.texture
	t.free()
	restyle(pz, box(GOLD if v else Color("1c1219d0")))
	_pause_page(v)

## the page over the dig while paused
func _pause_page(v: bool) -> void:
	if pause_cover:
		remove_child(pause_cover)
		pause_cover.queue_free()
		pause_cover = null
	if not v:
		return
	pause_cover = panel(box(Color(0, 0, 0, 0), 0))
	pause_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_cover)
	at(pause_cover, 0, 0, WD, HT)
	appear(pause_cover)
	var back := _blur()
	pause_cover.add_child(at(back, 0, 0, WD, HT))
	var c := vbox(10)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_cover.add_child(at(c, 48, 0, WD - 96, HT))
	_title(c, "Paused")
	c.add_child(lbl("%d m, %s" % [sim.front, Data.LAYERS[sim.layer % 5][0]], 16, INK, 500, HORIZONTAL_ALIGNMENT_CENTER))
	if Data.LAYERS[sim.layer % 5][2] != "":
		c.add_child(lbl("This ground has %s" % Data.LAYERS[sim.layer % 5][2], 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER))
	_pause_perks(c)
	c.add_child(go("Resume", "", func(): m.set_paused(false), true, true))

## what this dive has picked up, one chip a perk
func _pause_perks(c: VBoxContainer) -> void:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for d in Data.DECK + Data.REPEAT:
		var have := sim.n(d[0])
		if have <= 0:
			continue
		var col: Color = Data.RAR[d[3]][1]
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", box(Color("1c1219").lerp(col, 0.26), 9, col, 1, Vector4(9, 4, 9, 4)))
		chip.add_child(lbl("%s ×%d" % [d[1], have], 13, INK, 500))
		flow.add_child(chip)
	c.add_child(lbl("Your perks" if flow.get_child_count() else "No perks picked yet", 14, INK if flow.get_child_count() else SOFT, 600, HORIZONTAL_ALIGNMENT_CENTER))
	if flow.get_child_count():
		c.add_child(flow)
	else:
		flow.queue_free()

func paint_speed() -> void:
	var v: bool = sim.speed > 1
	x2_l.text = "×1.5" if sim.speed == 1.5 else "×%d" % int(sim.speed)
	x2_l.add_theme_color_override("font_color", DARK if v else INK)
	restyle(x2, box(GOLD if v else Color("1c1219d0")))

func _bottom() -> void:
	xp_clip = panel(box(Color("1c1219e0"), 10))
	hud.add_child(at(xp_clip, 12, HT - 162, 336, 20))
	xp_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	xp_fill = panel(box(Color("8450dc"), 0))
	xp_clip.add_child(at(xp_fill, 0, 0, 0, 20))
	xp_l = lbl("Level 1", 13, INK, 400, HORIZONTAL_ALIGNMENT_CENTER)
	xp_clip.add_child(at(xp_l, 0, 1, 336, 18))
	var w := (344.0 - 15) / 4
	for i in 4:
		var col: Color = Data.GUNS[i].c
		var b := button(box(Color("1c1219e8"), 14, Color("3a2c34"), 2), func():
			if sim.buy(i):
				m.buzz(35))
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		hud.add_child(at(b, 8 + i * (w + 5), HT - 138, w, 62))
		var clip := panel(box(Color(0, 0, 0, 0.004), 13))
		clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		b.add_child(at(clip, 1, 1, w - 2, 60))
		var fill := panel(box(Color(col, 0.2), 0))
		clip.add_child(at(fill, 0, 0, 0, 60))
		b.add_child(at(lbl(Data.GUNS[i].n, 13, INK, 500, HORIZONTAL_ALIGNMENT_CENTER), 0, 5, w, 16))
		var lv := lbl("Lv 1", 15, col, 600, HORIZONTAL_ALIGNMENT_CENTER)
		b.add_child(at(lv, 0, 21, w, 18))
		var track := panel(box(Color(0, 0, 0, 0.45), 7))
		b.add_child(at(track, 6, 39, w - 12, 16))
		var saved := panel(box(Color(col, 0.5), 7))
		b.add_child(at(saved, 6, 39, 0, 16))
		var pr := lbl("", 13, SOFT, 500, HORIZONTAL_ALIGNMENT_CENTER)
		b.add_child(at(pr, 0, 39, w, 16))
		var line := panel(box(col, 1))
		b.add_child(at(line, 4, 57, 0, 3))
		cards_w.append({"b": b, "lv": lv, "pr": pr, "line": line, "fill": fill, "saved": saved, "w": w, "can": null})

func _nav() -> void:
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nav)

func paint_nav() -> void:
	for c in nav.get_children():
		nav.remove_child(c)
		c.queue_free()
	tabs.clear()
	nav.add_child(at(panel(box(Color("1b1119"), 0)), 0, HT - 64, WD, 64))
	nav.add_child(at(panel(box(Color("3f2e39"), 0)), 0, HT - 64, WD, 1.5))
	var current: int = m.open if m.open in [2, 4, 5, 6] else (4 if m.open == 8 else 0)  # Move save is part of Settings
	var list := [[5, "tb", "Skills"], [2, "gb", "Gear"], [0, "dg", "Dig"], [6, "ab", "Awards"], [4, "au", "Settings"]]
	var unit := 342.0 / 5.45
	var x := 9.0
	for t in list:
		var on: bool = t[0] == current
		var w := unit * (1.45 if on else 1.0)
		var h := 72.0 if on else 62.0
		var style := box(Color("ffc77f") if on else Color(0, 0, 0, 0), 14)
		style.corner_radius_bottom_left = 0
		style.corner_radius_bottom_right = 0
		var o: int = t[0]
		var b := button(style, func(): m.open_screen(o))
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		nav.add_child(at(b, x, HT - h, w, h))
		var px := 46.0 if on else 31.0
		var ic := svg('<g stroke="#24141f" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">%s</g>' % data.nav[t[1]], 40, 40, Vector2(px, px))
		b.add_child(at(ic, (w - px) / 2, h - 22 - px - 2, px, px))
		b.add_child(at(lbl(t[2], 14 if on else 12, DARK if on else SOFT, 600 if on else 400, HORIZONTAL_ALIGNMENT_CENTER), 0, h - 23, w, 15))
		var dot := panel(box(GREEN, 7, Color("1b1119"), 2))
		b.add_child(at(dot, w / 2 + 9, 7, 13, 13))
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", box(Color("ffd35c"), 7, Color(0, 0, 0, 0), 0, Vector4(5, 0, 5, 0)))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(lbl("New", 12, DARK, 600))
		b.add_child(at(tag, w - 38, 0, 34, 16))
		tabs.append({"k": t[1], "dot": dot, "new": tag, "on": on, "w": w})
		x += w
	_dots()

func _dots() -> void:
	for t in tabs:
		var dot := false
		var new_ := false
		match t.k:
			"tb": dot = Data.TREE.keys().any(func(k): return Meta.can_learn(sim, k))
			"ab": dot = m.rdy > 0
			"gb":
				new_ = sim.new_piece
				dot = not new_ and (sim.memory_waiting() or range(4).any(func(i): return sim.gear.parts >= Meta.gcost(int(sim.gear.lv[i]))))
		var rec: bool = t.k == "gb" and Meta.recommend(sim)
		if t.k == "gb":
			restyle_panel(t.dot, Color("ffd35c") if rec else GREEN)
			t.dot.position.x = t.w / 2 - 22 if rec else t.w / 2 + 9
		t.dot.visible = dot or rec
		t.new.visible = new_

# ---- refreshed every frame ----
func update_hud(delta: float) -> void:
	gold_l.text = Data.fmt(sim.seen(sim.ore))
	depth_l.text = "%d m" % sim.front
	layer_l.text = Data.LAYERS[sim.layer % 5][0]
	var od := clampf(float(sim.over) / sim.over_full if sim.over else float(sim.charge) / sim.cells_needed(), 0, 1)
	_glide(od_fill, 328 * od, delta)
	od_fill.visible = od > 0.01
	od_l.text = "Overdrive %d s, gold ×%d" % [ceili(sim.over * 0.0166 / sim.speed), sim.over_gold()] if sim.over else ("Overdrive: %d of %d blue cells" % [sim.charge, sim.cells_needed()] if sim.charge else "")
	var running: Array = sim.timers()
	for i in pow_rows.size():
		var r: Dictionary = pow_rows[i]
		var on := i < running.size()
		for k in ["track", "fill", "words"]:
			r[k].visible = on
		if on:
			var e: Array = running[i]
			restyle_panel(r.fill, e[3])
			var wide := (328.0 - 8 * (running.size() - 1)) / running.size()  # one alone is as wide as Overdrive's
			var x := 16.0 + i * (wide + 8)
			r.track.size.x = wide
			r.words.size.x = wide
			r.track.position.x = x
			r.fill.position.x = x
			r.words.position.x = x
			r.fill.size.x = wide * e[2]
			r.words.text = "%s %d s" % [e[0], e[1]]
			r.words.add_theme_color_override("font_color", (e[3] as Color).lightened(0.55))
	if toast and toast.visible:  # it sits under whatever bars are showing
		toast.position.y = TOP + 96 + 20 * mini(running.size(), 1)
	_glide(xp_fill, 336 * (1.0 if sim.picking else clampf(sim.xp / sim.need(), 0, 1)), delta)
	restyle_panel(xp_fill, Color("b98aff") if sim.xp_t > 0 else Color("8450dc"))
	xp_l.text = "Level up" if sim.picking else "Level %d: %s / %s XP%s" % [sim.lvl, Data.fmt(sim.xp), Data.fmt(sim.need()), " to next perk" if sim.pool().size() else ""]
	for i in 4:
		var c: Dictionary = cards_w[i]
		var price := sim.price(i)
		var can: bool = sim.ore >= price
		c.lv.text = "Lv %d" % sim.guns[i]
		c.pr.text = Data.fmt(maxf(1.0, sim.seen(price)))
		var part := clampf(sim.ore / price, 0.0, 1.0)  # how much of it is saved up
		_glide(c.saved, (c.w - 12) * part, delta)
		c.saved.visible = part > 0.03
		c.line.size.x = (c.w - 8) * (sim.guns[i] % 10) / 10.0
		c.line.visible = sim.guns[i] % 10 > 0
		c.fill.size.x = c.w * (minf(1, sim.up_t / maxf(4, sim.upt() / sim.rush)) if i == sim.up_i and sim.gear.auto else 0.0)
		if c.can != can:
			c.can = can
			var col: Color = Data.GUNS[i].c
			restyle(c.b, box(Color("1c1219").lerp(col, 0.24) if can else Color("1c1219e8"), 14, col if can else Color("3a2c34"), 2))
			c.pr.add_theme_color_override("font_color", INK if can else SOFT)
	_dots()
	_goal_paint(delta)
	if toast and toast_t > 0:  # it waits out a boss fight or a perk pick, then carries on
		var busy: bool = (sim.boss_at > 0 and not sim.warping) or sim.picking or sim.banner > 0
		toast.visible = not busy
		if not busy:
			toast_t -= delta
			if toast_t <= 0:
				hide_toast()
	_live(delta)

func restyle_panel(p: Panel, col: Color) -> void:
	var s := p.get_theme_stylebox("panel") as StyleBoxFlat
	if s.bg_color != col:
		s.bg_color = col

## the open menu follows what the dig brings in, at most twice a second and never under a finger
func _live(delta: float) -> void:
	live_t += delta
	if screen and screen.has_meta("tree"):
		var y: int = screen.get_meta("tree").scroll_vertical
		if y != scroll_was:
			scroll_was = y
			live_t = 0
	if live_t < 0.5 or not refresh_screen.is_valid() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	live_t = 0
	var key := str([m.open, int(sim.gear.parts), int(sim.gear.sp), sim.gear.own, m.rdy, sim.gain(), sim.scrap() if m.open == 2 else 0, Meta.recommend(sim)])
	if key != live_key:
		live_key = key
		refresh_screen.call()

# ---- toast ----
func _toast_build() -> void:
	toast = PanelContainer.new()
	toast.visible = false
	hud.add_child(toast)

func tell(small: String, title: String, text: String, col: Color, path: String, btn: String, secs: float, act: Callable) -> void:
	for c in toast.get_children():
		toast.remove_child(c)
		c.queue_free()
	toast.add_theme_stylebox_override("panel", box(Color("1c1219").lerp(col, 0.2), 16, Color(0, 0, 0, 0), 0, Vector4(10, 9, 10, 9)))
	var row := hbox(10)
	var ic := icon(path, col, 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mid := vbox()
	add(mid, [lbl(small, 13, Color("e6dad2"), 400, 0, true), lbl(title, 15, INK, 600, 0, true), lbl(text, 13, Color("e6dad2"), 400, 0, true)])
	for l in mid.get_children():
		l.custom_minimum_size.x = 196  # a toast is not inside a container, so wrapping needs its width up front
	var b := button(box(GO), func():
		toast_do.call()
		hide_toast())
	b.custom_minimum_size = Vector2(64, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.text = btn
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", 15)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, DARK)
	add(row, [ic, grow(mid), b])
	toast.add_child(row)
	toast_do = act
	toast_t = secs
	toast.visible = true
	at(toast, 12, 84 + TOP, 336, 0)

func hide_toast() -> void:
	toast.visible = false
	toast_t = 0.0

# ---- screens ----
func close_screen() -> void:
	if screen:
		remove_child(screen)
		screen.queue_free()
		screen = null
	refresh_screen = Callable()

## a full menu above the bottom bar
func _sheet(gap: int, pad := Vector4(12, 18, 12, 14)) -> VBoxContainer:
	close_screen()
	screen = panel(box(BG, 0))
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(screen)
	move_child(screen, nav.get_index())
	at(screen, 0, 0, WD, HT - 62)  # tucks under the bottom bar, so no hairline of the dig shows
	screen.add_child(at(_night(), 0, 0, WD, HT - 62))
	var v := vbox(gap)
	screen.add_child(at(v, pad.x, pad.y + TOP, WD - pad.x - pad.z, HT - 64 - pad.y - pad.w - TOP))
	return v

## a pop-up over everything, its content centred
func _cover(gap := 14) -> VBoxContainer:
	close_screen()
	screen = panel(box(BG, 0))
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(screen)
	at(screen, 0, 0, WD, HT)
	screen.add_child(at(_night(), 0, 0, WD, HT))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(at(sc, 22, 22 + TOP, WD - 44, HT - 44 - TOP))
	var v := vbox(gap)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v

func _header(title: String, right: Control) -> HBoxContainer:
	var h := hbox()
	add(h, [grow(lbl(title, 28, INK, 600, 0, false, true)), right])
	return h

# ---- gear ----
func show_gear() -> void:
	var old: int = screen.get_meta("gear_sc").scroll_vertical if screen and screen.has_meta("gear_sc") and screen.get_meta("tab") == gear_tab else 0
	var v := _sheet(8, Vector4(12, 16, 12, 14))
	sim.new_piece = false
	var parts: float = sim.gear.parts
	var bolt := hbox(5)
	var bi := svg(BOLT, 20, 20, Vector2(18, 18))
	bi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add(bolt, [bi, lbl(Meta.bolts(parts), 15, GOLD, 600)])
	v.add_child(_header("Gear", bolt))
	v.add_child(_tabs(["Equipment", "Sets"], gear_tab, func(i):
		gear_tab = i
		show_gear()))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var body := vbox(9)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	v.add_child(sc)
	screen.set_meta("gear_sc", sc)
	screen.set_meta("tab", gear_tab)
	if gear_tab == 1:
		body.add_child(lbl("Wear 2 or 4 pieces of a set for its bonus.", 13, SOFT, 400, 0, true))
		body.add_child(_memory_card())
		for n in Data.SETS.size():
			body.add_child(_set_card(n))
	else:
		_equipment(body)
	sc.set_deferred("scroll_vertical", old)

	var g := sim.gain()
	var facts: Array[String] = []
	var last := "Last dive %d m" % int(sim.gear.last) if int(sim.gear.last) else ""
	if last:
		facts.append(last)
	if g >= Sim.BOOST:
		facts.append("this dive is at max boost")
	elif float(sim.gear.pow) > 0:
		facts.append("dive power +%s%%" % _num(sim.gear.pow))
	if Meta.recommend(sim):
		v.add_child(_end_notice(last))
	else:
		v.add_child(lbl("  ·  ".join(facts) if facts.size() else "Ending a dive gives a permanent boost.", 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(go("End dive", "%s, %s" % ["+%s%% damage and gold" % _num(g) if g else "boost grows as you slow", Meta.bolts(sim.scrap())], func(): m.open_screen(7), true, true))
	refresh_screen = show_gear

## the four slots, the piece in view, its upgrades and the slot's other pieces
func _equipment(body: VBoxContainer) -> void:
	var q: Dictionary = data.slots[sel]
	var z: Array = q.it[view_k]
	var own := sim.has_piece(sel, view_k)
	var lv: int = int(sim.gear.lv[sel])
	var c := Meta.gcost(lv)
	var parts: float = sim.gear.parts
	body.add_child(_rigs())

	var zc := Color(Data.piece_colour(sel, view_k))
	var rare: Color = Data.RAR[int(z[2])][1]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", box(PANEL, 14, Color(0, 0, 0, 0), 0, Vector4(13, 10, 13, 10)))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var list := vbox(3)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", box(Color(rare, 0.16), 8, Color(0, 0, 0, 0), 0, Vector4(8, 1, 8, 1)))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(lbl(Data.RAR[int(z[2])][0], 12, rare, 600))
	var head := hbox(8)
	add(head, [grow(lbl(z[0], 18, zc, 600)), pill])
	add(list, [head, lbl(z[1], 14, INK, 400, 0, true)])
	var mine := _set_of(sel, view_k)
	if mine >= 0:
		list.add_child(lbl("%s set  ·  %d of 4 worn" % [Data.SETS[mine].n, sim.set_worn(mine)], 13, Color(Data.SETS[mine].c), 600))
	if not own:
		list.add_child(lbl("Not found yet. It comes from crates.", 13, SOFT, 400, 0, true))
	var rule := panel(box(Color(1, 1, 1, 0.09), 0))
	rule.custom_minimum_size.y = 1
	list.add_child(rule)
	var stat := hbox(10)
	add(stat, [grow(lbl(q.s, 13, SOFT)), lbl("+%d%%" % ((lv - 1) * 10), 14), lbl("» +%d%%" % (lv * 10), 14, GREEN, 600)])
	list.add_child(stat)
	if own:
		var st := Goals.stars(sim, sel, view_k)
		var got := Goals.copies(sim, sel, view_k)
		var head2 := hbox(8)
		add(head2, [lbl("Gear stars", 13, SOFT), grow(_pips(st)), lbl("All 5" if st == Goals.STAR_AT.size() else "%d / %d copies" % [got, Goals.STAR_AT[st]], 13, INK)])
		list.add_child(head2)
		list.add_child(lbl("+%d%% %s while worn. Crates bring copies." % [roundi(st * Goals.STAR_X * 100), Goals.STAR_WHAT[sel]], 13, GREEN if st else SOFT, 400, 0, true))
	card.add_child(list)
	body.add_child(card)

	var two := hbox(8)
	var ok: bool = parts >= c
	var al := Meta.all_up(sim)
	add(two, [grow(go("Upgrade " + q.n.to_lower(), Meta.bolts(c) if ok else "needs " + Meta.bolts(ceilf(c - parts)).replace(" ", " more "), func(): _upgrade(), ok, false, 50)),
		grow(go("Upgrade all", "+%d level%s, %s" % [al.n, "s" if al.n > 1 else "", Meta.bolts(al.sum)] if al.n else "not enough bolts", func(): _upgrade_all(), al.n > 0, true, 50))])
	body.add_child(two)

	var its := GridContainer.new()
	its.columns = 3
	its.add_theme_constant_override("h_separation", 6)
	its.add_theme_constant_override("v_separation", 6)
	var order := range(Data.PIECES).filter(func(k): return _set_of(sel, k) < 0)
	for s in Data.SETS:
		order.append(s.at[sel])
	for k in order:
		its.add_child(grow(_piece(q, k)))
	body.add_child(its)

## in place of the usual line above End dive once a new dive pays off: plain text, so only End dive reads as a button
func _end_notice(last: String) -> VBoxContainer:
	var why := "Maximum boost reached (+%s%%)." % _num(Sim.BOOST)
	if last:
		why += " %s." % last
	var t := vbox(1)
	add(t, [lbl("End dive recommended", 14, GOLD, 600), lbl(why, 13, SOFT, 400, 0, true)])
	return t

static func _num(v: float) -> String:
	return str(int(v)) if v == floorf(v) else "%.1f" % v

func _rigs() -> Control:
	var area := Control.new()
	area.custom_minimum_size = Vector2(336, 176)
	var eq: Array = sim.gear.eq
	var col := func(i: int) -> String: return "#" + Data.piece_colour(i, int(eq[i]))
	var bit := int(eq[0])
	# every bit is built like the Twin bit, a mount and a point, with its own touch
	var point := "M48 114l12 34 12-34z"
	var drill: String = "M46 101h28v13H46z" + point
	if bit == 2:
		drill = "M49 101h22v13H49zM51 114l9 46 9-46z"
	elif bit == 3:
		drill = "M32 100h26L42 142zM62 100h26L78 142z"
	elif bit == 4:
		drill += "M34 103h9v11h-9zM77 103h9v11h-9z"
	elif bit == 5:
		drill = "M52 101h16l9 7-9 7H52l-9-7z" + point + "M36 118h7v7h-7zM77 118h7v7h-7z"
	var body := '<ellipse cx="60" cy="152" rx="34" ry="6" fill="#0b060b"/><path d="M26 34l-10-16M94 34l10-16" stroke="%s" stroke-width="9" stroke-linecap="round"/><path d="%s" fill="%s"/>%s<path d="M60 118C74 114 104 98 100 58 96 18 24 18 20 58c-4 40 26 56 40 60z" fill="#ffe9c9"/><path d="M23 82c6 22 26 33 37 36 11-3 31-14 37-36z" fill="%s"/><circle cx="60" cy="56" r="22" fill="#2a1a24"/><circle cx="60" cy="56" r="14" fill="%s"/>' % [col.call(3), drill, col.call(0), "" if bit == 3 else '<path d="M55 118l5 %d 5-%dz" fill="%s"/>' % [26 if bit == 2 else 18, 26 if bit == 2 else 18, "#ffe36b" if bit == 1 else "#4a3640"], col.call(1), col.call(2)]
	var ship := svg(body, 120, 170, Vector2(112, 158))
	area.add_child(at(ship, 112, 9, 112, 158))
	for i in 4:
		var z: Dictionary = data.slots[i]
		var c := Color(col.call(i))
		var inner := vbox()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		add(inner, [center(icon(z.i, c, 30)), lbl(z.n, 14, INK, 600, HORIZONTAL_ALIGNMENT_CENTER), lbl("Level %d" % int(sim.gear.lv[i]), 13, INK, 500, HORIZONTAL_ALIGNMENT_CENTER)])
		var b := button(box(Color("1c1219").lerp(c, 0.18), 17, c if i == sel else Color(0, 0, 0, 0), 2), func():
			sel = i
			view_k = int(sim.gear.eq[i])
			show_gear(), inner)
		area.add_child(at(b, 0 if i % 2 == 0 else 244, 0 if i < 2 else 92, 92, 84))
		if sim.gear.parts >= Meta.gcost(int(sim.gear.lv[i])):
			var dot := panel(box(GREEN, 10))
			dot.add_child(at(svg('<path d="M6 10V2M2.5 5.5L6 2l3.5 3.5" fill="none" stroke="#14300a" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>', 12, 12, Vector2(12, 12)), 4, 4, 12, 12))
			b.add_child(at(dot, 67, 5, 20, 20))
	return area

func _piece(q: Dictionary, k: int) -> Control:
	var z: Array = q.it[k]
	var own := sim.has_piece(sel, k)
	var c := Color(Data.piece_colour(sel, k))
	var used: bool = int(sim.gear.eq[sel]) == k
	var inner := vbox(2)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic: TextureRect = icon(z[4] if z.size() > 4 else q.i, c, 30)
	if not own:
		ic.modulate.a = 0.35
	add(inner, [center(ic), lbl(z[0], 13, INK if own else SOFT, 500, HORIZONTAL_ALIGNMENT_CENTER, true)])
	var state := "In use" if used else ("New" if sim.fresh.has(sel * 8 + k) else ("" if own else "Not found"))
	if state != "":
		inner.add_child(lbl(state, 12, c if own else SOFT, 600 if own else 400, HORIZONTAL_ALIGNMENT_CENTER))
	if own:
		inner.add_child(_pips(Goals.stars(sim, sel, k)))
	var border: Color = c if used else (Color("8a7482") if view_k == k else Color(1, 1, 1, 0.07))
	var b := button(box(Color("1c1219").lerp(c, 0.2 if used else 0.1) if own else Color("221821"), 12, border, 2), func():
		view_k = k
		if sim.has_piece(sel, k):
			sim.fresh.erase(sel * 8 + k)
			sim.gear.eq[sel] = k
			m.ping(8, 0.3, 0.07)
			m.store()
		show_gear(), inner, Vector4(2, 6, 2, 6))
	b.custom_minimum_size.y = 96
	b.clip_contents = true
	return b

## five gold diamonds, lit for each gear star
func _pips(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(60, 10)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var x := c.size.x / 2 - 30
		for i in 5:
			var mid := Vector2(x + 6 + i * 12, c.size.y / 2)
			c.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -4.5), mid + Vector2(4.5, 0), mid + Vector2(0, 4.5), mid + Vector2(-4.5, 0)]), Color("ffd35c") if i < n else Color(1, 1, 1, 0.16)))
	return c

## which set a piece belongs to, or -1
static func _set_of(slot: int, k: int) -> int:
	for n in Data.SETS.size():
		if Data.SETS[n].at[slot] == k:
			return n
	return -1

## Set memory: with every piece found, one set's two-piece bonus counts without wearing it
func _memory_card() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", box(PANEL, 14, Color(1, 1, 1, 0.07), 2, Vector4(12, 9, 12, 10)))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var list := vbox(6)
	var open := sim.all_pieces()
	var got := int(Meta.progress(sim, "set"))
	var all := Data.PIECES * 4
	var head := hbox()
	add(head, [grow(lbl("Set memory", 16, GOLD if open else SOFT, 600)), lbl("" if open else "%d of %d pieces" % [got, all], 13, SOFT)])
	add(list, [head, lbl("Pick a set: its 2-piece bonus always counts, even when you don't wear it." if open else "Find every gear piece to keep one set's 2-piece bonus without wearing it.", 13, INK if open else SOFT, 400, 0, true)])
	if open:
		var names := []
		for n in Data.SETS.size():
			names.append([str(n), Data.SETS[n].n])
		var pick := func(k: String):
			sim.gear.memory = int(k)
			m.ping(8, 0.3, 0.07)
			m.store()
			show_gear()
		for part in [names.slice(0, 3), names.slice(3)]:  # five names are too wide for one row
			list.add_child(_segments(part, str(sim.memory()), pick, 13))
		var now := sim.memory()
		if sim.memory_waiting():
			list.add_child(lbl("Not picked yet: tap a set above.", 13, GOLD, 600, 0, true))
		if now >= 0:
			list.add_child(lbl("Already on from the pieces you wear, and it doesn't count twice." if sim.set_worn(now) >= 2 else "On: " + Data.SETS[now].two, 13, SOFT if sim.set_worn(now) >= 2 else GREEN, 600, 0, true))
	card.add_child(list)
	return card

func _set_card(n: int) -> Control:
	var d: Dictionary = Data.SETS[n]
	var c := Color(d.c)
	var worn := sim.set_worn(n)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", box(PANEL, 14, c if worn >= 2 else Color(1, 1, 1, 0.07), 2, Vector4(12, 9, 12, 10)))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var list := vbox(6)
	var head := hbox()
	add(head, [grow(lbl(d.n, 16, c, 600)), lbl("%d of 4 worn" % worn, 13, INK if worn else SOFT, 600 if worn else 400)])
	list.add_child(head)
	var row := hbox(6)
	for i in 4:  # the four pieces: lit when worn, faint until found
		var q: Dictionary = data.slots[i]
		var z: Array = q.it[d.at[i]]
		var has := sim.has_piece(i, d.at[i])
		var on: bool = int(sim.gear.eq[i]) == int(d.at[i])
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", box(Color("1c1219").lerp(c, 0.2 if on else 0.03), 9, c if on else Color(0, 0, 0, 0), 1, Vector4(2, 5, 2, 4)))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		var inner := vbox(1)
		var ic: TextureRect = icon(z[4] if z.size() > 4 else q.i, c, 24)
		if not has:
			ic.modulate.a = 0.3
		add(inner, [center(ic), lbl(z[0], 11, INK if has else SOFT, 500, HORIZONTAL_ALIGNMENT_CENTER, true)])
		chip.add_child(inner)
		row.add_child(grow(chip))
	list.add_child(row)
	add(list, [lbl("2 pieces: " + d.two, 13, GREEN if sim.has_set(n, 2) else INK, 600 if sim.has_set(n, 2) else 400, 0, true),
		lbl("4 pieces: " + d.four, 13, GREEN if worn >= 4 else INK, 600 if worn >= 4 else 400, 0, true)])
	var found := range(4).filter(func(i): return sim.has_piece(i, d.at[i])).size()
	if worn == 4:
		list.add_child(go("Wearing", "", Callable(), false, true, 40))
	elif found == 4:
		list.add_child(go("Wear set", "", func(): _wear(n), true, false, 40))
	else:
		list.add_child(go("%d more to find" % (4 - found), "", Callable(), false, true, 40))
	card.add_child(list)
	return card

## all four pieces of a set at once; levels belong to the slots, so nothing is lost
func _wear(n: int) -> void:
	for i in 4:
		var k: int = Data.SETS[n].at[i]
		sim.fresh.erase(i * 8 + k)
		sim.gear.eq[i] = k
	view_k = int(sim.gear.eq[sel])
	m.chord(4, 0.07)
	m.buzz(35)
	m.store()
	show_gear()

func _upgrade() -> void:
	var c := Meta.gcost(int(sim.gear.lv[sel]))
	if sim.gear.parts < c:
		return
	sim.gear.parts -= c
	sim.gear.lv[sel] = int(sim.gear.lv[sel]) + 1
	m.ping(12, 0.4, 0.08)
	m.buzz(35)
	m.store()
	show_gear()

func _upgrade_all() -> void:
	var o := Meta.all_up(sim)
	if not o.n:
		return
	sim.gear.parts -= o.sum
	sim.gear.lv = o.lv
	m.chord(4, 0.07)
	m.buzz(35)
	m.store()
	show_gear()

# ---- settings ----
## Rows that belong together share one panel, with a thin line between them
func _group(rows: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, 14))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := vbox()
	for i in rows.size():
		if i:
			var rule := MarginContainer.new()
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rule.add_theme_constant_override("margin_left", 13)
			rule.add_theme_constant_override("margin_right", 13)
			var hair := panel(box(Color(1, 1, 1, 0.07), 0))
			hair.custom_minimum_size.y = 1
			rule.add_child(hair)
			v.add_child(rule)
		v.add_child(rows[i])
	p.add_child(v)
	return p

## one row of a group: words on the left, a control on the right
func _line(title: String, small := "", right: Control = null, h := 46.0, weight := 600) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.mouse_filter = Control.MOUSE_FILTER_PASS
	mc.custom_minimum_size.y = h
	for s in [["left", 13], ["top", 5], ["right", 13], ["bottom", 5]]:
		mc.add_theme_constant_override("margin_" + s[0], s[1])
	var row := hbox(10)
	var t := vbox()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(lbl(title, 15, INK, weight, 0, true))
	if small != "":
		t.add_child(lbl(small, 13, SOFT, 400, 0, true))
	row.add_child(grow(t))
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)
	mc.add_child(row)
	return mc

## the same row, tapped anywhere
func _tap_line(title: String, small: String, right: Control, act: Callable) -> Button:
	var inner := _line(title, small, right)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := button(box(Color(PANEL, 0.0), 14), act, inner)
	b.custom_minimum_size.y = 46
	return b

func _arrow() -> TextureRect:
	return icon("M20 12l14 14-14 14", SOFT, 18, 5)

func _knob(on: bool) -> Panel:
	var track := panel(box(Color("6fae58") if on else Color("4b3a45"), 13))
	track.custom_minimum_size = Vector2(44, 26)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.add_child(at(panel(box(INK, 10)), 21 if on else 3, 3, 20, 20))
	return track

func _switch(title: String, small: String, on: bool, act: Callable) -> Button:
	return _tap_line(title, small, _knob(on), act)

## choices side by side in one sunken strip
func _segments(list: Array, current: String, act: Callable, size_ := 14) -> PanelContainer:
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	strip.add_theme_stylebox_override("panel", box(Color("170f16"), 11, Color(0, 0, 0, 0), 0, Vector4(3, 3, 3, 3)))
	var h := hbox(2)
	for c in list:
		var on: bool = c[0] == current
		var key: String = c[0]
		var text := lbl(c[1], size_, GOLD if on else SOFT, 600 if on else 500, HORIZONTAL_ALIGNMENT_CENTER)
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var b := button(box(Color("4a3437") if on else Color(0, 0, 0, 0), 9), func(): act.call(key), text)
		b.custom_minimum_size = Vector2(text.get_combined_minimum_size().x + 6, 36)
		h.add_child(grow(b))
	strip.add_child(h)
	return strip

## a volume: its name, a slider and a switch. "k" is the switch's key, "vk" the volume's
func _volume(title: String, k: String, vk: String) -> Control:
	var right := hbox(9)
	var on: bool = sim.gear[k]
	var num := lbl("", 13, SOFT, 500, HORIZONTAL_ALIGNMENT_RIGHT)
	num.custom_minimum_size.x = 38
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(118, 36)
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	var paint := func():
		num.text = "%d%%" % roundi(float(sim.gear[vk]) * 100)
		bar.queue_redraw()
	bar.draw.connect(func():
		var y := bar.size.y / 2.0
		var x := 9.0 + (bar.size.x - 18.0) * float(sim.gear[vk])
		var tint := GO if on else Color("6b5a62")
		bar.draw_line(Vector2(3, y), Vector2(bar.size.x - 3, y), Color("170f16"), 6.0, true)
		bar.draw_line(Vector2(3, y), Vector2(x, y), tint, 6.0, true)
		bar.draw_circle(Vector2(x, y), 9.0, INK if on else Color("9c8f94"), true, -1.0, true))
	# a sideways drag or a tap sets it; an up or down drag still scrolls the page
	var hold := {"from": null, "drag": false}
	var to := func(x: float):
		sim.gear[vk] = snappedf(clampf((x - 9.0) / (bar.size.x - 18.0), 0.0, 1.0), 0.05)
		m.volumes()
		paint.call()
	bar.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				hold.from = e.position
				hold.drag = false
			elif hold.from != null:
				if hold.drag or e.position.distance_to(hold.from) < 9:
					to.call(e.position.x)
					hold.from = null
					if not on:  # moving a volume that is off switches it on
						_toggle(k)
						return
					if k == "snd":
						m.ping(10, 0.3, 0.07)
					m.store()
				hold.from = null
		elif e is InputEventMouseMotion and hold.from != null:
			var d: Vector2 = e.position - hold.from
			if not hold.drag and absf(d.x) > 5 and absf(d.x) > absf(d.y):
				hold.drag = true
			if hold.drag:
				to.call(e.position.x)
				bar.accept_event())
	var sw := button(box(Color(0, 0, 0, 0), 13), func(): _toggle(k), _knob(on))
	sw.custom_minimum_size = Vector2(44, 26)
	add(right, [bar, num, sw])
	paint.call()
	return _line(title, "", right)

func _section(title: String, inner: Control) -> VBoxContainer:
	var v := vbox(2)
	add(v, [lbl(title, 14, GOLD, 600), inner])
	return v

func show_settings() -> void:
	var old: int = screen.get_meta("sc").scroll_vertical if screen and screen.has_meta("settings") else 0
	var outer := _sheet(8, Vector4(12, 16, 12, 2))
	outer.add_child(_header("Settings", Control.new()))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 8
	var v := vbox(7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	outer.add_child(_faded(sc))
	screen.set_meta("sc", sc)
	screen.set_meta("settings", true)

	var pr := [["balanced", "Balanced"], ["beams", "Beams"], ["arcs", "Lightning"], ["blasts", "Blasts"], ["ore", "Gold"]]
	var about := {"balanced": "One level each. Gold and damage perks first.", "beams": "Laser first, extra and longer beams.", "arcs": "Arc first, more jumps and overdrive.", "blasts": "Mortar first, more and bigger shells.", "ore": "Drones first, richer nuggets."}
	var style := MarginContainer.new()
	style.mouse_filter = Control.MOUSE_FILTER_PASS
	for s in [["left", 8], ["top", 6], ["right", 8], ["bottom", 6]]:
		style.add_theme_constant_override("margin_" + s[0], s[1])
	var sv := vbox(5)
	add(sv, [_segments(pr, sim.gear.prio, func(k):
		sim.up_t = 0
		_option("prio", k), 13), lbl(about.get(sim.gear.prio, ""), 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true)])
	style.add_child(sv)
	v.add_child(_section("Auto play", _group([
		_switch("Buy weapon upgrades", "Slower than tapping yourself", sim.gear.auto, func(): _toggle("auto")),
		_switch("Pick perks", "2.5 seconds to choose another", sim.gear.pick, func(): _toggle("pick")),
		style])))
	v.add_child(_section("Sound and touch", _group([
		_volume("Effects", "snd", "vol_snd"),
		_volume("Music", "mus", "vol_mus"),
		_switch("Vibration", "", sim.gear.vib, func(): _toggle("vib"))])))
	var aim := _segments([["stick", "Joystick"], ["drag", "Drag"]], sim.gear.aim, func(k): _option("aim", k))
	var look := _segments([["smooth", "Smooth"], ["blocks", "Blocks"]], sim.gear.look, func(k): _option("look", k))
	var side := _segments([["left", "Left"], ["right", "Right"]], sim.gear.slot_side, func(k): _option("slot_side", k))
	for c in [aim, side, look]:
		c.custom_minimum_size.x = 186
	v.add_child(_section("Controls and look", _group([_line("Aim", "", aim), _line("Power-up slot", "", side), _line("Rock look", "", look)])))
	v.add_child(_section("App", _group([_version(), _tap_line("Move save", "", _arrow(), func(): m.open_screen(8))])))
	sc.set_deferred("scroll_vertical", old)

func _option(k: String, to: String) -> void:
	sim.gear[k] = to
	m.ping(8, 0.3, 0.06)
	m.store()
	show_settings()

## the version, what the update check found, and one small button for the next step
func _version() -> Control:
	var up: Updater = m.up
	var upd: String = {"idle": "Updates come from GitHub", "checking": "Checking...", "same": "Up to date, checked at %s" % up.checked_at, "new": "Version %s is ready" % up.ver,
		"fail": "Couldn't check. Try again when you're online.", "shell": "Version %s needs a newer app" % up.ver, "off": "This browser copy doesn't update itself"}[up.status]
	var label := "Check"
	var act := func(): up.check()
	var ready_ := false
	if not up.app.is_empty():
		upd = "App version %s is ready" % up.app.name
		label = "Update"
		ready_ = true
		act = func(): m.open_screen(9)
	elif up.status == "new":
		label = "Restart"
		ready_ = true
		act = func(): m.restart()
	var b := go(label, "", act, up.status not in ["checking", "off"], not ready_, 36.0)
	b.custom_minimum_size.x = 84
	return _line("Version " + Data.VER, upd, b, 52.0)

func _toggle(k: String) -> void:
	sim.gear[k] = not sim.gear[k]
	if k == "snd":
		m.sfx.on = sim.gear.snd
	if k == "mus":
		m.sfx.music(sim.gear.mus)
	if k == "vib":
		m.buzz(45)
	m.ping(10, 0.3, 0.07)
	m.store()
	show_settings()

# ---- skills ----
class Web:
	extends Control
	var lines: Array = []  # [from, to, colour, width]
	func _draw() -> void:
		for l in lines:
			var a: Vector2 = l[0]
			var b: Vector2 = l[1]
			var mid := (a.y + b.y) / 2
			var pts := PackedVector2Array()
			for i in 17:
				pts.append(a.bezier_interpolate(Vector2(a.x, mid), Vector2(b.x, mid), b, i / 16.0))
			draw_polyline(pts, l[2], l[3], true)

## the scroller with a soft edge wherever there is more to scroll to
func _faded(sc: ScrollContainer) -> Control:
	var hold := Control.new()
	hold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hold.mouse_filter = Control.MOUSE_FILTER_PASS
	hold.add_child(sc)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edges: Array[TextureRect] = []
	for low in [false, true]:
		var g := Gradient.new()
		g.set_color(0, Color(BG, 0.0 if low else 1.0))
		g.set_color(1, Color(BG, 1.0 if low else 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 4
		tex.height = 32
		tex.fill_from = Vector2(0, 0)
		tex.fill_to = Vector2(0, 1)
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.add_child(r)
		r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		if low:
			r.offset_top = -30
		else:
			r.offset_bottom = 30
		r.visible = false
		edges.append(r)
	var bar := sc.get_v_scroll_bar()
	var paint := func():
		edges[0].visible = bar.value > 2
		edges[1].visible = bar.value < bar.max_value - bar.page - 2
	bar.value_changed.connect(func(_v): paint.call())
	bar.changed.connect(paint)
	return hold

func show_tree() -> void:
	var scrolled := 0
	if screen and screen.has_meta("tree"):
		scrolled = screen.get_meta("tree").scroll_vertical
	var v := _sheet(9)
	var sp := int(sim.gear.sp)
	v.add_child(_header("Skills", lbl("%d point%s" % [sp, "" if sp == 1 else "s"], 15, Color("d9b8ff"), 600)))
	var intro := hbox(10)
	var reset := go("Tap again" if sure else "Reset", "", func(): _reset(), true, true)
	reset.custom_minimum_size.x = 76
	add(intro, [grow(lbl("First point at 50 m, each next one 10 m further on. Skills last for good.", 13, SOFT, 400, 0, true)), reset])
	v.add_child(intro)

	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.scroll_deadzone = 12
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	v.add_child(_faded(sc))
	var web := Web.new()
	web.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	web.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(web)
	sc.resized.connect(func(): web.custom_minimum_size.y = maxf(570, sc.size.y * 1.37))
	screen.set_meta("tree", sc)
	var tree: Dictionary = data.tree
	var place := func():
		for c in web.get_children():
			web.remove_child(c)
			c.queue_free()
		web.lines.clear()
		var sz := web.size
		var pos := func(k: String) -> Vector2: return Vector2(tree[k].x / 100.0 * sz.x, tree[k].y / 138.0 * sz.y)
		for k in Data.TREE:
			for u in Data.TREE[k].up:
				var on := sim.sk(u) > 0
				var col := Color(tree[k].k) if on else Color("4a3743")
				col.a = (0.85 if sim.sk(k) else 0.45) if on else 1.0
				web.lines.append([pos.call(u), pos.call(k), col, 4.0 if on and sim.sk(k) else 2.0])
		for k in Data.TREE:
			var l := sim.sk(k)
			var op := Meta.opened(sim, k)
			var col := Color(tree[k].k)
			var st := box(Color("251a22"), 23, Color("56434f"), 2)
			if l:
				st = box(Color("251a22").lerp(col, 0.34), 23, col, 2)
			elif op:
				st = box(Color("251a22"), 23, Color("251a22").lerp(col, 0.6), 2)
			if k == tv:
				st.shadow_color = Color.WHITE
				st.shadow_size = 3
			var key: String = k
			var b := button(st, func():
				tv = key
				sure = false
				show_tree())
			var p: Vector2 = pos.call(k)
			web.add_child(at(b, p.x - 23, p.y - 23, 46, 46))
			b.add_child(at(icon(tree[k].i, col if l or op else Color("8c7a86"), 25, 4.0 * 52 / 25), 10.5, 10.5, 25, 25))  # CSS keeps these strokes 4 px
			if Meta.can_learn(sim, k):
				b.add_child(at(panel(box(GREEN, 7, BG, 2)), 36, -3, 13, 13))
			var mx: int = Data.TREE[k].m
			if k != "root" and mx != 1:
				var badge := PanelContainer.new()
				badge.add_theme_stylebox_override("panel", box(Color("140e14"), 8, Color(0, 0, 0, 0), 0, Vector4(6, 0, 6, 0)))
				badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				badge.add_child(lbl(str(l) if mx > 1000 else ("Max" if l >= mx else "%d/%d" % [l, mx]), 12))
				b.add_child(badge)
				badge.position = Vector2(23 - badge.get_combined_minimum_size().x / 2, 39)
		web.queue_redraw()
		var to := float(scrolled)
		if show_picked:
			var y: float = pos.call(tv).y
			to = clampf(to, y + 36 - sc.size.y, maxf(0, y - 30))
			show_picked = false
		scroll_was = int(to)
		sc.set_deferred("scroll_vertical", int(to))
	web.resized.connect(place)

	var t: Dictionary = tree[tv]
	var l := sim.sk(tv)
	var mx: int = Data.TREE[tv].m
	var maxed := l >= mx
	var op := Meta.opened(sim, tv)
	var c := Meta.cost(tv, l)
	var ok := Meta.can_learn(sim, tv)
	var gd := vbox(1)
	gd.custom_minimum_size.y = 84
	var head := hbox()
	var lv := "" if tv == "root" else ("Level %d" % l if mx > 1000 else (("Learned" if l else "") if mx == 1 else "Level %d of %d" % [l, mx]))
	add(head, [grow(lbl(t.n, 18, Color(t.k), 600)), lbl(lv, 13)])
	add(gd, [head, lbl(t.d, 14, INK, 400, 0, true)])
	if not op:
		var ups: Array = Data.TREE[tv].up
		var need := "Learn " + " and ".join(ups.filter(func(u): return sim.sk(u) == 0).map(func(u): return tree[u].n))
		gd.add_child(lbl(need + " first.", 14, INK, 400, 0, true))
	elif Meta.value(tv, l) != "":
		var nx := HFlowContainer.new()
		nx.add_theme_constant_override("h_separation", 14)
		nx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nx.add_child(lbl("Now " + Meta.value(tv, l), 14))
		if not maxed:
			nx.add_child(lbl("Next " + Meta.value(tv, l + 1), 14, GREEN, 600))
		gd.add_child(nx)
	v.add_child(gd)

	var al := Meta.learn_all(sim)
	var nc := Meta.cost(al.next, int(al.lv.get(al.next, 0)))
	var pts := func(x: int) -> String: return "%d point%s" % [x, "" if x == 1 else "s"]
	var title := "Pick a skill" if tv == "root" else ("Fully learned" if maxed else ("Level up" if l else "Learn"))
	var small: String = "to learn it" if tv == "root" else ("" if maxed else ("locked" if not op else (pts.call(c) if ok else "needs %d more point%s" % [c - sp, "" if c - sp == 1 else "s"])))
	var two := hbox(7)
	var all_small: String = "%d of %s saved" % [sp, pts.call(nc)] if not al.n else ("%d new, %s" % [al.n, pts.call(al.sum)] if al.fresh == al.n else "+%d level%s, %s" % [al.n, "s" if al.n > 1 else "", pts.call(al.sum)])
	add(two, [grow(go(title, small, func(): _learn(), ok, false, 52)), grow(go("Learn all", all_small, func(): _learn_all(), al.n > 0, false, 52))])
	if tv != "root" and l:
		var free := Meta.can_unlearn(sim, tv)
		var un := go("Unlearn", "+" + pts.call(Meta.cost(tv, l - 1)) if free else "in use", func(): _unlearn(), free, true, 52)
		un.custom_minimum_size.x = 78
		two.add_child(un)
	v.add_child(two)
	refresh_screen = show_tree

func open_tree() -> void:
	sure = false
	show_picked = true
	if not Meta.can_learn(sim, tv):
		for k in Data.TREE:
			if Meta.can_learn(sim, k):
				tv = k
				break
	show_tree()

func _learn() -> void:
	if not Meta.can_learn(sim, tv):
		return
	sim.gear.sp = int(sim.gear.sp) - Meta.cost(tv, sim.sk(tv))
	sim.gear.tree[tv] = sim.sk(tv) + 1
	sure = false
	m.chord(3, 0.07)
	m.buzz(35)
	m.store()
	show_tree()

func _unlearn() -> void:
	if not Meta.can_unlearn(sim, tv):
		return
	Meta.unlearn(sim, tv)
	sure = false
	m.ping(5, 0.3, 0.06)
	m.buzz(25)
	m.store()
	show_tree()

## with nothing affordable it points at the skill it is saving for
func _learn_all() -> void:
	var o := Meta.learn_all(sim)
	sure = false
	if not o.n:
		tv = o.next
		show_picked = true
		show_tree()
		return
	sim.gear.sp = int(sim.gear.sp) - o.sum
	sim.gear.tree = o.lv
	m.chord(4, 0.07)
	m.buzz(35)
	m.store()
	show_tree()

func _reset() -> void:
	if not sure:
		sure = true
		show_tree()
		return
	Meta.reset_tree(sim)
	sure = false
	tv = "b1"
	m.store()
	show_tree()

# ---- awards ----
func show_awards(keep_scroll := -1) -> void:
	var old := 0
	if screen and screen.has_meta("sc") and screen.get_meta("tab") == award_tab:
		old = screen.get_meta("sc").scroll_vertical
	var v := _sheet(9)
	if award_tab == 0:
		_missions(v)
		return
	if award_tab == 2:
		_boss_log(v, old if keep_scroll < 0 else keep_scroll)
		return
	if award_tab == 3:
		_records(v)
		return
	var stars := sim.stars
	v.add_child(_header("Achievements", lbl("%d star%s" % [stars, "" if stars == 1 else "s"], 15, Color("ffd35c"), 600)))
	v.add_child(_award_tabs())
	v.add_child(lbl("Each star adds 1%% gold for good%s." % (": +%d%% now" % stars if stars else ""), 13, SOFT, 400, 0, true))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := vbox(7)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	screen.set_meta("sc", sc)
	screen.set_meta("tab", 1)
	var weight := {}
	for k in Meta.feat_keys():
		weight[k] = 9.0 if Meta.ready(sim, k) else (-1.0 if Meta.once(k) and Meta.got(sim, k) else Meta.progress(sim, k) / Meta.goal(k, Meta.got(sim, k)))
	var keys := Meta.feat_keys()
	keys.sort_custom(func(a, b): return weight[a] > weight[b])
	var any := false
	for k in keys:
		any = any or Meta.ready(sim, k) > 0
		list.add_child(_award(k))
	v.add_child(go("Collect all", "", func():
		for k in Meta.feat_keys():
			m.claim(k)
		show_awards(), any))
	sc.set_deferred("scroll_vertical", old if keep_scroll < 0 else keep_scroll)
	refresh_screen = show_awards

## the two halves of the Awards page
func _award_tabs() -> Control:
	return _tabs(["Missions", "Feats", "Bosses", "Records"], award_tab, func(i):
		award_tab = i
		show_awards(0))

func _tabs(names: Array, current: int, act: Callable) -> Control:
	var h := hbox(6)
	for i in names.size():
		var on := current == i
		var text := lbl(names[i], 14, DARK if on else SOFT, 600, HORIZONTAL_ALIGNMENT_CENTER)
		var b := button(box(GO if on else PANEL, 10), func(): act.call(i), center(text))
		b.custom_minimum_size.y = 38
		h.add_child(grow(b))
	return h

## the three missions running and today's: each pays itself out as it is finished
func _missions(v: VBoxContainer) -> void:
	var g: Dictionary = sim.gear.missions
	v.add_child(_header("Missions", lbl("%d done" % int(g.get("done", 0)), 15, GOLD, 600)))
	v.add_child(_award_tabs())
	var pay := Goals.reward(sim)
	v.add_child(lbl("Each pays %d bolts. Every fifth adds a gear piece." % pay, 13, SOFT, 400, 0, true))
	for q in g.get("list", []):
		v.add_child(_mission(q, "", GREEN))
	var d: Dictionary = g.get("daily", {})
	if not d.is_empty():
		v.add_child(_mission(d, "Daily: %d bolts and %d gear pieces" % [pay * Goals.DAILY_BOLTS, Goals.DAILY_COPIES], GOLD))
	screen.set_meta("tab", 0)
	refresh_screen = show_awards

func _mission(q: Dictionary, note_: String, col: Color) -> PanelContainer:
	var list := vbox(5)
	if note_ != "":
		list.add_child(lbl(note_, 13, col, 600, 0, true))
	var done: bool = q.get("done", false)
	var head := hbox(8)
	add(head, [grow(lbl(Goals.words(q), 15, INK, 600, 0, true)), lbl("Done" if done else "%s / %s" % [Data.commas(Goals.have(sim, q)), Data.commas(int(q.goal))], 13, col if done else SOFT, 600)])
	list.add_child(head)
	var bar := Control.new()
	bar.custom_minimum_size.y = 6
	var track := panel(box(Color(1, 1, 1, 0.11), 3))
	var fill := panel(box(col, 3))
	bar.add_child(at(track, 0, 0, 310, 6))
	bar.add_child(at(fill, 0, 0, 310 * (1.0 if done else Goals.part(sim, q)), 6))
	list.add_child(bar)
	return _card(list)

## the mission nearest to done, as a small chip clear of the drill; a tap opens them all
const GOAL_W := 112.0

func _goal_build() -> void:
	goal_bar = button(box(Color("1c1219a0"), 8), func():
		award_tab = 0
		m.open_screen(6))
	goal_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(at(goal_bar, 12, 94, GOAL_W, 22))
	goal_l = lbl("", 11, INK, 500)
	goal_bar.add_child(at(goal_l, 7, 2, 70, 15))
	goal_l.clip_text = true
	goal_n = lbl("", 11, GREEN, 600, HORIZONTAL_ALIGNMENT_RIGHT)
	goal_bar.add_child(at(goal_n, GOAL_W - 41, 2, 34, 15))
	goal_bar.add_child(at(panel(box(Color(1, 1, 1, 0.11), 1)), 7, 17, GOAL_W - 14, 2))
	goal_fill = panel(box(GREEN, 1))
	goal_bar.add_child(at(goal_fill, 7, 17, 0, 2))

func _goal_paint(delta: float) -> void:
	var q := Goals.nearest(sim)
	goal_bar.visible = not q.is_empty() and m.open == 0 and not (sim.boss_at > 0 and not sim.warping) and not (toast and toast.visible)
	if not goal_bar.visible:
		return
	goal_bar.position.y = TOP + (118.0 if sim.timers().size() else 94.0)  # under the power-up bars
	goal_l.text = Goals.SHORT.get(q.k, "Mission")
	goal_n.text = "%d%%" % floori(Goals.part(sim, q) * 100)
	_glide(goal_fill, (GOAL_W - 14) * Goals.part(sim, q), delta)

## bests and totals, and the last few dives as bars
func _records(v: VBoxContainer) -> void:
	v.add_child(_header("Records", lbl("Best %d m" % int(sim.gear.best), 15, GREEN, 600)))
	v.add_child(_award_tabs())
	var beats := 0
	for r in sim.gear.log.values():
		beats += int(r.n)
	var st: Dictionary = sim.gear.st
	var rows_ := [["Dives ended", Data.fmt(float(st.get("dives", 0)))], ["Metres drilled", Data.fmt(float(st.get("m", 0)))],
		["Rocks broken", Data.fmt(float(st.get("rock", 0)))], ["Gold blocks", Data.fmt(float(st.get("gold", 0)))],
		["Overdrives", Data.fmt(float(st.get("over", 0)))], ["Bosses beaten", str(beats)]]
	v.add_child(_group(rows_.map(func(pair): return _line(pair[0], "", lbl(pair[1], 15, GOLD, 600, HORIZONTAL_ALIGNMENT_RIGHT), 36.0))))
	v.add_child(lbl("Your last dives", 16, INK, 600))
	var hist: Array = sim.gear.hist
	if hist.is_empty():
		v.add_child(lbl("End a dive and its depth shows here.", 13, SOFT, 400, 0, true))
	else:
		var top := 1
		for d in hist:
			top = maxi(top, int(d))
		var bars := hbox(4)
		bars.custom_minimum_size.y = 130
		for i in Sim.HIST:
			var col := vbox(3)
			col.alignment = BoxContainer.ALIGNMENT_END
			if i < hist.size():
				var d := int(hist[i])
				var num := lbl(("%.1fk" % (d / 1000.0)) if d >= 1000 else str(d), 10, INK, 500, HORIZONTAL_ALIGNMENT_CENTER)
				col.add_child(num)
				var bar := panel(box(Color("ffc77f") if i == hist.size() - 1 else Color("8a6a52"), 4))
				bar.custom_minimum_size.y = _bar_height(d, top)
				col.add_child(bar)
			bars.add_child(grow(col))
		v.add_child(bars)
		v.add_child(lbl("Oldest on the left, newest on the right.", 12, SOFT, 400, 0, true))
	screen.set_meta("tab", 3)
	refresh_screen = show_awards

## a bar's height for this depth against the deepest shown
func _bar_height(d: int, top: int) -> float:
	return maxf(4.0, 100.0 * d / top)

## the five creatures: unlocked as they are beaten, with how you have done against each
func _boss_log(v: VBoxContainer, scroll: int) -> void:
	var found := 0
	for k in Data.BOSSES.size():
		if _beaten(k):
			found += 1
	v.add_child(_header("Boss log", lbl("%d of %d beaten" % [found, Data.BOSSES.size()], 15, Color("ff9adb"), 600)))
	v.add_child(_award_tabs())
	v.add_child(lbl("One waits every %d m, in this order, then they come round again, tougher. Beat one 5, 15 and 30 times for a skill point each, and 30 also earns its trophy, a boost for good. The glowing patch is its weak spot: aim there for 1.5x laser damage. The sixth, every 3,000 m, shields itself: aim at the lit seal to break through." % Sim.BOSS_EVERY, 13, SOFT, 400, 0, true))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := vbox(7)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	screen.set_meta("sc", sc)
	screen.set_meta("tab", 2)
	for k in Data.BOSSES.size():
		list.add_child(_boss_card(k))
	sc.set_deferred("scroll_vertical", scroll)
	refresh_screen = show_awards

## beaten since the log began, or broken before it did (the depths are the same)
func _beaten(k: int) -> bool:
	# the warden joined later, so an old record depth says nothing about it
	return sim.gear.log.has(str(k)) or (k != Data.WARDEN_KIND and int(sim.gear.boss_best) >= (k + 1) * Sim.BOSS_EVERY)

func _boss_card(k: int) -> Control:
	var z: Dictionary = Data.BOSSES[k]
	var won := _beaten(k)
	var art := PanelContainer.new()
	art.add_theme_stylebox_override("panel", box(PANEL, 15, Color(0, 0, 0, 0), 0, Vector4(10, 10, 10, 10)))
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := hbox(12)
	var frame := panel(box(Color("140e14"), 11))
	frame.custom_minimum_size = Vector2(100, 76)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(Data.boss_image(k, null if won else Color("4a3743")))
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# whole multiples of a pixel, so the blocks stay square
	var size := Vector2(pic.texture.get_size())
	var n := maxf(1.0, floorf(minf(92.0 / size.x, 68.0 / size.y)))
	frame.add_child(at(pic, (100 - size.x * n) / 2, (76 - size.y * n) / 2, size.x * n, size.y * n))
	var mid := vbox(1)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var first := (k + 1) * Sim.BOSS_EVERY
	var lines: Array = [lbl(z.name if won else "???", 16, INK if won else SOFT, 600)]
	if won:
		lines.append(lbl(z.move, 13, SOFT, 400, 0, true))
		var e: Dictionary = sim.gear.log.get(str(k), {})
		if e.is_empty():
			lines.append(lbl("Beaten before the log began", 13, INK, 400, 0, true))
		else:
			lines.append(lbl("Beaten %d time%s, best %.1f s" % [int(e.n), "" if int(e.n) == 1 else "s", float(e.best)], 13, GREEN, 600, 0, true))
			lines.append(lbl("Deepest: %d m" % int(e.deep), 13, INK, 400, 0, true))
			var level := Sim.mastery(int(e.n))
			var progress := "Mastered" if level >= Sim.MASTERY.size() else "Mastery %d of %d, next at %d beats" % [level, Sim.MASTERY.size(), Sim.MASTERY[level]]
			lines.append(lbl(progress, 13, GOLD, 600, 0, true))
		if k < Data.TROPHIES.size():
			var mine := sim.trophy(k)
			lines.append(lbl(("Trophy: %s" if mine else "Trophy at 30 beats: %s") % Data.TROPHIES[k], 13, GREEN if mine else SOFT, 600 if mine else 400, 0, true))
	else:
		lines.append(lbl("Waits every %d m" % first if k == Data.WARDEN_KIND else "Waits at %d m" % first, 13, SOFT, 400, 0, true))
	add(mid, lines)
	add(row, [frame, grow(mid)])
	art.add_child(row)
	return art

func _award(k: String) -> Control:
	var z: Dictionary = data.feats[k]
	var col := Color(z.c) if z.get("c") != null else GOLD
	var c := Meta.ready(sim, k)
	var fin := Meta.once(k) and Meta.got(sim, k) >= 1
	var t := 0 if fin else Meta.got(sim, k) + maxi(0, c - 1)
	var goal := Meta.goal(k, t)
	var val := minf(goal, Meta.progress(sim, k))
	var art := PanelContainer.new()
	art.add_theme_stylebox_override("panel", box(Color("1c1219").lerp(col, 0.24) if c else PANEL, 15, Color(0, 0, 0, 0), 0, Vector4(8, 9, 9, 9)))
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	if fin and not c:
		art.modulate.a = 0.6
	var row := hbox(10)
	var med := panel(box(Color("1c1219").lerp(col, 0.22), 20))
	med.custom_minimum_size = Vector2(40, 40)
	med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	med.add_child(at(icon(z.i, col, 23, 4), 8.5, 8.5, 23, 23))
	if Meta.got(sim, k) and not Meta.once(k):
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", box(Color("140e14"), 8, Color(0, 0, 0, 0), 0, Vector4(5, 0, 5, 0)))
		badge.add_child(lbl(str(Meta.got(sim, k)), 12, Color("ffd35c"), 600, HORIZONTAL_ALIGNMENT_CENTER))
		med.add_child(badge)
		badge.position = Vector2(20 - badge.get_combined_minimum_size().x / 2, 30)
	var mid := vbox(1)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var prog := panel(box(Color("140e14"), 9))
	prog.custom_minimum_size = Vector2(0, 17)
	var bar := panel(box(Color("140e14").lerp(col, 0.48), 9))
	prog.add_child(bar)
	var pl := lbl("Done" if fin else "%s / %s" % [Meta.trim(floorf(val)), Meta.trim(goal)], 12, INK, 400, HORIZONTAL_ALIGNMENT_CENTER)
	prog.add_child(pl)
	var part := 1.0 if fin else val / goal
	prog.resized.connect(func():
		bar.size = Vector2(prog.size.x * part, 17)
		bar.visible = part > 0.02
		at(pl, 0, 0, prog.size.x, 17))
	add(mid, [lbl(z.n, 15, INK, 600), lbl(Meta.desc(k, goal), 13, SOFT, 400, 0, true), prog])
	var right: Control
	if c:
		var b := go("Collect ×%d" % c if c > 1 else "Collect", Meta.pay(sim, k, c), func():
			if m.claim(k):
				show_awards())
		right = b
	else:
		right = lbl("" if fin else Meta.pay(sim, k, 1), 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true)
	right.custom_minimum_size.x = 82
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add(row, [med, grow(mid), right])
	art.add_child(row)
	return art

# ---- pop-ups ----
func _title(v: Control, text: String) -> void:
	v.add_child(lbl(text, 30, INK, 600, HORIZONTAL_ALIGNMENT_CENTER, true, true))

func _damage_rows(v: Control, small: bool) -> void:
	var total := 0.0
	for x in sim.tally:
		total += x
	var rows := []
	for i in 6:
		if sim.tally[i] > 0:
			rows.append([i, sim.tally[i]])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var list := vbox(5 if small else 9)
	for r in rows:
		var col := Color(DSRC[r[0]][1])
		var one := vbox(3)
		var line := hbox(8)
		var share: float = r[1] / total
		var pc := lbl("<1%" if share < 0.01 else "%d%%" % roundi(share * 100), 14 if small else 15, INK, 600, HORIZONTAL_ALIGNMENT_RIGHT)
		pc.custom_minimum_size.x = 46
		add(line, [grow(lbl(DSRC[r[0]][0], 14 if small else 15, INK, 600)), pc])
		var track := panel(box(Color("3a2933"), 4))
		var h := 5.0 if small else 7.0
		track.custom_minimum_size.y = h
		var fill := panel(box(col, 4))
		track.add_child(fill)
		var part: float = r[1] / rows[0][1]
		track.resized.connect(func(): fill.size = Vector2(track.size.x * part, h))
		add(one, [line, track])
		list.add_child(one)
	if rows.is_empty():
		list.add_child(lbl("Nothing yet. Dig a little first.", 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(list)

func show_damage() -> void:
	var v := _cover()
	_title(v, "Damage this dive")
	_damage_rows(v, false)
	if sim.tally[5] > 0:
		v.add_child(lbl("Falling rock is not a weapon. It is chunks you cut loose, which break and hit the ground below.", 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(go("Keep digging", "", func(): m.close()))

func _card(inner: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, 12, Color(0, 0, 0, 0), 0, Vector4(12, 10, 12, 10)))
	p.add_child(inner)
	return p

var warp_l: Label
var warp_fx: Control
var warp_t := 0.0

func show_warp() -> void:
	var v := _cover(8)
	warp_t = 0.0
	warp_fx = Control.new()
	warp_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warp_fx.draw.connect(_warp_draw)
	screen.add_child(at(warp_fx, 0, 0, WD, HT))
	screen.move_child(warp_fx, 1)  # over the night sky, under the words
	_title(v, "Warping")
	warp_l = lbl("0 m", 34, GOLD, 600, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(warp_l)

func warp_frame(t: float, depth: int) -> void:
	warp_t = t
	var k := clampf(t / (m.WARP_S - 0.6), 0.0, 1.0)
	warp_l.text = "%d m" % int(depth * k * k * (3.0 - 2.0 * k))
	warp_fx.queue_redraw()

## rock and gold rushing past, rings pulsing out, a bar, and a flash on arrival
func _warp_draw() -> void:
	var mid := Vector2(WD / 2, HT / 2)
	var rise := clampf(warp_t / 1.2, 0.0, 1.0)
	var cols := [Color("ffd35c"), Color("8ff5ff"), Color("ff7a5a"), Color("c9a2ff"), Color("fff1dc")]
	for i in 110:
		var a := fposmod(i * 2.39996, TAU)
		var far := fposmod(i * 0.137 + warp_t * (0.45 + (i % 7) * 0.09) * (0.4 + rise), 1.0)
		var dir := Vector2(cos(a), sin(a))
		var from_ := 46.0 + far * far * 430.0
		var col: Color = cols[i % cols.size()]
		col.a = far * (0.35 + 0.55 * rise)
		warp_fx.draw_line(mid + dir * from_, mid + dir * (from_ + 8.0 + far * 70.0 * (0.3 + rise)), col, 1.0 + far * 2.6, true)
	for i in 3:
		var k := fposmod(warp_t * 0.8 + i / 3.0, 1.0)
		warp_fx.draw_arc(mid, 30.0 + k * 260.0, 0, TAU, 64, Color(0.56, 0.96, 1.0, (1.0 - k) * 0.35), 2.0 + k * 3.0, true)
	warp_fx.draw_circle(mid, 90.0 + sin(warp_t * 9.0) * 6.0, Color(BG, 0.82))
	var done := clampf(warp_t / m.WARP_S, 0.0, 1.0)
	warp_fx.draw_rect(Rect2(60, HT - 120, WD - 120, 6), Color(1, 1, 1, 0.14))
	warp_fx.draw_rect(Rect2(60, HT - 120, (WD - 120) * done, 6), Color("8ff5ff"))
	var flash := clampf((warp_t - (m.WARP_S - 0.35)) / 0.35, 0.0, 1.0)
	if flash > 0:
		warp_fx.draw_rect(Rect2(0, 0, WD, HT), Color(1, 0.96, 0.88, flash * 0.75))

## what the dive that just ended came to, next to the one before
func show_summary(now: Dictionary, was: Dictionary) -> void:
	var v := _cover(11)
	_title(v, "Dive done")
	if now.get("record", false):
		v.add_child(lbl("New best depth!", 18, GOLD, 600, HORIZONTAL_ALIGNMENT_CENTER))
	var card := vbox(8)
	for e in [["Depth", "depth", "%s m"], ["Rocks broken", "rocks", "%s"], ["Bolts", "bolts", "%s"], ["Boost", "boost", "+%s%%"]]:
		var a := float(now.get(e[1], -1))
		if a < 0:
			continue
		var text: String = e[2] % (_num(a) if e[1] == "boost" else Data.fmt(a))
		var line := hbox(8)
		add(line, [grow(lbl(e[0], 15, SOFT)), lbl(text, 17, GOLD, 600)])
		var b := float(was.get(e[1], -1))
		if b >= 0:
			var d := a - b
			var t: String = "same" if is_zero_approx(d) else ("+" if d > 0 else "-") + (_num(absf(d)) + "%" if e[1] == "boost" else Data.fmt(absf(d)))
			var c := lbl(t, 13, GREEN if d > 0 else SOFT, 600, HORIZONTAL_ALIGNMENT_RIGHT)
			c.custom_minimum_size.x = 62
			line.add_child(c)
		card.add_child(line)
	v.add_child(_card(card))
	if not was.is_empty():
		v.add_child(lbl("The small numbers compare with your last dive.", 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(go("Keep digging", "", func(): m.keep_digging()))

## a boss that was not broken in time: the only way on is to end the dive
func show_lost() -> void:
	var r0: int = sim.boss_lost
	var v := _cover(14)
	_title(v, "The boss wins")
	v.add_child(lbl("Time ran out with %d%% of its health left." % maxi(1, roundi(100.0 * sim.boss_hp / sim.boss_max(r0))), 15, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	var g := sim.gain()
	var keep := vbox(4)
	add(keep, [lbl("You keep %s%s" % [Meta.bolts(sim.scrap()), " and +%s%% damage and gold" % _num(g) if g else ""], 16, GOLD, 600, HORIZONTAL_ALIGNMENT_CENTER, true)])
	v.add_child(_card(keep))
	var next: float = Sim.GRUDGE * mini(int(sim.gear.grudge.get(str(r0), 0)) + 1, Sim.GRUDGE_MAX)
	v.add_child(lbl(("You restart at %d m, just after the last boss." % (r0 - Sim.BOSS_EVERY + 1)) if r0 > Sim.BOSS_EVERY else "You start again from the top.", 15, INK, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(lbl("Next try: +%d%% damage against it, on top of your level and skill bonus." % roundi(next * 100), 15, GREEN, 600, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(go("End dive and retry", "", func(): m.end_dive()))

func show_end() -> void:
	var v := _cover(11)
	_title(v, "End this dive?")
	var g := sim.gain()
	var pw: float = sim.gear.pow
	var boost := vbox()
	add(boost, [lbl("+%s%% damage and gold" % _num(g) if g else "No boost yet", 22, GOLD, 600, HORIZONTAL_ALIGNMENT_CENTER, true),
		lbl("For good%s. %s now.%s" % [", %s%% in total" % _num(roundf((pw + g) * 10) / 10) if pw else "", Meta.bolts(sim.scrap()), " This is the most one dive gives." if g >= Sim.BOOST else ""] if g else "It grows as digging slows, from 300 m down. You still get %s." % Meta.bolts(sim.scrap()), 14, INK, 400, HORIZONTAL_ALIGNMENT_CENTER, true)])
	v.add_child(_card(boost))
	var kl := vbox(4)
	for r in [["Keep", "gear, bolts, skills, awards, boosts"], ["Start over", "depth, gold, weapon levels, perks"]]:
		var line := hbox(5)
		add(line, [lbl(r[0], 14, GOLD, 600), grow(lbl(r[1], 14, INK, 400, 0, true))])
		kl.add_child(line)
	v.add_child(_card(kl))
	_damage_rows(v, true)
	var pace := Meta.pace(sim)
	var t := "" if pace < 0 else "You dig %d m a minute now. " % pace
	var why := t + ("That is still a good speed, so there is no hurry." if t != "" else "Worth doing once digging takes much longer than it did at the start.")
	if sim.boss_at:
		why = "You are in a boss fight. Ending now counts as running away: you restart after the previous boss, with no damage bonus."
	elif sim.front < 300:
		why = "It is early to stop. The first few hundred metres are the easy part."
	elif Meta.maxed(sim):
		why = "End dive recommended: maximum boost reached. It also moves the hard rock %d m deeper." % Sim.PUSH
	v.add_child(lbl(why, 14, INK, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	# hold for 1.1 s; letting go cancels
	var hold := button(box(GO))
	hold.custom_minimum_size.y = 44
	var fill := panel(box(Color("f0824a"), 12))
	hold.add_child(at(fill, 0, 0, 0, 44))
	hold.add_child(at(lbl("Hold to end dive", 15, DARK, 600, HORIZONTAL_ALIGNMENT_CENTER), 0, 12, WD - 44, 20))
	var tw := {"t": null}
	hold.button_down.connect(func():
		m.buzz(28)
		tw.t = hold.create_tween()
		tw.t.tween_property(fill, "size:x", hold.size.x, 1.1)
		tw.t.tween_callback(func():
			m.buzz(80)
			m.end_dive()))
	hold.button_up.connect(func():
		if tw.t and tw.t.is_running():
			tw.t.kill()
			fill.size.x = 0)
	v.add_child(hold)
	v.add_child(go("Keep digging", "", func(): m.open_screen(2), true, true))

## a page inside Settings: the arrow goes back a step
func _back_header(title: String, back: Callable) -> Control:
	var h := hbox(8)
	var b := button(box(PANEL, 12), back, center(icon("M32 12L18 26l14 14", INK, 20, 5)), Vector4(0, 9, 0, 9))
	b.custom_minimum_size = Vector2(40, 38)
	add(h, [b, grow(lbl(title, 24, INK, 600))])
	return h

func show_move(as_code := false) -> void:
	var v := _sheet(12, Vector4(12, 16, 12, 14))
	var files: bool = m.can_pick_files() and not as_code
	v.add_child(_back_header("Move save", func():
		if as_code:
			show_move()
		else:
			m.open_screen(4)))
	v.add_child(lbl("Save it to a file, then load that file on your other device." if files else "Copy this code to your other device, paste it there and tap Load.", 15, SOFT, 400, 0, true))
	var note := lbl("", 14, GOLD, 500, 0, true)
	if files:
		var found := {"q": null}
		var replace := go("Replace my save", "", func(): m.load_code(found.q))
		replace.visible = false
		var then := func(text: String, q):
			note.text = text
			found.q = q
			replace.visible = q != null
		v.add_child(_group([
			_tap_line("Save to file", "", _arrow(), func(): m.pick_save(true, then)),
			_tap_line("Load from file", "", _arrow(), func(): m.pick_save(false, then)),
			_tap_line("Use a code instead", "", _arrow(), func(): show_move(true))]))
		add(v, [note, replace])
		return
	var box_ := TextEdit.new()
	box_.custom_minimum_size.y = 150
	box_.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box_.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	box_.add_theme_font_size_override("font_size", 12)
	box_.add_theme_stylebox_override("normal", box(Color("140e14"), 12, Color("56434f"), 2, Vector4(10, 10, 10, 10)))
	box_.text = m.save_code()
	v.add_child(box_)
	var again := {"code": ""}
	var copy := go("Copy code", "", func():
		DisplayServer.clipboard_set(box_.text)
		note.text = "Copied.")
	var load_ := go("Load pasted code", "", func():
		var q = m.read_code(box_.text)
		if q == null:
			note.text = "That isn't a full save code. Copy it again and paste all of it."
		elif again.code != box_.text:
			again.code = box_.text
			note.text = "Best %d m, %d bolts. This replaces the save here. Tap Load again to do it." % [int(q.get("best", 0)), int(q.get("parts", 0))]
		else:
			m.load_code(q), true, true)
	var two := hbox(8)
	add(two, [grow(copy), grow(load_)])
	add(v, [two, note])

## draws the perk pictures ahead of time, one a frame, so the first pop-ups do not stutter
const BLUR := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 7.0;
	vec3 c = textureLod(screen, SCREEN_UV, 2.6).rgb * 0.36;
	c += textureLod(screen, SCREEN_UV + px, 2.6).rgb * 0.16;
	c += textureLod(screen, SCREEN_UV - px, 2.6).rgb * 0.16;
	c += textureLod(screen, SCREEN_UV + vec2(px.x, -px.y), 2.6).rgb * 0.16;
	c += textureLod(screen, SCREEN_UV - vec2(px.x, -px.y), 2.6).rgb * 0.16;
	COLOR = vec4(mix(c, vec3(0.05, 0.03, 0.06), 0.62), 1.0);
}"""
var blur_mat: ShaderMaterial

## a soft, darkened copy of whatever is behind it
func _blur() -> ColorRect:
	if blur_mat == null:
		blur_mat = ShaderMaterial.new()
		blur_mat.shader = Shader.new()
		blur_mat.shader.code = BLUR
	var r := ColorRect.new()
	r.material = blur_mat
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _warm() -> void:
	var first := _blur()  # drawn once at the start, so the first perk pop-up does not stall on it
	add_child(first)
	at(first, 0, 0, 1, 1)
	for i in 3:
		await m.get_tree().process_frame
	first.queue_free()
	for d in Data.DECK + Data.REPEAT:
		await m.get_tree().process_frame
		icon(data.deck[{"power": "big", "riches": "gold", "cache": "over"}.get(d[0], d[0])], Data.RAR[d[3]][1], 52, 3.4).free()

func show_away(h: Dictionary) -> void:
	var v := _cover()
	_title(v, "While you were away")
	var hours: float = h.hours
	var d := floori(hours)
	v.add_child(lbl("Your ship kept digging at %d m for %s%d min." % [sim.front, "%d h " % d if d else "", floori(fmod(hours, 1.0) * 60)], 15, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(center(svg(data.away, 120, 120, Vector2(120, 120))))
	var dl := hbox(10)
	var cols := [["+" + Data.fmt(sim.seen(h.ore)), "gold", GOLD], ["+" + Data.fmt(h.parts), "bolts", Color("8fdcc2")], ["+" + Data.fmt(h.xp), "XP", Color("8dea5a")]]
	for c in cols:
		if c[1] == "XP" and h.xp <= 0:
			continue
		var one := vbox()
		add(one, [lbl(c[0], 24 if str(c[0]).length() < 8 else 18, c[2], 400, HORIZONTAL_ALIGNMENT_CENTER), lbl(c[1], 15, INK, 400, HORIZONTAL_ALIGNMENT_CENTER)])
		dl.add_child(grow(one))
	v.add_child(dl)
	var cap := panel(box(Color("3a2933"), 4))
	cap.custom_minimum_size.y = 8
	var fill := panel(box(Color("84d3ba"), 4))
	cap.add_child(fill)
	var part: float = h.bar
	cap.resized.connect(func(): fill.size = Vector2(cap.size.x * part, 8))
	v.add_child(cap)
	var full := Meta.cap(sim)
	v.add_child(lbl("Storage is full. It holds %d hours." % full if hours >= full else "Storage fills up after %d hours." % full, 13, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(go("Collect", "", func(): m.collect()))

# ---- update pop-up ----
func show_update() -> void:
	var v := _cover()
	var up: Updater = m.up
	var is_app := not up.app.is_empty()
	_title(v, "App update available" if is_app else "Update available")
	var text := "Version %s is ready. Your progress is backed up first." % up.ver
	if is_app:
		text = {"new": "Underfall 2 app version %s is ready. Android will ask you to confirm. Your save stays." % up.app.name, "down": "Downloading... %d%%" % up.percent,
			"ask": "Downloaded. Tap Install in Android's box. If it asks, allow Underfall 2 to install apps.", "bad": "The download didn't work. Try again."}[up.app_status]
	v.add_child(lbl(text, 15, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER, true))
	if not is_app:
		if up.news.size():
			v.add_child(_news(up.news))
	if is_app and up.app_status == "down":
		var track := panel(box(Color("3a2933"), 4))
		track.custom_minimum_size.y = 8
		var fill := panel(box(GO, 4))
		track.add_child(fill)
		var part := up.percent / 100.0
		track.resized.connect(func(): fill.size = Vector2(track.size.x * part, 8))
		v.add_child(track)
	var yes := "Update now"
	if is_app and up.app_status == "ask":
		yes = "Install"
	v.add_child(go(yes, "", func():
		if is_app:
			up.install()
		else:
			m.restart(), up.app_status != "down"))
	v.add_child(go("Later", "", func(): m.later(), up.app_status != "down", true))

func _news(lines: Array) -> Control:
	return _group(lines.map(func(t): return _line(str(t), "", null, 40.0, 400)))

# ---- what changed, shown once after an update ----
func show_news() -> void:
	var v := _cover()
	_title(v, "What's new")
	v.add_child(lbl("Version " + Data.VER, 15, SOFT, 400, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_news(Data.NEWS))
	v.add_child(go("OK", "", func(): m.seen_news()))

# ---- perk choice ----
func show_pick(options: Array) -> void:
	hide_pick()
	pick = panel(box(Color(0, 0, 0, 0), 0))
	pick.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pick)
	at(pick, 0, 0, WD, HT)
	var back := _blur()
	pick.add_child(at(back, 0, 0, WD, HT))
	var v := vbox(14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pick.add_child(at(v, 9, 0, 342, HT))
	_title(v, "Level up")
	var row := hbox(7)
	pick_fill = null
	for d in options:
		var col: Color = Data.RAR[d[3]][1]
		var key: String = d[0]
		var inner := vbox(7)
		var have := sim.n(key)
		var last := lbl("Have %d" % have if have else Data.RAR[d[3]][0], 13, col, 400, HORIZONTAL_ALIGNMENT_CENTER)
		last.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		add(inner, [center(icon(data.deck[{"power": "big", "riches": "gold", "cache": "over"}.get(key, key)], col, 52, 3.4)), lbl(d[1], 15, INK, 600, HORIZONTAL_ALIGNMENT_CENTER, true), lbl(Data.perk_text(key, have, sim), 13, Color("e6dad2"), 500, HORIZONTAL_ALIGNMENT_CENTER, true), last])
		var b := button(box(Color("1c1219").lerp(col, 0.26), 18, col, 3), func(): m.tap_perk(key))
		b.custom_minimum_size.y = 230  # room for a two-line name over a four-line description
		if key == sim.fav and sim.gear.pick:
			pick_fill = panel(box(Color(col, 0.22), 15))
			b.add_child(at(pick_fill, 3, 3, 0, 0))
		var mc := MarginContainer.new()
		mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for s in [["left", 6], ["top", 14], ["right", 6], ["bottom", 10]]:
			mc.add_theme_constant_override("margin_" + s[0], s[1])
		mc.add_child(inner)
		b.add_child(mc)
		mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_child(grow(b))
	v.add_child(row)
	if sim.gear.pick:
		v.add_child(lbl("Auto pick: %s. Tap another perk to change it." % sim.prio()[0], 14, INK, 400, HORIZONTAL_ALIGNMENT_CENTER, true))

func pick_progress(p: float) -> void:
	if pick_fill:
		var b := pick_fill.get_parent() as Control
		var h := (b.size.y - 6) * clampf(p, 0, 1)
		pick_fill.position = Vector2(3, b.size.y - 3 - h)
		pick_fill.size = Vector2(b.size.x - 6, h)

func hide_pick() -> void:
	if pick:
		remove_child(pick)
		pick.queue_free()
		pick = null
		pick_fill = null
