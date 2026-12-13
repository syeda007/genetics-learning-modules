# The female (♀) or male (♂) symbol, drawn with lines: the app's fonts have no such glyphs.
# In this lab they mark the roles Mendel gave two pea plants in a cross: the seed parent
# (female) and the pollen parent (male). Each pea flower itself has both male and female parts.
extends Control

var male = false
var color = Color.white


func setup(p_male: bool, p_color: Color, size_px: float = 20.0) -> Control:
	male = p_male
	color = p_color
	rect_min_size = Vector2(size_px, size_px)
	rect_size = rect_min_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()
	return self


func _draw() -> void:
	var s = min(rect_size.x, rect_size.y)
	var w = max(1.6, s * 0.11)
	var r = s * 0.26
	if male:
		var c = Vector2(s * 0.40, s * 0.60)
		draw_arc(c, r, 0.0, TAU, 32, color, w, true)
		var tip = Vector2(s * 0.92, s * 0.08)
		draw_line(c + (tip - c).normalized() * r, tip, color, w, true)
		draw_line(tip, tip + Vector2(-s * 0.32, 0), color, w, true)
		draw_line(tip, tip + Vector2(0, s * 0.32), color, w, true)
	else:
		var c = Vector2(s * 0.5, s * 0.34)
		draw_arc(c, r, 0.0, TAU, 32, color, w, true)
		draw_line(Vector2(s * 0.5, c.y + r), Vector2(s * 0.5, s * 0.98), color, w, true)
		draw_line(Vector2(s * 0.3, s * 0.8), Vector2(s * 0.7, s * 0.8), color, w, true)
