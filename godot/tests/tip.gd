extends SceneTree
## Every bit at every angle: the laser must start at the point of the drill as it is drawn.
## godot --headless -s tests/tip.gd
const View := preload("res://scripts/view.gd")

func _init() -> void:
	var view := View.new()
	view.sim = Sim.new()
	var turns: int = View.new().get_script().get_script_constant_map().get("TURNS", 32)
	var fails := 0
	for bit in 6:
		var sim: Sim = view.sim
		sim.gear.eq[0] = bit
		var worst_side := 0.0
		var lo := 99.0
		var hi := -99.0
		for deg in range(-180, 180):
			var a := deg_to_rad(deg + 90.0)
			sim.ship.ax = cos(a)
			sim.ship.ay = sin(a)
			sim.ship.x = 150.3 + deg * 0.011
			sim.ship.y = -40.7 + deg * 0.017
			sim.ship.kick = absi(deg) % 7
			var step := posmod(roundi((a - PI / 2) / TAU * turns), turns)
			var img: Image = view._ship_tex(step).get_image()
			var at := Vector2(sim.ship.x - sim.ship.ax * sim.ship.kick * 0.4, sim.ship.y - sim.ship.ay * sim.ship.kick * 0.4)
			at = Vector2(roundf(at.x / 2) * 2, roundf(at.y / 2) * 2)
			var axis := Vector2.from_angle(step * TAU / turns + PI / 2)
			var side := Vector2(-axis.y, axis.x)
			for o in ([-11.0, 11.0] if bit == 3 else [0.0]):
				var mine: float = signf(o) * View.TWIN_X * 1.12
				var seen: Array = []  # [along, across] of the drill's own pixels under this point
				var end := 0.0
				for py in img.get_height():
					for px in img.get_width():
						var c := img.get_pixel(px, py)
						if c.a == 0 or c.is_equal_approx(Color8(26, 13, 24)):
							continue
						var v := (Vector2(px + 0.5, py + 0.5) - Vector2(24, 24)) * 2.0
						var across := v.dot(side)
						if absf(across - mine) < 6.0 and v.dot(axis) > 18.0:
							seen.append([v.dot(axis), across])
							end = maxf(end, v.dot(axis))
				var mid := 0.0
				var n := 0
				for s in seen:
					if s[0] > end - 3.0:
						mid += s[1]
						n += 1
				mid /= maxi(1, n)
				var from_: Vector2 = view._from(o) - at
				worst_side = maxf(worst_side, absf(from_.dot(side) - mid))
				lo = minf(lo, from_.dot(axis) - end)
				hi = maxf(hi, from_.dot(axis) - end)
		var ok := worst_side <= 1.6 and lo >= -3.6 and hi <= 3.0  # past the point shows a gap, so that side is the tighter one
		fails += 0 if ok else 1
		print("bit %d: off to the side by up to %.1f, from %.1f to %.1f past the point %s" % [bit, worst_side, lo, hi, "ok" if ok else "FAIL"])
	quit(1 if fails else 0)
