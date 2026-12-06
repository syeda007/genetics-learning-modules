# A Punnett square the learner fills in: tap a slot (a gamete header or a box), then tap
# an answer in the palette. Parent 1's gametes go across the top (teal), Parent 2's down
# the left (amber), the same convention as everywhere else in the lab.
# Slots: "t0".."tN" top headers, "s0".."sN" side headers, "c<r>_<c>" boxes.
extends Control

signal slot_selected(slot_id)
signal changed

var n_cols = 2
var n_rows = 2
var values = {}       # slot -> text entered (or given)
var expected = {}     # slot -> correct text
var given = {}        # slot -> true when shown as a fixed clue
var marks = {}        # slot -> true (right) / false (wrong) after check()
var selected = ""
var band = 26.0
var header = 56.0
var editable_headers = true
var editable_cells = true


# result: Cross.cross(); show_headers / show_cells: give those slots as clues.
# skip_cells: the boxes stay empty and cannot be selected (header-only tasks).
func setup(result: Dictionary, show_headers: bool, show_cells: bool, skip_cells: bool = false) -> void:
	n_cols = result.top_gametes.size()
	n_rows = result.side_gametes.size()
	header = 56.0 if n_cols <= 2 else 50.0
	values = {}
	expected = {}
	given = {}
	marks = {}
	for c in n_cols:
		expected["t%d" % c] = result.top_gametes[c]
	for r in n_rows:
		expected["s%d" % r] = result.side_gametes[r]
	for r in n_rows:
		for c in n_cols:
			expected["c%d_%d" % [r, c]] = result.grid[r][c].genotype
	for k in expected:
		var is_header = k.begins_with("t") or k.begins_with("s")
		if (is_header and show_headers) or (not is_header and show_cells):
			given[k] = true
			values[k] = expected[k]
		elif not is_header and skip_cells:
			given[k] = true
	editable_headers = not show_headers
	editable_cells = not show_cells
	selected = ""
	select_next_empty()
	update()


func slots_to_fill() -> Array:
	var out = []
	for c in n_cols:
		out.append("t%d" % c)
	for r in n_rows:
		out.append("s%d" % r)
	for r in n_rows:
		for c in n_cols:
			out.append("c%d_%d" % [r, c])
	var res = []
	for k in out:
		if not given.has(k):
			res.append(k)
	return res


func select_next_empty() -> void:
	for k in slots_to_fill():
		if values.get(k, "") == "":
			_select(k)
			return
	_select("")


func _select(k: String) -> void:
	selected = k
	emit_signal("slot_selected", k)
	update()


func selected_kind() -> String:
	if selected == "":
		return ""
	return "header" if selected.begins_with("t") or selected.begins_with("s") else "cell"


func enter(text: String) -> void:
	if selected == "" or given.has(selected):
		return
	values[selected] = text
	marks.erase(selected)
	select_next_empty()
	emit_signal("changed")
	update()


func clear_selected() -> void:
	if selected != "" and not given.has(selected):
		values.erase(selected)
		marks.erase(selected)
		emit_signal("changed")
		update()


func all_entered() -> bool:
	for k in slots_to_fill():
		if values.get(k, "") == "":
			return false
	return true


# Headers are checked as a set per side (the order of gametes along a side does not matter
# for the result), boxes are checked against what their own headers would give.
# Returns the number of wrong slots.
func check() -> int:
	marks = {}
	var wrong = 0
	for side in ["t", "s"]:
		var n = n_cols if side == "t" else n_rows
		var want = []
		for i in n:
			want.append(expected["%s%d" % [side, i]])
		for i in n:
			var k = "%s%d" % [side, i]
			if given.has(k):
				continue
			var v = values.get(k, "")
			var idx = want.find(v)
			if idx >= 0:
				want.remove(idx)
				marks[k] = true
			else:
				marks[k] = false
				wrong += 1
	for r in n_rows:
		for c in n_cols:
			var k = "c%d_%d" % [r, c]
			if given.has(k):
				continue
			var right = _cell_expected(r, c)
			var ok = values.get(k, "") == right
			marks[k] = ok
			if not ok:
				wrong += 1
	update()
	return wrong


# The correct box content given the headers the learner actually placed (so a square with
# its gametes in a different order is still marked fairly).
var combine_owner = null
var combine_method = ""


func _cell_expected(r: int, c: int) -> String:
	var t = values.get("t%d" % c, "")
	var s = values.get("s%d" % r, "")
	if combine_owner != null and t != "" and s != "" and (marks.get("t%d" % c, true) and marks.get("s%d" % r, true)):
		return combine_owner.call(combine_method, t, s)
	return expected["c%d_%d" % [r, c]]


func reveal() -> void:
	for k in expected:
		values[k] = expected[k]
	marks = {}
	selected = ""
	update()


# --- drawing and input -------------------------------------------------------------

func cell_size() -> float:
	return (min(rect_size.x, rect_size.y) - band - header) / max(n_cols, 1)


func _rect_of(k: String) -> Rect2:
	var cs = cell_size()
	var o = Vector2(band + header, band + header)
	if k.begins_with("t"):
		var c = int(k.substr(1))
		return Rect2(Vector2(o.x + c * cs, band), Vector2(cs, header)).grow(-3)
	if k.begins_with("s"):
		var r = int(k.substr(1))
		return Rect2(Vector2(band, o.y + r * cs), Vector2(header, cs)).grow(-3)
	var parts = k.substr(1).split("_")
	return Rect2(o + Vector2(int(parts[1]) * cs, int(parts[0]) * cs), Vector2(cs, cs)).grow(-3)


func _all_slots() -> Array:
	return expected.keys()


func _gui_input(event: InputEvent) -> void:
	var pos = null
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		pos = event.position
	if pos == null:
		return
	for k in _all_slots():
		if _rect_of(k).has_point(pos) and not given.has(k):
			_select(k)
			accept_event()
			return


func _draw() -> void:
	var f_small = UI.font(14, "SemiBold")
	var cs = cell_size()
	var o = Vector2(band + header, band + header)
	draw_string(f_small, Vector2(o.x + n_cols * cs * 0.5 - 60, 18), "Parent 1 gametes", UI.P1)
	draw_set_transform(Vector2(18, o.y + n_rows * cs * 0.5 + 60), -PI / 2, Vector2.ONE)
	draw_string(f_small, Vector2.ZERO, "Parent 2 gametes", UI.P2)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var big = UI.font(int(clamp(cs * 0.3, 18, 34)), "SemiBold")
	var hfont = UI.font(int(clamp(header * 0.42, 18, 26)), "SemiBold")
	for k in _all_slots():
		var rect = _rect_of(k)
		var is_top = k.begins_with("t")
		var is_side = k.begins_with("s")
		var base = UI.P1 if is_top else (UI.P2 if is_side else UI.IVORY)
		var bg = UI.SURFACE_2
		if is_top or is_side:
			bg = Color(base.r, base.g, base.b, 0.16)
		if given.has(k):
			bg = bg.darkened(0.25)
		var border = UI.LINE
		var bw = 1.0
		if marks.has(k):
			border = UI.GREEN if marks[k] else UI.DANGER
			bw = 2.5
		if k == selected:
			border = UI.AMBER
			bw = 3.0
		draw_rect(rect, bg)
		draw_rect(rect, border, false, bw)
		var v = values.get(k, "")
		if v == "":
			if k == selected:
				draw_string(hfont, rect.position + rect.size * 0.5 + Vector2(-5, 8), "?", UI.AMBER)
			continue
		var fnt = hfont if (is_top or is_side) else big
		var col = base if (is_top or is_side) else UI.IVORY
		if given.has(k) and not (is_top or is_side):
			col = UI.MUTED
		var w = fnt.get_string_size(v).x
		draw_string(fnt, rect.position + Vector2((rect.size.x - w) * 0.5, rect.size.y * 0.5 + fnt.get_ascent() * 0.38), v, col)
