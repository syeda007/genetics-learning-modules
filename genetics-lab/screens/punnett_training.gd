# Punnett square training: short modules from setting up a square to solving a whole one,
# plus a sandbox. Problems and answers come from core/training/punnett_problems.gd.
# params: module (0-based, 6 = sandbox), problem, fill (bool: enter the right answers, for
#         screenshots)
extends "res://screens/screen_base.gd"

const Problems = preload("res://core/training/punnett_problems.gd")
const EditablePunnett = preload("res://ui/editable_punnett.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const Cross = preload("res://core/genetics/cross.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")

const SANDBOX = 6

var module = 0
var problem_i = 0
var prob = {}
var nav = []
var content: VBoxContainer
var grid_area: Control
var side: VBoxContainer
var ep
var palette_box: HBoxContainer
var feedback: RichTextLabel
var stage = "fill"        # fill -> question -> done
var q_holder: VBoxContainer
var actions_row: HBoxContainer
var sb_trait = "stem_length"
var sb_p1 = "Tt"
var sb_p2 = "Tt"


func build() -> void:
	add_bg()
	add_top_bar("Punnett square training")
	var nv = UI.vbox(4)
	nv.rect_position = Vector2(12, 68)
	nv.rect_size = Vector2(220, 522)
	ui_root.add_child(nv)
	for m in Problems.module_count() + 1:
		var t = "Sandbox" if m == SANDBOX else Problems.MODULES[m].title
		var b = UI.button("%s  %s" % ["+" if m == SANDBOX else str(m + 1), t], self, "_open_module", [m], "chip", Vector2(220, 56))
		b.align = Button.ALIGN_LEFT
		b.add_font_override("font", UI.font(15, "Medium"))
		b.clip_text = true
		nv.add_child(b)
		nav.append(b)
	var note = UI.label("Problems written for this lab. The training structure follows ASU where it could be verified.", 12, UI.DIM, "Italic", true)
	note.rect_min_size = Vector2(220, 0)
	nv.add_child(note)

	var p = UI.panel(18, 12)
	p.rect_position = Vector2(244, 68)
	p.rect_size = Vector2(768, 522)
	ui_root.add_child(p)
	content = UI.vbox(6)
	p.add_child(content)
	_open_module(int(params.get("module", 0)), int(params.get("problem", 0)))
	if params.get("fill", false):
		_auto_fill()


func _open_module(m: int, i: int = 0) -> void:
	module = m
	problem_i = i
	for k in nav.size():
		nav[k].pressed = k == m
	if m == SANDBOX:
		_build_sandbox()
	else:
		_load_problem()


func _clear() -> void:
	for ch in content.get_children():
		ch.queue_free()
	ep = null


# --- problem layout ----------------------------------------------------------------

func _load_problem() -> void:
	_clear()
	prob = Problems.make(module, problem_i)
	var mod = Problems.MODULES[module]
	stage = "fill"
	content.add_child(UI.label("MODULE %d  ·  PROBLEM %d OF %d" % [module + 1, problem_i + 1, Problems.problem_count(module)], 13, UI.TEAL, "SemiBold"))
	content.add_child(UI.label(mod.title, 24, UI.IVORY, "SemiBold"))
	var intro = UI.label(mod.intro, 15, UI.MUTED, "Regular", true)
	intro.rect_min_size = Vector2(730, 0)
	content.add_child(intro)
	var row = UI.hbox(16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	grid_area = Control.new()
	grid_area.rect_min_size = Vector2(336, 336)
	grid_area.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(grid_area)
	side = UI.vbox(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	side.add_child(_parents_line())

	match prob.task:
		"headers":
			_make_ep(false, false, true)
			_task_text("Tap each coloured header box and choose the gamete that goes there.")
		"cells":
			_make_ep(true, false)
			_task_text("Tap each box and choose its genotype.")
		"whole":
			_make_ep(false, false)
			_task_text("First place the gametes, then fill every box.")
		"dihybrid":
			_make_ep(false, false, true)
			_task_text("Place the 4 gametes of each parent (each one carries one seed-shape allele and one seed-colour allele).")
		"question":
			_make_filled_grid()
	q_holder = UI.vbox(6)
	side.add_child(q_holder)
	palette_box = null
	actions_row = null
	if ep != null:
		palette_box = UI.hbox(8)
		side.add_child(palette_box)
		_update_palette()
		actions_row = UI.hbox(8)
		var chk = UI.button("Check my square", self, "_on_check", [], "primary", Vector2(0, 52))
		chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions_row.add_child(chk)
		actions_row.add_child(UI.button("Clear box", ep, "clear_selected", [], "secondary", Vector2(116, 52)))
		side.add_child(actions_row)
	feedback = UI.rich("", 16)
	feedback.rect_min_size = Vector2(350, 0)
	side.add_child(feedback)
	content.add_child(_nav_row())
	if prob.task in ["question", "parents"]:
		_show_question()


func _parents_line() -> Control:
	var res = prob.result
	if prob.task == "parents" and stage != "done":
		return UI.rich("Parent 1: [color=%s][b]?[/b][/color]   ×   Parent 2: [color=%s][b]?[/b][/color]" % [UI.color_hex(UI.P1), UI.color_hex(UI.P2)], 16)
	return UI.rich("Parent 1: [color=%s][b]%s[/b][/color] (%s)   ×   Parent 2: [color=%s][b]%s[/b][/color] (%s)" % [
		UI.color_hex(UI.P1), res.parent1.genotype, res.parent1.phenotype.to_lower(),
		UI.color_hex(UI.P2), res.parent2.genotype, res.parent2.phenotype.to_lower()], 16)


func _task_text(t: String) -> void:
	var l = UI.label(t, 15, UI.IVORY, "Regular", true)
	l.rect_min_size = Vector2(350, 0)
	side.add_child(l)


func _make_ep(show_headers: bool, show_cells: bool, skip_cells: bool = false) -> void:
	ep = EditablePunnett.new()
	ep.rect_size = Vector2(336, 336)
	ep.mouse_filter = Control.MOUSE_FILTER_STOP
	ep.combine_owner = self
	ep.combine_method = "_combine"
	grid_area.add_child(ep)
	ep.setup(prob.result, show_headers, show_cells, skip_cells)
	ep.connect("slot_selected", self, "_on_slot_selected")


func _make_filled_grid() -> void:
	for ch in grid_area.get_children():
		ch.queue_free()
	var g = PunnettGrid.new()
	g.rect_size = Vector2(336, 336)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_area.add_child(g)
	g.setup(prob.result)
	g.fill_all()


func _combine(t: String, s: String) -> String:
	var out = ""
	var genes = prob.genes
	for i in genes.size():
		if i >= t.length() or i >= s.length():
			return ""
		out += genes[i].normalize(t[i], s[i])
	return out


func _on_slot_selected(_k) -> void:
	_update_palette()


func _update_palette() -> void:
	if palette_box == null or ep == null:
		return
	for ch in palette_box.get_children():
		ch.queue_free()
	var kind = ep.selected_kind()
	var opts = []
	if kind == "header":
		opts = prob.header_palette
	elif kind == "cell":
		opts = prob.cell_palette
	if opts.empty():
		palette_box.add_child(UI.label("Tap an empty box in the square." if not ep.all_entered() else "All filled in. Tap Check.", 15, UI.MUTED))
		return
	for o in opts:
		var b = UI.button(o, self, "_on_palette", [o], "secondary", Vector2(72, 56))
		b.add_font_override("font", UI.font(22, "SemiBold"))
		palette_box.add_child(b)


func _on_palette(v: String) -> void:
	ep.enter(v)
	_update_palette()


func _on_check() -> void:
	if not ep.all_entered():
		feedback.bbcode_text = "[color=%s]Fill every box first.[/color]" % UI.color_hex(UI.AMBER)
		return
	var wrong = ep.check()
	if wrong > 0:
		Sound.play("wrong")
		feedback.bbcode_text = "[color=%s]%d box(es) need another look[/color] (outlined in red). Tip: %s" % [
			UI.color_hex(UI.DANGER), wrong, _tip()]
		return
	Sound.play("correct")
	if prob.task in ["dihybrid", "headers"]:
		ep.reveal()
	if prob.has("question") and prob.task in ["whole", "dihybrid"]:
		feedback.bbcode_text = "[color=%s]Square correct![/color] Now answer the question." % UI.color_hex(UI.GREEN)
		_show_question()
	else:
		_finish("[color=%s]Correct![/color] Every box is right." % UI.color_hex(UI.GREEN))


func _tip() -> String:
	if prob.task == "headers" or prob.task == "dihybrid":
		return "a parent's gametes are the allele combinations it can pass on; %s makes %s." % [
			prob.p1, PoolStringArray(_unique(prob.result.top_gametes)).join(" and ")]
	return "take the top letter(s) and the side letter(s) and write the dominant allele first."


func _unique(a: Array) -> Array:
	var out = []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out


# --- multiple-choice part ------------------------------------------------------------

func _show_question() -> void:
	var q = prob.question
	stage = "question"
	for ch in q_holder.get_children():
		ch.queue_free()
	if palette_box:
		palette_box.visible = false
	if actions_row:
		actions_row.visible = false
	var ql = UI.label(q.q, 17, UI.IVORY, "SemiBold", true)
	ql.rect_min_size = Vector2(350, 0)
	q_holder.add_child(ql)
	var g = GridContainer.new()
	g.columns = 2
	g.add_constant_override("hseparation", 8)
	g.add_constant_override("vseparation", 8)
	q_holder.add_child(g)
	for i in q.choices.size():
		var b = UI.button(q.choices[i], self, "_on_answer", [i], "secondary", Vector2(172, 52))
		b.add_font_override("font", UI.font(18, "SemiBold"))
		g.add_child(b)


func _on_answer(i: int) -> void:
	if stage != "question":
		return
	var q = prob.question
	var g = null
	for ch in q_holder.get_children():
		if ch is GridContainer and not ch.is_queued_for_deletion():
			g = ch
	for k in g.get_child_count():
		var b = g.get_child(k)
		b.disabled = true
		if k == q.answer:
			b.add_stylebox_override("disabled", UI.box(UI.FOREST, 12, UI.GREEN, 2, 12, 8))
		elif k == i:
			b.add_stylebox_override("disabled", UI.box(Color(UI.DANGER.r, UI.DANGER.g, UI.DANGER.b, 0.25), 12, UI.DANGER, 2, 12, 8))
	if prob.task == "parents":
		_make_filled_grid()
		stage = "done"
		var old_line = side.get_child(0)
		var line = _parents_line()
		side.add_child(line)
		side.move_child(line, 0)
		old_line.queue_free()
	if i == q.answer:
		Sound.play("correct")
		_finish("[color=%s]Correct![/color] %s" % [UI.color_hex(UI.GREEN), q.explain])
	else:
		Sound.play("wrong")
		_finish("[color=%s]Not quite.[/color] %s" % [UI.color_hex(UI.DANGER), q.explain])


func _finish(text: String) -> void:
	stage = "done"
	feedback.bbcode_text = text


func _nav_row() -> HBoxContainer:
	var h = UI.hbox(8)
	if module != SANDBOX:
		var prev = UI.button("‹ Previous", self, "_step", [-1], "secondary", Vector2(130, 52))
		prev.disabled = problem_i == 0 and module == 0
		h.add_child(prev)
	if ep != null:
		h.add_child(UI.button("Show answer", self, "_show_answer", [], "ghost", Vector2(140, 52)))
	h.add_child(UI.spacer())
	if module != SANDBOX:
		var last = problem_i == Problems.problem_count(module) - 1
		var nxt = UI.button("Next module ›" if last else "Next problem ›", self, "_step", [1], "primary", Vector2(170, 52))
		nxt.disabled = last and module == Problems.module_count() - 1
		h.add_child(nxt)
	return h


func _step(d: int) -> void:
	var i = problem_i + d
	var m = module
	if i < 0:
		m -= 1
		if m < 0:
			return
		i = Problems.problem_count(m) - 1
	elif i >= Problems.problem_count(m):
		m += 1
		i = 0
		if m >= Problems.module_count():
			m = SANDBOX
	_open_module(m, i)


func _show_answer() -> void:
	if ep == null:
		return
	ep.reveal()
	feedback.bbcode_text = "Here is the completed square. Compare it with yours, then try the next problem."
	if prob.has("question") and stage == "fill" and prob.task in ["whole", "dihybrid"]:
		_show_question()


# Screenshot helper: enter all correct answers.
func _auto_fill() -> void:
	if ep == null:
		return
	for k in ep.slots_to_fill():
		ep.values[k] = ep.expected[k]
	ep.update()
	_update_palette()


# --- sandbox -------------------------------------------------------------------------

func _build_sandbox() -> void:
	_clear()
	content.add_child(UI.label("Sandbox · make your own cross", 22, UI.IVORY, "SemiBold"))
	var tr = UI.hbox(6)
	for t in Pea.ORDER:
		var nm = {"flower_position": "Flower pos.", "flower_colour": "Flower col."}.get(t, Pea.gene(t).name)
		var b = UI.button(nm, self, "_sb_trait", [t], "chip", Vector2(0, 44))
		b.add_font_override("font", UI.font(13, "SemiBold"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed = t == sb_trait
		tr.add_child(b)
	content.add_child(tr)
	var g = Pea.gene(sb_trait)
	for which in [1, 2]:
		var h = UI.hbox(8)
		h.add_child(UI.label("Parent %d" % which, 16, UI.P1 if which == 1 else UI.P2, "SemiBold"))
		for geno in g.genotype_order():
			var b = UI.button("%s  %s" % [geno, g.phenotype_of(geno).to_lower()], self, "_sb_parent", [which, geno], "chip", Vector2(150, 44))
			b.add_font_override("font", UI.font(15, "SemiBold"))
			b.pressed = (sb_p1 if which == 1 else sb_p2) == geno
			h.add_child(b)
		content.add_child(h)
	var res = Cross.cross([g], sb_p1, sb_p2)
	prob = {"task": "whole", "genes": [g], "result": res, "p1": res.parent1.genotype, "p2": res.parent2.genotype,
		"header_palette": g.alleles.duplicate(), "cell_palette": g.genotype_order()}
	stage = "fill"
	var row = UI.hbox(16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	grid_area = Control.new()
	grid_area.rect_min_size = Vector2(290, 290)
	row.add_child(grid_area)
	side = UI.vbox(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	ep = EditablePunnett.new()
	ep.rect_size = Vector2(290, 290)
	ep.mouse_filter = Control.MOUSE_FILTER_STOP
	ep.combine_owner = self
	ep.combine_method = "_combine"
	grid_area.add_child(ep)
	ep.setup(res, false, false)
	ep.connect("slot_selected", self, "_on_slot_selected")
	_task_text("Fill in the whole square, then tap Check. When it is right, the ratios appear.")
	q_holder = UI.vbox(6)
	side.add_child(q_holder)
	palette_box = UI.hbox(8)
	side.add_child(palette_box)
	_update_palette()
	var actions = UI.hbox(8)
	var chk = UI.button("Check my square", self, "_on_sb_check", [], "primary", Vector2(0, 52))
	chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(chk)
	actions.add_child(UI.button("Clear box", ep, "clear_selected", [], "secondary", Vector2(116, 52)))
	side.add_child(actions)
	feedback = UI.rich("", 16)
	feedback.rect_min_size = Vector2(400, 0)
	side.add_child(feedback)


func _sb_trait(t: String) -> void:
	sb_trait = t
	var g = Pea.gene(t)
	sb_p1 = g.alleles[0] + g.alleles[1]
	sb_p2 = sb_p1
	_build_sandbox()


func _sb_parent(which: int, geno: String) -> void:
	if which == 1:
		sb_p1 = geno
	else:
		sb_p2 = geno
	_build_sandbox()


func _on_sb_check() -> void:
	if not ep.all_entered():
		feedback.bbcode_text = "[color=%s]Fill every box first.[/color]" % UI.color_hex(UI.AMBER)
		return
	var wrong = ep.check()
	if wrong > 0:
		Sound.play("wrong")
		feedback.bbcode_text = "[color=%s]%d box(es) need another look.[/color]" % [UI.color_hex(UI.DANGER), wrong]
		return
	Sound.play("correct")
	var res = prob.result
	var lines = "[color=%s]Correct![/color]\nGenotypes: " % UI.color_hex(UI.GREEN)
	var parts = []
	for gt in res.genotypes:
		parts.append("%s %s (%s)" % [gt.fraction, gt.key, UI.pct(gt.percent)])
	lines += PoolStringArray(parts).join(", ") + "\nPhenotypes: "
	parts = []
	for ph in res.phenotypes:
		parts.append("%s %s (%s)" % [ph.fraction, ph.key.to_lower(), UI.pct(ph.percent)])
	lines += PoolStringArray(parts).join(", ")
	lines += "\nRatios: genotype [b]%s[/b], phenotype [b]%s[/b]" % [res.genotypic_ratio, res.phenotypic_ratio]
	feedback.bbcode_text = lines
