extends SceneTree
## Loads a save code made by the HTML game, picks a perk and holds "End dive" with real input events:
## godot -s tests/flow.gd -- --bench

const CODE := "eyJ2IjoyLCJndiI6MiwibmFnIjpmYWxzZSwibmFnTm8iOmZhbHNlLCJzdCI6eyJtIjoxNCwicm9jayI6MTIzNCwiZ29sZCI6MjEsIm9yZSI6NjIzLjg5NzAzNzA4NDg2MywiZmFsbCI6MSwiYmlnIjoxMCwib3ZlciI6MSwic2xhbSI6MCwiY3JhdGUiOjAsImNhcmQiOjEsImx2bCI6MywiZGF5cyI6MSwiaG91cnMiOjAsImRpdmVzIjowLCJndW4iOjIsImhhbmQiOjEsInNwZWMiOjB9LCJhY2giOnt9LCJkYXkiOiIyMDI2LTEyLTI0Iiwic25kIjpmYWxzZSwidmliIjp0cnVlLCJhdXRvIjp0cnVlLCJwaWNrIjp0cnVlLCJwcmlvIjoiYmFsYW5jZWQiLCJiZXN0Ijo2NDAsImxvb2siOiJibG9ja3MiLCJwb3ciOjAsInNwIjozLCJ0cmVlIjp7ImIxIjoyfSwibHYiOlsxLDEsMSwxXSwiZXEiOlswLDAsMCwwXSwib3duIjpbMSwxLDEsMV0sInBhcnRzIjo3NywidmVyIjoiMC4xNi4wIiwic2VlbiI6MTc5ODEyMzg4ODkwMiwiZGl2ZSI6eyJzZWVkIjozMDIsImNyIjowLCJmYXN0IjowLCJmcm9udCI6MTQsIm9yZSI6MTAwLjE5Njc5OTc3OTM0NTQxLCJ4cCI6NDAsImx2bCI6MiwiY2hhcmdlIjowLCJnIjpbMiwyLDIsMV0sImhhdmUiOnsiYmlnIjoxfSwiZG1nIjpbOTEwNCwxMzIxMyw4NzgxLDE3ODg2LDE0Mjk0LDU1MTZdfX0="

var main: Node
var frames := 0
var spot := Vector2.ZERO
var have := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _mouse(c: Control, down: bool) -> void:
	if down:
		spot = root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2))
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = spot
	Input.parse_input_event(e)

func _buttons(n: Node, out: Array) -> Array:
	for k in n.get_children():
		if k is Button:
			out.append(k)
		_buttons(k, out)
	return out

func _count() -> int:
	var t := 0
	for v in main.sim.have.values():
		t += int(v)
	return t

var card: Control
var hold: Control

func _frame() -> void:
	frames += 1
	if frames == 3:
		var q = main.read_code(CODE)
		main.sim.from_save(q)
		print("code read: ", q != null, " best ", main.sim.gear.best, " bolts ", main.sim.gear.parts, " points ", main.sim.gear.sp, " skill b1 ", main.sim.sk("b1"), " depth ", main.sim.front, " guns ", main.sim.guns)
		print("cut code refused: ", main.read_code(CODE.left(200)) == null)
	elif frames == 10:
		have = _count()
		main.sim.xp = main.sim.need()
		main.sim.deal()
	elif frames == 60:
		card = _buttons(main.ui.pick, [])[0]
		_mouse(card, true)
	elif frames == 63:
		_mouse(card, false)
	elif frames == 70:
		print("perk tapped: ", _count() > have and not main.sim.picking)
		main.open_screen(2)
		main.open_screen(7)
	elif frames == 90:
		var list := _buttons(main.ui.screen, [])
		hold = list[list.size() - 2]
		_mouse(hold, true)
	elif frames == 100:
		_mouse(hold, false)  # let go early: nothing should happen
	elif frames == 110:
		print("early release kept the dive: ", main.open == 7)
		_mouse(hold, true)
	elif frames == 400:
		print("held: dive ended ", main.open == 12 and main.sim.front == 0, ", bolts now ", main.sim.gear.parts)
		main.close()
		main._away(3.0, true)
	elif frames == 420:
		_mouse(_buttons(main.ui.screen, [])[0], true)
	elif frames == 423:
		_mouse(_buttons(main.ui.screen, [])[0], false)
	elif frames == 440:
		print("away collected: ", main.open == 0 and main.haul == null, ", bolts now ", main.sim.gear.parts)
		quit()
