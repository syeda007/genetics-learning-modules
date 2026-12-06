# Illustration / mini-activity for each lesson. Numbers come from the genetics engine.
extends Control

const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")

var kind = ""
var _geno = "Tt"
var _geno_widgets = {}
var _chance_box: VBoxContainer
var _chance_seed = 1


func setup(p_kind: String, size: Vector2) -> void:
	kind = p_kind
	rect_min_size = size
	rect_size = size
	mouse_filter = Control.MOUSE_FILTER_PASS
	match kind:
		"mendel":
			_build_mendel()
		"genotype":
			_build_genotype()
		"punnett":
			_build_punnett()
		"ratios":
			_build_ratios()
		"chance":
			_build_chance()
		"summary":
			_build_summary()
		"dominance":
			_build_dominance()
		"cross_steps":
			_build_cross_steps()
	update()


# --- Mendel's seven characters --------------------------------------------------------------

func _build_mendel() -> void:
	var i = 0
	for key in Pea.ORDER:
		var g = Pea.gene(key)
		var col = i % 2
		var row = i / 2
		var h = HBoxContainer.new()
		h.add_constant_override("separation", 6)
		h.rect_position = Vector2(col * 360, row * 52)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(h)
		var name_l = UI.label(g.name, 15, UI.MUTED)
		name_l.rect_min_size = Vector2(100, 0)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(name_l)
		for k in 2:
			h.add_child(TraitIcon.new().setup(key, g.phenotype_order[k], 38))
			var l = UI.label(g.phenotype_order[k] + ("\ndominant" if k == 0 else "\nrecessive"), 13, UI.IVORY if k == 0 else UI.MUTED, "Medium")
			l.rect_min_size = Vector2(72, 0)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(l)
		i += 1


# --- genotype / phenotype toggle ------------------------------------------------------------------

func _build_genotype() -> void:
	var g = Pea.gene("stem_length")
	var row = HBoxContainer.new()
	row.add_constant_override("separation", 10)
	row.rect_position = Vector2(0, 10)
	add_child(row)
	for geno in g.genotype_order():
		var b = UI.button(geno, self, "_on_geno", [geno], "chip", Vector2(90, 56))
		row.add_child(b)
		_geno_widgets[geno] = b
	var icon = TraitIcon.new().setup("stem_length", "Tall", 150)
	icon.rect_position = Vector2(20, 80)
	add_child(icon)
	_geno_widgets["icon"] = icon
	var info = UI.rich("", 19)
	info.rect_position = Vector2(220, 90)
	info.rect_size = Vector2(450, 160)
	add_child(info)
	_geno_widgets["info"] = info
	_on_geno("Tt")


func _on_geno(geno: String) -> void:
	_geno = geno
	var g = Pea.gene("stem_length")
	for k in g.genotype_order():
		_geno_widgets[k].pressed = (k == geno)
	var ph = g.phenotype_of(geno)
	_geno_widgets.icon.set_trait("stem_length", ph)
	var z = g.zygosity(geno)
	var why = "T is dominant: one copy is enough to make the plant tall." if geno == "Tt" else ("Both alleles are T." if geno == "TT" else "No T allele, so the recessive trait (dwarf) shows.")
	_geno_widgets.info.bbcode_text = "Genotype: [b]%s[/b]\nPhenotype: [b]%s[/b]\nThis pair is [b]%s[/b].\n\n[color=#a3aea7]%s[/color]" % [geno, ph, z, why]


# --- types of dominance ----------------------------------------------------------------------------

func _build_dominance() -> void:
	var titles = ["Complete dominance", "Incomplete dominance", "Codominance"]
	var subs = ["Pea seed shape (what you see)", "Pea starch grains (microscope)", "Not in Mendel's peas; e.g. human AB blood group"]
	for i in 3:
		var v = UI.vbox(4)
		v.rect_position = Vector2(i * 236 + 12, 8)
		v.rect_size = Vector2(204, 60)
		add_child(v)
		v.add_child(UI.label(titles[i], 16, UI.GREEN, "SemiBold"))
		var s = UI.label(subs[i], 13, UI.MUTED, "Regular", true)
		s.rect_min_size = Vector2(200, 0)
		v.add_child(s)


func _draw() -> void:
	if kind == "dominance":
		_draw_dominance()
	elif kind == "alleles":
		_draw_alleles()
	elif kind == "laws":
		_draw_laws()


func _draw_dominance() -> void:
	for i in 3:
		draw_style_box(UI.box(UI.SURFACE_2, 14, UI.LINE, 1), Rect2(Vector2(i * 236, 0), Vector2(226, 220)))
	var f = UI.font(15, "SemiBold")
	var labels = ["RR", "Rr", "rr"]
	# Complete: seeds
	for k in 3:
		var c = Vector2(40 + k * 70, 130)
		_seed(c, 20, k < 2, Color("d9c27a"))
		_text_c(f, labels[k], Vector2(c.x, 190), UI.IVORY)
	# Incomplete: starch grain size (large / intermediate / small)
	var sizes = [13.0, 9.0, 5.5]
	for k in 3:
		var c = Vector2(236 + 40 + k * 70, 130)
		draw_circle(c, 26, Color(1, 1, 1, 0.06))
		for j in 4:
			var off = Vector2(cos(j * 1.7), sin(j * 1.7)) * (sizes[k] * 0.9)
			draw_circle(c + off * (0.0 if j == 0 else 1.0), sizes[k] * (1.0 if j == 0 else 0.6), Color(0.92, 0.9, 0.82, 0.85))
		_text_c(f, labels[k], Vector2(c.x, 190), UI.IVORY)
	# Codominance: both shown
	var gl = ["A", "AB", "B"]
	var cols = [Color("c9705f"), null, Color("5f8fc9")]
	for k in 3:
		var c = Vector2(472 + 40 + k * 70, 130)
		if k == 1:
			draw_circle(c, 20, cols[0])
			var half = PoolVector2Array()
			for j in 21:
				var a = -PI / 2 + PI * j / 20.0
				half.append(c + Vector2(cos(a), sin(a)) * 20)
			draw_colored_polygon(half, cols[2])
		else:
			draw_circle(c, 20, cols[k])
		_text_c(f, gl[k], Vector2(c.x, 190), UI.IVORY)


func _seed(c: Vector2, r: float, round_shape: bool, col: Color) -> void:
	var pts = PoolVector2Array()
	for i in 28:
		var a = TAU * i / 28
		var rr = r if round_shape else r * (0.86 + 0.1 * sin(a * 5.0 + 0.7) + 0.05 * sin(a * 9.0))
		pts.append(c + Vector2(cos(a), sin(a) * 0.92) * rr)
	draw_colored_polygon(pts, col)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.3, col.lightened(0.2))


# --- chromosomes and alleles ----------------------------------------------------------------------

func _draw_alleles() -> void:
	var f = UI.font(16, "SemiBold")
	var fs = UI.font(14)
	var cols = [UI.P1, UI.P2]
	var names = ["from Parent 1", "from Parent 2"]
	var alle = ["T", "t"]
	for i in 2:
		var x = 150 + i * 120
		var rect = Rect2(Vector2(x - 18, 20), Vector2(36, 200))
		draw_style_box(UI.box(Color(cols[i].r, cols[i].g, cols[i].b, 0.25), 18, cols[i], 2), rect)
		draw_rect(Rect2(Vector2(x - 18, 100), Vector2(36, 24)), cols[i])
		_text_c(f, alle[i], Vector2(x, 118), UI.BG)
		_text_c(fs, names[i], Vector2(x, 244), cols[i])
	draw_line(Vector2(290, 112), Vector2(400, 112), UI.MUTED, 1.5, true)
	draw_string(fs, Vector2(408, 108), "Same locus (place) on both", UI.IVORY)
	draw_string(fs, Vector2(408, 128), "copies: the gene for stem length.", UI.IVORY)
	draw_string(fs, Vector2(408, 168), "T and t are two alleles of", UI.MUTED)
	draw_string(fs, Vector2(408, 188), "that gene. Genotype: Tt.", UI.MUTED)


func _draw_laws() -> void:
	var f = UI.font(20, "SemiBold")
	var fs = UI.font(14)
	# segregation
	draw_string(fs, Vector2(10, 18), "Segregation", UI.GREEN)
	_text_c(f, "Tt", Vector2(90, 60), UI.IVORY)
	for k in 2:
		var p = Vector2(50 + k * 80, 140)
		draw_line(Vector2(90, 70), p - Vector2(0, 24), UI.MUTED, 1.5, true)
		draw_arc(p, 22, 0, TAU, 32, UI.TEAL, 2.0, true)
		_text_c(f, ["T", "t"][k], p + Vector2(0, 7), UI.TEAL)
	_text_c(fs, "each gamete gets one", Vector2(90, 190), UI.MUTED)
	# independent assortment
	draw_string(fs, Vector2(260, 18), "Independent assortment", UI.GREEN)
	_text_c(f, "RrYy", Vector2(460, 60), UI.IVORY)
	var gams = ["RY", "Ry", "rY", "ry"]
	for k in 4:
		var p = Vector2(310 + k * 100, 140)
		draw_line(Vector2(460, 70), p - Vector2(0, 22), UI.MUTED, 1.5, true)
		draw_style_box(UI.box(Color(UI.TEAL.r, UI.TEAL.g, UI.TEAL.b, 0.15), 20, UI.TEAL, 2), Rect2(p - Vector2(34, 20), Vector2(68, 40)))
		_text_c(f, gams[k], p + Vector2(0, 7), UI.TEAL)
	_text_c(fs, "all four combinations, 1/4 each", Vector2(460, 190), UI.MUTED)


func _text_c(font: Font, text: String, p: Vector2, col: Color) -> void:
	var sz = font.get_string_size(text)
	draw_string(font, Vector2(p.x - sz.x * 0.5, p.y), text, col)


# --- making a cross ------------------------------------------------------------------------------

func _build_cross_steps() -> void:
	var steps = [["1  Choose", "two contrasting parents"], ["2  Emasculate", "remove anthers"], ["3  Pollinate", "transfer pollen, cover"], ["4  Harvest", "collect and sow seeds"]]
	for i in 4:
		var p = UI.panel(10, 8, UI.SURFACE_2)
		p.rect_position = Vector2(i * 176, 0)
		p.rect_size = Vector2(166, 150)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		var v = UI.vbox(4)
		p.add_child(v)
		v.add_child(UI.label(steps[i][0], 16, UI.GREEN, "SemiBold"))
		var ic
		if i == 0:
			var hb = UI.hbox(4)
			hb.add_child(TraitIcon.new().setup("stem_length", "Tall", 48))
			hb.add_child(TraitIcon.new().setup("stem_length", "Dwarf", 48))
			ic = hb
		elif i == 3:
			ic = TraitIcon.new().setup("pod_shape", "Inflated", 56)
		else:
			ic = TraitIcon.new().setup("flower_colour", "Purple", 56)
		v.add_child(ic)
		var l = UI.label(steps[i][1], 13, UI.MUTED, "Regular", true)
		l.rect_min_size = Vector2(140, 0)
		v.add_child(l)


# --- Punnett practice ----------------------------------------------------------------------------

func _build_punnett() -> void:
	var res = Cross.cross(Pea.genes(["stem_length"]), "Tt", "Tt")
	var pg = PunnettGrid.new()
	pg.rect_position = Vector2(0, 0)
	pg.rect_size = Vector2(236, 236)
	pg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pg)
	pg.setup(res)
	var l = UI.rich("Parents: [color=#62b8b1]Tt[/color] × [color=#e3ab4c]Tt[/color]\n\n[b]Try it: tap each empty box.[/b]\n\nEach letter keeps its parent's colour, so you can see that every box has [b]one allele from each parent[/b].", 16)
	l.rect_position = Vector2(262, 30)
	l.rect_size = Vector2(420, 200)
	add_child(l)


# --- ratios table (computed live) --------------------------------------------------------------

func _build_ratios() -> void:
	var g = Pea.genes(["stem_length"])
	var rows = [["TT × TT", "TT", "TT", "true-breeding"], ["Tt × TT", "Tt", "TT", "hetero × homo"],
		["Tt × Tt", "Tt", "Tt", "two hybrids"], ["Tt × tt", "Tt", "tt", "test cross"]]
	var v = UI.vbox(6)
	add_child(v)
	var head = _row(["Cross", "Genotypic ratio", "Phenotypic ratio", ""], UI.MUTED, 14)
	v.add_child(head)
	for r in rows:
		var res = Cross.cross(g, r[1], r[2])
		var gl = PoolStringArray()
		for x in res.genotypes:
			gl.append(x.key)
		var pl = PoolStringArray()
		for x in res.phenotypes:
			pl.append(x.key.to_lower())
		v.add_child(_row([r[0], "%s  (%s)" % [res.genotypic_ratio.replace(":", " : "), gl.join(" : ")],
			"%s  (%s)" % [res.phenotypic_ratio.replace(":", " : "), pl.join(" : ")], r[3]], UI.IVORY, 17))


func _row(cells: Array, col: Color, size: int) -> HBoxContainer:
	var widths = [110, 230, 230, 120]
	var h = UI.hbox(6)
	for i in cells.size():
		var l = UI.label(cells[i], size if i < 3 else 14, col if i < 3 else UI.AMBER, "SemiBold" if i == 0 else "Regular")
		l.rect_min_size = Vector2(widths[i], 36)
		l.valign = Label.VALIGN_CENTER
		h.add_child(l)
	return h


# --- chance ----------------------------------------------------------------------------------------

func _build_chance() -> void:
	var row = UI.hbox(10)
	add_child(row)
	row.add_child(UI.label("Rr × Rr: grow", 17, UI.IVORY))
	for n in [10, 100, 1000]:
		row.add_child(UI.button("%d seeds" % n, self, "_on_grow", [n], "secondary", Vector2(130, 54)))
	_chance_box = UI.vbox(8)
	_chance_box.rect_position = Vector2(0, 76)
	_chance_box.rect_size = Vector2(700, 160)
	add_child(_chance_box)
	_on_grow(10)


func _on_grow(n: int) -> void:
	_chance_seed += 1
	var res = Cross.cross(Pea.genes(["seed_shape"]), "Rr", "Rr")
	var sim = Cross.simulate(res, n, _chance_seed * 31)
	for ch in _chance_box.get_children():
		ch.queue_free()
	_chance_box.add_child(UI.label("%d seeds grown" % n, 16, UI.MUTED))
	for row in sim.comparison:
		var h = UI.hbox(10)
		h.add_child(TraitIcon.new().setup("seed_shape", row.phenotype, 34))
		var l = UI.label("%s: observed %d (%s), expected %s" % [row.phenotype, row.observed_count, UI.pct(row.observed_percent), UI.pct(row.expected_percent)], 16, UI.IVORY)
		l.rect_min_size = Vector2(380, 0)
		h.add_child(l)
		var bar = Control.new()
		bar.rect_min_size = Vector2(220, 22)
		var bg = ColorRect.new()
		bg.color = Color(1, 1, 1, 0.07)
		bg.rect_size = Vector2(220, 22)
		bar.add_child(bg)
		var e = ColorRect.new()
		e.color = UI.GREEN
		e.rect_size = Vector2(220 * row.expected_percent / 100.0, 10)
		bar.add_child(e)
		var o = ColorRect.new()
		o.color = UI.AMBER
		o.rect_position = Vector2(0, 12)
		o.rect_size = Vector2(max(2.0, 220 * row.observed_percent / 100.0), 10)
		bar.add_child(o)
		h.add_child(bar)
		_chance_box.add_child(h)
	_chance_box.add_child(UI.rich("[color=#8cc56c]green = expected[/color]   [color=#e3ab4c]amber = observed[/color]", 14))


# --- summary ----------------------------------------------------------------------------------------

func _build_summary() -> void:
	var v = UI.vbox(6)
	add_child(v)
	var Lessons = load("res://content/lessons.gd")
	for s in Lessons.SUMMARY:
		var l = UI.label("•  " + s, 16, UI.IVORY, "Regular", true)
		l.rect_min_size = Vector2(700, 0)
		v.add_child(l)
