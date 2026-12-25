extends SceneTree
## Boost by digging speed: godot --headless -s tests/rule.gd
func _init() -> void:
	for pace in [500, 250, 127, 75, 50, 30, 25, 20, 5]:
		print("%d m a minute: +%s%%" % [pace, str(Sim.boost_for(pace))])
	quit()
