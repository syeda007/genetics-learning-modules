# Autoload "UI": palette, fonts, theme and small widget helpers shared by every screen.
# Everything is built in code (no imported textures) so it runs offline with zero import step.
extends Node

# --- palette: brighter dark lab (deep teal-green, glassy panels, mint and amber accents) ---
const BG = Color("143a33")          # behind 3D scenes; 2D screens use a gradient (bg_top/bg_bottom)
const BG_TOP = Color("1d4a41")
const BG_BOTTOM = Color("0e2722")
const SURFACE = Color(0.13, 0.29, 0.26, 0.86)    # glass panels
const SURFACE_2 = Color(0.17, 0.35, 0.31, 0.95)
const SURFACE_3 = Color(0.22, 0.43, 0.38, 1.0)
const LINE = Color(0.80, 1.0, 0.92, 0.20)
const EDGE = Color(0.75, 1.0, 0.90, 0.38)        # lit top edge of panels
const IVORY = Color("fbf8ef")
const MUTED = Color("c4ddd3")
const DIM = Color("8fb0a5")
const GREEN = Color("72e6ad")       # mint
const FOREST = Color("23a06a")      # primary buttons
const TEAL = Color("5ed6e6")
const AMBER = Color("ffc35e")
const DANGER = Color("ff8b74")

# Allele colours: what came from Parent 1 vs Parent 2 is always shown in these colours.
const P1 = TEAL
const P2 = AMBER

var theme: Theme
var _font_data = {}
var _fonts = {}


func _enter_tree() -> void:
	theme = _build_theme()


func font(size: int, weight: String = "Regular") -> DynamicFont:
	var k = "%s_%d" % [weight, size]
	if _fonts.has(k):
		return _fonts[k]
	if not _font_data.has(weight):
		var d = DynamicFontData.new()
		d.font_path = "res://assets/fonts/FiraSans-%s.ttf" % weight
		d.hinting = DynamicFontData.HINTING_LIGHT
		_font_data[weight] = d
	var f = DynamicFont.new()
	f.font_data = _font_data[weight]
	f.size = size
	f.use_filter = true
	_fonts[k] = f
	return f


func box(bg: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), border_w: int = 0,
		pad_x: float = 16.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	s.anti_aliasing = true
	return s


# Glass panel: translucent fill, soft shadow, brighter top edge.
func glass(bg: Color = SURFACE, radius: int = 18, pad_x: float = 18.0, pad_y: float = 14.0) -> StyleBoxFlat:
	var s = box(bg, radius, LINE, 1, pad_x, pad_y)
	s.border_width_top = 2
	s.border_color = EDGE
	s.shadow_color = Color(0, 0.04, 0.03, 0.35)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


func primary_box(c: Color, border: Color, bw: int, pad_x: float = 20.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var s = box(c, 14, border, bw, pad_x, pad_y)
	s.shadow_color = Color(GREEN.r, GREEN.g, GREEN.b, 0.28)
	s.shadow_size = 8
	return s


func _build_theme() -> Theme:
	var t = Theme.new()
	t.default_font = font(18)

	var bn = box(SURFACE_2, 14, LINE, 1, 18, 10)
	bn.border_width_top = 2
	bn.border_color = EDGE
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("hover", "Button", box(SURFACE_3, 14, Color(1, 1, 1, 0.35), 1, 18, 10))
	t.set_stylebox("pressed", "Button", box(FOREST, 14, GREEN, 2, 18, 10))
	t.set_stylebox("disabled", "Button", box(Color(0.12, 0.25, 0.22, 0.55), 14, Color(1, 1, 1, 0.06), 1, 18, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", font(19, "Medium"))
	t.set_color("font_color", "Button", IVORY)
	t.set_color("font_color_hover", "Button", Color.white)
	t.set_color("font_color_pressed", "Button", Color.white)
	t.set_color("font_color_disabled", "Button", DIM)

	t.set_font("font", "Label", font(18))
	t.set_color("font_color", "Label", IVORY)

	t.set_font("normal_font", "RichTextLabel", font(18))
	t.set_font("bold_font", "RichTextLabel", font(18, "SemiBold"))
	t.set_font("italics_font", "RichTextLabel", font(18, "Italic"))
	t.set_color("default_color", "RichTextLabel", IVORY)
	t.set_constant("line_separation", "RichTextLabel", 4)

	t.set_stylebox("panel", "PanelContainer", glass())
	t.set_stylebox("panel", "Panel", glass())

	var grab = box(Color(1, 1, 1, 0.25), 4, Color(0, 0, 0, 0), 0, 3, 3)
	t.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.04), 4, Color(0, 0, 0, 0), 0, 3, 3))
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 10)
	return t


# --- widget helpers -----------------------------------------------------------

func label(text: String, size: int = 18, color: Color = IVORY, weight: String = "Regular",
		wrap: bool = false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_font_override("font", font(size, weight))
	l.add_color_override("font_color", color)
	l.autowrap = wrap
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# BBCode text block. Use [b], [i], [color=#hex]. Auto-height.
func rich(bbcode: String, size: int = 18, color: Color = IVORY) -> RichTextLabel:
	var r = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content_height = true
	r.scroll_active = false
	r.add_font_override("normal_font", font(size))
	r.add_font_override("bold_font", font(size, "SemiBold"))
	r.add_font_override("italics_font", font(size, "Italic"))
	r.add_color_override("default_color", color)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.bbcode_text = bbcode
	return r


# kind: "primary" (green), "secondary" (default), "ghost" (no fill), "chip" (small toggle)
func button(text: String, target: Object = null, method: String = "", binds: Array = [],
		kind: String = "secondary", min_size: Vector2 = Vector2(0, 56)) -> Button:
	var b = Button.new()
	b.text = text
	b.rect_min_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	match kind:
		"primary":
			b.add_stylebox_override("normal", primary_box(FOREST, GREEN, 1))
			b.add_stylebox_override("hover", primary_box(FOREST.lightened(0.12), GREEN, 1))
			b.add_stylebox_override("pressed", primary_box(FOREST.darkened(0.15), GREEN, 2))
			b.add_font_override("font", font(19, "SemiBold"))
		"ghost":
			b.add_stylebox_override("normal", box(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0, 12, 8))
			b.add_stylebox_override("hover", box(Color(1, 1, 1, 0.06), 12, Color(0, 0, 0, 0), 0, 12, 8))
			b.add_stylebox_override("pressed", box(Color(1, 1, 1, 0.12), 12, Color(0, 0, 0, 0), 0, 12, 8))
		"chip":
			b.toggle_mode = true
			b.add_stylebox_override("normal", box(SURFACE_2, 12, LINE, 1, 8, 6))
			b.add_stylebox_override("hover", box(SURFACE_3, 12, LINE, 1, 8, 6))
			b.add_stylebox_override("pressed", primary_box(FOREST, GREEN, 2, 8, 6))
			b.add_font_override("font", font(18, "SemiBold"))
	b.connect("pressed", self, "_click")
	b.connect("button_down", self, "_bounce", [b, 0.95])
	b.connect("button_up", self, "_bounce", [b, 1.0])
	if target != null and method != "":
		b.connect("pressed", target, method, binds)
	return b


# Touch feedback: the button shrinks a little while pressed and springs back.
func _bounce(b: Control, to: float) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.rect_pivot_offset = b.rect_size * 0.5
	var tw = b.create_tween()
	tw.tween_property(b, "rect_scale", Vector2.ONE * to, 0.08 if to < 1.0 else 0.22) \
		.set_trans(Tween.TRANS_BACK if to >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _click() -> void:
	var s = get_node_or_null("/root/Sound")
	if s:
		s.play("click")


# A parent's two alleles as two chips, e.g. [P][p]. highlight = index of the allele
# passed on (the other is dimmed); -1 shows both normally.
func allele_pair(geno: String, col: Color, highlight: int = -1, size: int = 22) -> HBoxContainer:
	var h = hbox(4)
	for i in geno.length():
		var on = highlight < 0 or highlight == i
		var chip = PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg = Color(col.r, col.g, col.b, 0.28 if on else 0.06)
		chip.add_stylebox_override("panel", box(bg, 8, Color(col.r, col.g, col.b, 0.95 if on else 0.25), 2 if highlight == i else 1, 8, 2))
		var l = label(geno[i], size, col if on else Color(col.r, col.g, col.b, 0.4), "SemiBold")
		l.align = Label.ALIGN_CENTER
		l.rect_min_size = Vector2(size * 0.75, 0)
		chip.add_child(l)
		h.add_child(chip)
	return h


func panel(pad_x: float = 18.0, pad_y: float = 14.0, bg: Color = SURFACE) -> PanelContainer:
	var p = PanelContainer.new()
	p.add_stylebox_override("panel", glass(bg, 18, pad_x, pad_y))
	return p


func spacer(h: bool = true) -> Control:
	var c = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func vbox(sep: int = 10) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func hbox(sep: int = 10) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func color_hex(c: Color) -> String:
	return "#" + c.to_html(false)


func pct(v: float) -> String:
	# 25 -> "25%", 6.25 -> "6.25%", 56.25 -> "56.25%", 33.333 -> "33.3%"
	if abs(v - round(v)) < 0.001:
		return "%d%%" % int(round(v))
	if abs(v * 100.0 - round(v * 100.0)) < 0.01:
		var s = "%.2f" % v
		s = s.rstrip("0").rstrip(".")
		return s + "%"
	return "%.1f%%" % v
