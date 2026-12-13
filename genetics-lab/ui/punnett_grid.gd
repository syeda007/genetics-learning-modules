# Interactive Punnett square (2x2 or 4x4) driven by a Cross.cross() result.
# Parent 1's gametes across the top (teal), Parent 2's down the left side (amber).
# Each allele in a box keeps its parent's colour, so learners can see where it came from.
# Tap an empty box to fill it; tap a filled box to inspect it.
extends Control

const TraitIcon = preload("res://ui/trait_icon.gd")

signal cell_selected(row, col)
signal cell_filled(row, col)

var result = {}
var n_rows = 0
var n_cols = 0
var filled = []
var appear = []
var selected = -1
var flash = {"row": -1, "col": -1, "t": 0.0}
var band = 28.0
var show_probs = false  # write each gamete's probability (1/2, 1/4) under it
var header = 58.0
var top_label = "Parent 1 gametes"
var side_label = "Parent 2 gametes"
var show_heads = true   # false hides the gamete letters (until they "arrive" in an animation)
var _icons = []


func setup(res: Dictionary) -> void:
	result = res
	n_rows = res.side_gametes.size()
	n_cols = res.top_gametes.size()
	header = 58.0 if n_cols <= 2 else 52.0
	filled = []
	appear = []
	for _i in n_rows * n_cols:
		filled.append(false)
		appear.append(0.0)
	selected = -1
	for ic in _icons:
		for x in ic:
			x.queue_free()
	_icons = []
	call_deferred("_layout_icons")
	update()


func cell_size() -> float:
	return (min(rect_size.x, rect_size.y) - band - header) / max(n_cols, 1)


func cell_rect(r: int, c: int) -> Rect2:
	var cs = cell_size()
	var o = Vector2(band + header, band + header)
	return Rect2(o + Vector2(c * cs, r * cs), Vector2(cs, cs)).grow(-3)


func _layout_icons() -> void:
	var genes = result.genes
	for r in n_rows:
		for c in n_cols:
			var cell = result.grid[r][c]
			var rect = cell_rect(r, c)
			var size = clamp(rect.size.x * (0.34 if genes.size() == 1 else 0.3), 22, 52)
			var list = []
			var total_w = size * genes.size() + 4 * (genes.size() - 1)
			for i in genes.size():
				var ic = TraitIcon.new().setup(genes[i].key, cell.phenotypes[i], size)
				ic.rect_size = Vector2(size, size)
				ic.rect_position = Vector2(rect.position.x + (rect.size.x - total_w) * 0.5 + i * (size + 4),
					rect.position.y + rect.size.y - size - rect.size.y * 0.08)
				ic.visible = filled[r * n_cols + c]
				ic.modulate.a = appear[r * n_cols + c]
				add_child(ic)
				list.append(ic)
			_icons.append(list)


func fill(r: int, c: int) -> void:
	var i = r * n_cols + c
	if filled[i]:
		return
	filled[i] = true
	appear[i] = 0.0
	flash = {"row": r, "col": c, "t": 0.9}
	_show_icons(i)
	emit_signal("cell_filled", r, c)
	update()


func fill_next() -> bool:
	for i in filled.size():
		if not filled[i]:
			fill(i / n_cols, i % n_cols)
			return true
	return false


func fill_all() -> void:
	for i in filled.size():
		if not filled[i]:
			filled[i] = true
			appear[i] = 0.0
			_show_icons(i)
	update()


func _show_icons(i: int) -> void:
	if i < _icons.size():
		for ic in _icons[i]:
			ic.visible = true
			ic.modulate.a = 0.0


func all_filled() -> bool:
	for f in filled:
		if not f:
			return false
	return true


func filled_count() -> int:
	var n = 0
	for f in filled:
		if f:
			n += 1
	return n


func select(r: int, c: int) -> void:
	selected = r * n_cols + c
	update()


func _process(delta: float) -> void:
	var dirty = false
	for i in appear.size():
		if filled[i] and appear[i] < 1.0:
			appear[i] = min(1.0, appear[i] + delta * 3.0)
			if i < _icons.size():
				for ic in _icons[i]:
					ic.visible = true
					ic.modulate.a = appear[i]
			dirty = true
	if flash.t > 0.0:
		flash.t = max(0.0, flash.t - delta)
		dirty = true
	if dirty:
		update()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		for r in n_rows:
			for c in n_cols:
				if cell_rect(r, c).has_point(event.position):
					if not filled[r * n_cols + c]:
						fill(r, c)
					select(r, c)
					emit_signal("cell_selected", r, c)
					accept_event()
					return


func _draw() -> void:
	if result.empty():
		return
	var cs = cell_size()
	var f_label = UI.font(15, "SemiBold")
	var f_head = UI.font(26 if n_cols <= 2 else 21, "SemiBold")
	var f_cell = UI.font(30 if n_cols <= 2 else 20, "SemiBold")
	var o = Vector2(band + header, band + header)

	# Parent labels
	var t1 = top_label
	var w1 = f_label.get_string_size(t1).x
	draw_string(f_label, Vector2(o.x + (cs * n_cols - w1) * 0.5, 19), t1, UI.P1)
	draw_set_transform(Vector2(19, o.y + cs * n_rows * 0.5), -PI / 2, Vector2.ONE)
	var t2 = side_label
	var w2 = f_label.get_string_size(t2).x
	draw_string(f_label, Vector2(-w2 * 0.5, 0), t2, UI.P2)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	# Header cells
	for c in n_cols:
		var rect = Rect2(Vector2(o.x + c * cs, band), Vector2(cs, header)).grow(-3)
		var hl = flash.t > 0.0 and flash.col == c
		draw_style_box(UI.box(Color(UI.P1.r, UI.P1.g, UI.P1.b, 0.28 if hl else 0.12), 10, UI.P1 if hl else Color(UI.P1.r, UI.P1.g, UI.P1.b, 0.35), 1), rect)
		if show_heads:
			_draw_head(f_head, result.top_gametes[c], rect, UI.P1, n_cols)
	for r in n_rows:
		var rect = Rect2(Vector2(band, o.y + r * cs), Vector2(header, cs)).grow(-3)
		var hl = flash.t > 0.0 and flash.row == r
		draw_style_box(UI.box(Color(UI.P2.r, UI.P2.g, UI.P2.b, 0.28 if hl else 0.12), 10, UI.P2 if hl else Color(UI.P2.r, UI.P2.g, UI.P2.b, 0.35), 1), rect)
		if show_heads:
			_draw_head(f_head, result.side_gametes[r], rect, UI.P2, n_rows)

	# Cells
	for r in n_rows:
		for c in n_cols:
			var i = r * n_cols + c
			var rect = cell_rect(r, c)
			var cell = result.grid[r][c]
			var sel = i == selected
			var bg = UI.SURFACE_2 if filled[i] else Color(1, 1, 1, 0.03)
			var border = UI.AMBER if sel else UI.LINE
			draw_style_box(UI.box(bg, 10, border, 3 if sel else 1), rect)
			if not filled[i]:
				_draw_centered(UI.font(16), "tap", rect, Color(1, 1, 1, 0.18))
				continue
			var a = appear[i]
			_draw_genotype(f_cell, cell, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.42), a)


func _draw_head(font: Font, text: String, rect: Rect2, col: Color, n: int) -> void:
	if not show_probs:
		_draw_centered(font, text, rect, col)
		return
	var small = UI.font(13, "SemiBold")
	var up: Rect2
	if rect.size.x >= rect.size.y:
		up = Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 18))
	else:
		up = Rect2(rect.position + Vector2(0, rect.size.y * 0.5 - 30), Vector2(rect.size.x, 44))
	_draw_centered(font, text, up, col)
	var p = "1/%d" % n
	var sz = small.get_string_size(p)
	var c2 = col
	c2.a = 0.8
	draw_string(small, Vector2(up.position.x + (up.size.x - sz.x) * 0.5, up.position.y + up.size.y + 6), p, c2)


func _draw_centered(font: Font, text: String, rect: Rect2, col: Color) -> void:
	var sz = font.get_string_size(text)
	draw_string(font, Vector2(rect.position.x + (rect.size.x - sz.x) * 0.5, rect.position.y + (rect.size.y + font.get_ascent() * 0.72) * 0.5), text, col)


# Draw e.g. "RrYy" with each letter coloured by the parent it came from.
func _draw_genotype(font: Font, cell: Dictionary, center: Vector2, a: float) -> void:
	var letters = []
	var top = cell.top_gamete
	var side = cell.side_gamete
	for gi in cell.parts.size():
		var part = cell.parts[gi]
		var first_from_top = part[0] == top[gi]
		letters.append([part[0], UI.P1 if first_from_top else UI.P2])
		letters.append([part[1], UI.P2 if first_from_top else UI.P1])
	var total = 0.0
	for l in letters:
		total += font.get_string_size(l[0]).x + 1
	var x = center.x - total * 0.5
	for l in letters:
		var col = l[1]
		col.a = a
		draw_string(font, Vector2(x, center.y), l[0], col)
		x += font.get_string_size(l[0]).x + 1
