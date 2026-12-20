# Dihybrid cross: two of Mendel's characteristics followed together, from pure parents
# (e.g. RRYY x rryy) to the F2, with a 4 x 4 Punnett square at every cross.
#
# It is the monohybrid screen (screens/monohybrid.gd) with the theory of two genes:
#   Choose         tap two characteristics (tap again to drop one).
#   1 Parents      RRYY and rryy: pure for both genes. Each makes one kind of gamete, RY or ry.
#   2 F1           the square fills with RrYy: heterozygous for both genes, a dihybrid.
#                  Both dominant traits show.
#   3 F2           RrYy x RrYy. Independent assortment: each F1 makes 4 kinds of gamete
#                  (RY, Ry, rY, ry), 1/4 each, so the square has 16 equally likely boxes:
#                  9 genotypes (1:2:1:2:4:2:1:2:1) and 4 phenotypes (9:3:3:1), two of them
#                  new mixes (recombinants). Each gene on its own still gives 3:1.
#                  The 4 F2 children shown are one of each kind of plant.
#   4 Probability  the product rule: 3/4 x 3/4 = 9/16, 1/4 x 1/4 = 1/16 ..., and Mendel's
#                  counts (315 : 108 : 101 : 32 for seed shape and colour).
#
# params: traits (two Pea trait keys: skips the choosing screen)
extends "res://screens/monohybrid.gd"

const LAVENDER = Color("c89cf0")

var gene2
var chosen = []           # card indices picked on the choosing screen


func _title() -> String:
	return "Dihybrid cross"


func _open() -> void:
	var t = params.get("traits", [])
	if t is Array and t.size() == 2 and Pea.ORDER.has(t[0]) and Pea.ORDER.has(t[1]) and t[0] != t[1]:
		_start(t, true)
	else:
		_show_picker(true)


# --- choosing two characteristics -------------------------------------------------------------

func _picker_text() -> Array:
	return ["Choose two characteristics",
		"Tap two. Mendel followed seed shape and seed colour together; any two work the same way."]


func _show_picker(first: bool = false) -> void:
	chosen = []
	._show_picker(first)


func _picked(i: int) -> bool:
	return chosen.has(i)


func _pick(i: int) -> void:
	if phase != "pick" or busy:
		return
	if chosen.has(i):
		chosen.erase(i)
		Sound.play("click")
		_pick_hover(i, false)
		return
	chosen.append(i)
	Sound.play("click")
	_pick_hover(i, true)
	if chosen.size() == 2:
		busy = true
		var keys = [Pea.ORDER[chosen[0]], Pea.ORDER[chosen[1]]]
		_after(0.45, "_zoom_cards", [chosen.duplicate(), keys])


func _set_traits(t) -> void:
	var keys = []
	for k in Pea.ORDER:
		if t.has(k):
			keys.append(k)
	traits = keys
	trait = keys[0]
	gene = Pea.gene(keys[0])
	gene2 = Pea.gene(keys[1])


func _zoom_cards(chosen_idx: Array, arg) -> void:
	busy = false
	._zoom_cards(chosen_idx, arg)


# --- the two genes -----------------------------------------------------------------------------

func _g(gi: int):
	return gene if gi == 0 else gene2


func _dl(gi: int) -> String:
	return _g(gi).alleles[0]


func _rl(gi: int) -> String:
	return _g(gi).alleles[1]


func _dlook(gi: int) -> String:
	var g = _g(gi)
	return g.phenotype_of(g.alleles[0] + g.alleles[0])


func _rlook(gi: int) -> String:
	var g = _g(gi)
	return g.phenotype_of(g.alleles[1] + g.alleles[1])


# One gene's part of a genotype ("Rr", or "R_" meaning R with either allele) as a look.
func _part_look(gi: int, part: String) -> String:
	if part[1] == "_":
		return _dlook(gi)
	return _g(gi).phenotype_of(part)


func _part_dom(gi: int, part: String) -> bool:
	return _part_look(gi, part) == _dlook(gi)


func _looks(geno: String) -> Array:
	return [[traits[0], _part_look(0, geno.substr(0, 2))], [traits[1], _part_look(1, geno.substr(2, 2))]]


func _look(geno: String) -> String:
	var lk = _looks(geno)
	return "%s, %s" % [lk[0][1], lk[1][1]]


# The look of a phenotype class written in lower case: "round yellow".
func _words(d0: bool, d1: bool) -> String:
	return ("%s %s" % [_dlook(0) if d0 else _rlook(0), _dlook(1) if d1 else _rlook(1)]).to_lower()


func _dd() -> String:
	return _dl(0) + _dl(0) + _dl(1) + _dl(1)


func _rr() -> String:
	return _rl(0) + _rl(0) + _rl(1) + _rl(1)


func _dr() -> String:
	return _dl(0) + _rl(0) + _dl(1) + _rl(1)


func _p_genos() -> Array:
	return [_dd(), _rr()]


func _f1_genos() -> Array:
	return [_dr(), _dr()]


func _kid_ball() -> float:
	return 30.0


func _parent_ball() -> float:
	return 42.0


func _sq_beats() -> Array:
	if gen == 0:
		return ["gametes", "fert", "geno", "pheno"]
	return ["gametes", "fert", "geno", "pheno", "each"]


func _pr_beats() -> Array:
	return ["each", "both", "rec", "mix", "dihyb", "real"]


# Boxes whose genotype matches a pattern like "R_yy" ("_": either allele).
func _matches(geno: String, pat: String) -> bool:
	for gi in 2:
		var p = pat.substr(gi * 2, 2)
		var g = geno.substr(gi * 2, 2)
		if p[1] == "_":
			if not _part_dom(gi, g):
				return false
		elif p != g:
			return false
	return true


func _count_of(key: String) -> int:
	var n = 0
	for row in result.grid:
		for c in row:
			if key.find("_") >= 0:
				if _matches(c.genotype, key):
					n += 1
			elif c.genotype == key:
				n += 1
	return n


func _zyg(geno: String, short: bool) -> Array:
	if geno.find("_") >= 0:
		return ["%d of 16 boxes" % _count_of(geno), _class_col(geno)]
	var het = 0
	for gi in 2:
		var p = geno.substr(gi * 2, 2)
		if p[0] != p[1]:
			het += 1
	if het == 0:
		return ["Homozygous" if short else "Homozygous for both · pure line", UI.GREEN]
	if het == 2:
		return ["Heterozygous ×2" if short else "Heterozygous for both · dihybrid", UI.AMBER]
	return ["Hom. + het." if short else "One gene homozygous, one heterozygous", UI.TEAL]


# Genotypes: by how many genes are heterozygous (0 green, 1 teal, 2 amber).
# Looks (and patterns like R_yy): both dominant green, first dominant amber, second dominant
# teal, both recessive lavender.
func _class_col(key: String) -> Color:
	var d0
	var d1
	if key.find(", ") >= 0:
		var parts = key.split(", ")
		d0 = parts[0] == _dlook(0)
		d1 = parts[1] == _dlook(1)
	elif key.find("_") >= 0:
		d0 = _part_dom(0, key.substr(0, 2))
		d1 = _part_dom(1, key.substr(2, 2))
	elif key.length() == 4:
		return _zyg(key, true)[1]
	else:
		return UI.IVORY
	if d0 and d1:
		return UI.GREEN
	if d0:
		return UI.AMBER
	if d1:
		return UI.TEAL
	return LAVENDER


# The 4 children: after the P cross, 4 of the 16 (all alike); after the F1 cross, one plant
# of each of the 4 kinds, each made from all the boxes of its kind.
func _make_kids() -> void:
	kids = []
	if gen == 0:
		for i in 4:
			var k = result.grid[0][i].duplicate()
			k["cells"] = [i]
			kids.append(k)
		return
	for s in result.phenotypes:
		var cells = []
		var pat = ""
		for i in 16:
			var c = result.grid[i / 4][i % 4]
			if c.phenotype == s.key:
				cells.append(i)
				if pat == "":
					for gi in 2:
						var p = c.parts[gi]
						pat += (_dl(gi) + "_") if _part_dom(gi, p) else p
		kids.append({"genotype": pat, "phenotype": s.key, "count": s.count, "cells": cells})


func _kid_kicker(i: int) -> String:
	if gen == 0:
		return "F1 CHILD %d" % (i + 1)
	return "F2 · %d OF 16" % kids[i].count


# --- the side panel --------------------------------------------------------------------------

func _left_trait() -> void:
	var h = UI.hbox(6)
	h.add_child(TraitIcon.new().setup(traits[0], _dlook(0), 32))
	h.add_child(TraitIcon.new().setup(traits[1], _dlook(1), 32))
	var v = UI.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UI.label("%s + %s" % [gene.name, gene2.name.to_lower()], 16 if (gene.name + gene2.name).length() < 22 else 14, UI.IVORY, "SemiBold"))
	v.add_child(UI.label("%s / %s  and  %s / %s" % [_dl(0), _rl(0), _dl(1), _rl(1)], 13, UI.MUTED))
	h.add_child(v)
	left.add_child(h)


func _view_text() -> Array:
	if gen == 0:
		return ["Meet the parents", "Two pure-breeding plants that differ in TWO characteristics: one %s (%s), one %s (%s). Slide to see each one." % [
			_words(true, true), _dd(), _words(false, false), _rr()]]
	return ["Cross two F1 plants", "Two F1 children are now the parents. Both are %s: heterozygous for both genes. Slide to see each one." % _dr()]


func _narration() -> Array:
	return [
		["Gametes form", "Each gamete gets ONE allele of EACH gene."],
		["Pollination", "Pollen carries the male gametes to the seed parent."],
		["Fertilisation", "Every egg can meet every pollen gamete: 4 × 4 = 16 boxes."],
		["The children grow", "Each child shows the alleles it got."],
	]


func _kids_kicker() -> String:
	if gen == 0:
		return "F1 · 4 OF THE 16 CHILDREN"
	return "F2 · ONE OF EACH KIND, FROM 16 BOXES"


func _ratio_words() -> String:
	if gen == 1:
		if mode == "geno":
			return "1 : 2 : 1 : 2 : 4 : 2 : 1 : 2 : 1"
		return "9 : 3 : 3 : 1"
	var shares = result.genotypes if mode == "geno" else result.phenotypes
	return "All 16 %s" % (shares[0].key if mode == "geno" else _words(true, true))


func _ratio_note() -> String:
	if gen == 0:
		if mode == "geno":
			return "All %s: heterozygous for both genes, a dihybrid." % _dr()
		return "All %s: both dominant traits show." % _words(true, true)
	if mode == "geno":
		return "9 different genotypes. Only %s and %s are pure for both; %s is the most common (4 of 16)." % [_dd(), _rr(), _dr()]
	return "9 %s : 3 %s : 3 %s : 1 %s. Two are new mixes." % [
		_words(true, true), _words(true, false), _words(false, true), _words(false, false)]


# --- the Punnett square explains itself -------------------------------------------------------

func _beat_view(kind: String) -> String:
	if kind == "each":
		return "pheno"
	return ._beat_view(kind)


func _square_text(kind: String) -> Array:
	var dd = _dd()
	var rr = _rr()
	var dr = _dr()
	if gen == 0:
		match kind:
			"gametes":
				return ["A gamete gets one allele of EACH gene",
					"%s can only make %s gametes; %s can only make %s. Every egg is the same, and so is every pollen grain." % [
						dd, _dl(0) + _dl(1), rr, _rl(0) + _rl(1)]]
			"fert":
				return ["4 × 4 = 16 boxes",
					"With two genes the square has 16 boxes. Here every box is the same meeting: %s egg + %s pollen." % [
						_dl(0) + _dl(1), _rl(0) + _rl(1)]]
			"geno":
				return ["Genotype: all %s" % dr,
					"Every child is heterozygous for both genes: a dihybrid. 16 of 16 boxes."]
		return ["Phenotype: all %s" % _words(true, true),
			"%s and %s are both dominant, so both dominant traits show. %s and %s are hidden, not lost." % [
				_dl(0), _dl(1), _rl(0), _rl(1)]]
	match kind:
		"gametes":
			return ["4 kinds of gamete, 1/4 each",
				"The two genes sort independently: %s can go with %s or %s, and so can %s. %s gives %s, %s, %s and %s. This is independent assortment." % [
					_dl(0), _dl(1), _rl(1), _rl(0), dr, _dl(0) + _dl(1), _dl(0) + _rl(1), _rl(0) + _dl(1), _rl(0) + _rl(1)]]
		"fert":
			return ["Any egg can meet any pollen",
				"4 kinds of egg × 4 kinds of pollen = 16 boxes, each equally likely (1/16)."]
		"geno":
			return ["9 genotypes: 1:2:1:2:4:2:1:2:1",
				"Each box shows how many of the 16 boxes share its genotype. %s turns up in 4, %s and %s in only 1 each." % [dr, dd, rr]]
		"pheno":
			return ["9 : 3 : 3 : 1",
				"9 %s, 3 %s, 3 %s, 1 %s. Two kinds are new mixes not seen in the parents: recombinants." % [
					_words(true, true), _words(true, false), _words(false, true), _words(false, false)]]
	return ["Each gene still gives 3 : 1",
		"Look at %s alone: 12 %s : 4 %s = 3 : 1. The same for %s. Two independent 3 : 1s multiply: (3 : 1) × (3 : 1) = 9 : 3 : 3 : 1." % [
			gene.name.to_lower(), _dlook(0).to_lower(), _rlook(0).to_lower(), gene2.name.to_lower()]]


func _square_notes(kind: String) -> void:
	square.reset_notes()
	sq_label.text = ""
	match kind:
		"gametes":
			for k in 8:
				square.head_caps[k] = "1/4"
		"fert":
			for i in 16:
				square.captions[i] = "%s+%s" % [square.cells[i].top, square.cells[i].side]
		"geno", "pheno":
			for i in 16:
				var cell = square.cells[i]
				var key = cell.geno if mode == "geno" else _look(cell.geno)
				var c = _class_col(key)
				square.tints[i] = Color(c.r, c.g, c.b, 0.26)
				var n = _count_of(cell.geno) if mode == "geno" else _count_look(key)
				square.captions[i] = "%d/16" % n
			sq_label.text = _ratio_words().replace(" : ", "  :  ") if gen == 1 else _ratio_words()
		"each":
			# gene 1 by colour, gene 2 by caption: each splits 12 : 4
			for i in 16:
				var cell = square.cells[i]
				var lk = _looks(cell.geno)
				var c = UI.GREEN if lk[0][1] == _dlook(0) else UI.TEAL
				square.tints[i] = Color(c.r, c.g, c.b, 0.26)
				square.captions[i] = lk[1][1]
			sq_label.text = "12 : 4  =  3 : 1  for each gene   ·   3:1 × 3:1  =  9:3:3:1"
	square.update()


func _count_look(look: String) -> int:
	var n = 0
	for row in result.grid:
		for c in row:
			if _look(c.genotype) == look:
				n += 1
	return n


func _banner_text() -> Array:
	if gen == 0:
		return ["F1: every child is %s, a dihybrid" % _dr(),
			"Both dominant traits show: all %s. The recessive alleles are hidden, not lost." % _words(true, true)]
	return ["F2: 4 kinds of plant, 9 : 3 : 3 : 1",
		"%s and %s are new mixes (recombinants): the genes were inherited independently." % [
			_cap(_words(true, false)), _words(false, true)]]


func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


# --- probability -------------------------------------------------------------------------------

func _boxes(kind: String) -> Dictionary:
	var all = []
	var both = []
	var rec = []
	var mix = []
	var dih = []
	for i in 16:
		all.append(i)
		var g = result.grid[i / 4][i % 4].genotype
		var d0 = _part_dom(0, g.substr(0, 2))
		var d1 = _part_dom(1, g.substr(2, 2))
		if d0 and d1:
			both.append(i)
		elif not d0 and not d1:
			rec.append(i)
		elif d0:
			mix.append(i)
		if g == _dr():
			dih.append(i)
	match kind:
		"each":
			return {"pool": all, "hit": all, "label": "Each box:  1/16  ≈  6%", "view": ""}
		"both":
			return {"pool": all, "hit": both, "label": "3/4  ×  3/4  =  9/16  ≈  56%", "view": "pheno"}
		"rec":
			return {"pool": all, "hit": rec, "label": "1/4  ×  1/4  =  1/16  ≈  6%", "view": "pheno"}
		"mix":
			return {"pool": all, "hit": mix, "label": "3/4  ×  1/4  =  3/16  ≈  19%", "view": "pheno"}
		"dihyb":
			return {"pool": all, "hit": dih, "label": "1/2  ×  1/2  =  1/4  =  4/16  =  25%", "view": "geno"}
	var c = Mendel.DIHYBRID.counts
	if _mendels_pair():
		return {"pool": all, "hit": [], "view": "pheno",
			"label": "Mendel: %d : %d : %d : %d  ≈  %.1f : %.1f : %.1f : 1" % [
				c[0], c[1], c[2], c[3], float(c[0]) / c[3], float(c[1]) / c[3], float(c[2]) / c[3]]}
	return {"pool": all, "hit": [], "view": "pheno", "label": "Of 160 plants, expect about  90 : 30 : 30 : 10"}


func _mendels_pair() -> bool:
	return traits == Mendel.DIHYBRID.traits


func _prob_text(kind: String) -> Array:
	var g1 = gene.name.to_lower()
	var g2 = gene2.name.to_lower()
	match kind:
		"each":
			return ["16 equally likely boxes",
				"An F2 child comes from one of the 16 boxes, and each has the same chance: 1/16."]
		"both":
			return ["Chance of %s: 9/16" % _words(true, true),
				"Count the boxes: 9 of 16. Or use the product rule: the genes are independent, so multiply. Chance of %s (3/4) × chance of %s (3/4) = 9/16." % [
					_dlook(0).to_lower(), _dlook(1).to_lower()]]
		"rec":
			return ["Chance of %s: 1/16" % _words(false, false),
				"It needs %s AND %s: 1/4 × 1/4 = 1/16. Only %s, 1 box of 16." % [_rl(0) + _rl(0), _rl(1) + _rl(1), _rr()]]
		"mix":
			return ["Chance of %s: 3/16" % _words(true, false),
				"A new mix. %s (3/4) and %s (1/4): 3/4 × 1/4 = 3/16. \"This AND that\" for independent genes: multiply." % [
					_dlook(0).to_lower(), _rlook(1).to_lower()]]
		"dihyb":
			return ["Chance of %s: 1/4" % _dr(),
				"Heterozygous for %s (1/2) and for %s (1/2): 1/2 × 1/2 = 1/4. 4 of the 16 boxes are %s." % [g1, g2, _dr()]]
	var c = Mendel.DIHYBRID.counts
	if _mendels_pair():
		return ["Real plants follow the chances",
			"Mendel counted %d round yellow, %d round green, %d wrinkled yellow and %d wrinkled green seeds (556 in all). The chances say 9 : 3 : 3 : 1; real counts come close." % [
				c[0], c[1], c[2], c[3]]]
	return ["Real plants follow the chances",
		"Mendel's own dihybrid cross used seed shape and seed colour: %d : %d : %d : %d, close to 9 : 3 : 3 : 1. Any two genes that sort independently give the same ratio." % [
			c[0], c[1], c[2], c[3]]]


func _done_facts() -> Array:
	return [["F1  (%s × %s)" % [_dd(), _rr()], "all %s, all %s" % [_dr(), _words(true, true)]],
		["F2  (%s × %s)" % [_dr(), _dr()], "16 boxes · 9 genotypes · 9 : 3 : 3 : 1"]]


func _outcomes() -> String:
	return "• explain independent assortment\n• list the 4 gametes of %s\n• fill a 4 × 4 Punnett square\n• explain 9 : 3 : 3 : 1 as two 3 : 1s\n• use the product rule for chances" % _dr()
