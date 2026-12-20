# A bar split into coloured parts, one per class (e.g. 1 TT : 2 Tt : 1 tt), that grows in
# from the left, so the size of each share is seen as well as read.
extends Control

var parts = []      # [{"n": int, "label": String, "col": Color}]
var total = 0
var t = 1.0 setget set_t


func setup(p_parts: Array, h: float = 18.0) -> Control:
	parts = p_parts
	total = 0
	for p in parts:
		total += p.n
	rect_min_size = Vector2(0, h)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


# Call once the bar is in the scene tree.
func grow(delay: float = 0.0) -> void:
	set_t(0.0)
	var tw = create_tween()
	tw.tween_property(self, "t", 1.0, 0.9).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func set_t(v: float) -> void:
	t = v
	update()


func _draw() -> void:
	if total <= 0:
		return
	var w = rect_size.x
	var h = rect_size.y
	draw_style_box(UI.box(Color(1, 1, 1, 0.06), int(h * 0.5)), Rect2(0, 0, w, h))
	var shown = w * t
	var x = 0.0
	var f = UI.font(12, "SemiBold")
	for p in parts:
		var pw = w * p.n / float(total)
		var vis = clamp(shown - x, 0.0, pw)
		if vis > 2.0:
			var c = p.col
			draw_style_box(UI.box(Color(c.r, c.g, c.b, 0.9), int(h * 0.5)), Rect2(x + 1, 0, vis - 2, h))
			var sz = f.get_string_size(p.label)
			if vis > sz.x + 8 and h >= 14:
				draw_string(f, Vector2(x + (vis - sz.x) * 0.5, (h + f.get_ascent() * 0.72) * 0.5), p.label, Color("10261f"))
		x += pw
