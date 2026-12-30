extends Node2D
## Draws the world each frame from a Sim. Layers: sky, rock (shader), things, glow (added light), top.

const W := Data.W
const H := Data.H
const CS := Data.CS
const C := Data.C
const RN := 76  # rows of cells in view

class Layer:
	extends Node2D
	var paint: Callable
	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)

var sim: Sim
var sky := Layer.new()
var rock := ColorRect.new()
var things := Layer.new()
var glow := Layer.new()
var top := Layer.new()
var words := Layer.new()  # text has its own layer, smoothed, over the sharp pixel art
var mat := ShaderMaterial.new()
var cells_img: Image
var cells_tex: ImageTexture
var bytes := PackedByteArray()
var row_noise := {}  # row -> [PackedFloat32Array shade noise, PackedFloat32Array hue]
var noise_seed := -1
var nug: Array = []
var bomb: Texture2D
var gem: Texture2D
var crate: Texture2D
var drone: Array = []
var ship_cache := {}
var font: Font

func _ready() -> void:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/Rubik.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	var fall: Array[Font] = [ThemeDB.fallback_font]
	f.fallbacks = fall
	font = f
	words.paint = _words
	words.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sky.paint = _sky
	things.paint = _things
	glow.paint = _glow
	top.paint = _top
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	mat.shader = preload("res://rock.gdshader")
	rock.size = Vector2(W, H)
	rock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rock.material = mat
	for n in [sky, rock, things, glow, top, words]:
		add_child(n)
	cells_img = Image.create(C + 2, RN, false, Image.FORMAT_RGBA8)
	cells_tex = ImageTexture.create_from_image(cells_img)
	bytes.resize((C + 2) * RN * 4)
	mat.set_shader_parameter("cells", cells_tex)
	var g := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			g.set_pixel(x, y, Color(Sim.hashf(x, y, 71), Sim.noise(x * 0.42, y * 0.42, 72), 0, 1))
	mat.set_shader_parameter("grain", ImageTexture.create_from_image(g))
	_make_sprites()

func refresh() -> void:
	_rock()
	for n in [sky, things, glow, top, words]:
		n.queue_redraw()
	var sh := Vector2.ZERO
	if sim.shake > 0:
		var q := minf(6.0 if sim.boom != null else 2.0, sim.shake * 0.17)  # a kaboom shakes harder
		sh = Vector2(sin(sim.tick * 0.55) * q, cos(sim.tick * 0.43) * q)
	things.position = Vector2(0, -sim.cam) + sh
	glow.position = things.position
	top.position = things.position
	words.position = things.position
	rock.position = sh

# ---- rock ----
func _noise_row(r: int) -> Array:
	var v = row_noise.get(r)
	if v != null:
		return v
	var shade := PackedFloat32Array()
	var hue := PackedFloat32Array()
	for i in C + 2:
		var c := i - 1
		shade.append(Sim.noise(c * 0.35, r * 0.35, sim.seed_ + 40))
		hue.append(Data.LAYERS[posmod(floori(maxf(0, r + (Sim.noise(c * 0.16, r * 0.09, 77) - 0.5) * 9) / Data.LAY), 5)][1])
	v = [shade, hue]
	row_noise[r] = v
	return v

func _rock() -> void:
	if noise_seed != sim.seed_ or row_noise.size() > 600:
		row_noise.clear()
		noise_seed = sim.seed_
	var top_row := floori(sim.cam / CS) - 1
	var w := C + 2
	# which cells are rock, with a margin of one for the neighbours
	var T := PackedByteArray()
	var tw := w + 2
	T.resize(tw * (RN + 2))
	for jj in RN + 2:
		var r := top_row + jj - 1
		if r < 0:
			continue
		var t := sim.row(r).t
		for ii in tw:
			T[jj * tw + ii] = 1 if t[clampi(ii - 2, 0, C - 1)] else 0
	# distance to open air drives the light
	var dist := PackedFloat32Array()
	dist.resize(w * RN)
	for j in RN:
		for i in w:
			var k := j * w + i
			if not T[(j + 1) * tw + i + 1]:
				dist[k] = 0
				continue
			var d := 9.0
			if j:
				d = minf(d, dist[k - w] + 1)
				if i:
					d = minf(d, dist[k - w - 1] + 1.4)
				if i < w - 1:
					d = minf(d, dist[k - w + 1] + 1.4)
			if i:
				d = minf(d, dist[k - 1] + 1)
			dist[k] = d
	for j in range(RN - 1, -1, -1):
		var r := top_row + j
		var nr := _noise_row(maxi(0, r))
		var shade: PackedFloat32Array = nr[0]
		var hue: PackedFloat32Array = nr[1]
		var q: Sim.Row = sim.row(r) if r >= 0 else null
		for i in range(w - 1, -1, -1):
			var k := j * w + i
			var d := dist[k]
			if d:
				if j < RN - 1:
					d = minf(d, dist[k + w] + 1)
					if i < w - 1:
						d = minf(d, dist[k + w + 1] + 1.4)
					if i:
						d = minf(d, dist[k + w - 1] + 1.4)
				if i < w - 1:
					d = minf(d, dist[k + 1] + 1)
				dist[k] = d
			var cc := clampi(i - 1, 0, C - 1)
			var nz := shade[i]
			var e := exp(-(maxf(1, d) - 1) * 0.42)
			var l := 0.075 + e * 0.3 + nz * 0.1 * (0.3 + e)
			if q != null:
				if q.f[cc]:
					l += q.f[cc] * 0.026
				if q.k[cc]:
					l += 0.12
			var col := Sim.hsl(hue[i] + nz * 22 - 11, 0.52, minf(0.93, l))
			var boss: bool = q != null and q.t[cc] == 6
			if boss:  # a slow violet glow
				col = Sim.hsl(305 + nz * 30, 0.62, minf(0.82, l + 0.16 + 0.07 * sin(sim.tick * 0.07 + cc * 0.5)))
			if q != null and q.t[cc] and q.h[cc] < q.m[cc]:
				# damaged rock turns a lighter shade of itself, more so the closer it is to breaking
				var hurt := clampf(1.0 - q.h[cc] / q.m[cc], 0.0, 1.0)
				col = Sim.hsl(hue[i] + nz * 22 - 11, 0.56, minf(0.72, l + 0.04 + 0.17 * hurt))
			var p := (j + 1) * tw + i + 1
			var solid_f := T[p] * 0.62 + (T[p - 1] + T[p + 1] + T[p - tw] + T[p + tw]) * 0.095
			var o := k * 4
			bytes[o] = int(col.r * 255)
			bytes[o + 1] = int(col.g * 255)
			bytes[o + 2] = int(col.b * 255)
			bytes[o + 3] = int(solid_f * 255)
	cells_img.set_data(w, RN, false, Image.FORMAT_RGBA8, bytes)
	cells_tex.update(cells_img)
	mat.set_shader_parameter("cam", sim.cam)
	mat.set_shader_parameter("top_row", float(top_row))
	mat.set_shader_parameter("soft", sim.gear.look == "smooth")  # the Rock look setting

# ---- small sprites, built once from the same shapes as the HTML version ----
func _raster(n: int, shapes: Array, outline := Color(0, 0, 0, 0)) -> Texture2D:
	## shapes: [points in a 20 x 20 box centred on 0, colour]; later ones paint over earlier ones
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n * 20 - 10, (y + 0.5) / n * 20 - 10)
			for s in shapes:
				if Geometry2D.is_point_in_polygon(p, s[0]):
					img.set_pixel(x, y, s[1])
	if outline.a > 0:
		var src := img.duplicate() as Image
		for y in n:
			for x in n:
				if src.get_pixel(x, y).a > 0:
					continue
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.x < n and q.y >= 0 and q.y < n and src.get_pixel(q.x, q.y).a > 0:
						img.set_pixel(x, y, outline)
						break
	return ImageTexture.create_from_image(img)

static func _pts(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]))
	return p

func _make_sprites() -> void:
	for i in 4:
		var p := PackedVector2Array()
		for k in 6:
			var a := k / 6.0 * TAU + i * 0.7
			var z := 4.6 + Sim.hashf(k, i, 61) * 2.4
			p.append(Vector2(cos(a) * z, sin(a) * z * 0.86))
		nug.append(_raster(10, [[p, Color("d98a24")], [PackedVector2Array([p[3], p[4], p[5], Vector2(1, 0.6)]), Color("ffc84a")], [PackedVector2Array([p[4], p[5], Vector2(0.4, -1)]), Color("fff0b0")]], Color("5a2f0e")))
	bomb = _raster(12, [[_pts([0, -8, 6, -3, 5, 5, 0, 8, -6, 4, -5, -4]), Color("d8402c")], [_pts([0, -8, 6, -3, 1, 1, -5, -4]), Color("ff7a55")], [_pts([0, -4, 2.4, 0, 0, 4, -2.4, 0]), Color("fff0d0")]], Color("4d100c"))
	gem = _raster(12, [[_pts([0, -9, 5, -2, 4, 5, 0, 9, -4, 5, -5, -2]), Color("2fa9c9")], [_pts([0, -9, 5, -2, 0, 1, -5, -2]), Color("a5f4ff")], [_pts([-5, -2, 0, 1, 0, 9, -4, 5]), Color("63d8ee")]], Color("0d3a4d"))
	crate = _raster(14, [[_pts([-8, -6, 8, -6, 8, 7, -8, 7]), Color("4fa08c")], [_pts([-9, -8, 9, -8, 9, -2, -9, -2]), Color("84d3ba")], [_pts([-2.4, -4.4, 2.4, -4.4, 2.4, 1.2, -2.4, 1.2]), Color("ffdf9a")]], Color("14302b"))
	var pal := {"r": Color("eaffc4"), "o": Color("1f2b0c"), "G": Color("9fd04f"), "L": Color("d8ff9a"), "E": Color.WHITE}
	for m in [["rrr.rrr", ".o...o.", "oGGGGGo", "oLLEEGo", "oGGEEGo", ".oGGGo.", "..o.o.."], [".r...r.", ".o...o.", "oGGGGGo", "oLLEEGo", "oGGEEGo", ".oGGGo.", "..o.o.."]]:
		var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		for y in 7:
			for x in 7:
				if m[y][x] != ".":
					img.set_pixel(x, y, pal[m[y][x]])
		drone.append(ImageTexture.create_from_image(img))

const TWIN_X := 9.5  # how far each Twin bit tip sits from the middle, in the pod's own units

const TURNS := 64        # how many angles the pod is drawn at

## where and how the pod is drawn: on the 2 px grid, at one of TURNS angles. Whatever joins onto the
## sprite (the lasers) reads this too, or it misses the drill by the rounding
func _pose() -> Dictionary:
	var s: Dictionary = sim.ship
	var at := Vector2(s.x - s.ax * s.kick * 0.4, s.y - s.ay * s.kick * 0.4)
	if sim.boss_lost and sim.lost_t < Sim.DIE_HIT:  # it shakes while the boss's bolt is on it
		at += Vector2(sin(sim.lost_t * 2.9), cos(sim.lost_t * 3.7)) * 2.5
	var step := posmod(roundi((atan2(s.ay, s.ax) - PI / 2) / TAU * TURNS), TURNS)
	return {"at": (at / 2.0).round() * 2.0, "step": step, "axis": Vector2.from_angle(step * TAU / TURNS + PI / 2)}

var flame_from := Vector2.ZERO  # where the pod was last frame
var flame_push := 0.0           # 0 hovering to 1 diving hard

## a blocky flame out of the back of the pod: longer the faster it goes, blue in overdrive
func _booster(ci: CanvasItem, at: Vector2, aim: Vector2) -> void:
	flame_push = lerpf(flame_push, clampf(at.distance_to(flame_from) / 2.5, 0.0, 1.0), 0.15)
	flame_from = at
	var back := -aim.normalized()
	var side := Vector2(-back.y, back.x)
	var tones := [Color("2f8dff"), Color("8ff5ff"), Color("eefeff")] if sim.over > 0 else [Color("ff6a2a"), Color("ffb347"), Color("fff3c4")]
	var long := 20.0 + 16.0 * flame_push + 4.0 * sin(sim.tick * 0.9) + 2.5 * sin(sim.tick * 2.3)
	var d := 0.0
	while d < long:
		var t := d / long
		var wide := 8.5 * (1.0 - t) + 1.0
		var o := -wide
		while o <= wide:
			var p := at + back * (14.0 + d) + side * o
			var tone: Color = tones[2] if absf(o) < wide * 0.35 and t < 0.45 else (tones[1] if absf(o) < wide * 0.7 and t < 0.75 else tones[0])
			ci.draw_rect(Rect2((p / 2.0).floor() * 2.0, Vector2(2, 2)), Color(tone, 1.0 - t * t * 0.7))
			o += 1.6
		d += 1.6
	_soft(ci, at + back * 20.0, 15.0 + 4.0 * flame_push, Color(tones[0], 0.45))  # its glow

func _ship_tex(step: int) -> Texture2D:
	## the drill pod in 2 px blocks, at one of TURNS angles (0 = pointing down)
	var key := "%d %s %s" % [step, str(sim.gear.eq), str(sim.over > 0)]
	if ship_cache.has(key):
		return ship_cache[key]
	var a := step * TAU / TURNS
	var drill := Color(Data.piece_colour(0, int(sim.gear.eq[0])))
	var hullc := Color(Data.piece_colour(1, int(sim.gear.eq[1])))
	var core := Color("8ff5ff") if sim.over > 0 else Color(Data.piece_colour(2, int(sim.gear.eq[2])))
	var jet := Color(Data.piece_colour(3, int(sim.gear.eq[3])))  # the engine's two arms
	var shapes := [
		[_pts([-8.6, -11, -6, -20, -3.4, -11]), jet], [_pts([3.4, -11, 6, -20, 8.6, -11]), jet],
		[_pts([-9, -8, -15.5, -9, -14, 1, -10, 4]), hullc.darkened(0.28)], [_pts([9, -8, 15.5, -9, 14, 1, 10, 4]), hullc.darkened(0.28)],
		[_pts([-11.5, 4.5, 11.5, 4.5, 11.5, 10.5, -11.5, 10.5]), Color("75656b")],
		[_pts([-11, -4, -9, -10, -4, -12, 4, -12, 9, -10, 11, -4, 9.5, 7, 0, 9.5, -9.5, 7]), Color("f3dcb8")],
		[_pts([-10, 3, 10, 3, 9.5, 7, 0, 9.5, -9.5, 7]), hullc], [_pts([-8, -10, -2, -11, -1, -8, -7, -7]), Color("fff7e6")],
		[_circle(Vector2(0, -2.5), 5.4), Color("24141f")], [_circle(Vector2(0, -2.5), 3.7), core], [_circle(Vector2(-1.2, -3.8), 1.3), Color.WHITE],
	]
	# the drill itself: one point, or the Twin bit's two, as the gear page draws them
	var tips: Array
	if int(sim.gear.eq[0]) == 3:
		tips = []  # nothing between the two bits: the sky shows through
		for x0 in [-TWIN_X, TWIN_X]:  # as the gear page draws it: a square mount each, then a long narrow point
			tips.append([_pts([x0 - 4.4, 8, x0 + 4.4, 8, x0 + 4.4, 16, x0 - 4.4, 16]), drill])
			tips.append([_pts([x0 - 1.8, 11.8, x0 + 1.8, 11.8, x0 + 1.8, 14.4, x0 - 1.8, 14.4]), drill.darkened(0.55)])
			tips.append([_pts([x0 - 3.3, 16, x0 - 2.8, 31, x0 + 2.8, 31, x0 + 3.3, 16]), drill])
			tips.append([_pts([x0 - 1.4, 18, x0, 26, x0 + 1.4, 18]), drill.darkened(0.55)])
	else:
		var bit := int(sim.gear.eq[0])
		var half := 5.0 if bit == 2 else 6.5  # of the mount
		var end := _bit_end()
		var mark := Color("ffe36b") if bit == 1 else drill.darkened(0.55)  # the Magma bit glows
		if bit == 5:  # Hive bit: a six-sided mount and two cells beside it
			tips = [[_pts([-4.5, 8, 4.5, 8, 8, 12, 4.5, 16, -4.5, 16, -8, 12]), drill]]
			for x0 in [-8.5, 8.5]:
				tips.append([_pts([x0 - 1.8, 17, x0 + 1.8, 17, x0 + 1.8, 20.5, x0 - 1.8, 20.5]), drill])
		else:
			tips = [[_pts([-half, 8, half, 8, half, 16, -half, 16]), drill]]
		if bit == 4:  # Shell bit: a mortar port on each side
			for x0 in [-9.0, 9.0]:
				tips.append([_pts([x0 - 3, 9, x0 + 3, 9, x0 + 3, 17, x0 - 3, 17]), drill])
				tips.append([_pts([x0 - 1.4, 12.5, x0 + 1.4, 12.5, x0 + 1.4, 17, x0 - 1.4, 17]), Color("24141f")])
		tips.append([_pts([-2.6, 11.8, 2.6, 11.8, 2.6, 14.4, -2.6, 14.4]), mark])
		tips.append([_pts([1.2 - half, 16, 0, end + 1.0, half - 1.2, 16]), drill])
		tips.append([_pts([-2.2, 18, 0, end - 6.0, 2.2, 18]), mark])
	for i in tips.size():
		shapes.insert(4 + i, tips[i])  # over the fins, under the collar
	const PN := 48
	var img := Image.create(PN, PN, false, Image.FORMAT_RGBA8)
	var turned := []
	for s in shapes:
		var p := PackedVector2Array()
		for v in s[0]:
			p.append(v.rotated(a) * 0.56 + Vector2(PN / 2.0, PN / 2.0))
		turned.append([p, s[1]])
	for y in PN:
		for x in PN:
			var at := Vector2(x + 0.5, y + 0.5)
			for s in turned:
				if Geometry2D.is_point_in_polygon(at, s[0]):
					img.set_pixel(x, y, s[1])
	var src := img.duplicate() as Image
	for y in range(1, PN - 1):
		for x in range(1, PN - 1):
			if int(sim.gear.eq[0]) == 3:  # outlines from both sides would fill the gap with black
				var local := (Vector2(x + 0.5, y + 0.5) - Vector2(PN, PN) / 2.0).rotated(-a) / 0.56
				if local.y > 11.0 and local.y < 31.0 and absf(local.x) < TWIN_X - 1.5:
					continue
			if src.get_pixel(x, y).a == 0 and (src.get_pixel(x - 1, y).a > 0 or src.get_pixel(x + 1, y).a > 0 or src.get_pixel(x, y - 1).a > 0 or src.get_pixel(x, y + 1).a > 0):
				img.set_pixel(x, y, Color8(26, 13, 24))
	var tex := ImageTexture.create_from_image(img)
	ship_cache[key] = tex
	return tex

static func _circle(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 12:
		p.append(c + Vector2.from_angle(i * TAU / 12) * r)
	return p

# ---- layers ----
## a night sky: soft clouds of colour, three depths of twinkling stars and now and then a shooting one
func _sky(ci: CanvasItem) -> void:
	var hu: float = Data.LAYERS[posmod(sim.front / Data.LAY, 5)][1]
	ci.draw_rect(Rect2(0, 0, W, H), Sim.hsl(hu, 0.4, 0.055))
	var now := Time.get_ticks_msec() / 1000.0  # real time, so x2 speed does not flicker the stars
	for i in 7:  # the clouds drift past slowest of all
		var at := Vector2(Sim.hashf(i, 11, 1) * W, fposmod(Sim.hashf(i, 12, 1) * (H + 300.0) - sim.cam * 0.05, H + 300.0) - 150.0)
		var shade: float = [hu, 228.0, 275.0][i % 3]
		_soft(ci, at, 70.0 + 70.0 * Sim.hashf(i, 13, 1), Color(Sim.hsl(shade, 0.75, 0.52), 0.12))
	var tints := [Color.WHITE, Color("bcd4ff"), Color("ffe9b8"), Sim.hsl(hu, 0.8, 0.82)]
	for i in 320:
		var deep := 0 if i < 200 else (1 if i < 292 else 2)  # far dust, stars, the few bright ones
		var z: float = [0.07, 0.15, 0.3][deep] * (0.8 + 0.4 * Sim.hashf(i, 3, 1))
		var at := Vector2(floorf(Sim.hashf(i, 1, 1) * W), floorf(fposmod(Sim.hashf(i, 2, 1) * H - sim.cam * z, H)))
		var wink := 0.5 + 0.5 * sin(now * (1.2 + 2.8 * Sim.hashf(i, 4, 1)) + TAU * Sim.hashf(i, 5, 1))
		var col: Color = tints[int(Sim.hashf(i, 6, 1) * 4.0) % 4]
		if deep == 0:
			col.a = 0.18 + 0.35 * wink
			ci.draw_rect(Rect2(at, Vector2.ONE), col)
		elif deep == 1:
			col.a = 0.25 + 0.65 * wink * wink
			ci.draw_rect(Rect2(at, Vector2(2, 2)), col)
		else:  # a bright one: a little cross that opens and closes
			var arm := 1.0 + floorf(3.99 * wink * wink * wink)
			_soft(ci, at + Vector2.ONE, 5.0 + 4.0 * wink, Color(col, 0.16 + 0.2 * wink))
			ci.draw_rect(Rect2(at, Vector2(2, 2)), Color(col, 0.75 + 0.25 * wink))
			var ray := Color(col, 0.35 + 0.4 * wink)
			ci.draw_rect(Rect2(at.x - arm, at.y + 0.5, arm, 1), ray)
			ci.draw_rect(Rect2(at.x + 2, at.y + 0.5, arm, 1), ray)
			ci.draw_rect(Rect2(at.x + 0.5, at.y - arm, 1, arm), ray)
			ci.draw_rect(Rect2(at.x + 0.5, at.y + 2, 1, arm), ray)
	# a shooting star every few seconds
	var turn := int(now / 7.0)
	var run := fposmod(now, 7.0) / 0.8
	if run < 1.0:
		var way := -1.0 if Sim.hashf(turn, 21, 1) < 0.5 else 1.0
		var head := Vector2(50.0 + 200.0 * Sim.hashf(turn, 22, 1), 70.0 + 260.0 * Sim.hashf(turn, 23, 1)) + Vector2(way, 0.45) * 130.0 * run
		for k in 14:
			ci.draw_rect(Rect2((head - Vector2(way, 0.45) * k * 2.4).floor(), Vector2(2, 2) if k < 3 else Vector2.ONE), Color(1, 1, 1, (1.0 - k / 14.0) * (1.0 - run)))

func _spr(ci: CanvasItem, tex: Texture2D, x: float, y: float, size: float) -> void:
	ci.draw_texture_rect(tex, Rect2(x - size / 2, y - size / 2, size, size), false)

func _things(ci: CanvasItem) -> void:
	var top_row := floori(sim.cam / CS) - 1
	for j in RN:
		var r := top_row + j
		if r < 0:
			continue
		var q := sim.row(r)
		for c in C:
			var t: int = q.t[c]
			if t < 2 or t == 6:
				continue
			var v := Sim.hashf(c, r, 51)
			var x := Sim.cx(c) + (v - 0.5) * 5
			var y := Sim.cy(r) + (Sim.hashf(c, r, 53) - 0.5) * 5
			if t == 5:
				_spr(ci, crate, x, y, 30)
				continue
			if t == 2 and Sim.hashf(c, r, 54) < 0.4:
				continue
			var tex: Texture2D = nug[int(v * 4) % 4] if t == 2 else (bomb if t == 3 else gem)
			var u := 0.75 + Sim.hashf(c, r, 55) * 0.6 if t == 2 else 1 + sin(sim.tick * 0.1 + c) * 0.07
			_spr(ci, tex, x, y, 20 * u)
	for o in sim.loot:
		var z: float = o.s * 1.5
		ci.draw_rect(Rect2(o.x - z / 2, o.y - z / 2, z, z), o.c)
	for o in sim.gifts:
		ci.draw_circle(Vector2(o.x, o.y), 24, Color(0.7, 1, 0.88, 0.2))
		_spr(ci, crate, o.x, o.y, 30)
	for o in sim.orbs:
		var h: float = 112.0 - [0, 1, 2, 3, 2, 1][(int(o.l) >> 3) % 6] * 17.0
		ci.draw_rect(Rect2(o.x - 5, o.y - 5, 10, 10), Sim.hsl(h + 14, 0.85, 0.2))
		ci.draw_rect(Rect2(o.x - 3.5, o.y - 3.5, 7, 7), Sim.hsl(h, 0.88, 0.5))
		ci.draw_rect(Rect2(o.x - 2.5, o.y - 2.5, 2.5, 2.5), Sim.hsl(h - 20, 1, 0.88))

func _from(o: float) -> Vector2:
	var pose := _pose()
	var axis: Vector2 = pose.axis
	var d := _bit_end() * 1.12 - 2.5  # one point: every laser leaves from it and they spread out from there
	var side := 0.0
	if sim.pc(0, 3) and o != 0:  # Twin bit: the sprite is drawn at 1.12 of its own units, tips 31 down
		d = 31.0 * 1.12 - 1.5
		side = signf(o) * TWIN_X * 1.12
	return pose.at + axis * d + Vector2(-axis.y, axis.x) * side

var soft_dot: GradientTexture2D

## a round glow that fades to nothing at the edge
func _soft(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	if soft_dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.65), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
		soft_dot = GradientTexture2D.new()
		soft_dot.gradient = g
		soft_dot.fill = GradientTexture2D.FILL_RADIAL
		soft_dot.fill_from = Vector2(0.5, 0.5)
		soft_dot.fill_to = Vector2(1.0, 0.5)
		soft_dot.width = 64
		soft_dot.height = 64
	ci.draw_texture_rect(soft_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, col)

const FLARE := 40.0  # how far out from the tip a laser reaches its full width

## a beam that leaves as wide as the drill's end ("mouth", half of it) and swells; "near" is how strong it already is there
func _ray(ci: CanvasItem, from_: Vector2, to: Vector2, wide: float, col: Color, near: float, mouth: float) -> void:
	var long := from_.distance_to(to)
	if long < 2.0:
		return
	var d := (to - from_) / long
	var side := Vector2(-d.y, d.x)
	var tip := Color(col, col.a * near)
	var mid := Color(col, col.a * lerpf(near, 1.0, 0.7))
	# half widths along it: the drill's end, most of the way out quickly, then full
	var start := minf(mouth, wide * 0.5)
	var steps := [[0.0, start, tip], [FLARE * 0.4, maxf(start, wide * 0.33), mid], [FLARE, wide * 0.5, col]]
	for i in 3:
		var a: Array = steps[i]
		var b: Array = steps[i + 1] if i < 2 else [long, wide * 0.5, col]
		if a[0] >= long:
			break
		var end := minf(b[0], long)
		if end - a[0] < 0.5:
			continue
		var w: float = lerpf(a[1], b[1], (end - a[0]) / maxf(0.001, b[0] - a[0]))
		var p: Vector2 = from_ + d * a[0]
		var q := from_ + d * end
		ci.draw_polygon(PackedVector2Array([p + side * a[1], q + side * w, q - side * w, p - side * a[1]]), PackedColorArray([a[2], b[2], b[2], a[2]]))
	if wide < 6.0:  # smooth the sides of the bright core
		var l1 := minf(FLARE, long)
		for s in [-0.5, 0.5]:
			ci.draw_polyline(PackedVector2Array([from_ + side * start * 2.0 * s, from_ + d * l1 + side * wide * s, to + side * wide * s]), Color(col, col.a * 0.5), 0.8, true)

## how far down the bit reaches, in the pod's own units
func _bit_end() -> float:
	return 36.0 if int(sim.gear.eq[0]) == 2 else 31.0

## half the width of the end a beam comes out of
func _mouth(o: float) -> float:
	return 3.4 if sim.pc(0, 3) and o != 0 else 1.6

func _glow(ci: CanvasItem) -> void:
	for s in sim.spark:
		var col: Color = s.get("c", Color("ffd49a"))
		col.a = minf(1, s.l / 14.0)
		ci.draw_rect(Rect2(s.x - 1.4, s.y - 1.4, 2.8, 2.8), col)
	var u := 1 + sin(sim.tick * 0.13) * 0.12
	for b in sim.stream:
		if b == null:
			continue
		var a := _from(b.o)
		var z := Vector2(b.x, b.y)
		var d := (z - a).normalized()
		# the wide layers stop short so their square ends stay inside the soft glow
		var hot: bool = sim.frenzy > 0  # Frenzy: the beams run red-hot
		_ray(ci, a, z - d * 11, 22 * u, Color8(255, 30, 20, 70) if hot else Color8(255, 140, 80, 33), 0.0, _mouth(b.o))
		_ray(ci, a, z - d * 6, 10 * u, Color8(255, 55, 35, 150) if hot else Color8(255, 180, 110, 82), 0.35, _mouth(b.o))
		_ray(ci, a, z, 3.6 * u, Color8(255, 170, 140, 240) if hot else Color8(255, 240, 214, 217), 1.0, _mouth(b.o))
		_soft(ci, a, 4.5 * u, Color8(255, 190, 150, 210) if hot else Color8(255, 236, 200, 190))  # the spark on the tip
		_soft(ci, z, 19 * u, Color8(255, 60, 40, 220) if hot else Color8(255, 190, 120, 190))
		_soft(ci, z, 7 * u, Color8(255, 190, 170, 240) if hot else Color8(255, 244, 224, 235))
	for b in sim.beams:
		var k: float = b.l / 16.0 * 0.85
		var a := _from(b.o)
		var z := Vector2(b.x, b.y)
		var tint := Color(1, 0.3, 0.25) if sim.frenzy else Color.WHITE
		for m in [[2.4, Color(1, 0.55, 0.27, k * 0.35) * tint], [1.0, Color(1, 0.84, 0.59, k) * tint], [0.4, Color(1, 1, 1, k)]]:
			var wide: float = b.w * m[0] * (0.4 + k * 0.6)
			_ray(ci, a, z - (z - a).normalized() * minf(wide * 0.5, 10.0), wide, m[1], 1.0 if m[0] < 1.0 else 0.2, _mouth(b.o))
		_soft(ci, z, 17, Color(1, 0.8, 0.55, k))
	for b in sim.bolts:
		var k := minf(1, b.l / 18.0) * 0.8
		if b.d:
			ci.draw_polyline(b.p, Color(0.79, 0.95, 0.48, k), b.w)
			continue
		for m in [[3.8, Color(0.2, 0.59, 1, k * 0.25)], [1.8, Color(0.24, 0.69, 1, k * 0.75)], [0.6, Color(0.75, 0.94, 1, k * 0.7)]]:
			ci.draw_polyline(b.p, m[1], maxf(1, b.w * m[0]))
	for r in sim.rings:
		var k: float = 1 - r.r / r.m
		var col: Color = r.c
		if r.f:
			col.a = k * 0.15
			ci.draw_circle(Vector2(r.x, r.y), r.r, col)
		col.a = k * 0.6
		ci.draw_arc(Vector2(r.x, r.y), r.r, 0, TAU, 32, col, 1.8)

# ---- the creatures on the boss rocks: one letter a pixel, "." is clear ----
## a creature from its blocks, moving parts included; "flat" paints it all one colour
func _sprite(ci: CanvasItem, kind: int, mid: Vector2, flat = null) -> void:
	var z: Dictionary = Data.BOSSES[kind]
	var art: Array = z.art
	var w: int = art[0].length()
	var from_ := mid - Vector2(w, art.size()) * Data.BOSS_PIX / 2.0
	var flip: bool = sim.boss_flip()
	var t: int = sim.boss_t if sim.boss_at and sim.boss_t >= 0 else sim.tick
	for y in art.size():
		var line: String = art[y]
		var dx := Sim.boss_dx(kind, y, t)
		for x in w:
			var ink = z.ink.get(line[x])
			if ink != null:
				var sx := (w - 1 - x if flip else x) + dx
				var dy := Sim.boss_dy(kind, x, w, t)
				ci.draw_rect(Rect2(from_ + Vector2(sx, y + dy) * Data.BOSS_PIX, Vector2.ONE * Data.BOSS_PIX), ink if flat == null else flat)

## a square block centred on a point
func _block(ci: CanvasItem, at: Vector2, size: float, col: Color) -> void:
	ci.draw_rect(Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), col)

## everything is built from square blocks; the hitbox is these blocks
func _creature(ci: CanvasItem, kind: int, at: Vector2) -> void:
	var hot: bool = sim.boss_hot
	var px := Data.BOSS_PIX
	if hot:  # a white rim while a laser is on it
		for d in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			_sprite(ci, kind, at + d, Color.WHITE)
	_sprite(ci, kind, at)
	# its glowing weak spot
	var z: Dictionary = Data.BOSSES[kind]
	var art: Array = z.art
	var w: int = art[0].length()
	var from_ := at - Vector2(w, art.size()) * px / 2.0
	var flip: bool = sim.boss_flip()
	var beat := 0.5 + 0.5 * sin(sim.tick * (0.35 if hot else 0.18))
	var shield: bool = sim.ward > 0 and sim.warden() and kind == Data.WARDEN_KIND
	var glow: Color = z.seal_glow if shield else z.glow
	var lit: Array = sim.spots(kind)
	var t: int = sim.boss_t if sim.boss_at and sim.boss_t >= 0 else sim.tick
	var spot := func(c: Vector2i) -> Vector2:
		var x: int = (w - 1 - c.x if flip else c.x) + Sim.boss_dx(kind, c.y, t)
		return from_ + Vector2(x + 0.5, c.y + Sim.boss_dy(kind, c.x, w, t) + 0.5) * px
	for c in lit:
		var p: Vector2 = spot.call(c)
		_block(ci, p, px * 2.0 + beat * (6.0 if sim.boss_weak else 3.0), Color(1, 0.95, 0.5, 0.5) if sim.boss_weak else Color(glow.r, glow.g, glow.b, 0.22 + 0.22 * beat))
	for i in lit.size():
		var p: Vector2 = spot.call(lit[i])
		_block(ci, p, px, glow.lerp(Color.WHITE, 0.55 + 0.45 * beat if sim.boss_weak else (beat * 0.5 if hot else 0.0)))
		if i == lit.size() / 2:
			_block(ci, p, px * (0.6 + beat * 0.5), Color.WHITE)
	if shield:  # a turning ring of blocks, thinning as your aim wears it down
		var bits := 8 + roundi(28.0 * sim.ward / sim.ward_need())
		for i in bits:
			var a := TAU * i / bits + sim.tick * 0.025
			_block(ci, at + Vector2(cos(a) * (w * px / 2.0 + 6), sin(a) * (art.size() * px / 2.0 + 5)), px, Color(glow.r, glow.g, glow.b, 0.85))

## each boss rock in sight: its creature, its name and what it has left
func _boss(ci: CanvasItem) -> void:
	var first := floori(sim.cam / CS / Sim.BOSS_EVERY) * Sim.BOSS_EVERY
	for r0 in [first, first + Sim.BOSS_EVERY]:
		if r0 < Sim.BOSS_EVERY or r0 <= sim.boss_done or sim.warping or r0 * CS > sim.cam + H or (r0 + Sim.BOSS_OPEN) * CS < sim.cam:
			continue
		var kind := Sim.beast(r0)
		var fighting: bool = sim.boss_at == r0
		var mid: Vector2 = sim.boss_spot() if fighting else Vector2(150, (r0 + Sim.BOSS_ROWS / 2.0) * CS)
		_creature(ci, kind, mid)

func _boss_top(kind: int, mid: Vector2) -> float:
	return mid.y - Data.BOSSES[kind].art.size() * Data.BOSS_PIX / 2.0

## the name over each creature, and what to do about it
func _boss_words(ci: CanvasItem) -> void:
	var first := floori(sim.cam / CS / Sim.BOSS_EVERY) * Sim.BOSS_EVERY
	for r0 in [first, first + Sim.BOSS_EVERY]:
		if r0 < Sim.BOSS_EVERY or r0 <= sim.boss_done or sim.warping or r0 * CS > sim.cam + H or (r0 + Sim.BOSS_OPEN) * CS < sim.cam:
			continue
		var kind := Sim.beast(r0)
		var fighting: bool = sim.boss_at == r0
		var mid: Vector2 = sim.boss_spot() if fighting else Vector2(150, (r0 + Sim.BOSS_ROWS / 2.0) * CS)
		var x := clampf(mid.x, 75.0, 225.0) - 150.0  # the words stay on screen
		if not fighting:  # during the fight the name sits in the bar above the ship
			var at := Vector2(x, _boss_top(kind, mid) - 15)
			ci.draw_string_outline(font, at, Data.BOSSES[kind].name, HORIZONTAL_ALIGNMENT_CENTER, 300, 13, 4, Color(0.08, 0.05, 0.08, 0.85))
			ci.draw_string(font, at, Data.BOSSES[kind].name, HORIZONTAL_ALIGNMENT_CENTER, 300, 13, Color("ffd6f1"))
		if fighting and not sim.boss_lost:
			var hint := Vector2(x, mid.y + 64)
			var words := "Weak spot! x1.5" if sim.boss_weak else ("Aim at the glow for x1.5" if sim.boss_aimed else "Aim at it for full damage")
			if sim.warden() and sim.ward > 0:
				words = "Breaking the shield!" if sim.boss_weak else "Shield up! Aim at the lit seal"
			elif sim.warden() and sim.exposed_t > 0:
				words = "Open! x1.5 damage"
			ci.draw_string_outline(font, hint, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 11, 4, Color(0.08, 0.05, 0.08, 0.85))
			ci.draw_string(font, hint, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color("fff27a") if sim.boss_weak else Color.WHITE)

## how solid the floating power-up still is
func _cap_alpha() -> float:
	return lerpf(0.15, 1.0, clampf((Sim.POW_STAYS - sim.cap.t) / Sim.POW_FADE, 0.0, 1.0))

func _power(ci: CanvasItem, k: int, at: Vector2, a: float, glow: float) -> void:
	var z: Array = Data.POWERS[k]
	var col := Color(z[2], a)
	_soft(ci, at, 34.0, Color(col, glow * a))
	ci.draw_circle(at, 18.0, Color(Color("160c18"), a))
	ci.draw_arc(at, 18.0, 0, TAU, 32, col, 2.5)
	var art: Array = z[3]
	for y in art.size():
		for x in art[y].length():
			if art[y][x] != ".":
				ci.draw_rect(Rect2(at + Vector2(x - 4.5, y - 4.5) * 2.6, Vector2.ONE * 2.6), col)

## the power-up floating down, fading as it runs out
func _capsule(ci: CanvasItem) -> void:
	if sim.cap != null and not sim.warping:
		_power(ci, sim.cap.kind, sim.cap_at() + Vector2(0, sim.cam), _cap_alpha(), 0.55)

## a treasure wisp: a winged spark with a pip for each hit left in it
func _wisp(ci: CanvasItem) -> void:
	if sim.wisp == null or sim.warping:
		return
	var q: Dictionary = sim.wisp
	var at := Vector2(q.x, q.y)
	var col := Color("8ff5ff") if q.kind == 1 else Color("ffd35c")
	var fade := clampf((Sim.WISP_STAYS - q.t) / 2.0, 0.2, 1.0)
	var beat := sin(sim.tick * 0.45)
	_soft(ci, at, 36.0 + 4.0 * beat, Color(col, 0.55 * fade))
	for side in [-1.0, 1.0]:  # wings
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(6 * side, -2), at + Vector2(24 * side, -12 - 7 * beat), at + Vector2(19 * side, 4)]), Color(col.lightened(0.45), 0.85 * fade))
	var size := 11.0 if q.hurt == 0 else 14.0
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)]), Color(Color.WHITE if q.hurt else col, fade))
	ci.draw_circle(at, 4.0, Color(1, 1, 1, fade))
	for i in Sim.WISP_HP:
		ci.draw_rect(Rect2(at.x - Sim.WISP_HP * 3.0 + i * 6.0 + 1, at.y + 18, 4, 4), col if i < q.hp else Color(0, 0, 0, 0.5))
	_label(ci, at + Vector2(-60, -22), "Tap it!", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(1, 1, 1, fade))

## the places beside the joystick where power-ups wait to be used
func _slot(ci: CanvasItem) -> void:
	if sim.warping:
		return
	for i in sim.slots():
		var at: Vector2 = sim.slot_at(i) + Vector2(0, sim.cam)
		var k: int = sim.slot(i)
		var flying: bool = sim.slot_t > 0 and sim.slot_to == i
		if k < 0 or flying:  # empty: a faint dashed ring
			ci.draw_circle(at, 18.0, Color(0, 0, 0, 0.3))
			for d in 10:
				ci.draw_arc(at, 18.0, d * TAU / 10, (d + 0.55) * TAU / 10, 5, Color(1, 1, 1, 0.4), 1.5)
		if k < 0:
			continue
		if flying:
			at = (sim.slot_from + Vector2(0, sim.cam)).lerp(at, smoothstep(0.0, 1.0, 1.0 - float(sim.slot_t) / Sim.SLOT_FLY))
		_power(ci, k, at, 1.0, 0.45 + 0.2 * sin(sim.tick * 0.08))
		if not flying:
			var left: bool = sim.gear.slot_side == "left"
			_label(ci, Vector2(4 if left else 196, at.y - 25), Data.POWERS[k][0], HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 100, 11, Color.WHITE)


func _words(ci: CanvasItem) -> void:
	_boss_words(ci)
	if sim.cap != null and not sim.warping:
		var mark: Vector2 = sim.cap_at()
		var under := Vector2(clampf(mark.x, 40.0, 260.0) - 150.0, mark.y + sim.cam + 31.0)  # its name stays on screen
		var a := _cap_alpha()
		ci.draw_string_outline(font, under, Data.POWERS[sim.cap.kind][0], HORIZONTAL_ALIGNMENT_CENTER, 300, 11, 4, Color(0.08, 0.05, 0.08, 0.85 * a))
		ci.draw_string(font, under, Data.POWERS[sim.cap.kind][0], HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color(1, 1, 1, a))
	_floating(ci)

func _top(ci: CanvasItem) -> void:
	_boss(ci)
	for s in sim.shells:
		ci.draw_circle(Vector2(s.x, s.y), 4.5, Color("ff7a55"))
		ci.draw_circle(Vector2(s.x, s.y), 2.2, Color("fff1d8"))
	var sh: Dictionary = sim.ship
	if sim.over:
		ci.draw_arc(Vector2(sh.x, sh.y), 24, 0, TAU, 32, Color(0.56, 0.96, 1, 0.4 + sin(sim.tick * 0.3) * 0.25), 3)
	var pose := _pose()
	var at_pod: Vector2 = pose.at
	var tex := _ship_tex(pose.step)
	if sim.frenzy:
		_soft(ci, at_pod, 46, Color(1, 0.16, 0.1, 0.75 + sin(sim.tick * 0.3) * 0.2))
	var struck: bool = sim.boss_lost > 0 and sim.lost_t >= Sim.DIE_HIT  # the drill is in pieces
	if sim.boss_lost and not struck:
		_strike(ci, sim.boss_spot(), at_pod)
	if not struck:
		_booster(ci, at_pod, Vector2(sh.ax, sh.ay))
		var flash := Color(2.4, 0.9, 0.9) if sim.boss_lost and (sim.lost_t / 4) % 2 else Color.WHITE
		ci.draw_texture_rect(tex, Rect2(at_pod - Vector2(48, 48), Vector2(96, 96)), false, flash)
	var usual: int = sim.drones() - (4 if sim.swarm else 0)
	for i in (0 if struck else sim.drones()):
		var at := sim.perch(i)
		var half := 7.0
		if i >= usual:  # the swarm's drones are bigger, with a gold glow
			half = 11.0
			_soft(ci, at, 19, Color(1, 0.8, 0.2, 0.8))
		ci.draw_texture_rect(drone[((sim.tick >> 2) + i) & 1], Rect2(at.x - half, at.y - half, half * 2, half * 2), false)
	_blast(ci)
	if struck:
		_wreck(ci, tex, at_pod)
	_wisp(ci)
	_capsule(ci)
	_slot(ci)
	if sim.gear.aim == "stick" and not sim.warping:  # the fixed joystick, lit while a thumb is on it
		var held: bool = sim.stick != null
		var from_: Vector2 = sim.stick_at + Vector2(0, sim.cam)
		var back := Color(0, 0, 0, 0.4 if held else 0.3)
		for side in [-1.0, 1.0]:
			ci.draw_circle(from_ + Vector2(Sim.STICK_R * side, 0), 17.0, back)
		ci.draw_rect(Rect2(from_ - Vector2(Sim.STICK_R, 17), Vector2(Sim.STICK_R * 2, 34)), back)
		for side in [-1.0, 1.0]:
			var tip := from_ + Vector2((Sim.STICK_R + 11.0) * side, 0)
			ci.draw_polyline(PackedVector2Array([tip + Vector2(-6 * side, -6), tip, tip + Vector2(-6 * side, 6)]), Color(1, 1, 1, 0.55), 2.0, true)
		var knob := from_ + Vector2(sim.stick.angle / Sim.STICK_MOST * Sim.STICK_R if held else 0.0, 0)
		ci.draw_circle(knob, 15.0, Color(1, 0.86, 0.68, 0.85 if held else 0.55))
		if held:  # the crosshair it steers
			var aim := sim.glide
			ci.draw_arc(aim, 9.0, 0, TAU, 24, Color.WHITE, 1.5, true)
			for k in 4:
				var d := Vector2.from_angle(k * TAU / 4)
				ci.draw_line(aim + d * 6.0, aim + d * 14.0, Color.WHITE, 1.5)

## the boss's last word: a jagged red bolt that reaches the drill and stays on it
func _strike(ci: CanvasItem, from_: Vector2, to: Vector2) -> void:
	var reach := clampf(sim.lost_t / 10.0, 0.0, 1.0)
	var side := (to - from_).orthogonal().normalized()
	var p := PackedVector2Array([from_])
	for i in range(1, 9):
		var f := i / 9.0 * reach
		p.append(from_.lerp(to, f) + side * (Sim.hashf(i, sim.lost_t / 3, 41) - 0.5) * 22.0)
	p.append(from_.lerp(to, reach))
	for layer in [[15.0, Color(1, 0.15, 0.25, 0.3)], [7.0, Color(1, 0.3, 0.45, 0.85)], [2.5, Color(1, 0.93, 0.95)]]:
		ci.draw_polyline(p, layer[1], layer[0])
	_soft(ci, from_, 26.0, Color(1, 0.3, 0.4, 0.8))
	if reach >= 1.0:
		_soft(ci, to, 20.0 + 20.0 * sim.lost_t / Sim.DIE_HIT, Color(1, 0.4, 0.35, 0.85))

## three rings of fire, white at the heart
func _fire(ci: CanvasItem, at: Vector2, r: float, a: float) -> void:
	_soft(ci, at, r, Color(1, 0.42, 0.12, 0.85 * a))
	_soft(ci, at, r * 0.62, Color(1, 0.85, 0.4, a))
	_soft(ci, at, r * 0.3, Color(1, 1, 1, a))

## a broken boss: it shakes and flashes while small blasts go off across it, then the whole screen
## flashes and every block of it flies apart
func _blast(ci: CanvasItem) -> void:
	var b = sim.boom
	if b == null:
		return
	var t: float = b.t
	var bang := float(Sim.BOOM_BANG)
	var z: Dictionary = Data.BOSSES[b.kind]
	var art: Array = z.art
	var w: int = art[0].length()
	var px := Data.BOSS_PIX
	var mid := Vector2(b.x, b.y)
	var from_ := mid - Vector2(w, art.size()) * px / 2.0
	var go := maxf(0.0, t - bang - 3.0)  # how long the pieces have been flying
	var fade := 1.0 - smoothstep(bang + (Sim.BOOM_T - bang) * 0.55, float(Sim.BOOM_T), t)
	var size := px if t < bang else px * clampf(1.8 - go / 90.0, 0.6, 1.6)
	var build := clampf(t / bang, 0.0, 1.0)
	var jolt := Vector2.ZERO
	if t < bang:
		jolt = Vector2(sin(t * 2.3), cos(t * 1.9)) * (1.0 + 4.0 * build)
	var lit := t < bang and int(t / maxf(2.0, 9.0 - 7.0 * build)) % 2 == 1  # flashes faster and faster
	for y in art.size():
		for x in w:
			var ink = z.ink.get(art[y][x])
			if ink == null:
				continue
			var p := from_ + Vector2((w - 1 - x if b.flip else x) + 0.5, y + 0.5) * px
			var k := Sim.hashf(x, y, 7)
			var k2 := Sim.hashf(x, y, 8)
			var out := (p - mid).normalized() + Vector2(k2 - 0.5, k - 0.5) * 0.9
			var at := p + jolt + out * (1.0 + 2.6 * k2) * go * (1.0 - go * 0.003) + Vector2(0, 0.012 * go * go)
			var col: Color = ink
			if t < bang:
				if lit:
					col = col.lerp(Color.WHITE, 0.75)
			elif t < bang + 5.0:
				col = Color.WHITE
			else:
				col = col.lerp(Color("ffb347"), clampf((bang + 30.0 - t) / 22.0, 0.0, 1.0))
			ci.draw_rect(Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), Color(col, fade))
	for i in int(bang / 9.0):  # the little blasts
		var since := t - i * 9.0
		if since < 0.0 or since > 15.0:
			continue
		var off := Vector2((Sim.hashf(i * 9 + 1, 1, 5) - 0.5) * 80.0, (Sim.hashf(i * 9 + 1, 2, 5) - 0.5) * 40.0)
		_fire(ci, mid + off, 10.0 + since * 1.8, 1.0 - (since / 15.0) * (since / 15.0))
	if t < bang:
		return
	var s := t - bang
	if s < 14.0:
		ci.draw_rect(Rect2(0, sim.cam, W, H), Color(1, 0.95, 0.85, 0.6 * (1.0 - s / 14.0)))
	for i in 2:  # shockwaves
		var u := (s - i * 9.0) / 44.0
		if u > 0.0 and u < 1.0:
			ci.draw_arc(mid, 20.0 + 240.0 * (1.0 - pow(1.0 - u, 2.0)), 0, TAU, 48, Color(1, 0.88, 0.66, 1.0 - u), 9.0 * (1.0 - u) + 1.0)
	for i in 6:  # one big one, then five more across where it was
		var since := s - i * 7.0
		var life := 40.0 if i == 0 else 24.0
		if since < 0.0 or since > life:
			continue
		var off := Vector2.ZERO if i == 0 else Vector2((Sim.hashf(i, 1, b.kind) - 0.5) * 110.0, (Sim.hashf(i, 2, b.kind) - 0.5) * 64.0)
		var a := 1.0 - (since / life) * (since / life)
		_fire(ci, mid + off, (62.0 + since * 4.8) if i == 0 else (24.0 + since * 2.4), a)
		_fire(ci, mid + off, (32.0 + since * 2.4) if i == 0 else (11.0 + since), a)

## the drill blowing apart where it was hit
func _wreck(ci: CanvasItem, tex: Texture2D, mid: Vector2) -> void:
	var s: float = sim.lost_t - Sim.DIE_HIT
	if sim.lost_t >= 999:
		return
	var img := tex.get_image()
	var fade := 1.0 - smoothstep(45.0, 80.0, s)
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var col := img.get_pixel(x, y)
			if col.a == 0:
				col = img.get_pixel(x + 1, y + 1)
			if col.a == 0:
				continue
			var p := mid + (Vector2(x + 1, y + 1) - Vector2(img.get_size()) / 2.0) * 2.0
			var k := Sim.hashf(x, y, 17)
			var out := (p - mid).normalized() + Vector2(Sim.hashf(x, y, 18) - 0.5, k - 0.5)
			var at := p + out * (0.7 + 2.6 * k) * s * (1.0 - s * 0.004) + Vector2(0, 0.022 * s * s - 0.6 * s)
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(col.lerp(Color("ff7a3a"), clampf((14.0 - s) / 14.0, 0.0, 1.0)), fade))
	for i in 3:
		var since := s - i * 8.0
		if since >= 0.0 and since <= 24.0:
			var off := Vector2.ZERO if i == 0 else Vector2((Sim.hashf(i, 3, 2) - 0.5) * 44.0, (Sim.hashf(i, 4, 2) - 0.5) * 36.0)
			_fire(ci, mid + off, (18.0 + since * 2.6) if i == 0 else (8.0 + since * 1.4), 1.0 - since / 24.0)
	if s < 8.0:
		ci.draw_rect(Rect2(0, sim.cam, W, H), Color(1, 0.9, 0.85, 0.45 * (1.0 - s / 8.0)))

## the card for new ground: slides in below the fight and above the joystick, then fades
func _title_card(ci: CanvasItem) -> void:
	if sim.title_t <= 0 or sim.boss_at or sim.picking or sim.cap != null:
		return
	var k := minf(1.0, (Sim.TITLE - sim.title_t) / 16.0)
	var a := k * minf(1.0, sim.title_t / 30.0)
	var x := -60.0 * pow(1.0 - k, 2)
	var y := sim.cam + 338
	var z: Array = Data.LAYERS[sim.title_layer]
	var accent := Sim.hsl(z[1], 0.75, 0.68)
	ci.draw_rect(Rect2(0, y, W, 72), Color(0.06, 0.035, 0.06, 0.88 * a))
	for edge in [y, y + 70]:
		ci.draw_rect(Rect2(0, edge, W, 2), Color(accent, a))
	var good: String = z[2]
	ci.draw_string(font, Vector2(x, y + 31), z[0], HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(accent, a))
	ci.draw_string(font, Vector2(-x, y + 49), "Plain ground" if good == "" else good.left(1).to_upper() + good.substr(1) + " here", HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color(1, 1, 1, a))
	ci.draw_string(font, Vector2(-x, y + 64), "+25 bolts", HORIZONTAL_ALIGNMENT_CENTER, W, 12, Color(1, 0.82, 0.54, a))

## the fight's name, difficulty, clock and health, fixed above the ship, straight on the sky
func _boss_bar(ci: CanvasItem) -> void:
	var r0: int = sim.boss_at
	if r0 == 0 or sim.warping:
		return
	var y: float = sim.cam + sim.top_gap + 83 + mini(sim.timers().size(), 1) * 10.0  # under the power-up bars
	var line := Vector2(30, y + 13)
	var who: String = Data.BOSSES[Sim.beast(r0)].name
	_label(ci, line, who, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffd6f1"))
	if sim.boss_limit() >= 0:
		var left := ceili(sim.boss_limit() / 60.0)
		_label(ci, line, "%d s" % left, HORIZONTAL_ALIGNMENT_RIGHT, 240, 12, Color("ff6a5a") if left <= 10 else Color.WHITE)
		var tag: String = "Rank %d" % (sim.rank() + 1) if sim.warden() else Sim.BOSS_HARDS[sim.boss_kind][0]
		var hard := "%s +%d%% dmg" % [tag, roundi(sim.boss_bonus(r0) * 100)]
		var after: float = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		# centred in what is left between the name and the clock, so they never touch
		_label(ci, line + Vector2(after, 0), hard, HORIZONTAL_ALIGNMENT_CENTER, 240 - after - 26, 11, [Color("bdf08a"), Color("ffb84d"), Color("ff6a5a")][sim.boss_kind])
	var part := clampf(sim.boss_hp / sim.boss_max(r0), 0.0, 1.0)
	_pill(ci, Rect2(30, y + 18, 240, 5), Color(1, 1, 1, 0.16))
	if part > 0.0:
		_pill(ci, Rect2(30, y + 18, maxf(5.0, 240 * part), 5), Color("5affd0") if sim.warden() and sim.ward > 0 else Color("ff7ad0"))
	if sim.warden():  # notches where it shields itself
		for at in Sim.WARD_AT:
			ci.draw_rect(Rect2(29 + 240 * at, y + 16, 2, 9), Color.WHITE)

## words with a dark edge, readable over stars and lasers
func _label(ci: CanvasItem, at: Vector2, words: String, side: HorizontalAlignment, wide: float, size: int, col: Color) -> void:
	ci.draw_string_outline(font, at, words, side, wide, size, 4, Color(0.08, 0.05, 0.08, 0.85))
	ci.draw_string(font, at, words, side, wide, size, col)

var pill_box := StyleBoxFlat.new()

## a bar with fully rounded ends
func _pill(ci: CanvasItem, at: Rect2, col: Color) -> void:
	pill_box.bg_color = col
	pill_box.set_corner_radius_all(ceili(at.size.y / 2.0))
	ci.draw_style_box(pill_box, at)

func _floating(ci: CanvasItem) -> void:
	var fight: bool = sim.boss_at > 0 and not sim.warping
	_title_card(ci)
	_boss_bar(ci)
	var taken: Array[Rect2] = []
	if fight and not sim.boss_lost:  # the hint under the creature
		var mid: Vector2 = sim.boss_spot()
		taken.append(Rect2(clampf(mid.x, 75.0, 225.0) - 75.0, mid.y + 54, 150, 14))
	if sim.cap != null and not sim.warping:
		var c: Vector2 = sim.cap_at() + Vector2(0, sim.cam)
		taken.append(Rect2(clampf(c.x, 40.0, 260.0) - 34, c.y - 20, 68, 55))
	for t in sim.hits:  # damage numbers off the creature: they pop, then fade
		# your laser's numbers lead; the others stay small
		var size := 22 if t.big else (15 if t.k == 0 else 11)
		var a: float = minf(1, t.l / 14.0)
		var wide: float = font.get_string_size(t.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var box := Rect2(t.x - wide / 2.0, t.y - size * 0.8, wide, size)
		for step in [0, -1, 1, -2, 2, -3, 3, -4, 4]:
			var tried := Rect2(box.position + Vector2(0, step * 15), box.size)
			if not taken.any(func(r): return r.intersects(tried)):
				box = tried
				break
		taken.append(box)
		var at := Vector2(t.x - 150, box.position.y + size * 0.8)
		ci.draw_string_outline(font, at, t.s, HORIZONTAL_ALIGNMENT_CENTER, 300, size, 4, Color(0.08, 0.05, 0.08, a * 0.85))
		ci.draw_string(font, at, t.s, HORIZONTAL_ALIGNMENT_CENTER, 300, size, Color(t.c, a))
	var banner_y: float = sim.cam + sim.top_gap + (360 if fight or sim.boom != null else 200)
	var floating: Array = [] if fight or sim.picking else sim.txt.duplicate()
	floating.sort_custom(func(a, b): return a.y < b.y)
	var last := -1.0e9
	for t in floating:
		var size := 18 if t.big else 13
		var col: Color = t.c
		col.a = minf(1, t.l / 14.0)
		var y := maxf(t.y, last + 20.0)
		if sim.banner > 0 and y > banner_y - 32.0 and y < banner_y + 46.0:
			y = banner_y + 46.0
		last = y
		var at := Vector2(t.x - 150, y)
		ci.draw_string_outline(font, at, t.s, HORIZONTAL_ALIGNMENT_CENTER, 300, size, 4, Color(0.08, 0.05, 0.08, col.a * 0.75))
		ci.draw_string(font, at, t.s, HORIZONTAL_ALIGNMENT_CENTER, 300, size, col)
	# only a power-up's name shows over a fight, and nothing while a perk is being picked
	if sim.banner > 0 and not sim.picking and (not fight or Data.POWERS.any(func(p): return p[0] == sim.banner_text)):
		var a := minf(1, sim.banner / 50.0)
		var at := Vector2(0, banner_y)  # clear of the boss bar and the kaboom
		var big := 32
		while big > 18 and font.get_string_size(sim.banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > W - 24:
			big -= 2
		ci.draw_string_outline(font, at, sim.banner_text, HORIZONTAL_ALIGNMENT_CENTER, 300, big, 8, Color(0.08, 0.05, 0.08, a * 0.7))
		ci.draw_string(font, at, sim.banner_text, HORIZONTAL_ALIGNMENT_CENTER, 300, big, Color(1, 1, 1, a))
		if sim.note != "" and sim.banner_text != "Overdrive":
			ci.draw_string(font, at + Vector2(0, 24), sim.note, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color(1, 0.82, 0.54, a))
