# Cross bench: the whole Mendelian chain on ONE screen, so cause and effect are visible:
#   parents' alleles -> gametes (with probabilities) -> Punnett square -> ratios and
#   probabilities (product rule) -> real offspring peas -> chi-square test (incl. Mendel's data).
# Change any parent allele and everything updates at once.
#
# Learning outcomes (what a student should be able to do after using it):
#   1 list the gametes of any mono- or dihybrid genotype and their probabilities
#   2 build and fill a Punnett square
#   3 derive genotypic and phenotypic ratios, fractions and percentages
#   4 calculate offspring probabilities with the product rule (independent assortment)
#   5 explain why observed counts differ from expected ones, and test the fit with chi-square
#   6 judge Mendel's own data with the same test
#
# params: traits (Array), p1, p2 (genotype strings), mode ("answers"|"fill"),
#         tab ("ratios"|"offspring"), n (sample size), mendel (bool), select ([r, c])
extends "res://screens/screen_base.gd"

const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")
const Stats = preload("res://core/genetics/stats.gd")
const Mendel = preload("res://content/mendel_data.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const EditablePunnett = preload("res://ui/editable_punnett.gd")

const SHORT = {"seed_shape": "Seed|shape", "seed_colour": "Seed|colour", "flower_colour": "Flower|colour",
	"pod_shape": "Pod|shape", "pod_colour": "Pod|colour", "flower_position": "Flower|position", "stem_length": "Stem|length"}

const EXAMPLES = [
	["F1 × F1", ["seed_shape"], "Rr", "Rr"],
	["Test cross", ["seed_shape"], "Rr", "rr"],
	["Pure lines", ["stem_length"], "TT", "tt"],
	["Dihybrid", ["seed_shape", "seed_colour"], "RrYy", "RrYy"],
]

var traits = ["seed_shape"]
var p1 = {"seed_shape": "Rr"}
var p2 = {"seed_shape": "Rr"}
var genes = []
var result = {}
var mode = "answers"
var tab = "ratios"
var sample_n = 16
var sample_seed = 1
var use_mendel = false
var sim = {}
var solved = false  # in "fill" mode the answers stay hidden until the square is right

var left: VBoxContainer
var center: VBoxContainer
var right: VBoxContainer
var grid_holder: Control
var info: RichTextLabel
var ep
var palette: GridContainer
var tile_info: RichTextLabel


func build() -> void:
	add_bg()
	add_top_bar("Cross bench")
	if params.has("traits"):
		traits = params.traits
		p1 = _split(params.get("p1", ""))
		p2 = _split(params.get("p2", ""))
	mode = params.get("mode", "answers")
	tab = params.get("tab", "ratios")
	sample_n = int(params.get("n", 16))
	use_mendel = params.get("mendel", false)
	left = _column(Vector2(12, 68), Vector2(256, 522))
	center = _column(Vector2(278, 68), Vector2(392, 522))
	right = _column(Vector2(680, 68), Vector2(332, 522))
	_recompute()
	if params.has("select") and mode == "answers":
		_on_cell(int(params.select[0]), int(params.select[1]))


func _column(pos: Vector2, size: Vector2) -> VBoxContainer:
	var p = UI.panel(14, 12)
	p.rect_position = pos
	p.rect_size = size
	ui_root.add_child(p)
	var v = UI.vbox(6)
	p.add_child(v)
	return v


func _split(g: String) -> Dictionary:
	var d = {}
	for i in traits.size():
		d[traits[i]] = g.substr(i * 2, 2)
	return d


func _geno(p: Dictionary) -> String:
	var s = ""
	for t in traits:
		s += p[t]
	return s


func _recompute() -> void:
	genes = Pea.genes(traits)
	result = Cross.cross(genes, _geno(p1), _geno(p2))
	sim = {}
	solved = false
	_render_left()
	_render_center()
	_render_right()


func _clear(box: Control) -> void:
	for ch in box.get_children():
		ch.queue_free()


func _h(t: String, col: Color = UI.TEAL) -> Label:
	return UI.label(t, 13, col, "SemiBold")


func _c(text: String, col: Color) -> String:
	return "[color=%s]%s[/color]" % [UI.color_hex(col), text]


# --- left: traits and parents ----------------------------------------------------------

func _render_left() -> void:
	_clear(left)
	left.add_child(_h("1 · TRAITS (TAP 1 OR 2)"))
	var g = GridContainer.new()
	g.columns = 4
	g.add_constant_override("hseparation", 4)
	g.add_constant_override("vseparation", 4)
	for t in Pea.ORDER:
		var gene = Pea.gene(t)
		var b = UI.button("", self, "_toggle_trait", [t], "chip", Vector2(55, 62))
		b.pressed = traits.has(t)
		var v = UI.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.rect_position = Vector2(2, 2)
		v.rect_size = Vector2(51, 58)
		var ic = TraitIcon.new().setup(t, gene.phenotype_of(gene.alleles[0] + gene.alleles[0]), 28)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l = UI.label(SHORT[t].replace("|", "\n"), 10, UI.IVORY, "SemiBold")
		l.align = Label.ALIGN_CENTER
		l.add_constant_override("line_spacing", -2)
		l.rect_min_size = Vector2(51, 0)
		v.add_child(l)
		b.add_child(v)
		g.add_child(b)
	left.add_child(g)

	left.add_child(_h("2 · PARENTS (TAP A GENOTYPE)"))
	for which in [1, 2]:
		var col = UI.P1 if which == 1 else UI.P2
		var pd = p1 if which == 1 else p2
		var head = UI.hbox(6)
		head.add_child(UI.label("Parent %d" % which, 16, col, "SemiBold"))
		head.add_child(UI.spacer())
		var ph = result.parent1.phenotype if which == 1 else result.parent2.phenotype
		var phl = UI.label(ph.to_lower(), 13, UI.MUTED)
		phl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(phl)
		left.add_child(head)
		for t in traits:
			var gene = Pea.gene(t)
			var row = UI.hbox(4)
			for geno in gene.genotype_order():
				var b = UI.button(geno, self, "_set_parent", [which, t, geno], "chip", Vector2(73, 40 if traits.size() == 1 else 34))
				b.pressed = pd[t] == geno
				b.add_font_override("font", UI.font(18, "SemiBold"))
				row.add_child(b)
			left.add_child(row)
	left.add_child(UI.spacer(false))
	left.add_child(_h("EXAMPLES"))
	var ex = GridContainer.new()
	ex.columns = 2
	ex.add_constant_override("hseparation", 4)
	ex.add_constant_override("vseparation", 4)
	for e in EXAMPLES:
		var b = UI.button(e[0], self, "_example", [e], "secondary", Vector2(112, 38))
		b.add_font_override("font", UI.font(14, "SemiBold"))
		ex.add_child(b)
	left.add_child(ex)


func _toggle_trait(t: String) -> void:
	if traits.has(t):
		if traits.size() == 1:
			_render_left()
			return
		traits.erase(t)
	else:
		if traits.size() >= 2:
			traits.pop_front()
		traits.append(t)
	var np1 = {}
	var np2 = {}
	for k in traits:
		var gene = Pea.gene(k)
		var het = gene.alleles[0] + gene.alleles[1]
		np1[k] = p1.get(k, het)
		np2[k] = p2.get(k, het)
	p1 = np1
	p2 = np2
	use_mendel = false
	_recompute()


func _set_parent(which: int, t: String, geno: String) -> void:
	if which == 1:
		p1[t] = geno
	else:
		p2[t] = geno
	use_mendel = false
	_recompute()


func _example(e: Array) -> void:
	traits = e[1].duplicate()
	p1 = _split(e[2])
	p2 = _split(e[3])
	use_mendel = false
	_recompute()


# --- centre: Punnett square ---------------------------------------------------------------

func _render_center() -> void:
	_clear(center)
	palette = null
	var head = UI.hbox(6)
	var title = _h("3 · PUNNETT SQUARE")
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	head.add_child(UI.spacer())
	var tb = UI.button("Show answers" if mode == "fill" else "Fill it in myself", self, "_toggle_mode", [], "secondary", Vector2(0, 38))
	tb.add_font_override("font", UI.font(14, "SemiBold"))
	head.add_child(tb)
	center.add_child(head)
	grid_holder = Control.new()
	grid_holder.rect_min_size = Vector2(364, 330 if mode == "answers" else 300)
	grid_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(grid_holder)
	if mode == "answers":
		var pg = PunnettGrid.new()
		pg.rect_position = Vector2(17, 0)
		pg.rect_size = Vector2(330, 330)
		pg.mouse_filter = Control.MOUSE_FILTER_STOP
		pg.show_probs = true
		grid_holder.add_child(pg)
		pg.setup(result)
		pg.fill_all()
		pg.connect("cell_selected", self, "_on_cell")
		info = UI.rich("", 14)
		info.rect_min_size = Vector2(362, 0)
		center.add_child(info)
		info.bbcode_text = _gamete_text() + "\nTap any box to see how it was made and how likely it is."
	else:
		ep = EditablePunnett.new()
		ep.rect_position = Vector2(32, 0)
		ep.rect_size = Vector2(300, 300)
		ep.mouse_filter = Control.MOUSE_FILTER_STOP
		ep.combine_owner = self
		ep.combine_method = "_combine"
		grid_holder.add_child(ep)
		ep.setup(result, false, false)
		ep.connect("slot_selected", self, "_on_slot")
		palette = GridContainer.new()
		palette.columns = 6
		palette.add_constant_override("hseparation", 4)
		palette.add_constant_override("vseparation", 4)
		center.add_child(palette)
		var row = UI.hbox(6)
		var chk = UI.button("Check", self, "_check", [], "primary", Vector2(0, 42))
		chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(chk)
		row.add_child(UI.button("Clear box", ep, "clear_selected", [], "secondary", Vector2(110, 42)))
		center.add_child(row)
		info = UI.rich("", 14)
		info.rect_min_size = Vector2(362, 0)
		center.add_child(info)
		_update_palette()


func _gamete_text() -> String:
	var parts = []
	for which in [1, 2]:
		var par = result.parent1 if which == 1 else result.parent2
		var g = []
		for s in par.gamete_summary:
			g.append("%s %s" % [s.key, s.fraction])
		parts.append(_c("Parent %d (%s) gametes: %s" % [which, par.genotype, PoolStringArray(g).join(", ")], UI.P1 if which == 1 else UI.P2))
	return PoolStringArray(parts).join("\n")


func _on_cell(r: int, c: int) -> void:
	var cell = result.grid[r][c]
	var n1 = result.top_gametes.size()
	var n2 = result.side_gametes.size()
	var t = "[b]%s[/b] = gamete %s from Parent 1 (1/%d) + gamete %s from Parent 2 (1/%d)\n" % [
		cell.genotype, _c(cell.top_gamete, UI.P1), n1, _c(cell.side_gamete, UI.P2), n2]
	t += "Probability of this box = 1/%d × 1/%d = [b]1/%d[/b]. It looks %s." % [n1, n2, n1 * n2, cell.phenotype.to_lower()]
	var same = 0
	for row in result.grid:
		for x in row:
			if x.genotype == cell.genotype:
				same += 1
	if same > 1:
		t += " %d boxes are %s, so P(%s) = %s." % [same, cell.genotype, cell.genotype, Cross.fraction(same, result.total)]
	info.bbcode_text = t


func _toggle_mode() -> void:
	mode = "answers" if mode == "fill" else "fill"
	solved = false
	_render_right()
	_render_center()


func _combine(t: String, s: String) -> String:
	var out = ""
	for i in genes.size():
		if i >= t.length() or i >= s.length():
			return ""
		out += genes[i].normalize(t[i], s[i])
	return out


func _on_slot(_k) -> void:
	_update_palette()


func _update_palette() -> void:
	if palette == null:
		return
	_clear(palette)
	var opts = []
	if ep.selected_kind() == "header":
		if genes.size() == 1:
			opts = genes[0].alleles.duplicate()
		else:
			for a in genes[0].alleles:
				for b in genes[1].alleles:
					opts.append(a + b)
	elif ep.selected_kind() == "cell":
		if genes.size() == 1:
			opts = genes[0].genotype_order()
		else:
			for a in genes[0].genotype_order():
				for b in genes[1].genotype_order():
					opts.append(a + b)
	for o in opts:
		var b = UI.button(o, self, "_enter", [o], "secondary", Vector2(56, 40))
		b.add_font_override("font", UI.font(15 if o.length() > 2 else 18, "SemiBold"))
		palette.add_child(b)
	if opts.empty():
		info.bbcode_text = "Tap Check when every box is filled." if ep.all_entered() else "Tap an empty box in the square."
	else:
		info.bbcode_text = "Choose what goes in the highlighted box. Gametes first, then the boxes."


func _enter(v: String) -> void:
	ep.enter(v)
	_update_palette()


func _check() -> void:
	if not ep.all_entered():
		info.bbcode_text = _c("Fill every box first.", UI.AMBER)
		return
	var wrong = ep.check()
	if wrong == 0:
		Sound.play("correct")
		info.bbcode_text = _c("All correct!", UI.GREEN) + " Now count your boxes and compare with the ratios on the right."
		solved = true
		_render_right()
	else:
		Sound.play("wrong")
		info.bbcode_text = _c("%d box(es) are wrong (red)." % wrong, UI.DANGER) + " A gamete has ONE allele per gene; a box joins its column gamete and its row gamete. Write dominant alleles first."


# --- right: ratios, probability, offspring ----------------------------------------------

func _render_right() -> void:
	_clear(right)
	var tabs = UI.hbox(4)
	for t in [["ratios", "4 · Ratios & probability"], ["offspring", "5 · Offspring & χ²"]]:
		var b = UI.button(t[1], self, "_set_tab", [t[0]], "chip", Vector2(0, 40))
		b.pressed = tab == t[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_font_override("font", UI.font(13, "SemiBold"))
		tabs.add_child(b)
	right.add_child(tabs)
	if mode == "fill" and not solved:
		var w = UI.rich("[b]Work it out first.[/b]\n\n1  Write each parent's gametes on the edges (one allele of every gene).\n2  Fill each box: column gamete + row gamete.\n3  Count the boxes of each genotype and phenotype.\n\nThe ratios, probabilities and offspring appear here when your square is correct, or when you tap Show answers.", 15, UI.MUTED)
		w.rect_min_size = Vector2(300, 0)
		right.add_child(w)
		return
	if tab == "ratios":
		_ratios()
	else:
		_offspring()


func _set_tab(t: String) -> void:
	tab = t
	_render_right()


func _table_row(cells: Array, widths: Array, size: int, col: Color, weight: String = "Regular") -> HBoxContainer:
	var h = UI.hbox(4)
	for i in cells.size():
		var l = UI.label(str(cells[i]), size, col, weight if i > 0 else "SemiBold")
		l.rect_min_size = Vector2(widths[i], 0)
		l.clip_text = true
		h.add_child(l)
	return h


func _ratios() -> void:
	var small = result.genotypes.size() > 4
	var fs = 13 if small else 15
	if small:
		# 9 genotypes: a compact 3-column list (boxes out of 16) keeps everything on screen
		right.add_child(UI.label("Genotype  (boxes out of %d)" % result.total, 12, UI.MUTED))
		var gg = GridContainer.new()
		gg.columns = 3
		gg.add_constant_override("hseparation", 8)
		gg.add_constant_override("vseparation", 0)
		for g in result.genotypes:
			var l = UI.rich("[b]%s[/b] %d" % [g.key, g.count], 14)
			l.rect_min_size = Vector2(94, 0)
			gg.add_child(l)
		right.add_child(gg)
	else:
		right.add_child(_table_row(["Genotype", "Boxes", "Fraction", "%"], [92, 56, 70, 70], 12, UI.MUTED))
		for g in result.genotypes:
			right.add_child(_table_row([g.key, "%d/%d" % [g.count, result.total], g.fraction, UI.pct(g.percent)], [92, 56, 70, 70], fs, UI.IVORY))
	right.add_child(_table_row(["Phenotype", "", "Fraction", "%"], [150, 0, 70, 70], 12, UI.MUTED))
	for p in result.phenotypes:
		right.add_child(_table_row([p.key, "", p.fraction, UI.pct(p.percent)], [150, 0, 70, 70], fs, UI.IVORY))
	var r = UI.rich(("Genotype ratio [b]%s[/b]" + ("\n" if small else "   ·   ") + "Phenotype ratio [b]%s[/b]") % [result.genotypic_ratio, result.phenotypic_ratio], 15)
	r.rect_min_size = Vector2(300, 0)
	right.add_child(r)
	var pr = UI.rich(_product_rule(), 13, UI.MUTED)
	pr.rect_min_size = Vector2(300, 0)
	right.add_child(pr)


# The product rule, shown with this cross's own numbers.
func _product_rule() -> String:
	if genes.size() == 1:
		var g = genes[0]
		var r = g.alleles[1]
		var f1 = _allele_fraction(result.parent1.genotype, r)
		var f2 = _allele_fraction(result.parent2.genotype, r)
		var rec = g.phenotype_of(r + r).to_lower()
		return "[b]Product rule:[/b] P(%s%s) = P(%s from Parent 1) × P(%s from Parent 2) = %s × %s = [b]%s[/b], so %s offspring are expected %s of the time." % [
			r, r, r, r, _frac(f1), _frac(f2), _frac(f1 * f2), rec, UI.pct(100.0 * f1 * f2)]
	var lines = ["[b]Product rule[/b] (the two genes assort independently, so multiply):"]
	var singles = []
	for g in genes:
		var gp = Cross.cross([g], result.parent1.by_gene[g.key], result.parent2.by_gene[g.key])
		var d = {}
		for p in gp.phenotypes:
			d[p.key] = p.fraction
		singles.append(d)
	for p in result.phenotypes:
		var parts = p.key.split(", ")
		lines.append("P(%s) = %s × %s = [b]%s[/b]" % [p.key.to_lower(), singles[0].get(parts[0], "0"), singles[1].get(parts[1], "0"), p.fraction])
	return PoolStringArray(lines).join("\n")


func _allele_fraction(geno: String, allele: String) -> float:
	var n = 0
	for ch in geno:
		if ch == allele:
			n += 1
	return n / 2.0


func _frac(f: float) -> String:
	for den in [1, 2, 4, 8, 16]:
		var num = f * den
		if abs(num - round(num)) < 0.0001:
			return Cross.fraction(int(round(num)), den)
	return "%.3f" % f


func _offspring() -> void:
	var row = UI.hbox(4)
	for n in [16, 100, 1000]:
		var b = UI.button(str(n), self, "_set_n", [n], "chip", Vector2(56, 40))
		b.pressed = sample_n == n and not use_mendel
		row.add_child(b)
	var mc = Mendel.counts_for(result)
	if not mc.empty():
		var mb = UI.button("Mendel's data", self, "_set_mendel", [], "chip", Vector2(0, 40))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed = use_mendel
		mb.add_font_override("font", UI.font(13, "SemiBold"))
		row.add_child(mb)
	right.add_child(row)

	var observed = []
	var title = ""
	if use_mendel:
		observed = mc
		title = "Mendel's F2 counts (1866): " + Mendel.note_for(result)
		var reps = UI.hbox(8)
		for i in result.phenotypes.size():
			var v = UI.vbox(0)
			v.add_child(_offspring_icon(result.phenotypes[i].key, 50))
			var l = UI.label(str(mc[i]), 14, UI.IVORY, "SemiBold")
			l.align = Label.ALIGN_CENTER
			v.add_child(l)
			reps.add_child(v)
		right.add_child(reps)
	else:
		if sim.empty() or sim.get("n", 0) != sample_n:
			sim = Cross.simulate(result, sample_n, sample_seed)
			sim["n"] = sample_n
		for c in sim.comparison:
			observed.append(c.observed_count)
		var per = 1 if genes.size() == 1 or (traits.has("seed_shape") and traits.has("seed_colour")) else 2
		var cols = 6 if per == 1 else 4
		var shown = int(min(cols * 2, sim.samples.size()))
		var tw = (300 - 3 * (cols - 1)) / cols
		title = "Random offspring: %d%s" % [sample_n, "" if sample_n <= shown else " (first %d shown)" % shown]
		var tray = GridContainer.new()
		tray.columns = cols
		tray.add_constant_override("hseparation", 2)
		tray.add_constant_override("vseparation", 2)
		for i in shown:
			var cell = sim.samples[i]
			var b = Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.rect_min_size = Vector2(tw, 52)
			b.add_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.04), 8))
			b.add_stylebox_override("hover", UI.box(Color(1, 1, 1, 0.1), 8))
			b.add_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.16), 8, UI.AMBER, 2))
			b.connect("pressed", self, "_on_tile", [i])
			var ic = _offspring_icon(cell.phenotype, 44 if per == 1 else 68)
			ic.rect_position = Vector2((tw - (44 if per == 1 else 68)) / 2, 4)
			b.add_child(ic)
			tray.add_child(b)
		right.add_child(UI.label(title, 12, UI.MUTED))
		right.add_child(tray)
		tile_info = UI.rich("Tap a pea to see its genotype.", 13, UI.MUTED)
		tile_info.rect_min_size = Vector2(300, 0)
		right.add_child(tile_info)
	if use_mendel:
		right.add_child(UI.label(title, 12, UI.MUTED, "Regular", true))

	# observed vs expected and the chi-square test
	var fr = []
	for p in result.phenotypes:
		fr.append(float(p.count) / result.total)
	var t = Stats.chi_square(observed, fr)
	right.add_child(_table_row(["Phenotype", "Observed", "Expected"], [140, 76, 76], 12, UI.MUTED))
	for i in result.phenotypes.size():
		right.add_child(_table_row([result.phenotypes[i].key, str(observed[i]), "%.1f" % t.rows[i].expected], [140, 76, 76], 13 if result.phenotypes.size() > 2 else 14, UI.IVORY))
	if result.phenotypes.size() < 2:
		var one = UI.rich("Only one phenotype is possible, so every offspring looks the same: nothing to test.", 13, UI.MUTED)
		one.rect_min_size = Vector2(300, 0)
		right.add_child(one)
		return
	var e = UI.rich(_c("χ² test: ", UI.AMBER) + Stats.explain(t) + ("" if t.n >= 5 * result.phenotypes.size() else " (Very small samples make the test unreliable.)"), 13)
	e.rect_min_size = Vector2(300, 0)
	right.add_child(e)
	if not use_mendel:
		var again = UI.button("Grow again", self, "_grow_again", [], "secondary", Vector2(0, 38))
		right.add_child(again)


func _offspring_icon(phenotype: String, size: float) -> Control:
	# One clear picture per offspring: a pea for seed traits (shape AND colour combined),
	# otherwise the organ that shows the trait.
	var parts = phenotype.split(", ")
	var shape = "Round"
	var colour = ""
	var other = []
	for i in genes.size():
		match genes[i].key:
			"seed_shape":
				shape = parts[i]
			"seed_colour":
				colour = parts[i]
			_:
				other.append([genes[i].key, parts[i]])
	var h = UI.hbox(0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var has_seed = traits.has("seed_shape") or traits.has("seed_colour")
	var w = size / (int(has_seed) + other.size())
	if has_seed:
		h.add_child(TraitIcon.new().setup("pea", shape + "|" + (colour if colour != "" else "Yellow"), w))
	for o in other:
		h.add_child(TraitIcon.new().setup(o[0], o[1], w))
	return h


func _on_tile(i: int) -> void:
	var cell = sim.samples[i]
	tile_info.bbcode_text = "Offspring %d: [b]%s[/b] (%s from Parent 1 + %s from Parent 2) → %s" % [
		i + 1, cell.genotype, _c(cell.top_gamete, UI.P1), _c(cell.side_gamete, UI.P2), cell.phenotype.to_lower()]


func _set_n(n: int) -> void:
	sample_n = n
	use_mendel = false
	sim = {}
	_render_right()


func _set_mendel() -> void:
	use_mendel = true
	_render_right()


func _grow_again() -> void:
	sample_seed += 1
	sim = {}
	Sound.play("breed")
	_render_right()
