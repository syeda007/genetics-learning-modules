# Headless test runner for the genetics core.
# Run:  godot --no-window --path genetics-lab -s res://tests/run_tests.gd
extends SceneTree

const Gene = preload("res://core/genetics/gene.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")
const GG = preload("res://core/garden/garden_genes.gd")
const GSim = preload("res://core/garden/garden_sim.gd")
const Challenges = preload("res://core/garden/challenges.gd")
const Quiz = preload("res://core/quiz/quiz_bank.gd")
const Problems = preload("res://core/training/punnett_problems.gd")
const ProgressScript = preload("res://app/progress.gd")
const Stats = preload("res://core/genetics/stats.gd")
const Mendel = preload("res://content/mendel_data.gd")

var _passed := 0
var _failed := 0
var _current := ""


func _init() -> void:
	for t in [
		"test_seven_traits_present",
		"test_all_seven_het_cross",
		"test_monohybrid_rr_x_rr",
		"test_monohybrid_test_cross_and_true_breeding",
		"test_normalisation_and_zygosity",
		"test_gametes",
		"test_dihybrid_rryy_x_rryy",
		"test_dihybrid_cell_inspection",
		"test_dihybrid_test_cross",
		"test_dihybrid_mixed_parents",
		"test_trihybrid_generalises",
		"test_invalid_input",
		"test_incomplete_dominance_generic",
		"test_codominance_generic",
		"test_lethal_generic",
		"test_simulation",
		"test_garden_genes",
		"test_garden_breeding",
		"test_varieties_reachable",
		"test_challenges_solvable",
		"test_quiz_bank",
		"test_training_problems",
		"test_progress_scoring",
		"test_chi_square",
		"test_mendel_data",
		"test_screens_compile",
	]:
		_current = t
		call(t)
	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s] %s" % [_current, msg])


func eq(actual, expected, msg: String) -> void:
	check(str(actual) == str(expected), "%s: expected <%s> got <%s>" % [msg, expected, actual])


func shares(list: Array) -> Dictionary:
	var d := {}
	for s in list:
		d[s.key] = [s.count, s.fraction, s.percent]
	return d


# --- pea traits ---------------------------------------------------------------

func test_seven_traits_present() -> void:
	var genes := Pea.all_genes()
	eq(genes.size(), 7, "trait count")
	var expected := {
		"seed_shape": ["Round", "Wrinkled"], "seed_colour": ["Yellow", "Green"],
		"flower_colour": ["Purple", "White"], "pod_shape": ["Inflated", "Constricted"],
		"pod_colour": ["Green", "Yellow"], "flower_position": ["Axial", "Terminal"],
		"stem_length": ["Tall", "Dwarf"],
	}
	var letters := []
	for g in genes:
		eq(g.phenotype_order, expected[g.key], g.key + " dominant/recessive")
		check(g.alleles[0] == g.alleles[0].to_upper() and g.alleles[1] == g.alleles[0].to_lower(),
			g.key + " uses upper/lower case of one letter")
		check(not letters.has(g.alleles[0]), g.key + " letter is unique")
		letters.append(g.alleles[0])


func test_all_seven_het_cross() -> void:
	for g in Pea.all_genes():
		var het: String = g.alleles[0] + g.alleles[1]
		var r := Cross.cross([g], het, het)
		check(r.ok, g.key + " ok")
		eq(r.genotypic_ratio, "1:2:1", g.key + " genotypic")
		eq(r.phenotypic_ratio, "3:1", g.key + " phenotypic")


func test_monohybrid_rr_x_rr() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape"]), "Rr", "Rr")
	check(r.ok, "ok")
	eq(r.kind, "monohybrid", "kind")
	eq(r.total, 4, "cells")
	eq(r.top_gametes, ["R", "r"], "parent 1 gametes on top")
	eq(r.side_gametes, ["R", "r"], "parent 2 gametes on side")
	var g := shares(r.genotypes)
	eq(g["RR"], [1, "1/4", 25.0], "RR")
	eq(g["Rr"], [2, "1/2", 50.0], "Rr")
	eq(g["rr"], [1, "1/4", 25.0], "rr")
	var p := shares(r.phenotypes)
	eq(p["Round"], [3, "3/4", 75.0], "Round")
	eq(p["Wrinkled"], [1, "1/4", 25.0], "Wrinkled")
	eq(r.genotypic_ratio, "1:2:1", "genotypic ratio")
	eq(r.phenotypic_ratio, "3:1", "phenotypic ratio")
	# Grid layout: row = side gamete, col = top gamete; rR written Rr.
	eq(r.grid[0][0].genotype, "RR", "cell 0,0")
	eq(r.grid[0][1].genotype, "Rr", "cell 0,1")
	eq(r.grid[1][0].genotype, "Rr", "cell 1,0 (r from side + R from top -> Rr)")
	eq(r.grid[1][1].genotype, "rr", "cell 1,1")
	eq(r.grid[1][1].phenotype, "Wrinkled", "cell 1,1 phenotype")
	eq(r.grid[0][0].fraction, "1/4", "cell fraction")
	eq(Cross.probability_of_phenotype(r, "Round"), 0.75, "P(round)")


func test_monohybrid_test_cross_and_true_breeding() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape"]), "Rr", "rr")
	eq(r.genotypic_ratio, "1:1", "Rr x rr genotypic")
	eq(r.phenotypic_ratio, "1:1", "Rr x rr phenotypic")

	# ASU intro: heterozygous x homozygous (dominant) -> genotype 1:1, phenotype ratio 1.
	r = Cross.cross(Pea.genes(["flower_colour"]), "Pp", "PP")
	eq(r.genotypic_ratio, "1:1", "Pp x PP genotypic")
	eq(r.phenotypic_ratio, "1", "Pp x PP phenotypic")

	# True-breeding: both parents homozygous for the same allele -> one genotype, ratio 1.
	r = Cross.cross(Pea.genes(["stem_length"]), "tt", "tt")
	eq(r.genotypes.size(), 1, "tt x tt one genotype")
	eq(r.genotypic_ratio, "1", "tt x tt ratio")
	eq(shares(r.phenotypes)["Dwarf"], [4, "1/1", 100.0], "all dwarf")

	# Mendel's P generation: PP x pp -> all Pp, all purple.
	r = Cross.cross(Pea.genes(["flower_colour"]), "PP", "pp")
	eq(shares(r.genotypes)["Pp"][0], 4, "F1 all Pp")
	eq(Cross.probability_of_phenotype(r, "White"), 0.0, "no white in F1")


func test_normalisation_and_zygosity() -> void:
	var g = Pea.gene("seed_shape")
	eq(g.normalize_genotype("rR"), "Rr", "rR -> Rr")
	eq(g.zygosity("RR"), "homozygous dominant", "RR")
	eq(g.zygosity("rR"), "heterozygous", "rR")
	eq(g.zygosity("rr"), "homozygous recessive", "rr")
	var r := Cross.cross([g], "rR", "rR")
	eq(r.parent1.genotype, "Rr", "parent normalised")


func test_gametes() -> void:
	var genes := Pea.genes(["seed_shape", "seed_colour"])
	var p := Cross.parse_parent(genes, "RrYy")
	eq(Cross._labels(Cross.gametes(genes, p.by_gene)), ["RY", "Ry", "rY", "ry"], "RrYy gametes")
	p = Cross.parse_parent(genes, "RRYy")
	var summary := Cross.gamete_summary(genes, p.by_gene)
	eq(summary.size(), 2, "RRYy distinct gametes")
	eq([summary[0].key, summary[0].fraction, summary[1].key, summary[1].fraction],
		["RY", "1/2", "Ry", "1/2"], "RRYy gamete probabilities")
	p = Cross.parse_parent(genes, "rryy")
	eq(Cross.gamete_summary(genes, p.by_gene)[0].fraction, "1/1", "rryy one gamete type")


# --- dihybrid -----------------------------------------------------------------

func test_dihybrid_rryy_x_rryy() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "RrYy")
	check(r.ok, "ok")
	eq(r.kind, "dihybrid", "kind")
	eq(r.total, 16, "16 cells")
	eq(r.grid.size(), 4, "4 rows")
	eq(r.grid[0].size(), 4, "4 cols")
	eq(r.top_gametes, ["RY", "Ry", "rY", "ry"], "top gametes")
	eq(r.grid[2][3].percent, 6.25, "each cell 6.25%")
	eq(r.phenotypic_ratio, "9:3:3:1", "phenotypic ratio")
	var p := shares(r.phenotypes)
	eq(p["Round, Yellow"], [9, "9/16", 56.25], "round yellow")
	eq(p["Round, Green"], [3, "3/16", 18.75], "round green")
	eq(p["Wrinkled, Yellow"], [3, "3/16", 18.75], "wrinkled yellow")
	eq(p["Wrinkled, Green"], [1, "1/16", 6.25], "wrinkled green")
	eq(r.genotypes.size(), 9, "9 genotypes")
	eq(r.genotypic_ratio, "1:2:1:2:4:2:1:2:1", "genotypic ratio")
	var g := shares(r.genotypes)
	eq(g["RrYy"], [4, "1/4", 25.0], "RrYy")
	eq(g["rryy"], [1, "1/16", 6.25], "rryy")
	eq(g["RRYy"], [2, "1/8", 12.5], "RRYy")
	var sum := 0.0
	for s in r.phenotypes:
		sum += s.percent
	eq(sum, 100.0, "phenotype percentages sum to 100")


func test_dihybrid_cell_inspection() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "RrYy")
	var cell: Dictionary = r.grid[1][2]   # side gamete Ry, top gamete rY
	eq(cell.side_gamete, "Ry", "side gamete")
	eq(cell.top_gamete, "rY", "top gamete")
	eq(cell.genotype, "RrYy", "rY + Ry -> RrYy")
	eq(cell.phenotype, "Round, Yellow", "phenotype")
	eq(r.grid[3][3].genotype, "rryy", "corner cell")
	eq(r.grid[3][3].phenotype, "Wrinkled, Green", "corner phenotype")


func test_dihybrid_test_cross() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "rryy")
	eq(r.phenotypic_ratio, "1:1:1:1", "test cross")
	r = Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RRYY", "rryy")
	eq(r.genotypes.size(), 1, "P cross one genotype")
	eq(r.genotypes[0].key, "RrYy", "F1 is RrYy")


func test_dihybrid_mixed_parents() -> void:
	# Tall/dwarf x purple/white, given as a dictionary in any allele order.
	var genes := Pea.genes(["stem_length", "flower_colour"])
	var r := Cross.cross(genes, {"stem_length": "tT", "flower_colour": "pp"}, "TtPp")
	check(r.ok, "ok")
	eq(r.parent1.genotype, "Ttpp", "parent 1 normalised")
	eq(r.phenotypic_ratio, "3:3:1:1", "Ttpp x TtPp")
	eq(shares(r.phenotypes)["Tall, Purple"][1], "3/8", "tall purple 3/8")


func test_trihybrid_generalises() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape", "seed_colour", "stem_length"]), "RrYyTt", "RrYyTt")
	eq(r.total, 64, "64 cells")
	eq(r.phenotypic_ratio, "27:9:9:3:9:3:3:1", "trihybrid ratio")


func test_invalid_input() -> void:
	var g := Pea.genes(["seed_shape"])
	check(not Cross.cross(g, "YY", "Rr").ok, "wrong alleles rejected")
	check(not Cross.cross(g, "R", "Rr").ok, "short genotype rejected")
	check(not Cross.cross(g, "Rr", 5).ok, "wrong type rejected")
	var same := [Pea.gene("seed_shape"), Pea.gene("seed_shape")]
	check(not Cross.cross(same, "RrRr", "RrRr").ok, "duplicate trait rejected")
	check(not Cross.cross([], "", "").ok, "no traits rejected")
	var bad := Cross.cross(g, "Rr", "Qq")
	check(bad.error.begins_with("Parent 2"), "error names the parent")


# --- generic dominance modes (abstract genes: NOT claims about pea biology) ------

func test_incomplete_dominance_generic() -> void:
	var g = Gene.new({"key": "test_inc", "alleles": ["B", "W"], "dominance": Gene.INCOMPLETE,
		"phenotypes": {"BB": "Blue", "BW": "Intermediate", "WW": "White"}})
	var r := Cross.cross([g], "BW", "WB")
	eq(r.phenotypic_ratio, "1:2:1", "incomplete: phenotype ratio matches genotype ratio")
	eq(g.zygosity("BB"), "homozygous", "no dominant/recessive wording")


func test_codominance_generic() -> void:
	var g = Gene.new({"key": "test_co", "alleles": ["B", "Y"], "dominance": Gene.CODOMINANT,
		"phenotypes": {"BB": "Blue", "BY": "Blue and yellow", "YY": "Yellow"}})
	var r := Cross.cross([g], "BB", "BY")
	eq(r.phenotypic_ratio, "1:1", "BB x BY")


func test_lethal_generic() -> void:
	var g = Gene.new({"key": "test_lethal", "alleles": ["A", "a"],
		"dominant_phenotype": "Normal", "recessive_phenotype": "Albino (dies as seedling)",
		"lethal": ["aa"]})
	var r := Cross.cross([g], "Aa", "Aa")
	eq(r.lethal_count, 1, "one lethal cell")
	eq(r.phenotypic_ratio, "3:1", "ratio at fertilisation")
	eq(r.viable_phenotypic_ratio, "1", "survivors all normal")
	eq(r.viable_total, 3, "3 of 4 survive")
	eq(shares(r.genotypes)["Aa"][1], "1/2", "genotype fractions over all zygotes")


func test_simulation() -> void:
	var r := Cross.cross(Pea.genes(["seed_shape"]), "Rr", "Rr")
	var a := Cross.simulate(r, 20, 42)
	var b := Cross.simulate(r, 20, 42)
	eq(a.phenotype_counts, b.phenotype_counts, "seeded runs are reproducible")
	var total := 0
	for c in a.comparison:
		total += c.observed_count
	eq(total, 20, "counts sum to n")
	var big := Cross.simulate(r, 20000, 7)
	var round_pct: float = big.comparison[0].observed_percent
	check(abs(round_pct - 75.0) < 1.5, "large sample near 75%% round (got %.2f)" % round_pct)
	var di := Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "RrYy")
	var s := Cross.simulate(di, 32000, 3)
	var wg: float = s.comparison[3].observed_percent
	check(abs(wg - 6.25) < 0.75, "large sample near 6.25%% wrinkled green (got %.2f)" % wg)


# --- garden game ----------------------------------------------------------------

func test_garden_genes() -> void:
	eq(GG.all_varieties().size(), 15, "15 collectable varieties")
	eq(GG.gene("starch").phenotype_of("Rr"), "Intermediate grains", "starch is incomplete")
	eq(GG.gene("marker").phenotype_of("SL"), "Both bands", "marker is codominant")
	check(not GG.can_be_parent("seedling:cc"), "albino cannot be a parent")
	check(GG.can_be_parent("seedling:Cc"), "carrier can be a parent")
	for cat in GG.CATEGORIES:
		check(Challenges.count_in(cat) >= 5, "at least 5 challenges in " + cat)
		for k in GG.CATEGORY_INFO[cat].starters:
			check(GG.all_varieties().has(k), "starter %s is a variety" % k)


func test_garden_breeding() -> void:
	var g = GG.gene("flower")
	var a = GSim.breed(g, "Pp", "Pp", 8, 5)
	var b = GSim.breed(g, "Pp", "Pp", 8, 5)
	eq(a.offspring.size(), 8, "8 offspring")
	var same = true
	for i in 8:
		same = same and a.offspring[i].genotype == b.offspring[i].genotype
	check(same, "seeded garden is reproducible")
	var m = GSim.breed(GG.gene("mflower"), "pp", "pp", 4000, 11, GG.MUTATION_RATE)
	var mut = 0
	for o in m.offspring:
		if o.mutated:
			mut += 1
			check(not o.predicted, "mutant pp x pp offspring is not predicted")
	# two gametes each with chance 0.04: about 7.84% of offspring
	check(abs(100.0 * mut / 4000.0 - 7.84) < 1.5, "mutation frequency near 7.84%% (got %.2f)" % (100.0 * mut / 4000.0))
	var none = GSim.breed(GG.gene("flower"), "pp", "pp", 500, 3)
	var any_purple = false
	for o in none.offspring:
		any_purple = any_purple or o.phenotype == "Purple"
	check(not any_purple, "no mutation outside the mutation category")


# Every variety can be bred starting from the category's two-to-four starter plants.
func test_varieties_reachable() -> void:
	for cat in GG.CATEGORIES:
		var have = {}
		for k in GG.CATEGORY_INFO[cat].starters:
			have[k] = true
		var grew = true
		while grew:
			grew = false
			var keys = have.keys()
			for k1 in keys:
				for k2 in keys:
					var a = GG.split_key(k1)
					var b = GG.split_key(k2)
					if a[0] != b[0] or not GG.can_be_parent(k1) or not GG.can_be_parent(k2):
						continue
					var r = Cross.cross([GG.gene(a[0])], a[1], b[1])
					for gt in r.genotypes:
						var nk = GG.make_key(a[0], gt.key)
						if not have.has(nk):
							have[nk] = true
							grew = true
		for gk in GG.CATEGORY_INFO[cat].genes:
			for geno in GG.gene(gk).genotype_order():
				check(have.has(GG.make_key(gk, geno)), "%s:%s reachable in %s" % [gk, geno, cat])


# Each challenge can be met by some pair of breedable parents within 300 random gardens,
# and is not met by every pair (so it is a real challenge).
func test_challenges_solvable() -> void:
	for ch in Challenges.CHALLENGES:
		var g = GG.gene(ch.gene)
		var rate = GG.MUTATION_RATE if ch.cat == "mutation" else 0.0
		var parents = []
		for geno in g.genotype_order():
			if not g.is_lethal(geno):
				parents.append(geno)
		var solved = false
		var failed_some = false
		for p1 in parents:
			for p2 in parents:
				var pair_solved = false
				for s in 300:
					var garden = GSim.breed(g, p1, p2, 8, 1000 + s, rate)
					var ctx = {"gene_key": ch.gene, "p1": garden.result.parent1.genotype,
						"p2": garden.result.parent2.genotype, "result": garden.result,
						"offspring": garden.offspring}
					if Challenges.check(ch, ctx):
						pair_solved = true
						break
				solved = solved or pair_solved
				failed_some = failed_some or not pair_solved
		check(solved, "challenge %s is solvable" % ch.id)
		check(failed_some, "challenge %s is not met by every cross" % ch.id)
		var other = {"gene_key": "none", "p1": "", "p2": "", "result": {}, "offspring": []}
		check(not Challenges.check(ch, other), "challenge %s ignores other genes" % ch.id)


# --- quiz -------------------------------------------------------------------------

func test_quiz_bank() -> void:
	var ids = {}
	for q in Quiz.STATIC:
		check(not ids.has(q.id), "unique id " + q.id)
		ids[q.id] = true
		check(Quiz.TYPES.has(q.type), q.id + " has a known type")
	var bad = 0
	for s in 60:
		var qs = Quiz.draw(6, s)
		if qs.size() != 6:
			bad += 1
		for q in Quiz.all_questions(s) + qs:
			var ok = q.choices.size() == 4 and q.why.size() == 4 and q.answer >= 0 and q.answer < 4
			var seen = {}
			for c in q.choices:
				ok = ok and not seen.has(c) and str(c) != ""
				seen[c] = true
			ok = ok and q.why[q.answer].begins_with("Correct")
			for i in 4:
				if i != q.answer:
					ok = ok and not q.why[i].begins_with("Correct")
			if not ok:
				bad += 1
				printerr("bad question: ", q)
	eq(bad, 0, "every drawn question is well-formed")
	# spot-check computed answers against hand-worked values
	var found = {}
	for s in 200:
		for q in Quiz.all_questions(s):
			if q.id == "p_di":
				var right = q.choices[q.answer]
				if "round and yellow" in q.q:
					found["RY"] = right
				elif "wrinkled and green" in q.q:
					found["wg"] = right
				elif "round and green" in q.q:
					found["Rg"] = right
			if q.id == "p_gam":
				found[q.q] = q.choices[q.answer]
	eq(found.get("RY"), "9/16", "9/16 round yellow")
	eq(found.get("Rg"), "3/16", "3/16 round green")
	eq(found.get("wg"), "1/16", "1/16 wrinkled green")
	eq(found.get("How many DIFFERENT types of gamete can a RrYyTt plant make?"), "8", "RrYyTt makes 8 gamete types")
	eq(found.get("How many DIFFERENT types of gamete can a RRYy plant make?"), "2", "RRYy makes 2 gamete types")


# --- Punnett training ---------------------------------------------------------------

func test_training_problems() -> void:
	for m in Problems.module_count():
		for i in Problems.problem_count(m):
			var p = Problems.make(m, i)
			var tag = "module %d problem %d" % [m + 1, i + 1]
			check(p.result.ok, tag + " cross is valid")
			for gam in p.result.top_gametes + p.result.side_gametes:
				check(p.header_palette.has(gam), "%s gamete %s is in the palette" % [tag, gam])
			if p.genes.size() == 1:
				for r in p.result.grid:
					for cell in r:
						check(p.cell_palette.has(cell.genotype), "%s box %s is in the palette" % [tag, cell.genotype])
			if p.has("question"):
				var q = p.question
				check(q.answer >= 0 and q.answer < q.choices.size(), tag + " answer is one of the choices")
				check(q.choices.size() >= 3, tag + " has at least 3 choices")
	eq(Problems.make(2, 0).question.choices[Problems.make(2, 0).question.answer], "3:1", "Tt x Tt phenotype ratio")
	eq(Problems.make(2, 1).question.choices[Problems.make(2, 1).question.answer], "50%", "Rr x rr 50% wrinkled")
	eq(Problems.make(2, 3).question.choices[Problems.make(2, 3).question.answer], "1/2", "Yy x Yy half heterozygous")
	eq(Problems.make(5, 1).question.choices[Problems.make(5, 1).question.answer], "1:1:1:1", "RrYy x rryy 1:1:1:1")
	eq(Problems.make(3, 1).question.choices[Problems.make(3, 1).question.answer], "Tt × tt", "test cross parents")


# --- save and score -------------------------------------------------------------------

func test_progress_scoring() -> void:
	var P = ProgressScript.new()
	P.persist = false
	P.data = P.blank()
	eq(P.score(), 0, "new profile scores 0")
	eq(P.max_score(), 50 + Challenges.CHALLENGES.size() * 10 + 15 * 10 + 4 * 100 + 300, "maximum from content")
	P.new_game("  Asha  ", "Some")
	eq(P.data.name, "Asha", "name trimmed")
	P.set_prequiz(2)
	P.set_prequiz(6)
	eq(P.data.prequiz_score, 2, "pre-quiz only counts once")
	P.play_categories(["complete"])
	eq(P.data.collection.size(), 2, "starter plants added")
	check(not P.collect("flower:PP"), "starter cannot be collected twice")
	check(P.collect("flower:Pp"), "new variety collected")
	check(not P.collect("nonsense:XX"), "unknown variety rejected")
	var badge = ""
	for c in Challenges.CHALLENGES:
		if c.cat == "complete":
			badge = P.solve(c.id)
	eq(badge, "complete", "badge on the last challenge of a category")
	eq(P.solve("c1"), "", "solving again gives nothing")
	for a in [3, 5, 4, 2, 6, 6]:
		P.add_quiz_attempt(a)
	eq(P.data.quiz_attempts.size(), 5, "at most 5 quiz attempts")
	eq(P.best_quiz(), 6, "best attempt counts")
	eq(P.score(), 50 + 11 * 10 + 3 * 10 + 100 + (3 + 5 + 4 + 2 + 6) * 10, "score adds up (all quiz attempts count)")
	# file round trip, including the int fix-up for JSON floats
	P._write("user://_test_save.json", P.data)
	var back = P._read("user://_test_save.json")
	eq(back.name, "Asha", "save file round trip")
	var Q = ProgressScript.new()
	Q.persist = false
	Q.data = Q.blank()
	var d = Directory.new()
	d.remove("user://_test_save.json")
	P.free()
	Q.free()


# --- statistics ----------------------------------------------------------------------

func near(a: float, b: float, tol: float, msg: String) -> void:
	check(abs(a - b) <= tol, "%s: expected %.4f got %.4f" % [msg, b, a])


func test_chi_square() -> void:
	# Mendel's seed shape: 5474 round, 1850 wrinkled vs 3:1 -> chi2 = 0.263, p = 0.608
	var t = Stats.chi_square([5474, 1850], [0.75, 0.25])
	near(t.chi2, 0.2629, 0.001, "Mendel seed shape chi2")
	eq(t.df, 1, "df = classes - 1")
	near(t.p, 0.608, 0.002, "Mendel seed shape p")
	check(t.fits, "Mendel seed shape fits 3:1")
	# dihybrid 315:108:101:32 vs 9:3:3:1 -> chi2 = 0.470, p = 0.925
	var d = Stats.chi_square([315, 108, 101, 32], [9.0 / 16, 3.0 / 16, 3.0 / 16, 1.0 / 16])
	near(d.chi2, 0.470, 0.002, "Mendel dihybrid chi2")
	near(d.p, 0.925, 0.002, "Mendel dihybrid p")
	# p at the textbook critical values is 0.05
	near(Stats.upper_gamma_q(0.5, 3.841 / 2.0), 0.05, 0.0005, "p(3.841, df 1) = 0.05")
	near(Stats.upper_gamma_q(1.5, 7.815 / 2.0), 0.05, 0.0005, "p(7.815, df 3) = 0.05")
	near(Stats.upper_gamma_q(1.0, 5.991 / 2.0), 0.05, 0.0005, "p(5.991, df 2) = 0.05")
	# a clear misfit: 50:50 against 3:1
	var bad = Stats.chi_square([50, 50], [0.75, 0.25])
	check(not bad.fits, "50:50 does not fit 3:1 (chi2 %.1f)" % bad.chi2)
	near(bad.chi2, 33.33, 0.01, "50:50 vs 3:1 chi2")


func test_mendel_data() -> void:
	for key in Mendel.MONO:
		var g = Pea.gene(key)
		var het = g.alleles[0] + g.alleles[1]
		var r = Cross.cross([g], het, het)
		var c = Mendel.counts_for(r)
		eq(c.size(), 2, key + " has two counts")
		var t = Stats.chi_square(c, [0.75, 0.25])
		check(t.fits, "Mendel's %s data fit 3:1 (p = %.3f)" % [key, t.p])
		eq(r.phenotypes[0].key, g.phenotype_of(g.alleles[0] + g.alleles[0]), key + " dominant listed first")
	var di = Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "RrYy")
	eq(Mendel.counts_for(di), [315, 108, 101, 32], "dihybrid counts in phenotype order")
	eq(Mendel.counts_for(Cross.cross(Pea.genes(["seed_shape"]), "Rr", "rr")), [], "no Mendel F2 data for a test cross")


# Every screen script (and the main router) must parse; a parse error would only show at run time.
func test_screens_compile() -> void:
	var main_script = load("res://app/main.gd")
	check(main_script != null, "main.gd compiles")
	for name in main_script.SCREENS:
		var path: String = main_script.SCREENS[name]
		check(ResourceLoader.exists(path), name + " screen file exists")
		var sc = load(path)
		check(sc != null and sc.can_instance(), name + " screen compiles")
