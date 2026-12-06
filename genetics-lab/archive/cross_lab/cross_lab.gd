# Cross laboratory: a guided monohybrid / dihybrid experiment.
#   0 Experiment -> 1 Parents -> 2 Gametes -> 3 Punnett square -> 4 Results -> 5 Offspring
# All numbers come from core/genetics/cross.gd (tested headless); this file only presents them.
extends "res://screens/screen_base.gd"

const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const GameteView = preload("res://ui/gamete_view.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")

const STEPS = ["Experiment", "Parents", "Gametes", "Punnett square", "Results", "Offspring"]
const SEED_TRAITS = ["seed_shape", "seed_colour"]

const PRESETS = [
	{"title": "Mendel's first cross", "traits": ["stem_length"], "p1": "TT", "p2": "tt",
		"desc": "Pure-breeding tall × pure-breeding dwarf. What do the F1 offspring look like?"},
	{"title": "Cross the F1 hybrids", "traits": ["stem_length"], "p1": "Tt", "p2": "Tt",
		"desc": "Two F1 hybrids crossed together. Why does dwarf come back in the F2?"},
	{"title": "Seed shape: Rr × Rr", "traits": ["seed_shape"], "p1": "Rr", "p2": "Rr",
		"desc": "Two round hybrids. See where the 1 : 2 : 1 and 3 : 1 ratios come from."},
	{"title": "Test cross", "traits": ["flower_colour"], "p1": "Pp", "p2": "pp",
		"desc": "Purple × white. A test cross reveals whether purple is hiding a white allele."},
	{"title": "Dihybrid cross: RrYy × RrYy", "traits": ["seed_shape", "seed_colour"], "p1": "RrYy", "p2": "RrYy",
		"desc": "Seed shape and seed colour together. Discover Mendel's 9 : 3 : 3 : 1."},
]

var traits = []
var p1 = {}
var p2 = {}
var step = 0
var max_step = 0
var result = {}
var genes = []

var rig
var lab
var parents_root: Spatial
var offspring_root: Spatial
var content: Control
var stepper: HBoxContainer
var btn_prev: Button
var btn_next: Button
var bottom_text: Label
var _overlay: Control

# step-specific
var punnett
var punnett_info: RichTextLabel
var punnett_count: Label
var custom_sel = []
var custom_buttons = {}
var custom_status: Label
var parent_rows = {}
var sample_n = 16
var sample_seed = 1
var sim = {}
var off_info: RichTextLabel
var off_panel_box: VBoxContainer


func build() -> void:
	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": []})
	parents_root = Spatial.new()
	world.add_child(parents_root)
	offspring_root = Spatial.new()
	world.add_child(offspring_root)
	rig = add_orbit_camera()
	rig.min_distance = 0.3
	rig.max_distance = 4.0
	rig.connect("tapped", self, "_on_tap")

	add_top_bar("Cross laboratory")
	_build_stepper()
	content = Control.new()
	content.rect_position = Vector2(0, 112)
	content.rect_size = Vector2(1024, 488)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(content)
	_build_bottom_bar()

	if params.has("preset"):
		_apply_preset(PRESETS[int(params.preset)])
		_show_step(int(params.get("step", 1)))
		if params.has("fill"):
			punnett.fill_all()
			_update_punnett_ui()
			if params.has("select"):
				punnett.select(int(params.select[0]), int(params.select[1]))
				_on_cell_selected(int(params.select[0]), int(params.select[1]))
	else:
		_show_step(0)


# --- frame: stepper + bottom bar ---------------------------------------------------

func _build_stepper() -> void:
	stepper = UI.hbox(6)
	stepper.rect_position = Vector2(12, 66)
	stepper.rect_size = Vector2(1000, 40)
	ui_root.add_child(stepper)
	for i in STEPS.size():
		var b = UI.button("%d  %s" % [i + 1, STEPS[i]], self, "_on_stepper", [i], "chip", Vector2(0, 40))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_font_override("font", UI.font(15, "Medium"))
		stepper.add_child(b)


func _update_stepper() -> void:
	for i in stepper.get_child_count():
		var b = stepper.get_child(i)
		b.pressed = (i == step)
		b.disabled = i > max_step


func _on_stepper(i: int) -> void:
	if i <= max_step:
		_show_step(i)
	_update_stepper()


func _build_bottom_bar() -> void:
	btn_prev = UI.button("‹  Previous", self, "_on_prev", [], "secondary", Vector2(170, 58))
	btn_prev.rect_position = Vector2(12, 530)
	ui_root.add_child(btn_prev)
	btn_next = UI.button("Next ›", self, "_on_next", [], "primary", Vector2(260, 58))
	btn_next.rect_position = Vector2(752, 530)
	ui_root.add_child(btn_next)
	bottom_text = UI.label("", 16, UI.MUTED, "Regular", true)
	bottom_text.rect_position = Vector2(196, 528)
	bottom_text.rect_size = Vector2(542, 62)
	bottom_text.valign = Label.VALIGN_CENTER
	bottom_text.align = Label.ALIGN_CENTER
	ui_root.add_child(bottom_text)


func _on_prev() -> void:
	if step > 0:
		_show_step(step - 1)


func _on_next() -> void:
	if step == 0:
		_start_custom_parents()
	elif step < 5:
		_show_step(step + 1)
	else:
		max_step = 0
		_show_step(0)


func _set_bottom(prev_visible: bool, next_text: String, next_enabled: bool, text: String) -> void:
	btn_prev.visible = prev_visible
	btn_next.visible = next_text != ""
	btn_next.text = next_text
	btn_next.disabled = not next_enabled
	bottom_text.text = text


# --- state ---------------------------------------------------------------------------

func _apply_preset(preset: Dictionary) -> void:
	traits = preset.traits.duplicate()
	genes = Pea.genes(traits)
	p1 = _split(preset.p1)
	p2 = _split(preset.p2)
	_recompute()


func _split(geno: String) -> Dictionary:
	var d = {}
	for i in traits.size():
		d[traits[i]] = geno.substr(i * 2, 2)
	return d


func _recompute() -> void:
	result = Cross.cross(genes, p1, p2)
	assert(result.ok, str(result.get("error", "")))
	max_step = min(max_step, 1)


func _geno(p: Dictionary) -> String:
	var s = ""
	for t in traits:
		s += p[t]
	return s


func _pheno_text(p: Dictionary) -> String:
	var out = PoolStringArray()
	for g in genes:
		out.append(g.phenotype_of(p[g.key]))
	return out.join(", ")


func _c(text: String, col: Color) -> String:
	return "[color=%s]%s[/color]" % [UI.color_hex(col), text]


func _show_step(i: int) -> void:
	step = i
	max_step = max(max_step, i)
	for ch in content.get_children():
		ch.queue_free()
	parents_root.visible = (i == 1)
	offspring_root.visible = (i == 5)
	match i:
		0:
			_build_choose()
		1:
			_build_parents()
		2:
			_build_gametes()
		3:
			_build_punnett()
		4:
			_build_results()
		5:
			_build_offspring()
	_update_stepper()


# --- step 0: choose an experiment ---------------------------------------------------------

func _build_choose() -> void:
	set_title("Cross laboratory: choose an experiment")
	var head = UI.label("Choose an experiment", 24, UI.IVORY, "SemiBold")
	head.rect_position = Vector2(24, 0)
	content.add_child(head)
	var sub = UI.label("Start with one of Mendel's classic crosses, or build your own.", 16, UI.MUTED)
	sub.rect_position = Vector2(24, 34)
	content.add_child(sub)
	for i in PRESETS.size() + 1:
		var col = i % 2
		var row = i / 2
		var card = _preset_card(PRESETS[i] if i < PRESETS.size() else {}, i)
		card.rect_position = Vector2(24 + col * 494, 66 + row * 116)
		content.add_child(card)
	_set_bottom(false, "", false, "")


func _preset_card(preset: Dictionary, idx: int) -> Button:
	var custom = preset.empty()
	var b = UI.button("", self, "_on_preset", [idx], "secondary", Vector2(482, 106))
	b.rect_size = Vector2(482, 106)
	var h = UI.hbox(12)
	h.set_anchors_preset(Control.PRESET_WIDE)
	h.margin_left = 16
	h.margin_right = -14
	h.margin_top = 10
	h.margin_bottom = -10
	b.add_child(h)
	var v = UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	if custom:
		v.add_child(UI.label("Build your own cross", 19, UI.GREEN, "SemiBold"))
		var d = UI.label("Choose one character (monohybrid) or two (dihybrid) and set each parent's genotype.", 15, UI.MUTED, "Regular", true)
		d.rect_min_size = Vector2(380, 0)
		v.add_child(d)
		return b
	var top = UI.hbox(10)
	top.add_child(UI.label(preset.title, 19, UI.IVORY, "SemiBold"))
	v.add_child(top)
	var g = UI.rich(_c(preset.p1, UI.P1) + "  ×  " + _c(preset.p2, UI.P2), 18)
	g.rect_min_size = Vector2(200, 0)
	v.add_child(g)
	var d2 = UI.label(preset.desc, 15, UI.MUTED, "Regular", true)
	d2.rect_min_size = Vector2(360, 0)
	v.add_child(d2)
	var icons = UI.vbox(4)
	icons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for t in preset.traits:
		var pg = Pea.gene(t)
		icons.add_child(TraitIcon.new().setup(t, pg.phenotype_order[0], 36))
	h.add_child(icons)
	return b


func _on_preset(idx: int) -> void:
	if idx < PRESETS.size():
		max_step = 0
		_apply_preset(PRESETS[idx])
		_show_step(1)
	else:
		_build_custom()


func _build_custom() -> void:
	for ch in content.get_children():
		ch.queue_free()
	set_title("Cross laboratory: build your own")
	var head = UI.label("Build your own cross", 24, UI.IVORY, "SemiBold")
	head.rect_position = Vector2(24, 0)
	content.add_child(head)
	var sub = UI.label("Tap ONE character for a monohybrid cross, or TWO for a dihybrid cross.", 16, UI.MUTED)
	sub.rect_position = Vector2(24, 34)
	content.add_child(sub)
	custom_sel = []
	custom_buttons = {}
	var i = 0
	for key in Pea.ORDER:
		var g = Pea.gene(key)
		var b = UI.button("", self, "_on_custom_toggle", [key], "chip", Vector2(232, 72))
		b.rect_position = Vector2(24 + (i % 4) * 246, 72 + (i / 4) * 86)
		b.rect_size = Vector2(232, 72)
		var h = UI.hbox(10)
		h.set_anchors_preset(Control.PRESET_WIDE)
		h.margin_left = 12
		b.add_child(h)
		var ic = TraitIcon.new().setup(key, g.phenotype_order[0], 44)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var v = UI.vbox(0)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(UI.label(g.name, 18, UI.IVORY, "SemiBold"))
		v.add_child(UI.label("%s / %s" % [g.phenotype_order[0], g.phenotype_order[1]], 14, UI.MUTED))
		h.add_child(v)
		content.add_child(b)
		custom_buttons[key] = b
		i += 1
	custom_status = UI.label("", 18, UI.AMBER, "Medium")
	custom_status.rect_position = Vector2(24, 262)
	content.add_child(custom_status)
	_update_custom()


func _on_custom_toggle(key: String) -> void:
	if custom_sel.has(key):
		custom_sel.erase(key)
	else:
		custom_sel.append(key)
		if custom_sel.size() > 2:
			custom_sel.pop_front()
	_update_custom()


func _update_custom() -> void:
	for k in custom_buttons:
		custom_buttons[k].pressed = custom_sel.has(k)
	var names = PoolStringArray()
	for k in custom_sel:
		names.append(Pea.gene(k).name)
	if custom_sel.empty():
		custom_status.text = "Nothing selected yet."
	elif custom_sel.size() == 1:
		custom_status.text = "Monohybrid cross: %s" % names[0]
	else:
		custom_status.text = "Dihybrid cross: %s + %s" % [names[0], names[1]]
	_set_bottom(true, "Next: choose parents ›", not custom_sel.empty(), "You will set each parent's genotype on the next screen.")


func _start_custom_parents() -> void:
	if custom_sel.empty():
		return
	traits = custom_sel.duplicate()
	genes = Pea.genes(traits)
	p1 = {}
	p2 = {}
	for g in genes:
		p1[g.key] = g.alleles[0] + g.alleles[1]
		p2[g.key] = g.alleles[0] + g.alleles[1]
	max_step = 0
	_recompute()
	_show_step(1)


# --- step 1: parents ---------------------------------------------------------------------

func _build_parents() -> void:
	set_title("Step 1 · Meet the parents")
	_build_parent_plants()
	rig.auto_rotate = 0.0
	var tall = false
	for p in [p1, p2]:
		if not p.has("stem_length") or Pea.gene("stem_length").phenotype_of(p.stem_length) == "Tall":
			tall = true
	rig.frame(Vector3(0, 0.55 if tall else 0.2, 0), 2.9 if tall else 1.6, 0.0, -0.14)
	parent_rows = {}
	_parent_panel(1, Vector2(12, 0))
	_parent_panel(2, Vector2(732, 0))
	var how = UI.button("How is a cross made?", self, "_show_cross_howto", [], "secondary", Vector2(250, 52))
	how.rect_position = Vector2(387, 0)
	content.add_child(how)
	_update_parents_bottom()


func _update_parents_bottom() -> void:
	_set_bottom(true, "Next: make gametes ›", true,
		"Change a genotype with the buttons. The plant shows the phenotype it produces.")


func _parent_pheno(p: Dictionary) -> Dictionary:
	var ph = {}
	for g in genes:
		ph[g.key] = g.phenotype_of(p[g.key])
	return ph


func _build_parent_plants() -> void:
	for ch in parents_root.get_children():
		ch.queue_free()
	var xs = [-0.6, 0.6]
	var ps = [p1, p2]
	for i in 2:
		var ped = Spatial.new()
		parents_root.add_child(ped)
		lab.add_pedestal(Vector3(xs[i], 0, 0), 0.3, ped)
		var plant = PeaPlant.new()
		parents_root.add_child(plant)
		plant.translation = Vector3(xs[i], 0, 0)
		plant.build(_parent_pheno(ps[i]), [], 1, 11 + i * 5, true, false)


func _parent_panel(which: int, pos: Vector2) -> void:
	var p = p1 if which == 1 else p2
	var col = UI.P1 if which == 1 else UI.P2
	var panel = UI.panel(14, 12)
	panel.rect_position = pos
	panel.rect_size = Vector2(280, 410)
	content.add_child(panel)
	var v = UI.vbox(6)
	panel.add_child(v)
	v.add_child(UI.label("Parent %d" % which, 22, col, "SemiBold"))
	var role = "Seed parent (receives pollen). Gametes go along the TOP." if which == 1 else "Pollen parent (gives pollen). Gametes go down the LEFT side."
	var rl = UI.label(role, 14, UI.MUTED, "Regular", true)
	rl.rect_min_size = Vector2(250, 0)
	v.add_child(rl)
	var rows = []
	for g in genes:
		var line = UI.hbox(8)
		var ic = TraitIcon.new().setup(g.key, g.phenotype_of(p[g.key]), 38)
		line.add_child(ic)
		var tv = UI.vbox(0)
		tv.add_child(UI.label(g.name, 14, UI.MUTED))
		var ph = UI.label(g.phenotype_of(p[g.key]), 18, UI.IVORY, "SemiBold")
		tv.add_child(ph)
		line.add_child(tv)
		v.add_child(line)
		var chips = UI.hbox(6)
		var cl = []
		for geno in g.genotype_order():
			var c = UI.button(geno, self, "_on_parent_chip", [which, g.key, geno], "chip", Vector2(76, 50))
			c.pressed = geno == p[g.key]
			chips.add_child(c)
			cl.append(c)
		v.add_child(chips)
		rows.append({"key": g.key, "icon": ic, "pheno": ph, "chips": cl})
	var sep = Control.new()
	sep.rect_min_size = Vector2(0, 4)
	v.add_child(sep)
	var gl = UI.label("", 26, col, "SemiBold")
	v.add_child(gl)
	var zl = UI.label("", 14, UI.MUTED, "Regular", true)
	zl.rect_min_size = Vector2(250, 0)
	v.add_child(zl)
	parent_rows[which] = {"rows": rows, "geno": gl, "zyg": zl}
	_refresh_parent_panel(which)


func _refresh_parent_panel(which: int) -> void:
	var p = p1 if which == 1 else p2
	var pr = parent_rows[which]
	for row in pr.rows:
		var g = Pea.gene(row.key)
		var ph = g.phenotype_of(p[row.key])
		row.pheno.text = ph
		row.icon.set_trait(row.key, ph)
		for c in row.chips:
			c.pressed = c.text == p[row.key]
	pr.geno.text = "Genotype: " + _geno(p)
	var z = PoolStringArray()
	for g in genes:
		z.append("%s is %s" % [p[g.key], g.zygosity(p[g.key])])
	var note = ""
	for t in traits:
		if SEED_TRAITS.has(t):
			note = "\nSeed traits show in the seeds, not on the plant."
			break
	pr.zyg.text = z.join(", ") + note


func _on_parent_chip(which: int, key: String, geno: String) -> void:
	if which == 1:
		p1[key] = geno
	else:
		p2[key] = geno
	_recompute()
	_refresh_parent_panel(which)
	_build_parent_plants()
	_update_stepper()


func _show_cross_howto() -> void:
	_open_overlay("How Mendel made a cross",
		"[b]1. Choose two parents[/b] that differ in the character you are studying (for example tall and dwarf).\n\n" +
		"[b]2. Emasculation.[/b] Open a young flower of the seed parent and remove its anthers (the pollen-making parts) before they release pollen. Now the flower cannot pollinate itself.\n\n" +
		"[b]3. Pollination.[/b] Collect ripe pollen from the pollen parent and brush it onto the stigma of the emasculated flower. Cover the flower with a bag so no other pollen can reach it.\n\n" +
		"[b]4. Collect the seeds.[/b] The pod that develops holds the offspring (F1 seeds). Sow them to see the plant traits.\n\n" +
		_c("Without step 2, a pea flower normally pollinates itself: the keel petals enclose the pollen and the stigma.", UI.MUTED))


# --- step 2: gametes -----------------------------------------------------------------------

func _build_gametes() -> void:
	set_title("Step 2 · Make the gametes")
	for which in [1, 2]:
		var p = p1 if which == 1 else p2
		var res_p = result.parent1 if which == 1 else result.parent2
		var col = UI.P1 if which == 1 else UI.P2
		var panel = UI.panel(16, 12)
		panel.rect_position = Vector2(12 + (which - 1) * 506, 0)
		panel.rect_size = Vector2(494, 418)
		content.add_child(panel)
		var v = UI.vbox(6)
		panel.add_child(v)
		v.add_child(UI.label("Parent %d  (%s)" % [which, _pheno_text(p)], 19, col, "SemiBold"))
		var gv = GameteView.new()
		gv.rect_min_size = Vector2(460, 270)
		var parts = []
		for t in traits:
			parts.append(p[t])
		gv.setup(parts, col)
		v.add_child(gv)
		var summ = PoolStringArray()
		for s in res_p.gamete_summary:
			summ.append("%s  %s" % [s.key, s.fraction])
		v.add_child(UI.label("Kinds of gamete:  " + summ.join("   ·   "), 17, UI.IVORY, "Medium"))
		var note = ""
		if res_p.gamete_summary.size() == 1:
			note = "Homozygous: every gamete carries the same allele%s." % ("s" if traits.size() > 1 else "")
		elif traits.size() == 1:
			note = "Heterozygous: half the gametes carry %s, half carry %s." % [p[traits[0]][0], p[traits[0]][1]]
		else:
			note = "Each gamete carries one allele of EACH gene."
		var nl = UI.label(note, 15, UI.MUTED, "Regular", true)
		nl.rect_min_size = Vector2(460, 0)
		v.add_child(nl)
	var law = "Law of segregation: the two alleles of a gene separate when gametes form, so each gamete carries only ONE of them." if traits.size() == 1 else "Law of independent assortment: the seed-shape allele a gamete gets does not affect which colour allele it gets, so all four combinations are equally likely."
	if traits.size() == 2:
		law = "Law of independent assortment: the allele a gamete gets for one gene does not affect the allele it gets for the other, so every combination is equally likely."
	_set_bottom(true, "Next: Punnett square ›", true, law)


# --- step 3: Punnett square ------------------------------------------------------------------

func _build_punnett() -> void:
	set_title("Step 3 · Fill the Punnett square")
	punnett = PunnettGrid.new()
	punnett.rect_position = Vector2(20, 0)
	punnett.rect_size = Vector2(420, 420)
	punnett.mouse_filter = Control.MOUSE_FILTER_STOP
	content.add_child(punnett)
	punnett.setup(result)
	punnett.connect("cell_selected", self, "_on_cell_selected")
	punnett.connect("cell_filled", self, "_on_cell_filled")

	var panel = UI.panel(18, 14)
	panel.rect_position = Vector2(458, 0)
	panel.rect_size = Vector2(554, 418)
	content.add_child(panel)
	var v = UI.vbox(10)
	panel.add_child(v)
	var n = result.total
	v.add_child(UI.label("How to fill it", 20, UI.GREEN, "SemiBold"))
	var how = UI.rich(
		"Each box combines the gamete at the top of its column " + _c("(Parent 1)", UI.P1) +
		" with the gamete at the start of its row " + _c("(Parent 2)", UI.P2) + ".\n" +
		"Tap a box to fill it, or use the buttons. Tap a filled box to see how it was made.", 16)
	how.rect_min_size = Vector2(516, 0)
	v.add_child(how)
	punnett_info = UI.rich("", 17)
	punnett_info.rect_min_size = Vector2(516, 150)
	v.add_child(punnett_info)
	v.add_child(UI.spacer(false))
	punnett_count = UI.label("", 16, UI.MUTED)
	v.add_child(punnett_count)
	var hb = UI.hbox(10)
	var b1 = UI.button("Fill next box", self, "_on_fill_next", [], "secondary", Vector2(0, 54))
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(b1)
	var b2 = UI.button("Fill all %d boxes" % n, self, "_on_fill_all", [], "secondary", Vector2(0, 54))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(b2)
	v.add_child(hb)
	punnett_info.bbcode_text = _c("Every box is equally likely: each one has a 1 in %d chance (%s)." % [n, UI.pct(100.0 / n)], UI.AMBER)
	_update_punnett_ui()


func _update_punnett_ui() -> void:
	if punnett == null:
		return
	punnett_count.text = "Boxes filled: %d of %d" % [punnett.filled_count(), result.total]
	var done = punnett.all_filled()
	if done:
		max_step = max(max_step, 4)
		_update_stepper()
	_set_bottom(true, "Next: count the results ›", done,
		"Fill every box to continue." if not done else "All boxes filled. Now count them.")


func _on_fill_next() -> void:
	if punnett.fill_next():
		var i = punnett.filled_count() - 1
		var r = i / punnett.n_cols
		var c = i % punnett.n_cols
		punnett.select(r, c)
		_on_cell_selected(r, c)
	_update_punnett_ui()


func _on_fill_all() -> void:
	punnett.fill_all()
	_update_punnett_ui()


func _on_cell_filled(_r, _c) -> void:
	_update_punnett_ui()


func _on_cell_selected(r: int, c: int) -> void:
	var cell = result.grid[r][c]
	var lines = "[b]Row %d, column %d[/b]\n" % [r + 1, c + 1]
	lines += "From Parent 1 (top): " + _c(cell.top_gamete, UI.P1) + "     From Parent 2 (side): " + _c(cell.side_gamete, UI.P2) + "\n"
	for i in genes.size():
		var g = genes[i]
		var part = cell.parts[i]
		var why = ""
		match g.zygosity(part):
			"homozygous dominant":
				why = "two dominant alleles"
			"heterozygous":
				why = "%s hides %s" % [g.alleles[0], g.alleles[1]]
			_:
				why = "two recessive alleles"
		lines += "%s: %s + %s → [b]%s[/b] → %s (%s)\n" % [g.name, _c(cell.top_gamete[i], UI.P1), _c(cell.side_gamete[i], UI.P2), part, cell.phenotypes[i].to_lower(), why]
	lines += _c("Chance of this box: 1/%d = %s" % [result.total, UI.pct(100.0 / result.total)], UI.AMBER)
	punnett_info.bbcode_text = lines


# --- step 4: results ------------------------------------------------------------------------

func _build_results() -> void:
	set_title("Step 4 · Count the results")
	var n = result.total
	var gp = UI.panel(16, 12)
	gp.rect_position = Vector2(12, 0)
	gp.rect_size = Vector2(430, 418)
	content.add_child(gp)
	var gv = UI.vbox(4)
	gp.add_child(gv)
	gv.add_child(UI.label("Genotypes (the alleles)", 19, UI.GREEN, "SemiBold"))
	gv.add_child(_table_row(["Genotype", "Boxes", "Fraction", "Chance"], [110, 90, 90, 80], 14, UI.MUTED))
	var small = result.genotypes.size() > 4
	for g in result.genotypes:
		gv.add_child(_table_row([g.key, "%d of %d" % [g.count, n], g.fraction, UI.pct(g.percent)], [110, 90, 90, 80], 16 if small else 19, UI.IVORY))
	gv.add_child(UI.spacer(false))
	gv.add_child(UI.label("Genotypic ratio", 15, UI.MUTED))
	var gr_lbl = PoolStringArray()
	for g in result.genotypes:
		gr_lbl.append(g.key)
	gv.add_child(UI.rich("[b]%s[/b]   %s" % [result.genotypic_ratio.replace(":", " : "), _c("(" + gr_lbl.join(" : ") + ")", UI.MUTED)], 22 if not small else 17))

	var pp = UI.panel(16, 12)
	pp.rect_position = Vector2(454, 0)
	pp.rect_size = Vector2(558, 418)
	content.add_child(pp)
	var pv = UI.vbox(6)
	pp.add_child(pv)
	pv.add_child(UI.label("Phenotypes (what you can see)", 19, UI.GREEN, "SemiBold"))
	for ph in result.phenotypes:
		var row = UI.hbox(8)
		var names = ph.key.split(", ")
		for i in genes.size():
			row.add_child(TraitIcon.new().setup(genes[i].key, names[i], 34))
		var tv = UI.vbox(0)
		tv.rect_min_size = Vector2(190, 0)
		tv.add_child(UI.label(ph.key, 17, UI.IVORY, "SemiBold"))
		tv.add_child(UI.label("%d of %d boxes · %s · %s" % [ph.count, n, ph.fraction, UI.pct(ph.percent)], 14, UI.MUTED))
		row.add_child(tv)
		row.add_child(_bar(ph.percent / 100.0, UI.GREEN, 170 if genes.size() == 1 else 130))
		pv.add_child(row)
	pv.add_child(UI.spacer(false))
	var pr_lbl = PoolStringArray()
	for ph in result.phenotypes:
		pr_lbl.append(ph.key)
	pv.add_child(UI.label("Phenotypic ratio", 15, UI.MUTED))
	pv.add_child(UI.rich("[b]%s[/b]   %s" % [result.phenotypic_ratio.replace(":", " : "), _c("(" + pr_lbl.join(" : ") + ")", UI.MUTED)], 22 if genes.size() == 1 else 16))
	var how = UI.rich(_how_we_got_it(), 15, UI.MUTED)
	how.rect_min_size = Vector2(520, 0)
	pv.add_child(how)
	_set_bottom(true, "Next: grow the offspring ›", true,
		"A ratio compares counts. Probability is one count divided by the total number of boxes.")


func _how_we_got_it() -> String:
	var n = result.total
	if genes.size() == 1:
		var g = genes[0]
		var dom = 0
		for ph in result.phenotypes:
			if ph.key == g.phenotype_order[0]:
				dom = ph.count
		if dom > 0 and dom < n:
			return "How: every box has a 1/%d chance. %d of the %d boxes contain at least one %s, so %d/%d = %s are %s." % [n, dom, n, g.alleles[0], dom, n, UI.pct(100.0 * dom / n), g.phenotype_order[0].to_lower()]
		return "How: every box has a 1/%d chance. All %d boxes give the same phenotype, so the ratio is 1." % [n, n]
	var both_het = true
	for g in genes:
		if g.zygosity(p1[g.key]) != "heterozygous" or g.zygosity(p2[g.key]) != "heterozygous":
			both_het = false
	if both_het:
		return "How: each box = 1/16 = 6.25%. Each gene alone gives 3 : 1, and the genes assort independently, so (3 : 1) × (3 : 1) = 9 : 3 : 3 : 1."
	return "How: each box = 1/%d = %s. Count the boxes for each phenotype." % [n, UI.pct(100.0 / n)]


func _table_row(cells: Array, widths: Array, size: int, col: Color) -> HBoxContainer:
	var h = UI.hbox(4)
	for i in cells.size():
		var l = UI.label(cells[i], size, col, "SemiBold" if i == 0 and col != UI.MUTED else "Regular")
		l.rect_min_size = Vector2(widths[i], 0)
		h.add_child(l)
	return h


func _bar(frac: float, col: Color, width: float, frac2 = null) -> Control:
	var root = Control.new()
	root.rect_min_size = Vector2(width, 22)
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg = ColorRect.new()
	bg.color = Color(1, 1, 1, 0.07)
	bg.rect_size = Vector2(width, 22)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var fg = ColorRect.new()
	fg.color = col
	fg.rect_size = Vector2(max(2.0, width * frac), 22 if frac2 == null else 10)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fg)
	if frac2 != null:
		var f2 = ColorRect.new()
		f2.color = UI.AMBER
		f2.rect_position = Vector2(0, 12)
		f2.rect_size = Vector2(max(2.0, width * frac2), 10)
		f2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(f2)
	return root


# --- step 5: offspring ------------------------------------------------------------------------

func _seed_only() -> bool:
	for t in traits:
		if not SEED_TRAITS.has(t):
			return false
	return true


func _build_offspring() -> void:
	set_title("Step 5 · Grow the offspring")
	var panel = UI.panel(16, 12)
	panel.rect_position = Vector2(624, 0)
	panel.rect_size = Vector2(388, 412)
	content.add_child(panel)
	off_panel_box = UI.vbox(6)
	panel.add_child(off_panel_box)
	_simulate_and_show()
	_set_bottom(true, "New experiment ›", true,
		"Real offspring get their alleles by chance, so counts wobble around the expected ratio.")


func _simulate_and_show() -> void:
	sim = Cross.simulate(result, sample_n, sample_seed)
	_build_offspring_3d()
	for ch in off_panel_box.get_children():
		ch.queue_free()
	var v = off_panel_box
	v.add_child(UI.label("Expected vs observed", 19, UI.GREEN, "SemiBold"))
	var sizes = UI.hbox(6)
	sizes.add_child(UI.label("Offspring:", 15, UI.MUTED))
	for n in [16, 100, 1000]:
		var c = UI.button(str(n), self, "_on_sample_size", [n], "chip", Vector2(70, 46))
		c.pressed = n == sample_n
		sizes.add_child(c)
	v.add_child(sizes)
	for row in sim.comparison:
		var h = UI.hbox(6)
		var names = row.phenotype.split(", ")
		for i in genes.size():
			h.add_child(TraitIcon.new().setup(genes[i].key, names[i], 28))
		var tv = UI.vbox(1)
		var nums = UI.hbox(10)
		nums.add_child(UI.label("Expected " + UI.pct(row.expected_percent), 13, UI.GREEN, "Medium"))
		nums.add_child(UI.label("Observed %d (%s)" % [row.observed_count, UI.pct(row.observed_percent)], 13, UI.AMBER, "Medium"))
		tv.add_child(nums)
		tv.add_child(_bar(row.expected_percent / 100.0, UI.GREEN, 260 if genes.size() == 1 else 228, row.observed_percent / 100.0))
		h.add_child(tv)
		v.add_child(h)
	var shown = _shown_count()
	var note = "" if shown >= sample_n else "Showing %d of %d in 3D. " % [shown, sample_n]
	v.add_child(UI.spacer(false))
	off_info = UI.rich(_c(note + "Tap an offspring to see its genotype.", UI.MUTED), 15)
	off_info.rect_min_size = Vector2(350, 0)
	v.add_child(off_info)
	var again = UI.button("Grow again", self, "_on_grow_again", [], "secondary", Vector2(0, 50))
	v.add_child(again)


func _shown_count() -> int:
	return int(min(sample_n, 16 if _seed_only() else 8))


func _on_sample_size(n: int) -> void:
	sample_n = n
	_simulate_and_show()


func _on_grow_again() -> void:
	sample_seed += 1
	_simulate_and_show()


func _build_offspring_3d() -> void:
	for ch in offspring_root.get_children():
		ch.queue_free()
	var shown = _shown_count()
	if _seed_only():
		var ped = Spatial.new()
		offspring_root.add_child(ped)
		lab.add_pedestal(Vector3.ZERO, 0.32, ped)
		for i in shown:
			var cell = sim.samples[i]
			var shape = "Round"
			var colour = "Yellow"
			for gi in genes.size():
				if genes[gi].key == "seed_shape":
					shape = cell.phenotypes[gi]
				else:
					colour = cell.phenotypes[gi]
			var mi = MeshInstance.new()
			mi.mesh = Assets.seed_mesh(shape == "Round", colour, i)
			mi.material_override = Assets.mat_seed
			var r = 0.026
			mi.scale = Vector3.ONE * r
			mi.translation = Vector3(((i % 4) - 1.5) * 0.085, -0.17 + r * 0.9, ((i / 4) - 1.5) * 0.085)
			mi.rotation = Vector3(0.4 * i, 1.3 * i, 0)
			offspring_root.add_child(mi)
			_add_offspring_area(mi.translation, r * 1.4, i)
		rig.frame(Vector3(0.2, -0.17, 0.03), 0.95, 0.0, -0.9)
	else:
		for i in shown:
			var cell = sim.samples[i]
			var ph = {}
			for gi in genes.size():
				ph[genes[gi].key] = cell.phenotypes[gi]
			var plant = PeaPlant.new()
			offspring_root.add_child(plant)
			plant.translation = Vector3(((i % 4) - 1.5) * 0.4, -0.19, ((i / 4) - 0.5) * 0.5)
			plant.build(ph, [], 0, 30 + i, true, false)
			_add_offspring_area(plant.translation + Vector3(0, 0.3, 0), 0.18, i)
		rig.frame(Vector3(0.45, 0.25, 0.1), 2.7, 0.0, -0.28)


func _add_offspring_area(pos: Vector3, radius: float, index: int) -> void:
	var a = Area.new()
	a.collision_layer = 8
	a.collision_mask = 0
	a.monitoring = false
	var cs = CollisionShape.new()
	var s = SphereShape.new()
	s.radius = radius
	cs.shape = s
	a.add_child(cs)
	a.translation = pos
	a.set_meta("pick", {"type": "offspring", "index": index})
	offspring_root.add_child(a)


func _on_tap(pos: Vector2) -> void:
	if step != 5:
		return
	var hit = rig.pick(pos, 8)
	if hit.empty() or hit.type != "offspring":
		return
	var cell = sim.samples[hit.index]
	off_info.bbcode_text = "[b]Offspring %d[/b]: %s\nGenotype [b]%s[/b]  (%s from Parent 1, %s from Parent 2)" % [
		hit.index + 1, cell.phenotype, cell.genotype, _c(cell.top_gamete, UI.P1), _c(cell.side_gamete, UI.P2)]


# --- overlay ---------------------------------------------------------------------------------

func _open_overlay(title: String, bbcode: String) -> void:
	if _overlay:
		_overlay.queue_free()
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_WIDE)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(_overlay)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_WIDE)
	_overlay.add_child(dim)
	var p = UI.panel(24, 18, UI.SURFACE_2)
	p.rect_position = Vector2(162, 50)
	p.rect_size = Vector2(700, 500)
	_overlay.add_child(p)
	var v = UI.vbox(12)
	p.add_child(v)
	var h = UI.hbox()
	h.add_child(UI.label(title, 24, UI.IVORY, "SemiBold"))
	h.add_child(UI.spacer())
	h.add_child(UI.button("Close", self, "_close_overlay", [], "primary", Vector2(110, 52)))
	v.add_child(h)
	var body = UI.rich(bbcode, 17)
	body.rect_min_size = Vector2(650, 0)
	v.add_child(body)


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
