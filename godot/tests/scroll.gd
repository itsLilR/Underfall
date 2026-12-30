extends SceneTree
## Checks the awards list scrolls with the wheel and with a finger: godot -s tests/scroll.gd -- --bench

var main: Node
var frames := 0

func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_frame)

func _sc() -> ScrollContainer:
	return main.ui.screen.get_meta("sc")

func _at(p: Vector2) -> Vector2:  # game space to window space
	return root.get_final_transform() * p

func _frame() -> void:
	frames += 1
	var p := _at(Vector2(150, 300))
	if frames == 5:
		main.ui.award_tab = 1  # the achievements list, which is long enough to scroll
		main.open_screen(6)
	elif frames == 60:
		var s := _sc()
		print("list max ", s.get_v_scroll_bar().max_value, " page ", s.get_v_scroll_bar().page, " at ", s.scroll_vertical)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		e.position = p
		e.factor = 3.0
		Input.parse_input_event(e)
	elif frames == 80:
		print("after wheel ", _sc().scroll_vertical)
		var t := InputEventScreenTouch.new()
		t.position = p
		t.pressed = true
		Input.parse_input_event(t)
	elif frames > 80 and frames < 100:
		var d := InputEventScreenDrag.new()
		d.position = p - Vector2(0, (frames - 80) * 8)
		d.relative = Vector2(0, -8)
		d.screen_relative = d.relative
		Input.parse_input_event(d)
	elif frames == 100:
		var t := InputEventScreenTouch.new()
		t.position = p - Vector2(0, 160)
		t.pressed = false
		Input.parse_input_event(t)
	elif frames == 110:
		print("before rebuild ", _sc().scroll_vertical)
		main.ui.show_awards()
	elif frames == 140:
		print("after finger ", _sc().scroll_vertical)
		quit()
