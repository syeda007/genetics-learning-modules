# Draws a small botanical picture of one trait (the real organ, not an abstract symbol):
# seeds for seed shape/colour, a pea flower for flower colour, pods for pod shape/colour,
# plant silhouettes for stem length and flower position. Colours match the 3D models.
extends Control

var trait_key = "seed_shape"
var phenotype = "Round"


func setup(p_trait: String, p_pheno: String, size_px: float = 40.0) -> Control:
	trait_key = p_trait
	phenotype = p_pheno
	rect_min_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()
	return self


func set_trait(p_trait: String, p_pheno: String) -> void:
	trait_key = p_trait
	phenotype = p_pheno
	update()


func _draw() -> void:
	var s = min(rect_size.x, rect_size.y)
	var c = rect_size * 0.5
	match trait_key:
		"pea":
			var parts = phenotype.split("|")
			_seed(c, s * 0.38, parts[0] != "Wrinkled", Assets.seed_color(parts[1]) if parts.size() > 1 else Color("d9c27a"))
		"seed_shape":
			_seed(c, s * 0.36, phenotype == "Round", Color("d9c27a"))
		"seed_colour":
			_seed(c, s * 0.36, true, Assets.seed_color(phenotype))
		"flower_colour":
			_flower(c, s, Assets.flower_colors(phenotype))
		"pod_shape":
			_pod(c, s, phenotype == "Constricted", Color("7fae5a"))
		"pod_colour":
			_pod(c, s, false, Assets.pod_color(phenotype))
		"stem_length":
			_plant(c, s, phenotype == "Tall", false)
		"flower_position":
			_plant(c, s, true, phenotype == "Terminal", true)
		"flower", "mflower":
			_flower(c, s, Assets.flower_colors(phenotype))
		"starch":
			_grains(c, s, phenotype)
		"marker":
			_gel(c, s, phenotype)
		"seedling":
			_seedling(c, s, phenotype == "Green")


# Starch grains as seen down a microscope (garden game, incomplete dominance).
func _grains(c: Vector2, s: float, ph: String) -> void:
	var r = s * 0.44
	draw_circle(c, r, Color("2a2f2c"))
	draw_circle(c, r * 0.94, Color("d9d6c6"))
	var gr = 0.2 if ph.begins_with("Large") else (0.13 if ph.begins_with("Inter") else 0.075)
	var col = Color("8f8a73")
	var step = gr * 2.1
	var y = -0.8
	while y <= 0.8:
		var x = -0.8 + (fmod(y * 7.0, 1.0) * step * 0.5)
		while x <= 0.8:
			var p = Vector2(x, y)
			if p.length() + gr < 0.92:
				draw_circle(c + p * r, gr * r, col)
				draw_circle(c + p * r + Vector2(-0.3, -0.3) * gr * r, gr * r * 0.35, Color(1, 1, 1, 0.35))
			x += step
		y += step * 0.9


# One lane of a DNA gel (codominant marker): short fragments run further down.
func _gel(c: Vector2, s: float, ph: String) -> void:
	var w = s * 0.42
	var h = s * 0.86
	var rect = Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))
	draw_rect(rect, Color("1a2a2e"))
	draw_rect(Rect2(rect.position + Vector2(w * 0.15, h * 0.04), Vector2(w * 0.7, h * 0.06)), Color("0b1214"))
	var band_col = Color("7cf0c8")
	if ph != "Short band":
		draw_rect(Rect2(rect.position + Vector2(w * 0.12, h * 0.3), Vector2(w * 0.76, h * 0.07)), band_col)
	if ph != "Long band":
		draw_rect(Rect2(rect.position + Vector2(w * 0.12, h * 0.7), Vector2(w * 0.76, h * 0.07)), band_col)


# Young pea seedling; albino seedlings are pale and droop.
func _seedling(c: Vector2, s: float, green: bool) -> void:
	var col = Assets.LEAF if green else Color("e6dfbf")
	var base = Vector2(c.x, c.y + s * 0.4)
	draw_line(base + Vector2(-s * 0.25, 0), base + Vector2(s * 0.25, 0), Color("5a4634"), 3.0, true)
	var top = base + (Vector2(0, -s * 0.62) if green else Vector2(s * 0.22, -s * 0.38))
	draw_line(base, top, col, 2.4, true)
	var d = (top - base).normalized()
	var side = Vector2(-d.y, d.x)
	for sg in [-1, 1]:
		var tip = top + side * sg * s * 0.2 + d * s * (0.08 if green else -0.1)
		draw_colored_polygon(PoolVector2Array([top, tip + d * s * 0.06, tip - d * s * 0.05]), col)


func draw_seed_pair(c: Vector2, s: float, round_shape: bool, col: Color) -> void:
	_seed(c, s, round_shape, col)


func _seed(c: Vector2, r: float, round_shape: bool, col: Color) -> void:
	# A pea seen from the side: soft shadow, shaded body, highlight, hilum (seed scar).
	# Wrinkled peas have an irregular, dented outline and creases.
	var n = 40
	var outline = PoolVector2Array()
	for i in n:
		var a = TAU * i / n
		var rr = r
		if not round_shape:
			rr = r * (0.84 + 0.08 * sin(a * 5.0 + 0.7) + 0.05 * sin(a * 11.0 + 1.3) + 0.03 * sin(a * 17.0))
		outline.append(c + Vector2(cos(a), sin(a) * 0.94) * rr)
	# shadow
	var sh = PoolVector2Array()
	for p in outline:
		sh.append(c + (p - c) * Vector2(1.0, 0.35) + Vector2(r * 0.12, r * 0.95))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.28))
	# body: darker rim, then lighter inner layers offset toward the light (top-left)
	draw_colored_polygon(outline, col.darkened(0.28))
	for k in range(1, 5):
		var f = 1.0 - k * 0.14
		var inner = PoolVector2Array()
		var off = Vector2(-r, -r) * 0.06 * k
		for p in outline:
			inner.append(c + off + (p - c) * f)
		draw_colored_polygon(inner, col.darkened(0.28 - k * 0.09).lightened(0.02 * k))
	if not round_shape:
		var crease = col.darkened(0.42)
		draw_polyline(PoolVector2Array([c + Vector2(-r * 0.55, -r * 0.05), c + Vector2(-r * 0.2, r * 0.12), c + Vector2(r * 0.15, r * 0.05)]), crease, max(1.2, r * 0.07), true)
		draw_polyline(PoolVector2Array([c + Vector2(r * 0.05, -r * 0.6), c + Vector2(r * 0.25, -r * 0.25), c + Vector2(r * 0.55, -r * 0.05)]), crease, max(1.2, r * 0.07), true)
		draw_polyline(PoolVector2Array([c + Vector2(-r * 0.3, r * 0.45), c + Vector2(r * 0.05, r * 0.6)]), crease, max(1.0, r * 0.05), true)
	# highlight
	draw_circle(c + Vector2(-r * 0.32, -r * 0.36), r * 0.22, Color(1, 1, 1, 0.28))
	draw_circle(c + Vector2(-r * 0.36, -r * 0.4), r * 0.1, Color(1, 1, 1, 0.45))
	# hilum: small dark oval where the pea was attached to the pod
	var hil = PoolVector2Array()
	for i in 12:
		var a = TAU * i / 12
		hil.append(c + Vector2(r * 0.55, r * 0.35) + Vector2(cos(a) * r * 0.13, sin(a) * r * 0.07))
	draw_colored_polygon(hil, col.darkened(0.55))
	var ol = outline
	ol.append(outline[0])
	draw_polyline(ol, col.darkened(0.5), max(1.0, r * 0.04), true)


func _flower(c: Vector2, s: float, fc: Dictionary) -> void:
	# Front view of a pea flower: large standard petal, two wings, keel.
	var std = PoolVector2Array()
	for i in 24:
		var a = PI + PI * i / 23.0
		std.append(c + Vector2(cos(a) * s * 0.36, sin(a) * s * 0.36 + s * 0.02))
	std.append(c + Vector2(0, s * 0.08))
	draw_colored_polygon(std, fc.standard)
	std.append(std[0])
	draw_polyline(std, fc.standard.darkened(0.3), 1.2, true)
	for sgn in [-1, 1]:
		var w = PoolVector2Array()
		for i in 16:
			var a = TAU * i / 16.0
			w.append(c + Vector2(sgn * s * 0.16 + cos(a) * s * 0.12, s * 0.14 + sin(a) * s * 0.16))
		draw_colored_polygon(w, fc.wing)
	var k = PoolVector2Array([c + Vector2(-s * 0.06, s * 0.08), c + Vector2(s * 0.06, s * 0.08), c + Vector2(0, s * 0.36)])
	draw_colored_polygon(k, fc.keel)
	draw_line(c + Vector2(0, s * 0.36), c + Vector2(0, s * 0.48), Assets.CALYX, 2.0, true)


func _pod_outline(c: Vector2, s: float, constricted: bool) -> PoolVector2Array:
	var top = []
	var bot = []
	var n = 30
	var L = s * 0.86
	for i in range(n + 1):
		var t = float(i) / n
		var x = c.x - L * 0.5 + t * L
		var prof = pow(sin(PI * clamp(t * 0.97 + 0.015, 0, 1)), 0.45)
		var h = s * 0.16 * prof
		if constricted:
			var u = (t - 0.08) / 0.84
			var m = 0.5 if (u <= 0 or u >= 1) else 0.45 + 0.55 * abs(sin(PI * 5 * u))
			h *= m
		var yc = c.y + s * 0.04 * sin(PI * t)
		top.append(Vector2(x, yc - h))
		bot.append(Vector2(x, yc + h))
	var pts = PoolVector2Array(top)
	bot.invert()
	for p in bot:
		pts.append(p)
	return pts


func _pod(c: Vector2, s: float, constricted: bool, col: Color) -> void:
	var pts = _pod_outline(c, s, constricted)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, col.darkened(0.35), 1.3, true)


func _plant(c: Vector2, s: float, tall: bool, terminal: bool, show_flowers: bool = false) -> void:
	var base = Vector2(c.x, c.y + s * 0.46)
	var h = s * (0.86 if tall else 0.34)
	var top = base - Vector2(0, h)
	draw_line(base, top, Assets.STEM, 2.2, true)
	draw_line(base + Vector2(-s * 0.16, 0), base + Vector2(s * 0.16, 0), Color(1, 1, 1, 0.25), 1.5, true)
	var nodes = 5 if tall else 3
	var fc = Assets.flower_colors("Purple")
	for i in range(1, nodes + 1):
		var y = base.y - h * float(i) / (nodes + 0.6)
		var sgn = 1 if i % 2 == 0 else -1
		var leaf = PoolVector2Array([Vector2(c.x, y), Vector2(c.x + sgn * s * 0.2, y - s * 0.07), Vector2(c.x + sgn * s * 0.12, y + s * 0.02)])
		draw_colored_polygon(leaf, Assets.LEAF)
		if show_flowers and not terminal and i >= 2:
			draw_circle(Vector2(c.x - sgn * s * 0.11, y - s * 0.02), s * 0.055, fc.standard)
	if show_flowers and terminal:
		for k in 3:
			draw_circle(top + Vector2((k - 1) * s * 0.09, -s * 0.02 + abs(k - 1) * s * 0.03), s * 0.06, fc.standard)
