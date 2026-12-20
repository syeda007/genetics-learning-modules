# The Punnett square drawn large in the middle of the scene. Its lines draw themselves, each
# parent's gametes arrive at its edge, and every box fills with the two alleles that meet
# there. It then explains itself: boxes can be tinted by class, captioned, counted (marked)
# or set aside (dimmed). In the Phenotype view each box shows the child's look instead of
# its alleles.
extends Control

const Ball = preload("res://ui/allele_ball.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")

const BAND = 26.0
const HEAD = 66.0
const CELL = 112.0
const PAD = 10.0
const R = 21.0
const ICON = 58.0

var tops = []        # seed parent's gametes, across the top
var sides = []       # pollen parent's gametes, down the side
var cells = []       # row by row: {"top", "side", "geno", "look"}
var dom = "T"        # the dominant allele
var trait_key = ""
var lines = 0.0 setget set_lines
var heads = [0.0, 0.0, 0.0, 0.0]   # top 0, top 1, side 0, side 1
var fills = [0.0, 0.0, 0.0, 0.0]
var marks = [0, 0, 0, 0]           # 0 plain, 1 counted, 2 set aside
var tints = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
var captions = ["", "", "", ""]
var head_caps = ["", "", "", ""]
var pheno = false setget set_pheno
var _icons = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s = BAND + HEAD + CELL * 2.0 + PAD
	rect_size = Vector2(s, s)
	rect_min_size = rect_size
	rect_pivot_offset = rect_size * 0.5


func setup(res: Dictionary, dominant: String, p_trait: String) -> void:
	tops = res.top_gametes
	sides = res.side_gametes
	dom = dominant
	trait_key = p_trait
	cells = []
	for row in res.grid:
		for cell in row:
			cells.append({"top": cell.top_gamete, "side": cell.side_gamete, "geno": cell.genotype, "look": cell.phenotype})
	for ic in _icons:
		ic.queue_free()
	_icons = []
	for i in 4:
		var ic = TraitIcon.new().setup(trait_key, cells[i].look, ICON)
		ic.rect_size = Vector2(ICON, ICON)
		ic.rect_position = cell_center(i) - Vector2(ICON * 0.5, ICON * 0.5 + 8)
		add_child(ic)
		_icons.append(ic)
	_sync_icons()
	update()


func _sync_icons() -> void:
	for i in _icons.size():
		_icons[i].visible = pheno and fills[i] > 0.0
		_icons[i].modulate.a = fills[i] * (0.22 if marks[i] == 2 else 1.0)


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
	for i in 4:
		marks[i] = 0
		tints[i] = Color(0, 0, 0, 0)
		captions[i] = ""
		head_caps[i] = ""
	_sync_icons()
	update()


func head_center(k: int) -> Vector2:
	var o = BAND + HEAD
	if k < 2:
		return Vector2(o + (k + 0.5) * CELL, BAND + HEAD * 0.5 - 4)
	return Vector2(BAND + HEAD * 0.5, o + (k - 2 + 0.5) * CELL - 8)


func cell_rect(i: int) -> Rect2:
	var o = BAND + HEAD
	return Rect2(Vector2(o + (i % 2) * CELL, o + (i / 2) * CELL), Vector2(CELL, CELL))


func cell_center(i: int) -> Vector2:
	return cell_rect(i).position + Vector2(CELL, CELL) * 0.5


# Where the two balls of box i sit (left, right), in local coordinates.
func spots(i: int) -> Array:
	var c = cell_center(i) + Vector2(0, -8)
	return [c + Vector2(-R - 2, 0), c + Vector2(R + 2, 0)]


# The two balls of box i as [letter, colour] (left, right): each allele keeps the colour of
# the parent it came from.
func balls(i: int) -> Array:
	var g = cells[i].geno
	var first_top = g[0] == cells[i].top
	return [[g[0], UI.P1 if first_top else UI.P2], [g[1], UI.P2 if first_top else UI.P1]]


func _draw() -> void:
	if cells.empty():
		return
	var o = BAND + HEAD
	var end = o + CELL * 2.0
	var a = clamp(lines * 3.0, 0.0, 1.0)
	draw_style_box(UI.box(Color(0.09, 0.2, 0.18, 0.94 * a), 18, Color(UI.EDGE.r, UI.EDGE.g, UI.EDGE.b, UI.EDGE.a * a), 1),
		Rect2(Vector2.ZERO, rect_size))

	var f = UI.font(14, "SemiBold")
	var t1 = "Eggs (seed parent)"
	draw_string(f, Vector2(o + CELL - f.get_string_size(t1).x * 0.5, 18), t1, Color(UI.P1.r, UI.P1.g, UI.P1.b, a))
	draw_set_transform(Vector2(18, o + CELL), -PI / 2, Vector2.ONE)
	var t2 = "Pollen"
	draw_string(f, Vector2(-f.get_string_size(t2).x * 0.5, 0), t2, Color(UI.P2.r, UI.P2.g, UI.P2.b, a))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	# box colours and counted boxes first; then the lines draw themselves over them
	for i in 4:
		var rc = cell_rect(i).grow(-4)
		if tints[i].a > 0.0:
			draw_style_box(UI.box(tints[i], 12), rc)
		elif fills[i] > 0.0:
			draw_style_box(UI.box(Color(1, 1, 1, 0.04 * fills[i]), 12), rc)
		if marks[i] == 1:
			draw_style_box(UI.box(Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.16), 12, UI.GREEN, 3), rc)
	var segs = [
		[Vector2(o, BAND), Vector2(end, BAND)], [Vector2(BAND, o), Vector2(end, o)],
		[Vector2(BAND, o + CELL), Vector2(end, o + CELL)], [Vector2(BAND, end), Vector2(end, end)],
		[Vector2(BAND, o), Vector2(BAND, end)], [Vector2(o, BAND), Vector2(o, end)],
		[Vector2(o + CELL, BAND), Vector2(o + CELL, end)], [Vector2(end, BAND), Vector2(end, end)],
	]
	var lc = Color(UI.IVORY.r, UI.IVORY.g, UI.IVORY.b, 0.55)
	for j in segs.size():
		var start = j / float(segs.size()) * 0.55
		var p = clamp((lines - start) / 0.45, 0.0, 1.0)
		if p > 0.0:
			draw_line(segs[j][0], segs[j][0].linear_interpolate(segs[j][1], p), lc, 2.0, true)

	var fc = UI.font(13, "SemiBold")
	for k in 4:
		if heads[k] > 0.0:
			var letter = tops[k] if k < 2 else sides[k - 2]
			var hc = head_center(k)
			Ball.paint(self, hc, R * (0.5 + 0.5 * heads[k]), letter, UI.P1 if k < 2 else UI.P2, letter == dom, heads[k])
			if head_caps[k] != "":
				var w = fc.get_string_size(head_caps[k]).x
				draw_string(fc, Vector2(hc.x - w * 0.5, hc.y + R + 14), head_caps[k], UI.P1 if k < 2 else UI.P2)
	for i in 4:
		if fills[i] <= 0.0:
			continue
		var fa = fills[i] * (0.22 if marks[i] == 2 else 1.0)
		if not pheno:
			var sp = spots(i)
			var bl = balls(i)
			for k in 2:
				Ball.paint(self, sp[k], R * (0.6 + 0.4 * fills[i]), bl[k][0], bl[k][1], bl[k][0] == dom, fa)
		if captions[i] != "":
			var rc = cell_rect(i)
			var w = fc.get_string_size(captions[i]).x
			draw_string(fc, Vector2(rc.position.x + (CELL - w) * 0.5, rc.end.y - 12), captions[i], Color(UI.IVORY.r, UI.IVORY.g, UI.IVORY.b, fa))
