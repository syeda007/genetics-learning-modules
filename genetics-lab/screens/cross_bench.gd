# Cross bench: one experiment, told as a story in three steps (Predict -> Observe -> Explain).
#
#   Left, always visible: SET UP the cross (traits, and each parent chosen by how it looks).
#   1 PREDICT  the student guesses the result first; then the Punnett square (with gamete
#              probabilities) and "Chances for one child" (fractions, %, probability rules:
#              AND, OR, GIVEN, OUT OF 4) are revealed.
#   2 GROW     the two parents and 8 offspring grow as 3D plants; tap two offspring and cross
#              them to breed the next generation (F1 -> F2 -> F3, as Mendel did).
#   3 EXPLAIN  why it happened, in plain words, built from this cross; then test real counts
#              (the plants grown, 100, 1000 or Mendel's own data) with the chi-square test.
# Each kind of information lives in exactly one place. The steps are tabs, not a wizard.
#
# Learning outcomes:
#   1 list the gametes of a mono- or dihybrid genotype and their probabilities
#   2 build and fill a Punnett square
#   3 derive genotypic and phenotypic ratios, fractions and percentages
#   4 use the product (AND), sum (OR) and conditional (GIVEN) rules, and the binomial for
#     small families
#   5 predict offspring appearance from parents' appearance and genes, over generations
#   6 explain why observed counts differ from expected ones, and test the fit with chi-square,
#     also on Mendel's own data
#
# params: traits (Array), p1, p2 (genotype strings), step ("predict"|"grow"|"explain"),
#         predicted (bool: skip the guess), mode ("answers"|"fill"), q (question key),
#         n (8|100|1000), mendel (bool), select ([r, c])
extends "res://screens/screen_base.gd"

const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")
const Stats = preload("res://core/genetics/stats.gd")
const Mendel = preload("res://content/mendel_data.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const EditablePunnett = preload("res://ui/editable_punnett.gd")
const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")

const SHORT = {"seed_shape": "Seed|shape", "seed_colour": "Seed|colour", "flower_colour": "Flower|colour",
	"pod_shape": "Pod|shape", "pod_colour": "Pod|colour", "flower_position": "Flower|position", "stem_length": "Stem|length"}

const EXAMPLES = [
	["Pure lines", ["stem_length"], "TT", "tt"],
	["F1 × F1", ["stem_length"], "Tt", "Tt"],
	["Test cross", ["stem_length"], "Tt", "tt"],
	["Two traits", ["seed_shape", "seed_colour"], "RrYy", "RrYy"],
]

const STEPS = [["predict", "1  Predict"], ["grow", "2  Grow"], ["explain", "3  Explain"]]
const MONO_OPTIONS = ["All alike", "3 : 1", "1 : 1", "1 : 2 : 1"]
const DI_OPTIONS = ["All alike", "9 : 3 : 3 : 1", "3 : 3 : 1 : 1", "1 : 1 : 1 : 1", "3 : 1", "1 : 1"]
const QUESTIONS = [["and", "AND"], ["or", "OR"], ["given", "GIVEN"], ["four", "OUT OF 4"]]

var traits = ["stem_length"]
var p1 = {"stem_length": "TT"}
var p2 = {"stem_length": "tt"}
var genes = []
var result = {}
var step = "predict"
var mode = "answers"
var solved = false
var predictions = {}      # cross key -> the ratio the student guessed
var question = "and"
var test_n = 8
var test_seed = 1
var use_mendel = false
var test_sim = {}

# family / growing
var grow_sim = {}
var grow_seed = 1
var chosen = []
var generation = 1
var filial = 0

var bg: Control
var left: VBoxContainer
var head_box: HBoxContainer
var panel_a: PanelContainer
var panel_b: PanelContainer
var box_a: VBoxContainer
var box_b: VBoxContainer
var step_buttons = []
var info: RichTextLabel
var ep
var palette: GridContainer

# 3D (Grow step)
var lab
var rig
var grow_root: Spatial
var grow_panel: PanelContainer
var grow_box: VBoxContainer
var discs = []
var disc_mats = []


func build() -> void:
	bg = add_bg()
	toast_center_x = 645.0
	toast_y = 128.0
	add_top_bar("Cross bench")
	var seg = UI.hbox(4)
	for s in STEPS:
		var b = UI.button(s[1], self, "_set_step", [s[0]], "chip", Vector2(128, 44))
		b.set_meta("step", s[0])
		b.add_font_override("font", UI.font(17, "SemiBold"))
		seg.add_child(b)
		step_buttons.append(b)
	top_bar.add_child(seg)
	top_bar.move_child(seg, 2)

	if params.has("traits"):
		traits = params.traits
		p1 = _split(params.get("p1", ""))
		p2 = _split(params.get("p2", ""))
	step = params.get("step", "predict")
	mode = params.get("mode", "answers")
	question = params.get("q", "and")
	test_n = int(params.get("n", 8))
	use_mendel = params.get("mendel", false)
	# fresh random offspring on every visit (fixed only when a test asks for it)
	randomize()
	grow_seed = int(params.get("seed", randi() % 100000))
	test_seed = grow_seed + 7

	var lp = _panel(Vector2(12, 68), Vector2(256, 522), 14, 12)
	left = UI.vbox(6)
	lp.add_child(left)
	var hp = _panel(Vector2(278, 68), Vector2(734, 46), 16, 8)
	head_box = UI.hbox(8)
	hp.add_child(head_box)
	panel_a = _panel(Vector2(278, 122), Vector2(372, 468), 14, 12)
	box_a = UI.vbox(6)
	panel_a.add_child(box_a)
	panel_b = _panel(Vector2(660, 122), Vector2(352, 468), 14, 12)
	box_b = UI.vbox(6)
	panel_b.add_child(box_b)

	_start_family()
	_recompute()
	if params.get("predicted", false):
		predictions[_key()] = "skip"
		_render_step()
	if params.has("select") and step == "predict":
		_on_cell(int(params.select[0]), int(params.select[1]))


func _panel(pos: Vector2, size: Vector2, px: float, py: float) -> PanelContainer:
	var p = UI.panel(px, py)
	p.rect_position = pos
	p.rect_size = size
	ui_root.add_child(p)
	return p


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


func _key() -> String:
	return PoolStringArray(traits).join(",") + ":" + _geno(p1) + "x" + _geno(p2)


func _recompute() -> void:
	genes = Pea.genes(traits)
	result = Cross.cross(genes, _geno(p1), _geno(p2))
	solved = false
	grow_sim = {}
	test_sim = {}
	chosen = []
	if use_mendel and Mendel.counts_for(result).empty():
		use_mendel = false
	_render_left()
	_render_head()
	_render_step()


func _clear(box: Control) -> void:
	for ch in box.get_children():
		ch.queue_free()


func _h(t: String, col: Color = UI.TEAL) -> Label:
	return UI.label(t, 13, col, "SemiBold")


func _c(text: String, col: Color) -> String:
	return "[color=%s]%s[/color]" % [UI.color_hex(col), text]


func _rich(t: String, size: int = 14, col: Color = UI.IVORY, w: float = 340.0) -> RichTextLabel:
	var r = UI.rich(t, size, col)
	r.rect_min_size = Vector2(w, 0)
	return r


func _frac(f: float) -> String:
	if f < 0.0001:
		return "0"
	if f > 0.9999:
		return "1"
	for den in [1, 2, 3, 4, 8, 9, 16]:
		var num = f * den
		if abs(num - round(num)) < 0.0001:
			return Cross.fraction(int(round(num)), den)
	return "%.3f" % f


func _num(x: float) -> String:
	if abs(x - round(x)) < 0.01:
		return str(int(round(x)))
	return "%.1f" % x


# --- left: set up the cross ---------------------------------------------------------------

func _render_left() -> void:
	_clear(left)
	left.add_child(_h("SET UP · TRAITS (TAP 1 OR 2)"))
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

	left.add_child(_h("SET UP · THE PARENTS"))
	for which in [1, 2]:
		var col = UI.P1 if which == 1 else UI.P2
		var pd = p1 if which == 1 else p2
		left.add_child(UI.label("Parent %d" % which, 16, col, "SemiBold"))
		for t in traits:
			var gene = Pea.gene(t)
			var row = UI.hbox(4)
			for geno in gene.genotype_order():
				# appearance first ("Tall"), genes underneath ("Tt")
				var h = 44 if traits.size() == 1 else 36
				var b = UI.button("", self, "_set_parent", [which, t, geno], "chip", Vector2(73, h))
				b.pressed = pd[t] == geno
				var v = UI.vbox(0)
				v.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.rect_position = Vector2(0, 2 if h > 40 else 0)
				v.rect_size = Vector2(73, h - 4)
				v.alignment = BoxContainer.ALIGN_CENTER
				var pw = gene.phenotype_of(geno)
				var pl = UI.label(pw, 13 if pw.length() <= 8 else 11, UI.IVORY, "SemiBold")
				pl.align = Label.ALIGN_CENTER
				v.add_child(pl)
				var gl = UI.label(geno, 12 if h > 40 else 11, UI.MUTED, "SemiBold")
				gl.align = Label.ALIGN_CENTER
				v.add_child(gl)
				b.add_child(v)
				row.add_child(b)
			left.add_child(row)
	left.add_child(UI.spacer(false))
	left.add_child(_h("CLASSIC CROSSES"))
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
	_new_cross()


func _set_parent(which: int, t: String, geno: String) -> void:
	if which == 1:
		p1[t] = geno
	else:
		p2[t] = geno
	_new_cross()


func _example(e: Array) -> void:
	traits = e[1].duplicate()
	p1 = _split(e[2])
	p2 = _split(e[3])
	_new_cross()


func _new_cross() -> void:
	use_mendel = false
	_start_family()
	_recompute()


# --- header: what is being crossed, and where we are ------------------------------------------

func _render_head() -> void:
	_clear(head_box)
	for which in [1, 2]:
		var pd = p1 if which == 1 else p2
		var col = UI.P1 if which == 1 else UI.P2
		var ph = result.parent1.phenotype if which == 1 else result.parent2.phenotype
		var l = UI.rich(_c("Parent %d" % which, col) + "  %s  ([b]%s[/b])" % [ph.to_lower(), _geno(pd)], 15)
		l.rect_min_size = Vector2(250, 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_box.add_child(l)
		if which == 1:
			var x = UI.label("×", 20, UI.DIM, "SemiBold")
			x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head_box.add_child(x)
	head_box.add_child(UI.spacer())
	var gl = UI.label(_gen_label(), 15, UI.GREEN, "SemiBold")
	gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_box.add_child(gl)


func _gen_label() -> String:
	return "Generation %d%s" % [generation, (" · F%d" % filial) if filial > 0 else ""]


func _start_family() -> void:
	generation = 1
	chosen = []
	grow_sim = {}
	# Offspring of two different pure-breeding (homozygous) parents are the F1.
	var pure = _geno(p1) != _geno(p2)
	for t in traits:
		var g = Pea.gene(t)
		if not g.is_homozygous(p1[t]) or not g.is_homozygous(p2[t]):
			pure = false
	filial = 1 if pure else 0


# --- steps -------------------------------------------------------------------------------------

func _set_step(s: String) -> void:
	step = s
	_render_step()


func _render_step() -> void:
	for b in step_buttons:
		b.pressed = b.get_meta("step") == step
	var grow = step == "grow"
	panel_a.visible = not grow
	panel_b.visible = not grow
	bg.visible = not grow
	if grow:
		_ensure_lab()
	if lab:
		lab.visible = grow
		grow_root.visible = grow
		grow_panel.visible = grow
	match step:
		"predict":
			_render_predict()
		"grow":
			_render_grow()
		"explain":
			_render_explain()


# --- 1 PREDICT -----------------------------------------------------------------------------------

func _correct_option() -> String:
	if result.phenotypes.size() == 1:
		return "All alike"
	return result.phenotypic_ratio.replace(":", " : ")


func _options() -> Array:
	var pool = MONO_OPTIONS if genes.size() == 1 else DI_OPTIONS
	var correct = _correct_option()
	# the right answer plus up to 3 wrong ones, kept in a fixed order so its place gives nothing away
	var wrong = []
	for o in pool:
		if o != correct and wrong.size() < 3:
			wrong.append(o)
	var out = []
	for o in pool:
		if o == correct or wrong.has(o):
			out.append(o)
	if not pool.has(correct):
		out.append(correct)
	return out


func _looks_order() -> String:
	var names = []
	for p in result.phenotypes:
		names.append(p.key.to_lower())
	if names.size() == 1:
		return ""
	return "(" + PoolStringArray(names).join(" : ") + ")"


func _render_predict() -> void:
	_clear(box_a)
	_clear(box_b)
	palette = null
	var guess = predictions.get(_key(), "")
	if guess == "":
		_render_guess()
		return
	# feedback on the guess
	var head = UI.hbox(6)
	var fb = ""
	if guess == "skip":
		fb = _c("Expected: %s %s" % [_correct_option(), _looks_order() if genes.size() == 1 else ""], UI.MUTED)
	elif guess == _correct_option():
		fb = _c("Your prediction %s is right." % guess, UI.GREEN) + " The square shows why."
	else:
		fb = _c("You said %s. The answer is %s." % [guess, _correct_option().to_lower()], UI.AMBER) + " See why below."
	var fl = _rich(fb, 13, UI.IVORY, 210)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(fl)
	var tb = UI.button("Show answers" if mode == "fill" else "Build it myself", self, "_toggle_mode", [], "secondary", Vector2(128, 38))
	tb.add_font_override("font", UI.font(14, "SemiBold"))
	head.add_child(tb)
	box_a.add_child(head)
	_render_square()
	_render_chances()


func _render_guess() -> void:
	box_a.add_child(_h("1 · PREDICT FIRST"))
	box_a.add_child(_rich("[b]What will the children look like?[/b]\nOut of every %d children, how many of each kind? %s" % [
		4 if genes.size() == 1 else 16, _looks_order() if result.phenotypes.size() > 1 else ""], 17, UI.IVORY, 340))
	var tip = _rich("Think: which gametes can each parent make? Which allele is dominant?", 14, UI.MUTED, 340)
	box_a.add_child(tip)
	for o in _options():
		var sub = ""
		if o == "All alike":
			sub = "every child looks the same"
		elif o == "1 : 2 : 1":
			sub = "three different looks"
		var b = UI.button("", self, "_guess", [o], "secondary", Vector2(344, 56))
		var v = UI.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.rect_position = Vector2(18, 6)
		v.rect_size = Vector2(300, 44)
		v.alignment = BoxContainer.ALIGN_CENTER
		v.add_child(UI.label(o, 20, UI.IVORY, "SemiBold"))
		if sub != "":
			v.add_child(UI.label(sub, 12, UI.MUTED))
		b.add_child(v)
		box_a.add_child(b)
	box_a.add_child(UI.spacer(false))
	box_a.add_child(UI.button("Skip: just show me", self, "_guess", ["skip"], "ghost", Vector2(0, 40)))
	box_b.add_child(_h("WHY PREDICT?"))
	box_b.add_child(_rich("Scientists predict before they look. Making a guess first, then checking it, is the fastest way to find out what you really understand.\n\nAfter your guess you will see:\n•  the Punnett square, with the chance of every gamete\n•  the chance of each kind of child, as a fraction and a %\n•  probability questions worked out for this cross", 15, UI.MUTED, 320))


func _guess(o: String) -> void:
	predictions[_key()] = o
	if o != "skip":
		Sound.play("correct" if o == _correct_option() else "wrong")
	_render_predict()


func _render_square() -> void:
	var holder = Control.new()
	holder.rect_min_size = Vector2(344, 276 if mode == "fill" else 318)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	box_a.add_child(holder)
	if mode == "answers":
		var pg = PunnettGrid.new()
		pg.rect_position = Vector2(13, 0)
		pg.rect_size = Vector2(318, 318)
		pg.mouse_filter = Control.MOUSE_FILTER_STOP
		pg.show_probs = true
		holder.add_child(pg)
		pg.setup(result)
		pg.fill_all()
		pg.connect("cell_selected", self, "_on_cell")
		info = _rich("Tap any box: how was it made, and how likely is it?", 13, UI.MUTED, 344)
		box_a.add_child(info)
	else:
		ep = EditablePunnett.new()
		ep.rect_position = Vector2(34, 0)
		ep.rect_size = Vector2(276, 276)
		ep.mouse_filter = Control.MOUSE_FILTER_STOP
		ep.combine_owner = self
		ep.combine_method = "_combine"
		holder.add_child(ep)
		ep.setup(result, false, false)
		ep.connect("slot_selected", self, "_on_slot")
		palette = GridContainer.new()
		palette.columns = 6
		palette.add_constant_override("hseparation", 4)
		palette.add_constant_override("vseparation", 4)
		box_a.add_child(palette)
		var row = UI.hbox(6)
		var chk = UI.button("Check", self, "_check", [], "primary", Vector2(0, 40))
		chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(chk)
		row.add_child(UI.button("Clear box", ep, "clear_selected", [], "secondary", Vector2(110, 40)))
		box_a.add_child(row)
		info = _rich("", 13, UI.IVORY, 344)
		box_a.add_child(info)
		_update_palette()


func _on_cell(r: int, c: int) -> void:
	var cell = result.grid[r][c]
	var n1 = result.top_gametes.size()
	var n2 = result.side_gametes.size()
	var t = "[b]%s[/b] = %s from Parent 1 (1/%d) + %s from Parent 2 (1/%d). " % [
		cell.genotype, _c(cell.top_gamete, UI.P1), n1, _c(cell.side_gamete, UI.P2), n2]
	t += "This box: 1/%d × 1/%d = [b]1/%d[/b]; looks %s." % [n1, n2, n1 * n2, cell.phenotype.to_lower()]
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
	_render_predict()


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
		var b = UI.button(o, self, "_enter", [o], "secondary", Vector2(54, 38))
		b.add_font_override("font", UI.font(15 if o.length() > 2 else 18, "SemiBold"))
		palette.add_child(b)
	if opts.empty():
		info.bbcode_text = "Tap Check when every box is filled." if ep.all_entered() else "Tap an empty box in the square."
	else:
		info.bbcode_text = "Choose what goes in the highlighted box: gametes first (one allele per gene), then the boxes."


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
		info.bbcode_text = _c("All correct!", UI.GREEN) + " Count your boxes and compare with the chances on the right."
		solved = true
		_render_chances()
	else:
		Sound.play("wrong")
		info.bbcode_text = _c("%d box(es) are wrong (red)." % wrong, UI.DANGER) + " A box joins its column gamete and its row gamete. Write dominant alleles first."


# "Chances for one child": the single place for ratios, fractions, % and probability rules.
func _render_chances() -> void:
	_clear(box_b)
	box_b.add_child(_h("CHANCES FOR ONE CHILD"))
	if mode == "fill" and not solved:
		box_b.add_child(_rich("Build the square first.\n\n1  Put each parent's gametes on the edges.\n2  Fill each box: column gamete + row gamete.\n3  Count the boxes of each kind.\n\nThe chances appear here when your square is right, or when you tap Show answers.", 15, UI.MUTED, 320))
		return
	for p in result.phenotypes:
		var row = UI.hbox(6)
		var ic = _offspring_icon(p.key, 30)
		ic.rect_min_size = Vector2(44, 30)
		row.add_child(ic)
		var nm = UI.label(p.key, 14, UI.IVORY, "SemiBold")
		nm.rect_min_size = Vector2(118, 0)
		nm.clip_text = true
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(nm)
		var fr = UI.label(p.fraction, 15, UI.GREEN, "SemiBold")
		fr.rect_min_size = Vector2(44, 0)
		fr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(fr)
		row.add_child(_bar(p.percent / 100.0, 70))
		var pc = UI.label(UI.pct(p.percent), 13, UI.MUTED)
		pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pc)
		box_b.add_child(row)
	var gl = []
	for g in result.genotypes:
		gl.append("[b]%s[/b] %s" % [g.key, g.fraction])
	if genes.size() == 1:
		box_b.add_child(_rich("Genotypes: " + PoolStringArray(gl).join(" · "), 13, UI.MUTED, 320))
	if result.phenotypes.size() > 1:
		box_b.add_child(_rich("Ratio of looks [b]%s[/b]   ·   of genotypes [b]%s[/b]" % [result.phenotypic_ratio, result.genotypic_ratio], 13, UI.IVORY, 320))
	else:
		box_b.add_child(_rich("Every child looks the same: no ratio to find.", 13, UI.IVORY, 320))

	box_b.add_child(_h("PROBABILITY QUESTIONS"))
	var qs = UI.hbox(4)
	for q in QUESTIONS:
		var b = UI.button(q[1], self, "_set_question", [q[0]], "chip", Vector2(0, 36))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed = question == q[0]
		b.add_font_override("font", UI.font(12, "SemiBold"))
		qs.add_child(b)
	box_b.add_child(qs)
	_render_answer()


func _bar(frac: float, w: float, col: Color = UI.GREEN) -> Control:
	var c = Control.new()
	c.rect_min_size = Vector2(w, 22)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back = ColorRect.new()
	back.color = Color(1, 1, 1, 0.08)
	back.rect_position = Vector2(0, 7)
	back.rect_size = Vector2(w, 8)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(back)
	var fill = ColorRect.new()
	fill.color = col
	fill.rect_position = Vector2(0, 7)
	fill.rect_size = Vector2(max(1.0, w * clamp(frac, 0.0, 1.0)), 8)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fill)
	return c


func _set_question(q: String) -> void:
	question = q
	_render_chances()


func _render_answer() -> void:
	match question:
		"and":
			box_b.add_child(_rich(_q_and(), 13, UI.IVORY, 320))
		"or":
			box_b.add_child(_rich(_q_or(), 13, UI.IVORY, 320))
		"given":
			box_b.add_child(_rich(_q_given(), 13, UI.IVORY, 320))
		"four":
			_q_four()


# AND (product rule): independent events -> multiply.
func _q_and() -> String:
	if genes.size() == 1:
		var g = genes[0]
		var r = g.alleles[1]
		var f1 = _allele_fraction(result.parent1.genotype, r)
		var f2 = _allele_fraction(result.parent2.genotype, r)
		var t = "[b]Chance a child is %s%s?[/b] It needs %s from Parent 1 AND %s from Parent 2. Independent events: [b]multiply[/b].\nP(%s%s) = %s × %s = [b]%s[/b] (%s)" % [
			r, r, r, r, r, r, _frac(f1), _frac(f2), _frac(f1 * f2), UI.pct(100.0 * f1 * f2)]
		if f1 * f2 == 0.0:
			t += "\nA parent with no %s can never pass one on, so no %s%s children are possible." % [r, r, r]
		return t
	var lines = ["[b]Two traits at once?[/b] The genes are inherited independently, so [b]multiply[/b] the chances for each trait:"]
	var singles = _single_gene_fractions()
	for p in result.phenotypes:
		var parts = p.key.split(", ")
		lines.append("P(%s) = %s × %s = [b]%s[/b]" % [p.key.to_lower(), singles[0].get(parts[0], "0"), singles[1].get(parts[1], "0"), p.fraction])
	return PoolStringArray(lines).join("\n")


func _single_gene_fractions() -> Array:
	var out = []
	for g in genes:
		var gp = Cross.cross([g], result.parent1.by_gene[g.key], result.parent2.by_gene[g.key])
		var d = {}
		for p in gp.phenotypes:
			d[p.key] = p.fraction
		out.append(d)
	return out


# OR (sum rule): outcomes that cannot happen together -> add.
func _q_or() -> String:
	var target = result.phenotypes[0]
	var parts = []
	var nums = []
	for g in result.genotypes:
		if g.phenotype == target.key:
			parts.append(g.key)
			nums.append(g.fraction)
	var t = "[b]Chance a child looks %s?[/b] It can be %s. A child cannot be two of these at once, so [b]add[/b] them.\n" % [
		target.key.to_lower(), PoolStringArray(parts).join(" OR ")]
	t += "P = %s = [b]%s[/b] (%s)" % [PoolStringArray(nums).join(" + "), target.fraction, UI.pct(target.percent)]
	if nums.size() == 1:
		t += "\nHere only one genotype gives this look, so there is nothing to add."
	return t


# GIVEN (conditional): among the children that look a certain way, which genotype are they?
func _q_given() -> String:
	var target = result.phenotypes[0]
	var rows = []
	var hidden = ""
	for g in result.genotypes:
		if g.phenotype == target.key:
			rows.append([g.key, g.count])
	var t = "[b]A child looks %s. What are its genes?[/b] Count only the %d %s boxes (out of %d):\n" % [
		target.key.to_lower(), target.count, target.key.to_lower(), result.total]
	for r in rows:
		t += "%s: %d of %d = [b]%s[/b]\n" % [r[0], r[1], target.count, Cross.fraction(r[1], target.count)]
	if rows.size() > 1:
		hidden = "So a %s child is not always pure-breeding: it carries a hidden recessive allele with chance [b]%s[/b]." % [
			target.key.to_lower(), Cross.fraction(target.count - rows[0][1], target.count)]
	else:
		hidden = "Every %s child here has the same genes." % target.key.to_lower()
	return t + hidden


# OUT OF 4 (binomial): chance of k children of the rarest kind in a family of 4.
func _q_four() -> void:
	if result.phenotypes.size() < 2:
		box_b.add_child(_rich("Every child looks the same in this cross, so the answer is always \"all 4\". Choose parents that give two kinds of children.", 13, UI.MUTED, 320))
		return
	var rare = result.phenotypes[result.phenotypes.size() - 1]
	for ph in result.phenotypes:
		if ph.count < rare.count:
			rare = ph
	var p = float(rare.count) / result.total
	var rk = rare.key.to_lower()
	box_b.add_child(_rich("[b]4 children: how many will be %s?[/b] Each child is %s on its own, with chance %s." % [rk, rk, rare.fraction], 13, UI.IVORY, 320))
	var choose = [1, 4, 6, 4, 1]
	for k in 5:
		var pk = choose[k] * pow(p, k) * pow(1.0 - p, 4 - k)
		var row = UI.hbox(6)
		var l = UI.label("%d of 4" % k, 13, UI.IVORY, "SemiBold")
		l.rect_min_size = Vector2(52, 0)
		row.add_child(l)
		row.add_child(_bar(pk, 170, UI.AMBER))
		row.add_child(UI.label(UI.pct(100.0 * pk), 13, UI.MUTED))
		box_b.add_child(row)
	var p1k = 4 * p * pow(1.0 - p, 3)
	box_b.add_child(_rich("Exactly 1: 4 orders × %s × (%s)³ = [b]%s[/b]. That is why small families rarely show the exact ratio." % [
		rare.fraction, _frac(1.0 - p), UI.pct(100.0 * p1k)], 12, UI.MUTED, 320))


func _allele_fraction(geno: String, allele: String) -> float:
	var n = 0
	for ch in geno:
		if ch == allele:
			n += 1
	return n / 2.0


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


# --- 3 EXPLAIN -----------------------------------------------------------------------------------

func _render_explain() -> void:
	_clear(box_a)
	_clear(box_b)
	box_a.add_child(_h("3 · WHY IT HAPPENED"))
	box_a.add_child(_rich(_why_text(), 14, UI.IVORY, 344))
	box_a.add_child(UI.spacer(false))
	var nx = _next_idea()
	box_a.add_child(_h("TRY NEXT", UI.AMBER))
	box_a.add_child(_rich(nx[0], 14, UI.IVORY, 344))
	var b = UI.button(nx[1], self, "_do_next", [nx[2]], "primary", Vector2(0, 44))
	b.add_font_override("font", UI.font(16, "SemiBold"))
	box_a.add_child(b)
	_render_test()


# A suggested next experiment, like a lab teacher would give: [text, button label, action].
# The sequence leads through Mendel's work: pure lines -> F1 -> F2 -> test cross -> two traits.
func _next_idea() -> Array:
	if genes.size() == 1:
		var g = genes[0]
		var a = result.parent1.genotype
		var b = result.parent2.genotype
		var d = g.alleles[0]
		var r = g.alleles[1]
		var dl = g.phenotype_of(d + d).to_lower()
		var rl = g.phenotype_of(r + r).to_lower()
		if g.is_homozygous(a) and g.is_homozygous(b) and a != b:
			return ["All children are %s, yet each carries a hidden %s. Cross two of them: does the %s look come back?" % [dl, r, rl],
				"Grow and cross two children", ["step", "grow"]]
		if g.is_homozygous(a) and a == b:
			return ["Like × like gives only like: a pure line. Now cross the two different pure lines, as Mendel did first.",
				"Cross %s × %s" % [d + d, r + r], ["cross", [g.key], d + d, r + r]]
		if not g.is_homozygous(a) and not g.is_homozygous(b):
			return ["A %s child may be %s or %s: they look the same. A test cross with a %s plant (%s) tells them apart." % [dl, d + d, d + r, rl, r + r],
				"Test cross %s × %s" % [d + r, r + r], ["cross", [g.key], d + r, r + r]]
		if (a == r + r) or (b == r + r):
			return ["Now follow two traits at once. Does one trait affect the other?",
				"Two traits: RrYy × RrYy", ["cross", ["seed_shape", "seed_colour"], "RrYy", "RrYy"]]
		return ["Every child looks %s, but some carry a hidden %s. Step 1, question GIVEN, shows how many." % [dl, r],
			"Open GIVEN in step 1", ["given"]]
	if not Mendel.counts_for(result).empty() and not use_mendel:
		return ["Mendel counted 556 peas from this very cross. Do his numbers fit 9 : 3 : 3 : 1?",
			"Test Mendel's data", ["mendel"]]
	if result.phenotypic_ratio != "1:1:1:1":
		return ["A test cross with two traits: the double recessive shows every gamete of the other parent directly.",
			"Test cross RrYy × rryy", ["cross", ["seed_shape", "seed_colour"], "RrYy", "rryy"]]
	return ["You have followed Mendel's path. Practise in the garden game, or test yourself in the quiz.",
		"Practice & quiz", ["hub"]]


func _do_next(action: Array) -> void:
	match action[0]:
		"step":
			_set_step(action[1])
		"cross":
			_example(["", action[1], action[2], action[3]])
			_set_step("predict")
		"given":
			question = "given"
			if predictions.get(_key(), "") == "":
				predictions[_key()] = "skip"
			_set_step("predict")
		"mendel":
			_set_mendel()
		"hub":
			main.go("game_hub")


# Plain-language reasoning built from this cross: gametes -> children -> looks (-> multiply).
func _why_text() -> String:
	var t = ""
	for g in genes:
		var a = result.parent1.by_gene[g.key]
		var b = result.parent2.by_gene[g.key]
		t += "[b]%s[/b]\n" % g.name
		t += "%s  %s\n" % [_c("Parent 1 (%s)" % a, UI.P1), _gives(a)]
		t += "%s  %s\n" % [_c("Parent 2 (%s)" % b, UI.P2), _gives(b)]
		var gp = Cross.cross([g], a, b)
		var kids = []
		for x in gp.genotypes:
			kids.append("%s %s (%s)" % [x.key, x.fraction, g.phenotype_of(x.key).to_lower()])
		t += "Children: %s\n" % PoolStringArray(kids).join(", ")
		var d = g.alleles[0]
		var r = g.alleles[1]
		t += _c("%s is dominant: one %s is enough to look %s. Only %s%s looks %s.\n\n" % [
			d, d, g.phenotype_of(d + d).to_lower(), r, r, g.phenotype_of(r + r).to_lower()], UI.MUTED)
	if genes.size() == 2:
		t += "[b]Both traits[/b]: the two genes are passed on independently, so the chances multiply (see AND in step 1).\n\n"
	t += "[b]Expected:[/b] %s %s" % [_correct_option(), _looks_order()]
	return t


func _gives(g: String) -> String:
	if g[0] == g[1]:
		return "always passes on %s." % g[0]
	return "passes on %s or %s, each with chance 1/2." % [g[0], g[1]]


func _render_test() -> void:
	box_b.add_child(_h("TEST IT WITH REAL COUNTS"))
	var row = UI.hbox(4)
	for n in [8, 100, 1000]:
		var b = UI.button("%d grown" % n if n == 8 else str(n), self, "_set_n", [n], "chip", Vector2(0, 38))
		b.pressed = test_n == n and not use_mendel
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_font_override("font", UI.font(14, "SemiBold"))
		row.add_child(b)
	var mc = Mendel.counts_for(result)
	if not mc.empty():
		var mb = UI.button("Mendel", self, "_set_mendel", [], "chip", Vector2(0, 38))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed = use_mendel
		mb.add_font_override("font", UI.font(14, "SemiBold"))
		row.add_child(mb)
	box_b.add_child(row)

	var observed = []
	var note = ""
	if use_mendel:
		observed = mc
		note = "Mendel's own F2 counts (1866): " + Mendel.note_for(result)
	else:
		var s = _test_sample()
		for c in s.comparison:
			observed.append(c.observed_count)
		note = "The 8 plants from step 2 (Grow)." if test_n == 8 else "%d new random offspring." % test_n
	box_b.add_child(_rich(note, 12, UI.MUTED, 320))

	var fr = []
	for p in result.phenotypes:
		fr.append(float(p.count) / result.total)
	var t = Stats.chi_square(observed, fr)
	var total = 0
	for o in observed:
		total += o
	for i in result.phenotypes.size():
		var r = UI.hbox(6)
		var ic = _offspring_icon(result.phenotypes[i].key, 26 if genes.size() == 1 else 40)
		ic.rect_min_size = Vector2(40, 26)
		r.add_child(ic)
		var nm = UI.label(result.phenotypes[i].key, 13, UI.IVORY, "SemiBold")
		nm.rect_min_size = Vector2(110, 0)
		nm.clip_text = true
		r.add_child(nm)
		var v = UI.vbox(0)
		v.add_child(_bar(float(observed[i]) / max(1, total), 90, UI.GREEN))
		v.add_child(_bar(fr[i], 90, UI.DIM))
		r.add_child(v)
		var nums = UI.label("%d  /  %s" % [observed[i], _num(t.rows[i].expected)], 13, UI.IVORY)
		nums.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(nums)
		box_b.add_child(r)
	box_b.add_child(_rich("Bars: " + _c("counted", UI.GREEN) + " above, " + _c("expected", UI.DIM) + " below.   Numbers: counted / expected.", 12, UI.MUTED, 320))
	if result.phenotypes.size() < 2:
		box_b.add_child(_rich("Every child looks the same, so there is nothing to test: all %d match." % total, 13, UI.MUTED, 320))
		return
	var e = _c("χ² test: ", UI.AMBER) + Stats.explain(t)
	if t.n < 5 * result.phenotypes.size():
		e += _c(" With so few plants the test is weak: try 100 or 1000.", UI.AMBER)
	box_b.add_child(_rich(e, 13, UI.IVORY, 320))
	if not use_mendel and test_n != 8:
		box_b.add_child(UI.button("Count again", self, "_count_again", [], "secondary", Vector2(0, 38)))


func _test_sample() -> Dictionary:
	if test_n == 8:
		if grow_sim.empty():
			grow_sim = Cross.simulate(result, 8, grow_seed)
		return grow_sim
	if test_sim.empty() or test_sim.n != test_n:
		test_sim = Cross.simulate(result, test_n, test_seed)
	return test_sim


func _set_n(n: int) -> void:
	test_n = n
	use_mendel = false
	_render_explain()


func _set_mendel() -> void:
	use_mendel = true
	_render_explain()


func _count_again() -> void:
	test_seed += 1
	test_sim = {}
	Sound.play("breed")
	_render_explain()


# --- 2 GROW --------------------------------------------------------------------------------------
# The parents and 8 offspring as real plants. Tap two offspring and cross them to breed the
# next generation (F1 -> F2 -> F3, as Mendel did).

func _ensure_lab() -> void:
	if lab:
		return
	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": []})
	grow_root = Spatial.new()
	world.add_child(grow_root)
	rig = add_orbit_camera()
	rig.min_distance = 0.6
	rig.max_distance = 6.0
	rig.connect("tapped", self, "_on_grow_tap")
	for c in [UI.P1, UI.P2]:
		var m = SpatialMaterial.new()
		m.flags_unshaded = true
		m.albedo_color = c
		disc_mats.append(m)
	grow_panel = _panel(Vector2(278, 420), Vector2(734, 170), 14, 10)
	grow_box = UI.vbox(6)
	grow_panel.add_child(grow_box)


func _cell_pheno(cell: Dictionary) -> Dictionary:
	var ph = {}
	for gi in genes.size():
		ph[genes[gi].key] = cell.phenotypes[gi]
	return ph


func _parent_pheno(pd: Dictionary) -> Dictionary:
	var ph = {}
	for t in traits:
		ph[t] = Pea.gene(t).phenotype_of(pd[t])
	return ph


func _render_grow() -> void:
	if grow_sim.empty():
		grow_sim = Cross.simulate(result, 8, grow_seed)
	_build_grow_3d()
	_render_grow_panel()


func _build_grow_3d() -> void:
	for ch in grow_root.get_children():
		ch.queue_free()
	discs = []
	var has_seed = traits.has("seed_shape") or traits.has("seed_colour")
	var any_tall = false
	var pd = [p1, p2]
	for i in 2:
		var pos = Vector3(-1.9 + i * 0.62, 0, -0.1)
		lab.add_pedestal(pos, 0.24, grow_root)
		var ph = _parent_pheno(pd[i])
		if ph.get("stem_length", "Tall") == "Tall":
			any_tall = true
		var plant = PeaPlant.new()
		grow_root.add_child(plant)
		plant.translation = pos
		plant.build(ph, [], 0, 11 + i * 5, true, false)
		grow_root.add_child(_disc(pos + Vector3(0, -0.165, 0), 0.2, disc_mats[i]))
		if has_seed:
			grow_root.add_child(_pea_mesh(ph, pos + Vector3(0, -0.12, 0.2), i))
	for i in grow_sim.samples.size():
		var cell = grow_sim.samples[i]
		var ph = _cell_pheno(cell)
		if ph.get("stem_length", "Tall") == "Tall":
			any_tall = true
		var pos = Vector3(-0.5 + (i % 4) * 0.5 + (0.25 if i < 4 else 0.0), -0.19, -0.55 + (i / 4) * 0.75)
		var plant = PeaPlant.new()
		grow_root.add_child(plant)
		plant.translation = pos
		plant.build(ph, [], 0, 30 + i + grow_seed * 8, true, false)
		var d = _disc(pos + Vector3(0, 0.005, 0), 0.19, disc_mats[0])
		d.visible = false
		grow_root.add_child(d)
		discs.append(d)
		if has_seed:
			grow_root.add_child(_pea_mesh(ph, pos + Vector3(0, 0.05, 0.19), i))
		var a = Area.new()
		a.collision_layer = 8
		a.collision_mask = 0
		a.monitoring = false
		var cs = CollisionShape.new()
		var box = BoxShape.new()
		box.extents = Vector3(0.18, 0.4 if ph.get("stem_length", "Tall") == "Tall" else 0.2, 0.18)
		cs.shape = box
		a.add_child(cs)
		a.translation = pos + Vector3(0, box.extents.y, 0)
		a.set_meta("pick", {"type": "offspring", "index": i})
		grow_root.add_child(a)
	_update_discs()
	if any_tall:
		rig.frame(Vector3(-1.2, 0.3, 0.0), 5.0, 0.0, -0.42, true)
	else:
		rig.frame(Vector3(-1.1, -0.05, 0.0), 4.0, 0.0, -0.5, true)


func _disc(pos: Vector3, r: float, mat: Material) -> MeshInstance:
	var m = CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.008
	m.radial_segments = 24
	var mi = MeshInstance.new()
	mi.mesh = m
	mi.material_override = mat
	mi.translation = pos
	return mi


# The pea each plant grew from (seed shape and colour are traits of the seed itself).
func _pea_mesh(ph: Dictionary, pos: Vector3, variant: int) -> MeshInstance:
	var mi = MeshInstance.new()
	mi.mesh = Assets.seed_mesh(ph.get("seed_shape", "Round") == "Round", ph.get("seed_colour", "Yellow"), variant)
	mi.material_override = Assets.mat_seed
	mi.scale = Vector3.ONE * 0.05
	mi.translation = pos
	return mi


func _update_discs() -> void:
	for i in discs.size():
		var k = chosen.find(i)
		discs[i].visible = k >= 0
		if k >= 0:
			discs[i].material_override = disc_mats[k]


func _render_grow_panel() -> void:
	_clear(grow_box)
	var row = UI.hbox(8)
	var counted = []
	for c in grow_sim.comparison:
		counted.append("[b]%d[/b] %s" % [c.observed_count, c.phenotype.to_lower()])
	var t = _rich("[b]2 · GROW[/b]   These 8 children: %s.   %s" % [
		PoolStringArray(counted).join(" · "), _c("Expected " + _correct_option(), UI.MUTED)], 14, UI.IVORY, 300)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(t)
	var again = UI.button("Grow again", self, "_grow_again", [], "secondary", Vector2(124, 40))
	again.add_font_override("font", UI.font(15, "SemiBold"))
	row.add_child(again)
	grow_box.add_child(row)
	var tiles = UI.hbox(4)
	var per = 1 if genes.size() == 1 or (traits.has("seed_shape") and traits.has("seed_colour")) else 2
	for i in grow_sim.samples.size():
		var cell = grow_sim.samples[i]
		var k = chosen.find(i)
		var b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.rect_min_size = Vector2(84, 50)
		var border = Color(0, 0, 0, 0) if k < 0 else (UI.P1 if k == 0 else UI.P2)
		b.add_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.05 if k < 0 else 0.14), 10, border, 0 if k < 0 else 3))
		b.add_stylebox_override("hover", UI.box(Color(1, 1, 1, 0.1), 10, border, 0 if k < 0 else 3))
		b.add_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.16), 10, UI.AMBER, 2))
		b.connect("pressed", self, "_choose", [i])
		var n = UI.label(str(i + 1), 11, UI.DIM, "SemiBold")
		n.rect_position = Vector2(6, 3)
		b.add_child(n)
		var isz = 44 if per == 1 else 64
		var ic = _offspring_icon(cell.phenotype, isz)
		ic.rect_position = Vector2((84 - isz) / 2 + 4, 3)
		b.add_child(ic)
		tiles.add_child(b)
	grow_box.add_child(tiles)
	var r3 = UI.hbox(8)
	var info_t = ""
	if chosen.empty():
		info_t = "Tap a child (here or on the plants) to see its genes. Choose two to breed the next generation."
	else:
		var parts = []
		for k in chosen.size():
			var cell = grow_sim.samples[chosen[k]]
			parts.append(_c("Child %d" % (chosen[k] + 1), UI.P1 if k == 0 else UI.P2) + " [b]%s[/b] %s (%s + %s)" % [
				cell.genotype, cell.phenotype.to_lower(), cell.top_gamete, cell.side_gamete])
		info_t = PoolStringArray(parts).join("   ·   ")
		if chosen.size() == 1:
			info_t += "   Tap one more to breed."
	var it = _rich(info_t, 13, UI.IVORY, 300)
	it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r3.add_child(it)
	var cb = UI.button("Cross these two  ›", self, "_cross_chosen", [], "primary", Vector2(190, 42))
	cb.add_font_override("font", UI.font(15, "SemiBold"))
	cb.disabled = chosen.size() < 2
	r3.add_child(cb)
	grow_box.add_child(r3)


func _choose(i: int) -> void:
	if chosen.has(i):
		chosen.erase(i)
	else:
		if chosen.size() >= 2:
			chosen.pop_front()
		chosen.append(i)
	_update_discs()
	_render_grow_panel()


func _on_grow_tap(pos: Vector2) -> void:
	if step != "grow":
		return
	var hit = rig.pick(pos, 8)
	if not hit.empty() and hit.type == "offspring":
		Sound.play("click")
		_choose(hit.index)


func _grow_again() -> void:
	grow_seed += 1
	grow_sim = {}
	chosen = []
	Sound.play("breed")
	_render_grow()


func _cross_chosen() -> void:
	if chosen.size() < 2:
		return
	var a = grow_sim.samples[chosen[0]]
	var b = grow_sim.samples[chosen[1]]
	p1 = _split(a.genotype)
	p2 = _split(b.genotype)
	generation += 1
	if filial > 0:
		filial += 1
	grow_seed += 1
	Sound.play("breed")
	_recompute()
	toast("%s: parents %s × %s. Predict what they will give!" % [_gen_label(), _geno(p1), _geno(p2)])
