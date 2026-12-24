extends SceneTree
## Draws the app icons from the same vector shapes as the Java app's icon (build/icon_*.svg).

func _draw(name: String, px: int, crop: float) -> Image:
	var img := Image.new()
	var body := FileAccess.get_file_as_string("res://build/%s.svg" % name)
	var lo := (108 - crop) / 2.0
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%f %f %f %f">%s</svg>' % [px, px, lo, lo, crop, crop, body])
	return img

func _init() -> void:
	_draw("icon_back", 432, 108).save_png("res://icon_back.png")
	_draw("icon_front", 432, 108).save_png("res://icon_front.png")
	var flat := _draw("icon_back", 192, 72)  # launchers show the middle 72 of 108
	flat.blend_rect(_draw("icon_front", 192, 72), Rect2i(0, 0, 192, 192), Vector2i.ZERO)
	flat.save_png("res://icon.png")
	quit()
