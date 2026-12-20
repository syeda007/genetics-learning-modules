# One allele drawn as a ball. A dominant allele is a filled ball (capital letter), a recessive
# allele an open ring (small letter), so TT, Tt and tt can be told apart at a glance, before
# reading a letter. The colour says which parent the allele came from (seed parent teal,
# pollen parent amber), as in the Punnett squares.
extends Control

var letter = "T"
var col = Color.white
var dominant = true
var glow = 0.0 setget set_glow     # 0..1: a soft halo, tweened when the ball arrives somewhere


func setup(p_letter: String, p_col: Color, p_dominant: bool, size_px: float = 44.0) -> Control:
	letter = p_letter
	col = p_col
	dominant = p_dominant
	rect_min_size = Vector2(size_px, size_px)
	rect_size = rect_min_size
	rect_pivot_offset = rect_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()
	return self


func set_glow(v: float) -> void:
	glow = v
	update()


func _draw() -> void:
	var r = min(rect_size.x, rect_size.y) * 0.5
	paint(self, rect_size * 0.5, r, letter, col, dominant, 1.0, glow)


# Draws a ball on any canvas item (the Punnett square draws its balls with this too).
static func paint(ci: CanvasItem, c: Vector2, r: float, p_letter: String, p_col: Color,
		p_dominant: bool, a: float = 1.0, p_glow: float = 0.0) -> void:
	if a <= 0.0 or r <= 0.5:
		return
	if p_glow > 0.0:
		ci.draw_circle(c, r * (1.0 + 0.45 * p_glow), Color(p_col.r, p_col.g, p_col.b, 0.25 * p_glow * a))
	if p_dominant:
		ci.draw_circle(c, r, Color(p_col.r, p_col.g, p_col.b, a))
		ci.draw_circle(c + Vector2(-r * 0.32, -r * 0.36), r * 0.3, Color(1, 1, 1, 0.22 * a))
	else:
		ci.draw_circle(c, r, Color(p_col.r * 0.25, p_col.g * 0.25, p_col.b * 0.25, 0.55 * a))
		ci.draw_arc(c, r - 1.5, 0.0, TAU, 40, Color(p_col.r, p_col.g, p_col.b, a), 3.0, true)
	var f = UI.font(int(max(10.0, r * 1.05)), "SemiBold")
	var sz = f.get_string_size(p_letter)
	var tc = Color("10261f") if p_dominant else p_col
	tc.a = a
	ci.draw_string(f, Vector2(c.x - sz.x * 0.5, c.y + f.get_ascent() * 0.36), p_letter, tc)
