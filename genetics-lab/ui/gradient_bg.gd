# Full-screen vertical gradient background with a soft light glow near the top
# (vertex colours only: no textures, cheap on GLES2).
extends Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_WIDE)


func _draw() -> void:
	var w = rect_size.x
	var h = rect_size.y
	draw_polygon(PoolVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PoolColorArray([UI.BG_TOP, UI.BG_TOP, UI.BG_BOTTOM, UI.BG_BOTTOM]))
	# glow: a wide fan of triangles, bright in the middle, fading to transparent
	var c = Vector2(w * 0.62, -40)
	var pts = PoolVector2Array([c])
	var cols = PoolColorArray([Color(0.55, 1.0, 0.85, 0.16)])
	for i in 25:
		var a = PI * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * w * 0.7, sin(a) * h * 0.75))
		cols.append(Color(0.55, 1.0, 0.85, 0.0))
	draw_polygon(pts, cols)
