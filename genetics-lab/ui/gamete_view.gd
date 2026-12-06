# Diagram of how one parent's genotype splits into gametes.
# Monohybrid: Tt -> T, t (each 1/2)  [law of segregation]
# Dihybrid:   RrYy -> R / r, each combining with Y / y -> RY, Ry, rY, ry (each 1/4)
#             [law of independent assortment]
extends Control

var parts = []          # e.g. ["Rr", "Yy"]
var color = Color.white
var reveal = 1.0        # 0..1 animation progress


func setup(p_parts: Array, p_color: Color) -> void:
	parts = p_parts
	color = p_color
	reveal = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()


func _process(delta: float) -> void:
	if reveal < 1.0:
		reveal = min(1.0, reveal + delta * 0.8)
		update()


func _draw() -> void:
	if parts.empty():
		return
	var w = rect_size.x
	var f_big = UI.font(34, "SemiBold")
	var f_tok = UI.font(24, "SemiBold")
	var f_small = UI.font(16)
	var geno = PoolStringArray(parts).join(" ")
	var gs = f_big.get_string_size(geno)
	draw_string(f_big, Vector2((w - gs.x) * 0.5, 40), geno, color)
	var line_col = Color(color.r, color.g, color.b, 0.45)
	var top = Vector2(w * 0.5, 54)
	if parts.size() == 1:
		var xs = [w * 0.3, w * 0.7]
		for i in 2:
			var p = Vector2(xs[i], 150)
			var k = clamp(reveal * 2.0 - i * 0.3, 0.0, 1.0)
			if k <= 0.0:
				continue
			draw_line(top, top.linear_interpolate(p - Vector2(0, 34), k), line_col, 2.0, true)
			if k >= 1.0:
				_token(p, parts[0][i], f_tok, 32.0)
				_text_c(f_small, "1/2", Vector2(p.x, p.y + 56), UI.MUTED)
		return
	# Two genes: tree diagram
	var lvl1 = [Vector2(w * 0.27, 120), Vector2(w * 0.73, 120)]
	var leaves_x = [w * 0.12, w * 0.38, w * 0.62, w * 0.88]
	for i in 2:
		var k1 = clamp(reveal * 3.0 - i * 0.2, 0.0, 1.0)
		if k1 <= 0.0:
			continue
		draw_line(top, top.linear_interpolate(lvl1[i] - Vector2(0, 24), k1), line_col, 2.0, true)
		if k1 < 1.0:
			continue
		_token(lvl1[i], parts[0][i], f_tok, 24.0)
		for j in 2:
			var leaf = Vector2(leaves_x[i * 2 + j], 216)
			var k2 = clamp(reveal * 3.0 - 1.0 - (i * 2 + j) * 0.25, 0.0, 1.0)
			if k2 <= 0.0:
				continue
			draw_line(lvl1[i] + Vector2(0, 24), (lvl1[i] + Vector2(0, 24)).linear_interpolate(leaf - Vector2(0, 26), k2), line_col, 2.0, true)
			if k2 >= 1.0:
				_pill(leaf, parts[0][i] + parts[1][j], f_tok)
				_text_c(f_small, "1/4", Vector2(leaf.x, leaf.y + 50), UI.MUTED)
	_text_c(f_small, parts[1][0] + " or " + parts[1][1], Vector2(w * 0.5, 168), Color(1, 1, 1, 0.35 * reveal))


func _token(p: Vector2, text: String, font: Font, r: float) -> void:
	draw_circle(p, r, Color(color.r, color.g, color.b, 0.16))
	draw_arc(p, r, 0, TAU, 40, color, 2.0, true)
	_text_c(font, text, Vector2(p.x, p.y + font.get_ascent() * 0.36), color)


func _pill(p: Vector2, text: String, font: Font) -> void:
	var rect = Rect2(p - Vector2(38, 24), Vector2(76, 48))
	draw_style_box(UI.box(Color(color.r, color.g, color.b, 0.16), 24, color, 2), rect)
	_text_c(font, text, Vector2(p.x, p.y + font.get_ascent() * 0.36), color)


func _text_c(font: Font, text: String, p: Vector2, col: Color) -> void:
	var sz = font.get_string_size(text)
	draw_string(font, Vector2(p.x - sz.x * 0.5, p.y), text, col)
