# The Punnett square drawn large in the middle of the scene, for one gene (2 x 2) or two
# genes (4 x 4). Its lines draw themselves, each parent's gametes arrive at its edge, and
# every box fills with the alleles that meet there. It then explains itself: boxes can be
# tinted by class, captioned, counted (marked) or set aside (dimmed). In the Phenotype view
# each box shows the child's look instead of its alleles.
extends Control

const Ball = preload("res://ui/allele_ball.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")

const BAND = 26.0
const PAD = 10.0

var n = 2            # gametes on each side
var g = 1            # genes
var cell = 112.0
var head = 66.0
var r_cell = 21.0    # radius of the balls in a box
var r_head = 21.0    # radius of the balls of a gamete
var tops = []        # seed parent's gametes, across the top (e.g. "RY")
var sides = []       # pollen parent's gametes, down the side
var cells = []       # row by row: {"top", "side", "geno", "parts", "looks"}
var traits = []
var lines = 0.0 setget set_lines
var heads = []
var fills = []
var marks = []       # 0 plain, 1 counted, 2 set aside
var tints = []
var captions = []
var head_caps = []
var pheno = false setget set_pheno
var _icons = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(res: Dictionary, p_traits: Array) -> void:
	tops = res.top_gametes
	sides = res.side_gametes
	traits = p_traits
	n = tops.size()
	g = res.genes.size()
	cell = 112.0 if n <= 2 else 86.0
	head = 66.0 if n <= 2 else 60.0
	r_cell = 21.0 if g == 1 else 12.0
	r_head = 21.0 if g == 1 else 14.0
	var s = BAND + head + cell * n + PAD
	rect_size = Vector2(s, s)
	rect_min_size = rect_size
	rect_pivot_offset = rect_size * 0.5
	cells = []
	for row in res.grid:
		for c in row:
			cells.append({"top": c.top_gamete, "side": c.side_gamete, "geno": c.genotype, "parts": c.parts, "looks": c.phenotypes})
	heads = []
	head_caps = []
	for _k in n * 2:
		heads.append(0.0)
		head_caps.append("")
	fills = []
	marks = []
	tints = []
	captions = []
	for _i in n * n:
		fills.append(0.0)
		marks.append(0)
		tints.append(Color(0, 0, 0, 0))
		captions.append("")
	for ic in _icons:
		ic.queue_free()
	_icons = []
	var isz = 58.0 if g == 1 else 34.0
	for i in n * n:
		var list = []
		for gi in g:
			var ic = TraitIcon.new().setup(traits[gi], cells[i].looks[gi], isz)
			ic.rect_size = Vector2(isz, isz)
			var c = cell_center(i)
			var x0 = c.x - (isz * g + 2 * (g - 1)) * 0.5
			ic.rect_position = Vector2(x0 + gi * (isz + 2), c.y - isz * 0.5 - (8 if g == 1 else 6))
			add_child(ic)
			list.append(ic)
		_icons.append(list)
	_sync_icons()
	update()


func _sync_icons() -> void:
	for i in _icons.size():
		for ic in _icons[i]:
			ic.visible = pheno and fills[i] > 0.0
			ic.modulate.a = fills[i] * (0.22 if marks[i] == 2 else 1.0)


func set_lines(v: float) -> void:
	lines = v
	update()


func set_head(v: float, k: int) -> void:
	heads[k] = v
	update()


func set_fill(v: float, i: int) -> void:
	fills[i] = v
	_sync_icons()
	update()


func set_mark(i: int, m: int) -> void:
	marks[i] = m
	_sync_icons()
	update()


func set_tint(i: int, c: Color) -> void:
	tints[i] = c
	update()


func set_pheno(v: bool) -> void:
	pheno = v
	_sync_icons()
	update()


# Back to a plain, filled square: no marks, tints or captions.
func reset_notes() -> void:
	for i in n * n:
		marks[i] = 0
		tints[i] = Color(0, 0, 0, 0)
		captions[i] = ""
	for k in n * 2:
		head_caps[k] = ""
	_sync_icons()
	update()


# k < n: the seed parent's gametes across the top; k >= n: the pollen gametes down the side.
func head_center(k: int) -> Vector2:
	var o = BAND + head
	if k < n:
		return Vector2(o + (k + 0.5) * cell, BAND + head * 0.5 - 4)
	return Vector2(BAND + head * 0.5, o + (k - n + 0.5) * cell - 6)


func head_text(k: int) -> String:
	return tops[k] if k < n else sides[k - n]


func cell_rect(i: int) -> Rect2:
	var o = BAND + head
	return Rect2(Vector2(o + (i % n) * cell, o + (i / n) * cell), Vector2(cell, cell))


func cell_center(i: int) -> Vector2:
	return cell_rect(i).position + Vector2(cell, cell) * 0.5


# Where the balls of box i sit, one per allele (gene 1's two, then gene 2's two).
func spots(i: int) -> Array:
	var c = cell_center(i)
	if g == 1:
		c.y -= 8
		return [c + Vector2(-r_cell - 2, 0), c + Vector2(r_cell + 2, 0)]
	var out = []
	for gi in 2:
		var y = c.y - 6 + (gi - 0.5) * (r_cell * 2 + 3)
		out.append(Vector2(c.x - r_cell - 2, y))
		out.append(Vector2(c.x + r_cell + 2, y))
	return out


# The balls of box i as [letter, colour]: each allele keeps the colour of the parent it came
# from (seed parent teal, pollen parent amber).
func balls(i: int) -> Array:
	var out = []
	var c = cells[i]
	for gi in c.parts.size():
		var p = c.parts[gi]
		var first_top = p[0] == c.top[gi]
		out.append([p[0], UI.P1 if first_top else UI.P2])
		out.append([p[1], UI.P2 if first_top else UI.P1])
	return out


# Where the letters of a gamete sit around its centre.
func head_spots(k: int) -> Array:
	var c = head_center(k)
	var t = head_text(k)
	var out = []
	for j in t.length():
		out.append(c + Vector2((j - (t.length() - 1) * 0.5) * (r_head * 2 + 3), 0))
	return out


static func is_dom(letter: String) -> bool:
	return letter != "_" and letter == letter.to_upper()


func _draw() -> void:
	if cells.empty():
		return
	var o = BAND + head
	var end = o + cell * n
	var a = clamp(lines * 3.0, 0.0, 1.0)
	draw_style_box(UI.box(Color(0.07, 0.15, 0.135, 0.94 * a), 18, Color(UI.EDGE.r, UI.EDGE.g, UI.EDGE.b, UI.EDGE.a * a), 1),
		Rect2(Vector2.ZERO, rect_size))

	var f = UI.font(14, "SemiBold")
	var t1 = "Eggs (seed parent)"
	draw_string(f, Vector2(o + cell * n * 0.5 - f.get_string_size(t1).x * 0.5, 18), t1, Color(UI.P1.r, UI.P1.g, UI.P1.b, a))
	draw_set_transform(Vector2(18, o + cell * n * 0.5), -PI / 2, Vector2.ONE)
	var t2 = "Pollen"
	draw_string(f, Vector2(-f.get_string_size(t2).x * 0.5, 0), t2, Color(UI.P2.r, UI.P2.g, UI.P2.b, a))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	# box colours and counted boxes first; then the lines draw themselves over them
	for i in n * n:
		var rc = cell_rect(i).grow(-3)
		if tints[i].a > 0.0:
			draw_style_box(UI.box(tints[i], 10), rc)
		elif fills[i] > 0.0:
			draw_style_box(UI.box(Color(1, 1, 1, 0.04 * fills[i]), 10), rc)
		if marks[i] == 1:
			draw_style_box(UI.box(Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.16), 10, UI.GREEN, 3), rc)
	var segs = [[Vector2(o, BAND), Vector2(end, BAND)], [Vector2(BAND, o), Vector2(BAND, end)]]
	for k in n + 1:
		segs.append([Vector2(BAND if k < n else BAND, o + k * cell), Vector2(end, o + k * cell)])
		segs.append([Vector2(o + k * cell, BAND), Vector2(o + k * cell, end)])
	var lc = Color(UI.IVORY.r, UI.IVORY.g, UI.IVORY.b, 0.55)
	for j in segs.size():
		var start = j / float(segs.size()) * 0.55
		var p = clamp((lines - start) / 0.45, 0.0, 1.0)
		if p > 0.0:
			draw_line(segs[j][0], segs[j][0].linear_interpolate(segs[j][1], p), lc, 2.0, true)

	var fc = UI.font(13 if n <= 2 else 12, "SemiBold")
	for k in n * 2:
		if heads[k] <= 0.0:
			continue
		var text = head_text(k)
		var hs = head_spots(k)
		var col = UI.P1 if k < n else UI.P2
		for j in text.length():
			Ball.paint(self, hs[j], r_head * (0.5 + 0.5 * heads[k]), text[j], col, is_dom(text[j]), heads[k])
		if head_caps[k] != "":
			var hc = head_center(k)
			var w = fc.get_string_size(head_caps[k]).x
			draw_string(fc, Vector2(hc.x - w * 0.5, hc.y + r_head + 14), head_caps[k], col)
	for i in n * n:
		if fills[i] <= 0.0:
			continue
		var fa = fills[i] * (0.22 if marks[i] == 2 else 1.0)
		if not pheno:
			var sp = spots(i)
			var bl = balls(i)
			for k in bl.size():
				Ball.paint(self, sp[k], r_cell * (0.6 + 0.4 * fills[i]), bl[k][0], bl[k][1], is_dom(bl[k][0]), fa)
		if captions[i] != "":
			var rc = cell_rect(i)
			var w = fc.get_string_size(captions[i]).x
			draw_string(fc, Vector2(rc.position.x + (cell - w) * 0.5, rc.end.y - (12 if n <= 2 else 7)), captions[i],
				Color(UI.IVORY.r, UI.IVORY.g, UI.IVORY.b, fa))
